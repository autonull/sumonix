# TODO11 — SUMO: executable specification (consolidated)

**Status:** draft `0.4` — consolidated revision of `TODO10` draft `0.2`.
**Supersedes:** `TODO10.md`, `TODO9.md` for the specification, the plan and the rationale.
**Reference semantics:** `TODO8.spec.md` remains the full semantics.
**Revision basis:** `TODO10.feedback.md`, then a coherence and consolidation pass.

**This document is self-contained.** It no longer defers normative text to a superseded draft. Where it discusses TODO10 or TODO8, it is history or a `full` profile reference, never a rule.

The product, without qualification:

> **`sumo` refuses to evaluate a configuration that fails the lint-level policy slice, and returns a finding, a proof a separate checker re-runs from a self-contained bundle, and a ranked repair.** The full gate is a substitutable check/CI artifact; a check derivation does not stop `system.build.toplevel`, and this document does not claim it does.

**No capability is traded for simplicity.** Same profiles, same coverage calculus, same federation and control, same 12 builtins, same 27 tests, same 56 requirements. What is removed is duplication: one lift per platform, one proof array, one refutation certificate, one test partition split, one explain verb, one bundle. §0.4 lists each reduction with the capability it preserves.

**Stop rule.** This is the last specification revision. Three probes (§0.6) decide the product shape. If a probe fails, the shape changes; the answer is code and measurement, not another document.

---

## 0. Delta and scope

### 0.1 Normative order and single source

| Question | Single source |
|---|---|
| what the system does | Part I (§1–§13) |
| what changed, and why | Appendix D (the change index) |
| what is planned | §14 |
| what is required | §15 (traceability only; Part I is normative) |
| what is simplified, and the capability kept | §0.4 |
| why, risks, limits | Part III (§16–§18) |

No rule lives in two places. A table that repeats a rule is a *view* of the section it names; the schemas live in §1, §6.2 and §10 and are generated from `spec/schemas/` (K8). The test counts live in §13.1; the budgets live in §2.3; the reason codes live in §1.8.

### 0.2 Profiles

| Profile | Delivers | Requires |
|---|---|---|
| **`lint`** | parse, arity, well-formedness, vacuity warnings, cheap Nix checks; no proofs | parser, Nix engine |
| **`explain`** | findings + proof + checker | Go engine, proof, checker |
| **`gate`** | explain + repairs + exit codes | explain + `plan` |
| **`pass`** | coverage + bounded cell + `pass` | gate + coverage |
| **`federate`** | signed claims, HTTP, intake | explain + wire |
| **`control`** | apply + journal + rollback | gate + control |

An undeclared profile returns `unsupported(profileNotImplemented)`. **Mode S is the product.** `federate` and `control` are demand-gated.

### 0.3 Modes and non-goals

| Mode | Shape | Wire | Keys |
|---|---|---|---|
| **S** | one instance, ≥1 platform, one owner | none | none |
| **C** | ≥2 instances, one owner, one host | host-local | claims + manifest signed |
| **F** | multiple owners, one organization | required | claims + peers |
| **X** | multiple organizations | — | refused (`crossOrgUnsupported`) |

v1 non-goals: fleet-wide `pass`; distributed fixpoint, consensus or global clock; WFS, congruence, intervals, soft rules, `<=>`, `forall`, `exists`, disjunctive heads; IDB negation; Java/Graal engine; custom wire framing; gossip or multi-writer store; epochs, revocation or ceremony; SUMO upper ontology in the core; cross-engine byte identity; canonical proof selection.

### 0.4 What got simpler, and why nothing is lost

| K | Simplification | Capability preserved |
|---|---|---|
| **K1** | **One NixOS lift**, in Nix. The Go binary consumes claims. `sumo lift nixos` runs the Nix expression and validates the claim. | Lifting still happens, deterministically and with the same provenance. `T1-L` is defined for a future second lift and is **not** a v1 gate; determinism is tested directly (`lift-stable`, §13.2). |
| **K2** | **One `proofs[]` array** replaces `proof` + `proofs`. A ground goal has exactly one element. | Every verdict still carries its proofs; bundles already used `proofs[]`. |
| **K3** | **One `refuted` certificate node** replaces per-instance `refute` nodes and the implicit root. Its `items` are the survivor witnesses. | The checker still verifies every instance: it recomputes the inventory and the join and compares both sets. Stronger, because the root is now explicit. |
| **K4** | **Two test partitions** (`core`, `oracle`) replace three. `full` and `nix-only` remain as tags. | All 27 Nix tests run; the 11 core ones have mirrored Go vector suites; 16 oracle tests stay on the frozen Nix engine. No test or feature is dropped. |
| **K5** | **One `explain` verb** with `--why-not`; `cicheck` becomes `check --pubkey`; `store export` is an alias of `bundle`. | Same four outputs and same CI check; aliases keep old scripts working. |
| **K6** | **`support.leaf` is dropped**; the decisive artifact is `proofs[0]` (or `coverage.id` for `pass`). | Readers still reach the decisive node; the field was redundant. |
| **K7** | **`absent` and `refute` are `full`-profile node kinds**, not v1 kinds. | v1 has no IDB-positive clear, so no v1 proof needs them; the `full` profile keeps them specified (§5.1). |
| **K8** | **One schema source**: JSON Schemas are normative; Markdown, vectors and Appendix A are generated. | Nothing is expressed only in prose; drift becomes a CI failure. |

### 0.5 Top five

1. Fragment + gate decomposition + join refutation (§3.3, §4.3, §4.4).
2. Single deterministic lift, manifest, `lift-stable` (§9.2, §13.2).
3. `believed`, ordered arrays, cache split (§1.7, §1.6, §7).
4. Freshness algebra and pinned skew (§1.9).
5. Two-tier door and deterministic timeless proofs (§9.4).

### 0.6 The three probes (before M0b)

| Probe | Question | Kill |
|---|---|---|
| `bench/probe refute` | On a real-host-shaped claim (10³ services, 10³ ports, 10² paths), report join candidates, survivors per subject, **merged items**, **certificate bytes** and check time for the firewall policy | If `clear` is permanently `unknown`, the product is findings-only; retitle |
| `bench/probe lift` | Re-lift the same pinned config twice: identical claim id and manifest id? | If not, the lift contract is wrong; fix before any gate work |
| `bench/probe door` | Pure-Nix eval gate overhead on the 395-fact postgres config; does `mkChecked` throw with a re-checkable proof? | If the door cannot refuse eval within budget, the headline falls back to CI |

Probes are synthetic (no VM, no network), live in `./bench/probe`, and are measured. Measurements set the budgets in §2.3.

### 0.7 Invariants

| Id | Invariant | Test |
|---|---|---|
| **V1** | Never a false `pass`. | coverage suite |
| **V2** | Never a false `clear`: every absence is a verified refutation over a complete, fresh, artifact/sealed inventory. | refutation suite |
| **V3** | Every `proved` verdict carries a proof re-checkable offline from a bundle; `believed`/`assumed` are labelled and never claim `pass`. | bundle suite |
| **V4** | Same engine, same inputs, same pins, same bytes, twice. | hash vectors |
| **V5** | Every gap is an explicit `unknown`/`unsupported` with a code. | reason-code suite |
| **V6** | Actuation is local and verified by the target. | control suite |
| **V7** | Knowledge is relative to a pin and an age as of `evaluatedAt`. | feed suite |
| **V8** | No distributed fixpoint, consensus or global clock. | federation suite |
| **V9** | A policy that matches zero facts is flagged, never silently `clear`. | vacuity suite |
| **V10** | Lift is deterministic: same source, same pins ⇒ same claim and manifest ids. | `lift-stable` |

---

# Part I — Specification (normative)

## 1. Model

### 1.1 Terms and builtin results

```
Term := ["sym", s] | ["str", s] | ["num", n] | ["var", v]
      | ["form", head, arg...] | ["set", term...]

Result := {"ok": Term} | {"err": Code}
```

- `num` is a signed 64-bit integer `[-2^63, 2^63-1]`; there is no float.
- `set` is sorted and deduped by canonical bytes of its elements.
- `form` is opaque, canonical and hashed; it appears only in ground input facts, never in a deduced head.
- `Result` is **not** a term: builtin results are wrapped (§3.4).

### 1.2 Facts and FactMeta

| Field | Type | Rule |
|---|---|---|
| `source` | `declared \| observed \| fixture` | immutable; derived facts appear only as proof node heads and carry no `source` |
| `lens` | string | producing lens |
| `provenance` | string | option path, JSON pointer, or `file:line` |
| `scope` | string \| null | required in `federate` |
| `family` | string \| null | required for NAF, `count`, coverage |
| `sensorGrade` | `artifact \| sealed \| scan \| sampled \| null` | required for `observed`; `artifact` for `declared` |
| `window` | `{start,end}` \| null | required for `observed`; inclusive epoch seconds |
| `observedAt` | int | `0` for declarations and fixtures; a sensor timestamp for observations, never `currentTime` |
| `ttl` | int | seconds; `0` for declarations and fixtures |
| `versionToken` | string \| null | sealed snapshot id |
| `contentHash` | string | defined in §2.2 |

Three names, never one ambiguous "grade": `FactMeta.sensorGrade`, `Verdict.support.grade` (`proved | believed | assumed`), and a policy `requireGrade` (`{kind:"sensor"|"support", value}`). `requireGrade` is enforced where a fact licenses **absence**: a `naf`/`completeFor` basis below the required grade is blocked (`gradeInsufficient`); it never changes a positive finding.

Declared facts: `source = declared`, `sensorGrade = artifact`, `window = null`, `observedAt = 0`, `ttl = 0`, `versionToken = null`. Observed facts: `sensorGrade`, `window`, `observedAt > 0`, `ttl > 0`, `versionToken` when sealed.

### 1.3 Claim and manifest

```json
{"v":"sumo-claim/1","id":"sha256:...","scope":"host:web-1",
 "facts":[...],
 "source":{"lens":"nixos","artifact":"sha256:...","flakeLock":"sha256:...",
           "nixVersion":"2.24.9","modules":["sha256:..."]},
 "completeFor":[{"family":"declaredService"},{"family":"declaredFirewall"}],
 "snapshot":null,
 "clock":{"intakeAt":1765000000,"senderTimestamp":1765000000},
 "issuedAt":1765000000,"ttl":0,"sig":null}
```

```json
{"v":"sumo-manifest/1","id":"sha256:...","artifact":"sha256:...",
 "chunks":[{"claim":"sha256:...","families":["declaredService"],"facts":412},
           {"claim":"sha256:...","families":["declaredFirewall"],"facts":9}],
 "families":["declaredService","declaredFirewall"],"sig":null}
```

- `facts` is sorted by `contentHash` and deduped (the hash covers the fact, so equal hashes mean equal facts); `completeFor` is sorted by family; `chunks` is sorted by claim id; `completeFor` lists **families** and is claim metadata, never a relation.
- `manifest.id` is defined in §2.2.
- Absence of family `F` means absent from **every** manifest chunk owning `F` at that artifact. The checker requires the bundle's claims to be exactly the manifest's chunks (`manifestMismatch`), each chunk's fact count to match, and the union of chunk `families` to equal the union of the claims' `completeFor`. A dropped chunk is therefore detectable (D7).
- A **chunk** over 10,000 facts or 1 MiB ⇒ `resourceLimitExceeded`; a family may span chunks, and a truncated chunk never claims completeness.
- Mode C signs the manifest with the lift key. Mode S trusts the local lift; V2 therefore holds **relative to the local manifest**, and mode C is what makes it hold against the lift key.

### 1.4 Proof

```json
{"v":"sumo-proof/1","id":"sha256:...","status":"violation",
 "goal":{"pred":"violation","args":[["sym","services.postgresql"],["sym","NoFirewallAllowance"]]},
 "context":{"profile":"gate","semanticsVersion":"sumo-sem/1",
   "claims":["sha256:..."],"manifest":"sha256:...","policies":["sha256:..."],
   "limits":{ ... },
   "evaluatedAt":0,"clock":{"maxSkew":300},
   "engine":{"name":"sumo","version":"0.1.0"}},
 "nodes":[...],"root":"sha256:..."}
```

Each claim pins the evaluation closure in `source`; the proof cites claim ids, and all cited claims must agree on `source` (`pinMismatch`). `goal` is a goal pattern (§1.6); a ground goal has no `var`. `status ∈ violation|clear|unknown`; `pass` is added by the verdict, not the proof. `limits` is the snapshot in force; defaults and units are §2.3. Pins are mandatory: profile, semantics version, claim ids, manifest id, policy ids, evaluation closure, limits, `evaluatedAt`, clock policy, engine id. Unresolved pins ⇒ `pinMismatch`.

### 1.5 Proof nodes

v1 kinds:

| Kind | Payload | Meaning |
|---|---|---|
| `axiom` | `fact` (full meta) | EDB fact; self-contained |
| `rule` | `rule`, `fact`, `premises[]`, `bindings` | derivation instance |
| `builtin` | `builtin`, `args`, `result`, `witness[]` | `result = {"ok":…}|{"err":…}` |
| `naf` | `atom`, `family`, `claims[]`, `basis` | a **successful** negative premise |
| `present` | `atom`, `claims[]` | a **failed** negative premise: the atom exists |
| `refuted` | `goal`, `guard`, `basis`, `subjects[]`, `items[]` | the **clear certificate** |
| `blocked` | `goal`, `rule`, `reason`, `missing` | an undecidable instance; `rule` is `null` when the whole goal is blocked |

```json
{"id":"sha256:...","kind":"refuted",
 "goal":{"pred":"violation","args":[["sym","services.postgresql"],["sym","NoFirewallAllowance"]]},
 "guard":"declaredService",
 "basis":{"claims":["sha256:CLAIM"],"family":"declaredService","sensorGrade":"artifact","versionToken":null,"ageAtEval":0},
 "subjects":[["sym","services.postgresql"]],
 "items":[{"rule":"sha256:...","bindings":{"svc":["sym","services.postgresql"],"...":"..."},"child":"sha256:..."}]}
```

- A `goal` is a **goal pattern**: its arguments may contain `var`; a ground goal contains none, and a `violation` finding is an instance of the pattern.
- `refuted` is the root of a `clear` proof (K3). `subjects` is the complete guard inventory; `items` are the survivors, sorted by `(rule, canonical bindings)`; every `child` is a `present` or a false `builtin` node.
- `naf` and `present` are duals: a successful negative premise vs a failed one.
- `absent` and `refute` are `full`-profile kinds (positive IDB refutation); v1 never emits them (K7).
- Node ids are domain-separated hashes; proofs are self-contained.

### 1.6 Verdict

```json
{"v":"sumo-verdict/1","id":"sha256:...","status":"violation",
 "goal":{...},
 "findings":[{"id":"sha256:...","policy":"NoFirewallAllowance",
   "subject":["sym","services.postgresql"],"fact":{...},"status":"current"}],
 "coverage":null,
 "relativeTo":{"feed":null,"evaluatedAt":0},
 "support":{"grade":"proved","freshness":"fresh"},
 "reasons":[],"proofs":["sha256:..."],
 "repairs":[...],"evidenceRepairs":[...]}
```

- `findings` are ordered by id; `repairs` by rank (new findings, diff size, edits, policy, path) then id; `claims`, `reasons`, `discharges`, `completeFor`, manifest chunks and `set` terms are sorted sets.
- `proofs[]` is empty for `unknown`/`unsupported`; one element for a ground goal; one per finding for an open goal; one certificate per policy for `clear`/`pass` (K2). A gate bundle may carry several proofs, one goal each.
- `support.grade` ∈ `proved` (the proof re-checks), `believed` (the proof was absent), `assumed` (unsigned local fixture, Mode S only).
- `support` may be `null` for `unknown`/`unsupported`; otherwise `support.freshness` is the minimum band over cited `naf` bases and `refuted.basis`, as of `evaluatedAt` (`present` has no basis: its atom is present in the claim).
- `evidenceRepairs[]` is machine-readable (§6.4).

### 1.7 Statuses and intake grades

| Status | Meaning | Exit |
|---|---|---|
| `violation` | a finding was derived (current or historical) | `1` |
| `clear` | no finding; every absence verified; **not compliance** | `0` |
| `pass` | `clear` + bounded cell + exact coverage + fresh feeds (conditions: §10) | `0` |
| `unknown` | a premise is missing, stale, blocked or over budget | `2` |
| `unsupported` | form, profile, pin or dialect not supported | `2` |

Lattice: `unsupported ⊑ unknown ⊑ pass` for compliance; `clear` and `violation` are findings-level. Mixed-scope join: any finding ⇒ `violation`; else any unknown/unsupported ⇒ `unknown`; else one bounded cell with exact coverage ⇒ `pass`; else `clear` (a fleet answer is `unknown(fleetScopeNotBounded)`).

Support: `assumed ⊏ believed ⊏ proved`; freshness: `expired ⊏ stale ⊏ fresh`.

**Intake (C1):** a proof that fails verification is **rejected** (`proofInvalid`), never downgraded. `believed` means no proof was received (a signed claim only). `assumed` is an unsigned local fixture, Mode S only.

### 1.8 Reason codes and CLI errors

A verdict code not in this table is non-conformant.

| Group | Codes |
|---|---|
| Input | `schemaInvalid`, `nonCanonicalInput`, `duplicateKey`, `integerOutOfRange`, `invalidUtf8`, `unsupportedForm`, `unsupportedRegex`, `unsupportedVersionScheme`, `unstratifiable`, `resourceLimitExceeded`, `cycleDetected` |
| Well-formedness | `arityMismatch`, `rangeRestrictionViolated`, `functionalInHead`, `nafOverIdb` |
| Policy | `policyConflict`, `relaxationInvalid`, `inconsistentPolicy`, `clearNotEligible` |
| Proof | `proofInvalid`, `hashMismatch`, `ruleMissing`, `bindingMismatch`, `premiseMissing`, `blockedNodeInvalid`, `refutationIncomplete`, `statusMismatch`, `builtinError`, `pinMismatch`, `manifestMismatch` |
| Evidence | `observationNotSealed`, `sensorGradeInsufficient`, `gradeInsufficient`, `staleEvidence`, `expiredEvidence`, `clockAnomaly`, `familyIncomplete` |
| Coverage | `coverageNotDischarged`, `domainNotEnumerable`, `fleetScopeNotBounded`, `cellTooLarge`, `familyNotAttested`, `ownerNotExclusive` |
| Knowledge | `staleKnowledge`, `feedPinMissing`, `feedUntrusted`, `absoluteClaim` |
| Federation | `signatureInvalid`, `peerUnauthorized`, `scopeNotOwned`, `scopeOverlap`, `conflictUnresolved`, `scopeUnavailable`, `quotaExceeded`, `versionIncompatible` |
| Control | `preconditionDrift`, `applyAmbiguous`, `rollbackUnsupported`, `packWindowDivergent` |
| System | `profileNotImplemented`, `crossOrgUnsupported`, `notImplemented`, `internalError`, `openGoalNotRefutable` |

`policyMatchedNothing` is a **warning**, never a status. CLI failures (exit `3`) are not verdict codes: `liftUnstable`, `ioError`, `usageError`.

### 1.9 Freshness

```
ageAtEval = 0                          if ttl = 0        # timeless
          = evaluatedAt − observedAt    otherwise         # intakeAt cancels
skew      = intakeAt − senderTimestamp                   # intake check only
```

```
band(age, ttl) = fresh    if ttl = 0
               = fresh    if age ≤ ttl
               = stale    if ttl < age ≤ 2·ttl
               = expired  if age > 2·ttl
freshness = band(ageAtEval, ttl)
```

- `evaluatedAt ≥ 0`; `0` is the canonical timeless value for substitutable proofs.
- **Timeless is declared-only.** A claim with any `ttl > 0` fact requires `evaluatedAt > 0` and `evaluatedAt ≥ observedAt`; otherwise `pinMismatch` (no negative age).
- `|skew| > maxSkew` ⇒ `REFUSE(clockAnomaly)` at intake; the pinned `intakeAt`/`senderTimestamp` make the decision auditable. A clock problem never weakens a verdict later.
- `ttl = 0` ⇒ `ageAtEval = 0` ⇒ `fresh`; no band parameters beyond `ttl`.

| Family freshness as of `evaluatedAt` | Finding? | Status |
|---|---|---|
| fresh | yes | `violation` (`current`) |
| stale / expired | yes | `violation` (`historical`) |
| fresh | no | `clear` |
| stale | no | `unknown(staleEvidence)` |
| expired | no | `unknown(expiredEvidence)` |
| clock anomaly | any | intake refusal |

### 1.10 Scopes and families

```
scope := kind ":" name ("/" kind ":" name)*
kind  := fleet | cell | host | unit | pod | ns | registry | repo
```

`family(pred)` defaults to `pred`; a pack may map predicates to families. In `federate`, one owner per `(scope, family)`; overlap ⇒ `scopeOverlap`. `scan`/`sampled` families never license absence.

---

## 2. Canonical bytes, identity, budgets

### 2.1 Canonical JSON

1. UTF-8, no insignificant whitespace (`:` `,` only).
2. Object keys are ASCII `[A-Za-z0-9_.:-]+`, sorted by byte order; code-point, UTF-8 and UTF-16 order coincide by construction.
3. Duplicate keys are rejected (Go token decoder + `UseNumber`; Python `object_pairs_hook`).
4. Integers only, `[-2^63, 2^63-1]`; no floats, exponents, leading zeros, `+` or `-0`.
5. Strings escape exactly `\"`, `\\`, `\n`, `\t`, and `\u00XX` (lowercase) for other code points `< 0x20`; raw UTF-8 elsewhere; no NFC/NFD; invalid UTF-8 and lone surrogates rejected.
6. Array order is preserved, except set-like arrays: `completeFor`, `claims`, `facts` (by `contentHash`), `reasons`, `discharges`, `set`, `subjects`, manifest `chunks`/`families`. `findings`/`repairs` are ordered arrays with their own semantic order (K2/D10); `items` is sorted by `(rule, canonical bindings)`; `premises` keeps positional order.

Canonical acceptance is exactly `canonical(parse(bytes)) == bytes`.

### 2.2 Hashes

```
hash(kind, bytes) = "sha256:" + hex(sha256(kind + "/1\n" + bytes))
factHash   = hash("sumo-fact",    canonical(fact without meta.contentHash))
nodeId     = hash("sumo-node",    canonical(node without id))
claimId    = hash("sumo-claim",   canonical(claim without id and sig))
manifestId = hash("sumo-manifest",canonical(manifest without id and sig))
proofId    = hash("sumo-proof",   canonical(proof without id))
verdictId  = hash("sumo-verdict", canonical(verdict without id))
ruleId     = hash("sumo-rule",    canonical(normalized rule without id))
policyPin  = hash("sumo-policy",  canonical(sorted rules by ruleId))
bundleId   = hash("sumo-bundle",  canonical(bundle without id and sig))
findingId  = hash("sumo-finding", canonical(finding without id and status))
patchId    = hash("sumo-patch",   canonical(patch without id and status))
coverageId = hash("sumo-coverage",canonical(report without id))
```

Policy identity hashes parsed, normalized rules, never KIF bytes; variable names normalize by first occurrence after literals are sorted, so whitespace, comments and source order cannot change identity.

### 2.3 Budgets (logical, not wall-clock)

| Budget | Default | On exceed |
|---|---|---|
| facts per claim chunk | 10,000 | `resourceLimitExceeded` |
| claim bytes | 1 MiB | `resourceLimitExceeded` |
| materialized atoms | 2,000,000 | `resourceLimitExceeded` |
| refutation candidates (join tuples) | 200,000 | `resourceLimitExceeded` |
| refutation survivors, per subject | 10,000 | `resourceLimitExceeded` |
| cell subjects (`maxSubjects`) | 10,000 | `cellTooLarge` |
| proof nodes / proof bytes | 50,000 / 4 MiB | `resourceLimitExceeded` |
| bundle bytes | 8 MiB | `resourceLimitExceeded` |
| regex pattern / input | 1 KiB / 1 KiB | `blocked` |

Unification steps are not a budget: semi-naive evaluation with hash indexes is mandatory, and T1 compares answers, not steps.

---

## 3. Language

### 3.1 Grammar

```
document   = *form
form       = "(" (rule | atom) ")"
rule       = "=>" body head
body       = atom | "(" "and" 1*literal ")"
literal    = atom | "(" "not" atom ")"
head       = atom
atom       = pred 1*term
term       = variable | symbol | string | number | "[" 1*term "]"
```

`or` expands to rules; nested connectives, `<=>`, `forall`, `exists`, and `not` of a connective are rejected (`unsupportedForm`). `violation/2` is the finding relation; `inconsistent/1` is the consistency relation; `policyViolation/2` is a compatibility alias.

### 3.2 Normalization

1. Flatten `and`; expand `or` to rules; reject nested connectives.
2. Sort literals by `(kind, predicate, arity, canonical bytes of the literal after alpha-normalizing its own variables)`. Dedupe only **raw-equal** literals; if two distinct literals tie under the key, refuse the rule set (`unsupportedForm`) — never drop a distinct literal. The key is alpha-invariant, so source variable names cannot change the order.
3. Normalize body variables by first occurrence in the sorted body.
4. Order builtins after the literal that binds their inputs; independent builtins keep sort order.

`ruleId` is stable under source reordering, whitespace and comments.

### 3.3 Well-formedness

| # | Rule | Code |
|---|---|---|
| 1 | one declared arity per relation | `arityMismatch` |
| 2 | single-atom heads | `schemaInvalid` |
| 3 | `not` applies to atoms only | `unsupportedForm` |
| 4 | every head variable occurs in a positive body literal | `rangeRestrictionViolated` |
| 5 | no `form` in a deduced head | `functionalInHead` |
| 6 | no `var` in a ground fact | `schemaInvalid` |
| 7 | every rule set is stratifiable (§4.1) | `unstratifiable` |
| 8 | no rule head predicate is negated (EDB-NAF) | `nafOverIdb` |
| 9 | a builtin-output variable appears only in builtin literals | `rangeRestrictionViolated` |
| 10 | reserved relations have their declared arity | `schemaInvalid` |
| 11 | clear-eligible: every literal of every rule reachable from the finding head is EDB or a builtin over EDB | `clearNotEligible` |
| 12 | every clear-eligible rule contains the **same guard**: a positive EDB atom binding the head's subject argument | `domainNotEnumerable` |

An IDB-positive policy still produces findings; only its absence answer is `unknown(clearNotEligible)`. The lift materializes `subclass`/`subrelation` closure into EDB facts (`Service(x)` for subclasses) and emits `disjoint` as the sole consistency rule; no other taxonomy rule enters the PDG, so ordinary policies stay clear-eligible.

### 3.4 Builtins (12, closed)

| Builtin | Arity | Semantics |
|---|---|---|
| `versionCompare(a,b,ord)` | 3 | semver-2.0.0 order; `ord ∈ lt,eq,gt` |
| `versionInRange(v,r,bool)` | 3 | `[a,b] (a,b) [a,b) (a,b] ^x ~x x.y.* exact` |
| `stringMatch(s,re,bool)` | 3 | RE2 subset; unsupported constructs rejected at parse |
| `arith(op,a,b,r)` | 4 | `+ − × ÷ mod`; `r = {"ok":num}\|{"err":"overflow"\|"divZero"}` |
| `count(F,n)` | 2 | `n = \|{f : family(f) = F, f in any manifest chunk}\|`; witness ids across chunks |
| `scopeContains(a,b,bool)` | 3 | scope prefix membership |
| `licensePolicyCheck(license,class,bool)` | 3 | true iff `licensePolicy/2` holds; witnesses carried |
| `greaterThan(a,b)`, `lessThan(a,b)` | 2 | num/num; `str`/`str` where **both** match semver ⇒ version order; otherwise code-point order; mixed kinds ⇒ `{"err":"type"}` |
| `notEqual(a,b)` | 2 | canonical term inequality |
| `subsetOf(A,B)`, `supersetOf(A,B)` | 2 | element comparison by canonical bytes |

`count` and `licensePolicyCheck` are **family-input** builtins: they add a PDG edge and require a strictly lower stratum (§4.1); their witness ids are re-verified by the checker. An error result makes the literal false and is recorded; a budget overrun blocks.

---

## 4. Semantics

### 4.1 Stratification

```
PDG: edge p → q for a rule head p and body literal q
     (family-input builtin edges included; taxonomy is lift-materialized, not a rule)
neg := q under "not", or q a family input to count/licensePolicyCheck
SCC := tarjan(PDG); level is computed on the condensation DAG, so positive
       cycles terminate
if an SCC contains an internal neg edge: refuse(unstratifiable)
level(S) := 0 if S has no outgoing edge
          := max over S → T of level(T) + (1 if neg else 0)
level(p) := level(SCC(p))
family inputs must be EDB families; an IDB family input is unstratifiable
```

Under rule 8, every neg edge targets an EDB predicate with no outgoing rule edges, so every level-1 head is legal. Aggregates require `level(family) < level(p)`.

### 4.2 Fixpoint

```
U := constants in the pinned claims ∪ constants in the rules
M := ∅ ; B := ∅
repeat
  Δ := ∅
  for each rule instance (r, θ):
    positive premise: rθ ∈ M, else fail
    builtin: evaluate; false/err ⇒ fail; blocked ⇒ B += (r,θ,missing)
    negative premise "not q(t)":
      if q(t) ∈ M: fail (the EDB atom is present; witness: present)
      elif complete(q, family(q)) && fresh: premise holds
      else: B += (r,θ,family)
    all premises hold ⇒ Δ += headθ
  M += Δ
until Δ = ∅ or a budget is exceeded
```

`complete(q,F)`: a claim whose `completeFor` contains `F`, pinned artifact/snapshot, `sensorGrade ∈ {artifact, sealed}`, fresh as of `evaluatedAt`, exclusive owner in `federate`. All chunks are consulted.

### 4.3 `gate` decomposition

`gate` is the product command; it can return `clear` because it decomposes an open policy into ground goals over an inventory.

```
gate(config, policySet):
  claim, manifest := lift(config)
  M := derive(claim, policySet)
  if M has a violation:                                   # absence is not evaluated
     return {verdicts: violationVerdicts(M), exit: 1}
  if policySet = []: warn(policyMatchedNothing)
  verdicts := []
  for each policy P:
     if P is not clear-eligible:
         verdicts += unknown(clearNotEligible); continue
     G := guard(P)                                         # rule 12
     if not completeAndFresh(G, claim, manifest):
         verdicts += unknown(domainNotEnumerable); continue
     subjects := inventory(G, claim)                       # finite, from the claim
     if subjects = []: warn(policyMatchedNothing)
     cert := {kind:"refuted", goal:P.goal, guard:G, basis:familyBasis(G),
              subjects:subjects, items:[]}
     blocked := null
     for s in subjects:
         f := refuteOne(P, s, claim)                       # §4.4, per-subject fragment
         if f is blocked: blocked := f.reason; break
         if f is violation: verdicts += unknown(internalError); cert := null; break  # derive missed it
         cert.items += f.items
     if cert is null: continue
     if blocked != null: verdicts += unknown(blocked); continue
     cert.items := sorted(cert.items)
     verdicts += clear(cert)
  return {verdicts: verdicts, exit: 1 if any violation else 2 if any unknown or unsupported else 0}
```

- `gate` yields **one verdict per policy**; `--json` emits `{verdicts:[...], exit}`. A violation verdict short-circuits absence: the other policies are not cleared. Exit is `1` on any violation, else `2` on any unknown, else `0`.
- `clear` requires an enumerable, complete, fresh subject inventory — a lightweight precondition on the guard family, not the `pass` calculus, which remains stronger.
- `gate --strict` promotes `policyMatchedNothing` to `unknown`; CI fails on exit `2` (§8).
- `ask` without an inventory returns `violation` with `proofs[]`, or `unknown(openGoalNotRefutable)`. It never returns `clear`.

### 4.4 Join-driven refutation

```
refuteOne(P, s, claim):
  J := {θ | θ grounds P's head with subject s}
  for each positive literal l of P in deterministic order:   # EDB only (rule 11)
      J := J ⋈ l over shared variables, restricted to claim facts
      if |J| > refutationCandidates: return blocked(resourceLimitExceeded)
      if J = ∅: return refutedFragment(subjects=[s], items=[])
  if |J| > refutationSurvivors: return blocked(resourceLimitExceeded)
  items := []
  for each θ in J (deterministic order):
      evaluate negative and builtin premises
      if a premise is blocked: return blocked(reason)          # stale/incomplete family or budget
      if all hold: return violation(θ)                        # the goal is in M
      items += {rule, θ, child = present | builtin-false}
  return refutedFragment(subjects=[s], items)
```

- `refuteOne` returns a per-subject fragment (`subjects:[s]`, `items`); `gate` merges fragments into one `refuted` certificate with the complete inventory, sorted. `items` are the survivors that fail a negative or builtin premise; a survivor that satisfies every premise derives the goal and invalidates the `clear`. Instances failing a positive premise need no node: the checker's join recomputes them, and compares its survivor set to the item set.
- Join order is pinned: literals sorted by `(family, predicate, arity, canonical bytes after alpha-normalizing the literal's own variables)`; hash joins on bound variables. T2 depends on it.
- The checker computes **joins**, never a fixpoint.
- KIF certificates are the surface rendering of the same proof DAG; the JSON bundle is normative. `proof-check.nix` re-checks the rendering at eval time; the Python checker re-checks the bundle.
- `U^k` is withdrawn; the budget unit is **survivors**, with candidates a larger guard.

### 4.5 Resolution

| Goal | Outcome | Status |
|---|---|---|
| ground, derived | goal ∈ M | `violation` |
| ground, refuted | inventory complete; all survivors refuted | `clear` |
| ground, blocked | missing/stale/incomplete/budget | `unknown` |
| open, finding | `proofs[]` | `violation` |
| open, no finding | — | `unknown(openGoalNotRefutable)` |
| any, not clear-eligible | — | `unknown(clearNotEligible)` |

A derived `inconsistent/1` atom (from a `disjoint` declaration) returns `unknown(inconsistentPolicy)`, scoped to the affected policies. `blocked` is not WFS: WFS is a `full` profile, `blocked` is a refusal to answer.

---

## 5. Proofs, checker, bundles

### 5.1 Any valid proof

The engine emits one valid DAG; no canonical proof is selected. `proofId` hashes the DAG. The `full` profile extends the node registry with `absent` and `refute` (K7); v1 proofs never use them.

### 5.2 Checker (normative)

`checker/sumo_check.py`: Python stdlib only (the ed25519 verifier is vendored, since the stdlib has none), no engine imports, no subprocess, no network. It verifies joins, never a fixpoint.

```
check(bundle):
 1 canonical(bytes) == bytes                        else nonCanonicalInput
 2 bundle.id, every proof.id                        else hashMismatch
 3 node ids: duplicate within a proof is invalid; the same id in two
   proofs must have identical bytes                        else proofInvalid
 4 topo order; cycle                                else cycleDetected
 5 claims == manifest.chunks; context equality; coverage and feeds
   resolve                                           else manifestMismatch/pinMismatch
 6 per node:
     axiom   : fact in claim; recompute factHash
     rule    : rule in pinned policy; bindings ground it;
               premises resolve; recompute head
     builtin : re-execute under budget; verify witnesses; compare
     naf     : every cited claim's completeFor contains the family;
               same artifact/versionToken; grade artifact/sealed;
               band fresh as of evaluatedAt; atom absent from every owner
     present : the atom is in the cited claim
     refuted : goal pattern; subjects ground the guard; verify basis
               (guard family complete, fresh,
               artifact/sealed); recompute inventory(guard) = subjects;
               per subject recompute the join survivors; every survivor is
               an item with a verified failing child; every item is a survivor;
               a survivor that satisfies every premise proves the goal in M,
               which invalidates this `clear`
     blocked : the named family is genuinely missing/stale/unsupported
 7 status: violation if a proof derives its goal and every root fact is an
   instance of the goal pattern; clear if every proof is a valid refuted and
   any present coverage report has its conditions discharged; pass if clear
   and every coverage report is exact. Recompute each report's fraction and
   family statuses from claims; mismatch ⇒ coverageNotDischarged. unknown if
   blocked; unsupported per code
 8 bundle: signature (Mode C); signed bytes equal the canonical id
 9 budgets and rlimits                              else resourceLimitExceeded
```

- A failed proof is rejected, never `believed` (C1).
- The tamper suite covers naive, re-hashed, dropped chunk, dropped claim, present/false-builtin swap, a full-only kind in v1, and survivor drop.

### 5.3 Bundle

```json
{"v":"sumo-bundle/1","id":"sha256:...","semanticsVersion":"sumo-sem/1",
 "proofs":[{...}],
 "claims":[{...}],"manifest":{...},
 "policies":[{"id":"sha256:...","rules":[...]}],
 "context":{...},"coverage":[{...}],"feeds":[{"id":"...","pin":"sha256:...","feedTimestamp":0,"maxAge":0}],
 "peers":[{"peer":"peer:...","key":"ed25519:...","scopes":["host:web-1"]}],
 "checker":{"name":"sumo-check","version":"0.1.0","release":"sha256:..."},
 "sig":null}
```

- One `proofs[]` with embedded nodes; identical node ids in different proofs must have identical bytes. `coverage[]` holds one report per policy; `feeds[]` pins every feed the gate read; `peers[]` is the key/scope snapshot that makes Mode F ownership checkable offline. No `proof`/`proofs` drift (C6/K2).
- `context` equals every proof's context field-by-field.
- Hash over uncompressed canonical bytes; `sig` is ed25519 over the canonical id; bundle ≤ 8 MiB.
- `checker.release` pins the checker code hash; releases are archived (§18).
- A bundle is a **gate bundle**: each proof names its goal/policy, `coverage[]` covers the policies, and `check` verifies all proofs, all coverage reports and the gate exit. `sumo verify --against prior.bundle` reports new/discharged findings and coverage deltas.

### 5.4 `T1`, `T2`, and lift determinism

- `T1`: same status and same findings set on **shared pinned claims**, both proofs valid.
- `T2`: same engine, same inputs, same pins ⇒ same bytes, twice.
- **Lift determinism** replaces `T1-L` in v1 (K1): one lift per platform, re-lifted twice ⇒ same claim id and manifest id (`lift-stable`).
- `T1-L` (future, only if a second lift appears): the two lifts of the same platform produce identical claim ids and manifest ids. It is not a v1 gate.

---

## 6. Policies, repairs, packs

### 6.1 Policy

```lisp
(policy NoFirewallAllowance
  (finding violation)
  (rule
    (=> (and (declaredService ?svc ?svcPath)
             (declaredRunning ?svc ?svcPath)
             (portDeclared ?svc ?port ?portPath)
             (firewallTcpOption ?fwPath)
             (not (firewallTcpAllowed ?port ?fwPath)))
        (violation ?svc NoFirewallAllowance)))
  (repair (appendOption ?fwPath ?port)))
```

- The guard is `declaredService` (rule 12): the subject inventory.
- Every repair variable is bound by a positive literal; an unbound repair variable is `relaxationInvalid` at admission.
- A policy without a repair is legitimate: `plan` returns `noEdit(reason)`, where the reason is free text, not a reason code.
- Templates + fixture configs + `sumo policy test`; a parameter change yields a new `ruleId`.

### 6.2 Findings and repairs

- `findingId` is defined in §2.2; repairs cite it.
- Findings are monotone: stale evidence makes a finding `historical`, never absent.
- Repairs: `setOption`, `appendOption`, `setImage`. A repair is `verified` only after a **full-policy re-gate** discharges the target, adds no new finding, and adds no new `unknown` the target did not already have; otherwise `proposed`.

Patch (the `edit` output and the `apply` input):

```json
{"v":"sumo-patch/1","id":"sha256:...","target":"host:web-1",
 "option":"networking.firewall.allowedTCPPorts","op":"append",
 "value":["num",5432],"expectedHash":"sha256:...","discharges":["sha256:FIND"],
 "status":"verified"}
```

`op` is `append`, `set`, or `image` (OCI). `edit` renders the patch in native syntax; `apply` verifies `expectedHash` (the evaluation closure) before the effect. The patch is the only actuation input. A **repair** is a patch plus `edits` and `rank`; `Verdict.repairs[]` holds repairs, so no field is defined twice.

- Rank: (new findings, re-lift diff size, edits, policy order, path), then id. `discharges[]` may name several findings.

### 6.3 Packs, relaxation, feeds

- A pack is a content-addressed policy/declaration/feed set; duplicate `policyPin` with a different body ⇒ `policyConflict`; constraints are conjunctive; values compose by most-restrictive-wins; no cross-pack override in v1; packs are untrusted input with size/depth limits.
- `(relax P R author reason expiry)` yields `P@R` and a new `policyPin`; the verdict displays the relaxation. Mode S has no keys: an unsigned opt-down is recorded with `signed:false` and can produce `clear`, never `pass`. Mode C/F require a signature. A relaxation with an expiry forces a non-timeless gate (`evaluatedAt > 0`) and joins `verdictKey`; at the boundary the cached verdict is invalidated and the suppressed finding returns.
- `(feed id (pin …) (feedTimestamp …) (maxAge …))`: `feedAge = evaluatedAt − feedTimestamp`; `feedAge > maxAge` ⇒ `staleKnowledge` (compliance `unknown`, findings valid). A `pass` that depends on a feed needs a signed opt-down. `relativeTo.feed = {pin,age}` when a feed is used, else `null`; an absolute claim is `absoluteClaim`.
- `inconsistentPolicy` is scoped to the affected policies, never the whole set.

### 6.4 Vacuity, `why-not`, evidence repairs

- `policyMatchedNothing` is a warning; `--strict` promotes it. Static vacuity (no adapter produces the family) is a `lint` error; runtime emptiness is a warning.
- `sumo explain --why-not GOAL` renders the `refuted`/`blocked` instances and the guard inventory.
- `evidenceRepairs[]` is machine-readable; `action` is one of `observe`, `lift`, `feed`, `narrow`, `budget`:

```json
{"code":"observationNotSealed","action":"observe","args":{"seal":true},"why":"run with privilege or attest a snapshot"}
```

| Code | Evidence repair |
|---|---|
| `observationNotSealed`, `sensorGradeInsufficient` | observe with privilege / attest a snapshot |
| `staleEvidence`, `expiredEvidence` | re-lift the source; re-observe |
| `feedPinMissing`, `feedUntrusted` | pin / authorize the feed |
| `familyIncomplete`, `domainNotEnumerable` | lift the family, or narrow the cell |
| `resourceLimitExceeded` | narrow the cell / raise the logical budget |

---

## 7. Store and caches

```
.sumo/objects/<kind>/<sha256>.json    .sumo/index.jsonl
.sumo/refs.json                       .sumo/LOCK
```

- Write order: object temp → `fsync` → `rename` → `fsync(dir)`; index append → `fsync`; refs temp → rename. One writer (`flock`); a torn trailing index line is skipped; the index is rebuildable (`sumo store fsck`). Append-only, deduped by id.
- Index line: `{"kind":"proof","id":"sha256:...","at":0}`. A snapshot is `{ids,hashes}`; no manifest format and no gossip. `store export` is an alias of `bundle`.
- Caches are split (D9):

```
reasoningKey = hash(claim ids, manifest id, policyPin, profile, limits, semanticsVersion, engine)
verdictKey   = hash(reasoningKey, freshnessBands, relaxationExpiries)  # as of evaluatedAt
```

Timeless families (`ttl = 0`) have constant bands, so their verdicts cache forever; observed families re-check only their bands and reuse the reasoner result, re-stamping the proof context: `ageAtEval` changes the bytes, so a fresh timestamp is a new proof id, not a cached byte sequence. A tightened band re-emits `historical`; a stale `clear` is never served.

---

## 8. CLI

```
sumo lift nixos --config FILE [--verify] [--json]
sumo lift oci --image FILE [--json]
sumo ask GOAL [--claim FILE] [--policy FILE] [--profile P] [--cell C] [--evaluated-at T] [--json]
sumo check PROOF|BUNDLE [--claim FILE] [--policy FILE] [--pubkey KEY] [--json]
sumo bundle PROOF|VERDICT|GATE [-o FILE]
sumo verify BUNDLE --against PRIOR [--json]
sumo explain PROOF|BUNDLE|GOAL [--why-not] [--json]
sumo plan GOAL [--json]
sumo gate --config FILE --policy FILE [--strict] [--evaluated-at T] [--json]   # one verdict per policy; --json = {verdicts,exit}
sumo lint CONFIG [--json]
sumo policy new|test|show
sumo observe nixos [--seal] [--json]
sumo store add|list|show|fsck          # export = alias of bundle
sumo status [--json]
sumo version
```

- Exit `0` clear/pass, `1` violation, `2` unknown/unsupported, `3` error. CI must fail on 2.
- `check`: exit `0` valid, `2` invalid, `3` error. `verify`: `0` no delta, `1` delta reported, `3` error.
- `status --json` reports `{profiles, semanticsVersion, engine, checker, store, pins:{policy, corpus, feeds}}`.
- `lift nixos` shells to `nix eval` over `reasoner/lift-config.nix`; there is no Go re-implementation (K1).
- `wire serve|send` and `apply` are demand-gated (§14 appendix); their verbs are specified there, not in the v1 table.
- Migration: `guard`→`gate`, `repair`→`plan`→`apply`, `refresh`→`lift`/`observe`+`store add`, `pack`→`bundle`, `audit`→`bundle`+`check`, `caps`/`closure`/`whatif`/`drift`/`dashboard`→`status --json`/`explain --why-not`, `cicheck`→`check --pubkey`, `--facts`/`--rules`→`--claim`/`--policy`.

### 8.1 Numeric ports

Ports are `["num", 5432]`. The lift converts NixOS integers to `num`; `appendOption` renders `[ 80 5432 ]`; a string port in a core claim is `schemaInvalid`. The legacy Nix engine's stringification is a compatibility wrapper, not the claim.

---

## 9. Platforms

### 9.1 Adapter contract

| Verb | Signature | Effect |
|---|---|---|
| `describe` | `() → {name, version, profiles, families, sensors}` | pure |
| `lift` | `(source) → Claim × Manifest` | pure, deterministic |
| `observe` | `() → Claim` | effectful |
| `edit` | `(fact) → Patch` | pure, one edit |
| `rebuild` | `(patch) → Result` | effectful |

Levels L0–L3; an unsupported verb returns `unsupported(code)`. `gate`, `export` and `apply` are kernel/store/control, not platform verbs.

### 9.2 NixOS lift: one implementation, deterministic, manifest-bearing

- **For NixOS, the lift is Nix** (K1): `sumo lift nixos` evaluates `reasoner/lift-config.nix` and emits the claim and manifest JSON; the Go binary validates the schema and consumes it. The adapter contract still has `lift`; there is one implementation per platform, not two.
- **Purity.** `reasoner/lift-config.nix:39-45` stamps `now = currentTime` and `observedAt = now` for declared facts, and hashes `show fact` (`:40-41`), so every re-lift changes the id. Fix: declared facts use `observedAt = 0`, `ttl = 0`, `versionToken = null`, canonical `contentHash`; provenance is the option path; `confidence` is removed.
- **Manifest.** The lift emits `sumo-manifest/1`; Mode C signs it.
- **Clock pins.** A timeless (declared) claim pins `issuedAt = 0` and `clock = {intakeAt:0, senderTimestamp:0}`; an observed claim pins the sensor intake time instead. Pinning is normative, not discovered by `probe lift`.
- **Verification.** `sumo lift --verify` lifts twice and compares claim and manifest ids; failure is a CLI error (`liftUnstable`, exit 3), not a verdict.
- `describe` declares the produced families; the policy × adapter matrix is generated from it.

### 9.3 Observe: positive observations of negative states

`systemctl list-units --all` yields sealed **positive** facts `unitState(u,"inactive")`, so drift is `declaredRunning ∧ unitState inactive ⇒ violation`, with no NAF over observations and no `observationNotSealed` for the normal case. `ss` is used only for unexpected presence (rogue listeners). This is the cheapest reduction in the `unknown` rate.

### 9.4 The two-tier door

| Tier | Mechanism | Refuses | Status |
|---|---|---|---|
| **1. eval** | pure-Nix `reasoner/config-gate.nix` + `mkChecked` throw + `proof-check.nix` re-check | evaluation, for the **lint-level** policy slice (≈0.05 s on the 395-fact postgres config) | ships |
| **2. build/CI** | Go `sumo gate` → bundle → `system.checks` or `nix flake check` / CI | a check, not `system.build.toplevel` | ships |
| — | IFD refusal of the system derivation | — | not claimed |

- Headline: *a configuration that fails the lint-level policy slice cannot be evaluated — and the full-gate proof is a substitutable check artifact.*
- `config-gate.nix:22` queries `policyViolation` as an **open** goal and `:57` sets `pass` on zero results. Under this spec that is `clear` only with a complete guard inventory; otherwise `unknown(domainNotEnumerable)`. That is the soundness fix in the existing gate.
- Timeless gates pin `evaluatedAt = 0`, so the proof is a reproducible store path and can be shared through a binary cache; `evaluatedAt = now` would be non-deterministic and not substitutable.

### 9.5 Lens laws, export, domains

Source-byte locality, deterministic re-lift, full-policy regression check; canonical round-trip for terms only. `export` is unsigned and pin-only; the SDK signs; the platform never holds a peer key; a gate that reads the network fails its negative test. v1 domains: NixOS (L2), OCI (L0/L1). Later domains supply `describe`, `lift`, optional `observe`/`edit`/`rebuild`, and a conservative extension.

---

## 10. Coverage (`pass`)

```
closure(P):
  R := rules reachable from the finding head
  F := { family(q) | q a predicate in R, q not a builtin }
       ∪ { family input of count/licensePolicyCheck in R }
```

Discharge for cell `S` requires all seven:

| # | Condition | Code |
|---|---|---|
| 1 | every family in `closure(P)` is owned by a claim covering `S` | `coverageNotDischarged` |
| 2 | every owning scope attests the family in `completeFor` | `familyNotAttested` |
| 3 | `sensorGrade` is `artifact` or `sealed` | `sensorGradeInsufficient` |
| 4 | `inventoryFor(subjectClass)` is complete and enumerable | `domainNotEnumerable` |
| 5 | one owner per `(scope,family)`: `peers.json` in F, local by construction in S/C; key pinned | `ownerNotExclusive` |
| 6 | every claim fresh as of `evaluatedAt` | `staleEvidence` |
| 7 | feed pin present, `feedAge ≤ maxAge` | `staleKnowledge` |

CoverageReport:

```json
{"v":"sumo-coverage/1","id":"sha256:...","cell":"cell:prod-eu",
 "policy":"NoGPLInClosure",
 "fraction":{"num":57,"den":60},
 "families":[{"family":"declaredService","status":"covered","code":null},
             {"family":"listener","status":"missing","code":"coverageNotDischarged"}],
 "gaps":[{"family":"listener","code":"coverageNotDischarged"}]}
```

A family `status` is `covered` (a complete, fresh claim), `missing` (no claim), or `unsampled` (scan/sampled: cannot license absence). `pass` is constructed, never inferred: `status = pass` iff every `refuted` certificate is valid, `fraction.num == fraction.den`, every family is `covered`, `cell` is bounded, and the seven conditions above hold; `support.grade = proved`, `support.freshness` = the minimum band. Otherwise the status is `clear` (some family missing) or `unknown` (a condition fails, with its code).

- Conditions 1 and 2 are opposite directions: "someone covers `S`" vs "the owner attests the family".
- In **S/C** the local owner is exclusive by construction; `peers.json` is required only in **F**. Condition 7 is vacuous when no family in `closure(P)` is feed-derived, so a Mode S gate can `pass` without a feed.
- No epochs or revocation; ownership and keys replace them.
- `fraction = {num, den}` integers; exact `pass` iff `num == den`; `coverage.id` is hashed.
- `cell` is bounded by `maxSubjects` (`cellTooLarge`); a fleet query returns findings + fraction + `unknown(fleetScopeNotBounded)`, never a fleet `pass`.
- If discharge is intractable, keep **coverage reporting** even if the `pass` constructor dies: "80% covered, here is what is missing" survives the kill.

---

## 11. Federation (`federate`)

| Endpoint | Payload | Response |
|---|---|---|
| `POST /v1/hello` | `{instance, profiles, pins}` | `{accept, profiles, pins}` |
| `POST /v1/claim` | signed `Claim` (+ signed `Manifest` in Mode C) | `{accepted, grade, reasons}` |
| `POST /v1/ask` | `{goal, scope}` | `Verdict` + proofs, or `REFUSE` |
| `GET /v1/proof/{id}` | — | `Proof` |
| `GET /v1/claim/{id}` | — | `Claim` |

- Envelope `{v, id, kind, from, peer, scope, seq, hash, sig, body}`; `seq` is a per-`(scope,family)` high-water mark.
- HELLO must match `wire` and `semanticsVersion`; policy pins may differ per ASK.
- REFUSE maps to HTTP `429` quota, `409` conflict/seq, `403` authorization, `400` schema.
- Identity: claims and manifests are ed25519-signed; `instanceId`/`peerId` are key hashes; `peers.json` pins keys and scopes; no TOFU; no epochs or revocation in v1.
- Intake: canonical bytes → hash → signature → authorization → freshness → re-check. A valid proof is `proved`; an absent proof is `believed`; a failed proof is rejected. A partition is `unknown(scopeUnavailable)`.
- Residual risk: an authorized peer can sign a false `completeFor` and produce a false `clear`; V1 guards `pass`, V2 guards `clear`. Mitigation: `requireGrade {kind:"support", value:"proved"}` for high-stakes absence, plus corroboration. Stated, not fixed.
- Mode C is the real adopter: one owner, CI re-checks the developer's bundle.

---

## 12. Control (`control`)

```
sumo apply PATCH --dry-run
sumo apply PATCH
```

States `VERIFY → APPLY → POST_VERIFY → SETTLED`; failure `REFUSED | ABORTED | ROLLED_BACK | NEEDS_OPERATOR`.

- The metavisor tick `observe → freshness filter → derive → compare(declared, observed) → journal → publish` is M3 and works without actuation; the SDK owns the tick, platforms supply sensors.
- `expectedHash` covers the evaluation closure, not one file; mismatch ⇒ `preconditionDrift`.
- `patchId` is the idempotency key; re-delivery replays the recorded result.
- The journal is append-only before the effect. POST_VERIFY compares the declared re-lift claim id **and** the observed claim id with the prediction; divergence ⇒ rollback or `NEEDS_OPERATOR`.
- Crash at APPLY: re-lift and compare; non-idempotent ambiguity ⇒ `NEEDS_OPERATOR`, never success.
- `nixos-rebuild --rollback` does not undo activation side effects; unsupported platforms declare `rollbackUnsupported`.
- Control is demand-gated (§14 appendix); it adds no public noun.

---

## 13. Conformance

### 13.1 Test partition (27 tests: 11 core + 16 oracle; 4 infra)

| Partition | Count | Tests | Engine |
|---|---|---|---|
| **core** | 11 | `rules`, `unit/stratify`, `unit/builtins`, `unit/lift-config`, `unit/drift`, `unit/repair`, `unit/diag`, `unit/runtime-policy`, `unit/metavisor`, `unit/synthesize`, `unit/relax` | Nix oracle + a mirrored JSON vector suite run by Go |
| **oracle** | 16 | `full` tag (7): `unit/wfs`, `unit/congruence`, `unit/equivalents`, `unit/temporal`, `unit/soft-rules`, `unit/existentials`, `unit/disjunctive`; `nix-only` tag (9): `default`, `bags`, `decide`, `hf`, `org`, `pyai`, `ingest-smoke`, `ingest-report`, `proof-check` | frozen Nix engine |
| infra | 4 | `metavisor-smoke`, `cache-smoke`, `sumo-facts`, README check | both |

- §13.1 is the single source of test counts. M1 gate: **11 core vector suites on Go, all 27 Nix tests on the frozen Nix engine.** Each core Nix test is the oracle; its mirrored JSON vectors consume the oracle claim and exercise the Go engine; they never re-run the Nix lift. The counts are generated from the test list, never hardcoded.
- `unit/drift` maps legacy `pass` → `clear` (no coverage); `rules` maps `policyViolation` → `violation`. No assertion is weakened.

| Suite | Content | Milestone |
|---|---|---|
| `slice` | fixture claim → ask/check/bundle/explain | M0a |
| `schema` | schemas validate every vector and generated artifact | M0a |
| `core` | parser, canonical bytes, hashes, stratification, fixpoint, NAF, gates, budgets | M1 |
| `proof` | DAG validity, tamper, blocked, refuted, checker independence | M2 |
| `gate` | policies, findings, repairs, ranking | M3 |
| `coverage` | closure, seven conditions, bounded cell, fraction | M4 |
| `adapter` | NixOS lift/observe/edit; OCI lift; unsupported verbs | M6 |
| `federate` | signed claim, intake, refusal, partition | M7 |
| `control` | precondition drift, idempotence, rollback, ambiguity | M8 |
| `diff` | three-way differential and metamorphic relations | M2 |

### 13.2 Vectors

```
core/clear-refuted-001      two subjects, one empty join, one present child → merged certificate
core/clear-bulk-001         positive join empty → clear, no items
core/clear-present-001      the negated atom exists → item child = present
core/clear-empty-001        guard inventory empty → clear + policyMatchedNothing
core/clear-eligibility-001  IDB-positive body → unknown(clearNotEligible)
core/clear-budget-001       survivors > budget → unknown(resourceLimitExceeded)
core/clear-inventory-001    subjects ≠ inventory → refutationIncomplete
core/lift-stable-001        re-lift ⇒ same claim id and manifest id
core/manifest-dropped-001   bundle omits a chunk → manifestMismatch
core/timeless-001           ttl=0 ⇒ ageAtEval=0, evaluatedAt=0 ⇒ same bytes
core/freshness-fresh-001    age = ttl ⇒ fresh
core/freshness-stale-001    ttl < age ≤ 2·ttl ⇒ stale
core/freshness-expired-001  age > 2·ttl ⇒ expired
core/negative-age-001       evaluatedAt=0 with ttl>0 ⇒ pinMismatch
core/clear-blocked-naf-001  stale negated family ⇒ unknown(staleEvidence)
core/clear-blocked-builtin-001  blocked builtin ⇒ unknown(resourceLimitExceeded)
core/normalize-tie-001      distinct literals tie under the alpha key ⇒ unsupportedForm
core/expiry-cache-001       relaxation expiry changes verdictKey
core/pass-offline-001       bundle carries coverage; check reconstructs pass
```

The list is the v1 seed; every code gains a vector as it is implemented, and every fix adds one. Vectors are pinned by `corpus/pins.json`.

### 13.3 Tamper suite

| Class | Mutation | Expected |
|---|---|---|
| naive | change a fact, keep ids | `hashMismatch` |
| re-hashed | recompute node and proof ids | semantic refusal (5–7) |
| dropped chunk | remove a chunk from bundle, `context.claims`, `naf.claims` | `manifestMismatch` |
| dropped claim | remove a family claim, shrink `completeFor` | `manifestMismatch` |
| child swap | swap a `present` child for a false `builtin` | `refutationIncomplete` |
| full-only kind | use `absent`/`refute` in a v1 proof | `unsupportedForm` |
| survivor drop | omit an `items` entry | `refutationIncomplete` |

### 13.4 Differential and metamorphic

- Three-way differential on `core`: Go engine, frozen Nix engine, and the **test-only** naive Python evaluator (not the checker).
- Metamorphic: claim-order permutation; irrelevant-fact invariance; consistent renaming; chunking invariance (one claim vs two chunks ⇒ same status and findings); NAF polarity (adding a fact to a complete family may only remove NAF-licensed findings).

### 13.5 Capability matrix and honesty target

- The policy × adapter matrix is generated from `describe()`: produced families, satisfiable policies, statically vacuous policies.
- Per-code `unknown` rates are published with a reference-host target: **< 20% `unknown`** on the firewall/CVE packs. Evidence repairs make the target actionable.
- `sumo.tests` (84 `.tq` files) is the external corpus: core-compatible vectors plus a generated capability atlas.

### 13.6 CI gates (fail-closed)

- `go test ./...`, `go vet ./...`.
- `./conformance/run --suite slice,core,proof,gate,schema --strict`: 11 core vector suites on Go; 27 Nix tests on the oracle engine.
- JSON Schemas validate vectors and the generated Appendix A (`tools/check-appendix.sh` is real from M0a).
- T1 on shared claims; T2 twice; `lift-stable`.
- Checker: zero Go imports; naive + re-hashed tamper classes.
- Exit codes and fail-closed CI: §8. `--strict` means warnings are failures.
- `./demo/run` diff reviewed; `./tools/check-readme.sh`.

### 13.7 Threat model, quotas, simulator

Untrusted KIF/JSON/proof/lift: depth bombs, cyclic DAGs, quadratic joins, budget escapes, false `clear`, dropped chunks. Defenses: canonical-only acceptance, hard budgets, manifest check, independent join verification, sandboxed checker. Per-peer quotas (Mode F): 1 MiB/s, 8 MiB burst, 100 claims/s, 1 GiB store; excess ⇒ `quotaExceeded`. SHA-256 only in v1; a break requires a semantics bump. `sim/`: single-threaded, logical clock, seeded PRNG; partition, delay, reorder, duplicate, lie, pin mismatch, crash at APPLY; V1/V2 hold under every explored schedule.

### 13.8 Scenes

| Scene | Proves | Mode |
|---|---|---|
| 01 | proof + re-hashed tamper: checker accepts, tampered variants refused | S |
| 02 | capability atlas: known/unknown/why-not | S |
| 03 | breadth: org pages, engine-agnostic | S |
| 04 | crosswalk: explicit nulls | S |
| 05 | gate + relaxation: one-edit repairs | S |
| 06 | CI re-checks a developer bundle | C |
| 07 | three platforms, one core policy | F |


---

# Part II — Plan

## 14. Milestones

**Build and distribution.** `go build ./cmd/sumo` with `CGO_ENABLED=0`: one static binary, Linux x86_64/aarch64 and macOS aarch64. The checker is a Python 3.11+ stdlib script (wheel or vendored file); it imports nothing from Go. No Java/Graal, no JDK. LGPL-2.1; static-link analysis is §18. Proofs are ordinary store paths and substitute through a binary cache.

Probes first (§0.6). No time estimates; every milestone ends with a command.

### M0a — Executable spec and probes

- [ ] `spec/schemas/*.schema.json` normative; Markdown rendered; checker validates against them.
- [ ] Fixture slice: `ask`, `check`, `bundle`, `explain`; `refuted`; gate decomposition on a fixture inventory.
- [ ] `tools/check-appendix.sh` real; Appendix A generated with real hashes.
- [ ] `bench/probe refute|lift|door`.

**Acceptance**

```console
$ ./conformance/run --suite slice,schema
$ ./bench/probe refute && ./bench/probe lift && ./bench/probe door
$ ./tools/check-appendix.sh
```

**Kill.** `clear` unavailable at real-host shape ⇒ findings-only product, retitle. Lift unstable ⇒ stop; fix the lift first.

### M0b — Real config, lift purity, tier-1 door

- [ ] `reasoner/lift-config.nix`: declared `observedAt = 0`, canonical `contentHash`, provenance, no `confidence`; manifest emitted.
- [ ] `sumo lift --verify`; `lift-stable` vector.
- [ ] `gate` decomposition + inventory completeness; `config-gate.nix` `pass` → `clear` / `unknown(domainNotEnumerable)`.
- [ ] Scenes 01–05; `demo/run` diff reviewed.

**Acceptance**

```console
$ sumo gate --config examples/nixos/configuration.nix --policy policies/firewall.kif
$ sumo lift nixos --config ... --verify
$ ./demo/run
```

**Kill:** if the claim id changes across re-lifts at a pinned nixpkgs, stop and fix the lift; no gate work.

### M1 — Core hardening, lift determinism, caches

- [ ] Fragment rules 11–12; taxonomy materialization; `clearNotEligible`.
- [ ] `lift-stable` on core configs; T1 on shared claims; registry and schema lint.
- [ ] Reasoning/verdict cache split; timeless eternal cache.
- [ ] 11 core vector suites on Go; 27 oracle tests on Nix (counts generated).

**Acceptance:** `go test ./... && go vet ./...`; `./conformance/run --suite core,schema`; `./run-tests.sh`.

**Kill:** if a core vector needs `full` semantics, move the vector to `oracle`, never the semantics.

### M2 — Checker, bundles, tamper, audit

- [ ] Join checker; `refuted`; dropped chunk/claim; present/false-builtin swap; full-only kind; survivor drop; re-hashed.
- [ ] Bundle `proofs[]` + embedded nodes + 8 MiB + `checker.release`.
- [ ] `sumo verify --against prior.bundle`.
- [ ] Three-way differential + metamorphic relations.

**Acceptance:** `./conformance/run --suite proof,diff`; `sumo check /tmp/tampered.json` exits `2`; `sumo check /tmp/bundle.json` works offline.

**Kill:** if the checker needs engine code, the proof format is too large; shrink it, never call the engine.

### M3 — Products: repairs, drift, tier-2 door

- [ ] Repairs positive-bound; full-policy re-gate; blast-radius ranking.
- [ ] Positive observations of negative states (`unitState`); sealed snapshot fallback.
- [ ] Tier-2 check derivation; timeless `evaluatedAt = 0`; cache demo.
- [ ] `evidenceRepairs[]`; `unknown` rate target.

**Acceptance:** `sumo gate --config examples/nixos/configuration.nix --policy policies/firewall.kif`; `nix build .#checks.x86_64-linux.policy`; `./demo/run`.

**Kill:** if tier 2 cannot consume the proof without IFD, ship the CI door and retitle the headline.

### M4 — Coverage and `pass`

- [ ] `closure(P)`, the seven conditions, `fraction`, bounded cell, `CoverageReport`.
- [ ] `pass` per policy; coverage **reporting** survives the kill.
- [ ] Vectors for every condition, positive and negative.

**Acceptance:** `sumo ask '(violation ?x NoGPLInClosure)' --profile pass --cell cell:prod-eu`; `./conformance/run --suite coverage`.

**Kill:** if discharge is intractable, keep coverage **reporting** and drop the `pass` constructor.

### M5 — Store, audit, dashboard

- [ ] Objects + index + lock + fsck; reasoning/verdict cache split.
- [ ] `sumo verify --against prior.bundle`; TUI reads `status --json` and `ask --json`.

**Acceptance:** `sumo store fsck`; `sumo verify /tmp/b.json --against /tmp/a.json`; `./demo/tui/sumo-tui --dump`.

### M6 — Second adapter (OCI)

- [ ] L0/L1; `licenseOf` from labels/SBOM; one core policy unchanged; LOC reported.
- [ ] Unsupported verbs return a code.

**Acceptance:** `sumo lift oci --image fixtures/image.json`; `./conformance/run --suite adapter`.

**Kill:** if OCI needs an engine change, the adapter contract is wrong; redesign before a third adapter.

### Demand-gated appendix (M7/M8)

M7 federation and M8 control ship only with a concrete adopter (first: CI re-checks a developer bundle). Their sections (§11, §12) are normative, but no v1 milestone depends on them.

- **M7 acceptance:** `sumo wire serve`; `./conformance/run --suite federate`; a tampered claim is refused, a partition yields `unknown(scopeUnavailable)`.
- **M8 acceptance:** `sumo apply --dry-run`; `./conformance/run --suite control`; CAS mismatch refuses, re-delivery does not double-apply, a crash at APPLY ends `NEEDS_OPERATOR`.

---

## 15. Requirements (56; traceability only, Part I is normative)

| Id | Requirement | Milestone | Usable form |
|---|---|---|---|
| R-01 | canonical JSON bytes | M1 | `sumo check`, vectors |
| R-02 | KIF surface parser | M0a | `sumo ask` |
| R-03 | fact/node/claim/proof/verdict hashes | M0a | `sumo check` |
| R-04 | FactMeta with provenance, family, sensorGrade | M0b | `sumo explain` |
| R-05 | Claim with `completeFor`, manifest, chunking | M0a | `sumo bundle` |
| R-06 | proof DAG, any valid proof | M0a | `sumo ask` |
| R-07 | five statuses, exit codes | M0a | CLI |
| R-08 | normalization pipeline (sort, then vars, builtin dependency) | M1 | parser rejection |
| R-09 | closed builtin list (12) | M1 | `unit/builtins` |
| R-10 | stratification, correct direction | M0a | `unstratifiable` |
| R-11 | fixpoint with EDB-NAF | M0a | `sumo ask` |
| R-12 | `naf`/`present` basis and checker verification | M2 | `proof` suite |
| R-13 | join-driven `refuted` certificate for `clear`; survivors are the budget unit | M0a/M2 | `proof` suite |
| R-14 | logical budgets | M1 | `resourceLimitExceeded` |
| R-15 | `evaluatedAt` pins freshness; timeless `ageAtEval = 0` | M1 | freshness vectors |
| R-16 | independent Python checker | M2 | `sumo check` |
| R-17 | re-hashed tamper refusal | M2 | `proof` suite |
| R-18 | T1 = status + findings on shared claims; both proofs valid | M2 | CI |
| R-19 | T2 byte stability | M2 | CI twice |
| R-20 | policy object; finding relation; guards bound | M0b | `sumo gate` |
| R-21 | monotone findings, historical band | M2 | feed suite |
| R-22 | repairs ranked by blast radius; positive-bound repair variables | M3 | `sumo plan` |
| R-23 | NixOS lift (single Nix implementation) | M0b | `sumo lift nixos` |
| R-24 | NixOS observe + sealed snapshots + positive negative-state facts | M3 | `sumo observe` |
| R-25 | NixOS edit (patch file) | M3 | patch |
| R-26 | store objects + JSONL + fsync order + lock | M5 | `sumo store fsck` |
| R-27 | deterministic export, pin-only | M5 | negative network test |
| R-28 | dashboard reads `--json` | M5 | TUI |
| R-29 | five-verb adapter contract | M6 | `describe` |
| R-30 | OCI adapter | M6 | `sumo lift oci` |
| R-31 | `closure(P)` incl. builtin families | M4 | `policy show` |
| R-32 | seven discharge conditions | M4 | `CoverageReport` |
| R-33 | bounded cell and `pass` | M4 | `--profile pass` |
| R-34 | fractional fleet coverage | M4 | fleet answer |
| R-35 | HTTP+JSON wire, `seq`, HELLO pins | M7 | `sumo wire` |
| R-36 | ed25519 claims, `peers.json`, no TOFU | M7 | `wire send` |
| R-37 | local apply, journal, rollback honesty | M8 | `sumo apply` |
| R-38 | no distributed fixpoint or fleet `pass` | all | `unknown` |
| R-39 | refuse undeclared profiles | all | `profileNotImplemented` |
| R-40 | demo/README/conformance gates | M0b–M1 | `run-tests.sh` |
| R-41 | sensor grades, windows, freshness bands | M0b | model vectors |
| R-42 | modes S/C/F/X and plane ownership | M0b | `status --json` |
| R-43 | packs, relaxation, opt-down, feeds | M1 | policy/feed suites |
| R-44 | engines, doors, domain catalog | M1 | adapter suite |
| R-45 | weakened lens laws + source-byte locality | M3 | lens suite |
| R-46 | intake, belief grade, residual trust risk | M7 | federate suite |
| R-47 | metavisor tick (M3); apply bundle, journal, simulator (M8) | M3/M8 | control suite |
| R-48 | bundle: `proofs[]`, embedded nodes, 8 MiB, `checker.release`, offline check | M2 | `sumo check` |
| R-49 | vacuity warnings + `why-not` + evidence repairs | M1 | `lint`, `explain --why-not` |
| R-50 | memoization: reasoning key + freshness band key | M5 | cache tests |
| R-51 | differential + metamorphic suites (three-way) | M2 | `conformance --suite diff` |
| R-52 | proof byte cap + iterative topo sort | M2 | `proof` suite |
| R-53 | clear-eligible fragment (EDB-only bodies) + `clearNotEligible` | M1 | fragment vectors |
| R-54 | gate decomposition: one verdict per policy over a complete guard inventory | M0b | `sumo gate` |
| R-55 | deterministic single lift; `lift-stable`; manifest; `--verify` | M0b/M1 | `lift-stable` |
| R-56 | executable spec: JSON Schemas normative, generated appendix | M0a | `--suite schema` |

---

# Part III — Rationale

## 16. Risks and kill criteria

| Risk | Signal | Response |
|---|---|---|
| Refutation intractable at real scale | `probe refute` hits survivors budget | findings-only product; retitle (D2) |
| Lift non-deterministic | `probe lift` differs | stop; fix the lift first (B) |
| Tier-1 door cannot refuse eval | `probe door` over budget | CI-only headline; say so (D8) |
| Go port diverges from Nix | a core test fails; T1 fails | keep Nix; `lint`/`explain` only |
| IDB-positive policies common | `clearNotEligible` dominates | materialize closures at lift, or measured recursive refutation |
| Coverage intractable | probe misses | coverage reporting; drop `pass` |
| Second adapter needs engine change | OCI needs new semantics | adapter contract is wrong |
| Checker not independent | imports Go/engine | shrink the proof format |
| Canonical bytes diverge | Go ≠ Python | shared vectors |
| Federation has no adopter | no cross-owner exchange | Mode C only |
| Apply ambiguous | crash at APPLY | `NEEDS_OPERATOR` |

**Global kill:** if the slice cannot produce a finding, a checkable proof and a repair on a real config, the certificate thesis is wrong. Stop.

## 17. Honest limits

- `clear` needs an enumerable, complete subject inventory; without it, `unknown(domainNotEnumerable)`. `pass` needs all seven coverage conditions.
- `clear` is not `pass`; most gates return `clear` or a finding.
- An IDB-positive policy is findings-only in v1 (`clearNotEligible`).
- A bundle proves a verdict relative to the claims and manifest it carries; claim-set completeness is a trust decision. Mode S trusts the local lift; Mode C signs the manifest, so a dropped chunk is detectable against the lift key.
- The lift is the weakest link; one implementation removes parity drift, not the need for determinism.
- Tier 2 is a check, not the system build; the system build is refused at eval (tier 1), and only for lint-level checks today.
- Plain-Linux absence is unobtainable with `ss`; positive `unitState` facts make drift work without NAF.
- Knowledge is relative to a pin and an age as of `evaluatedAt`; absolute claims are non-conformant.
- Coverage may be intractable; reporting survives, `pass` may not.
- Rollback is not universal; `NEEDS_OPERATOR`.

## 18. Open items

1. **Checker archival.** Pin `checker.release` and archive releases so a 2030 auditor can re-check a 2026 bundle.
2. **Licensing (LGPL-2.1 + static Go).** Explicit analysis before the first binary release; not legal advice.
3. **Governance.** N-1 policy over `semanticsVersion`; per-version ledger; a spec `CHANGELOG`.
4. **Refutation cost at scale.** Becomes a stated budget after `probe refute`; until then it is a hope.
5. **SUMO corpus licensing** before atlas publication.

---

## Appendix A — Worked examples (generated)

### A.1 Violation

**Configuration:** `services.postgresql.enable = true` (port 5432, declared); `networking.firewall.allowedTCPPorts = [ 80 ]`.

**Claim:** `declaredService`, `declaredRunning`, `portDeclared` (`num 5432`), `firewallTcpOption`, `firewallTcpAllowed` (`num 80`); `completeFor` = `declaredService`, `declaredFirewall`; manifest pinned; `ttl = 0`.

**Proof:** axioms A1–A5; `naf` N1 `basis {claims:[CLAIM], family:"declaredFirewall", sensorGrade:"artifact", versionToken:null, ageAtEval:0}`; rule R1 with `premises [A1,A2,A3,A5,N1]`; claim `source` (closure pin); context `manifest`, `evaluatedAt = 0`.

**Verdict:** `violation`; `findings:[FIND]`; `support {grade:"proved", freshness:"fresh"}`; `proofs:[PROOF]`; `relativeTo.evaluatedAt = 0`; repair `appendOption networking.firewall.allowedTCPPorts 5432` → `[ 80 5432 ]`; full re-gate: no new finding and no new `unknown` ⇒ `verified`.

### A.2 `clear` (the refuted certificate)

**Configuration:** `allowedTCPPorts = [ 80 5432 ]`; no finding.

**Gate:** guard `declaredService` complete, fresh, artifact ⇒ one subject. Ground goal `(violation "services.postgresql" NoFirewallAllowance)`.

**Join:** head binds `?svc`; positives join to one tuple `?port = 5432`, `?fwPath = networking.firewall.allowedTCPPorts`. Candidates 1, survivors 1.

**Certificate:**

```json
{"kind":"refuted",
 "goal":{"pred":"violation","args":[["sym","services.postgresql"],["sym","NoFirewallAllowance"]]},
 "guard":"declaredService",
 "basis":{"claims":["sha256:CLAIM"],"family":"declaredService","sensorGrade":"artifact","versionToken":null,"ageAtEval":0},
 "subjects":[["sym","services.postgresql"]],
 "items":[{"rule":"sha256:RULEID","bindings":{"svc":["sym","services.postgresql"],"port":["num",5432],"fwPath":["sym","networking.firewall.allowedTCPPorts"]},"child":"sha256:PRESENT"}]}
```

`PRESENT` is a `present` node citing the axiom `firewallTcpAllowed(5432, …)`. The checker recomputes inventory = `{services.postgresql}`, survivors = the single item, verifies the child ⇒ `refuted`.

**Verdict:** `clear`; `findings: []`; `proofs:[PROOF]`; `support {grade:"proved", freshness:"fresh"}`; `reasons: []`; exit `0`. Not `pass`; no coverage claim.

### A.3 Generator checks

- `num` ports; `appendOption` renders integers.
- Every repair variable positive-bound.
- `context` contains `manifest` and `source`; `naf.basis.claims` equals `naf.claims`.
- `ttl = 0` ⇒ `ageAtEval = 0`; ground goal ⇒ exactly one proof in `proofs[]`.

---

## Appendix B — Hardening vectors (H)

| # | Case | Expected |
|---|---|---|
| H1 | `9007199254740993` | accepted (int64); no float64 |
| H2 | `9223372036854775808` | `integerOutOfRange` |
| H3 | `1.0`, `1e3`, `-0`, `+1`, `01` | `nonCanonicalInput` |
| H4 | duplicate object key | `duplicateKey` |
| H5 | key order differing from byte order | `nonCanonicalInput` |
| H6 | non-ASCII key | `schemaInvalid` |
| H7 | raw control byte vs `\u00XX` | escape required |
| H8 | invalid UTF-8 / lone surrogate | `invalidUtf8` |
| H9 | NFC vs NFD | distinct hashes |
| H10 | `\\` | accepted escape |
| H11 | unsorted `completeFor` | `nonCanonicalInput` |
| H12 | duplicate node id | `proofInvalid` |
| H13 | cross-type hash reuse | different hash (domain separation) |
| H14 | node cap exceeded | `resourceLimitExceeded` |
| H15 | proof byte cap exceeded | `resourceLimitExceeded` |
| H16 | `{"err":"overflow"}` in a term position | `schemaInvalid` |
| H17 | `count` with three arguments | `arityMismatch` |
| H18 | `greaterThan(num, version)` mixed kinds | builtin `{"err":"type"}`, literal false |
| H19 | duplicate set element | canonical dedup |
| H20 | reordered source literals | same `ruleId` |
| H21 | bundle drops a chunk | `manifestMismatch` |
| H22 | bundle `context` ≠ proof `context` | `pinMismatch` |
| H23 | `refuted.subjects` ≠ inventory | `refutationIncomplete` |
| H24 | two distinct literals tie under the alpha sort key | `unsupportedForm` (refuse, never drop) |

---

## Appendix C — Bundle

See §5.3. Three rules that must not drift: `proofs[]` (never `proof`), context equality, and hashing over uncompressed canonical bytes.

---

## Appendix D — Revision ledger

**From TODO9/TODO10 feedback (retained):**

| Id | Fix | Section |
|---|---|---|
| D1 | gate decomposition over a guard inventory | §4.3 |
| D2 | join-driven refutation; survivors are the budget unit | §4.4 |
| D3 | clear-eligible fragment; `clearNotEligible` | §3.3 |
| D4 | `present` node | §1.5 |
| D5 | numeric ports; positive-bound repairs; `claim.source` | §8.1, §6.1, App. A |
| D6 | `err` results, `count/2`, type-directed comparison, `x.y.*` | §3.4, §1.1 |
| D7 | manifest pinned; dropped-chunk tamper | §1.3, §13.3 |
| D8 | two-tier door; honest `config-gate.nix` fix | §9.4 |
| D9 | reasoning cache + freshness band key | §7 |
| D10 | intake/skew pins, scoped `inconsistentPolicy`, T1 on shared claims, generated count | §1.9, §6.3, §5.4 |
| A | join enumeration and post-guard budget | §4.4 |
| B | lift purity and determinism | §9.2 |
| C1 | invalid proof rejected; `believed` = absent | §1.7 |
| C2 | ordered arrays; set-like list | §1.6 |
| C3 | reasoning cache + freshness band key | §7 |
| C4 | `ageAtEval` algebra; `ttl=0 ⇒ 0` | §1.9 |
| C5 | gate algorithm | §4.3 |
| C6 | bundle `proofs[]`, embedded nodes, cap | §5.3 |
| C7 | two-tier headline; timeless `evaluatedAt = 0` | §9.4 |
| C8 | complete verb table | §8 |
| I1–I16 | bundles, eval door, Mode C, memoization, chunking, vacuity, evidence repairs, coverage reporting, ranking, re-hashed tamper, differential, corpus, hermetic checker, split, blocked≠WFS, templates/`why-not` | §5, §8, §9, §10, §13, §6.4 |

**This pass — coherence (X) and consolidation (K):**

| Id | Fix | Section |
|---|---|---|
| X1 | `clear` had no root: added the `refuted` certificate | §1.5, §5.2 |
| X2 | §6 numbering closed; no missing subsections | §6 |
| X3 | `liftUnstable` is a CLI error, not a verdict code; error table added | §1.8, §9.2 |
| X4 | Verdict, FactMeta, claim, manifest, proof, node, coverage schemas inlined; no superseded reference is normative | §1, §10 |
| X5 | candidate budget checked during joins | §4.4 |
| X6 | the checker recomputes the guard inventory, not just the items | §5.2 |
| K1–K8 | one lift, one `proofs[]`, one `refuted`, two partitions, one `explain`, no `support.leaf`, `full`-only kinds, one schema source | §0.4 |

---

## Appendix E — Glossary

| Term | Meaning |
|---|---|
| **claim** | facts + provenance about one source; signed in `federate` |
| **manifest** | the lift's signed claim-set statement, pinned in `context` |
| **proof** | derivation or refutation DAG; any valid DAG accepted |
| **refuted** | the clear certificate: guard inventory + survivor items |
| **bundle** | proofs + claims + manifest + policies + context + checker release |
| **verdict** | status, findings, coverage, support, reasons, proofs, repairs |
| **clear** | no finding, every absence refuted; not compliance |
| **pass** | `clear` + bounded cell + exact coverage + fresh feeds |
| **unknown** | a premise is missing, blocked, stale or over budget |
| **finding** | a derived violation; monotone; `historical` when stale |
| **repair** | one lens edit, verified by a full-policy re-gate |
| **guard** | the positive EDB atom that binds the subject inventory |
| **survivor** | a refutation candidate that satisfies every positive premise |
| **EDB-NAF** | negation only over predicates with no rule head |
| **blocked** | refusal to answer; not WFS |
| **T1/T2** | semantic parity on shared claims / within-engine byte stability |

---

## Appendix F — One line, and the stop rule

**Findings first; a fragment and a join make `clear` checkable; one deterministic, manifest-bearing lift makes the trust boundary honest; an independent checker and a self-contained bundle make the verdict portable.**

**Stop rule:** this is the last specification revision. Build `bench/probe refute|lift|door`, publish the numbers, and let measurement revise the product — not another TODO.
