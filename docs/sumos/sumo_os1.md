# SUMO-OS — one semantic control plane, many platforms

**Design for a common architecture: a monorepo with a sub-module per platform (NixOS, GraalVM, and others), shared kernel sub-modules and resources, and a common semantic communication layer between running instances.**

---

## 0. Thesis

sumonix proved the loop on one platform: **declare → lift → gate → observe → derive → drift → repair → re-gate**, with a proof at every ground verdict. That loop is platform-independent. What differs per platform is only *what gets lifted*, *where the gate hooks in*, and *what actuation means*. So factor the system into three layers:

1. **Common kernel** — KIF, SUMO, Datalog, proofs, independent checker. Defined as a **spec + conformance vectors**, with multiple conforming implementations (the pure-Nix engine stays; the Java/Graal reference engine joins it).
2. **Platform SPI** — five surfaces every platform sub-module implements: `lift`, `observe`, `gate`, `repair`, `speak`.
3. **The wire** — a common semantic communication layer: attested facts, queries, proofs, verdicts, and repair bundles exchanged between instances, all in canonical KIF with SUMO as the shared vocabulary.

Plus one **boundary rule** that keeps the whole thing honest:

> **Gates are local and reproducible; federation is attested and asynchronous.** Pure Nix eval and closed-world native-image builds cannot do network I/O — and must not pretend to. Remote truth enters a build-time gate only as a **pinned, hashed, signed artifact** (a pack, an advisory cache, an exported declaration — the `flake.lock` pattern generalized). Live federation happens at the agent/metavisor layer, outside the gate. *The wire feeds the store; the store feeds the gate.*

```
                        common resources (pinned, hashed)
          sumo.full · core-domain.kif · crosswalks · packs · OSV/SPDX · vectors
                                     │
              kernel = spec + conformance suite + implementations
              (Nix engine · Java reference/native · … all must agree)
                                     │
        ┌──────────────┬─────────────┼──────────────┬──────────────┐
        │ platforms/   │ platforms/  │ platforms/   │ platforms/   │
        │ nixos        │ graal       │ k8s          │ oci / …      │
        │ lift·observe │ lift·observe│ lift·observe │ lift·observe │
        │ gate·repair  │ gate·repair │ gate·repair  │ gate·repair  │
        └──────┬───────┴──────┬──────┴──────┬───────┴──────┬───────┘
               │   agent      │   agent     │   agent      │   agent
               └──────────────┴───── wire ──┴──────────────┘
                    attested facts · queries · proofs · verdicts · bundles
                              (a cell: host / cluster / fleet)
```

---

## 1. Invariants, extended to federation

Everything from before survives (R1, trust anchor, source labels, honesty of rejection, determinism, pinned corpus, explicit nulls), plus:

| Rule | Statement |
|---|---|
| **R1-F** | Federated `pass` requires every load-bearing leaf to be local, re-checked, or attested-with-required-trust. A missing completeness attestation, a stale TTL, or a partition ⇒ `unknown`, never `pass`. |
| **No remote verdicts** | An instance never trusts another's *verdict*. It re-checks the other's *proof* with its own checker, or labels the leaf `attested` and downgrades the verdict accordingly. |
| **SourceClass is immutable** | `fixture` never becomes `observed` through transport or derivation. Remote observed facts stay `observed-remote` with the originating instance, snapshot, and signature attached. |
| **No silent coercion** | Ontology/pack/wire version mismatch ⇒ reject *with a reason* at handshake, or answer with an explicit null. Never guess a mapping. |
| **Actuation is local** | A repair bundle is always verified and applied by the instance that owns the target. The wire proposes; it never remotely executes. |

---

## 2. Repository layout

One umbrella repo (working name `sumo`; `sumonix` history preserved via subtree import into `platforms/nixos`):

```
sumo/
├── core/
│   ├── spec/               # kernel semantics: KIF grammar, stratified NAF, WFS,
│   │                       # congruence, temporal, soft rules, proof format, canonicalization
│   ├── reference/          # Java 25 impl → `sumo-kernel` native binary (GraalVM)
│   ├── check/              # independent checker — zero shared code, own KIF reader
│   └── conformance/        # THE contract: golden facts/rules/queries/proofs + tamper vectors
├── wire/
│   ├── schema/             # envelope + message kinds (canonical JSON + KIF payload)
│   ├── codec/              # canonical-kif printer, JCS-style JSON, sha256 content addressing
│   ├── transports/         # stdio/unix-socket · HTTP+SSE · message bus · git/OCI (async)
│   └── sdk-{java,nix,sh}/  # thin agent SDKs; more languages later, conformance-gated
├── resources/              # common, pinned, hashed, versioned
│   ├── sumo.full/ sumo.tests/ pins/
│   ├── domain/core.kif     # cross-platform classes under SUMO (§5)
│   ├── crosswalks/         # platform-vocab ↔ core ↔ SUMO rule sets, explicit nulls
│   ├── packs/              # policy packs: CVE, license, firewall, secrets, drift…
│   └── caches/             # .osv-cache.json, .spdx-cache.json (carried over)
├── platforms/
│   ├── nixos/              # = sumonix: kif.nix, datalog.nix, lift-config.nix, module gate,
│   │                       #   metavisor timer — now a conforming implementation + SPI
│   ├── graal/              # = sumo-graal: lifters, SumoGateFeature, JFR metavisor, repair
│   ├── k8s/                # manifests/NetworkPolicy/SBOM lift, admission gate, watch observer
│   ├── oci/                # registry/SBOM/attestation lifter (cheap, high-value, read-only)
│   ├── systemd/            # plain-Linux units + /proc/ss observer (no NixOS required)
│   └── terraform/          # plan JSON lift, plan-time gate (later)
├── demo/                   # cross-platform scenes + byte-stable transcripts
└── docs/ AGENTS.md COPYING (LGPL-2.1, corpus terms unchanged)
```

**Common sub-modules/resources** are exactly `core/*`, `wire/*`, `resources/*`. Platform sub-modules contain *only* lifters, gate hooks, actuators, and agent wiring — never a fork of the kernel semantics.

---

## 3. The kernel: spec first, implementations second

A multi-language system cannot share one codebase; it can share **one semantics with one conformance suite**.

- **`core/spec`** pins the semantics the Nix engine already implements: stratified negation, NAF against the full universe, subsumption via `subclass`/`equivalent`, synthesized Horn rules from relation declarations, round-ordered proofs, `observedAt=0`, `proofId = sha256(proof text)`.
- **`core/conformance`** is seeded from sumonix's existing assets: the 27 tests, the 5,505-form corpus oracle, the committed `proof.kif` (9 steps), the four tamper variants, the ingest-rejection reasons. Every implementation must reproduce verdicts **and proof shapes** byte-stably.
- **Implementations:** the **Nix engine stays** (it *is* sumonix's identity, and pure eval is where no binary can run). The **Java reference** serves everyone else and acts as the differential oracle: same inputs into both, diff outputs, in CI. A future Rust/Go engine is allowed *only* by passing conformance — the proof format, not the code, is the gold standard.
- **Deployment freedom:** a platform may reason with its native engine (Nix eval) or call the `sumo-kernel` native binary over stdio (millisecond startup makes this cheap). Conformance guarantees the answers agree; the wire makes them interchangeable.

The independent checker remains per-implementation with **zero shared code**, and cross-checks are encouraged: Nix engine's proof re-checked by the Java checker and vice versa. That's the trust anchor, now spanning platforms.

---

## 4. The platform SPI

Every platform sub-module implements five surfaces, each with conformance tests:

| Surface | Contract | NixOS | GraalVM | k8s | OCI |
|---|---|---|---|---|---|
| `lift` | declaration → KIF, **option-path provenance** on every fact | `nixosConfig` | metadata JSON / flags / GAV | manifests, NetworkPolicy | image config, SBOM |
| `observe` | runtime → KIF, FactMeta + TTL + `completeFor` attestations | systemd, `/proc`, `ss` | JFR + `jcmd` + `/proc` | watch API, pod status | registry tags, signatures |
| `gate` | facts × packs → verdict + proof, **hooked where the platform builds** | module assertion in `nixos-rebuild` | `Feature` inside `native-image` | admission webhook / CI | publish-time check |
| `repair` | verdict → ranked single-edit **transition bundles**, each re-lifted + re-gated locally | option edits | metadata/flag edits | manifest patches | tag/digest bump |
| `speak` | the agent endpoint: publish, subscribe, query, answer, propose, verify | systemd timer agent | daemon/sidecar | controller | cron/CI job |

The **metavisor tick is common** (observe → freshness filter → derive → compare → journal → publish), implemented once per SDK; platforms supply only sensors. The existing sumonix machinery maps directly: `reasoner/schema.nix` → wire codec, `policy-pack.nix` → `resources/packs`, `transition-bundle.nix` → wire `BUNDLE`, `metavisor.nix` → the common tick, the PyAI↔HF↔SUMO crosswalk → the alignment pattern below.

---

## 5. The wire: a common semantic communication layer

### 5.1 Shared vocabulary

`resources/domain/core.kif` hangs cross-platform classes under SUMO: `NetworkService`, `Listener`, `Artifact`, `Version`, `Advisory`, `Secret`, `Identity`, `Capability`, `Process`. Each platform domain (`nix-domain.kif`, `graal-domain.kif`, `k8s-domain.kif`) maps its native vocabulary to core **via crosswalk rule sets, hub-and-spoke through SUMO — never pairwise N×M**. A NixOS `declaredService`, a Graal `declaredListener`, and a k8s `Service` all land on `NetworkService`/`Listener`; where no mapping exists, the crosswalk answers **null, on purpose** — the crosswalk scene's discipline, now at fleet scale. Ontology modules are hash-pinned; instances announce what they speak.

### 5.2 Envelope and encoding

Canonical KIF payload (fixed printer, LF, deterministic ordering) inside a canonical JSON envelope (sorted keys, no whitespace). `contentHash = sha256(canonical bytes)` — **the wire is a content-addressed semantic store**, the same trick as the Nix store, one level up.

```json
{ "id": "msg-9f2a…", "kind": "FACTS",
  "instance": "sumo://acme/prod/host-7/nixos", "scope": "host-7",
  "wire": "1.0", "ontology": ["sha256:core…", "sha256:nix…"],
  "snapshotId": "snap-41c…", "observedAt": 1764000000, "ttl": 120,
  "sourceClass": "observed",
  "completeFor": ["listener", "unitActive"],
  "contentHash": "sha256:7be…", "sig": "ed25519:…" }
```

### 5.3 Message kinds

| Kind | Payload | Trust handling |
|---|---|---|
| `HELLO` | wire/ontology/pack hashes, scope, instance key | mismatch ⇒ reject with reason |
| `FACTS` | attested bundle + FactMeta + completeness + sig | **claims** until re-checked |
| `QUERY` / `ANSWER` | s-expr goal / bindings + proof **or explicit null** | null is first-class |
| `PROOF` | certificate | re-checked locally, never trusted |
| `VERDICT` | pass/violation/drift/unknown + proofId | advisory only; re-derive to trust |
| `EVENT` | journal line (drift, rogue, repair) | signed, hashed, replay-protected |
| `BUNDLE` | transition: preconditions, edits, simulation | verified by the **target** instance |
| `PACK` | policy pack artifact | hash-pinned, signed, sandboxed eval |
| `SUBSCRIBE` | scope + predicate patterns | authorization by scope |

Transports are pluggable and dumb (stdio/unix socket locally; HTTP+SSE or a bus for fleets; git/OCI for async pack distribution). Semantics live entirely in the envelope. Identity: ed25519 instance keys, optional mTLS; `snapshotId` + TTL give replay and staleness protection.

### 5.4 Federated proofs — the crux

Extend the certificate's axiom leaves with a remote form:

```
(attested (observedRunning "api-7f9c" "pkg:generic/openssl@3.0.1")
          instance "sumo://acme/prod/k8s" snapshot "snap-…"
          hash "sha256:…" sig "ed25519:…" proof "sha256:…")
```

The local checker verifies: signature over canonical bytes, hash match, TTL/freshness policy, and — when the embedded certificate is present — **re-derives the remote proof too**. Each leaf gets a trust class: `rechecked | attested | assumed`. Policies declare the trust class they require per predicate (e.g., `completeFor` must be local or rechecked). The verdict aggregates honestly: a `pass` resting on an `attested` leaf where `rechecked` was required is **`unknown` with the reason named** (R1-F). A federated proof is exactly as strong as its weakest leaf, and it says so.

### 5.5 Federated queries

Each instance owns a scope. A planner decomposes `(ask (vulnerable ?x CVE-2026-9999))` by predicate scope — artifact facts to registry/Graal/Nix agents, running facts to k8s/systemd agents — pushes sub-queries down, joins answers locally, and assembles a federated proof. An unreachable scope yields `unknown (scopeUnavailable)`, never a silent no.

---

## 6. Worked example: one policy, three platforms, one proof

Fleet policy `NoCriticalRunningCVE`, evaluated on a host cell (NixOS + a Graal native service) joined to a k8s cell:

```
(policyViolation fleet NoCriticalRunningCVE)    by policyViolation#12
  (runningArtifact "pod/api-7f9c" "pkg:generic/openssl@3.0.1")    by runningArtifact#4
    (attested (observedRunning "api-7f9c" …) k8s-prod snap-… sha256:… sig:…)   [rechecked ✓]
  (advisory CVE-2026-9999 "3.0.1" Critical)    asserted   (osv-cache, pinned sha256:…)
  (versionInRange "3.0.1" …)    by builtin
```

The **repair menu spans platforms**, each entry a transition bundle targeted at its owner and verified there before a human applies it:

```
✓ bump the artifact        → oci bundle: digest pin to openssl@3.0.2   (registry re-lift: pass)
✓ drain the pod            → k8s bundle: cordon+drain api-7f9c         (watch re-gate: pass)
✓ flip the host firewall   → nixos bundle: single option edit          (re-lift + gate: pass)
```

And the cross-platform *contradiction* policy — the D1 scenario generalized: the Graal image's declared listener must agree with the k8s Service port **and** the NixOS firewall allowance. Three lifter outputs, one join on `Listener(addr, port)`, one proof naming all three option paths. This is the payoff of the common architecture: **policies that no single platform can even state.**

---

## 7. Phased plan (acceptance-gated)

| Phase | Deliverable | DONE when |
|---|---|---|
| **A — Extract** | `core/spec` + conformance from the 27 tests/oracle/proof.kif; wire schema v0 + canonical codec + hashes | Nix engine passes conformance unchanged; canonical bytes byte-stable |
| **B — Two platforms** | `platforms/nixos` (reorg) + `platforms/graal` (prior design); Java reference + differential CI; local wire (unix socket) between a NixOS agent and a Graal agent on one host | Both pass conformance; cross-checker parity both directions; first cross-platform policy (listener/firewall agreement) with one proof |
| **C — Federation** | signed envelopes, remote-proof re-checking, trust classes, federated planner; third platform (`oci` lifter — cheap, read-only, high value) | Fleet CVE scene: one proof, three scopes; partition ⇒ `unknown`; tamper across the wire refused |
| **D — Control** | cross-platform repair bundles, pack distribution (hash-pinned, signed), `k8s`/`systemd` platforms | Every bundle verified by its target before apply; post-apply drift converges; G-tour transcript byte-stable in CI |
| **E — Reach** | `terraform`, more SDKs, optional engines (Truffle KIF, Soufflé-WASM) behind conformance | New engine/platform admitted only by passing the suite |

---

## 8. Honest limits, stated not hidden

- **Pure eval and closed worlds stay offline.** Nix eval and native-image builds consume only pinned artifacts; anyone claiming a "live federated build gate" is selling a false pass. The wire feeds the store; the store feeds the gate.
- **Clocks skew.** Freshness is judged per source clock with declared skew bounds; beyond bounds ⇒ stale ⇒ `unknown`.
- **Completeness is scoped.** An instance attests only for its own scope; federated completeness is a conjunction, and a missing conjunct is named, never assumed.
- **Crosswalks are lossy.** Hub-and-spoke through SUMO bounds the cost, but unmapped concepts return null — the federation's "I don't know" is a feature, not a gap to paper over.
- **Attestation ≠ observation.** A signed remote fact is still a claim about someone else's sensor; the trust class travels with every verdict that rests on it.

**One line:** the kernel is a spec with test vectors, the platforms are five-surface adapters, and the wire is a content-addressed, proof-carrying semantic store — so NixOS, GraalVM, and anything else that can lift facts and check proofs become one provable system, without any of them having to trust each other's code.