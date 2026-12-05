# SUMO Fabric

**One constitution, many engines. One store, many platforms. One wire, many instances — if you need them.**

Specification v1.0 · 2026‑11‑26 · supersedes `sumo_os1–4`
Repository: `sumo` · Drop‑in as `TODO8.spec.md`

---

## 0. Thesis and decisions

### 0.1 Thesis

`sumonix` proved a loop on one platform: **declare → lift → gate → observe → derive → drift → repair → re‑gate**, with a re‑checkable proof at every ground verdict. That loop is platform‑independent. What differs per platform is only *what gets lifted*, *where the gate hooks in*, and *what actuation means*.

The system is built from **one object and one operation**:

> **Object** — a content‑addressed fact with immutable provenance.
> **Operation** — re‑check a certificate with a checker that shares zero code with the producer.

Everything else is composition. A platform is a *lens* producing facts. A gate is a *query whose answer must be a proof*. Repair is an *inverse lens plus a re‑gate*. Drift is a *query over a declared/observed pair*. Federation is *claims and certificates crossing a wire*.

**The valuable core is the certificate, not the wire.** A single instance that can explain and defend every verdict is a complete product. Federation is an optional module built on the same trust anchor, justified only when a policy genuinely spans owners.

### 0.2 The boundary rule

> **Gates are local and reproducible. Federation is claimed and asynchronous.**
> Pure Nix eval and closed‑world native‑image builds perform no network I/O and must not pretend to. Remote truth enters a gate only as a pinned, hashed, signed artifact — the `flake.lock` pattern generalized. Live federation happens at the agent layer, outside the gate.
> **The wire feeds the store. The store feeds the gate.**

Anyone claiming a "live federated build gate" is selling a false pass.

### 0.3 Decisions taken (and why they differ from the drafts)

| Decision | Rationale |
|---|---|
| **`attest` splits into `claim` (act) and `belief` (state)** | The drafts used one word for the sender's speech act, the receiver's epistemic state, a certificate leaf form, a trust class, and a domain relation. Two words with distinct jobs replace five overlapping uses. §1 |
| **Completeness is always a *belief*, never *proved*** | You cannot re‑derive someone else's sensor coverage. The drafts required `completeFor` to be "local or rechecked," which makes all cross‑scope negation permanently `unknown`. Fixed, and the verdict now says so out loud. §5.4 |
| **Cross‑engine parity is tiered** | Verdict + certificate *equivalence* is normative; byte identity is specified and achievable but gated per engine‑pair, not a day‑one blocker. §7.3 |
| **Round‑trip laws are semantic, not byte‑level** | `lift ∘ edit = id` fails on real artifacts with comments, anchors and defaults. Byte preservation becomes an *edit‑locality* requirement. §10.2 |
| **The core is versioned, not frozen** | A frozen upper domain across versatile domains either stays too thin or gets violated. Conservative extensions + deprecation windows instead. §4.2 |
| **Deployment modes; the wire is optional** | Mode S (single instance) is a first‑class product. Cross‑org federation is explicitly out of scope. §3.3 |
| **7 wire performatives, not 14; `VERDICT` removed** | A verdict is a local object; on the wire it travels inside a certificate. Removing the message kind removes a provenance‑laundering vector. §12.2 |
| **Risk‑ordered phases with kill criteria** | The drafts scheduled the riskiest assumptions last. Spikes come first, and each phase states what would make us stop. §18 |

---

## 1. Claim, belief, proof

Three nouns, three jobs. This distinction is load‑bearing throughout the specification.

| Term | Whose | What it is | Defeasible? |
|---|---|---|---|
| **Claim** | the sender | A signed statement about a scope the sender owns, carrying FactMeta and optionally a certificate. A speech act you can be held to. | The claim is immutable; its *standing* is not |
| **Belief** | the receiver | What the local instance holds after evaluating a claim: a fact plus a **grade**, a basis, and a freshness horizon. | Yes — by expiry, conflict, or supersession |
| **Proof** | anyone | A certificate re‑runnable by an independent checker. Establishes that a conclusion follows from stated premises. | No, relative to its pins |

**A claim is not a belief until intake accepts it. A belief is not knowledge.** Signatures authenticate *origin*; certificates establish *entailment*; neither manufactures observation.

**Belief is an epistemic grade, not a modal operator.** There is no belief logic here — no introspection, no KD45, no nested belief reasoning. A belief is a record with a grade field and recorded grounds. The word is chosen for honesty, not for formal machinery.

**External formats keep their names; ours do not follow them.** An OCI/in‑toto "attestation" arrives here as a *claim*, graded like any other.

Vocabulary map from the drafts: `ATTEST` → `CLAIM`; `(attested …)` leaf → uniform `(leaf …)` with `origin`; trust class `attested` → belief grade `believed`; `requiredTrust` → `requiredGrade`; relation `attests` → `claims`; "attestation ≠ observation" → "belief ≠ knowledge."

---

## 2. Invariants

Non‑negotiable. The conformance kit (§14) makes each executable.

| ID | Name | Statement |
|---|---|---|
| **R1** | Never a false pass | A `pass` requires every load‑bearing leaf to meet its policy's `requiredGrade`, and every negation to rest on a fresh, owner‑authorized completeness claim. Absence of evidence is `unknown`, never `pass`. |
| **R2** | Trust anchor | Every ground verdict carries a certificate re‑checkable by an independent checker sharing **zero code** with the producer, including its own KIF reader. |
| **R3** | Immutable provenance | `sourceClass` never upgrades through transport or derivation. `fixture` never becomes `observed`. A belief's grade is assigned by the receiver and never mutates the source class. |
| **R4** | Determinism | Canonical printing, fixed orderings, LF, `observedAt=0` for fixtures, `proofId = sha256(canonical certificate)`. Same engine, same inputs, same bytes, twice. |
| **R5** | Honesty of rejection | Every refusal names a reason. `unknown`, `unsupported`, `null` are first‑class. Silence is never "no." |
| **R6** | No silent coercion | Corpus / core / pack / wire pin mismatch ⇒ `REFUSE` with reason, or an explicit null. Never guess a mapping. |
| **R7** | Scoped completeness | `completeFor(domain, scopeId)` may be claimed only by the owner of the scope. NAF is local; cross‑scope negation requires an embedded owner claim. |
| **R8** | Weakest leaf | A verdict is exactly as strong as its weakest load‑bearing leaf, **and it says which leaf and why**. A grade shortfall, missing completeness claim, expiry, or partition ⇒ `unknown(reason)`. |
| **R9** | No bare derived facts on the bus | The wire carries claims, queries, answers‑with‑certificates, refusals and blobs. Derived facts travel *inside certificates* or are re‑derived locally. No verdict travels as a trusted message. |
| **R10** | Gates are offline | §0.2. The wire feeds the store; the store feeds the gate. |
| **R11** | Actuation is local | A transition bundle is verified and applied only by the instance owning the target. The wire proposes; it never remotely executes. |
| **R12** | Conflicts are facts | Contradicting beliefs are both retained; `conflict` is derivable with both bases; packs decide. Never last‑write‑wins. |
| **R13** | Explicit freshness | `age ≤ ttl` fresh; `ttl < age ≤ 2·ttl` stale‑but‑present; `age > 2·ttl` ⇒ `unknown`. Skew beyond declared bounds ⇒ stale. |
| **R14** | No global fixpoint | No distributed inference, no consensus, no global clock. Claims requiring a global fixpoint are `unknown`, not approximated. |
| **R15** | Pinned identity | ed25519 instance keys pinned in `peers.kif` with per‑scope authorization. No TOFU, no anonymous claims, ever. |

---

## 3. Architecture

### 3.1 Five planes

```
                  CONSTITUTION  (language-neutral, hash-pinned)
     spec/ · corpus/ (SUMO pin, SUMO-CORE, rules, crosswalks, packs, caches)
                         conformance/  ← THE EXECUTABLE CONTRACT
                                     │
                  KERNEL = semantics + engines + independent checker
                  (pure-Nix engine · Java/native reference · future engines)
                                     │
                  STORE  = content-addressed facts · beliefs · manifests · blobs
                  append-only · expiry marks stale, never deletes
                                     │
     ┌──────────────┬──────────────┬─┴────────────┬──────────────┐
     │ platforms/   │ platforms/   │ platforms/   │ platforms/   │
     │ nixos        │ graal        │ k8s / linux  │ oci / dbt /  │
     │ lens·sensor  │ lens·sensor  │ lens·sensor  │ iam / ci / … │
     │ door·actuator│ door·actuator│ door·actuator│ (lift-only)  │
     └──────┬───────┴──────┬───────┴──────┬───────┴──────┬───────┘
            │ agent        │ agent        │ agent        │ feed
            └──────────────┴──── WIRE ────┴──────────────┘
                 claims · queries · certificates · proposals
                        (OPTIONAL — see modes below)
```

### 3.2 What is shared

1. **Resources** — pinned SUMO corpus, versioned core, crosswalks, policy packs, OSV/SPDX caches, golden fixtures and transcripts.
2. **Contract** — FactMeta, certificate format, adapter ABI, lens bindings, wire protocol. Schema + KIF, versioned, enforced by conformance.
3. **Implementations where practical** — one canonical kernel reused by most adapters; the pure‑Nix engine remains a conforming second implementation.

**The contract, not the language, is the architecture.** This is already the repo's culture: `proof-check.nix` shares zero code with the engine; `bags.nix` is cross‑checked against a separate Python reader.

### 3.3 Deployment modes

The wire is a module you may legitimately never build.

| Mode | Shape | Wire | Justification |
|---|---|---|---|
| **S — Single instance** | One kernel, one store, one or more platforms, one owner | none | **The default product.** Explainable gates, drift, repair, audit. Complete and useful alone. |
| **C — Colocated cell** | 2+ instances, one owner, one host or cluster | host‑local | Facts *could* be centralized. The wire earns its keep through provenance separation and independently‑gated actuation, not necessity. |
| **F — Federated** | Multiple owners, one organization | required | Policies no single instance can state. Requires `peers.kif` governance — an organizational commitment, not just code. |
| **X — Cross‑org** | Multiple organizations | **out of scope v1** | Demands shared ontology governance and key pinning between parties who will not grant them. Named as a non‑goal rather than implied as a feature. |

**Mode S must never be a degenerate case.** Every capability that makes sense locally works locally, with no wire, no peers, no keys.

---

## 4. The semantic core

### 4.1 SUMO‑CORE

`corpus/core/` places the shared vocabulary under pinned SUMO.

**Classes**
```
Artifact  Service  DeclaredService  NetworkService  Process  Host  Agent  Peer
Listener  Socket  User  Identity  Secret  File  Capability  Dependency
Advisory  License  Version  Policy  Scope  Snapshot  Claim  Belief  Transition
Message ⊑ CommunicationAct        Peer ⊑ Agent
```

**Relations**
```
dependsOn  provides  listensOn  runsAs  declaredRunning  observedRunning
observedListener  runningArtifact  vulnerable  drift  conflict
completeFor  freshSnapshot  peer  claims  requiredGrade  policyViolation
subclass  equivalent  subrelation  inverse  domain  conservativeExtension
```

### 4.2 Versioned, not frozen

The core carries a version and a content hash. It **will** grow — describing federation alone added `Scope`, `Claim`, `Belief`, `Transition`.

- **Additions** (new class, new relation, new subclass hook) are minor versions. Existing conclusions are unaffected.
- **Removals or redefinitions** are major versions and require a written migration plus full re‑conformance.
- **Deprecation window**: one minor version minimum, with a derivable `deprecatedTerm` fact so consumers can gate on it.
- Every crosswalk, pack and certificate pins the core version it was built against.

Calling core drift a "constitutional crisis" was rhetorical and counterproductive. The discipline is conservative extension plus versioning, not immobility.

### 4.3 Conservative extensions

A platform domain may add subclasses and relations; it may never redefine core terms.

```lisp
(subclass NixosService    Service)         (subclass NixPackage     Artifact)
(subclass SystemdUnit     DeclaredService) (subclass MavenArtifact  Artifact)
(subclass NativeImage     Artifact)        (subclass K8sDeployment  DeclaredService)
(subclass DbtModel        Artifact)
(conservativeExtension nix-domain sumo-core "2.1" "sha256:…")
```

Compatibility is a *fact*, so it is reasoned about rather than assumed. The conformance kit enforces the subclass rule: an adapter inventing a parallel `Listener` fails with a reason. Platform‑specific predicates (firewall option paths, `-H:` flags, `NetworkPolicy` fields) stay in platform files and fire only on their own facts.

### 4.4 Crosswalks — and an honest accounting

Platform vocabularies map to core through typed crosswalk rule sets, hub‑and‑spoke, with **explicit nulls** where no mapping exists.

The N×M claim, stated correctly: you get **N adapters + N crosswalks + 1 versioned core**, not N mappings for free. The semantic difficulty *moves* into the crosswalks and the core; it does not vanish. What you buy is that mappings become hub‑shaped, reviewed, versioned and testable instead of pairwise and ad hoc — and that the core becomes a single, visible governance bottleneck rather than N² invisible ones.

Crosswalks are lossy by construction. The federation's "I don't know" is a feature.

### 4.5 The payoff

```lisp
(=> (and (dependsOn ?a ?s) (declaredRunning ?s ?path) (drift ?s))
    (policyViolation ?a DependencyNotRunning))
```

`?a` = a Graal image on host B; `?s` = a NixOS service on host A. One rule, two instances, one proof naming premises from both. Likewise `NoCriticalRunningCVE` fires against a nixpkgs derivation, a Maven GAV and a container image, because all three are `Artifact`s.

These are policies no single platform can state. They are also the only policies that justify Mode F.

---

## 5. Facts, claims, beliefs

### 5.1 FactMeta

`spec/factmeta.schema.json` is normative. Every fact carries:

| Field | Meaning |
|---|---|
| `sourceClass` | `fixture \| declared \| observed \| derived` — **immutable** (R3) |
| `origin` | `local` or `inst:sha256:…` |
| `scopeId` | owning scope (host, cluster, namespace, repo, org unit) |
| `snapshotId` | manifest hash of the claim's fact set |
| `observedAt` | source clock; `0` for fixtures and pure declarations |
| `ttl` | freshness horizon, seconds |
| `contentHash` | `sha256(canonical bytes)` |
| `sig` | ed25519 over canonical bytes; mandatory for foreign claims |
| `provenance` | option path / JSON pointer / field path / file:line |
| `pins` | corpus, core version+hash, rule set, pack hashes |

Snapshot‑level: `completeFor[]` — the completeness claim (§5.4).

### 5.2 Two orthogonal axes

- **sourceClass** — *what kind of claim is this?* Immutable, travels unchanged.
- **grade** — *what did I establish about it?* Assigned by the receiver, per belief.

| Grade | Established by | Notes |
|---|---|---|
| `proved` | Local derivation with a certificate, **or** a foreign certificate re‑checked by the local independent checker | Strongest |
| `believed` | Valid signature + pinned peer + scope authorization + hash match + freshness; **no re‑derivation** | The normal grade for foreign observation |
| `assumed` | Fixture or explicit hypothesis | Admissible only in runs marked `fixture` or `simulation`; can never support a production `pass` |

Order: `proved > believed > assumed`. Rejected claims produce **no belief**.

### 5.3 Belief intake

```
intake(claim, peers, store, policy):
  1. wire version + corpus/core/pack pins        → mismatch: REFUSE(reason); no belief
  2. contentHash over canonical bytes            → mismatch: REJECT(tampered); journal
  3. signature; resolve origin to pinned peer    → unknown peer: REJECT + roguePeer fact
  4. peer authorized for claim.scope             → no: REJECT + roguePeer fact
  5. freshness (age vs ttl + skew bound)         → expired: no belief, UNKNOWN(stale)
                                                 → stale band: admit, mark stale
  6. certificate present?
       re-check with local independent checker (§6.3)
         success → grade = proved
         failure → REJECT(proofRejected); journal; no belief
     absent    → grade = believed
  7. record Belief{fact, sourceClass unchanged, origin, grade, basis,
                   snapshot, ttl, hash, sig}
  8. contradiction with an existing belief?      → keep BOTH; derive conflict; packs decide
```

**Beliefs are never upgraded in place.** Later re‑checking creates a *new* belief at `proved`, superseding by snapshot; the prior belief is retained for audit. Immutability all the way down.

**Rejection produces evidence, not belief.** A refused claim yields a journal entry and possibly a `roguePeer` or `conflict` fact — never a holding.

### 5.4 Why completeness is always a belief

This is the sharpest consequence of the rename, and it corrects a defect in the drafts.

`completeFor(listener, host-7)` is a claim about **sensor coverage**: "I looked everywhere in this scope and this is all there is." A remote receiver cannot re‑derive that. There is no certificate that establishes another instance's coverage; re‑checking a proof of coverage would require observing the scope yourself, at which point it is your scope.

Therefore:

- **Local completeness** can be `proved` — you ran the sensors.
- **Foreign completeness** is at best `believed`, and its acceptability rests on *structural* grounds: the claimant is the pinned owner of that scope, the claim is signed, fresh, and scope‑matching.
- The drafts' rule "`completeFor` must be local or rechecked" would make every cross‑scope negation permanently `unknown`. That is corrected here.

Default policy:

```lisp
(requiredGrade completeFor  believed)   ; plus: owner-authorized, fresh, scope-matching
(requiredGrade advisory     believed)
(requiredGrade observedRunning believed)
(requiredGrade policyViolation proved)  ; our own conclusions must be derived
```

A high‑assurance pack may raise `requiredGrade(completeFor)` to `proved`. The consequence is honest and immediate: **cross‑scope negation becomes `unknown`**, and the verdict names the reason. That dial is the tradeoff between reach and assurance, exposed rather than hidden.

Every federated `pass` therefore displays its basis:

```
pass  ·  weakest grade: believed  ·  rests on: completeFor(listener, host:nixos-1)
         claimed by inst:sha256:9b… (owner ✓, fresh ✓, age 34s / ttl 120s)
```

### 5.5 Phantom source classes

The Java kernel distinguishes `Raw`, `Declared`, `Observed`, `Derived`, `Foreign` at the type level; APIs requiring graded facts cannot accept raw ones. NAF requires a **scope token** carrying an accepted completeness belief. You cannot negate outside a complete scope, locally or across the wire — R1 becomes partly a type error rather than only a discipline. The generated Nix `well-typed` gate plays the same role at eval.

### 5.6 Canonicalization

Canonical KIF (fixed printer, deterministic ordering, LF) inside canonical JSON (sorted keys, no insignificant whitespace). `contentHash = sha256(canonical bytes)`. Large payloads are content‑addressed blobs fetched by hash and verified on receipt.

---

## 6. Certificates

### 6.1 Format

`spec/certificate.kif.md` is normative. One uniform leaf form; origin distinguishes local from foreign.

```lisp
(certificate
  (goal (policyViolation "com.acme.app" NoFirewallAllowance))
  (verdict violation)
  (pins (corpus "sha256:…") (core "2.1" "sha256:…")
        (rules "sha256:…") (packs "sha256:…"))
  (leaves
    (a1 (needsPort "com.acme.app" 5432 "host:nixos-1")
        (origin "inst:sha256:3f…") (source declared) (snapshot "snap-…")
        (hash "sha256:3f…") (sig "ed25519:…") (grade believed))
    (a2 (firewallTcpOption "networking.firewall.allowedTCPPorts" ())
        (origin local) (source declared)
        (provenance (option "networking.firewall.allowedTCPPorts")) (grade proved)))
  (scopeClaims
    (sc1 (completeFor firewall "host:nixos-1")
         (owner "inst:sha256:9b…") (snapshot "snap-…")
         (observedAt 1764000000) (ttl 120)
         (hash "sha256:9b…") (sig "ed25519:…") (grade believed)))
  (steps
    (s1 (firewallClosed "host:nixos-1" 5432)
        (by firewallClosed#3) (from a2 sc1) (round 1))
    (s2 (policyViolation "com.acme.app" NoFirewallAllowance)
        (by policyViolation#11) (from a1 s1) (round 2)))
  (weakestGrade believed)
  (weakestLeaf sc1)
  (proofId "sha256:7c4e…"))
```

Foreign leaves may embed a certificate by hash, enabling recursive re‑check and promotion to `proved`.

### 6.2 Canonical proof selection (normative)

Datalog's least fixpoint is unique; a fact's *proof* is not. To make byte identity achievable rather than aspirational, proof selection is specified:

1. Rules are totally ordered by rule id `name#n`, where `n` is the index within a hash‑pinned rule file.
2. Stratified semi‑naive evaluation. Within a stratum, iterate rounds to fixpoint.
3. Within a round, apply rules in rule‑id order.
4. Within a rule, consider premise tuples in lexicographic order of their canonical serialization.
5. **First derivation wins.** Later derivations of the same fact are discarded.
6. A proof node is `(fact, rule-id, round, premise-refs)` with premise refs in canonical id order.
7. `proofId = sha256(canonical certificate bytes)`.

This is *first‑derivation‑under‑fixed‑orderings*, not minimal‑proof search. Cost is the cost of evaluation. We explicitly do not search for smallest or lexicographically minimal proofs.

### 6.3 Re‑check algorithm

```
recheck(cert, policy, store, peers):
  1. pins vs local corpus/core/rules/packs       → mismatch: REFUSE(reason)
  2. proofId = sha256(canonical(cert))           → mismatch: TAMPER
  3. for each leaf:
       local  → resolve in store, verify provenance                → proved
       foreign→ verify sig, hash, pinned peer, scope authorization
                embedded certificate? → recurse recheck            → proved
                else                                               → believed
  4. for each NAF step: require a scope claim, from the scope OWNER,
     fresh under ttl + skew bound                → else: UNKNOWN(scopeClaimMissing|Stale)
  5. re-derive every step: rule id exists, bindings match, rounds monotone
  6. weakest = min(grade over load-bearing leaves); record weakestLeaf
  7. weakest < requiredGrade(any load-bearing predicate)
                                                 → UNKNOWN(gradeInsufficient, predicate)
  8. else verdict stands, annotated with weakestGrade + weakestLeaf
```

Until step 8 completes, a foreign answer displays as `foreign(unverified)` — never as a verdict.

### 6.4 Verdicts

| Verdict | Meaning |
|---|---|
| `pass` | Goal refuted within complete, fresh, sufficiently‑graded scopes. Always annotated with `weakestGrade`. |
| `violation(proof)` | Goal derived; certificate attached |
| `drift(proof)` | Declared ≠ observed |
| `conflict(proofs)` | Contradictory beliefs; **both** retained |
| `unknown(reason)` | A load‑bearing premise is missing, stale, partial or under‑graded |
| `unsupported(reason)` | Form, verb or pin not supported |

`null` is the crosswalk's explicit "no mapping." `open` is the test suite's "not yet decided." None is ever silently rendered as `pass` or `no`.

**Verdicts are local objects.** They do not travel as trusted messages (R9); they travel inside certificates and are re‑derived on receipt.

---

## 7. The kernel

### 7.1 Semantics first

`spec/semantics.md` pins what the Nix engine already implements: SUO‑KIF term grammar (`Sym | Str | Num | Var | Form`); stratified negation; NAF against the full universe; well‑founded semantics for the soft/temporal layer; subsumption via `subclass`/`equivalent`; congruence closure; synthesized Horn rules from relation declarations; round‑ordered proofs; canonical proof selection (§6.2); canonicalization (§5.6).

### 7.2 Engines

| Engine | Role |
|---|---|
| `kernel-nix/` | Pure‑Nix evaluator. Conforming implementation and the only engine that runs inside hermetic Nix eval. |
| `kernel/` | Java 25 reference → native `sumo`, `sumo-check`, `sumo-kernel`. Serves every other platform. |
| future (Rust, Go, Truffle KIF, Soufflé‑WASM) | Admitted **only** by passing conformance. |

A platform reasons with its native engine or calls the native binary over stdio; millisecond startup makes the latter cheap.

### 7.3 Parity tiers

The drafts demanded byte‑identical certificates from two engines on every commit. That is achievable given §6.2 but is the single most likely schedule hazard. Tiered:

| Tier | Requirement | When gated |
|---|---|---|
| **T1 — Semantic parity** | Same verdict, same goal, same load‑bearing leaf set, same rule ids, same round assignment. Cross‑checking succeeds in both directions. | **Always, every commit** |
| **T2 — Byte stability** | Same engine, same inputs, byte‑identical output, twice. Underpins `proofId` and transcripts. | **Always, every commit** |
| **T3 — Cross‑engine byte identity** | Both engines declare `canonicalProof: true` and implement §6.2 exactly. | Per engine‑pair, enabled when both conform |

T1 + T2 are the contract. T3 is the target and a declared capability, not a day‑one blocker.

**Honesty about independence:** if the Java kernel is a port of the Nix engine, differential testing catches *implementation* bugs, not *design* bugs. That is valuable, but it is not N‑version trust. Claim N‑version only where designs are genuinely independent, and say which in `describe()`.

### 7.4 The independent checker

`kernel/check/` depends on **nothing** in `kernel/engine/`: own KIF reader, own rule application, own canonicalizer. Cross‑substrate checks are mandatory: a Nix‑produced certificate re‑checks on the Java checker and vice versa; flipped axioms and swapped bindings are refused by both.

### 7.5 The Nix eval crux

Nix eval cannot run subprocesses. Three options, chosen per maturity:

1. **Now — pure‑Nix pre‑gate.** Fast, pure, hermetic; catches contradictions at eval. Conformance‑bound; proofs re‑checked by the reference checker. Demoted from "the engine" to "one certified implementation."
2. **Authoritative gate at build moment.** The system derivation's build runs `sumo gate` as a check phase; violation fails the build with the proof. **No IFD** — the gate runs when the derivation *builds*, not when it *evaluates*.
3. **Endgame option — IFD.** `import` of a derivation running the kernel, if eval‑time authority is ever required. Cache and purity costs stated, not hidden.

This yields a symmetry across platforms: **every platform gets a cheap local pre‑gate and an authoritative kernel gate at its native build moment.** Nix eval assertion ↔ build‑phase check; `sumo gate` CLI ↔ Graal `Feature`; K8s client‑side lint ↔ admission webhook. One pattern, many doors.

---

## 8. The store

`store/` implements `spec/store.md`, with conforming Java and Nix implementations.

- **Append‑only, content‑addressed.** Facts and beliefs are immutable hash‑named cells.
- **A snapshot is a manifest of hashes** — a closure. Dedup is free.
- **Expiry marks stale, never deletes.** Nothing is collected out from under a certificate.
- **Gossip is delta‑of‑manifests.** Bounded volume; replay safe; idempotent by `id` + `contentHash`.
- **Blob store** for certificates, packs, large snapshots. Fetch by hash, verify on receipt.
- **The store is the gate's only input.** Remote truth arrives at the agent, lands as a pinned/hashed/signed artifact, and only then can a hermetic gate see it (R10).

A claim storm is itself observable (`claimRate` facts) and policy‑governable.

---

## 9. The platform contract

### 9.1 Seven verbs

`spec/adapter-abi.md` is normative. Subsets are advertised in `describe()` / `HELLO`.

| Verb | Signature | Contract |
|---|---|---|
| `describe()` | → `Declaration` | Self‑facts: identity, platform, capability level, pins, scopes owned, lens bindings, `canonicalProof` flag, design independence. **Mandatory.** |
| `lift(source)` | → `Fact[]` | Declared source → KIF. Pure, deterministic, provenance on every fact. |
| `observe()` | → `Snapshot` | Sensors → facts + FactMeta + `completeFor[]` + `ttl` + `scopeId`. |
| `gate(decl)` | → `Verdict` | Facts × packs → verdict + certificate, hooked at the platform's build moment. |
| `edit(verdict)` | → `Edit[]` | Ranked single‑lens candidates in platform‑native syntax. |
| `apply(edit)` | → `TransitionResult` | Platform‑native actuation. **MUST re‑lift + re‑gate.** |
| `speak()` | → agent endpoint | Wire participation. Orthogonal to level; absent in Mode S. |

**The kernel never knows platform specifics; adapters never reason.**

### 9.2 Capability levels

| Level | Verbs | Examples | v1 scope |
|---|---|---|---|
| **L0 Lift** | describe, lift | dbt/SQL, OpenAPI, git/CODEOWNERS, IAM, SBOM, `.env` | ✅ core |
| **L1 Observe** | + observe | Linux/systemd, OCI registry, k8s watch | ✅ core |
| **L2 Gate** | + gate | Nix assertion, Graal `Feature`, admission, CI | ✅ core |
| **L3 Propose** | + edit | ranked bundles, human applies | ✅ core |
| **L4 Act** | + apply | `nixos-rebuild`, `native-image`, `kubectl apply` | one platform |

L0 adapters need no daemon and no wire — they feed facts to any instance, or to a Mode S store. That is the cheap path to breadth. Unsupported verbs are reported **with reasons**, never silently omitted.

### 9.3 Doors

| Platform | Gate moment | Actuation |
|---|---|---|
| NixOS | eval assertion + `sumo gate` check phase | single‑option edit → `nixos-rebuild` through the same gate |
| GraalVM | `SumoGateFeature.duringAnalysis` inside `native-image` | metadata/flag edit → rebuild |
| Kubernetes | admission webhook / CI manifest check | server‑side apply, re‑gated |
| Linux | `sumo guard` in CI / pre‑commit | suggested edit, human applies |
| OCI | publish‑time check | tag/digest bump |
| Terraform | plan‑time gate on plan JSON | plan patch (later) |
| CI | pipeline exit code | pipeline edit |

---

## 10. Lenses and codegen

### 10.1 What is generated

`codegen/` turns one declarative source into checked projections. **Hand‑written platform code should be small and boring; if a platform needs clever code, the abstraction is wrong.**

| Declaration | Generated |
|---|---|
| `(domain vulnerable 1 Artifact) (domain vulnerable 2 Advisory)` | fact‑shape validators (Java sealed types; Nix `well-typed`) |
| `(instance dependsOn TransitiveRelation)` | Horn rules in every engine (already: `synthesize.nix`) |
| `(lensBinding servicePort graal "…/reflect-config.json#/…" json)` | lifter, parser, printer, edit renderer |
| `(lensBinding servicePort nix "services.postgresql.settings.port" option)` | Nix lifter, option‑path provenance, single‑option patch |
| relation inventory + fact shapes | wire codecs, CLI verbs, `--json` schemas, docs, fixtures |
| kernel fact/term shapes | **reachability metadata for the kernel's own native image** |

**Scope note on that last row:** fact shapes determine reflection needs for *the kernel's own* closed‑world image — the types it serializes. They do **not** determine reachability metadata for arbitrary target programs. Target‑program metadata is *lifted input*, not generated output. The drafts overclaimed this; the narrow claim is the true one.

### 10.2 The laws, stated correctly

`lift ∘ edit = id` does not hold on real artifacts. Comments, key order, YAML anchors, implicit defaults and server‑side mutation all break byte identity. Three separate properties, not one law:

| Property | Statement | Status |
|---|---|---|
| **Semantic round‑trip** | `lift(edit(a, δ)) = patch(lift(a), δ)` — re‑lifting after an edit yields exactly the intended fact change | **Normative law**, CI‑tested per lens |
| **Canonical KIF round‑trip** | `parse(print(t)) = t` | **Normative law** — we control this format |
| **Edit locality** | `diff(a, a′)` touches only the lens's declared region; comments and formatting outside it are byte‑identical | **Requirement**, tested per adapter on a commented fixture corpus |

Edit locality is achieved with lossless CST rewriting (rnix/tree‑sitter for Nix; lossless JSON/YAML CSTs elsewhere), not by hoping a printer round‑trips.

Consequently: **repair *ranking* is common; edit *rendering* is per‑lens and mostly generated; actuation is always per‑platform.** The drafts' claim that repair "stops being per‑platform code" is withdrawn. It shrinks substantially, which is the real win.

### 10.3 Two more tripwires

- **Exhaustiveness.** Terms are sealed ADTs; every consumer pattern‑matches exhaustively, so adding a term form is a compile error everywhere. No silent drops.
- **Phantom source classes** (§5.5) make R1 partly a type error.

Generated output is **committed** — byte‑stable, diffable, reviewable. The **generated‑artifact ratio** and **hand‑written LOC per platform** are CI‑reported architecture metrics.

---

## 11. The control loop

### 11.1 The metavisor tick

```
observe → freshness filter → derive → compare(declared, observed) → journal → publish
```

Implemented once per SDK over `(declared, observed, beliefs)`. Platforms supply only sensors.

| Platform | declared | observed |
|---|---|---|
| NixOS | `nixosConfig` | systemd, `/proc`, `ss` |
| GraalVM | metadata, flags, GAV | JFR, `jcmd`, `/proc` |
| Kubernetes | manifests, NetworkPolicy | watch API, pod status |
| Terraform | plan JSON | state |
| dbt | manifest | warehouse catalog |
| The wire itself | `peers.kif` | HELLO/CLAIM traffic |

### 11.2 Repair

Given a violation, the kernel produces ranked **single‑edit transition bundles**:

```
Bundle { target: instanceId, preconditions: Fact[], edits: Edit[1],
         simulatedVerdict: Verdict, certificate: proofId }
```

Each is re‑lifted and re‑gated **by the owner** before apply (R11). A **relaxation menu** offers the dual: minimal policy weakenings that would produce a pass, each naming the exact rule and scope affected — so "make it pass" is never a silent edit.

Cross‑instance repair travels as `PROPOSE`, never as a command. Pack rollout is itself a bundle with preconditions ("all peers at core 2.1").

---

## 12. The wire (optional — Modes C and F)

### 12.1 Envelope

Canonical JSON header + canonical KIF body, content‑addressed, idempotent. `spec/wire-v1.md` normative.

```json
{"v":"sumo-wire/1","id":"msg-9f2c…","kind":"CLAIM",
 "from":"inst:sha256:ab12…","scope":"host-7","ts":1764000000,"ttl":120,
 "snapshot":"snap-41c…","sourceClass":"observed",
 "completeFor":["listener","unitActive"],
 "core":["2.1","sha256:core…"],"corpus":"sha256:…","packs":["sha256:B25…"],
 "hash":"sha256:7c4e…","sig":"ed25519:…",
 "body":{"kif":"(observedListener …) …"}}
```

### 12.2 Performatives

Seven normative. Four deferred. `VERDICT` is **removed** — verdicts are local objects that travel inside certificates (R9).

| Kind | Payload | Receiver obligation |
|---|---|---|
| `HELLO` | identity, platform, capability level, protocol/certificate versions, pins, `canonicalProof`, scopes owned/offered | mismatch ⇒ `REFUSE` with reason; never silently merge |
| `CLAIM` | snapshot or delta: facts + FactMeta + `completeFor` + scope + signature; optional certificate | run intake (§5.3); form a belief or reject with reason. **Declarations and observations only.** |
| `ASK` | KIF query pattern + scope | `TELL` or `REFUSE` — never silence‑as‑no |
| `TELL` | bindings + certificate (embedded or by hash) | **re‑check locally** before displaying as anything but `foreign(unverified)` |
| `REFUSE` | reason (unsupported form, pin mismatch, scope gap, unauthorized) | surface the reason |
| `FETCH` / `BLOB` | content hash / canonical bytes | verify hash on receipt; dedup |

**Deferred (specified, not v1):** `PROPOSE`, `ACCEPT` (cross‑instance repair), `NOTIFY`, `SUBSCRIBE` (journal streaming). Policy packs travel as blobs referenced by hash in `HELLO`/`CLAIM` — no dedicated message kind.

### 12.3 Identity and trust

- ed25519 keypair. `instanceId = sha256(pubkey ‖ platform ‖ toolchain pins)`.
- Trust = pinned keys in `peers.kif`, which also declares **which scopes each peer may claim**. No TOFU.
- **The bus is reasoned over.** `Peer ⊑ Agent`, `Message ⊑ CommunicationAct`; `peer`, `claims`, `requiredGrade` are facts. A claim from an undeclared or unauthorized peer is a `roguePeer` violation *with a proof*. TTL lapse is `stalePeer`. Contradiction is `conflict`. The mesh is another system under SUMO control.
- **Remote packs are untrusted input.** On Graal they evaluate in a resource‑bounded Truffle sandbox (edition‑dependent); on Nix, packs are KIF data, already sandboxed by eval purity. *The asymmetry is real and stated, not papered over.*

### 12.4 Federated R1

1. **Completeness is scoped, owned, and believed** (§5.4). A remote partial observation never yields a local pass. Federated completeness is a conjunction; a missing conjunct is **named**.
2. **NAF is local.** A negation step carries its scope claim inside the certificate — fresh, signed, from the owner. Missing or expired ⇒ `unknown`.
3. **Proof chains re‑check recursively**, promoting leaves to `proved`.
4. **Freshness is explicit** (R13), judged per source clock with declared skew bounds.
5. **Conflicts are facts** (R12).
6. **Grades travel.** Every verdict names its weakest leaf, its grade, and the predicate that demanded more.

### 12.5 Federated queries

A planner decomposes `(ask (vulnerable ?x CVE-2026-9999))` by predicate scope, pushes sub‑queries down, joins locally, and assembles one certificate per origin — each independently re‑runnable. An unreachable scope yields `unknown(scopeUnavailable)`.

**No global fixpoint** (R14). Answers are unions of locally derived, proof‑carrying results. Fleet‑wide transitive derivation in one shot is explicitly out of scope.

### 12.6 Transports

Pluggable and dumb; semantics live in the envelope.

| Tier | Bindings |
|---|---|
| v1 | newline‑delimited envelopes over stdio / UNIX socket; HTTP+JSON; static `peers.kif` discovery |
| v1.1 | HTTP+SSE; TLS / optional mTLS |
| v2 | NATS JetStream keyed by content hash; mDNS discovery |
| async | git / OCI artifacts for pack and snapshot distribution |

SDKs: `wire/sdk-{java,nix,sh}`. More languages admitted only by conformance.

---

## 13. Security

| Threat | Defense | Test |
|---|---|---|
| Tampered certificate | independent re‑check; `proofId`; canonical bytes | 4 tamper variants, both directions, cross‑substrate |
| Lying peer | reduces to an unsupported/tampered certificate; grade shortfall ⇒ `unknown` | chaos peer suite |
| Rogue / unauthorized peer | pinned `peers.kif` + scope authorization ⇒ `roguePeer` with proof | rogue‑peer test |
| Replay | `id` + `snapshotId` + `contentHash` idempotence; TTL | protocol goldens |
| Stale claim | 1‑miss/2‑miss discipline; skew bounds | federated R1 suite |
| Partial remote view leaking a pass | mandatory owner scope claims in certificates | R1 suite |
| Grade laundering | `requiredGrade` per predicate; weakest leaf reported | grade‑shortfall test |
| Provenance laundering | no bare derived facts, no trusted verdict messages (R9) | protocol invariant test |
| Malicious pack | hash‑pinned, signed, sandboxed | sandbox escape attempts |
| Pin / ontology drift | handshake refusal; conservative‑extension check | pin‑mismatch peer ⇒ `REFUSE` |
| Remote execution via repair | actuation is local (R11) | bundle to non‑owner ⇒ refused |

Transport security is v1‑boring by design: signed envelopes + pinned peers, TLS optional. No anonymous claims, ever.

---

## 14. Conformance

**A platform is supported iff its adapter passes the kit.**

| Suite | Content | v1 |
|---|---|---|
| **Corpus oracle** | 5,505‑form SUMO corpus; 27 engine tests; committed `proof.kif` (9 steps); ingest‑rejection reasons | ✅ |
| **T1 semantic parity** | every fixture through both engines → identical verdicts and equivalent certificates | ✅ |
| **T2 byte stability** | same engine, twice, byte‑identical | ✅ |
| **Cross‑checker matrix** | every engine re‑checks every other's certificates; 4 tamper variants both directions | ✅ |
| **Lens laws** | semantic round‑trip; canonical KIF round‑trip; edit locality on commented fixtures | ✅ |
| **Protocol goldens** | envelope hash/signature/TTL/replay edges; canonical byte stability | ✅ |
| **Belief intake** | rogue peer, unauthorized scope, tamper, expiry, grade shortfall — each ⇒ rejection or `unknown` **with reason** | ✅ |
| **Federated R1** | missing scope claim ⇒ `unknown`; expired ⇒ `unknown`; conflict ⇒ both retained; partition ⇒ `unknown(scopeUnavailable)` | ✅ |
| **Adapter kit** | per declared level; unsupported verbs with reasons; **subclass rule enforced** | ✅ |
| **T3 cross‑engine bytes** | for engine pairs declaring `canonicalProof` | when declared |
| **Chaos peers** | partition, staleness, deliberate liar, pin mismatch — byte‑stable reasons | P4 |
| **Soak** | 24 h, two peers, two architectures | P4 |

CI reports **generated‑artifact ratio** and **hand‑written LOC per platform**. A new platform's acceptance includes counting the lines — the cheapest way to falsify the contract.

---

## 15. Repository and build

```
sumo/
 ├── spec/                        # THE CONSTITUTION (language-neutral, versioned)
 │   ├── kif.grammar.md  semantics.md  canonicalization.md
 │   ├── factmeta.schema.json     #   envelope
 │   ├── belief.md                #   grades, intake, requiredGrade
 │   ├── certificate.kif.md       #   leaves, scope claims, proof selection
 │   ├── store.md  adapter-abi.md  lens-bindings.md
 │   ├── core-versioning.md  trust.md  wire-v1.md
 ├── corpus/
 │   ├── sumo.full/ sumo.tests/ pins/     # byte-identical, SHA-256, original terms
 │   ├── core/                    #   SUMO-CORE, versioned (§4.2)
 │   ├── rules/                   #   cross-platform policies
 │   ├── crosswalks/              #   typed mappings, explicit nulls
 │   ├── packs/                   #   content-addressed signed policy packs
 │   └── caches/                  #   .osv-cache.json .spdx-cache.json
 ├── kernel/                      # Java 25 → native
 │   ├── kif/ ontology/ engine/ proof/
 │   ├── check/                   #   INDEPENDENT — depends on NOTHING
 │   ├── policy/ repair/
 │   └── dist/                    #   native CLI per OS/arch; jar; optional C-ABI
 ├── kernel-nix/                  # pure-Nix engine (conforming impl + oracle)
 ├── store/                       # facts, beliefs, manifests, blobs (Java + Nix)
 ├── codegen/                     # declarations → lenses, codecs, validators, metadata
 ├── wire/                        # OPTIONAL MODULE
 │   ├── schema/ codec/ transports/ sdk-{java,nix,sh}/
 ├── platforms/
 │   ├── nixos/                   # = sumonix
 │   ├── graal/                   # = sumo-graal
 │   ├── linux/ k8s/ oci/ terraform/ ci/
 │   └── dbt/ openapi/ git/ iam/ env/ maven/      # L0 breadth
 ├── conformance/
 ├── cli/ dashboard/              # `sumo` (picocli, native); TUI; --json everywhere
 ├── data/                        # org/ hf/ pyai/ breadth demos
 ├── demo/                        # scenes 01–07 + byte-stable transcripts
 ├── container/                   # compose harness (Mode C)
 ├── docs/ AGENTS.md COPYING      # LGPL-2.1; corpus terms unchanged
 └── flake.nix · settings.gradle.kts · justfile
```

One monorepo, plain directory modules — cross‑platform changes must be atomic and CI must gate them together.

**Two build systems, one contract, one CI.** `justfile` orchestrates. `flake.nix` builds the NixOS module + `kernel-nix` and packages the kernel binary (Nix as distribution channel as well as implementation language). Gradle, dependency verification on, builds kernel, adapters and native binaries. Neither knows the other's internals; they meet at the CLI/wire boundary. Compatibility is a content hash, not a vibe.

**Matrix:** linux x64 / aarch64, macOS aarch64 (Graal side JVM‑mode where native JFR is unavailable).

**Migration:** `sumonix` history preserved via subtree into `platforms/nixos` + `kernel-nix`. `sumo-graal` never ships separately. Nothing is thrown away; the Nix engine graduates from *the* engine to *a* engine.

---

## 16. Application domains

### 16.1 Admissibility

A domain can join iff it supplies: a **declaration surface** (lift); optionally an **observation surface** (observe); a **moment** where a verdict can block or annotate (gate); optionally an **edit surface** (inverse lens); and a **conservative extension** of the core with crosswalks and explicit nulls.

Cost = domain extension + lens bindings + sensors + one door + kit pass. Most of it is generated.

### 16.2 Catalog

| Family | Adapters | Level | Lifts / observes / gates |
|---|---|---|---|
| **Systems** | nixos | L4 | option paths; systemd/proc/ss; eval + build gate; rebuild |
| | graal | L4 | metadata/flags/GAV; JFR; `Feature` in `duringAnalysis`; rebuild |
| | linux | L1→L2 | units, `/proc`, `ss`; CI guard |
| | k8s | L2→L4 | manifests, NetworkPolicy; watch; admission; apply |
| | oci | L1→L2 | image config, labels, SBOM, signatures; publish gate |
| | terraform | L0→L2 | plan JSON; plan gate |
| **Supply chain** | maven/gradle | L0→L2 | GAV closure, licenses, CVEs; CI gate |
| | osv/spdx | L0 | pinned advisories and licenses as claims |
| **Data & ML** | dbt/SQL | L0 | lineage; "what breaks if this column drops, why" |
| | openapi | L0 | schema evolution; breaking‑change gate |
| | hf / pyai | L0 | model/dataset cards, framework configs; crosswalks with nulls |
| **Org & access** | iam | L0 | RBAC/ABAC → "can alice read prod‑db, **why**" |
| | git/CODEOWNERS | L0 | ownership, hygiene |
| | org / env | L0 | reporting closure; `.env` completeness |
| **Process** | ci | L0→L2 | pipeline order, fork‑secret exposure |

### 16.3 What every domain gets

Provable answers ("why" is a query). Drift detection over any declared/observed pair. Cross‑domain policies. What‑if simulation via bundles. All of it in **Mode S**, with no wire.

---

## 17. Scenes

| Scene | Proves | Mode |
|---|---|---|
| 01 | proof + tamper: certificate re‑checked; four tamper variants refused | S |
| 02 | capability atlas: what is known, what is `unknown`, and why | S |
| 03 | org pages: breadth, engine‑agnostic | S |
| 04 | crosswalk: typed mappings with explicit nulls | S |
| 05 | gate + relaxation menu: single‑edit repairs, minimal policy weakenings | S |
| 06 | two platforms, one proof; belief grades visible | C |
| 07 | three platforms, one policy | F |

### 17.1 Scene 06 — the distributed D1

One host, compose harness: NixOS‑in‑podman + Graal JVM app + hub.

```
graal-app  CLAIM: (dependsOn "com.acme.app" "services.postgresql")
                  (needsPort "com.acme.app" 5432 "host:nixos-1")
nixos-1    CLAIM: (firewallTcpOption … allowedTCPPorts=())
                  completeFor: [firewall]

$ sumo ask '(policyViolation com.acme.app NoFirewallAllowance)'
violation                                       by policyViolation#11
  (needsPort …)          believed  [graal-app, sha256:3f…]  owner ✓ fresh ✓
  (firewallTcpOption …)  proved    [local, option path]
  (completeFor firewall host:nixos-1)  believed  [nixos-1, owner ✓, 34s/120s]
weakest grade: believed · weakest leaf: sc1 (completeFor)
certificate: 2 scopes, 7 steps, independently re-checked ✓

graal-app  PROPOSE: bundle{ allowedTCPPorts += 5432, target: nixos-1 }
nixos-1    gates locally → re-lifts → rebuild through the same gate → pass
nixos-1    CLAIM: new snapshot
graal-app  re-derives → pass ✓

$ systemctl stop postgresql
nixos-1    CLAIM: (drift "services.postgresql") + completeFor unitActive
graal-app  drift — (policyViolation com.acme.app DependencyNotRunning)
           TTL lapses → unknown, never pass (R1/R8)
```

### 17.2 Scene 07 — one policy, three platforms

```
(policyViolation fleet NoCriticalRunningCVE)      by policyViolation#12
  (runningArtifact "pod/api-7f9c" "pkg:generic/openssl@3.0.1")
    leaf: observedRunning … [k8s-prod, snap-…, sig ✓, proof re-checked ✓]  proved
  (advisory CVE-2026-9999 "3.0.1" Critical)   believed  (osv-cache, pinned)
  (versionInRange "3.0.1" …)                  proved    by builtin
weakest grade: believed · weakest leaf: advisory
```

Repair menu spans platforms; each bundle is verified by its owner:

```
✓ bump the artifact      → oci bundle:   digest pin openssl@3.0.2
✓ drain the pod          → k8s bundle:   cordon+drain api-7f9c
✓ flip the host firewall → nixos bundle: single option edit
```

---

## 18. Plan — risk‑ordered, with kill criteria

The drafts ordered phases by architectural dependency, which scheduled the riskiest assumptions last. Inverted.

| Phase | Deliverable | DONE when | Kill criterion |
|---|---|---|---|
| **P0 — Spikes** (time‑boxed, throwaway) | Answer four questions before committing | (a) Two engines produce byte‑identical certificates on a nontrivial fixture under §6.2. (b) Semantic round‑trip + edit locality hold on a **real, commented** Nix config. (c) Smallest L0 adapter written; hand‑written LOC counted. (d) A named policy that requires cross‑owner reasoning — or the wire is deferred. | (a) fails ⇒ ship T1+T2, drop T3 permanently. (b) fails ⇒ lenses are one‑way; repair stays hand‑written. (c) exceeds ~500 LOC ⇒ the contract is wrong; redesign before proceeding. (d) unnamed ⇒ **do not build the wire** |
| **P1 — Mode S product** | repo merge (subtree); `spec/` v1; core versioned; conformance kit; kernel + independent checker; store; metavisor; `platforms/nixos` L2→L4 | Nix engine passes kit unchanged; Java kernel at T1 parity + T2 stability; cross‑checker green both directions; scenes 01–05 byte‑stable twice; **usable with no wire, no peers, no keys** | Cannot ship a useful single‑instance product ⇒ the certificate thesis is wrong |
| **P2 — Falsify the contract** | second adapter (L0 breadth) written *after* the spec; codegen v0 for lenses + rule synthesis only | round‑trip laws in CI; hand‑written LOC bounded and reported; generated output committed and diffable | Second adapter needs kernel changes ⇒ abstraction leaking |
| **P3 — Mode C** | wire core 7; host‑local transport; belief intake; `peers.kif`; scene 06 steps 1–2 | two instances on one host; belief grades displayed; tamper and rogue peer refused with reasons; byte‑stable twice | Colocated value not demonstrable over centralizing the facts ⇒ stay at Mode S |
| **P4 — Mode F** | identity/pinning; grades + `requiredGrade`; conflict; partition honesty; chaos peers; 24 h two‑peer soak; two‑arch CI | scene 07: one proof, three scopes; partition ⇒ `unknown`; grade shortfall ⇒ `unknown` with predicate named | No organization will adopt `peers.kif` governance ⇒ Mode F is a demo, not a product; say so |
| **P5 — Control across instances** | `PROPOSE`/`ACCEPT`; pack distribution as a verified bundle; fleet dashboard | every bundle verified by its target before apply; one pack version gates all peers | — |
| **P6 — Reach** | further adapters; terraform; more SDKs; optional engines and embeddings (C‑ABI via `native-image --shared`, WASM, Truffle KIF, Soufflé‑WASM) | each admitted only by passing the same suite; edition limits stated | — |

**Cut from v1 relative to the drafts:** fleet planner beyond simple scope decomposition; `NOTIFY`/`SUBSCRIBE`; 14 message kinds; six domain families as commitments; chaos suite and soak as early gates; codegen beyond lenses and rule synthesis; cross‑org mode entirely.

---

## 19. Honest limits

- **Belief ≠ knowledge.** A signed claim from an authorized peer is still a claim about someone else's sensor. The grade travels with every verdict resting on it, and the weakest leaf is named.
- **Completeness can only be believed across scopes** (§5.4). High‑assurance settings trade reach for `unknown`. This is a dial, not a bug, and it is exposed.
- **Two engines can drift.** T1+T2 parity on every commit; disagreement fails the build with both proofs attached. If one engine is a port of the other, this catches implementation bugs, not design bugs — and is not called N‑version trust.
- **Cross‑engine byte identity is a declared capability, not a promise.** §6.2 makes it achievable; T3 gates it only where both engines conform.
- **Lens laws are semantic.** Byte preservation is edit locality, achieved by lossless CST rewriting, tested per adapter — not an algebraic guarantee.
- **Codegen is a trust surface**, bounded by committed output, round‑trip laws and review.
- **The core will grow.** Versioned with deprecation windows; the drafts' "frozen" framing was rhetoric.
- **Crosswalks are lossy.** Unmapped concepts return null on purpose.
- **N×M is reduced, not eliminated.** N adapters + N crosswalks + 1 governed core. The hard semantic work moves; it does not disappear.
- **Pure eval and closed worlds stay offline.** The wire feeds the store; the store feeds the gate.
- **Clocks skew.** Freshness per source clock with declared bounds; beyond bounds ⇒ stale ⇒ `unknown`.
- **No distributed inference.** No global fixpoint, no consensus, no global clock.
- **Federation's deployability is narrow.** Most valuable across owners; hardest to deploy across owners. Mode X is out of scope because the governance does not exist, not because the code is hard.
- **Sandbox asymmetry is real.** Truffle bounds on Graal (edition‑dependent) vs. eval purity on Nix. Not the same guarantee.
- **K8s/Terraform doors are designs, not implementations.** P2 exists to falsify the contract cheaply.
- **Transport security is v1‑boring.** Signed envelopes + pinned peers; TLS optional.

**Non‑goals:** a distributed Datalog engine; a consensus system; a remote execution bus; a schema mapper that guesses; a global clock; a belief logic; a lowest‑common‑denominator rewrite of two working engines.

---

## 20. Glossary

| Term | Meaning |
|---|---|
| **KIF** | Knowledge Interchange Format; SUO‑KIF term grammar; content language of every payload |
| **SUMO** | Suggested Upper Merged Ontology; the pinned upper vocabulary |
| **SUMO‑CORE** | the versioned cross‑platform domain under SUMO |
| **NAF** | negation as failure; sound only against a complete scope |
| **claim** | a signed statement about a scope its sender owns |
| **belief** | what a receiver holds after intake: fact + grade + basis + freshness |
| **grade** | `proved \| believed \| assumed` |
| **lift / lens** | pure map from platform artifact to facts with provenance |
| **door / gate** | the platform's build moment where a verdict blocks; always offline |
| **FactMeta** | immutable envelope: sourceClass, origin, scope, snapshot, ttl, hash, sig |
| **certificate** | re‑checkable proof: leaves, scope claims, rounds, bindings, goal, weakest grade |
| **scope** | unit of ownership and completeness |
| **store** | append‑only content‑addressed facts, beliefs, manifests, blobs |
| **metavisor** | the observe→filter→derive→compare→journal→publish tick |
| **transition bundle** | preconditions + one edit + simulated verdict + certificate; applied by the owner |
| **the wire** | optional transport‑independent semantic communication layer |
| **Mode S / C / F / X** | single instance / colocated cell / federated / cross‑org (out of scope) |

---

## One line

**A claim is what a peer says; a belief is what you hold, graded and defeasible; a proof is what anyone can re‑run.** The spec, corpus and conformance suite are the platform; engines are certified plugins; platforms are lenses plus one door; and the wire — if you need it at all — is proof‑carrying KIF between checkers that already know how to refuse a lie.