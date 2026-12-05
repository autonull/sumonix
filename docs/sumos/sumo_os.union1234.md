# SUMO Fabric — one semantics, many platforms, one wire

**Complete specification, revision 2.** Self-contained and implementable. Supersedes the SUMO-OS / SUMO Federation / SUMO Fabric drafts and revision 1.

Repo `sumo/`. Protocol versions: `sumo-kif/1`, `sumo-cert/1`, `sumo-abi/1`, `sumo-wire/1`. Drop-in as `TODO8.spec.md`.

**What changed from revision 1.** Revision 1 named its semantics; this one defines them. Eight gaps are closed: (§9–10) grammar and evaluation are written out; (§5.4) observation temporality is defined and sensor completeness is restricted to sealed registries; (§6) knowledge-dependent claims are relativized to feed pins; (§13) coverage composes over the whole rule graph and compliance is permanently cell-scoped; (§23) actuation has a crash-safe state machine with idempotency and rollback; (§23.5) pack rollout uses a two-version window instead of atomic cutover; (§28) a scale probe and a cost model replace estimate-free planning; (§16.4) the SUMO question is resolved by a declared ontology profile rather than a pending experiment. Well-founded semantics is **removed** from the truth path (§10.6) — soft rules are preferences, unstratifiable rule sets are refused.

---

## 0. Thesis and design rules

Pairwise integration of N platforms costs N² mappings. If every platform lifts into one upper domain and every instance speaks one wire whose answers carry re-checkable proofs, each platform implements one adapter contract, and every rule over the upper domain fires everywhere — including rules whose premises span instances.

**Reason locally. Verify globally. Negation is local; proofs are global. The wire feeds the store; the store feeds the gate.**

Six design rules, in priority order.

**R-1 — The monotonicity split.** A **finding** is a witnessed violation: monotone, valid on authenticated fresh witnesses alone, no completeness required. **Compliance** (`pass`) asserts the *absence* of violations and requires completeness of **every family in the violation rule's dependency closure** (§13.2). These are different objects with different rules. Nothing may convert "no witness found" into `pass`.

**R-2 — Compliance is cell-scoped.** A `pass` is only ever issued for an explicitly bounded cell (§13.4). Fleet-scale questions are answered with findings plus fractional coverage. This is permanent, not a maturity gate: with N hosts at availability *a*, the probability that all load-bearing leaves are simultaneously fresh is *aᴺ* — 37% at N=1000, a=0.999. Fleet-wide `pass` is arithmetically unavailable, and loosening R1 to obtain it would destroy the system's reason to exist.

**R-3 — The boundary rule.** Gates are local and reproducible; federation is attested and asynchronous. Pure Nix eval and closed-world native-image builds cannot do network I/O. Remote truth enters a gate **only** as a pinned, hashed, signed artifact produced by `export` (§18.5). Live federation happens at the agent layer. A "live federated build gate" is a false pass by construction.

**R-4 — The certificate is the protocol message.** Cross-instance trust is the existing trust anchor applied to received bytes. A lying peer reduces to a tampered certificate. Signatures authenticate origin; certificates establish truth **relative to a stated evaluation context** (§12.2), never absolutely.

**R-5 — Platforms render; the kernel reasons; the SDK orchestrates; the checker adjudicates.** No platform implements inference, ranking, verdict computation, freshness, or the apply protocol. R1 is enforced by the checker, not by discipline or types.

**R-6 — Every gap is explicit; every rejection has a machine-readable reason.** `unknown` and `null` are first-class. Reason codes are a closed enum (§7.4).

**The constitution is the spec + corpus + conformance suite, not any engine.** This is the repo's existing culture: `proof-check.nix` shares zero code with the engine; `bags.nix` is cross-checked against a separate Python reader.

---

## 1. Invariants

### 1.1 Base

| Rule | Statement |
|---|---|
| **R1** | Never a false `pass`. Compliance requires: every premise present, fresh, in-scope, at required trust; every closure family complete; cell bounded; feeds within age policy. Any gap ⇒ `unknown` with codes. |
| **Trust anchor** | Every verdict carries a certificate re-checkable by an independent checker with zero shared code and its own KIF reader. |
| **Source classes** | `declared`, `observed`, `fixture`, `derived`. Immutable. Remote observations are `observed-remote` with origin chain. |
| **Sealed absence** | Absence claims require a `sealed` sensor grade or a content-hashed declared artifact (§5.4). `scan` and `sampled` grades never license absence. |
| **Honesty of rejection** | Unsupported forms, unmapped concepts, refused inputs produce reason codes. Never silence, never a guess. |
| **Determinism** | Canonical printing; round-ordered proofs; within-engine byte stability. |
| **Pinned corpus** | One corpus pin per fleet, in every handshake and certificate. Mismatch ⇒ refuse. |

### 1.2 Federated

| Rule | Statement |
|---|---|
| **R1-F** | Federated compliance requires all of R1 plus: exclusive ownership, epoch-valid unrevoked keys, discharged coverage, no unresolved conflict. Partition, staleness, revocation ⇒ `unknown`. |
| **No remote verdicts** | Re-check the proof, or label the leaf `attested` and downgrade. `VERDICT` is advisory. |
| **No bare derived facts** | The bus carries axioms, observations, declarations, absence attestations, packs, queries, answers-with-proofs, proposals. Never derived facts as truth. |
| **SourceClass immutable** | Remote facts stay `observed-remote` / `CertifiedForeign`. |
| **No silent coercion** | Version/pin mismatch ⇒ refuse or explicit null. |
| **Actuation is local** | Bundles are verified and applied by the target's owner, under the state machine of §23. |
| **Completeness is owned and exclusive** | Only the exclusive owner of `(scope, family)` may attest it. Overlap is a violation. |
| **NAF is local and blocked-aware** | Negation requires a fresh owner attestation inside the certificate; unattested negation *blocks* the rule instance rather than failing it (§10.5). |
| **Freshness is receiver-owned** | Local monotonic receipt time and receiver policy. Sender clocks are claims. |
| **Knowledge is relativized** | Feed-dependent claims name their feed pin and age (§6). |
| **Conflicts are facts** | Retained, derivable, pack-decided. Never last-write-wins. |
| **No cross-instance iteration** | Recursion is computed locally over a pinned manifest union (§22.6). |
| **No TOFU** | Pinned peer identity keys and signed epoch certificates only. |
| **Bounded checking** | Hard resource limits; non-canonical input rejected, not normalized. |

---

## 2. Architecture, ownership, repository

```
                  resources/  (pinned, hashed, signed)
      corpus · core.kif · crosswalks · packs · feeds · fixtures
                                     │
                spec/ + conformance/  =  THE CONSTITUTION
                                     │
         ┌───────────────────────────┼───────────────────────────┐
         │ kernel/  (Java → native)  │ kernel-nix/  (pure Nix)   │
         │ profile: full             │ profile: core             │
         │ engine · proof · CHECK    │ engine · proof-check      │
         └───────────────────────────┴───────────────────────────┘
                                     │
    ┌────────────────┬───────────────┼───────────────┬────────────────┐
    │ platforms/nixos│ platforms/graal│ platforms/k8s │ linux / oci …  │
    │ lenses·sensors │ lenses·sensors│ lenses·sensors│ lenses·sensors │
    │ door·rebuild   │ door·rebuild  │ door·rebuild  │ door·rebuild   │
    └──────┬─────────┴──────┬────────┴──────┬────────┴──────┬─────────┘
           │ SDK: tick · apply · store · wire · journal      │
           └────────────────┴───── wire ────┴───────────────┘
```

| Concern | Owner |
|---|---|
| Inference, stratification, fixpoint, proof emission | kernel |
| **Verdict adjudication: trust, freshness, coverage, R1** | **checker** |
| Repair ranking, relaxation menu, query planning | kernel |
| Lens read/write, provenance | platform (generated where possible) |
| Sensors, rebuild primitive, door hook | platform |
| Tick, apply state machine, journal, store, wire, quotas | SDK |
| Freshness/trust/limits/retention/authorization policy | receiver packs |

The kernel never knows platform specifics; platforms never reason. If a platform needs clever code, the abstraction is wrong — measured (§26.4).

### 2.1 Repository

```
sumo/
 ├── spec/                      # this document, split into the files below
 │   ├── kif.md                 # §9 grammar, §10 semantics
 │   ├── facts.md               # §4 facts, §5 scopes/ownership/sensor grades
 │   ├── knowledge.md           # §6 feeds and relativization
 │   ├── verdicts.md            # §7 object, lattices, reason codes
 │   ├── freshness.md           # §8
 │   ├── certificate.md         # §12 format, context; §13 coverage; §14 checker
 │   ├── policies.md            # §11 policy object, pack composition, relaxation
 │   ├── domain.md              # §16 core.kif, ontology profiles
 │   ├── abi.md                 # §18 verbs, levels, doors, export
 │   ├── wire.md                # §20
 │   ├── trust.md               # §21
 │   ├── control.md             # §23 bundles, apply, rollout
 │   ├── limits.md              # §25
 │   └── profiles.md            # §3.2
 ├── kernel/                    # Java 25 → native; profile full
 │   ├── kif/ ontology/ engine/ proof/
 │   ├── check/                 # independent checker; zero shared code; depends on NOTHING
 │   ├── coverage/ policy/ repair/ packs/
 │   ├── factstore/
 │   └── dist/                  # native CLI, jar, C-ABI shared lib
 ├── kernel-nix/                # pure-Nix engine; profile core; eval-time pre-gate
 ├── codegen/                   # Phase 5; committed deterministic output
 ├── resources/
 │   ├── pins.json              # SINGLE PIN AUTHORITY
 │   ├── corpus/                # sumo.full/, sumo.tests/ — byte-identical, SHA-256
 │   ├── domain/core.kif        # provisional → frozen at Phase 3
 │   ├── domain/rules-core.kif
 │   ├── crosswalks/
 │   ├── packs/
 │   └── feeds/                 # .osv-cache.json .spdx-cache.json + feed manifests
 ├── wire/{schema,codec,transports,sdk-java,sdk-nix,sdk-sh}
 ├── platforms/{nixos,graal,k8s,linux,oci,ci}
 ├── conformance/               # vectors, tamper, cross-check, coverage, R1-F, fuzz corpus
 ├── sim/                       # deterministic simulator, fault injection, schedule corpus
 ├── cli/ dashboard/
 ├── data/{org,hf,pyai}         # breadth demos, unchanged
 ├── demo/                      # scenes 01–07, casts, transcripts
 ├── container/                 # compose harness
 ├── docs/ AGENTS.md COPYING
 └── flake.nix · settings.gradle.kts · justfile
```

One monorepo, plain directory modules. `sumonix` folds in as `platforms/nixos` via subtree (history preserved); `sumo-graal` folds in as `platforms/graal` and never ships separately.

---

## 3. Constitution, profiles, identifiers

### 3.1 Canonicalization

**Canonical KIF:** UTF-8, LF, no comments, single space between tokens, no space after `(` or before `)`, terms in declared order, symbols case-sensitive, numbers normalized (no leading `+`, no leading zeros, decimals with minimal trailing digits), strings with minimal escapes (`\"`, `\\`, `\n`, `\t`, `\uXXXX` lowercase hex).

**Canonical JSON:** sorted keys, no insignificant whitespace, UTF-8, no duplicate keys, integers only where integral.

**Receivers reject non-canonical input** (`nonCanonicalInput`). They never normalize.

| Id | Definition | Purpose |
|---|---|---|
| `contentHash` | `sha256(canonical bytes)` | addressing, dedup, replay safety |
| `derivationId` | `sha256` of structural proof: goal + rule hashes + leaf fact hashes + DAG topology; excludes context, time, signatures | stable across ticks ⇒ caching works |
| `proofId` | `sha256(canonical certificate minus sig)`; includes context | the signed citable artifact |

### 3.2 Profiles

**Engine profiles.**

| Profile | Required | Held by |
|---|---|---|
| `core` | KIF/1 parsing, taxonomy synthesis, congruence, stratified Horn + blocked-aware NAF, intervals, canonical printing, certificate emission | `kernel-nix`, `kernel` |
| `full` | `core` + remote leaves, coverage discharge, repair search, planning, wire | `kernel` |

`kernel-nix` targets `core` and is the eval-time pre-gate. Differential CI runs on `core` only. **The engine list is closed at two**; a third requires a substrate constraint forbidding both, plus a spec amendment.

**Evaluation profiles.** `conformance` (fixtures timeless, logical clock, deterministic schedule) and `production` (receiver freshness enforced, fixture leaves rejected for current verdicts).

**Ontology profiles.** `core-only` (control plane default) and `core+sumo` (breadth demos, crosswalk targets). See §16.4.

### 3.3 Conformance assets carried over

The 27 engine tests, the 5,505-form corpus oracle, the committed `proof.kif` (9 steps), the four tamper variants, the ingest-rejection reasons. A platform is supported **iff** its adapter passes the kit at its declared level.

---

## 4. Terms, facts, source classes

### 4.1 Fact

A **fact** is a ground relational atom `(r t₁ … tₙ)` with fixed arity declared for `r`.

**FactMeta** (mandatory fields):

```
sourceClass : declared | observed | fixture | derived
origin      : { instance, lensId, provenanceKind, path }
provenanceKind : source | rendered
scope       : Scope (§5.1)
family      : Family (§5.2)
snapshotId  : hash
observedAt  : sender claim (0 for fixtures)
window      : { scanStartMono, scanEndMono } | null      # observed only
versionToken: string | null                            # sealed sensors only
ttl         : proposed seconds
epoch, seq  : integers
contentHash : sha256
```

Remote facts additionally carry `attestationChain`: peer key id, instance id, epoch, snapshot, signature, optional `proofId`.

### 4.2 Source classes

- **`declared`** — parsed from a content-hashed artifact. Timeless relative to that artifact.
- **`observed`** — produced by a sensor over a window. Interval-existence semantics (§5.4).
- **`fixture`** — test input. Timeless; rejected for current verdicts in `production`.
- **`derived`** — computed. Exists only inside certificates or local materialization; never on the wire as truth.

Classes are immutable. Transport never promotes `fixture` to `observed`, nor `observed-remote` to local `observed`.

### 4.3 Functional terms

Functional terms `(f t…)` are admitted **only in ground input facts**, and are treated as **opaque identifiers**: canonicalized, hashed, never decomposed by unification. The derivable universe is function-free. This guarantees a finite active domain and terminating evaluation.

---

## 5. Scopes, families, ownership, sensors

### 5.1 Scope grammar

```
scope   := segment ("/" segment)*
segment := kind ":" name
kind    := fleet | cell | host | unit | pod | ns | registry | repo
```

Scopes form a tree under prefix order `⊑`. `subtree(s)` = `s` and descendants.

### 5.2 Families

A **family** is a named group of predicates produced as a unit by one lens or sensor.

```
(family listener observedListener)   (family listener declaredListener)
(family running  observedRunning)    (family advisory advisory)
(subjectArg observedListener 1)      (inventoryFor Artifact running)
(inventoryFor Service declared)      (sensorGrade observedListener sealed)
```

`subjectArg` names the argument whose subject determines scope membership. `inventoryFor` names the family that **enumerates subjects** of a class — required for coverage, because you cannot cover a domain you cannot enumerate.

### 5.3 Ownership algebra

```
owns(peer, scope, family)
delegates(peerA, peerB, subscope, family)
```

1. **Exclusivity.** At most one effective owner per `(scope, family)`. Overlapping claims ⇒ `scopeOverlap` violation with proof.
2. **Inheritance.** Owning `s` owns `subtree(s)` minus delegated subtrees.
3. **Authorization.** A peer may attest and be asked only about pairs it effectively owns.
4. **Completeness semantics.** `completeFor(peer, scope, family, snapshot, versionToken)` asserts: for every fact `f` in `family` whose subject lies in `subtree(scope)` minus delegations, `f ∈ snapshot` **iff** `f` held at the logical instant named by `versionToken`.

Ownership is declared in `peers.kif` (§21.4), which is trust-root material.

### 5.4 Sensor grades — the observation model

A scan cannot honestly claim point-in-time absence: a listener may bind between scan start and attestation. Therefore every family declares a **sensor grade**, and absence claims are restricted accordingly.

| Grade | Mechanism | Asserts | May attest `completeFor`? |
|---|---|---|---|
| **`artifact`** | full parse of a content-hashed declared source (Nix config, manifest, SBOM) | exact, timeless relative to artifact hash | **Yes**, keyed by artifact hash |
| **`sealed`** | authoritative enumerable registry with a consistent snapshot token (k8s `list` + `resourceVersion`; Nix store path enumeration; systemd unit list from one dbus snapshot) | exact at the logical instant named by the token | **Yes**, keyed by `versionToken` |
| **`scan`** | `/proc`, `ss`, filesystem walk | ∃t ∈ window: f held | **No** — presence only |
| **`sampled`** | JFR / event stream | f observed during window | **No** — presence only |

Rules:

- Observed facts carry `window = [scanStartMono, scanEndMono]`. Their meaning is **interval existence**, never point truth.
- `completeFor` over a `scan` or `sampled` family is refused at ingestion (`sensorGradeInsufficient`).
- NAF over such a family **blocks** the rule instance (§10.5) ⇒ `unknown(observationNotSealed)`.
- Findings from `scan` families are fully valid: presence is monotone.

**Consequence, stated plainly:** "no rogue listener" on a plain Linux host observed via `ss` can never be `pass`. It can produce findings. NixOS *declared* firewall config is `artifact`-grade, so declared-side absence works. A k8s API list with `resourceVersion` is `sealed`, so absence works there. This is the honest boundary, and it is enforced mechanically rather than assumed.

---

## 6. Knowledge feeds and relativization

Advisory, license, and version-range facts come from third-party feeds (OSV, SPDX) pinned as artifacts. A pinned cache cannot attest completeness against the *current* world: a CVE published after the pin is invisible.

### 6.1 Feed manifest

```
(feed osv
  (pin "sha256:…") (feedTimestamp 1764000000) (retrievedAt 1764000060)
  (upstream "https://osv.dev/…") (completenessClaim upstream-attested)
  (maxAge 86400))
```

### 6.2 Relativization rules

1. Every policy declares `knowledgeDeps` — the feed ids it depends on.
2. Feed families are `artifact`-grade **relative to the pin**, but their completeness is an *upstream* claim: trust class is at best **`attested`**, never `rechecked` (you cannot re-derive OSV).
3. Any compliance claim depending on a feed is rendered and stored as **relative**: *"no known critical CVE as of osv pin sha256:…, age 6h"*. Absolute phrasing is non-conformant.
4. `feedAge = now − feedTimestamp`. If `feedAge > maxAge` ⇒ `staleKnowledge` ⇒ compliance `unknown`. **Findings remain valid** — a known CVE is still a known CVE.
5. Because feed completeness is `attested`, a policy whose `pass` depends on it must carry an explicit signed opt-down (§7.3). Without it, that policy never passes. The default is strict.

Feed pins and ages travel in the evaluation context and in every answer.

---

## 7. Verdicts, lattices, reason codes

### 7.1 The answer object

```
Answer := {
  findings   : Finding[]              # monotone
  coverage   : CoverageReport         # required / discharged / missing / fraction
  compliance : pass | unknown | unsupported
  cell       : Scope | null           # the bounded cell the pass refers to
  relativeTo : { feedId : {pin, age} }
  support    : (trust, freshness)
  reasons    : ReasonCode[]
  certRef    : proofId
}

Finding := { policyId, subject, witness: proofRef, observedAt,
             status: current | historical }

CoverageReport := {
  required    : [ (family, scope) ],
  discharged  : [ (family, scope, snapshot, versionToken, owner) ],
  missing     : [ (family, scope, reasonCode) ],
  fraction    : float,                # subjects fully covered / subjects enumerated
  fractionKind: exact | lowerBound,
  unknownSubjects : [ subject ]
}
```

`compliance = pass` **iff** cell is bounded (§13.4), coverage fraction = 1.0 exact, no `current` findings, support meets requirements, feeds within age policy. Otherwise `unknown` with codes, or `unsupported` if the policy cannot be evaluated.

A violation is never a compliance status; it is a finding. This structurally prevents a witnessed violation in one scope being drowned by an `unknown` in another.

### 7.2 Lattices

**Compliance** (knowledge order, meet = weakest): `unsupported ⊑ unknown ⊑ pass`. Aggregation across scopes = `⊓`, and `pass` additionally requires full discharge over the cell.

**Findings** combine by union (monotone join). A fresh authenticated witness anywhere yields a finding everywhere.

**Support** (meet componentwise):

```
trust:     assumed ⊏ attested ⊏ rechecked      (local facts ≡ rechecked)
freshness: expired ⊏ stale ⊏ fresh
```

### 7.3 Requirement table (defaults, strictest)

| Claim | Min trust | Freshness | Coverage | Feeds | Fixtures |
|---|---|---|---|---|---|
| `current` finding | `attested` | `fresh` | not required | age irrelevant | rejected in production |
| `compliance = pass` | `rechecked` | `fresh` | fraction 1.0 exact, cell bounded | within `maxAge` | rejected in production |
| anything on `stale` | — | — | — | — | ⇒ `unknown(staleEvidence)`; finding retained `historical` |

A pack may opt a predicate down from `rechecked` to `attested` via a signed declaration `(requireTrust pred attested reason author expiry)`. The opt-down is recorded in the certificate and surfaced in the answer. Defaults are never loosened implicitly.

### 7.4 Reason codes (closed enum)

| Group | Codes |
|---|---|
| Support / time | `staleEvidence`, `expiredEvidence`, `clockAnomaly`, `trustClassInsufficient`, `unverifiedRemote`, `redactedPremise` |
| Observation | `observationNotSealed`, `sensorGradeInsufficient`, `inventoryPartial`, `versionTokenMissing` |
| Knowledge | `staleKnowledge`, `feedUntrusted`, `feedPinMissing` |
| Crypto / identity | `signatureInvalid`, `hashMismatch`, `epochExpired`, `keyRevoked`, `peerUnauthorized`, `scopeNotOwned`, `scopeOverlap` |
| Coverage | `coverageNotDischarged`, `domainNotEnumerable`, `scopeUnavailable`, `familyNotAttested`, `fleetScopeNotBounded`, `cellTooLarge` |
| Input / form | `unsupportedForm`, `unstratifiable`, `nonCanonicalInput`, `pinMismatch`, `versionIncompatible`, `schemaInvalid`, `resourceLimitExceeded`, `cycleDetected`, `blobUnavailable` |
| Policy | `policyConflict`, `incomparablePolicy`, `packWindowDivergent`, `notImplemented`, `ambiguousBinding`, `conflictUnresolved`, `fixtureInProduction` |
| Control | `preconditionDrift`, `rollbackUnsupported`, `applyAmbiguous`, `bundleExpired` |
| Access | `quotaExceeded`, `authorizationDenied` |

Adding a code is a spec change with a conformance vector.

### 7.5 tq mapping

| tq | Answer |
|---|---|
| `pass` | `compliance=pass`, `findings=[]` |
| `fail` | `findings≠[]` |
| `open` | `compliance=unknown` |
| `unsupported` | `compliance=unsupported` |

---

## 8. Freshness and time

On receipt of an attestation for `(scope, family)`, the receiver records `receiptMono` from its **local monotonic clock**:

```
effectiveTtl = min(senderProposedTtl, receiverPolicy.maxTtl)
staleAt      = receiptMono + effectiveTtl
unknownAt    = receiptMono + 2 · effectiveTtl
```

State machine `fresh → stale → expired`. `stale` facts remain citeable as `historical`; they support neither a `current` finding nor a `pass`.

**Sender clocks are claims.** `ts` is used only for (a) anomaly detection — `|senderTs − receiverWall| > skewBound` ⇒ `clockAnomaly`, which can only tighten verdicts; and (b) conflict-window comparison, where ambiguity yields `conflictUnresolved`, never suppression. There is no sender-declared skew field.

**Ordering** is by `(epoch, seq)` per `(instance, scope)`. Delivery is at-least-once; idempotence by `contentHash`.

**Fixtures and declared artifacts are timeless.** `fixture` is exempt by axiom; `declared` freshness is keyed to the artifact hash, not the clock — a config does not expire, it is superseded. `production` rejects fixture leaves for current verdicts (`fixtureInProduction`).

Ticks are an attestor implementation detail, never semantics.

---

## 9. KIF/1 grammar and rule fragment

### 9.1 Grammar

```
document   := form*
form       := '(' sentence ')'
sentence   := atom | connective | quantified | rule
atom       := relation term+
connective := 'and' sentence+ | 'or' sentence+ | 'not' atom
            | '=>' sentence sentence | '<=>' sentence sentence
quantified := ('forall' | 'exists') '(' variable+ ')' sentence
rule       := '=>' body head
body       := atom | '(' 'and' literal+ ')'
literal    := atom | '(' 'not' atom ')'
head       := atom
term       := variable | symbol | string | number | functional
variable   := '?' [A-Za-z][A-Za-z0-9_-]*
symbol     := [A-Za-z_][A-Za-z0-9_.:-]*
string     := '"' (escaped | [^"\])* '"'
number     := '-'? digits ('.' digits)?
functional := '(' symbol term+ ')'          ; ground input facts only, opaque
```

Comments (`;` to LF) are stripped before hashing. `<=>` expands to two rules. `or` in a body expands to multiple rules. `exists` over body variables is projection sugar (variables absent from the head). `forall` binds implicitly; all rule variables are universally quantified.

### 9.2 Well-formedness constraints

1. Every relation has a declared arity; mismatch ⇒ `schemaInvalid`.
2. `domain`/`range` declarations are **type constraints**, checked at ingestion; violation ⇒ `schemaInvalid`.
3. Heads are single atoms (no disjunctive heads).
4. `not` applies only to atoms.
5. Every head variable appears in a positive body literal (range restriction).
6. Functional terms appear only in ground input facts.
7. Rule sets must be stratifiable (§10.2); otherwise `unstratifiable`.

### 9.3 The total pack fragment

Packs may contain only: relation/arity declarations, `domain`/`range`, taxonomy declarations (§10.3), constraint declarations (§10.4), Horn rules per §9.1, policy definitions (§11.1), soft preferences (§10.6), and policy value declarations (freshness, trust, limits, retention, authorization, redaction). No new builtins, no function symbols, no disjunctive heads, no unstratifiable negation. Evaluation terminates because the active domain is finite and function-free; budgets (§25) bound the work regardless.

---

## 10. Evaluation semantics

### 10.1 Active domain and materialization

```
U = { ground terms in admitted facts } ∪ { constants appearing in rules }
M = materialized ground atoms
B = blocked rule instances (rule, bindings, missingAttestation)
```

Evaluation computes `(M, B)`. Blocked instances are first-class output: they are what makes R1 mechanical rather than aspirational.

### 10.2 Stratification

```
build PDG: node per predicate; edge p→q for rule with head p, body literal q
           label neg if q occurs under 'not'
SCC := tarjan(PDG)
if any SCC contains a neg edge internal to it: refuse(unstratifiable)
level(p) := 0 if no incoming edges
            else max over edges q→p of ( level(q) + (1 if neg else 0) )
canonical order within a level: lexicographic by predicate symbol
```

Stratum 0 is extensional (admitted facts + builtins). The taxonomy stratum (§10.3) is computed next. User/pack strata follow in `level` order.

### 10.3 Taxonomy synthesis

Declarations synthesize rules with stable ids `syn:<declHash>:<n>`:

| Declaration | Synthesized |
|---|---|
| `(subclass A B)` | `(=> (A ?x) (B ?x))` |
| `(equivalent A B)` | both directions + congruence on class symbols |
| `(subrelation r s)` | `(=> (r ?x ?y) (s ?x ?y))`, arities equal |
| `(inverse r s)` | `(=> (r ?x ?y) (s ?y ?x))` |
| `(instance r TransitiveRelation)` | `(=> (and (r ?x ?y) (r ?y ?z)) (r ?x ?z))` |
| `(instance r SymmetricRelation)` | `(=> (r ?x ?y) (r ?y ?x))` |
| `(disjoint A B)` | `(=> (and (A ?x) (B ?x)) (contradiction ?x))` |

`domain`/`range` generate **checks**, not inferences.

### 10.4 Congruence and constraints

**Congruence.** `sameAs` on individuals and `equivalent` on classes induce an equivalence relation. Union-find over ground terms; the **canonical representative is the lexicographically smallest symbol** in the class. All facts are rewritten to representatives *before* hashing and derivation, so `contentHash` and `derivationId` are congruence-stable. Congruence closure runs once after the taxonomy stratum.

**Constraints.** `(functionalIn r i)` and `(uniqueKey r i j …)` are checked over materialized facts within overlapping validity windows. Violation ⇒ `conflict` (§22.5), never a silent pick.

### 10.5 Fixpoint and blocked-aware NAF

Per stratum, semi-naive iteration:

```
repeat:
  Δ := ∅
  for each rule instance (r, θ) with head at this level:
     positive premises: must be in M (levels ≤ current)
     negative premise 'not q(t)':
        if q(t) ∈ M                    → instance fails (normal)
        elif attestation covers (subject(t), family(q))
             and is fresh, sealed/artifact-grade, owner-signed
                                       → negative premise holds
        else                           → B += (r, θ, missing); instance BLOCKED
     if all premises hold: Δ += headθ
  M += Δ
until Δ = ∅ or budget exceeded (⇒ resourceLimitExceeded)
```

**Goal resolution is three-valued:**

| Outcome | Condition |
|---|---|
| `derived` | goal ∈ M |
| `refuted` | every grounding instance fails, with complete knowledge for every premise family |
| `blocked` | some instance ∈ B, or a premise family lacks coverage |

Findings are `derived` goals. Compliance requires **all** goal instances `refuted` **and** coverage discharged. `blocked` ⇒ `unknown`. This is a deliberate three-valued evaluation, not well-founded semantics.

### 10.6 Intervals and soft rules

**Intervals.** Each fact carries a validity interval: `declared` → the artifact's lifetime; `observed` → its window; `derived` → the **intersection of premise intervals** (empty intersection ⇒ the derivation is discarded). Interval comparison uses the builtin algebra `before / overlaps / during / meets`. No separate temporal fixpoint.

**Soft rules.** `(soft ruleId weight)` annotations produce **preferences**, consumed only by repair ranking and the relaxation menu. They never enter `M`, never affect a verdict.

**Well-founded semantics is removed.** Revision 1 listed WFS for soft/temporal strata; it added a second truth semantics for no benefit once soft rules are preferences and time is an algebra. Unstratifiable rule sets are **refused** (`unstratifiable`), not given a different semantics. This is a scope reduction, stated as such.

### 10.7 Builtins (fixed allowlist)

`versionCompare`, `versionInRange`, `intervalBefore/Overlaps/During/Meets`, `stringMatch` (bounded regex, no backtracking catastrophes: RE2-style), `arith` (bounded integers), `hashOf`, `scopeContains`, `count` (over materialized sets only). Each is total, budgeted, and re-executable by the checker. No user-defined builtins.

---

## 11. Policies, packs, composition, relaxation

### 11.1 Policy object

```
(policy NoCriticalRunningCVE
  (version 3)
  (subjectClass Artifact) (subjectArg 1)
  (violation
    (=> (and (runningArtifact ?x ?a) (advisory ?c ?a ?sev)
             (versionInRange ?a ?c) (eq ?sev Critical))
        (violation ?x NoCriticalRunningCVE)))
  (knowledgeDeps osv)
  (requireTrust rechecked)
  (maxCellSubjects 500)
  (severity high)
  (relaxations (excludeScope …) (raiseSeverity …)))
```

`closureFamilies(P)` is computed **statically** from the violation head's rule dependency closure (§13.2) and published in the policy descriptor, so an operator can see the cost of a `pass` before running it:

```
$ sumo policy show NoCriticalRunningCVE
pass requires: running@cell, advisory@feed:osv, versionRange@builtin,
               inventory(Artifact)@cell   — 3 scopes, 1 feed, max 500 subjects
```

### 11.2 Pack composition

A pack set is a set of content-addressed packs. Composition rules:

1. **Declarations and rules**: union. Duplicate rule ids with different bodies ⇒ `policyConflict`, refuse the set.
2. **Policies**: same `policyId` with different bodies or versions ⇒ `policyConflict`, refuse. No silent precedence.
3. **Constraints**: conjunctive — all apply.
4. **Policy values** (freshness, trust, limits, retention, quotas): compose by **most restrictive wins** (meet). The composed value is hashed into the evaluation context.
5. **Overrides**: `(overrides oldId newId reason)` is legal only *within one pack*, signed by that pack's authority, and recorded. Cross-pack override is forbidden.
6. **Soft preferences**: union, ranked by weight then id.

### 11.3 Relaxation menu

A relaxation is a named, signed weakening: exclude a scope, raise a severity threshold, downgrade required trust, extend a feed age. Semantics:

- Applying relaxation `R` to policy `P` yields `P@R` with a **new policyId**.
- The answer displays `pass(P@R)` and **never** `pass(P)`. Relaxation cannot manufacture a pass of the original policy — R1 is preserved by construction.
- Relaxations carry author, reason, expiry; they appear in the certificate, the answer, and the journal.
- The menu is ranked by soft preferences; ranking is kernel-owned and identical across platforms.

---

## 12. Certificates and evaluation context

### 12.1 Structure

```
Certificate (sumo-cert/1) := {
  certVersion, derivationId, proofId, goal,
  evaluationContext,
  leaves  : [ Leaf ],
  rules   : [ { ruleId, ruleHash, packPin } ],
  nodes   : [ Node ],
  coverage: CoverageReport,
  answer  : Answer,
  sig
}

Leaf := { factHash, fact?, sourceClass, origin, trust, freshness,
          attestationChain?, receiptRef? }

Node := { nodeHash, round, kind, ... }
  kind = leaf   : { leafRef }
       | rule   : { ruleId, bindings, premises: nodeHash[] }
       | builtin: { builtinId, inputs, result }
       | naf    : { atom, scopeAttestation, snapshotRef }
       | blocked: { ruleId, bindings, missingAttestation, reasonCode }
```

`round(leaf)=0`; `round(n) = 1 + max(round(premises))`. Canonical node order: `(round, kind, ruleId, sorted premise hashes, canonical bindings)`.

**Blocked nodes are mandatory content.** A certificate claiming `pass` with no blocked nodes and incomplete coverage is invalid; a certificate claiming `unknown` must name the blocking nodes.

Remote leaf:

```
(attested (observedRunning "api-7f9c" "pkg:generic/openssl@3.0.1")
          peer "peer:sha256:…" instance "inst:sha256:…" epoch 7 seq 412
          snapshot "snap-…" versionToken "rv:8891"
          hash "sha256:…" sig "ed25519:…" proof "sha256:…")
```

Absence attestation (positive encoding; no classical negation in the object language):

```
(attestsAbsent peer scope family factHash snapshot versionToken epoch issuedAt ttl sig)
```

Usable for conflict detection; never a substitute for `completeFor`.

### 12.2 Evaluation context

```
EvaluationContext := {
  profile        : conformance | production
  ontologyProfile: core-only | core+sumo
  engineProfile  : core | full
  issuedAt, issuedMonoSeq,
  corpusPin, ontologyPins[], packPins[], ruleSetHashes[],
  freshnessPolicyHash, trustPolicyHash, limitsProfileHash,
  retentionPolicyHash, peerKeySetHash, revocationListHash,
  feedPins : { feedId : {pin, feedTimestamp} },
  scopeManifestUnion[],           # the pinned snapshots recursion ranged over
  cell : Scope | null,
  receipts : { attestationId : receiptOffset }   # issuer-side, for validAsIssued
}
```

**Checker API:**

```
check(cert, ctx) → { validAsIssued : bool,
                     validNow      : Answer,
                     reasons       : ReasonCode[] }
```

`validAsIssued` recomputes freshness from `ctx.receipts`. `validNow` recomputes from the **verifier's own receipt store**. Two answers, never conflated. The wire carries `contextHash` beside `proofId`. Absolute, context-free truth claims are non-conformant.

---

## 13. Coverage calculus

### 13.1 Why the whole closure

To refute a derivation you must refute **every** rule that could produce it. A rule fails if any positive premise is absent or any negative premise holds. Proving a positive premise *absent* requires completeness of that premise's family. Therefore compliance depends on completeness of **all** families in the closure — not merely the negated ones. Revision 1's "negative families only" was unsound and is corrected here.

### 13.2 Closure computation

```
closureFamilies(P):
  R := all rules reachable from head (violation ?x P) via the PDG,
       including synthesized taxonomy rules
  F := { family(q) | q a predicate in R, q not a builtin }
     ∪ { inventoryFor(subjectClass(P)) }
     ∪ knowledgeDeps(P)
  return F
```

Computed statically, published in the descriptor, and recomputed by the checker from the pinned rule set (never taken on faith from the certificate).

### 13.3 Discharge conditions

For cell `S` and family set `F = closureFamilies(P)`, the obligation is a set of triples `T = {(scopeᵢ, familyⱼ, snapshotᵢⱼ)}`. Discharge requires **all**:

1. **Scope cover.** ∀j ∈ F: `⋃ᵢ subtree(scopeᵢ) ⊇ subtree(S)`, modulo delegations.
2. **Family cover.** Every scope in each cover attests that family.
3. **Grade.** Each attesting family is `artifact` or `sealed`, with artifact hash or `versionToken` recorded. `scan`/`sampled` ⇒ `observationNotSealed`.
4. **Domain enumerability.** `inventoryFor(C)` is complete over the cover; else `domainNotEnumerable`.
5. **Ownership & validity.** Each attestation signed by the exclusive effective owner, epoch-valid, unrevoked.
6. **Freshness.** Each attestation `fresh` under receiver policy.
7. **Knowledge.** Each feed pin present, `feedAge ≤ maxAge`, trust opt-down declared if required.

The report always names required, discharged, and missing — even when the answer is a finding and coverage was unnecessary.

### 13.4 Bounded cells

```
cell := an explicitly named scope S with |subjects(inventory(C) ∩ S)| ≤ P.maxCellSubjects
```

`compliance = pass` is issuable **only** for a bounded cell with fraction 1.0 exact. A query whose scope is not a bounded cell returns findings + coverage and `compliance = unknown(fleetScopeNotBounded)`. This is permanent (R-2), not a maturity gate.

### 13.5 Fractional coverage

```
fraction = |subjects with every family in F discharged and fresh|
           / |subjects enumerated by inventoryFor(C) over S|
```

If the inventory itself is partial, `fractionKind = lowerBound` and `inventoryPartial` is reported. The primary fleet answer is:

> *"13 findings; 98.7% of 1,204 artifacts covered; 16 subjects unknown (`expiredEvidence`), listed; relative to osv pin sha256:…, age 6h."*

That answer is always available, always honest, and is the product.

---

## 14. The checker

Total, bounded, zero-shared-code, own KIF reader. Depends on nothing else in the repo.

```
check(cert, ctx):
  1  reject non-canonical bytes; enforce size/depth budgets
  2  verify sig over canonical bytes; epoch validity; revocation status
  3  verify ctxHash; resolve all pins (corpus, ontology, packs, feeds) locally
  4  build node map; detect cycles (⇒ cycleDetected); topological order by round
  5  for each node:
       leaf    : verify factHash; sourceClass rules; attestation chain recursively
                 (depth-bounded); compute trust and freshness
       rule    : fetch rule by hash from pinned pack; apply bindings; verify each
                 premise matches (post-congruence); recompute head; compare
       builtin : re-execute under budget; compare result
       naf     : verify scope attestation covers (subject, family), grade, owner,
                 freshness; verify atom absent from the materialized snapshot union
       blocked : verify the missing attestation is genuinely absent from ctx
  6  recompute closureFamilies from the pinned rule set; verify coverage discharge
  7  recompute Answer from leaves + coverage + blocked nodes
  8  compare with claimed Answer; any mismatch ⇒ invalid
  9  return { validAsIssued (ctx.receipts), validNow (local receipts), reasons }
```

The checker is the **R1/R1-F oracle**. An engine's own verdict is advisory even locally. Phantom types and sealed ADTs (§17.3) are defense in depth, never the enforcement point.

---

## 15. Engines and conformance

- **`kernel/`** — Java 25, profile `full`, native `sumo`/`sumo-check` (millisecond startup makes stdio cheap), jar, C-ABI shared library.
- **`kernel-nix/`** — pure Nix, profile `core`, the eval-time pre-gate. Retained because pure eval cannot run binaries — a substrate constraint, not a trust strategy.

**Three requirements, not one:**

| # | Requirement | Scope |
|---|---|---|
| 1 | Semantic equivalence — identical answers and answer sets | cross-engine, common profile |
| 2 | Cross-checkability — every engine's certs accepted by every other checker; four tamper variants refused both directions | cross-engine, mandatory |
| 3 | Byte stability — identical canonical bytes across runs, machines, GC/JIT variation | **within** an engine only |

Cross-engine byte identity is **not** required: it would force identical algorithms and destroy the independence it was meant to buy. A verdict disagreement fails the build with both proofs attached; a proof-shape difference does not. A canonical proof normal form may be emitted for human diffing — diagnostic only.

Deployment freedom: reason with the native `core` engine or invoke the kernel over stdio/library; conformance guarantees agreement on the common profile.

Embedding forms: native CLI, jar, C-ABI shared lib (default for embedding, §26.5). Optional, conformance-gated: WASM, Truffle. Edition limits stated: bounded isolates require Oracle GraalVM; native JFR gaps mean macOS runs the Graal side in JVM mode.

---

## 16. Upper domain

### 16.1 core.kif

Marked `provisional` until nixos, graal, k8s, oci and one lift-only adapter have exercised it; **frozen at Phase 3**, after which changes require review plus full re-conformance.

**Classes:** `Agent`, `Peer`, `Host`, `Process`, `Service`, `DeclaredService`, `NetworkService`, `Artifact`, `Listener`, `Socket`, `User`, `Identity`, `Secret`, `File`, `Capability`, `Dependency`, `Advisory`, `License`, `Version`, `Policy`, `Message`.

**Relations:** `dependsOn`, `provides`, `listensOn`, `runsAs`, `declaredRunning`, `observedRunning`, `observedListener`, `runningArtifact`, `drift`, `completeFor`, `attestsAbsent`, `freshSnapshot`, `peer`, `attests`, `trustAnchor`, `owns`, `delegates`, `conflict`, `scopeOverlap`, `conservativeExtension`, `violation`.

**Declarations:**

```
(functionalIn runningArtifact 1)     (uniqueKey observedListener 1 2)
(subjectArg observedRunning 1)       (inventoryFor Artifact running)
(family running observedRunning)     (family listener observedListener)
(sensorGrade observedListener sealed)   ; k8s watch
(sensorGrade hostListener scan)         ; plain Linux ss
(instance dependsOn TransitiveRelation)
```

### 16.2 Conservative extensions

```
(subclass NixosService Service)        (subclass NixPackage Artifact)
(subclass SystemdUnit DeclaredService) (subclass MavenArtifact Artifact)
(subclass GraalImage Artifact)         (subclass NativeImage Artifact)
(subclass K8sDeployment Service)       (subclass Peer Agent)
(subclass Message CommunicationAct)
```

Platform domains may add subclasses and relations; never redefine core terms or invent parallel vocabularies. The kit rejects a parallel `Listener` with a reason. `(conservativeExtension nix-domain core "sha256:…")` is itself a fact.

### 16.3 Crosswalks

Hub-and-spoke through core, never pairwise N×M, using the existing crosswalk machinery: typed mappings with **explicit nulls**. A NixOS `declaredService`, a Graal `declaredListener`, and a k8s `Service` all land on `NetworkService`/`Listener`; unmapped concepts return `null` on purpose.

### 16.4 Ontology profile — the SUMO question, resolved

The N×M argument justifies a shared core vocabulary of ~30 classes; it does not by itself justify a 20k-term upper ontology in the control plane. Rather than leaving this pending, it is a **declared configuration**:

| Profile | Control plane | Corpus role |
|---|---|---|
| **`core-only`** (default) | `core.kif` only; subsumption over core classes | corpus pinned for crosswalk targets and reproducibility |
| **`core+sumo`** | core + SUMO upper terms; full subsumption | corpus load-bearing; required by breadth demos |

Both profiles have conformance vectors. Phase 0 runs the ablation (fleet-CVE and listener-agreement policies under both) and records which terms, in which rule, produce which effect. A deployment may switch profiles; the profile is in the evaluation context, so answers are never silently incomparable.

---

## 17. Codegen (specified now, built at Phase 5)

Deferred until three hand-written adapters exist. A lens DSL designed from two idiosyncratic samples will not survive K8s multi-document YAML, overlays, and templating.

### 17.1 Projections

| Declaration | Generated |
|---|---|
| `(domain vulnerable 1 Artifact)` | fact-shape validators (Java sealed types; Nix `well-typed`) |
| `(instance dependsOn TransitiveRelation)` | Horn rules in every engine |
| `(lensBinding servicePort graal "…#/…" json)` | lifter, parser, printer, patch template |
| `(lensBinding servicePort nix "services.…port" option)` | Nix lifter, option-path provenance, single-option patch |
| relation inventory + fact shapes | wire codecs, CLI verbs, `--json` schemas, docs, fixtures |
| lens bindings over Graal metadata files | **serializers for those files** |

**Correction carried forward:** native-image reachability metadata describes Java program elements accessed reflectively. It is not derivable from domain facts about services and advisories. Revision 1's dogfooding claim was a category error and is withdrawn; what is generated is the codecs for the metadata files the lenses read and write.

### 17.2 Laws and provenance

`parse ∘ print = id` on the corpus; `lift ∘ render = id` on fixtures. CI tests. Bindings without a sound inverse return `noEdit(reason)`.

Bindings that lift **rendered** Helm/Kustomize output declare `provenanceKind: rendered` and carry the render pin; a patch targeting rendered output is refused (`unsupportedForm`) unless a source-level inverse is declared.

### 17.3 Exhaustiveness and phantom classes

Sealed ADTs (`Sym | Str | Num | Var | Form`) make new term forms a compile error everywhere; Nix uses generated `well-typed` gates. Phantom classes `Raw`, `Observed`, `Derived`, `CertifiedForeign` prevent APIs needing attested facts from accepting raw ones; NAF requires a scope token. Defense in depth — enforcement lives in the checker.

Output is small, deterministic, **committed**, byte-stable, diffable. The "generated-artifact ratio" metric is removed as inflatable; §26.4 replaces it.

---

## 18. Platform contract (`sumo-abi/1`)

### 18.1 Verbs by owner

**Kernel-owned:** `derive`, `gate`, `check`, `rank`, `plan`, `coverage`. Platforms never implement these.

**Platform-owned, pure:**

| Verb | Signature | Contract |
|---|---|---|
| `describe` | `() → Declaration` | identity, platform, ABI level, engine/ontology profile, pins, scopes owned, families + **sensor grades**, domain KIF. L0 emits a committed manifest, not a handshake. |
| `lift` | `(source) → Fact[]` | pure, deterministic, provenance per fact |
| `render` | `(Patch) → Source'` | inverse lens, single edit, no side effects |
| `export` | `(scope, asOf) → SignedManifest` | the gate's only window on remote truth |

**Platform-owned, effectful:**

| Verb | Signature | Contract |
|---|---|---|
| `observe` | `() → Snapshot` | facts + FactMeta + grade + `versionToken` + window + `completeFor[]` + `(scope, family)` + `seq` |
| `rebuild` | `() → RebuildResult` | invoke native build/apply; no policy logic; must report prior-state handle for rollback |
| `door` | declaration | where the kernel gate hooks and how failure aborts |

**SDK-owned:** tick, apply state machine, store, quotas, journal, wire. `apply` is not a platform verb.

### 18.2 Capability levels

| Level | Verbs | Examples |
|---|---|---|
| **L0 Lift** | describe, lift, export | dbt, OpenAPI, git/CODEOWNERS, IAM exports, OCI/SBOM. Offline producers; no daemon, no wire. |
| **L1 Observe** | + observe | Linux/systemd, k8s watch, registry tags |
| **L2 Gate** | + door | NixOS eval assertion, Graal `Feature`, k8s admission, CI check |
| **L3 Act** | + render, rebuild | NixOS rebuild, native-image rebuild, kubectl apply |

Unsupported verbs report reason codes.

### 18.3 Doors

| Platform | Cheap pre-gate | Authoritative door | Actuation |
|---|---|---|---|
| NixOS | pure-Nix eval assertion (`core`) | eval assertion; optional build-phase `sumo gate` | option patch → `nixos-rebuild` |
| GraalVM | client-side lint | `SumoGateFeature.duringAnalysis` in `native-image` | metadata/flag patch → rebuild |
| k8s | client-side lint | admission webhook / CI check | server-side apply, re-gated |
| Linux | — | `sumo guard` in CI / pre-commit | suggested patch; human applies |
| OCI | — | publish-time check | tag/digest bump |
| CI | — | pipeline exit code | pipeline patch |

**Nix-eval crux, three options:** (1) now — the pure-Nix evaluator is the eval-time gate, conformance-bound at `core`, proofs re-checked by the reference checker; (2) build-moment authority — the derivation's build phase runs `sumo gate`, no IFD, violation fails the build with the proof; (3) IFD endgame — rejected by default, cache/purity costs stated.

### 18.4 Sensor declaration is mandatory

Every observed family declares its grade and, for `sealed`, the version-token mechanism. The kit refuses `completeFor` from `scan`/`sampled` families at ingestion. This is where §5.4 becomes mechanical.

### 18.5 `export` and pin-only enforcement

`export(scope, asOf) → SignedManifest` produces the pinned artifact through which remote truth reaches a gate: feed caches, peer declarations, pack sets, snapshot manifests. Conformance requires:

- **Determinism** — identical inputs ⇒ identical bytes.
- **Closure** — every artifact the gate will read is named transitively with hashes.
- **Negative test (mandatory)** — a gate that attempts network I/O or reads outside its pin set **must fail**, enforced by substrate (Nix purity, native-image closed world, CI sandbox) and asserted by a test that deliberately attempts the violation.

### 18.6 Adapter backlog

New platform cost = conservative extension + lenses + sensors + one door + kit pass. Estimates are derived from measured velocity (§28.3), not asserted.

| Adapter | Level | Content | Phase |
|---|---|---|---|
| nixos | L3 | option paths; systemd/`/proc`/`ss`; eval + build doors | exists |
| graal | L3 | metadata/flags/GAV; JFR + `jcmd`; `Feature` | 3 |
| k8s | L2→L3 | manifests/overlays/NetworkPolicy/SBOM; watch (`sealed`); admission | 3, hand-written first |
| linux | L1→L2 | graduate `observe.sh`, `host-facts.sh` (`scan`) | 3 |
| oci | L1 | labels, SBOM, signatures | 3 |
| ci, maven/gradle | L0→L2 | pipeline order; GAV closure, licenses, CVEs | 6 |
| dbt, openapi, git, env | L0 | lineage, schema evolution, ownership, completeness | deferred |
| iam | L0 | effective permissions | deferred — semantics is research, not an afternoon |
| terraform | L0→L2 | plan JSON, plan-time gate | deferred |

---

## 19. FactStore

Append-only, content-addressed; the wire's local half.

- Immutable hash-named cells with FactMeta; a **snapshot is a manifest of hashes**.
- `derivationId` keys proof reuse across ticks; `proofId` keys the signed contextual artifact.
- Gossip is delta-of-manifests; dedup free; replay safe by `contentHash`.
- Per-peer quotas enforced **before** the store (§25.4).

**Retention is a policy with a horizon:**

```
retentionPolicy := { horizon, checkpointInterval, auditChain: retained }
```

Signed checkpoint manifests each interval; tombstones for superseded scopes; compaction removes cells unreachable from any retained checkpoint. The checkpoint chain is retained, so history stays provable without retaining every cell. `retentionPolicyHash` is in the context.

Gates read pinned exports only, never live peers (R-3).

---

## 20. Wire (`sumo-wire/1`)

### 20.1 Performatives

| Performative | Payload | Receiver obligation |
|---|---|---|
| **HELLO** | identity, peer key, epoch, platform, ABI level, engine/ontology profile, wire/cert version **ranges**, pins, scopes owned, families + grades | negotiate (§20.3); mismatch ⇒ REFUSE, or proceed only where a declared `conservativeExtension` covers the query |
| **ATTEST** | snapshot/delta + FactMeta + `completeFor` + grade + `versionToken` + epoch + seq + sig | observations/declarations only; admit as `observed-remote` with chain; else quarantine |
| **REFUTES** | `attestsAbsent` claims | same admission; conflict detection only; never licenses NAF alone |
| **ASK / TELL** | query + scope + cell / Answer + certRef + coverage, or explicit `null`/`unknown` | authorize; re-check before admitting; never silence-as-no |
| **REFUSE** | reason codes | surface them |
| **FETCH** | contentHash → blob | verify hash, sig, closure depth, cycles, budgets |
| **SUBSCRIBE / NOTIFY** | scope + family patterns / findings, drift, repair events + certRef | authorization by scope; signed, hashed, replay-protected; same re-check as TELL |
| **PROPOSE / ACCEPT / VERDICT** | bundle / acceptance / gated result + proof | verified and applied by the target under §23; VERDICT advisory |
| **PACK** | pack announcement + adoption window (§23.5) | hash-pinned, signed, sandboxed |
| **REVOKE** | revocation list signed by **peer identity keys** | apply immediately; epoch-invalid signatures rejected regardless of TTL |

No performative carries a bare derived fact as truth.

### 20.2 Envelope

Pretty-printed here; canonical form is sorted keys, no whitespace, LF.

```json
{ "v": "sumo-wire/1", "id": "msg-9f2c…", "kind": "ATTEST",
  "from": "inst:sha256:ab12…", "peer": "peer:sha256:cd34…", "epoch": 7, "seq": 412,
  "alias": "sumo://acme/prod/host-7/nixos",
  "ts": 1764000000, "ttl": 120,
  "ontology": ["sha256:core…"], "packs": ["sha256:pack…"],
  "contextHash": "sha256:ctx…", "hash": "sha256:7c4e…", "sig": "ed25519:…",
  "body": { "snapshot": "snap-41c…", "scope": "host:nixos-1", "family": "listener",
            "sourceClass": "observed", "grade": "sealed", "versionToken": "boot:…:41",
            "completeFor": ["listener"], "kif": "(observedListener …) …" } }
```

No sender skew field. `ttl` is a proposal capped by receiver policy. Large bodies are `{"blob":"sha256:…"}`; the blob hash is inside the signed envelope; closure verification is transitive and depth-bounded.

### 20.3 Version negotiation

Peers advertise `wireVersions{min,max}` and `certVersions{min,max}`. Non-empty intersection ⇒ highest common version; empty ⇒ REFUSE(`versionIncompatible`). Every bump ships an N−1 adapter for at least one release cycle. Mixed-version fleet is a conformance test.

### 20.4 Authorization, redaction, disclosure

- Query authorization by `(scope, family)` against `peers.kif` and pack policy; denial ⇒ `authorizationDenied`.
- Redaction policy for sensitive families (secrets, identity, capability), applied before answering.
- Audit journal of who asked what and what was redacted.
- **Stated tradeoff:** a redacted proof cannot be re-checked, so it **downgrades to `attested`**, and any `pass` resting on it becomes `unknown(trustClassInsufficient)` unless policy explicitly permits `attested`. Proof-carrying transparency and least privilege genuinely conflict; the lattice models it rather than hiding it.

### 20.5 Ordering, delivery, backpressure

At-least-once; idempotence by `contentHash`; per-`(instance, scope)` ordering by `(epoch, seq)`. Per-peer token buckets and size caps before the store. `attestationRate` is observable and governable — detection complements protection, never replaces it.

### 20.6 Packs are untrusted input

Graal: resource-bounded Truffle sandbox (bounded isolates need Oracle GraalVM). Nix: total fragment (§9.3), pre-validated size/depth, process timeout. **Purity prevents exfiltration, not divergence or memory exhaustion** — the Nix side needs limits too.

### 20.7 Transports

- **Ships:** newline-delimited envelopes over stdio/UNIX socket and HTTP+JSON; static `peers.kif` discovery.
- **Later:** NATS JetStream (content-hash subjects), HTTP+SSE, mDNS, optional mTLS/TLS.
- **Async:** git/OCI for pack and manifest distribution to offline gates.

mDNS/NATS discover *addresses*, never *trust*.

---

## 21. Identity and trust

### 21.1 Identity is a key

```
instanceId = sha256(instancePublicKey)
peerId     = sha256(peerIdentityPublicKey)
```

Platform, toolchain, and pins are **attested attributes** in HELLO, evaluated by policy (`minimumToolchain`, `allowedPins`). Binding them into identity would make every patch a fleet-wide trust ceremony.

### 21.2 Two-tier keys with epochs

- **Peer identity key** — offline, cold, high ceremony. Signs instance certificates and revocation lists.
- **Instance signing key** — hot, short-lived, bound to an **epoch** with a validity window, certified by the peer identity key.

Every attestation carries its epoch. Expired-epoch or revoked-key signatures are rejected regardless of TTL. Rotation is routine: issue a new instance key under the next epoch; peers accept it because they trust the peer identity key. No fleet surgery.

### 21.3 Revocation and the trust-root ceremony

Revocation propagates as `REVOKE`, signed by peer identity keys; `revocationListHash` is in the context. Compromise response is bounded by epoch lifetime, not TTL.

Trust-root changes (adding/removing a peer, changing `owns`/`delegates`) require an **out-of-band N-of-M ceremony** on `peers.kif`, producing a signed, versioned, epoch-stamped root. Never auto-applied, and **explicitly excluded from the bundle mechanism** — the root validates bundles, so using bundles to change it would be circular.

Defaults: N=3, M=2 for fleets under 50 peers; N=5, M=3 above. Ceremony tooling produces a signed diff and a quorum record; the CLI refuses an unsigned root.

### 21.4 peers.kif

Declares peer identity keys, authorized issuers, `owns`/`delegates`, query/subscription authorization, redaction families, freshness/trust/limits/retention pins. `peerKeySetHash` travels in every context.

### 21.5 Bootstrap

Until a trust root is present, an instance runs **local-only self-observation**: lifts, gates, journals its own scope, participates in no federation. The root arrives by ceremony (installation media, configuration management, out-of-band copy), never by discovery.

### 21.6 roguePeer requires positive evidence

- `roguePeer` fires only on positively observed evidence: invalid signature, unlisted key, revoked key, or out-of-authorized-scope attestation.
- **Absence of evidence ⇒ `unknown`**, never a violation. A partitioned peer is not a rogue peer.
- `stalePeer` fires on receiver-side deadline expiry.
- `scopeOverlap` fires on conflicting ownership declarations in the root.

---

## 22. Federated reasoning

### 22.1 Trust classes

`rechecked | attested | assumed`; support is the meet over load-bearing leaves. A federated claim is exactly as strong as its weakest leaf, and it says so, with codes.

### 22.2 Recursive re-checking

A TELL with remote premises carries their certificates by hash (FETCH). The receiver verifies canonical form, signatures, hashes, epochs, revocation, closure depth, cycles, budgets, freshness, coverage, and re-derives each embedded remote proof. Until then the display state is `remote(unverified)`. The four tamper variants are the wire's security tests.

### 22.3 Scoped, blocked-aware NAF

Per §10.5. Unattested negation blocks the instance; blocked instances appear in the certificate; compliance becomes `unknown`. Never `false`.

### 22.4 Coverage in practice

Per §13. Findings federate freely. Compliance is cell-scoped. Fleet answers carry fractional coverage and feed relativization.

### 22.5 Conflicts, precisely

| Phenomenon | Definition | Effect |
|---|---|---|
| **conflict** | Same `(scope, family, subjectKey)`, values violating `functionalIn`/`uniqueKey`, overlapping validity windows. Includes owner self-contradiction. Also `attestsAbsent` vs a present attestation for the same factHash in overlapping windows. | Both retained; `conflictUnresolved` ⇒ compliance `unknown`; packs decide |
| **scopeOverlap** | Two effective owners for one `(scope, family)` | Trust-root violation; non-owner attestations refused |
| **drift** | Cross-family disagreement (`declaredListener` vs `observedListener`) | A **finding** — the system working |
| **succession** | Same key, different values, non-overlapping windows | Not a conflict |

Window overlap is the only place sender timestamps affect semantics; ambiguity yields `conflictUnresolved`, never suppression.

### 22.6 Queries, planning, recursion

The planner decomposes by `(scope, family)` ownership, pushes sub-queries to owners, joins locally, assembles a federated certificate with one origin chain per premise. Unreachable scope ⇒ `unknown(scopeUnavailable)`.

**Recursion without distributed fixpoint:**

> Recursion is computed **locally over a pinned manifest union**. The planner imports a named set of snapshot manifests (`scopeManifestUnion` in the context), materializes their union locally, and computes the fixpoint there. The answer is explicitly relative to that union and its freshness.

Terminating, sound, no cross-instance iteration. **No rule may iterate across instances.** Claims requiring a global fixpoint are `unknown`, not approximated.

---

## 23. Control: bundles, apply, rollback, rollout

### 23.1 Bundle

```
Bundle := {
  bundleId      = contentHash,           # also the idempotency key
  target        : { instanceId, scope },
  preconditions : { corpusPin, packPins[], epochMin,
                    expectedSourceHash, expectedSnapshot },
  patches       : [ Patch ],             # single-lens each
  findingRefs   : [ … ],                 # what it discharges
  simulatedAnswer,
  rollback      : supported | unsupported,
  expiry, sig
}
```

### 23.2 Apply state machine (SDK-owned, journaled, crash-safe)

```
RECEIVED → PRECONDITION_CHECK → RENDER → RELIFT → PREGATE
         → APPLYING → POSTLIFT → POSTGATE → SETTLED
failure exits: REFUSED(code) | ABORTED(stage) | ROLLED_BACK | NEEDS_OPERATOR
```

Rules:

1. **Compare-and-swap.** `expectedSourceHash` must equal the current source `contentHash` at RENDER. Mismatch ⇒ `REFUSED(preconditionDrift)`. This prevents double-apply and lost updates.
2. **Idempotency.** `bundleId` is recorded in a durable applied-set. Re-delivery replays the recorded result and never re-applies.
3. **Write-ahead journal.** Every transition is durable before the effect. On restart, resume from the last durable state.
4. **Pre-gate.** `RELIFT → gate` must reproduce the simulated answer; divergence ⇒ `ABORTED(pregate)`.
5. **Post-gate failure.** If POSTGATE ≠ expected: `rollback: supported` ⇒ revert via the platform's native mechanism (NixOS generation rollback, k8s previous manifest), re-lift, re-gate, state `ROLLED_BACK`; `unsupported` ⇒ `NEEDS_OPERATOR` with the exact prior source and a compensating patch. The finding stays open. Never silent.
6. **APPLYING is the only ambiguous state.** On crash or timeout, resolve by re-lifting and comparing to the expected post-state; if ambiguous ⇒ `NEEDS_OPERATOR(applyAmbiguous)`. Never assume success.
7. **Stage timeouts** are policy values in the context. Every stage bounded.
8. **Reversibility is declared per lens**, not guessed. Platforms without atomic activation declare `unsupported` and are L3-with-manual-fallback.

### 23.3 Cross-platform repair menu

Each entry targets its owner and is verified there:

```
✓ bump the artifact      → oci    : digest pin to openssl@3.0.2   (registry re-lift)
✓ drain the pod          → k8s    : cordon+drain api-7f9c         (watch re-gate)
✓ flip the host firewall → nixos  : single option patch           (re-lift + gate)
```

Minimality is a gate: one lens edit per proposal, each naming the finding it discharges.

### 23.4 Ranking

Kernel-owned, identical across platforms, driven by soft preferences (§10.6) and inverse-lens availability. Uncovered bindings return `noEdit(reason)`.

### 23.5 Pack rollout: two-version adoption window

Atomic fleet cutover is impossible. Instead:

```
AdoptionWindow := {
  from: packSetA, to: packSetB,
  compatStatement: conservativeExtension | policyDelta[ {policyId, kind, comparable: bool} ],
  openedAt, threshold, sig
}
```

- During the window each instance evaluates under its own set; every answer carries its `packPins`.
- A querier holding both sets computes the answer under **both** and reports `answerA`, `answerB`, `delta`.
- Divergent findings ⇒ report both; compliance `unknown(packWindowDivergent)`.
- Policies marked `comparable: false` are **incomparable**: cross-version aggregation is refused (`incomparablePolicy`), never merged.
- The window closes when measured adoption ≥ threshold and a signed `adoptionComplete` attestation exists.
- Trust-root changes are never in a window (§21.3).

---

## 24. Self-observation and dashboard

`Peer ⊑ Agent`, `Message ⊑ CommunicationAct`; performatives are SUMO actions. The fabric applies its own rule shapes to itself: `roguePeer` (positive evidence only), `stalePeer` (receiver deadline), `scopeOverlap` (root), `conflict` (FD violation), `attestationRate` (governable storm) — with the bootstrap and evidence rules of §21.5–21.6 preventing self-referential false verdicts.

The dashboard is the existing TUI, one scope wider: instances, peers, epochs, freshness, findings, **fractional coverage**, feed ages, adoption windows, proof chains. `--json` everywhere; byte-stable `--dump`. Every `pass` shows its cell and coverage boundary; every `unknown` shows its codes.

---

## 25. Security and resource bounds

### 25.1 Threat model

Untrusted KIF text, JSON, and proof DAGs fed into an evaluator: term-depth bombs, exponential DAG sharing, cyclic hash references, quadratic unification, divergent pack eval, disclosure via queries and proofs, resource exhaustion.

### 25.2 Limits (defaults; policy values hashed into the context)

| Limit | Default |
|---|---|
| term depth / nodes per fact | 64 / 4,096 |
| facts per envelope / envelope bytes | 10,000 / 1 MiB |
| blob bytes / closure depth | 64 MiB / 8 |
| proof nodes / steps / rounds | 50,000 / 100,000 / 1,024 |
| unification budget / check wall clock | 5,000,000 steps / 2 s |
| materialized atoms per evaluation | 2,000,000 |
| answer bindings | 100,000 |
| Nix pack bytes / depth / eval timeout | 256 KiB / 32 / 10 s |

Exceeding ⇒ `resourceLimitExceeded` ⇒ `unknown`. Limits are in the context because they change answers. §28.2 validates that target workloads fit.

### 25.3 Canonical-only acceptance; totality

Non-canonical input is rejected, not normalized — removing an entire discrepancy-attack class. The checking language is total: no general recursion, no unbounded loops.

### 25.4 Quotas

Per-peer token buckets before the store: 1 MiB/s sustained, 8 MiB burst, 100 envelopes/s, 1 GiB store quota. Excess ⇒ `quotaExceeded` + REFUSE, journaled.

### 25.5 Fuzzing and adversarial testing are CI gates

Grammar-aware KIF/JSON/proof-DAG fuzzing with a committed seeded corpus; simulator schedule exploration (§26.3). A crash, hang, budget escape, or false `pass` fails the build.

### 25.6 Hash agility

SHA-256 throughout, hardcoded in wire/1. Agility deferred; risk accepted and recorded. A hash break requires a version bump plus the N−1 path.

---

## 26. Build, CI, simulator, metrics, licensing

### 26.1 One pin authority

`resources/pins.json` generates `flake.lock` entries, Gradle verification metadata, and codegen pins. CI asserts generated == committed. `justfile` orchestrates; `flake.nix` builds the NixOS module, `kernel-nix`, and packages the kernel binary (Nix as distribution channel); Gradle (dependency verification on) builds kernel, adapters, native binaries. They meet at the CLI/wire boundary.

### 26.2 Conformance gates (every commit)

1. Semantic equivalence across engines on `core`: 27 tests + 5,505-form oracle.
2. Cross-checkability both directions; four tamper variants refused.
3. Within-engine byte stability across runs and machines.
4. **Coverage suite**: closure computation, all seven discharge conditions positive and negative, `domainNotEnumerable`, partial covers, delegation, non-owner attestations, cell bounds, fractional arithmetic.
5. **Sensor-grade suite**: `completeFor` from `scan`/`sampled` refused at ingestion; NAF over them blocks; findings still produced.
6. **Knowledge suite**: stale feed ⇒ compliance unknown, findings retained; missing opt-down ⇒ never pass; relativized rendering asserted.
7. **R1-F property suite** under adversarial schedules: stale, expired, partition, missing attestation, revoked key mid-flight, epoch expiry, lying peer, pin mismatch, conflict, scope overlap ⇒ correct codes.
8. **Protocol goldens**: canonical rejection, hash/sig/epoch/replay edges, version negotiation incl. mixed-version fleet, blob closure/cycles, quota exhaustion, authz denial, redaction downgrade.
9. **Control suite**: CAS refusal, idempotent re-delivery, crash at every stage, post-gate failure with and without rollback, APPLYING ambiguity resolution.
10. **Rollout suite**: two-version window, divergent answers, incomparable policies refused.
11. Adapter kit per level; unsupported verbs with codes; subclass rule enforced.
12. **Pin-only negative test**: gate attempting network I/O or out-of-pin reads must fail.
13. Checker fuzzing; no crash, hang, budget escape, false pass.
14. Round-trip laws for generated code (Phase 5+).
15. Scene transcripts under the simulator, byte-stable.
16. Matrix: linux x64/aarch64, macOS aarch64 (Graal side JVM-mode where native JFR is unavailable).
17. 24 h two-peer soak — a liveness/leak gate, **not** the honesty gate; items 7 and 13 are.

### 26.3 Deterministic simulator

`sim/`: single-threaded event loop, logical clock, seeded PRNG, deterministic delivery, fault injection (partition, delay, reorder, duplicate, lie, pin mismatch, revocation mid-flight, clock jump, crash during APPLYING). R1-F must hold under **all explored schedules**, with shrinking and a committed schedule corpus. Scene transcripts are produced here, then replayed on the compose harness for realism — where the assertion is **answer equivalence**, not byte identity, because real sensors are not deterministic.

### 26.4 Metrics

| Metric | Target |
|---|---|
| hand-written LOC per platform (excluding generated) | measured, reported, bounded per phase |
| reaches into kernel internals from platform code | **0** |
| time-to-first-conformant-adapter for a new L2 platform | measured in Phase 3; becomes the estimate basis |
| coverage fraction distribution across fleet queries | dashboarded; drives cell sizing |
| `unknown` rate by reason code | operational health |

### 26.5 Licensing gate (before binaries ship)

LGPL-2.1 kernel embedded via statically linked native-image raises relinking obligations. Decision required before Phase 2 distributes binaries: **(a)** default — distribute as a dynamically linked shared library (`native-image --shared`) so downstream can relink; **(b)** static plus relinkable objects and link script; **(c)** explicit linking exception, requiring counsel. The corpus is carried byte-identical under its original terms, pinned and unmodified.

### 26.6 Product acceptance

> **W1: "Why is this service non-compliant, and what single change fixes it?" — across NixOS + Graal + k8s.**

| Criterion | Target (re-based after Phase 0) |
|---|---|
| Correctness | every finding carries a certificate that re-checks on a second implementation against a stated context |
| Minimality | ≤ 1 lens edit per finding, each verified by its target before apply |
| Honesty | every answer ships fractional coverage, feed relativization, and reason codes; no `pass` outside a bounded cell |
| Latency | end-to-end < 60 s on the compose harness |

---

## 27. Worked scenes

Scenes 01–05 unchanged (proof/tamper tour, capability atlas, org pages, crosswalk, gate + relaxation). Breadth demos unchanged.

### Scene 06 — distributed D1

```
1 · Declarations, each owned by its scope
   graal-app  ATTEST (dependsOn "com.acme.app" "services.postgresql")
                     (needsPort "com.acme.app" "5432" "host:nixos-1")   grade artifact
   nixos-1    ATTEST (firewallTcpOption … allowedTCPPorts=[])            grade artifact
                     completeFor listener @ host:nixos-1, token cfg:sha256:…

2 · One rule, two instances, one certificate
   $ sumo ask '(violation com.acme.app NoFirewallAllowance)' --scope fleet:acme
   findings: [ NoFirewallAllowance @ com.acme.app ]
     (needsPort …)          [graal-app, sha256:3f…]  attested ✓ fresh ✓
     (firewallTcpOption …)  [nixos-1,  sha256:9b…]  rechecked ✓ fresh ✓
   compliance: unknown (fleetScopeNotBounded)
   coverage: 1.00 exact over host:nixos-1; fleet fraction 0.42 (lowerBound, inventoryPartial)
   cert: 2 scopes, 7 steps, ctx sha256:…; re-checked on second checker ✓

3 · Repair crosses the wire as a proposal
   graal-app  PROPOSE bundle{ patch allowedTCPPorts += 5432, target nixos-1,
                              expectedSourceHash sha256:…, rollback supported }
   nixos-1    CAS ok → render → lift → pregate ok → rebuild → lift → postgate pass → SETTLED
   nixos-1    VERDICT + certificate; ATTEST new snapshot
   graal-app  re-derives → finding cleared, proof re-checked ✓

4 · Drift, then honest staleness
   $ systemctl stop postgresql
   nixos-1    ATTEST (drift "services.postgresql") + completeFor unitActive (sealed)
   graal-app  findings: [ DependencyNotRunning ]  remote premise rechecked ✓
   … 2·ttl elapses …
   graal-app  findings: [ DependencyNotRunning (historical) ]
              compliance: unknown (expiredEvidence)
```

### Scene 07 — one policy, three platforms, one certificate

```
$ sumo ask '(violation ?x NoCriticalRunningCVE)' --scope cell:prod-eu
findings: [ NoCriticalRunningCVE @ pod/api-7f9c ]
  (runningArtifact "pod/api-7f9c" "pkg:generic/openssl@3.0.1")
    (attested (observedRunning …) k8s-prod epoch 4 rv:8891 sig:…)  [rechecked ✓]
  (advisory CVE-2026-9999 "3.0.1" Critical)   feed osv pin sha256:…, age 6h
  (versionInRange …)                          builtin
coverage: 1.00 exact over cell:prod-eu (1,204 artifacts); missing: none
relativeTo: osv sha256:… age 6h
compliance: unknown (findings present)
repair: oci bump / k8s drain / nixos patch — each targeted, each verified by its owner
```

And the cross-platform agreement policy: the Graal image's declared listener must agree with the k8s Service port and the NixOS firewall allowance. Three lifter outputs, one join on `Listener(addr, port)`, one certificate naming all three option paths — **policies no single platform can state**.

---

## 28. Phases, scale probe, cost model

### 28.1 Phases

| Phase | Deliverable | Gate / kill criterion |
|---|---|---|
| **0 — Spike** (2–3 weeks, no new infra) | Existing Nix engine + shell + two hosts; one cross-scope policy; hand-written certificate; **ontology ablation**; **scale probe** (§28.2); measure W1 latency and adapter velocity | Can coverage discharge be exercised end-to-end? Does the scale probe fit budgets? **Kill/scope:** if closure computation is not tractable, restrict policies to bounded cells by construction and shrink the product |
| **1 — Semantics** | KIF/1 + evaluation (strata, synthesis, congruence, blocked NAF, intervals); sensor grades; knowledge relativization; verdicts/lattices/codes; coverage; checker + budgets; simulator; fuzzing | R1-F under all explored schedules; coverage + sensor + knowledge suites green; tamper and resource bombs refused |
| **2 — Kernel + profiles** | Java engine `full`; `kernel-nix` at `core`; independent checkers; cross-checkability; `pins.json`; **licensing executed** | Semantic equivalence on `core`; cross-checkability green; within-engine byte stability |
| **3 — ABI + third platform + freeze** | Re-cut ABI; `export` + pin-only negative test; k8s hand-written; linux L1; oci L1; `core.kif` frozen | k8s conforms with LOC measured; zero kernel-internals reaches; gate network attempt fails; **W1 answered end-to-end** |
| **4 — Trust & operations** | Identity=pubkey; epochs; rotation; revocation; ceremony + bootstrap; version negotiation; quotas; authz + redaction; retention | Mixed-version fleet works; key rotation without fleet surgery; hostile peer cannot OOM or enumerate secrets; redaction downgrades correctly |
| **5 — Control hardening + codegen** | Apply state machine, CAS, idempotency, rollback, crash recovery; adoption windows; lens DSL extracted from three adapters | Control + rollout suites green; generated ≡ hand-written semantically; uncovered bindings return `noEdit` |
| **6 — Scale (demand-gated)** | Fleet transport, subscriptions, dashboard, pack federation at scale, ci/maven adapters, embedding forms | Entered only if W1 is used by an operator; chaos-peer suite byte-stable; 24 h two-peer soak |

### 28.2 Scale probe (Phase 0, mandatory)

Revision 1 had budgets without feasibility evidence. The probe measures, on one machine:

| Workload | Target |
|---|---|
| 10⁵ admitted facts, 10³ subjects | ingest ≤ 30 s |
| transitive `dependsOn` closure, out-degree 3, depth 5 (≤ 10⁶ pairs) | materialize ≤ 10 s, ≤ 1 GiB |
| CVE join: 10³ artifacts × 10⁵ advisories, indexed | ≤ 5 s |
| certificate check, 10⁴ nodes | ≤ 2 s |
| coverage discharge over 10³ subjects × 4 families | ≤ 1 s |

If a target is missed, the query model changes **before** the kernel is built: scope-bounded closure, indexed semi-naive joins, precomputed feed indexes, or smaller cells. Budgets are then re-set from measurement, not aspiration.

### 28.3 Cost model

Assumption: 2–3 strong engineers, existing Nix engine and test assets real and working. Order-of-magnitude, not commitments; re-based after Phase 0 measures velocity.

| Phase | Duration |
|---|---|
| 0 | 2–3 weeks |
| 1 | 2–4 months |
| 2 | 4–8 months (dominant risk: the reasoner port) |
| 3 | 3–5 months |
| 4 | 2–3 months |
| 5 | 3–5 months |

**~14–24 months to a hardened, secure, multi-platform system through Phase 5.** For a funded team, viable. For a solo developer, a multi-year program — stating otherwise would be the least honest thing in this document.

### 28.4 Kill criteria

(a) Coverage discharge cannot be made sound and tractable ⇒ ship findings-only, drop compliance entirely.
(b) W1 is not useful to a real operator after Phase 3 ⇒ stop; keep the single-platform loop.
(c) Hand-written platform LOC does not fall between the second and third adapter ⇒ the ABI is wrong; redesign before adding platforms.
(d) The scale probe cannot be brought within an order of magnitude of targets ⇒ the query model is wrong; redesign before Phase 2.

---

## 29. Non-goals

- No distributed fixpoint, consensus, or global clock. Recursion over pinned manifest unions only.
- **No fleet-wide `pass`, ever.** Compliance is cell-scoped by design (R-2).
- No cross-engine byte-identical certificates.
- No third engine without a substrate constraint forbidding both existing ones.
- No live federated build gate.
- No well-founded semantics; unstratifiable rule sets are refused.
- No absence claims from `scan` or `sampled` sensors.
- No absolute (non-relativized) knowledge claims.
- No TOFU, no anonymous attestation, no auto-applied trust-root changes.
- No atomic fleet pack cutover.
- No codegen before three hand-written adapters exist.
- No generated native-image reachability metadata from domain facts.
- No hash agility in wire/1.
- No FactStore-as-product, NATS fleet transport, terraform, IAM/dbt/OpenAPI/git/env adapters, or WASM/Truffle embeddings before Phase 6, and then only on demand.

---

## 30. Honest limits

- **Compliance is expensive and rare.** It needs the whole closure complete, sealed sensors, bounded cells, and fresh feeds. Most fleet questions will be answered with findings and a fraction. That is the truth, and it is the product.
- **Plain-Linux absence is unobtainable.** `ss` cannot seal. Findings work; "no rogue listener" as a `pass` does not. Sealed registries (k8s, Nix store, declared artifacts) are where absence lives.
- **Knowledge is never current.** Every feed-dependent claim is relative to a pin and an age, and feed completeness is an upstream claim at trust `attested`. Absolute safety claims are non-conformant.
- **Truth is context-relative.** `validAsIssued` and `validNow` differ. Quoting a proof without its context is misquoting it.
- **Two engines cost parity maintenance**, bounded by profiles and by the checker being the enforcement point. The Nix evaluator may remain a pre-gate permanently — a feature, not a loss.
- **Redaction and proof transparency conflict.** A redacted proof downgrades to `attested` and can block `pass`. Modeled, not hidden.
- **Attestation ≠ observation.** A signed remote fact is a claim about someone else's sensor, with a grade attached.
- **Rollback is not universal.** Platforms without atomic activation declare `rollback: unsupported` and fall back to `NEEDS_OPERATOR`. The system never pretends to undo what it cannot.
- **Crosswalks are lossy.** Unmapped concepts return `null` on purpose.
- **Purity is not a resource bound.** Nix packs need the total fragment plus limits.
- **Codegen is a trust surface**, bounded by committed output, round-trip laws, and review.
- **The scale probe may fail.** If it does, the query model shrinks before the kernel is written. That is what Phase 0 is for.
- **k8s/Terraform doors are designs until Phase 3 falsifies them cheaply.**
- **Licensing constrains native-image embedding**, resolved before distribution.

---

## 31. One line

**The spec, corpus, and conformance suite are the platform; engines are profile-certified plugins; platforms are lenses plus one door with declared sensor grades; the SDK owns the tick and a crash-safe apply; and the wire is proof-carrying KIF between checkers that adjudicate trust, freshness, and coverage against an explicit context — so findings federate freely, `pass` is earned only inside a bounded, sealed, fully-covered cell, knowledge is always relative to its pin, and every gap is an `unknown` with a machine-readable reason.**