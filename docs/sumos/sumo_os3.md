# SUMO Federation — one kernel, many platforms, one wire

**Design spec: `sumonix` + `sumo-graal` + others → one umbrella repository.** Drop-in as `TODO8.spec.md`. The goal: SUMO-ish control over *any* platform via a common architecture — a sub-module per platform, shared kernel/resources, and a semantic communication layer between live instances.

---

## 0. Thesis: kill the N×M problem

Pairwise integration of N platforms costs N² mappings. The sumonix insight generalizes: if every platform **lifts into one upper domain under SUMO**, and every instance **speaks one wire protocol whose answers carry re-checkable proofs**, then each platform implements *one* adapter contract, and every rule written over the upper domain fires across *all* platforms — including rules whose premises span instances.

> **Reason locally. Verify globally. Negation is local; proofs are global.**

Three things are shared, in increasing order of commitment:

1. **Common resources** — pinned SUMO corpus, upper system domain, policy packs, OSV/SPDX caches, golden fixtures/proofs/transcripts.
2. **Common contract** — the FactMeta envelope, the proof-certificate format, the adapter ABI, the wire protocol. Specified as schema + KIF, versioned, enforced by a conformance kit.
3. **Common implementations where practical** — one canonical kernel reused by most adapters; the pure-Nix engine stays as a *conforming second implementation* (§2).

The contract, not the language, is the architecture. This is already the repo's culture: `proof-check.nix` shares zero code with the engine; `bags.nix` is cross-checked against a separate Python reader. Federation scales that pattern up.

---

## 1. Umbrella repository

One monorepo (plain directory modules, **not** git submodules — cross-platform changes must be atomic and CI must gate them together). `sumonix` folds in as `platforms/nixos`; the `sumo-graal` design folds in as `platforms/graal`.

```
sumo/                              # umbrella (rename of sumonix, or new repo)
├── spec/                          # THE CONSTITUTION (language-neutral)
│   ├── factmeta.schema.json       #   envelope: sourceClass, TTL, snapshotId, contentHash, scope
│   ├── certificate.kif.md         #   proof format: axioms, rules, steps, bindings, goal, SCOPE ATTESTATIONS
│   ├── adapter-abi.md             #   lift / observe / gate / edits / apply  (+ capability levels)
│   └── wire-v0.md                 #   envelopes, message kinds, trust & freshness rules
├── kernel/                        # canonical implementation (Java 25 → native binaries)
│   ├── kif/ ontology/ engine/ proof/ check/   # check depends on NOTHING (trust anchor)
│   ├── policy/ repair/ packs/     # gate, relaxation menu, transition bundles
│   └── factstore/                 # content-addressed fact store (§5)
├── kernel-nix/                    # the existing pure-Nix engine, kept as conforming
│   ├── kif.nix sumo.nix datalog.nix reasoner/ proof-check.nix …
│   └── …                          # reference implementation + differential oracle (§2)
├── domain/
│   ├── system-core.kif            # shared upper system domain (§4) — FROZEN, reviewed
│   ├── rules-core.kif             # cross-platform rules (CVE closure, rogue listener, secrets…)
│   └── packs/                     # content-addressed policy packs (B25, now fleet-wide)
├── platforms/
│   ├── nixos/                     # Nix lifter + module gate + systemd/proc observer + repair
│   ├── graal/                     # metadata/flags/GAV lifters + SumoGateFeature + JFR metavisor
│   ├── linux/                     # plain systemd host (observe.sh/host-facts.sh graduate to here)
│   ├── k8s/                       # manifests/Helm lift, watch observe, admission gate, apply
│   └── …                          # lift-only adapters: dbt, openapi, git, iam, ci (§8)
├── wire/                          # transport bindings: unix-socket, http+json, (nats later)
├── conformance/                   # the kit: golden facts → golden verdicts/certs, tamper tests,
│                                  # protocol golden envelopes, federation R1 tests, engine diff
├── cli/ dashboard/                # `sumo` (picocli, native); fleet TUI; --json everywhere
├── sumo.full/ sumo.tests/ pins/   # carried over byte-identical, SHA-256, original terms
├── org/ hf/ pyai/                 # breadth demos unchanged (engine-agnostic data+rules)
├── demo/                          # scenes 01–05 + 06 "two platforms, one proof"; casts; transcripts
├── container/                     # compose harness: NixOS-in-podman + Graal JVM + hub, one host
├── .osv-cache.json .spdx-cache.json COPYING AGENTS.md
└── flake.nix (nixos module + kernel-nix) · settings.gradle.kts (kernel + adapters) · justfile
```

Two build systems, **one contract, one CI**. Nix eval cannot shell out to a native binary without impurity/IFD — rejected with a reason, per house rules. So the NixOS adapter keeps its pure-Nix engine; everything else embeds the canonical kernel (library, native CLI, or Truffle polyglot).

---

## 2. One contract, two engines, N adapters

**Why not force one implementation?** Nix's purity is the NixOS gate's whole point (eval-time, hermetic). The Java kernel is the right substrate everywhere else. Instead of a lowest-common-denominator rewrite:

- `spec/` + `conformance/` define correctness. **A platform is supported iff its adapter passes the kit** — pass/open/fail/unsupported *with reasons*, exactly the `sumo.tests` tq culture.
- `kernel-nix` and `kernel/` must produce **identical verdicts and byte-identical canonical certificates** on the golden corpus. Differential CI runs both on every fixture. Two independent engines checking each other is N-version trust, not debt.
- Cross-implementation tamper tests: a Nix-produced certificate must re-check on the Java checker **and vice versa**; flipped axioms/swapped bindings must be refused by both. The trust anchor becomes cross-substrate.
- New platforms never write an engine. They implement the ABI against the canonical kernel.

### The adapter ABI (v0)

```
declare()        → Declaration { kif, pins(toolchain, corpus), identity }
lift(config)     → Fact[]         # pure, deterministic, provenance per fact
observe()        → Snapshot { facts+FactMeta, completeFor[], ttl, scopeId }
gate(decl)       → Verdict { pass | violation(proof) | unknown(reason) }
edits(decl, v)   → Edit[]         # single-edit candidates, platform-native syntax
apply(edit)      → TransitionResult  # platform-native rebuild; MUST re-lift + re-gate
```

Not every platform owes all five verbs. **Capability levels**, advertised in `HELLO`:

| Level | Verbs | Examples |
|---|---|---|
| **L0 Lift** | declare, lift | dbt/SQL, OpenAPI, git/CODEOWNERS, IAM exports — the existing B1–B28 bootstraps |
| **L1 Observe** | + observe | plain Linux/systemd, k8s watch |
| **L2 Gate** | + gate | NixOS module assertion, Graal `Feature`, k8s admission webhook, CI check |
| **L3 Act** | + edits, apply | NixOS rebuild, native-image rebuild, kubectl apply |

The kernel never knows platform specifics; adapters never reason. Each platform's gate hooks its native build/admission moment:

| Platform | Gate moment | Repair actuation |
|---|---|---|
| NixOS | module assertion at eval; `nixos-rebuild` | single-option edit → rebuild through gate |
| GraalVM | `SumoGateFeature.duringAnalysis` inside `native-image` | metadata/flag edit → rebuild through gate |
| k8s | admission webhook / CI manifest check | server-side apply, re-gated |
| Linux | `sumo guard` in CI / pre-commit | suggested edit, human applies (L2) |

---

## 3. Common resources

- **Pinned corpus** (`sumo.full`, SHA-256) — one pin for the whole fleet; the corpus hash travels in every `HELLO` and every certificate. Mismatched pins ⇒ reject with reason, never silently merge.
- **`system-core.kif`** — the frozen upper system domain (§4). Change requires review + conformance re-run; this is the one file where drift is a constitutional crisis.
- **Policy packs** — content-addressed, signed, distributed over the wire (§5). One pack version, fleet-wide gate. Pack rollout is itself a transition bundle with preconditions ("all peers at corpus pin X").
- **OSV/SPDX caches, fixtures, golden proofs, transcripts** — shared, committed, offline; the demo culture survives unchanged.

---

## 4. The shared upper domain

Cross-platform reasoning works only if adapters lift into common classes. Extract from today's `system.kif`/`nix-domain.kif` and freeze:

```
Service, Artifact, Process, Host, Listener, Socket, User, Secret, File,
Capability, Dependency, Advisory, License, Version, Policy
dependsOn, provides, listensOn, runsAs, declaredRunning, observedListener,
completeFor, freshSnapshot, peer, attests, conflict
```

Platform domains **must subclass the core** (`NixosService ⊑ Service`, `GraalImage ⊑ Artifact`, `K8sDeployment ⊑ Service`); platform-specific predicates (firewall option paths, `-H:` flags) stay in platform files. The conformance kit enforces the subclass rule — an adapter that invents a parallel `Listener` fails with a reason.

Then one rule, written once, fires everywhere — including across instances:

```lisp
(=> (and (dependsOn ?a ?s) (declaredRunning ?s ?path) (drift ?s))
    (policyViolation ?a DependencyNotRunning))
```

`?a` = a Graal image on host B; `?s` = a NixOS service on host A. The proof names premises from two instances, each content-hashed, each certificate re-checked locally. That is SUMO-ish control: **the ontology supplies the composition, the wire supplies the premises, the checker supplies the trust.**

---

## 5. sumo-wire v0 — the semantic communication layer

### 5.1 What travels (and what never does)

| Kind | Payload | Semantics |
|---|---|---|
| `HELLO` | identity, platform, ABI levels, protocol/certificate versions, corpus pin | discovery; mismatch ⇒ reject **with reason** |
| `ATTEST` | snapshot or delta: facts + FactMeta + `completeFor` + scope + signature | observations/declarations only |
| `QUERY` / `ANSWER` | KIF query / verdict + **certificate** | explicit null and `unknown` are first-class answers |
| `PACK` | policy pack, hash, signature | fleet-wide gate input |
| `PROPOSE` / `VERDICT` | transition bundle / gated result + proof | cross-instance repair (§6) |

**Protocol invariant: the bus never carries bare derived facts.** Only axioms, observations, declarations, packs, queries, answers-with-proofs, and proposals. Derived facts travel *inside certificates* or are re-derived locally from imported premises. This prevents provenance laundering: nothing arrives as "truth" without either an attestation chain or a re-checkable proof.

### 5.2 Envelope

JSON header + canonical KIF body, content-addressed, idempotent:

```json
{ "v": "sumo-wire/0", "id": "msg-9f2c…", "kind": "ATTEST",
  "from": "inst:sha256:ab12…", "ts": 1764000000, "ttl": 120,
  "hash": "sha256:7c4e…", "sig": "ed25519:…",
  "body": { "snapshot": "snap-…", "scope": "listener",
            "completeFor": ["listener"], "kif": "(observedListener …) …" } }
```

### 5.3 FactStore — a Nix store for facts

Each instance keeps an append-only, content-addressed store: facts are immutable hash-named cells with FactMeta; a snapshot is a manifest of hashes (a *closure of facts*); TTL expiry marks **stale, never deletes** (audit). Gossip is delta-of-manifests; dedup is free; replay is safe. This replaces the eval-store/build-store paragraph with its federated analog.

### 5.4 Identity & trust

- Instance keypair (ed25519); `instanceId = sha256(pubkey ‖ platform ‖ toolchain pins)`.
- Trust = **pinned keys in `peers.kif`**, which also declares which scopes each peer may attest. No TOFU, ever.
- The bus is itself reasoned over: `peer`, `attests`, `trustAnchor` are facts; an attestation from an undeclared peer is a `roguePeer` policy violation with a proof. The federation obeys its own rules.
- Remote packs are untrusted input: on Graal they evaluate in a resource-bounded Truffle sandbox; on Nix, packs are KIF *data*, already sandboxed by eval purity. State the asymmetry honestly.

### 5.5 Federated R1 — the semantic core of the protocol

1. **Completeness is scoped and owned.** `completeFor(domain, scopeId)` can only be attested by the instance that owns the scope. A remote partial observation never yields a local `pass`.
2. **NAF is local.** A certificate step using negation must carry the scope attestation (fresh, signed, from the owner) inside the certificate. Missing/stale attestation ⇒ the receiving checker reports `unknown`, never `pass`. (This is why `spec/certificate.kif.md` adds scope attestations to the existing sumonix format.)
3. **Proof chains re-check recursively.** An `ANSWER` whose premises are remote carries their certificates by hash; the receiver re-checks the whole chain with its own zero-shared-code checker before the verdict is displayed as anything but `remote(unverified)`.
4. **Freshness is explicit.** One missed TTL ⇒ stale-but-present; two ⇒ `unknown`. Same tick discipline as the metavisor, now fleet-wide.
5. **Conflicts are facts.** Contradicting attestations are both kept; `conflict` is derivable; packs decide. Never last-write-wins.

### 5.6 Transport bindings

v0: newline-delimited envelopes over UNIX socket and HTTP+JSON, static `peers.kif` discovery — boring, debuggable, byte-stable in CI. v1: NATS JetStream subjects keyed by content hash, mDNS discovery. The semantic layer is transport-independent; bindings are sub-modules of `wire/`.

---

## 6. Worked scenario: the distributed D1

One host, compose harness: NixOS-in-podman instance + Graal JVM app instance (+ hub). Scene 06, byte-stable transcript:

```
1 · The app declares its need; the host declares its firewall
  graal-app  ATTEST: (dependsOn "com.acme.app" "services.postgresql")
                     (needsPort "com.acme.app" "5432" "host:nixos-1")
  nixos-1    ATTEST: (firewallEnabled …) (firewallTcpOption … allowedTCPPorts=[])

2 · One rule, two instances, one proof
  $ sumo query '(policyViolation com.acme.app NoFirewallAllowance)'
  (policyViolation "com.acme.app" NoFirewallAllowance)    by policyViolation#11
    (needsPort "com.acme.app" "5432" "host:nixos-1")      asserted   [graal-app, sha256:3f…]
    (firewallTcpOption "networking.firewall.allowedTCPPorts")  asserted [nixos-1, sha256:9b…]
    …
  certificate: 2 scopes, 7 steps, independently re-checked ✓ (chain: host cert ✓, app cert ✓)

3 · Repair crosses the wire as a proposal, not a command
  graal-app  PROPOSE: bundle{ edit: allowedTCPPorts += 5432, target: nixos-1 }
  nixos-1    gates locally → re-lifts → nixos-rebuild through the same gate → pass
  nixos-1    VERDICT: pass + certificate;  ATTEST: new snapshot
  graal-app  re-derives → pass, proof re-checked ✓

4 · Drift propagates with its proof
  $ systemctl stop postgresql        # on nixos-1
  nixos-1    ATTEST: (drift "services.postgresql") + completeFor unitActive
  graal-app  status: drift — (policyViolation com.acme.app DependencyNotRunning)
             remote premise re-checked ✓;  TTL lapses → unknown, never pass (R1)
```

Scenes 01–05 stay as designed (proof/tamper, capability atlas, org pages, crosswalk, gate+relaxation); 06 proves the federation. The dashboard becomes a fleet view: instances, peers, freshness, verdicts with proof chains — same byte-stable `--dump` discipline.

---

## 7. Build & CI orchestration

- `justfile` orchestrates: `flake.nix` builds the NixOS module + `kernel-nix`; Gradle (dependency verification on) builds kernel, adapters, native `sumo`/`sumo-check`; neither build system knows the other's internals — they meet at the CLI/wire boundary.
- **Conformance CI is the gate for the whole repo:**
  1. Golden fixtures → both engines → identical verdicts, byte-identical canonical certificates.
  2. Cross-implementation checker tests + 4 tamper variants, both directions.
  3. Protocol golden envelopes (hash/signature/TTL edge cases).
  4. Federation R1 suite: stale TTL ⇒ `unknown`; missing scope attestation ⇒ `unknown`; rogue peer ⇒ violation; conflicting attestations ⇒ `conflict`, both retained.
  5. Adapter kit per declared level; unsupported verbs reported *with reasons*.
  6. Scene 06 transcript byte-compared on a reused compose harness, twice.
- Matrix: linux x64/aarch64, macOS aarch64 (Graal side JVM-mode where native JFR is unavailable); the 24 h soak remains the final honesty gate, now with two peers.

---

## 8. "And others" — the adapter backlog

The 28 bootstraps were always proto-adapters; the ABI makes that literal. New platform cost = domain extension + ABI verbs + kit pass.

| Adapter | Level | Lifts / observes / gates | Effort |
|---|---|---|---|
| `linux` (systemd/proc/ss) | L1→L2 | graduate `tools/observe.sh`, `host-facts.sh` | 1–2 d |
| `k8s` | L2→L3 | manifests/Helm; watch API; admission webhook; apply | 3–5 d |
| `oci`/containers | L1 | image labels, SBOM, runtime sockets | 1–2 d |
| `maven`/`gradle` (build-only) | L0→L2 | GAV closure, licenses, CVEs; CI gate | exists in graal design, extract |
| `dbt`/SQL (B9) | L0 | DDL/manifest → lineage facts | 3–4 h |
| `openapi` (B8/B23) | L0 | schema evolution facts | 2–4 h |
| `git`/CODEOWNERS (B10/B15/B16) | L0 | ownership, hygiene, semantic grep | 1–2 h |
| `ci` (B13) | L0→L2 | pipeline order, fork secrets; pipeline gate | 1–2 h |
| `iam` (B12) | L0 | RBAC/ABAC "can alice read prod-db, why" | 1–2 h |
| `env` (B14) | L0 | .env completeness | <1 h |

L0 adapters need no daemon, no wire participation — they feed facts to any instance. That is the cheap path to breadth; runtime platforms pay for L1–L3.

---

## 9. Phased plan (acceptance-gated)

| Phase | Deliverable | DONE when |
|---|---|---|
| **A — Umbrella + contract** | repo merge; `spec/` v0; `system-core.kif` frozen; conformance kit; kernel extraction | Nix engine passes kit; Java kernel at differential parity (27 tests + corpus oracle); cross-implementation cert checks green |
| **B — FactStore + wire v0** | content-addressed store, envelopes, unix-socket binding, `peers.kif` | two instances on one host; scene 06 steps 1–2 byte-stable twice; R1 federation suite green |
| **C — Graal adapter L3** | Feature gate embeds declaration + speaks wire; JFR metavisor attests | distributed repair loop (PROPOSE→VERDICT→rebuild→ATTEST) byte-stable; tamper refused cross-substrate |
| **D — Third platform + identity** | `linux` L1 or `k8s` L2; ed25519 signed envelopes; rogue-peer rule | ABI proven by a platform written *after* the spec; unsigned/undeclared peer rejected with reason |
| **E — Fleet semantics** | pack federation, fleet dashboard, transition-bundle preconditions | one pack version gates all peers; pack rollout is a verified bundle; 24 h two-peer soak; two-arch CI |

Migration note: `sumonix` history is preserved (it becomes the umbrella or `platforms/nixos` via subtree); `sumo-graal` never ships as a separate repo — it is Phase C. TODO7's kernel port is Phase A's Java side; nothing is thrown away, the Nix engine graduates from *the* engine to *the reference* engine.

---

## 10. Honest limits & risks

- **Two engines can drift.** Mitigation is constitutional: differential CI on every commit; a verdict disagreement fails the build with both proofs attached. This is a feature (N-version trust) only while the kit is enforced.
- **Federated NAF is the sharp edge.** Scope attestations in certificates are mandatory; the R1 suite exists specifically to catch a `pass` leaking from a partial remote view. Any rule needing cross-scope negation without an owner attestation reports `unknown`.
- **Semantic drift in domain extensions.** Platform files must subclass `system-core.kif`; the kit rejects parallel vocabularies with reasons. Core changes require review + full re-conformance.
- **Gossip volume.** Delta manifests + TTL + content-hash dedup keep it bounded; a fact storm is itself observable (`attestationRate` facts) and policy-governable.
- **No distributed inference engine.** Instances reason locally over imported premises; there is no global fixpoint, no consensus, no global clock. Claims that would require one are `unknown`, not approximated.
- **Transport security is v0-boring.** Signed envelopes + pinned peers; TLS optional; NATS/mDNS later. No TOFU, no anonymous attestation, ever.

**One line:** *N platforms × one ABI × one upper domain × one wire = SUMO-ish control everywhere — every cross-platform verdict a proof any instance can re-check, every gap an explicit `unknown`, every rejection a reason.*