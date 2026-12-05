# SUMO Fabric — one semantics, many substrates

**Design spec: a single repository giving SUMO-grade control over NixOS, GraalVM, and arbitrary future platforms, with a proof-carrying semantic mesh between instances.** Working name `sumo-fabric`; `platforms/nix` is today's sumonix, `platforms/graal` is the sumo-graal spec, and both become thin citizens of one architecture.

---

## 0. The three ideas that make this elegant

The existing codebase already contains the whole architecture in embryo. We generalize three things it already does:

1. **Declarations synthesize behavior.** `synthesize.nix` already turns `TransitiveRelation` / `subrelation` / `inverse` / `domain` declarations into Horn rules. Generalize once more: *rules, lifters, codecs, repair edits, CLI verbs, reachability metadata, docs, and tests are all projections of one declarative core.* Platforms differ only in **where their truth lives** (Nix option paths, JSON pointers, K8s field paths) and **when their build moment is** (eval, image analysis, admission, CI). Everything else is shared or generated.

2. **A proof certificate is already a protocol message.** The trust anchor — "a separate checker with zero shared code can re-run this" — is exactly what cross-platform communication needs. The mesh invents no new trust machinery: **proof-carrying facts**, content-addressed, re-checked on receipt. A lying peer is a tampered certificate, and tampering is *already refused by design*. Federation is the checker culture scaled out.

3. **The metavisor is a functor.** Declared-vs-observed is platform-agnostic: NixOS (config vs. systemd), GraalVM (metadata vs. JFR), Kubernetes (spec vs. status), Terraform (plan vs. state). Implement the tick **once** over an abstract `(declared, observed, attestations)` triple; each platform instantiates it with sensors. Same for the gate: **one function, many doors** — `gate(facts, rules) → verdict × proof`, enforced by a Nix assertion, a native-image `Feature`, an admission webhook, or a CI exit code. Same for repair: **one ranking, many lenses**.

The constitution of the system is not any engine. It is the **spec + corpus + conformance suite**. Engines are plural *on purpose* — the "zero shared code" requirement becomes the architecture's backbone rather than a constraint.

---

## 1. Repository layout

```
sumo-fabric/
├── spec/                      # THE common module — language-neutral, versioned, hash-pinned
│   ├── kif.grammar            #   SUO-KIF term grammar
│   ├── factmeta.md            #   envelope: sourceClass, TTL, snapshotId, contentHash, origin
│   ├── proof-format.md        #   certificate format (today's proof.kif, formalized)
│   ├── mesh-protocol.md       #   performatives, framing, scoping rules (§5)
│   └── platform-contract.md   #   the five verbs every platform implements (§3)
├── corpus/                    # pinned SUMO (sumo.full/, sumo.tests/ — byte-identical, SHA-256)
│   ├── sumo-core.kif          #   common domain: Artifact, Service, Listener, Agent, Host…
│   ├── rules.kif              #   fleet-level policies (NoCriticalRunningCVE, licenses, …)
│   └── alignments/            #   crosswalks between platform domains, explicit nulls
├── kernel/                    # reference engine (Java 25) + INDEPENDENT checker (zero shared code)
│   ├── engine/  proof/  check/
│   └── dist/                  # native CLI binaries per OS/arch; jar; optional C-ABI shared lib
├── codegen/                   # declarations → artifacts (§4); round-trip laws tested in CI
├── platforms/
│   ├── nix/                   # lift-config lenses, module, in-eval evaluator, build-moment door
│   ├── graal/                 # metadata/flags/GAV lenses, SumoGateFeature, JFR metavisor
│   ├── linux/                 # plain systemd/proc/ss observer (factored out of nix; reusable)
│   ├── k8s/                   # API lenses, admission door, operator metavisor (the "others" proof)
│   └── ci/                    # GitHub Actions door; OSV/SPDX audit (caches carried over)
├── mesh/                      # semantic communication layer (§5): performatives, transports, peers
├── conformance/               # golden corpus, tamper suite, cross-engine matrix, byte-stable transcripts
├── data/                      # org/, hf/, pyai/ — breadth demos, engine-agnostic, unchanged
└── demo/                      # the fleet demo: one query, three platforms, one re-checkable answer
```

**What is common:** the spec, the pinned corpus, fleet rules, the kernel + checker, the codegen, the mesh, the conformance suite, the OSV/SPDX caches, the demo data. **What is per-platform:** lenses (mostly generated), sensors, one enforcement door, one conservative domain extension. Hand-written platform code should be *small and boring*; if a platform needs clever code, the abstraction is wrong.

**Polyglot build, one artifact graph:** Gradle builds the kernel and native binaries; a nixpkgs derivation *packages the same kernel binary* (Nix stops being an implementation language and becomes a distribution channel); each platform consumes **versioned, hash-pinned artifacts** of `kernel + corpus + spec`. Compatibility is a content hash, not a vibe.

---

## 2. The semantic core: one ontology, conservative extensions

`sumo-core.kif` places the fleet vocabulary under SUMO: `Artifact`, `Service`, `DeclaredService`, `Listener`, `Process`, `Agent`, `Host`, `Advisory`, `License`. Each platform domain is a **conservative extension** — it may add subclasses and relations but never redefine core terms:

```
(subclass NixPackage Artifact)        (subclass MavenArtifact Artifact)
(subclass SystemdUnit DeclaredService) (subclass K8sDeployment DeclaredService)
(subclass NativeImage Artifact)
```

The payoff is the SUMO payoff: **a policy written once at the core level applies everywhere by subsumption.** `(policyViolation ?x NoCriticalRunningCVE)` fires against a nixpkgs derivation, a Maven GAV, and a container image with the *same rule*, because all three are `Artifact`s. Platform-specific rules (G-R1 unreachable reflection, Nix firewall contradictions) live in their own domains and only fire on their own facts.

Alignment between platforms uses the existing crosswalk machinery (scene 04): typed mappings with **explicit nulls** — an unmapped concept is "I don't know," never a silent negative. `(conservativeExtension nix-domain sumo-core "sha256:…")` is itself a fact, so compatibility is *reasoned about*, not assumed.

---

## 3. The platform contract: five verbs

Every platform submodule implements exactly this SPI (spec'd in `platform-contract.md`):

| Verb | Signature | Nix | Graal | K8s |
|---|---|---|---|---|
| `lift` | declared source → facts + provenance | `nixosConfig` → option paths | metadata JSON / flags / GAV → pointers | manifests → field paths |
| `observe` | sensors → facts + **attestations** (TTL, `completeFor`) | systemd, `/proc`, `ss` | JFR stream, `jcmd`, `/proc` | API watch, status |
| `door` | enforce verdict at the platform's **build moment** | eval assertion + build check | `Feature` in `duringAnalysis` | admission webhook |
| `edit` | candidate → single patch (inverse lens) | option assignment | JSON-pointer / flag edit | manifest patch |
| `describe` | self-facts: engine id, corpus pin, rule hashes, scopes offered | ✓ | ✓ | ✓ |

Everything else — fixpoint, stratification, proofs, relaxation menu, repair *ranking*, drift logic, mesh — is common. **A new platform is a lens pack + sensors + one door.** That is the extensibility claim, and Phase F4 tests it by building K8s support and counting the hand-written lines.

### The Nix-eval crux, handled honestly

Nix eval cannot run subprocesses, which is why sumonix implemented the engine *in* Nix. Three options, chosen per maturity:

- **Now:** keep the pure-Nix evaluator as a *platform-local pre-gate* (fast, pure, catches contradictions at eval). It is conformance-bound and its proofs are re-checked by the reference checker — it is demoted from "the engine" to "one certified implementation."
- **Authoritative gate at build moment:** the system derivation's build runs `sumo gate` (kernel binary) as a check phase; violation ⇒ build fails with the proof. **No IFD needed** — the gate runs when the derivation *builds*, not when it evaluates.
- **Endgame option:** IFD (`import` of a derivation that runs the kernel) if eval-time authority is ever required; the cache/purity costs are stated, not hidden.

Note the symmetry this produces with Graal: *every platform gets a cheap local pre-gate and an authoritative kernel gate at its native build moment* — `sumo gate` CLI ↔ `Feature`; Nix eval assertion ↔ build-phase check; K8s client-side lint ↔ admission webhook. One pattern, three doors.

---

## 4. Metaprogramming: the ontology compiles

This is the elegance engine. One declarative source, many checked projections:

| Declaration (KIF, in `corpus/` + `bindings/`) | Generated artifact |
|---|---|
| `(domain vulnerable 1 Artifact)` `(domain vulnerable 2 Advisory)` | fact shape validators (Java sealed types; Nix `well-typed` checks) |
| `(instance dependsOn TransitiveRelation)` | Horn rules (already: `synthesize.nix`) — **in every engine** |
| `(lensBinding servicePort graal "…/reflect-config.json#/…" json)` | lifter **and** parser **and** printer **and** repair edit template |
| `(lensBinding servicePort nix "services.postgresql.settings.port" option)` | Nix lifter + option-path provenance + single-option patch |
| relation inventory + fact shapes | wire codecs, CLI verbs, `--json` schemas, docs, conformance fixtures |
| fact shapes (Graal binding) | **native-image reachability metadata** — the Graal platform's closed-world config is *produced by the semantic core*. Dogfooding as architecture. |

Three tricks make this robust rather than clever:

1. **Lenses are bidirectional.** A binding declares how a fact is read from a platform artifact; the *inverse* is the repair edit. `repair` stops being per-platform code: it ranks single-lens edits and re-lifts through the same generated lens. The D1/G1 repair scenes fall out of the lens structure for free. Algebraic laws — `parse ∘ print = id` on the corpus, `lift ∘ edit = id` on fixtures — are CI tests. **Generators are trusted only up to their round-trip laws.**

2. **Exhaustiveness as a tripwire.** Terms are sealed ADTs in the Java kernel (`Sym | Str | Num | Var | Form`); every consumer pattern-matches exhaustively, so adding a term form is a *compile error everywhere* — the metaprogramming equivalent of "no silent drops." In Nix, the generated `well-typed` gate plays the same role at eval.

3. **Phantom source-classes.** The type system distinguishes `Raw`, `Observed`, `Derived`, `CertifiedForeign` facts; APIs that need attested facts cannot accept raw ones. R1 ("never a false pass") becomes partially a *type error*, not just a discipline. NAF requires a scope token proving `completeFor` — you cannot negate outside an attested-complete domain, locally or across the mesh.

The codegen itself is small, deterministic, and its output is committed (byte-stable, diffable, reviewable) — generated code is a build artifact you can read, not magic.

---

## 5. The mesh: a semantic communication layer

Instances (a NixOS metavisor, a JVM metavisor, a K8s operator, a CI gate) speak one protocol. Content language: **KIF**. Envelope: **FactMeta + origin + scope**. Trust: **re-derivation**.

### Performatives (small, FIPA-shaped, SUMO-grounded)

| Performative | Payload | Receiver obligation |
|---|---|---|
| `assert` | facts + FactMeta + origin | admit as `observed-foreign` only with attestation; else quarantine |
| `ask` | query pattern + scope | answer `tell` or `refuse` — never silence-as-no |
| `tell` | answer + **proof certificate** (by hash) | **re-check with local independent checker before admitting** |
| `refuse` | reason (unsupported form, pin mismatch, scope gap) | surface the reason; honesty of rejection, wire-level |
| `attest` | `completeFor`, TTL, snapshotId | scope foreign NAF; expiry ⇒ `unknown` |
| `notify` | drift/violation event + proof (subscription) | same re-check as `tell` |
| `propose` / `accept` | transition bundle (preconditions, edits, simulated verdict) | verify by re-lift before applying |

Frame example (JSONL over stdio / Unix socket / TLS / NATS — transport is pluggable, semantics are not):

```json
{"performative":"tell","origin":"nix:host-a","snapshot":"snap-7f3a","ttl":30,
 "content":"(vulnerable openssl CVE-2026-9999)",
 "proof":"sha256:9c1e…","sourceClass":"derived","sig":"ssh-ed25519:…"}
```

Big payloads (proofs, snapshots) are **content-addressed blobs**: fetch by hash, verify on receipt. Signatures authenticate *origin*; the certificate establishes *truth*. They are different jobs and the protocol keeps them separate.

### The four semantic rules that make it robust

1. **Proof-carrying facts.** A foreign fact enters your derivable universe only as `certified-foreign`, with its origin chain and re-check verdict attached. Your proofs then cite foreign premises *by hash* — a fleet answer is one certificate per origin, each independently re-runnable. A lying peer reduces to a tampered certificate: **the existing tamper tests are the mesh's security tests.**
2. **Scoped NAF.** "No rogue listener" is only meaningful within a fresh `completeFor listener` attestation for *that* host. Cross-platform negation without a received attestation ⇒ `unknown`, never `false`. R1 is the federation's core safety property, and TTLs make staleness explicit (one missed tick = stale, two = unknown — unchanged from sumonix).
3. **No global fixpoint.** Distributed Datalog is a research tar pit; we refuse it. Queries are **scoped** (`ask` carries a scope: host, platform, fleet-union); answers are unions of locally-derived, proof-carrying results. Conflict (two origins, contradictory facts) is a first-class verdict with *both* proofs — never a silent merge.
4. **Handshake by self-description.** Peers exchange `describe` facts: engine id + version hash, corpus pin, rule-set hashes, supported performatives, scopes offered. Pin mismatch ⇒ `refuse` with reason, or proceed only where a declared `conservativeExtension` covers the query. Compatibility is negotiated by reasoning, not by hope.

### The mesh watches itself (dogfooding)

`Peer ⊑ Agent`, `Message ⊑ CommunicationAct` in sumo-core; performatives are SUMO actions. So the metavisor applies the *same rule shapes* to the fabric: `roguePeer` (undeclared participant — the `rogueListener` rule, generalized), `stalePeer` (TTL lapse), `conflict` (contradictory origins). **The mesh is just another system under SUMO control**, observed and gated by the semantics it carries. The fleet dashboard is the existing TUI, one scope wider.

---

## 6. Robustness: conformance is the constitution

Multi-engine federation without N teams works only if the spec is executable:

- **Conformance suite** (`conformance/`): the 5,505-form corpus oracle, the 27 engine tests, golden proofs, the four tamper variants, byte-stable transcripts — every engine (Java kernel, Nix evaluator, any future one) must pass all of it, every commit.
- **Cross-engine matrix:** every engine re-checks every *other* engine's certificates in CI. N-version verification anchored on proofs, not on trust.
- **Chaos peers:** partition, staleness, a deliberately lying peer, a pin-mismatched peer — each must produce `unknown`/`refuse`/`conflict` with reasons, byte-stable. These are the mesh's D1 tour.
- **Round-trip laws** for all generated code (§4), and **generated-artifact ratio** as an architecture metric: if hand-written platform code grows, the abstraction is leaking.

---

## 7. Phased plan

| Phase | Deliverable | DONE when |
|---|---|---|
| **F0 — Extract the constitution** | `spec/`, `corpus/`, `conformance/` from both repos; Java kernel + Nix evaluator both conformant | cross-engine matrix green; `proof.kif` semantics byte-comparable; pins identical |
| **F1 — Codegen v0** | bindings → lenses, codecs, validators, repair edits; Graal + Nix on generated lenses | round-trip laws in CI; repair scenes reproduce with *zero* hand-written per-platform repair code |
| **F2 — Mesh, host-local** | stdio/Unix-socket `ask/tell/attest/refuse` + proof re-check on receipt | fleet demo: one query, Nix + Graal answers, one certificate per origin, tamper refused |
| **F3 — Mesh, fleet** | TLS/NATS transport, subscriptions, conflict verdicts, mesh metavisor | chaos-peer suite byte-stable; `roguePeer`/`stalePeer` proven in journal |
| **F4 — Third platform (K8s)** | lenses + admission door + operator metavisor, mostly generated | the platform recipe holds: hand-written LOC bounded and reported; spec-vs-status drift proven |
| **F5 — Embedding forms (optional)** | C-ABI shared library from the native kernel (`native-image --shared`), WASM spike, Truffle KIF | each form passes the same conformance suite; edition limits stated (sandbox/isolates need Oracle GraalVM [[35]]; native JFR gaps unchanged [[10]]) |

---

## 8. Honest limits, stated not hidden

- **Two engines cost parity maintenance.** Mitigation: codegen shrinks the hand-written surface to the fixpoint core; conformance makes drift a build failure, not a surprise. The Nix evaluator may eventually be retired to "pre-gate only" — that is a feature, not a loss.
- **No distributed fixpoint.** Scoped queries with proof-carrying unions only. Transitive fleet-wide derivation in one shot is explicitly out of scope until someone proves it safe.
- **The mesh adds staleness and partitions.** TTL + `unknown` is the answer; a partitioned fleet reports partial knowledge with reasons, never a confident global `pass`.
- **Codegen is a trust surface.** Bounded by committed output, round-trip laws, and review — not by faith in the generator.
- **K8s/Terraform doors are designs, not implementations.** F4 exists precisely to falsify the platform contract cheaply.

---

**One sentence:** *the spec, corpus, and conformance suite are the platform; engines are certified plugins; platforms are lenses plus one door; and the mesh is just proof-carrying KIF between checkers that already know how to refuse a lie.*