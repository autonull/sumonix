# TODO8.spec.md — SUMO Fabric specification

**Version:** `3.0` · **Status:** reference semantics; superseded for new work by `TODO9.md`.

**Supersedes:** `docs/sumos/sumo_os1–4.md`, `docs/sumos/sumo-os.intersect1234.md`, `docs/sumos/sumo_os.union1234.md`.

**Protocols:** `sumo-kif/1`, `sumo-cert/1`, `sumo-abi/1`, `sumo-wire/1`, `sumo-answer/1`, `sumo-store/1`, `sumo-control/1`.

**Fresh specification and plan:** `TODO9.md`.

**Historical implementation plan:** `TODO7.md`.

The key words **MUST**, **MUST NOT**, **SHOULD**, **MAY**, and **OPTIONAL** are to be interpreted as described in RFC 2119. A conforming implementation **MUST** satisfy every **MUST** in every profile it declares. A profile it does not declare **MUST** return `unsupported(profileNotImplemented)` — never a silent omission.

---

## 0. Scope, objectives, profiles, non-goals

### 0.1 Design objectives

| Id | Objective | Success condition |
|---|---|---|
| **O1** | **Explainability** | Every ground verdict carries a certificate that an independent checker can re-run. |
| **O2** | **Safety** | No false `pass`. Compliance requires complete, fresh, in-scope, sufficiently graded evidence. |
| **O3** | **Portability** | One semantics; N platforms implement one adapter contract. No platform implements inference or adjudication. |
| **O4** | **Federation** | Findings federate freely; compliance is cell-scoped; every remote premise names its origin and grade. |
| **O5** | **Relativism** | Knowledge-dependent claims name their feed pin and age. Absolute claims are non-conformant. |
| **O6** | **Locality** | Gates are offline and reproducible; actuation is verified and applied only by the target’s owner. |
| **O7** | **Usability** | Mode S — one instance, no wire, no peers — is a complete product with gates, drift, repair, and audit. |
| **O8** | **Honesty** | `unknown`, `null`, `unsupported`, and `REFUSE` are first-class, closed-enum, and reason-coded. |
| **O9** | **Determinism** | Canonical bytes; fixed proof selection; within-engine byte stability twice. |
| **O10** | **Independence** | The checker shares zero code with the producer, including its own KIF reader. |
| **O11** | **Extensibility** | A new platform is a conservative extension + lenses + sensors + one door + a kit pass. |
| **O12** | **Boundedness** | No distributed fixpoint, no global clock, no consensus; every operation is total and budgeted. |

### 0.2 Conformance profiles

An implementation declares one or more profiles in `describe()` / `HELLO`.

| Profile | Requires | Usable form |
|---|---|---|
| **`core`** | KIF, model, evaluation, verdicts, coverage, certificates, checker, store, CLI | Mode S product: `sumo ask/gate/check/explain/plan` |
| **`federated`** | `core` + wire, identity, trust, federation | Mode C/F: `sumo wire`, `sumo peer`, federated `sumo ask` |
| **`control`** | `core` + bundles, apply, rollback, rollout | `sumo plan`, `sumo apply`, `sumo pack rollout` |
| **`reach`** | `core` + codegen, adapter breadth, embeddings | `sumo lift`, generated lenses, extra platforms |

Rules:

1. An implementation **MUST** declare `core`.
2. An implementation **MUST** refuse an undeclared profile with `unsupported(profileNotImplemented)`.
3. A deployment **MUST NOT** claim `pass` if a load-bearing requirement belongs to an undeclared profile.
4. Profiles are additive; no profile may weaken `core`.
5. Until a profile is implemented, every verb in it **MUST** return `unsupported(profileNotImplemented)` naming the profile and verb. A refusal is a usable form: machine-readable, scriptable, testable. No feature may be silently absent.

### 0.3 Non-goals

- No distributed fixpoint, consensus, or global clock.
- No fleet-wide `pass`; compliance is cell-scoped by design.
- No cross-engine byte-identical certificates by default.
- No well-founded semantics; unstratifiable rule sets are refused.
- No absence claims from `scan` or `sampled` sensors.
- No absolute, non-relativized knowledge claims.
- No TOFU, anonymous claims, or auto-applied trust root.
- No atomic fleet pack cutover.
- No remote execution bus; actuation is local.
- No schema mapper that guesses; unmapped concepts return `null`.
- No belief logic, introspection, or nested belief reasoning.
- No generated native-image reachability metadata for arbitrary target programs.

### 0.4 Deployment modes

| Mode | Shape | Wire | Justification |
|---|---|---|---|
| **S** | One instance, one or more platforms, one owner | none | The default product. Explainable gates, drift, repair, audit. Complete alone. |
| **C** | Two or more instances, one owner, one host/cluster | host-local | Provenance separation and independently gated actuation. |
| **F** | Multiple owners, one organization | required | Policies no single instance can state. Requires `peers.kif` governance. |
| **X** | Multiple organizations | — | Out of scope. The governance does not exist. |

Rules:

1. Mode S **MUST NOT** be a degenerate path. The same `Answer`, `Certificate`, and `Checker` objects serve all modes.
2. Mode C/F **MUST** declare `federated`; otherwise `unsupported(profileNotImplemented)`.
3. Mode X **MUST** return `unsupported(crossOrgUnsupported)`.
4. `describe()` **MUST** report the mode.

### 0.5 Invariants

| Rule | Statement |
|---|---|
| **R1** | Never a false `pass`. Compliance requires every premise present, fresh, in-scope, at required grade; every closure family complete; cell bounded; feeds within age policy. Any gap ⇒ `unknown` with codes. |
| **R2** | Trust anchor. Every ground verdict carries a certificate re-checkable by an independent checker with zero shared code and its own KIF reader. |
| **R3** | Immutable provenance. `sourceClass` never upgrades through transport or derivation. `fixture` never becomes `observed`. Grade is assigned by the receiver and never mutates the source class. |
| **R4** | Determinism. Canonical printing, fixed orderings, LF, `observedAt=0` for fixtures, `proofId = sha256(canonical certificate without sig)`; same engine, same inputs, same bytes, twice. |
| **R5** | Honest rejection. Every refusal names a reason. `unknown`, `unsupported`, and `null` are first-class. Silence is never “no”. |
| **R6** | No silent coercion. Corpus/core/pack/wire pin mismatch ⇒ `REFUSE` with a reason, or an explicit null. Never guess a mapping. |
| **R7** | Scoped completeness. `completeFor(domain, scope)` may be claimed only by the owner of the scope. NAF is local; cross-scope negation requires an embedded owner claim. |
| **R8** | Weakest leaf. A verdict is exactly as strong as its weakest load-bearing leaf, and it says which leaf and why. A grade shortfall, missing completeness claim, expiry, or partition ⇒ `unknown(reason)`. |
| **R9** | No bare derived facts on the bus. The wire carries claims, queries, answers with certificates, refusals, and blobs. Derived facts travel inside certificates or are re-derived locally. No verdict travels as a trusted message. |
| **R10** | Gates are offline. Pure Nix eval and closed-world native-image builds perform no network I/O and must not pretend to. Remote truth enters a gate only as a pinned, hashed, signed artifact. |
| **R11** | Actuation is local. A transition bundle is verified and applied only by the instance owning the target. The wire proposes; it never remotely executes. |
| **R12** | Conflicts are facts. Contradicting beliefs are both retained; `conflict` is derivable with both bases; packs decide. Never last-write-wins. |
| **R13** | Explicit freshness. `age ≤ ttl` fresh; `ttl < age ≤ 2·ttl` stale-but-present; `age > 2·ttl` ⇒ `unknown`. Skew beyond declared bounds ⇒ stale. |
| **R14** | No global fixpoint. No distributed inference, consensus, or global clock. Claims requiring a global fixpoint are `unknown`, not approximated. |
| **R15** | Pinned identity. ed25519 instance keys are certified by pinned peer identity keys. No TOFU, no anonymous claims, ever. |

### 0.6 Planes and ownership

```
CONSTITUTION  spec/ + corpus/ + conformance/       (language-neutral, hash-pinned)
KERNEL        semantics + engines + independent checker
STORE         content-addressed facts, beliefs, manifests, blobs
PLATFORMS     lenses + sensors + one door + rebuild
WIRE          optional claims, asks, tells, refusals
```

| Concern | Owner |
|---|---|
| Inference, stratification, fixpoint, proof emission | kernel |
| Verdict adjudication: trust, freshness, coverage, R1 | checker |
| Repair ranking, relaxation menu, query planning | kernel |
| Lens read/write, provenance | platform |
| Sensors, rebuild primitive, door hook | platform |
| Tick, apply state machine, journal, store, wire, quotas | SDK |
| Freshness/trust/limits/retention/authorization policy | receiver packs |

The kernel never knows platform specifics; platforms never reason. If a platform needs clever code, the abstraction is wrong — measured in §21.4.

---

## 1. Model

### 1.1 Terms

```
Term     = Sym | Str | Num | Var | Form
Form     = "(" Sym Term* ")"
Sym      = [A-Za-z_][A-Za-z0-9_.:-]*
Var      = "?" [A-Za-z][A-Za-z0-9_-]*
Str      = '"' escaped '"'
Num      = '-'? digits ('.' digits)?
```

- A **functional term** is a `Form` whose head is a symbol and whose arguments are ground terms. Functional terms are **opaque identifiers**: canonicalized, hashed, never decomposed by unification.
- Functional terms **MUST** appear only in ground input facts. The derivable universe is function-free.
- A variable is `?x` for engine rules. `@x` is reserved for templates and is not a rule variable.

### 1.2 Facts and FactMeta

A **fact** is a ground relational atom `(r t₁ … tₙ)` with a declared arity for `r`.

Every fact **MUST** carry `FactMeta`:

| Field | Type | Rule |
|---|---|---|
| `sourceClass` | `declared \| observed \| fixture \| derived` | Immutable. Never promoted by transport or derivation. |
| `origin` | `{ instance, lensId, provenanceKind, path }` | `instance = "local"` or `inst:sha256:…`; `provenanceKind = source \| rendered`. |
| `scope` | `Scope` | Owning scope. |
| `family` | `Family` | Producing family. |
| `snapshotId` | hash | Manifest of the fact set. |
| `observedAt` | integer | Sender claim; `0` for fixtures and pure declarations. |
| `window` | `{scanStartMono, scanEndMono} \| null` | Required for `observed`; null otherwise. |
| `versionToken` | string \| null | Required for `sealed` sensors. |
| `ttl` | integer seconds | Sender proposal. |
| `epoch`, `seq` | integers | Ordering per `(instance, scope)`. |
| `contentHash` | hash | `sha256(canonical {fact, meta})`. |
| `provenance` | string[] | Option path / JSON pointer / field path / file:line. |
| `pins` | object | Corpus, core, rules, packs. |
| `claimChain` | array \| null | Foreign claims only. |

A fact without valid `FactMeta` is a conformance error (`schemaInvalid`).

### 1.3 Source classes

| Class | Meaning | Timeless? | May support absence? |
|---|---|---|---|
| **`declared`** | Parsed from a content-hashed artifact | Yes, relative to the artifact hash | Yes, `artifact` grade |
| **`observed`** | Produced by a sensor over a window | No; interval existence | Only with `sealed` grade |
| **`fixture`** | Test input | Yes | No; rejected in `production` |
| **`derived`** | Computed | Only inside a certificate or local materialization | No |

Rules:

1. Source classes are immutable.
2. A foreign observation remains `observed`; `origin.instance` is non-local. There is no fifth `observed-remote` class.
3. `fixture` **MUST NOT** support a current verdict in `production` (`fixtureInProduction`).
4. `derived` facts **MUST NOT** travel on the wire as truth; they travel inside certificates or are re-derived locally.

### 1.4 Claims, beliefs, proofs, answers, verdicts

```
Claim = {
  facts        : Fact[],
  snapshot     : hash,
  scope        : Scope,
  sourceClass  : SourceClass,
  completeFor  : Family[],
  ttl, epoch, seq : integers,
  certificate  : Certificate | hash | null,
  sig          : Signature
}

Belief = {
  fact         : Fact,
  sourceClass  : SourceClass,          # copied unchanged
  grade        : proved | believed | assumed,
  basis        : local | foreign | fixture,
  freshness    : fresh | stale | expired,
  snapshot     : hash,
  ttl, epoch, seq : integers,
  sig          : Signature
}

Certificate = {
  version, derivationId, proofId, goal, evaluationContext,
  leaves, rules, nodes, coverage, answer, sig
}

Answer = {
  findings   : Finding[],
  coverage   : CoverageReport,
  compliance : pass | unknown | unsupported,
  cell       : Scope | null,
  relativeTo : { feedId : { pin, age } },
  support    : { weakestGrade, weakestLeaf, freshness },
  reasons    : ReasonCode[],
  certRef    : proofId
}

Verdict = pass | violation | drift | conflict | unknown | unsupported
```

Meanings:

| Object | Whose | Defeasible? |
|---|---|---|
| **Claim** | Sender | No; its standing may lapse |
| **Belief** | Receiver | Yes, by expiry, conflict, or supersession |
| **Proof** | Anyone | No, relative to its pins |
| **Answer** | Query/gate | No; it is the rendered result |
| **Verdict** | Local | No; it is a local summary, never a trusted wire message |

Rules:

1. A claim is not a belief until intake accepts it.
2. A belief is not knowledge; it is a graded holding with a basis.
3. Signatures authenticate origin; certificates establish entailment; neither manufactures observation.
4. Beliefs **MUST NOT** be upgraded in place. A later re-check creates a new belief at `proved`, superseding by snapshot; the prior belief remains for audit.
5. A verdict **MUST NOT** travel as a trusted message. It travels inside a certificate or is re-derived on receipt.

The verb **attest** is shorthand for “sign a claim about a scope you own”. The nouns are **claim**, **belief**, and **certificate**. No noun “attestation” is used; field names use `claim`.

### 1.5 Scopes, families, ownership

```
Scope    = segment ("/" segment)*
segment  = kind ":" name
kind     = fleet | cell | host | unit | pod | ns | registry | repo
```

- Scopes form a tree under prefix order `⊑`.
- `subtree(s)` = `s` and its descendants.
- A **family** is a named group of predicates produced as a unit by one lens or sensor.
- `subjectArg(f, i)` names the argument whose subject determines scope membership.
- `inventoryFor(C, f)` names the family that enumerates subjects of class `C`.
- `owns(peer, scope, family)` grants claim rights.
- `delegates(peerA, peerB, subscope, family)` transfers them.

Ownership rules:

1. **Exclusivity.** At most one effective owner per `(scope, family)`. Overlap ⇒ `scopeOverlap`.
2. **Inheritance.** Owning `s` owns `subtree(s)` minus delegated subtrees.
3. **Authorization.** A peer may attest and be asked only about pairs it effectively owns.
4. **Completeness.** `completeFor(peer, scope, family, snapshot, versionToken)` asserts: for every fact `f` in `family` whose subject lies in `subtree(scope)` minus delegations, `f ∈ snapshot` iff `f` held at the logical instant named by `versionToken`.
5. Ownership **MUST** be declared in `peers.kif`, which is trust-root material.

### 1.6 Sensor grades

Every observed family **MUST** declare a sensor grade.

| Grade | Mechanism | Asserts | May attest `completeFor`? |
|---|---|---|---|
| **`artifact`** | Full parse of a content-hashed declared source | Exact, timeless relative to artifact hash | **Yes**, keyed by artifact hash |
| **`sealed`** | Authoritative enumerable registry with a consistent snapshot token | Exact at the logical instant named by the token | **Yes**, keyed by `versionToken` |
| **`scan`** | `/proc`, `ss`, filesystem walk | ∃t ∈ window: fact held | **No** |
| **`sampled`** | JFR / event stream | Fact observed during window | **No** |

Rules:

1. Observed facts carry `window`; their meaning is interval existence, never point truth.
2. `completeFor` over `scan`/`sampled` **MUST** be refused at ingestion (`sensorGradeInsufficient`).
3. NAF over such a family **blocks** the rule instance (`observationNotSealed`) ⇒ `unknown`.
4. Findings from `scan` families are valid: presence is monotone.
5. A `sealed` declaration **MUST** name its version-token mechanism. A missing token ⇒ `versionTokenMissing`.
6. A plain-Linux `ss` scan can never support “no rogue listener” as a `pass`; it can support a finding.
7. NixOS declared firewall config is `artifact`; a k8s list with `resourceVersion` is `sealed`; a plain `/proc` scan is `scan`.

---

## 2. Canonical forms and hashing

### 2.1 Canonical KIF

A canonical KIF document **MUST**:

- be UTF-8 with LF line endings;
- contain no comments;
- use exactly one ASCII space between tokens;
- use no space after `(` or before `)`;
- preserve symbol case;
- normalize numbers: no leading `+`, no leading zeros, `-0` → `0`, minimal trailing decimal digits, no exponent notation;
- use minimal string escapes: `\"`, `\\`, `\n`, `\t`, and `\uXXXX` with lowercase hex;
- preserve term order;
- preserve document order for facts and rule order for rules.

A receiver **MUST** reject non-canonical input (`nonCanonicalInput`). It **MUST NOT** normalize it.

### 2.2 Canonical JSON

A canonical JSON document **MUST**:

- be UTF-8 with no insignificant whitespace;
- sort object keys by Unicode code point;
- reject duplicate keys;
- emit integers only when the value is integral;
- normalize `-0` to `0`;
- use minimal escapes and lowercase `\uXXXX` hex;
- preserve array order.

### 2.3 Hash definitions

```
factHash      = sha256(canonicalKif(fact))
contentHash   = sha256(canonicalJson({"fact": fact, "meta": meta}))
derivationId  = sha256(goal || ruleHashes || leafFactHashes || dagTopology)
proofId       = sha256(canonicalCertificateWithoutSig)
contextHash   = sha256(canonicalJson(evaluationContext))
bundleId      = sha256(canonicalJson(bundleWithoutSig))
snapshotId    = sha256(canonicalJson(snapshotManifest))
claimId       = sha256(canonicalJson(claimWithoutSig))
```

Rules:

1. `derivationId` excludes context, time, and signatures; proof reuse across ticks depends on it.
2. `proofId` includes context; it is the signed, citable artifact.
3. Hash inputs are the canonical bytes, never an in-memory representation.
4. SHA-256 is fixed in this version. Hash agility is deferred (§19.6).

### 2.4 Identifiers

```
instanceId = "inst:" + sha256(instancePublicKey)
peerId     = "peer:" + sha256(peerIdentityPublicKey)
```

- Platform, toolchain, and pins are **attested attributes** in `HELLO`, not identity inputs.
- Binding them into identity would make every patch a fleet-wide trust ceremony.

---

## 3. KIF/1 language

### 3.1 Grammar

```
document    = *form
form        = "(" sentence ")"
sentence    = atom / connective / quantified / rule
atom        = relation 1*term
connective  = "and" 1*sentence
            / "or" 1*sentence
            / "not" atom
            / "=>" sentence sentence
            / "<=>" sentence sentence
quantified  = ("forall" / "exists") "(" 1*variable ")" sentence
rule        = "=>" body head
body        = atom / "(" "and" 1*literal ")"
literal     = atom / "(" "not" atom ")"
head        = atom
term        = variable / symbol / string / number / functional
variable    = "?" [A-Za-z] [A-Za-z0-9_-]*
symbol      = [A-Za-z_] [A-Za-z0-9_.:-]*
string      = '"' (escaped / %x20-21 / %x23-5B / %x5D-10FFFF) '"'
number      = "-"? digits ("." digits)?
functional  = "(" symbol 1*term ")"
```

Expansions:

- `<=>` expands to two rules.
- `or` in a body expands to multiple rules.
- `exists` over body-only variables is projection sugar.
- `forall` binds implicitly; all rule variables are universally quantified.

### 3.2 Well-formedness

Every rule set **MUST** satisfy:

1. **Arity.** Every relation has a declared arity; mismatch ⇒ `arityMismatch` / `schemaInvalid`.
2. **Types.** `domain`/`range` declarations are checked at ingestion; violation ⇒ `typeMismatch`.
3. **Single head.** Heads are single atoms; no disjunctive heads (`unsupportedForm`).
4. **Negation form.** `not` applies only to atoms.
5. **Range restriction.** Every head variable appears in a positive body literal.
6. **Functional terms.** Functional terms appear only in ground input facts.
7. **Stratifiability.** Every rule set **MUST** be stratifiable (§4.2); otherwise `unstratifiable`.
8. **No unknown variables in negation.** A variable under `not` **MUST** be bound by a positive literal.

### 3.3 Pack fragment

A pack **MAY** contain only:

- relation/arity declarations;
- `domain`/`range` declarations;
- taxonomy declarations (`subclass`, `equivalent`, `subrelation`, `inverse`, `disjoint`);
- constraint declarations (`functionalIn`, `uniqueKey`);
- Horn rules per §3.1;
- policy definitions per §5;
- soft preferences per §4.7;
- policy value declarations (freshness, trust, limits, retention, authorization, redaction).

A pack **MUST NOT** contain new builtins, function symbols, disjunctive heads, or unstratifiable negation.

### 3.4 Builtins

The builtin allowlist is fixed:

| Builtin | Arity | Semantics |
|---|---|---|
| `versionCompare` | 3 | total order over version strings |
| `versionInRange` | 3 | `versionInRange(version, range, result)` |
| `intervalBefore` / `intervalOverlaps` / `intervalDuring` / `intervalMeets` | 3 | interval algebra |
| `stringMatch` | 3 | RE2-style bounded regex; no backtracking catastrophes |
| `arith` | 4 | bounded integer arithmetic |
| `hashOf` | 3 | content hash |
| `scopeContains` | 3 | prefix order |
| `count` | 3 | count over materialized sets only |

Every builtin **MUST** be total, budgeted, and re-executable by the checker. No user-defined builtins.

---

## 4. Evaluation semantics

### 4.1 Active domain and materialization

```
U = { ground terms in admitted facts } ∪ { constants in rules }
M = materialized ground atoms
B = blocked rule instances (rule, bindings, missingClaim, reasonCode)
```

Evaluation computes `(M, B)`. Blocked instances are first-class output.

### 4.2 Stratification

```
PDG: node per predicate; edge p → q for a rule with head p and body literal q
label an edge neg if q occurs under "not"
SCC := tarjan(PDG)
if any SCC contains an internal neg edge: refuse(unstratifiable)
level(p) := 0 if no incoming edges
            else max over q → p of (level(q) + (1 if neg else 0))
canonical order within a level: lexicographic by predicate symbol
```

- Stratum 0 is extensional: admitted facts + builtins.
- The taxonomy stratum is computed next.
- Pack strata follow in `level` order.
- An unstratifiable set **MUST** be refused before materialization.

### 4.3 Taxonomy synthesis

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

`domain`/`range` generate checks, not inferences.

### 4.4 Congruence

- `sameAs` on individuals and `equivalent` on classes induce an equivalence relation.
- Union-find over ground terms; the canonical representative is the lexicographically smallest symbol in the class.
- All facts are rewritten to representatives **before** hashing and derivation.
- Congruence closure runs once after the taxonomy stratum.

### 4.5 Fixpoint and blocked-aware NAF

Per stratum, semi-naive iteration:

```
repeat:
  Δ := ∅
  for each rule instance (r, θ) with head at this level:
    positive premises: must be in M at levels ≤ current
    negative premise "not q(t)":
      if q(t) ∈ M                         → instance fails
      elif scope claim covers (subject(t), family(q))
           and is fresh, sealed/artifact-grade, owner-signed
                                           → negative premise holds
      else                                 → B += (r, θ, missing); instance BLOCKED
    if all premises hold: Δ += headθ
  M += Δ
until Δ = ∅ or budget exceeded (→ resourceLimitExceeded)
```

Goal resolution is three-valued:

| Outcome | Condition |
|---|---|
| `derived` | goal ∈ M |
| `refuted` | every grounding instance fails, with complete knowledge for every premise family |
| `blocked` | some instance ∈ B, or a premise family lacks coverage |

Findings are `derived` goals. Compliance requires all goal instances `refuted` **and** coverage discharged. `blocked` ⇒ `unknown`.

### 4.6 Intervals

- `declared` → artifact lifetime.
- `observed` → its window.
- `derived` → intersection of premise intervals; empty intersection discards the derivation.
- Interval comparison uses `before / overlaps / during / meets`.
- There is no separate temporal fixpoint.

### 4.7 Soft rules

`(soft ruleId weight)` annotations produce **preferences**, consumed only by repair ranking and the relaxation menu.

- Soft rules **MUST NOT** enter `M`.
- Soft rules **MUST NOT** affect a verdict.
- There is no well-founded semantics. Unstratifiable rule sets are refused.

### 4.8 Goal resolution algorithm

```
resolve(goal):
  instances := groundings(goal)
  if goal ∈ M: return derived
  if any instance ∈ B: return blocked(missing)
  if all instances refuted and all premise families complete: return refuted
  return blocked(coverage)
```

`refuted` **MUST NOT** be returned when any premise family is incomplete.

### 4.9 Limits and termination

Evaluation terminates because the active domain is finite and function-free. Budgets bound the work:

- term depth / nodes per fact;
- materialized atoms;
- unification steps;
- rounds and steps;
- pack size and depth.

Exceeding a budget ⇒ `resourceLimitExceeded` ⇒ `unknown`. Budgets are in the evaluation context because they change answers.

---

## 5. Policies, packs, relaxation

### 5.1 Policy object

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

`closureFamilies(P)` is computed statically from the violation head’s rule dependency closure and published in the descriptor:

```
$ sumo policy show NoCriticalRunningCVE
pass requires: running@cell, advisory@feed:osv, versionRange@builtin,
               inventory(Artifact)@cell — 3 scopes, 1 feed, max 500 subjects
```

### 5.2 Pack composition

1. **Declarations and rules:** union. Duplicate rule ids with different bodies ⇒ `policyConflict`; refuse the set.
2. **Policies:** same `policyId` with different bodies or versions ⇒ `policyConflict`; refuse. No silent precedence.
3. **Constraints:** conjunctive — all apply.
4. **Policy values:** compose by **most restrictive wins** (meet). The composed value is hashed into the context.
5. **Overrides:** `(overrides oldId newId reason)` is legal only within one pack, signed by that pack’s authority, and recorded. Cross-pack override is forbidden (`policyConflict`).
6. **Soft preferences:** union, ranked by weight then id.

### 5.3 Relaxation

A relaxation is a named, signed weakening: exclude a scope, raise a severity threshold, downgrade required grade, extend a feed age.

- Applying `R` to policy `P` yields `P@R` with a **new** `policyId`.
- The answer displays `pass(P@R)` and **never** `pass(P)`.
- Relaxations carry author, reason, and expiry; they appear in the certificate, the answer, and the journal.
- The menu is ranked by soft preferences; ranking is kernel-owned and identical across platforms.
- A relaxation without author, reason, or expiry ⇒ `relaxationInvalid`.

---

## 6. Knowledge feeds and relativization

### 6.1 Feed manifest

```
(feed osv
  (pin "sha256:…") (feedTimestamp 1764000000) (retrievedAt 1764000060)
  (upstream "https://osv.dev/…") (completenessClaim upstream-attested)
  (maxAge 86400))
```

### 6.2 Relativization rules

1. Every policy **MUST** declare `knowledgeDeps` — the feed ids it depends on.
2. Feed families are `artifact`-grade **relative to the pin**, but completeness is an **upstream claim**: at best `believed`, never `proved`.
3. Any compliance claim depending on a feed **MUST** be rendered relatively: *“no known critical CVE as of osv pin sha256:…, age 6h”*. Absolute phrasing is non-conformant (`absoluteClaim`).
4. `feedAge = now − feedTimestamp`. If `feedAge > maxAge` ⇒ `staleKnowledge` ⇒ compliance `unknown`. **Findings remain valid.**
5. Because feed completeness is `believed`, a policy whose `pass` depends on it **MUST** carry an explicit signed opt-down. Without it, that policy never passes.
6. Feed pins and ages travel in the evaluation context and in every answer.

---

## 7. Verdicts, answers, reason codes

### 7.1 Answer object

```
Answer := {
  findings   : Finding[]              # monotone
  coverage   : CoverageReport         # required / discharged / missing / fraction
  compliance : pass | unknown | unsupported
  cell       : Scope | null           # the bounded cell a pass refers to
  relativeTo : { feedId : {pin, age} }
  support    : { weakestGrade, weakestLeaf, freshness }
  reasons    : ReasonCode[]
  certRef    : proofId
}

Finding := {
  policyId, subject, witness, observedAt,
  status : current | historical
}

CoverageReport := {
  required, discharged, missing,
  fraction, fractionKind : exact | lowerBound,
  unknownSubjects
}
```

Constructor invariants:

1. `compliance = pass` **iff** the cell is bounded, `fraction = 1.0`, `fractionKind = exact`, no `current` findings, support meets every load-bearing `requiredGrade`, and every feed is within age policy.
2. Otherwise `compliance = unknown` with codes, or `unsupported` if the policy cannot be evaluated.
3. A violation is **never** a compliance status; it is a finding.
4. A witnessed violation in one scope **MUST NOT** be drowned by an `unknown` in another.
5. `null` is a crosswalk “no mapping”; `open` is the test suite’s “not yet decided”; neither is a production answer.

### 7.2 Lattices

**Compliance** (knowledge order, meet = weakest): `unsupported ⊑ unknown ⊑ pass`. Aggregation across scopes = `⊓`; `pass` additionally requires full discharge over the cell.

**Findings** combine by union (monotone join). A fresh authenticated witness anywhere yields a finding everywhere.

**Support** (meet componentwise):

```
grade:     assumed ⊏ believed ⊏ proved
freshness: expired ⊏ stale ⊏ fresh
```

### 7.3 Requirement table

| Claim | Min conclusion grade | Freshness | Coverage | Feeds | Fixtures |
|---|---|---|---|---|---|
| `current` finding | `believed` | `fresh` | not required | age irrelevant | rejected in production |
| `compliance = pass` | `proved` | `fresh` | fraction 1.0 exact, cell bounded | within `maxAge` | rejected in production |
| anything on `stale` | — | — | — | — | ⇒ `unknown(staleEvidence)`; finding retained `historical` |

`Min grade` in this table is the grade of the load-bearing conclusion. Premise grades come from `requireGrade`, whose defaults are in §17.2.

A pack **MAY** opt a predicate down from `proved` to `believed` via a signed `(requireGrade pred believed reason author expiry)`. The opt-down is recorded in the certificate and surfaced in the answer. Defaults are never loosened implicitly.

### 7.4 Reason codes (closed enum)

| Group | Codes |
|---|---|
| Support / time | `staleEvidence`, `expiredEvidence`, `clockAnomaly`, `gradeInsufficient`, `trustClassInsufficient`, `unverifiedRemote`, `redactedPremise` |
| Observation | `observationNotSealed`, `sensorGradeInsufficient`, `inventoryPartial`, `versionTokenMissing`, `windowMissing` |
| Knowledge | `staleKnowledge`, `feedUntrusted`, `feedPinMissing`, `feedAgeUnknown`, `absoluteClaim` |
| Crypto / identity | `signatureInvalid`, `hashMismatch`, `epochExpired`, `keyRevoked`, `peerUnauthorized`, `scopeNotOwned`, `scopeOverlap`, `roguePeer`, `stalePeer` |
| Coverage | `coverageNotDischarged`, `domainNotEnumerable`, `scopeUnavailable`, `familyNotAttested`, `fleetScopeNotBounded`, `cellTooLarge`, `subjectNotCovered`, `ownerMissing` |
| Input / form | `unsupportedForm`, `unstratifiable`, `nonCanonicalInput`, `pinMismatch`, `versionIncompatible`, `schemaInvalid`, `arityMismatch`, `typeMismatch`, `resourceLimitExceeded`, `cycleDetected`, `blobUnavailable`, `fixtureInProduction` |
| Policy | `policyConflict`, `incomparablePolicy`, `packWindowDivergent`, `notImplemented`, `profileNotImplemented`, `ambiguousBinding`, `conflictUnresolved`, `relaxationInvalid`, `noEdit` |
| Control | `preconditionDrift`, `rollbackUnsupported`, `applyAmbiguous`, `bundleExpired`, `postGateDiverged`, `idempotencyConflict` |
| Access | `quotaExceeded`, `authorizationDenied`, `redactionRequired`, `crossOrgUnsupported` |
| System | `internalError`, `timeout` |

Adding a code is a spec change with a conformance vector. A code not in this table is non-conformant.

### 7.5 Verdict mapping

| Verdict | Answer |
|---|---|
| `pass` | `compliance=pass`, `findings=[]` |
| `violation` | `findings≠[]` |
| `drift` | a finding whose witness is a declared/observed disagreement |
| `conflict` | `findings` plus `compliance=unknown(conflictUnresolved)` |
| `unknown` | `compliance=unknown` with codes |
| `unsupported` | `compliance=unsupported` with codes |

---

## 8. Freshness and time

On receipt of a claim for `(scope, family)`, the receiver records `receiptMono` from its **local monotonic clock**:

```
effectiveTtl = min(senderProposedTtl, receiverPolicy.maxTtl)
fresh        : age ≤ effectiveTtl
stale        : effectiveTtl < age ≤ 2 · effectiveTtl
expired      : age > 2 · effectiveTtl
```

- `stale` facts remain citable as `historical`; they support neither a `current` finding nor a `pass`.
- Sender clocks are claims. `ts` is used only for (a) anomaly detection — `|senderTs − receiverWall| > skewBound` ⇒ `clockAnomaly`, which can only tighten verdicts; and (b) conflict-window comparison, where ambiguity yields `conflictUnresolved`, never suppression.
- There is no sender-declared skew field.
- Ordering is by `(epoch, seq)` per `(instance, scope)`.
- Delivery is at-least-once; idempotence is by `contentHash`.
- Fixtures are timeless. `declared` freshness is keyed to the artifact hash, not the clock: a config does not expire, it is superseded.
- Production rejects `fixture` leaves for current verdicts (`fixtureInProduction`).
- Ticks are an attestor implementation detail, never semantics.

---

## 9. Coverage calculus

### 9.1 Why the whole closure

To refute a derivation you must refute **every** rule that could produce it. A rule fails if any positive premise is absent or any negative premise holds. Proving a positive premise absent requires completeness of that premise’s family. Therefore compliance depends on completeness of **all** families in the closure — not merely the negated ones.

### 9.2 Closure computation

```
closureFamilies(P):
  R := all rules reachable from head (violation ?x P) via the PDG,
       including synthesized taxonomy rules
  F := { family(q) | q a predicate in R, q not a builtin }
     ∪ { inventoryFor(subjectClass(P)) }
     ∪ knowledgeDeps(P)
  return F
```

Computed statically, published in the descriptor, and recomputed by the checker from the pinned rule set — never taken on faith from the certificate.

### 9.3 Discharge conditions

For cell `S` and family set `F = closureFamilies(P)`, the obligation is a set of triples `T = {(scopeᵢ, familyⱼ, snapshotᵢ)}`. Discharge requires **all**:

1. **Scope cover.** ∀j ∈ F: `⋃ᵢ subtree(scopeᵢ) ⊇ subtree(S)`, modulo delegations.
2. **Family cover.** Every scope in each cover attests that family.
3. **Grade.** Each attesting family is `artifact` or `sealed`, with artifact hash or `versionToken` recorded. `scan`/`sampled` ⇒ `observationNotSealed`.
4. **Domain enumerability.** `inventoryFor(C)` is complete over the cover; else `domainNotEnumerable`.
5. **Ownership and validity.** Each claim is signed by the exclusive effective owner, epoch-valid, and unrevoked.
6. **Freshness.** Each claim is `fresh` under receiver policy.
7. **Knowledge.** Each feed pin is present, `feedAge ≤ maxAge`, and any required opt-down is declared.

The report always names required, discharged, and missing — even when the answer is a finding and coverage was unnecessary.

### 9.4 Bounded cells

```
cell := an explicitly named scope S with
        |subjects(inventoryFor(C) ∩ subtree(S))| ≤ P.maxCellSubjects
```

`compliance = pass` is issuable **only** for a bounded cell with fraction 1.0 exact.

A query whose scope is not a bounded cell returns findings + coverage and `compliance = unknown(fleetScopeNotBounded)`. This is permanent (O2/O4), not a maturity gate.

### 9.5 Fractional coverage

```
fraction = |subjects with every family in F discharged and fresh|
           / |subjects enumerated by inventoryFor(C) over S|
```

If the inventory itself is partial, `fractionKind = lowerBound` and `inventoryPartial` is reported.

The primary fleet answer is always available:

> *“13 findings; 98.7% of 1,204 artifacts covered; 16 subjects unknown (`expiredEvidence`), listed; relative to osv pin sha256:…, age 6h.”*

---

## 10. Certificates and evaluation contexts

### 10.1 Certificate structure

```
Certificate (sumo-cert/1) := {
  certVersion, derivationId, proofId, goal,
  evaluationContext,
  leaves  : Leaf[],
  rules   : { ruleId, ruleHash, packPin }[],
  nodes   : Node[],
  coverage: CoverageReport,
  answer  : Answer,
  sig
}

Leaf := {
  factHash, fact?, sourceClass, origin, grade, freshness,
  claimChain?, receiptRef?
}

Node :=
  { kind: leaf,    leafRef }
| { kind: rule,    ruleId, bindings, premises: nodeHash[], round }
| { kind: builtin, builtinId, inputs, result }
| { kind: naf,     atom, scopeClaim, snapshotRef }
| { kind: blocked, ruleId, bindings, missingClaim, reasonCode }
```

Canonical order:

- `round(leaf) = 0`;
- `round(n) = 1 + max(round(premises))`;
- node order = `(round, kind, ruleId, sorted premise hashes, canonical bindings)`.

Blocked nodes are mandatory content. A certificate claiming `pass` with incomplete coverage and no blocked nodes is invalid. A certificate claiming `unknown` **MUST** name its blocking nodes.

### 10.2 Canonical proof selection

Datalog’s least fixpoint is unique; a fact’s proof is not. Selection is normative:

1. Rules are totally ordered by rule id `name#n`, where `n` is the index within a hash-pinned rule file.
2. Stratified semi-naive evaluation. Within a stratum, iterate rounds to fixpoint.
3. Within a round, apply rules in rule-id order.
4. Within a rule, consider premise tuples in lexicographic order of their canonical serialization.
5. **First derivation wins.** Later derivations of the same fact are discarded.
6. A proof node is `(fact, ruleId, round, premiseRefs)` with premise refs in canonical id order.
7. `proofId = sha256(canonical certificate without sig)`.

This is first-derivation-under-fixed-orderings, not minimal-proof search. Cost is the cost of evaluation.

### 10.3 Remote leaves and absence

```
(leaf (observedRunning "api-7f9c" "pkg:generic/openssl@3.0.1")
      origin "inst:sha256:…" scope "host:k8s-prod-1" snapshot "snap-…"
      versionToken "rv:8891" epoch 7 seq 412
      hash "sha256:…" sig "ed25519:…" proof "sha256:…"
      grade believed)
```

Absence claim (positive encoding; no classical negation in the object language):

```
(absent peer scope family factHash snapshot versionToken epoch issuedAt ttl sig)
```

An absence claim is usable for conflict detection and for NAF only when it is owner-signed, fresh, and grade-appropriate. It is never a substitute for `completeFor`.

### 10.4 Evaluation context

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
  scopeManifestUnion[],
  cell : Scope | null,
  receipts : { claimId : receiptOffset }
}
```

Checker API:

```
check(cert, ctx) → {
  validAsIssued : bool,
  validNow      : Answer,
  reasons       : ReasonCode[]
}
```

- `validAsIssued` recomputes freshness from `ctx.receipts`.
- `validNow` recomputes from the verifier’s own receipt store.
- The two results **MUST NOT** be conflated.
- The wire carries `contextHash` beside `proofId`. Absolute context-free truth claims are non-conformant.

---

## 11. The independent checker

### 11.1 Independence requirements

The checker:

1. **MUST** share zero code with the engine, including its own KIF reader and canonicalizer.
2. **MUST** be a separate process or module; it **MUST NOT** import `lib/engine`, `lib/kif`, or engine-generated tables.
3. **MAY** share the grammar and conformance vectors; the grammar is spec, not code.
4. **MUST** reject non-canonical bytes instead of normalizing.
5. **MUST** be total: no general recursion, no unbounded loops, hard budgets.
6. **MUST** return `validAsIssued` and `validNow` separately.
7. **MUST** refuse any certificate whose claimed answer differs from the recomputed answer.

### 11.2 Check algorithm

```
check(cert, ctx):
  1 reject non-canonical bytes; enforce size/depth budgets
  2 verify sig over canonical bytes; epoch validity; revocation status
  3 verify contextHash; resolve all pins locally
  4 build node map; detect cycles (⇒ cycleDetected); topological order by round
  5 for each node:
      leaf    : verify factHash; sourceClass rules; claim chain recursively
                (depth-bounded); compute grade and freshness
      rule    : fetch rule by hash from pinned pack; apply bindings; verify each
                premise matches (post-congruence); recompute head; compare
      builtin : re-execute under budget; compare result
      naf     : verify scope claim covers (subject, family), grade, owner,
                freshness; verify atom absent from the materialized snapshot union
      blocked : verify the missing claim is genuinely absent from ctx
  6 recompute closureFamilies from the pinned rule set; verify coverage discharge
  7 recompute Answer from leaves + coverage + blocked nodes
  8 compare with the claimed Answer as issued; structural mismatch ⇒ invalid; validNow may downgrade freshness
  9 return { validAsIssued (ctx.receipts), validNow (local receipts), reasons }
```

The checker is the R1/R2 oracle. An engine’s own verdict is advisory even locally. Phantom types and sealed ADTs are defense in depth, never the enforcement point.

### 11.3 Cross-checking

- Every engine’s certificates are checked by every other checker.
- Four tamper variants are refused both directions: flipped axiom, swapped binding, missing blocked node, altered coverage.
- A verdict disagreement fails the build with both proofs attached.
- A proof-shape difference does not fail the build; it is a diagnostic.
- Cross-engine byte identity is not required unless both engines declare `canonicalProof`.

### 11.4 Parity tiers

| Tier | Requirement | Gate |
|---|---|---|
| **T1 — Semantic parity** | Same verdict, goal, load-bearing leaf set, rule ids, and round assignment; cross-check succeeds both directions. | Always, every commit. |
| **T2 — Byte stability** | Same engine, same inputs, byte-identical output twice. Underpins `proofId` and transcripts. | Always, every commit. |
| **T3 — Cross-engine byte identity** | Both engines declare `canonicalProof: true` and implement §10.2 exactly. | Per engine pair, only when both conform. |

T1 + T2 are the contract. T3 is a declared capability, not a day-one promise.

**Independence honesty:** if engine B is a port of engine A, differential testing catches implementation bugs, not design bugs. That is valuable, but it is not N-version trust. Claim N-version only where designs are genuinely independent, and say which in `describe()`.

### 11.5 Engines and deployment

| Engine | Role | Profile |
|---|---|---|
| `kernel-nix` | Pure-Nix evaluator; the only engine that runs inside hermetic Nix eval | `core` |
| `kernel-java` | Java 25 reference → native `sumo`, `sumo-check`; jar and optional C-ABI shared library | `full` |
| future (Rust, Go, Truffle KIF, Soufflé-WASM) | Admitted only by passing conformance | declared |

Three requirements, not one:

1. **Semantic equivalence** — identical answers and answer sets on the common profile. Cross-engine, mandatory.
2. **Cross-checkability** — every engine’s certificates accepted by every other checker; four tamper variants refused both directions. Cross-engine, mandatory.
3. **Byte stability** — identical canonical bytes across runs, machines, GC/JIT variation. **Within an engine only.**

Cross-engine byte identity is not required; it would force identical algorithms and destroy the independence it was meant to buy. A verdict disagreement fails the build with both proofs attached; a proof-shape difference does not.

Deployment freedom: reason with the native `core` engine or invoke the kernel over stdio/library; conformance guarantees agreement on the common profile. Embedding forms: native CLI, jar, C-ABI shared library (default), optional WASM/Truffle. Edition limits are stated: bounded isolates require Oracle GraalVM; native JFR gaps mean macOS runs the Graal side in JVM mode.

---

## 12. The store

Append-only, content-addressed; the wire’s local half.

```
.sumo/store/
  objects/<hh>/<contentHash>       # canonical KIF fact or canonical JSON blob
  manifests/<snapshotId>.json      # { factHash, contentHash }[]
  index/<scope>/<family>.jsonl     # append-only index lines
  journal/<epoch>.jsonl            # protocol and intake events
  refs/<scope>/<family>            # latest snapshot id
  checkpoints/<seq>.json           # signed checkpoint manifest
  peers.kif                        # trust-root material (or a path)
```

Rules:

1. Objects and manifests are immutable. A snapshot is a manifest of hashes.
2. Writes are atomic: temp file + `fsync` + `rename`, with `flock` for coordination.
3. `contentHash` is the address; dedup is free.
4. Gossip is delta-of-manifests; replay-safe by `contentHash`.
5. Expiry marks `stale`, never deletes. Nothing is collected out from under a certificate.
6. Retention policy: `{ horizon, checkpointInterval, auditChain: retained }`. Signed checkpoints each interval; tombstones for superseded scopes; compaction removes cells unreachable from any retained checkpoint.
7. Per-peer quotas are enforced **before** the store (§19.4).
8. The store is the gate’s only input. Gates read pinned exports, never live peers.

### 12.1 Snapshot manifest schema

```
SnapshotManifest (sumo-store/1) := {
  version, snapshotId, scope, family,
  createdAt, producer,
  pins: { corpus, core, rules, packs },
  entries: [ { factHash, contentHash, sourceClass, grade, freshness } ],
  completeFor: Family[],
  prev: snapshotId | null,
  sig
}
```

- `snapshotId` **MUST** equal `sha256(canonicalJson(manifest without sig))`.
- A manifest **MUST** be closed: every `contentHash` it names is present in `objects/` or fetched and verified.
- `prev` forms a hash chain; a missing predecessor is `blobUnavailable`.

---

## 13. Platform contract (`sumo-abi/1`)

### 13.1 Verbs

**Platform-owned:**

| Verb | Signature | Effect | Contract |
|---|---|---|---|
| `describe` | `() → Declaration` | pure | Identity, platform, ABI level, mode, profiles, pins, scopes owned, families + sensor grades, domain KIF. Mandatory. |
| `lift` | `(source) → Fact[]` | pure | Deterministic, provenance per fact. |
| `observe` | `() → Snapshot` | effectful | Facts + FactMeta + grade + `versionToken` + window + `completeFor[]` + `(scope, family)` + `seq`. |
| `gate` | `(decl) → Answer` | pure | Calls the kernel; facts × packs → answer + certificate, hooked at the platform’s build moment. Never adjudicates locally. |
| `edit` | `(answer) → Edit[]` | pure | Ranked single-lens candidates in platform-native syntax. |
| `rebuild` | `(edit) → RebuildResult` | effectful | Native actuation; no policy logic; MUST report a prior-state handle for rollback. |
| `export` | `(scope, asOf) → Manifest` | pure | The gate’s only window on remote truth; deterministic, closed, unsigned. The SDK signs it; the platform never holds a peer key. |

**SDK-owned:** `speak`, `tick`, `apply`, `store`, `wire`, `journal`, `sign`, `publish`.
`apply` is **not** a platform verb. `plan` and `rank` are kernel-owned.

**Kernel-owned:** `derive`, `ask`, `check`, `rank`, `plan`, `coverage`. Platforms never implement these.

### 13.2 Capability levels

| Level | Verbs | Examples |
|---|---|---|
| **L0 Lift** | `describe`, `lift`, `export` | dbt, OpenAPI, git/CODEOWNERS, IAM, OCI/SBOM. Offline producers; no daemon, no wire. |
| **L1 Observe** | + `observe` | Linux/systemd, k8s watch, registry tags. |
| **L2 Gate** | + `gate` | NixOS eval assertion, Graal `Feature`, k8s admission, CI check. |
| **L3 Act** | + `edit`, `rebuild` | NixOS rebuild, native-image rebuild, kubectl apply. |

Unsupported verbs **MUST** return `unsupported` with a reason code. `speak` is orthogonal and **MAY** be absent in Mode S.

### 13.3 Doors

| Platform | Cheap pre-gate | Authoritative door | Actuation |
|---|---|---|---|
| NixOS | pure-Nix eval assertion (`core`) | eval assertion; optional build-phase `sumo gate` | option patch → `nixos-rebuild` |
| GraalVM | client-side lint | `SumoGateFeature.duringAnalysis` in `native-image` | metadata/flag patch → rebuild |
| Kubernetes | client-side lint | admission webhook / CI check | server-side apply, re-gated |
| Linux | — | `sumo guard` in CI / pre-commit | suggested patch; human applies |
| OCI | — | publish-time check | tag/digest bump |
| CI | — | pipeline exit code | pipeline patch |
| Terraform | — | plan-time gate on plan JSON | plan patch |

The Nix-eval crux has three options, chosen per deployment:

1. **Now:** the pure-Nix evaluator is the eval-time pre-gate, conformance-bound at `core`; proofs are re-checked by the reference checker.
2. **Build-moment authority:** the derivation’s build phase runs `sumo gate`; no IFD; a violation fails the build with the proof.
3. **IFD endgame:** rejected by default; cache and purity costs are stated.

### 13.4 `describe()` declaration

`describe()` **MUST** return:

```
{
  instanceId, platform, abiVersion, level, mode,
  profiles[], engineProfile, ontologyProfile,
  canonicalProof: bool, designIndependence: string,
  pins: { corpus, core, rules, packs, feeds },
  scopesOwned: Scope[],
  families: { name, grade, versionTokenMechanism? }[],
  lensBindings: LensBinding[],
  doors: { name, moment }[],
  verbs: { name, supported, reason? }[]
}
```

### 13.5 Sensor declaration is mandatory

Every observed family **MUST** declare its grade and, for `sealed`, the version-token mechanism. The kit refuses `completeFor` from `scan`/`sampled` families at ingestion.

### 13.6 `export` and pin-only enforcement

`export(scope, asOf) → Manifest` produces the pinned artifact through which remote truth reaches a gate. The SDK signs it into a `SignedManifest`; the platform never holds a peer identity key.

- **Determinism:** identical inputs ⇒ identical bytes.
- **Closure:** every artifact the gate will read is named transitively with hashes.
- **Negative test (mandatory):** a gate that attempts network I/O or reads outside its pin set **MUST** fail, enforced by substrate (Nix purity, native-image closed world, CI sandbox) and asserted by a test that deliberately attempts the violation.
- **Signing boundary:** the platform produces canonical bytes; the SDK signs and publishes them. A platform that holds a peer key is non-conformant.

```
SignedManifest := { manifest, peerId, epoch, sig }
```

### 13.7 Adapter backlog

| Adapter | Level | Content |
|---|---|---|
| `nixos` | L3 | option paths; systemd/`/proc`/`ss`; eval + build doors |
| `graal` | L3 | metadata/flags/GAV; JFR + `jcmd`; `Feature` |
| `k8s` | L2→L3 | manifests/overlays/NetworkPolicy/SBOM; watch (`sealed`); admission |
| `linux` | L1→L2 | systemd, `/proc`, `ss`; CI guard |
| `oci` | L1→L2 | image config, labels, SBOM, signatures; publish gate |
| `ci` | L0→L2 | pipeline order; GAV closure, licenses, CVEs |
| `maven`/`gradle` | L0→L2 | GAV closure, licenses, CVEs; CI gate |
| `dbt`/`openapi`/`git`/`env` | L0 | lineage, schema evolution, ownership, completeness |
| `iam` | L0 | effective permissions; research semantics |
| `terraform` | L0→L2 | plan JSON; plan-time gate |

A new platform cost = conservative extension + lens bindings + sensors + one door + a kit pass. Estimates are derived from measured adapter velocity, never asserted.

### 13.8 Application domains

| Family | Adapters | Level | Lifts / observes / gates |
|---|---|---|---|
| **Systems** | `nixos` | L3 | option paths; systemd/proc/ss; eval + build gate; rebuild |
| | `graal` | L3 | metadata/flags/GAV; JFR; `Feature` in `duringAnalysis`; rebuild |
| | `linux` | L1→L2 | units, `/proc`, `ss`; CI guard |
| | `k8s` | L2→L3 | manifests, NetworkPolicy; watch; admission; apply |
| | `oci` | L1→L2 | image config, labels, SBOM, signatures; publish gate |
| | `terraform` | L0→L2 | plan JSON; plan gate |
| **Supply chain** | `maven`/`gradle` | L0→L2 | GAV closure, licenses, CVEs; CI gate |
| | `osv`/`spdx` | L0 | pinned advisories and licenses as claims |
| **Data & ML** | `dbt`/SQL | L0 | lineage; “what breaks if this column drops, why” |
| | `openapi` | L0 | schema evolution; breaking-change gate |
| | `hf`/`pyai` | L0 | model/dataset cards, framework configs; crosswalks with nulls |
| **Org & access** | `iam` | L0 | RBAC/ABAC → “can alice read prod-db, why” |
| | `git`/CODEOWNERS | L0 | ownership, hygiene |
| | `org`/`env` | L0 | reporting closure; `.env` completeness |
| **Process** | `ci` | L0→L2 | pipeline order, fork-secret exposure |

A domain joins iff it supplies a declaration surface (`lift`), optionally an observation surface (`observe`), a moment where a verdict can block (`gate`), optionally an edit surface (`edit`), and a conservative extension of the core with crosswalks and explicit nulls.

---

## 14. Lenses and codegen

### 14.1 Binding grammar

```
(lensBinding <name> <platform> <pointer> <kind>)
kind = option | json | yaml | toml | field | manifest
```

A binding declares how a fact is read from a platform artifact and how a fact delta is rendered as one edit.

```
(domain vulnerable 1 Artifact)
(domain vulnerable 2 Advisory)
(instance dependsOn TransitiveRelation)
(lensBinding servicePort nix "services.postgresql.settings.port" option)
(lensBinding servicePort graal "…/reflect-config.json#/…" json)
(lensBinding servicePort k8s "spec.ports[0].port" field)
```

### 14.2 Generated artifacts

| Declaration | Generated |
|---|---|
| `domain` / fact shapes | validators (Java sealed types; Nix `well-typed` checks) |
| `(instance dependsOn TransitiveRelation)` | Horn rules in every engine |
| `(lensBinding …)` | reader, printer, edit renderer, provenance |
| relation inventory + fact shapes | wire codecs, CLI verbs, `--json` schemas, docs, fixtures |
| kernel fact/term shapes | reachability metadata for the kernel’s **own** native image |

The last row is narrow: fact shapes determine reflection needs for the kernel’s own closed-world image, not for arbitrary target programs. Target-program metadata is lifted input, not generated output.

### 14.3 Laws

| Property | Statement | Status |
|---|---|---|
| **Semantic round-trip** | `lift(edit(a, δ)) = patch(lift(a), δ)` | Normative; CI-tested per lens |
| **Canonical KIF round-trip** | `parse(print(t)) = t` | Normative; we control this format |
| **Edit locality** | `diff(a, a′)` touches only the lens’s declared region; comments and formatting outside it are byte-identical | Requirement; tested per adapter on a commented fixture corpus |

Edit locality is achieved with lossless CST rewriting (rnix/tree-sitter for Nix; lossless JSON/YAML CSTs elsewhere), not by hoping a printer round-trips.

Consequences:

- Repair **ranking** is common.
- Edit **rendering** is per-lens and mostly generated.
- Actuation is always per-platform.
- Generated output is **committed**: byte-stable, diffable, reviewable.

### 14.4 Tripwires

- **Exhaustiveness.** Terms are sealed ADTs; every consumer pattern-matches exhaustively. Adding a term form is a compile error everywhere.
- **Phantom source classes.** `Raw`, `Declared`, `Observed`, `Derived`, `Foreign` prevent APIs needing graded facts from accepting raw ones. NAF requires a scope token. Defense in depth; the checker enforces.
- **Explicit nulls.** An unmapped concept returns `null`, never a guess.
- **No codegen before three adapters exist.** The first three lens bindings **MUST** be interpreted as data and pass the laws before code generation is enabled.

### 14.5 Crosswalks and conservative extensions

- Platform domains map to `core` through typed crosswalk rule sets, hub-and-spoke, never pairwise.
- An unmapped concept **MUST** return `null`; a guess is `schemaInvalid`.
- `(conservativeExtension platform core version "sha256:…")` is itself a fact, so compatibility is reasoned about, not assumed.
- A platform **MAY** add subclasses and relations; it **MUST NOT** redefine core terms or invent a parallel vocabulary. The kit rejects a parallel `Listener` with a reason.
- The N×M claim, stated correctly: N adapters + N crosswalks + 1 versioned core. The semantic difficulty moves into the crosswalks; it does not vanish.

### 14.6 Upper domain and ontology profiles

`core.kif` **MUST** define at least:

```
Agent, Peer, Host, Process, Service, DeclaredService, NetworkService,
Artifact, Listener, Socket, User, Identity, Secret, File, Capability,
Dependency, Advisory, License, Version, Policy, Message

dependsOn, provides, listensOn, runsAs, declaredRunning, observedRunning,
observedListener, runningArtifact, drift, completeFor, absent, freshSnapshot,
peer, claims, requiredGrade, trustAnchor, owns, delegates, conflict,
scopeOverlap, conservativeExtension, violation, subclass, equivalent,
subrelation, inverse, domain, range, disjoint, functionalIn, uniqueKey
```

Profiles:

| Profile | Control plane | Corpus role |
|---|---|---|
| **`core-only`** (default) | `core.kif` only; subsumption over core classes | Pinned for crosswalk targets and reproducibility |
| **`core+sumo`** | Core + SUMO upper terms; full subsumption | Corpus load-bearing; required by breadth demos |

Both profiles **MUST** have conformance vectors. The profile is in the evaluation context, so answers are never silently incomparable. A deployment **MAY** switch profiles; switching without a context change is non-conformant.

---

## 15. The wire (`sumo-wire/1`)

### 15.1 Envelope

Canonical JSON header + canonical KIF body, content-addressed, idempotent.

```json
{"v":"sumo-wire/1","id":"msg-9f2c…","kind":"CLAIM",
 "from":"inst:sha256:ab12…","peer":"peer:sha256:cd34…","epoch":7,"seq":412,
 "scope":"host:nixos-1","ts":1764000000,"ttl":120,
 "snapshot":"snap-41c…","sourceClass":"observed","completeFor":["listener"],
 "core":["2.1","sha256:core…"],"corpus":"sha256:…","packs":["sha256:pack…"],
 "contextHash":"sha256:ctx…","hash":"sha256:7c4e…","sig":"ed25519:…",
 "body":{"kif":"(observedListener …) …"}}
```

Rules:

- No sender skew field. `ttl` is a proposal capped by receiver policy.
- Large bodies are `{"blob":"sha256:…"}`; the blob hash is inside the signed envelope; closure verification is transitive and depth-bounded.
- Canonical form is sorted keys, no whitespace, LF.

### 15.2 Performatives

Seven normative:

| Kind | Payload | Receiver obligation |
|---|---|---|
| `HELLO` | identity, platform, ABI level, profiles, wire/cert version ranges, pins, scopes owned, families + grades, `canonicalProof` | negotiate; mismatch ⇒ `REFUSE`, or proceed only where a declared `conservativeExtension` covers the query |
| `CLAIM` | snapshot/delta + FactMeta + `completeFor` + grade + `versionToken` + epoch + seq + sig; optional certificate | run intake; admit as a graded belief or reject with reason. Declarations and observations only. |
| `ASK` | KIF query + scope + cell | `TELL` or `REFUSE`; never silence-as-no |
| `TELL` | bindings + certificate (embedded or by hash) | re-check locally before displaying as anything but `foreign(unverified)` |
| `REFUSE` | reason codes | surface them |
| `FETCH` / `BLOB` | content hash / canonical bytes | verify hash on receipt; dedup; closure depth bounded |
| `REVOKE` | revocation list signed by peer identity keys | apply immediately; epoch-invalid signatures rejected regardless of TTL |

Deferred, specified but not v1: `PROPOSE`, `ACCEPT`, `NOTIFY`, `SUBSCRIBE`.
`VERDICT` is **removed**: verdicts are local objects and travel inside certificates.
Policy packs travel as blobs referenced by hash; no dedicated message kind.

No performative carries a bare derived fact as truth.

### 15.3 Version negotiation

Peers advertise `wireVersions{min,max}` and `certVersions{min,max}`.

- Non-empty intersection ⇒ highest common version.
- Empty ⇒ `REFUSE(versionIncompatible)`.
- Every bump ships an N−1 adapter for at least one release cycle.
- A mixed-version fleet is a conformance test.

### 15.4 Authorization, redaction, disclosure

- Query authorization by `(scope, family)` against `peers.kif` and pack policy; denial ⇒ `authorizationDenied`.
- Redaction policy for sensitive families (secrets, identity, capability), applied before answering.
- Audit journal of who asked what and what was redacted.
- **Stated tradeoff:** a redacted proof cannot be re-checked, so it downgrades to `believed`; any `pass` resting on it becomes `unknown(gradeInsufficient)` unless policy explicitly permits `believed`. Proof-carrying transparency and least privilege genuinely conflict; the lattice models it rather than hiding it.

### 15.5 Ordering, delivery, backpressure

- At-least-once; idempotence by `contentHash`.
- Per-`(instance, scope)` ordering by `(epoch, seq)`.
- Per-peer token buckets and size caps before the store.
- `claimRate` is observable and governable — detection complements protection, never replaces it.

### 15.6 Packs are untrusted input

- Graal: resource-bounded Truffle sandbox (bounded isolates need Oracle GraalVM).
- Nix: total pack fragment, pre-validated size/depth, process timeout.
- Purity prevents exfiltration, not divergence or memory exhaustion; the Nix side needs limits too.

### 15.7 Transports

- **Ships:** newline-delimited envelopes over stdio/UNIX socket and HTTP+JSON; static `peers.kif` discovery.
- **Later:** NATS JetStream (content-hash subjects), HTTP+SSE, mDNS, optional mTLS/TLS.
- **Async:** git/OCI for pack and manifest distribution to offline gates.

mDNS/NATS discover addresses, never trust.

---

## 16. Identity and trust

### 16.1 Identity is a key

```
instanceId = "inst:" + sha256(instancePublicKey)
peerId     = "peer:" + sha256(peerIdentityPublicKey)
```

Platform, toolchain, and pins are **attested attributes** in `HELLO`, evaluated by policy (`minimumToolchain`, `allowedPins`).

### 16.2 Two-tier keys with epochs

- **Peer identity key:** offline, cold, high ceremony. Signs instance certificates and revocation lists.
- **Instance signing key:** hot, short-lived, bound to an **epoch** with a validity window, certified by the peer identity key.

Every claim carries its epoch. Expired-epoch or revoked-key signatures are rejected regardless of TTL. Rotation is routine: issue a new instance key under the next epoch; peers accept it because they trust the peer identity key.

### 16.3 Revocation and trust-root ceremony

- Revocation propagates as `REVOKE`, signed by peer identity keys; `revocationListHash` is in the context.
- Compromise response is bounded by epoch lifetime, not TTL.
- Trust-root changes (adding/removing a peer, changing `owns`/`delegates`) require an **out-of-band N-of-M ceremony** on `peers.kif`, producing a signed, versioned, epoch-stamped root.
- The root is never auto-applied and is **explicitly excluded from the bundle mechanism**. The root validates bundles; using bundles to change it would be circular.
- Defaults: N=3, M=2 for fleets under 50 peers; N=5, M=3 above. Ceremony tooling produces a signed diff and a quorum record; the CLI refuses an unsigned root.

### 16.4 `peers.kif`

Declares peer identity keys, authorized issuers, `owns`/`delegates`, query/subscription authorization, redaction families, and freshness/trust/limits/retention pins.

`peerKeySetHash` travels in every evaluation context.

### 16.5 Bootstrap

Until a trust root is present, an instance runs **local-only self-observation**: lifts, gates, journals its own scope, participates in no federation. The root arrives by ceremony (installation media, configuration management, out-of-band copy), never by discovery.

### 16.6 `roguePeer` requires positive evidence

- `roguePeer` fires only on positively observed evidence: invalid signature, unlisted key, revoked key, or out-of-authorized-scope claim.
- **Absence of evidence ⇒ `unknown`**, never a violation. A partitioned peer is not a rogue peer.
- `stalePeer` fires on receiver-side deadline expiry.
- `scopeOverlap` fires on conflicting ownership declarations in the root.

### 16.7 Belief intake

```
intake(claim, peers, store, policy):
  1. wire + cert versions; corpus/core/pack pins
       → mismatch: REFUSE(pinMismatch | versionIncompatible); no belief
  2. canonical bytes + contentHash
       → mismatch: REJECT(hashMismatch | nonCanonicalInput); journal
  3. signature; origin resolves to a pinned peer
       → unknown/unsigned: REJECT(signatureInvalid); journal; roguePeer fact
  4. scope authorization for claim.scope and each family
       → denied: REJECT(peerUnauthorized | scopeNotOwned); roguePeer fact
  5. freshness: age vs ttl and skew bound
       → expired: no belief; UNKNOWN(staleEvidence)
       → stale band: admit, mark stale
  6. certificate present?
       → re-check with the local independent checker
           success → grade = proved
           failure → REJECT(proofRejected); journal; no belief
       → absent: grade = believed
  7. record Belief{fact, sourceClass unchanged, origin, grade, basis,
                   snapshot, ttl, hash, sig}
  8. contradiction with an existing belief?
       → keep BOTH; derive conflict
  9. contradictory absence claim?
       → keep BOTH; conflictUnresolved
```

**Rejection produces evidence, not belief.** A refused claim yields a journal entry and possibly `roguePeer`, `conflict`, or `scopeOverlap` — never a holding.

**Beliefs are never upgraded in place.** Later re-checking creates a new belief at `proved`, superseding by snapshot; the prior belief is retained for audit.

---

## 17. Federated reasoning

### 17.1 Grades

```
proved > believed > assumed
```

Support is the meet over load-bearing leaves. A federated claim is exactly as strong as its weakest leaf, and it says so, with codes.

### 17.2 Completeness is always a belief

`completeFor(listener, host-7)` is a claim about **sensor coverage**. A remote receiver cannot re-derive it; there is no certificate that establishes another instance’s coverage.

- **Local completeness** can be `proved` — you ran the sensors.
- **Foreign completeness** is at best `believed`; acceptability rests on structural grounds: the claimant is the pinned owner, the claim is signed, fresh, and scope-matching.
- The drafts’ rule “`completeFor` must be local or rechecked” would make every cross-scope negation permanently `unknown`. It is corrected here.
- Default policy:

```
(requireGrade completeFor believed)  ; + owner-authorized, fresh, scope-matching
(requireGrade advisory     believed)
(requireGrade observedRunning believed)
(requireGrade policyViolation proved) ; our own conclusions must be derived
```

A high-assurance pack **MAY** raise `requireGrade(completeFor)` to `proved`; the consequence is honest: cross-scope negation becomes `unknown`, and the verdict names the reason.

Every federated `pass` displays its basis:

```
pass · weakest grade: believed · rests on: completeFor(listener, host:nixos-1)
       claimed by inst:sha256:9b… (owner ✓, fresh ✓, age 34s / ttl 120s)
```

### 17.3 Recursive re-checking

A `TELL` with remote premises carries their certificates by hash (`FETCH`). The receiver verifies canonical form, signatures, hashes, epochs, revocation, closure depth, cycles, budgets, freshness, coverage, and re-derives each embedded remote proof.

Until then the display state is `foreign(unverified)`. The four tamper variants are the wire’s security tests.

### 17.4 Scoped, blocked-aware NAF

- Per §4.5. Unattested negation blocks the instance; blocked instances appear in the certificate; compliance becomes `unknown`. Never `false`.
- A negation step carries its scope claim inside the certificate: fresh, signed, from the owner. Missing or expired ⇒ `unknown`.

### 17.5 Coverage in practice

- Findings federate freely.
- Compliance is cell-scoped.
- Fleet answers carry fractional coverage and feed relativization.

### 17.6 Conflicts

| Phenomenon | Definition | Effect |
|---|---|---|
| **conflict** | Same `(scope, family, subjectKey)`, values violating `functionalIn`/`uniqueKey`, overlapping validity windows. Includes owner self-contradiction. Also `absent` vs a present claim for the same `factHash` in overlapping windows. | Both retained; `conflictUnresolved` ⇒ compliance `unknown`; packs decide |
| **scopeOverlap** | Two effective owners for one `(scope, family)` | Trust-root violation; non-owner claims refused |
| **drift** | Cross-family disagreement (`declaredListener` vs `observedListener`) | A **finding** — the system working |
| **succession** | Same key, different values, non-overlapping windows | Not a conflict |

Window overlap is the only place sender timestamps affect semantics; ambiguity yields `conflictUnresolved`, never suppression.

### 17.7 Queries, planning, recursion

The planner decomposes by `(scope, family)` ownership, pushes sub-queries to owners, joins locally, and assembles a federated certificate with one origin chain per premise. Unreachable scope ⇒ `unknown(scopeUnavailable)`.

**Recursion without distributed fixpoint:**

> Recursion is computed **locally over a pinned manifest union**. The planner imports a named set of snapshot manifests (`scopeManifestUnion` in the context), materializes their union locally, and computes the fixpoint there. The answer is explicitly relative to that union and its freshness.

Terminating, sound, no cross-instance iteration. **No rule may iterate across instances.** Claims requiring a global fixpoint are `unknown`, not approximated.

---

## 18. Control: bundles, apply, rollback, rollout

### 18.1 Bundle

```
Bundle := {
  bundleId      = contentHash,           # also the idempotency key
  target        : { instanceId, scope },
  preconditions : { corpusPin, packPins[], epochMin,
                    expectedSourceHash, expectedSnapshot },
  patches       : [ Patch ],              # one lens each
  findingRefs   : [ … ],                  # what it discharges
  simulatedAnswer,
  rollback      : supported | unsupported,
  expiry, sig
}
```

### 18.2 Apply state machine (SDK-owned, journaled, crash-safe)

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
5. **Post-gate failure.** If POSTGATE ≠ expected: `rollback: supported` ⇒ revert via the platform’s native mechanism (NixOS generation rollback, k8s previous manifest), re-lift, re-gate, state `ROLLED_BACK`; `unsupported` ⇒ `NEEDS_OPERATOR` with the exact prior source and a compensating patch. The finding stays open. Never silent.
6. **APPLYING is the only ambiguous state.** On crash or timeout, resolve by re-lifting and comparing to the expected post-state; if ambiguous ⇒ `NEEDS_OPERATOR(applyAmbiguous)`. Never assume success.
7. **Stage timeouts** are policy values in the context. Every stage is bounded.
8. **Reversibility is declared per lens**, not guessed. Platforms without atomic activation declare `unsupported` and are L3-with-manual-fallback.

### 18.3 Cross-platform repair menu

Each entry targets its owner and is verified there:

```
✓ bump the artifact      → oci    : digest pin to openssl@3.0.2   (registry re-lift)
✓ drain the pod          → k8s    : cordon+drain api-7f9c         (watch re-gate)
✓ flip the host firewall → nixos  : single option patch           (re-lift + gate)
```

Minimality is a gate: one lens edit per proposal, each naming the finding it discharges.

### 18.4 Ranking

Kernel-owned, identical across platforms, driven by soft preferences and inverse-lens availability. Uncovered bindings return `noEdit(reason)`.

### 18.5 Pack rollout: two-version adoption window

```
AdoptionWindow := {
  from: packSetA, to: packSetB,
  compatStatement: conservativeExtension | policyDelta[{policyId, kind, comparable: bool}],
  openedAt, threshold, sig
}
```

- During the window each instance evaluates under its own set; every answer carries its `packPins`.
- A querier holding both sets computes the answer under **both** and reports `answerA`, `answerB`, `delta`.
- Divergent findings ⇒ report both; compliance `unknown(packWindowDivergent)`.
- Policies marked `comparable: false` are **incomparable**: cross-version aggregation is refused (`incomparablePolicy`), never merged.
- The window closes when measured adoption ≥ threshold and a signed `adoptionComplete` claim exists.
- Trust-root changes are never in a window.

### 18.6 `PROPOSE` / `ACCEPT`

Cross-instance repair is a proposal, never a command:

```
proposer → target : PROPOSE(bundle)
target            : verify preconditions, simulate, and either
                    ACCEPT(bundleId, preconditionEpoch) or REFUSE(code)
proposer          : journal the answer; never assume acceptance
target            : apply under §18.2; emit VERDICT + new claim
```

- A bundle to a non-owner **MUST** be refused (`peerUnauthorized`).
- An `ACCEPT` **MUST** be scoped to the bundle target and epoch.
- A missing `ACCEPT` **MUST NOT** be treated as success.

### 18.7 Metavisor tick

Implemented once per SDK over `(declared, observed, beliefs)`:

```
observe → freshness filter → derive → compare(declared, observed) → journal → publish
```

| Platform | declared | observed |
|---|---|---|
| NixOS | `nixosConfig` | systemd, `/proc`, `ss` |
| GraalVM | metadata, flags, GAV | JFR, `jcmd`, `/proc` |
| Kubernetes | manifests, NetworkPolicy | watch API, pod status |
| Terraform | plan JSON | state |
| dbt | manifest | warehouse catalog |
| the wire | `peers.kif` | `HELLO`/`CLAIM` traffic |

Platforms supply only sensors. The tick, freshness, journal, and publish are SDK-owned and identical across platforms.

---

## 19. Security, limits, and resource bounds

### 19.1 Threat model

Untrusted KIF text, JSON, and proof DAGs fed into an evaluator: term-depth bombs, exponential DAG sharing, cyclic hash references, quadratic unification, divergent pack evaluation, disclosure via queries and proofs, resource exhaustion.

### 19.2 Limits

| Limit | Default |
|---|---|
| term depth / nodes per fact | 64 / 4,096 |
| facts per envelope / envelope bytes | 10,000 / 1 MiB |
| blob bytes / closure depth | 64 MiB / 8 |
| proof nodes / steps / rounds | 50,000 / 100,000 / 1,024 |
| unification budget | 5,000,000 steps |
| materialized atoms per evaluation | 2,000,000 |
| answer bindings | 100,000 |
| Nix pack bytes / depth / eval budget | 256 KiB / 32 / budgeted |

Exceeding ⇒ `resourceLimitExceeded` ⇒ `unknown`. Limits are in the context because they change answers.

### 19.3 Canonical-only acceptance; totality

- Non-canonical input is rejected, not normalized. This removes an entire discrepancy-attack class.
- The checking language is total: no general recursion, no unbounded loops.

### 19.4 Quotas

Per-peer token buckets before the store: 1 MiB/s sustained, 8 MiB burst, 100 envelopes/s, 1 GiB store quota. Excess ⇒ `quotaExceeded` + `REFUSE`, journaled.

### 19.5 Fuzzing and adversarial testing

Grammar-aware KIF/JSON/proof-DAG fuzzing with a committed seeded corpus; simulator schedule exploration. A crash, hang, budget escape, or false `pass` fails the build.

### 19.6 Hash agility

SHA-256 throughout, hardcoded in wire/1. Agility is deferred; the risk is accepted and recorded. A hash break requires a version bump plus the N−1 path.

---

## 20. Conformance

**A platform is supported iff its adapter passes the kit at its declared level.**

### 20.1 Suites

| Suite | Content | Profile |
|---|---|---|
| **Corpus oracle** | 5,505-form SUMO corpus; 27 engine tests; committed `proof.kif`; ingest-rejection reasons | `core` |
| **KIF** | parse/print/canonical round-trip, hashes, malformed and over-limit input | `core` |
| **Core semantics** | stratification, synthesis, congruence, blocked NAF, intervals, soft rules, builtins | `core` |
| **Verdicts** | answer invariants, findings, lattices, policy composition, relaxation, feeds | `core` |
| **Coverage** | closure, seven discharge conditions, delegation, partial inventory, cell bounds, fractional arithmetic | `core` |
| **Certificates** | selection, canonical order, blocked nodes, tamper variants, context | `core` |
| **Checker** | both directions, `validAsIssued`/`validNow`, budgets, independence | `core` |
| **Protocol goldens** | canonical rejection, hash/sig/epoch/replay edges, version negotiation, blob closure/cycles, quota, authz, redaction | `federated` |
| **Belief intake** | rogue, unauthorized, tamper, expiry, grade shortfall | `federated` |
| **Federated R1** | missing scope claim, expiry, conflict, partition | `federated` |
| **Control** | CAS refusal, idempotent re-delivery, crash at every stage, post-gate rollback, APPLYING ambiguity | `control` |
| **Rollout** | two-version window, divergent answers, incomparable policies | `control` |
| **Adapter kit** | per declared level; unsupported verbs with codes; subclass rule | `reach` |
| **T3 bytes** | for engine pairs declaring `canonicalProof` | `reach` |
| **Pin-only negative** | gate network attempt / out-of-pin read must fail | `core` |
| **Fuzz** | no crash, hang, budget escape, false pass | `core` |
| **Scenes** | 01–07 byte-stable transcripts | all |
| **Matrix** | linux x64/aarch64, macOS aarch64 (Graal side JVM-mode where native JFR is unavailable) | `reach` |
| **Soak** | long-running two-peer, two-architecture; liveness/leak, not the honesty gate | `federated` |

### 20.2 Vector format

```json
{
  "id": "core/naf-blocked-001",
  "spec": "4.5",
  "profile": "core",
  "facts": ["(instance nginx NIXPackage)"],
  "rules": ["(=> (and (instance ?x NIXPackage) (not (vulnerable ?x CVE-1))) (ok ?x))"],
  "policies": [],
  "query": "(ok nginx)",
  "expect": {
    "compliance": "unknown",
    "reasons": ["observationNotSealed"],
    "blocked": [{"rule": "ok#0", "missing": "vulnerable"}]
  }
}
```

Rules:

- Every section of this spec has at least one vector.
- Every reason code has a positive and a negative vector.
- Every bug fix adds a vector; the vector is the regression test.
- Vectors are hash-pinned. Changing a vector is a spec change.

### 20.3 Adapter protocol

Every implementation exposes the same local ABI:

```console
$ adapter describe --json
$ adapter eval < vector.json --json
$ adapter check < cert.kif --context ctx.json --json
$ adapter canonicalize < input.kif --json
$ adapter hash < input.kif --json
```

Unknown verbs ⇒ `unsupported` with a code.

### 20.4 CI gates (every commit)

1. Semantic equivalence across available engines on `core`: 27 tests + 5,505-form oracle.
2. Cross-checkability both directions; four tamper variants refused.
3. Within-engine byte stability across runs and machines.
4. Coverage suite: closure, all seven discharge conditions positive and negative, `domainNotEnumerable`, partial covers, delegation, non-owner claims, cell bounds, fractional arithmetic.
5. Sensor-grade suite: `completeFor` from `scan`/`sampled` refused; NAF blocks; findings still produced.
6. Knowledge suite: stale feed ⇒ unknown, findings retained; missing opt-down ⇒ never pass; relativized rendering asserted.
7. R1-F property suite under adversarial schedules: stale, expired, partition, missing claim, revoked key mid-flight, epoch expiry, lying peer, pin mismatch, conflict, scope overlap ⇒ correct codes.
8. Protocol goldens: canonical rejection, hash/sig/epoch/replay edges, version negotiation incl. mixed-version fleet, blob closure/cycles, quota exhaustion, authz denial, redaction downgrade.
9. Control suite: CAS refusal, idempotent re-delivery, crash at every stage, post-gate failure with and without rollback, APPLYING ambiguity.
10. Rollout suite: two-version window, divergent answers, incomparable policies refused.
11. Adapter kit per level; unsupported verbs with codes; subclass rule enforced.
12. Pin-only negative test: gate attempting network I/O or out-of-pin reads must fail.
13. Checker fuzzing: no crash, hang, budget escape, false pass.
14. Round-trip laws for generated code.
15. Scene transcripts under the simulator, byte-stable.
16. Matrix: linux x64/aarch64, macOS aarch64.
17. Soak: liveness/leak gate; items 7 and 13 are the honesty gates.

### 20.5 Profiles and refusal

An implementation that does not declare `federated`:

- **MUST** return `unsupported(profileNotImplemented)` for `HELLO`, `CLAIM`, `ASK`, `TELL`, `REFUSE`, `FETCH`, `REVOKE`.
- **MUST** still support local `ask`, `gate`, `check`, `explain`, `plan`.

An implementation that does not declare `control`:

- **MUST** return `unsupported(profileNotImplemented)` for `apply`, `rollout`.
- **MAY** still produce bundles with `rollback: unsupported` and `NEEDS_OPERATOR`.

An implementation that does not declare `reach`:

- **MUST** return `unsupported(profileNotImplemented)` for codegen and non-core adapters.
- **MUST** still support the declared adapters at their levels.

### 20.6 Scale probe (mandatory)

Before the kernel is built, `bench/probe.nix` **MUST** measure, on one machine:

| Workload | Target |
|---|---|
| 10⁵ admitted facts, 10³ subjects | ingest within budget |
| transitive `dependsOn` closure, out-degree 3, depth 5 (≤ 10⁶ pairs) | materialize within budget and memory cap |
| CVE join: 10³ artifacts × 10⁵ advisories, indexed | within budget |
| certificate check, 10⁴ nodes | within budget |
| coverage discharge over 10³ subjects × 4 families | within budget |

If a target is missed, the query model changes **before** the kernel is written: scope-bounded closure, indexed semi-naive joins, precomputed feed indexes, or smaller cells. Budgets are re-set from measurement, not aspiration.

### 20.7 Deterministic simulator

`sim/` is a single-threaded event loop with a logical clock and seeded PRNG.

- Deterministic delivery: partition, delay, reorder, duplicate, lie, pin mismatch, revocation mid-flight, clock jump, crash during APPLYING.
- R1-F must hold under **all explored schedules**, with shrinking and a committed schedule corpus.
- Scene transcripts are produced here, then replayed on the compose harness for realism — the assertion is **answer equivalence**, not byte identity, because real sensors are not deterministic.
- A crash, hang, budget escape, or false `pass` under any explored schedule fails the build.

---

## 21. Build, distribution, and metrics

### 21.1 One pin authority

`corpus/pins.json` generates `flake.lock` entries, Gradle verification metadata, and codegen pins.

- CI asserts generated == committed.
- `justfile` orchestrates; `flake.nix` builds the NixOS module, the Nix engine, and packages the kernel binary (Nix as distribution channel).
- Gradle builds the Java kernel, adapters, and native binaries.
- Neither build system knows the other’s internals; they meet at the CLI/wire boundary.
- Compatibility is a content hash, not a vibe.

### 21.2 Matrix

- linux x64 / aarch64.
- macOS aarch64 (Graal side runs JVM-mode where native JFR is unavailable).

### 21.3 Licensing

LGPL-2.1 kernel embedded via a statically linked native image raises relinking obligations. Before binaries ship, choose:

1. **Default:** dynamically linked shared library (`native-image --shared`) so downstream can relink.
2. Static plus relinkable objects and link script.
3. Explicit linking exception, requiring counsel.

The corpus is carried byte-identical under its original terms, pinned and unmodified.

### 21.4 Metrics

| Metric | Target |
|---|---|
| Hand-written LOC per platform (excluding generated) | measured, reported, bounded |
| Reaches into kernel internals from platform code | **0** |
| Time-to-first-conformant-adapter for a new L2 platform | measured; becomes the estimate basis |
| Coverage fraction distribution across fleet queries | dashboarded; drives cell sizing |
| `unknown` rate by reason code | operational health |
| Generated-artifact ratio | reported; not a target |
| Adapter LOC per level | reported; falsifies the contract |

### 21.5 Product acceptance

> **W1: “Why is this service non-compliant, and what single change fixes it?” — across NixOS + Graal + k8s.**

| Criterion | Target |
|---|---|
| Correctness | Every finding carries a certificate that re-checks on a second implementation against a stated context. |
| Minimality | ≤ 1 lens edit per finding, each verified by its target before apply. |
| Honesty | Every answer ships fractional coverage, feed relativization, and reason codes; no `pass` outside a bounded cell. |
| Latency | End-to-end within the deployment’s stated budget on the compose harness. |

If W1 is not useful to a real operator, stop at Mode S; do not build the wire.

### 21.6 Reference repository

The reference implementation uses this layout; the contract is the spec, not the layout.

```
spec/  corpus/  lib/  checker/  engine-java/  codegen/  cli/  platforms/
wire/  sdk/  conformance/  bench/  sim/  demo/  tests/  tools/  container/
```

- `lib/` is pure Nix; `checker/` has zero imports from it.
- `platforms/` imports only the public `lib/default.nix` surface.
- `conformance/` depends on adapters, never on implementation internals.
- A conformance test greps for forbidden imports.

---

## 22. Scenes

Scenes 01–05 are Mode S. Scene 06 is Mode C. Scene 07 is Mode F.

| Scene | Proves | Mode |
|---|---|---|
| 01 | proof + tamper: certificate re-checked; four tamper variants refused | S |
| 02 | capability atlas: what is known, what is unknown, and why | S |
| 03 | org pages: breadth, engine-agnostic | S |
| 04 | crosswalk: typed mappings with explicit nulls | S |
| 05 | gate + relaxation menu: single-edit repairs, minimal policy weakenings | S |
| 06 | two platforms, one proof; belief grades visible | C |
| 07 | three platforms, one policy | F |

### 22.1 Scene 06 — distributed D1

```
graal-app  CLAIM: (dependsOn "com.acme.app" "services.postgresql")
                  (needsPort "com.acme.app" 5432 "host:nixos-1")
nixos-1    CLAIM: (firewallTcpOption … allowedTCPPorts=())
                  completeFor: [firewall]

$ sumo ask '(policyViolation com.acme.app NoFirewallAllowance)'
violation                                       by policyViolation#11
  (needsPort …)          believed  [graal-app, sha256:3f…]  owner ✓ fresh ✓
  (firewallTcpOption …)  proved    [local, option path]
  (completeFor firewall host:nixos-1)  believed  [nixos-1, 34s/120s]
weakest grade: believed · weakest leaf: sc1 (completeFor)
certificate: 2 scopes, 7 steps, independently re-checked ✓

graal-app  PROPOSE: bundle{ allowedTCPPorts += 5432, target: nixos-1 }
nixos-1    gates locally → re-lifts → rebuild through the same gate → pass
nixos-1    CLAIM: new snapshot
graal-app  re-derives → pass ✓

$ systemctl stop postgresql
nixos-1    CLAIM: (drift "services.postgresql") + completeFor unitActive
graal-app  drift — (policyViolation com.acme.app DependencyNotRunning)
           TTL lapses → unknown, never pass (R1)
```

### 22.2 Scene 07 — one policy, three platforms

```
(policyViolation fleet NoCriticalRunningCVE)      by policyViolation#12
  (runningArtifact "pod/api-7f9c" "pkg:generic/openssl@3.0.1")
    leaf: observedRunning … [k8s-prod, snap-…, sig ✓, proof re-checked ✓]  proved
  (advisory CVE-2026-9999 "3.0.1" Critical)   believed  (osv-cache, pinned)
  (versionInRange "3.0.1" …)                  proved    by builtin
weakest grade: believed · weakest leaf: advisory
coverage: 1.00 exact over host:nixos-1; fleet fraction 0.42 (lowerBound, inventoryPartial)
relativeTo: osv sha256:… age 6h
compliance: unknown (findings present)
repair: oci bump / k8s drain / nixos patch — each targeted, each verified by its owner
```

The cross-platform agreement policy: the Graal image’s declared listener must agree with the k8s Service port and the NixOS firewall allowance. Three lifter outputs, one join on `Listener(addr, port)`, one certificate naming all three option paths — **policies no single platform can state.**

### 22.3 Dashboard

The dashboard is the TUI, one scope wider: instances, peers, epochs, freshness, findings, fractional coverage, feed ages, adoption windows, proof chains.

- Every `pass` shows its cell and coverage boundary.
- Every `unknown` shows its codes.
- Every finding shows its weakest leaf.
- `--json` everywhere; byte-stable `--dump`.
- The dashboard **MUST NOT** compute semantics; it renders `sumo status --json`.

---

## 23. Requirements traceability

Objectives (O) → requirement groups (REQ) → sections → usable form.

| Requirement | Objective | Section | Usable form | Profile |
|---|---|---|---|---|
| REQ-MOD-01 every fact has FactMeta | O1, O8 | 1.2 | `lib.model`, vectors | `core` |
| REQ-MOD-02 source classes immutable | O8 | 1.3 | `lib.model`, vectors | `core` |
| REQ-MOD-03 claim/belief/proof/answer split | O1, O8 | 1.4 | `sumo ask`, `sumo explain` | `core` |
| REQ-MOD-04 scope grammar and ownership | O4 | 1.5 | `sumo peer`, `peers.kif` | `federated` |
| REQ-MOD-05 sensor grades | O2, O8 | 1.6 | `describe`, vectors | `core` |
| REQ-MODE-01 deployment modes | O7 | 0.4 | `describe`, mode constructors | all |
| REQ-INV-01 invariants R1–R15 | O1, O2 | 0.5 | checker, vectors | `core` |
| REQ-PLANE-01 planes and ownership | O3, O6 | 0.6 | module imports | all |
| REQ-CAN-01 canonical KIF | O9 | 2.1 | `sumo fmt`, `lib.kif` | `core` |
| REQ-CAN-02 canonical JSON | O9 | 2.2 | `--json`, wire codec | `core` |
| REQ-CAN-03 hash definitions | O1, O9 | 2.3 | `sumo check`, vectors | `core` |
| REQ-CAN-04 identifiers | O4 | 2.4 | `describe`, `HELLO` | `federated` |
| REQ-KIF-01 grammar | O3, O9 | 3.1 | `lib.kif`, vectors | `core` |
| REQ-KIF-02 well-formedness | O8 | 3.2 | ingestion rejection | `core` |
| REQ-KIF-03 pack fragment | O2, O12 | 3.3 | `sumo pack verify` | `core` |
| REQ-KIF-04 builtins | O9, O12 | 3.4 | `lib.engine`, vectors | `core` |
| REQ-EVAL-01 active domain | O12 | 4.1 | `lib.engine` | `core` |
| REQ-EVAL-02 stratification | O2, O8 | 4.2 | refusal with code | `core` |
| REQ-EVAL-03 taxonomy synthesis | O3 | 4.3 | `lib.engine` | `core` |
| REQ-EVAL-04 congruence | O9 | 4.4 | `lib.engine` | `core` |
| REQ-EVAL-05 blocked-aware NAF | O2, O8 | 4.5 | `sumo explain` | `core` |
| REQ-EVAL-06 intervals | O5 | 4.6 | `lib.engine` | `core` |
| REQ-EVAL-07 soft rules are preferences | O2 | 4.7 | `sumo plan` | `core` |
| REQ-EVAL-08 three-valued resolution | O2, O8 | 4.8 | `Answer` | `core` |
| REQ-EVAL-09 budgets | O12 | 4.9 | `unknown(code)` | `core` |
| REQ-ENG-01 engines and deployment | O3, O10 | 11.5 | `describe`, kit | `reach` |
| REQ-POL-01 policy object | O1 | 5.1 | `sumo policy show` | `core` |
| REQ-POL-02 pack composition | O8 | 5.2 | `sumo pack compose` | `core` |
| REQ-POL-03 relaxation is named | O2 | 5.3 | `sumo policy relax` | `core` |
| REQ-FEED-01 feed manifest | O5 | 6.1 | `sumo policy show` | `core` |
| REQ-FEED-02 relativization | O5 | 6.2 | `relativeTo` in answer | `core` |
| REQ-VER-01 answer invariants | O2 | 7.1 | `Answer` constructor | `core` |
| REQ-VER-02 lattices | O2 | 7.2 | `sumo ask --json` | `core` |
| REQ-VER-03 requirements | O2 | 7.3 | `requireGrade` | `core` |
| REQ-VER-04 reason codes closed | O8 | 7.4 | `--json` | `core` |
| REQ-VER-05 verdict mapping | O1 | 7.5 | `sumo ask` | `core` |
| REQ-FRESH-01 freshness bands | O2, O5 | 8 | `sumo ask` | `core` |
| REQ-FRESH-02 sender clock is a claim | O8 | 8 | `unknown(clockAnomaly)` | `core` |
| REQ-COV-01 closure over all families | O2 | 9.1–9.2 | `sumo policy show` | `core` |
| REQ-COV-02 seven discharge conditions | O2 | 9.3 | `CoverageReport` | `core` |
| REQ-COV-03 bounded cells | O2, O4 | 9.4 | `compliance=pass` | `core` |
| REQ-COV-04 fractional coverage | O4, O8 | 9.5 | fleet answer | `federated` |
| REQ-CERT-01 certificate schema | O1 | 10.1 | `sumo check` | `core` |
| REQ-CERT-02 canonical selection | O9 | 10.2 | `proofId` | `core` |
| REQ-CERT-03 remote leaves/absence | O4 | 10.3 | `TELL`, `REFUTES` | `federated` |
| REQ-CERT-04 context | O5 | 10.4 | `contextHash` | `core` |
| REQ-CHK-01 independence | O10 | 11.1 | import test, kit | `core` |
| REQ-CHK-02 check algorithm | O1, O2 | 11.2 | `sumo check` | `core` |
| REQ-CHK-03 cross-check | O1, O10 | 11.3 | CI matrix | `core` |
| REQ-CHK-04 parity tiers T1/T2/T3 | O3, O10 | 11.4 | `conformance/run` | `reach` |
| REQ-STORE-01 CAS store | O6 | 12 | `sumo store` | `core` |
| REQ-STORE-02 retention | O6 | 12 | `sumo store gc` | `core` |
| REQ-ABI-01 seven verbs | O3 | 13.1 | `describe` | `reach` |
| REQ-ABI-02 levels | O3, O11 | 13.2 | adapter kit | `reach` |
| REQ-ABI-03 doors | O6 | 13.3 | `sumo gate` | `core` |
| REQ-ABI-04 sensor declaration | O8 | 13.5 | `describe` | `reach` |
| REQ-ABI-05 export pin-only | O5, O6 | 13.6 | `sumo export` | `core` |
| REQ-DOM-01 application domains | O11 | 13.8 | adapter kit | `reach` |
| REQ-LENS-01 binding grammar | O11 | 14.1 | `sumo lift` | `reach` |
| REQ-LENS-02 generated artifacts | O11 | 14.2 | `sumo codegen` | `reach` |
| REQ-LENS-03 three laws | O9, O11 | 14.3 | `check-lens-laws` | `reach` |
| REQ-LENS-04 tripwires | O8 | 14.4 | compile-time checks | `reach` |
| REQ-LENS-05 crosswalks | O11 | 14.5 | `sumo lift` | `reach` |
| REQ-LENS-06 upper domain/profiles | O3 | 14.6 | `describe` | `core` |
| REQ-WIRE-01 envelope | O4 | 15.1 | `sumo wire` | `federated` |
| REQ-WIRE-02 performatives | O4 | 15.2 | `sumo wire send` | `federated` |
| REQ-WIRE-03 negotiation | O8 | 15.3 | `HELLO` | `federated` |
| REQ-WIRE-04 authz/redaction | O4, O8 | 15.4 | `REFUSE` | `federated` |
| REQ-WIRE-05 ordering | O6 | 15.5 | store/gossip | `federated` |
| REQ-WIRE-06 packs untrusted | O12 | 15.6 | sandbox + limits | `federated` |
| REQ-WIRE-07 transports | O4 | 15.7 | stdio/HTTP | `federated` |
| REQ-TRUST-01 identity is a key | O4 | 16.1 | `describe` | `federated` |
| REQ-TRUST-02 epochs | O4 | 16.2 | `REVOKE` | `federated` |
| REQ-TRUST-03 ceremony | O4 | 16.3 | `sumo peer root` | `federated` |
| REQ-TRUST-04 peers.kif | O4 | 16.4 | `sumo peer list` | `federated` |
| REQ-TRUST-05 bootstrap | O7 | 16.5 | local-only | `core` |
| REQ-TRUST-06 rogue evidence | O8 | 16.6 | `unknown` | `federated` |
| REQ-FED-01 grades | O4 | 17.1 | answer support | `federated` |
| REQ-FED-02 completeness is belief | O4, O8 | 17.2 | `requireGrade` | `federated` |
| REQ-FED-03 recursive recheck | O1 | 17.3 | `sumo check` | `federated` |
| REQ-FED-04 scoped NAF | O2 | 17.4 | `unknown` | `federated` |
| REQ-FED-05 coverage in practice | O4 | 17.5 | fraction | `federated` |
| REQ-FED-06 conflicts | O8 | 17.6 | both proofs | `federated` |
| REQ-FED-07 planning/recursion | O12 | 17.7 | `sumo ask` | `federated` |
| REQ-FED-08 belief intake | O4, O8 | 16.7 | `sumo peer`, wire | `federated` |
| REQ-CTL-01 bundle | O6 | 18.1 | `sumo plan` | `control` |
| REQ-CTL-02 apply state machine | O6 | 18.2 | `sumo apply` | `control` |
| REQ-CTL-03 repair menu | O6 | 18.3 | `sumo plan` | `control` |
| REQ-CTL-04 ranking | O6 | 18.4 | `sumo plan` | `control` |
| REQ-CTL-05 rollout window | O8 | 18.5 | `sumo pack rollout` | `control` |
| REQ-CTL-06 propose/accept | O6 | 18.6 | `sumo plan`/`apply` | `control` |
| REQ-CTL-07 metavisor tick | O6 | 18.7 | `sumo status` | `control` |
| REQ-SEC-01 threat model | O12 | 19.1 | fuzz suite | `core` |
| REQ-SEC-02 limits | O12 | 19.2 | `unknown` | `core` |
| REQ-SEC-03 canonical-only | O9 | 19.3 | rejection | `core` |
| REQ-SEC-04 quotas | O12 | 19.4 | `REFUSE` | `federated` |
| REQ-SEC-05 fuzzing | O2 | 19.5 | CI gate | `core` |
| REQ-SEC-06 hash agility | O9 | 19.6 | documented deferral | `core` |
| REQ-CONF-01 suites | O2 | 20.1 | `conformance/run` | all |
| REQ-CONF-02 vectors | O2 | 20.2 | vectors | all |
| REQ-CONF-03 adapter protocol | O3 | 20.3 | `sumo-abi/1` | all |
| REQ-CONF-04 CI gates | O2 | 20.4 | CI | all |
| REQ-CONF-05 profiles refuse | O8 | 20.5 | `unsupported` | all |
| REQ-CONF-06 scale probe | O12 | 20.6 | `bench/probe` | `core` |
| REQ-SIM-01 deterministic simulator | O2, O12 | 20.7 | `sim/` | `federated` |
| REQ-BUILD-01 pin authority | O9 | 21.1 | `pins.json` | `core` |
| REQ-BUILD-02 matrix | O3 | 21.2 | CI | `reach` |
| REQ-BUILD-03 licensing | O6 | 21.3 | release gate | `reach` |
| REQ-BUILD-04 metrics | O3, O11 | 21.4 | dashboard | `reach` |
| REQ-BUILD-05 product acceptance | O7 | 21.5 | `demo` | all |
| REQ-BUILD-06 reference repository | O3 | 21.6 | repo layout | all |
| REQ-SCENE-01..07 | O1, O4, O7 | 22 | `demo/run` | all |
| REQ-OPS-01 dashboard | O7 | 22.3 | `sumo status --json` | `core` |
| REQ-LIMIT-01 honest limits | O8 | 24 | docs | `core` |

---

## 24. Honest limits

- **Compliance is expensive and rare.** It needs the whole closure complete, sealed sensors, bounded cells, and fresh feeds. Most fleet questions are answered with findings and a fraction. That is the truth, and it is the product.
- **Plain-Linux absence is unobtainable.** `ss` cannot seal. Findings work; “no rogue listener” as a `pass` does not. Sealed registries (k8s, Nix store, declared artifacts) are where absence lives.
- **Knowledge is never current.** Every feed-dependent claim is relative to a pin and an age, and feed completeness is an upstream claim at grade `believed`.
- **Truth is context-relative.** `validAsIssued` and `validNow` differ. Quoting a proof without its context is misquoting it.
- **Two engines cost parity maintenance.** Bounded by profiles and by the checker being the enforcement point. The Nix evaluator may remain a pre-gate permanently — a feature, not a loss.
- **Redaction and proof transparency conflict.** A redacted proof downgrades to `believed` and can block `pass`. Modeled, not hidden.
- **A claim is not an observation.** A signed remote fact is a claim about someone else’s sensor, with a grade attached.
- **Rollback is not universal.** Platforms without atomic activation declare `rollback: unsupported` and fall back to `NEEDS_OPERATOR`.
- **Crosswalks are lossy.** Unmapped concepts return `null` on purpose.
- **Purity is not a resource bound.** Nix packs need the total fragment plus limits.
- **Codegen is a trust surface**, bounded by committed output, round-trip laws, and review.
- **The scale probe may fail.** If it does, the query model shrinks before the kernel is written.
- **k8s/Terraform doors are designs until a cheap adapter falsifies them.**
- **Licensing constrains native-image embedding**, resolved before distribution.
- **Federation’s deployability is narrow.** Most valuable across owners; hardest to deploy across owners. Mode X is out of scope because the governance does not exist, not because the code is hard.
- **Sandbox asymmetry is real.** Truffle bounds on Graal (edition-dependent) vs eval purity on Nix. Not the same guarantee.
- **No global fixpoint.** Recursion is local over pinned manifest unions. Claims requiring more are `unknown`.

---

## Appendix A — Glossary

| Term | Meaning |
|---|---|
| **KIF** | Knowledge Interchange Format; SUO-KIF term grammar; content language of every payload |
| **SUMO** | Suggested Upper Merged Ontology; the pinned upper vocabulary |
| **SUMO-CORE** | The versioned cross-platform domain under SUMO |
| **NAF** | Negation as failure; sound only against a complete scope |
| **claim** | A signed statement about a scope its sender owns |
| **belief** | What a receiver holds after intake: fact + grade + basis + freshness |
| **grade** | `proved \| believed \| assumed` |
| **proof / certificate** | A re-checkable object establishing a conclusion from stated premises |
| **answer** | Findings + coverage + compliance + cell + relativeTo + support + reasons |
| **verdict** | Local summary: `pass \| violation \| drift \| conflict \| unknown \| unsupported` |
| **lift / lens** | Pure map from platform artifact to facts with provenance |
| **door / gate** | The platform’s build moment where a verdict blocks; always offline |
| **FactMeta** | Immutable envelope: sourceClass, origin, scope, snapshot, ttl, hash, sig |
| **certificate** | Re-checkable proof: leaves, scope claims, rounds, bindings, goal, weakest grade |
| **scope** | Unit of ownership and completeness |
| **store** | Append-only content-addressed facts, beliefs, manifests, blobs |
| **metavisor** | The observe → filter → derive → compare → journal → publish tick |
| **transition bundle** | Preconditions + one edit + simulated verdict + certificate; applied by the owner |
| **the wire** | Optional transport-independent semantic communication layer |
| **Mode S / C / F / X** | Single instance / colocated cell / federated / cross-org (out of scope) |

## Appendix B — Vector families

Every vector id starts with one of these prefixes. A section with no vector is a spec gap.

| Prefix | Covers |
|---|---|
| `kif/` | grammar, canonical KIF, round-trip, malformed, depth limits |
| `json/` | canonical JSON, duplicate keys, number normalization, escapes |
| `hash/` | factHash, contentHash, derivationId, proofId, contextHash |
| `model/` | FactMeta, source classes, claim/belief, scope/family |
| `eval/` | stratification, synthesis, congruence, fixpoint, NAF, intervals, soft rules |
| `verdict/` | answer invariants, lattices, requirements, reason codes, verdict mapping |
| `feed/` | manifest, age, relativization, opt-down, absolute-claim refusal |
| `coverage/` | closure, seven discharge conditions, bounded cells, fractions |
| `cert/` | selection, canonical order, blocked nodes, remote leaves, absence claims |
| `check/` | independence, algorithm, tamper, `validAsIssued`/`validNow` |
| `store/` | CAS, manifest closure, retention, checkpoint chain, quota |
| `abi/` | seven verbs, levels, doors, describe, sensor grades, export |
| `lens/` | binding, generated artifacts, semantic round-trip, edit locality, nulls |
| `wire/` | envelope, performatives, negotiation, authz, ordering, packs, transports |
| `trust/` | identity, epochs, revocation, ceremony, bootstrap, rogue evidence |
| `fed/` | grades, completeness, recursive recheck, scoped NAF, conflicts, recursion |
| `ctl/` | bundle, apply state machine, CAS, idempotency, rollback, rollout |
| `sec/` | limits, quotas, fuzz, canonical-only, budget escape |
| `conf/` | suites, adapter protocol, CI gates, profile refusal, scale probe |
| `scene/` | scenes 01–07, byte-stable transcripts, answer equivalence |

## Appendix C — One line

**A claim is what a peer says; a belief is what you hold, graded and defeasible; a proof is what anyone can re-run; an answer is proof-carrying and relative to a stated context.** The spec, corpus, and conformance suite are the platform; engines are profile-certified plugins; platforms are lenses plus one door with declared sensor grades; the SDK owns the tick and a crash-safe apply; the wire is proof-carrying KIF between checkers that adjudicate trust, freshness, and coverage against an explicit context — so findings federate freely, `pass` is earned only inside a bounded, sealed, fully covered cell, knowledge is always relative to its pin, and every gap is an `unknown` with a machine-readable reason.
