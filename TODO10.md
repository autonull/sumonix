# TODO10 — SUMO: revised specification and plan

**Status:** draft `0.2` — revision of `TODO9` draft `0.1`.
**Supersedes:** `TODO9.md` for the product slice and architecture.
**Reference semantics:** `TODO8.spec.md` remains the full semantics (coverage, federation, control, trust).
**Historical:** `TODO7.md`, `TODO6*.md`.
**Revision basis:** `TODO9.feedback.md`. Every blocker and bug has a ledger row in Appendix D.

**Read this first.** Part I is the **normative specification** (schemas, semantics, canonical bytes, budgets). Part II is the **plan** (milestones, acceptance, kill criteria). Part III is the **rationale** (why, risks, limits, open items). These churn at different rates; split them into `spec/`, `plan/` and `rationale/` before M0a (P8). Until the split, Part I is normative and Part III is not.

The revision fixes three load-bearing defects:

1. **The checker can now verify `clear`.** v1 restricts negation-as-failure to **EDB predicates**, and a `clear` verdict carries a **refutation DAG** that the checker re-verifies by independently enumerating the goal predicate's rule instances. No re-run of the engine, no full-universe proof.
2. **Time is pinned.** `evaluatedAt` is part of the proof context; freshness is verified *as of* `evaluatedAt`; current age is advisory CLI output only. Staleness has an explicit status truth table.
3. **The M1 gate matches the v1 feature set.** The 27 tests are partitioned into `core` (11), `full` (7) and `nix-only` (9); the Go gate is the 11 core tests, while the frozen Nix engine keeps running all 27.

---

# Part I — Specification (normative)

## 0. Product and scope

### 0.1 One sentence

> **`sumo` refuses to build a declared configuration that fails policy, and hands back a finding, a proof a separate checker re-runs, and a ranked repair — offline, in one binary.**

The inverted form matters more than the tool: the gate runs **before the artifact exists**. `system.checks` makes the proof a build input, so a contradicting configuration has no derivation to substitute. That is the one thing OPA/conftest cannot do, and it is the headline, not a footnote among "doors" (§9.4).

### 0.2 The vertical slice

```console
$ sumo gate --config examples/nixos/configuration.nix --policy policies/firewall.kif
violation: NoFirewallAllowance
  declaredService   services.postgresql          declared
  portDeclared      services.postgresql 5432       declared
  not firewallTcpAllowed 5432                     complete [declaredFirewall]
  proof   sha256:...   (checked ✓)
  repair  appendOption networking.firewall.allowedTCPPorts 5432   (1 edit)
exit 1

$ sumo check examples/nixos/expected.bundle.json
valid ✓

$ sumo explain examples/nixos/expected.bundle.json
(violation "services.postgresql" NoFirewallAllowance) by rule sha256:5c1e…
  (declaredService "services.postgresql" "services.postgresql")  axiom
  (declaredRunning "services.postgresql" "services.postgresql")  axiom
  (portDeclared "services.postgresql" "5432" "services.postgresql.port")  axiom
  (firewallTcpOption "networking.firewall.allowedTCPPorts")  axiom
  (not (firewallTcpAllowed "5432" "networking.firewall.allowedTCPPorts"))  naf
    family declaredFirewall, grade artifact, fresh as of 1765000000
```

The worked example is Appendix A, byte-for-byte consistent with §2, §6 and §7. CI generates it from the real engine; a hand-edited copy fails `tools/check-appendix.sh`.

### 0.3 Profiles

| Profile | Delivers | Requires |
|---|---|---|
| **`lint`** | parse, arity, well-formedness, vacuous-policy warnings, cheap Nix checks; no proofs | parser, Nix engine |
| **`explain`** | findings + proof + independent checker | Go engine, proof, checker |
| **`gate`** | explain + repairs + exit codes | explain + `plan` |
| **`pass`** | coverage + bounded cell + `pass` | gate + coverage |
| **`federate`** | signed claims, HTTP, intake | explain + wire |
| **`control`** | apply + journal + rollback | gate + control |

An undeclared profile returns `unsupported(profileNotImplemented)`. **Mode S is the product.** `federate` and `control` are demand-gated (Part II appendix).

### 0.4 Modes

| Mode | Shape | Wire | Keys |
|---|---|---|---|
| **S** | one instance, ≥1 platform, one owner | none | none |
| **C** | ≥2 instances, one owner, one host | host-local | claims signed |
| **F** | multiple owners, one organization | required | claims + peers |
| **X** | multiple organizations | — | refused (`crossOrgUnsupported`) |

### 0.5 Non-goals for v1

- No fleet-wide `pass`; no distributed fixpoint, consensus or global clock.
- No WFS, congruence, intervals, soft rules, `<=>`, `forall`, `exists`, disjunctive heads.
- No IDB negation (see §5.1 — this is a soundness restriction, not a TODO).
- No Java/Graal engine; no custom wire framing; no gossip or multi-writer store.
- No epochs, revocation or ceremony; no SUMO upper ontology in the core.
- No cross-engine byte identity; no canonical proof selection.

### 0.6 Invariants

| Id | Invariant | Test |
|---|---|---|
| **V1** | Never a false `pass`. | coverage suite |
| **V2** | Never a false `clear`: every absence is a verified refutation over complete, fresh, artifact/sealed families. | `proof` suite, refutation vectors |
| **V3** | Every verdict carries a proof re-checkable by an independent checker, offline, from a bundle. | bundle suite |
| **V4** | Same engine, same inputs, same `evaluatedAt`, same bytes, twice. | hash vectors |
| **V5** | Every gap is an explicit `unknown`/`unsupported` with a code. | reason-code suite |
| **V6** | Actuation is local and verified by the target. | control suite |
| **V7** | Knowledge is relative to a pin and an age *as of `evaluatedAt`*. | feed suite |
| **V8** | No distributed fixpoint, consensus or global clock. | federation suite |
| **V9** | A policy that matches zero facts is flagged, never silently `clear`. | vacuity suite |

A profile that cannot satisfy an invariant returns `unsupported`, never a weaker verdict.

### 0.7 Planes

```
CONSTITUTION  spec/ + corpus/ + conformance/vectors     hash-pinned
CORE          internal/ (Go) + checker/ (Python)        pure reasoning + adjudication
EDGE          cli/ + platforms/ + store/                I/O and effects
WIRE          HTTP claims (optional)                    no gate dependency
```

| Concern | Owner |
|---|---|
| parse, normalize, stratify, fixpoint, proof | engine |
| check proof, recompute status | checker (no engine imports) |
| lift, observe, edit, rebuild | platform |
| gate, plan, store, apply, wire | CLI/SDK |
| freshness, trust, limits, feeds | receiver policy |

---

## 1. Model

### 1.1 Terms

```
Term :=
  ["sym", s] | ["str", s] | ["num", n] | ["var", v]
| ["form", head, arg...]
| ["set", term...]          # canonical set literal, sorted, deduped
```

- `sym` matches `[A-Za-z_][A-Za-z0-9_.:-]*`; case-sensitive.
- `num` is a signed 64-bit integer: `-2^63 ≤ n ≤ 2^63-1`.
- `var` appears only in rules; a ground fact never contains `var` (§4.2 rule 7).
- `form` is **opaque**: canonical bytes, never decomposed by unification. It may appear only in ground input facts; no deduced fact may contain `form` (§4.2 rule 5).
- `set` is the canonical replacement for `subsetOf`'s legacy string form; both are accepted at the surface (§4.3).

### 1.2 Facts and FactMeta

```json
{"pred":"portDeclared",
 "args":[["sym","services.postgresql"],["str","5432"],["sym","services.postgresql.port"]],
 "meta":{"source":"declared","lens":"nixos",
   "provenance":"services.postgresql.port","scope":"host:web-1",
   "family":"declaredService","sensorGrade":"artifact",
   "window":null,"observedAt":0,"ttl":0,"versionToken":null,
   "contentHash":"sha256:..."}}
```

| Field | Type | Rule |
|---|---|---|
| `source` | `declared \| observed \| fixture` | immutable; `derived` exists only in proofs |
| `lens` | string | producing lens |
| `provenance` | string | option path, JSON pointer, or `file:line` |
| `scope` | string \| null | optional in `core`, required in `federate` |
| `family` | string \| null | required for NAF, coverage and `count` |
| `sensorGrade` | `artifact \| sealed \| scan \| sampled \| null` | required for `observed`; `artifact` for `declared` |
| `window` | `{start,end}` \| null | required for `observed`; inclusive epoch seconds |
| `observedAt` | int | `0` for declarations and fixtures |
| `ttl` | int | seconds; `0` for declarations and fixtures |
| `versionToken` | string \| null | sealed snapshot id (systemd boot id, generation, registry token) |
| `contentHash` | string | `sha256("sumo-fact/1\n" + canonical(fact without meta.contentHash))` |

**Grade vocabulary is three names, not one** (G8):

- `FactMeta.sensorGrade` — how the fact was obtained.
- `Verdict.support.grade` — `proved | believed | assumed`.
- Policy `requireGrade` — a typed target: `{kind:"sensor", value:"sealed"}` or `{kind:"support", value:"proved"}`.

### 1.3 Claim

```json
{"v":"sumo-claim/1","id":"sha256:...","scope":"host:web-1",
 "facts":[...],
 "source":{"lens":"nixos","artifact":"sha256:..."},
 "completeFor":[{"family":"declaredService"},{"family":"declaredFirewall"}],
 "snapshot":null,
 "issuedAt":1765000000,"ttl":0,"sig":null}
```

- `id = sha256("sumo-claim/1\n" + canonical(claim without id and sig))`.
- `facts` sorted by `contentHash` before hashing.
- **`completeFor` is claim metadata only.** It is not a relation (G4). A fact's `meta.family` names its family; `completeFor` names the families this claim exhausts at its pinned artifact/snapshot.
- **Chunking** (I5): one artifact may yield several claims, one per family group, all sharing `source.artifact`. Absence for family `F` means absent from **every** claim whose `completeFor` contains `F` at that artifact. `naf` nodes cite those claim ids. A single family over the 10,000-fact limit returns `resourceLimitExceeded`, not a truncated "complete" claim.

### 1.4 Proof

```json
{"v":"sumo-proof/1","id":"sha256:...",
 "goal":{"pred":"violation","args":[["sym","services.postgresql"],["sym","NoFirewallAllowance"]]},
 "status":"violation",
 "context":{"profile":"gate","semanticsVersion":"sumo-sem/1",
   "claims":["sha256:..."],"policies":["sha256:..."],
   "source":{"artifact":"sha256:...","flakeLock":"sha256:...","nixVersion":"2.24.9","modules":["sha256:..."]},
   "limits":{"factsPerClaim":10000,"proofNodes":50000},
   "evaluatedAt":1765000000,"clock":{"maxSkew":300},
   "engine":{"name":"sumo","version":"0.1.0"}},
 "nodes":[...],"root":"sha256:..."}
```

- `id = sha256("sumo-proof/1\n" + canonical(proof without id))`; `status` is the engine's claim, re-derived by the checker.
- **No canonical proof selection.** Any valid DAG is accepted.
- `context` pins everything semantic: profile, `semanticsVersion`, claim ids, policy rule ids, limits, `evaluatedAt`, clock policy, engine id/version.
- `context.source` pins the **evaluation closure**: artifact hash, `flake.lock` narHash, Nix version, module path hashes (B5). Same configuration under a second nixpkgs pin yields different claim ids, and a proof citing pin A refuses under pin B (`pinMismatch`).
- A proof re-checks **iff** those pins resolve; otherwise `pinMismatch`.

### 1.5 Proof nodes

Node kinds (a closed registry, versioned with `semanticsVersion`):

| Kind | Payload | Meaning |
|---|---|---|
| `axiom` | `fact` (with full `meta`) | EDB fact; self-contained (G3) |
| `rule` | `rule`, `fact`, `premises[]`, `bindings` | one rule instance |
| `builtin` | `builtin`, `args`, `result`, `witness[]` | total builtin evaluation |
| `naf` | `atom`, `family`, `claims[]`, `basis` | successful EDB negation |
| `absent` | `atom`, `family`, `claims[]` | EDB atom absent; used inside refutations |
| `refute` | `rule`, `bindings`, `failedPremise`, `reason`, `child` | one failed rule instance |
| `blocked` | `rule`, `reason`, `missing` | instance not decidable |

Node `id = sha256("sumo-node/1\n" + canonical(node without id))`.

- `axiom` nodes embed the fact **and** its meta. Claims may be pruned; a proof must stay checkable (G3).
- `naf.basis` cites the `completeFor` basis: `{claims, family, sensorGrade, versionToken, ageAtEval}`; `claims` is sorted and must list **every** claim that owns the family.
- `refute.failedPremise` is `positive | negative | builtin`, and `child` is the node that fails it (`absent`, `refute` or `builtin` with a false result). No proof claims `clear` without a `refute` root.

### 1.6 Verdict

```json
{"v":"sumo-verdict/1","id":"sha256:...",
 "goal":{...},"status":"violation",
 "findings":[{"id":"sha256:...","policy":"NoFirewallAllowance",
   "subject":["sym","services.postgresql"],"fact":{...},"status":"current"}],
 "coverage":null,"cell":null,
 "relativeTo":{"feed":null,"evaluatedAt":1765000000},
 "support":{"grade":"proved","freshness":"fresh","leaf":"sha256:..."},
 "reasons":[],"proof":"sha256:...","proofs":["sha256:..."],
 "repairs":[...]}
```

- `id = sha256("sumo-verdict/1\n" + canonical(verdict without id))` (G2).
- `subject` is a **term** (G4): the finding's resolved subject, `["sym", …]` matching the fact's argument kind.
- `support.leaf` = the node id that carries the decisive evidence (the goal node for `violation`, the refutation root for `clear`, the coverage report id for `pass`). It lets a reader tie a verdict to its proof without walking it.
- `support.freshness` is the **minimum** band over the cited `naf`/`absent` bases, as of `evaluatedAt`.
- Ground goals have `proof`; open goals have `proofs[]` (S5).
- `findings[]` sorted by `id`; `repairs[]` sorted by rank then `id`.

### 1.7 Statuses

| Status | Meaning | Exit |
|---|---|---|
| `violation` | a finding was derived (current or historical) | `1` |
| `clear` | no finding, every absence verified, under the stated evidence. **Not compliance.** | `0` |
| `pass` | `clear` + bounded cell + exact coverage + fresh feeds | `0` |
| `unknown` | a premise is missing, stale, blocked or over budget | `2` |
| `unsupported` | form, profile, pin or dialect not supported | `2` |

Tool/input failure is a CLI error (exit `3`), never a status.

Lattice: `unsupported ⊑ unknown ⊑ pass` (compliance); `clear` and `violation` are findings-level. **Join for mixed-scope answers** (S10):

```
if any finding                     → violation
elif any unknown/unsupported       → unknown (worst code by registry order)
elif all cells cleared & covered   → pass
else                               → clear
```

Support: `assumed ⊏ believed ⊏ proved`; freshness: `expired ⊏ stale ⊏ fresh`.

`support.grade`: `proved` = the proof re-checks; `believed` = the claim is trusted but its proof does not re-check; `assumed` = an unsigned local fixture (Mode S only).

### 1.8 Reason codes (closed registry)

A code not in this registry is non-conformant. Adding one is a spec change with a vector.

| Group | Codes |
|---|---|
| Input | `schemaInvalid`, `nonCanonicalInput`, `duplicateKey`, `integerOutOfRange`, `invalidUtf8`, `unsupportedForm`, `unsupportedRegex`, `unsupportedVersionScheme`, `unstratifiable`, `resourceLimitExceeded`, `cycleDetected` |
| Well-formedness | `arityMismatch`, `rangeRestrictionViolated`, `functionalInHead`, `nafOverIdb` |
| Policy | `policyConflict`, `relaxationInvalid`, `inconsistentPolicy` |
| Proof | `proofInvalid`, `hashMismatch`, `ruleMissing`, `bindingMismatch`, `premiseMissing`, `blockedNodeInvalid`, `refutationIncomplete`, `statusMismatch`, `builtinError`, `pinMismatch` |
| Evidence | `observationNotSealed`, `sensorGradeInsufficient`, `gradeInsufficient`, `staleEvidence`, `expiredEvidence`, `clockAnomaly`, `familyIncomplete` |
| Coverage | `coverageNotDischarged`, `domainNotEnumerable`, `fleetScopeNotBounded`, `cellTooLarge`, `familyNotAttested`, `ownerNotExclusive` |
| Knowledge | `staleKnowledge`, `feedPinMissing`, `feedUntrusted`, `absoluteClaim` |
| Federation | `signatureInvalid`, `peerUnauthorized`, `scopeNotOwned`, `scopeOverlap`, `conflictUnresolved`, `scopeUnavailable`, `quotaExceeded`, `versionIncompatible` |
| Control | `preconditionDrift`, `applyAmbiguous`, `rollbackUnsupported`, `packWindowDivergent` |
| System | `profileNotImplemented`, `crossOrgUnsupported`, `notImplemented`, `internalError`, `openGoalNotRefutable` |

`policyMatchedNothing` is a **warning**, never a status code (§6.7). `finding.status` uses only `current | historical`.

### 1.9 Freshness (pinned)

```
ageAtIntake = intakeAt − observedAt                       # receiver wall clock, UTC seconds
skew        = intakeAt − senderTimestamp                  # |skew| > maxSkew ⇒ clockAnomaly
ageAtEval   = ageAtIntake + (evaluatedAt − intakeAt)      # evaluatedAt pinned in proof.context
fresh       : ageAtEval ≤ ttl
stale       : ttl < ageAtEval ≤ 2·ttl
expired     : ageAtEval > 2·ttl
```

`ttl = 0` means timeless (`declared`, `fixture`); an `observed` fact with `ttl = 0` is `schemaInvalid`. Age is computed **once at intake** and re-based to `evaluatedAt`; no monotonic clock is ever subtracted from a wall clock (B2). Advisory output (`sumo status --json` → `ageNow`) never changes a verdict.

| Family freshness as of `evaluatedAt` | Finding? | Status |
|---|---|---|
| fresh | yes | `violation` (`finding.status = current`) |
| stale / expired | yes | `violation` (`finding.status = historical`) — findings are monotone |
| fresh | no | `clear` (or `unknown` if a premise is unsupported) |
| stale | no | `unknown(staleEvidence)` |
| expired | no | `unknown(expiredEvidence)` |
| clock anomaly | any | `unknown(clockAnomaly)` — can only tighten |

A `historical` finding stays visible and cannot be discharged until it is re-lifted fresh.

### 1.10 Scopes and families

```
scope := kind ":" name ("/" kind ":" name)*
kind  := fleet | cell | host | unit | pod | ns | registry | repo
```

- `family(pred)` defaults to `pred`; a pack may map predicates to families (§6.4).
- In `federate`, at most one owner per `(scope, family)`; overlap ⇒ `scopeOverlap`. Ownership is declared in `peers.json`; the owner is the only signer accepted for that family.
- `scan` and `sampled` families never license absence; NAF over them is `blocked`, which yields `unknown(sensorGradeInsufficient)`, never `clear`.

---

## 2. Canonical bytes

### 2.1 Canonical JSON (normative)

A canonical document:

1. is UTF-8, no insignificant whitespace (`,` and `:` only);
2. object keys are **ASCII** matching `[A-Za-z0-9_.:-]+` and sorted by byte order — code-point, UTF-8 and UTF-16 order then coincide, so the JCS ambiguity is removed by restriction (C3);
3. duplicate keys are **rejected** (C2); Go decodes with `json.Decoder` + `UseNumber`, Python with `object_pairs_hook` that raises;
4. emits integers only, in `[-2^63, 2^63-1]`: no floats, exponents, leading zeros, `+`, or `-0` (C1);
5. strings escape exactly `\"`, `\\`, `\n`, `\t`, and `\u00XX` (lowercase hex) for other code points `< 0x20`; raw UTF-8 elsewhere; no NFC/NFD normalization; invalid UTF-8 and lone surrogates rejected (C4);
6. preserves array order, except **set-like** arrays which are sorted and deduped: `completeFor`, `claims`, `reasons`, `discharges`, `findings`, `repairs`, `set` terms. `premises` is positional and never reordered (C5).

Canonical acceptance is exactly `canonical(parse(bytes)) == bytes`. No other definition is allowed in the checker, the CLI or CI.

### 2.2 Hashes and domain separation

```
hash(kind, bytes) = "sha256:" + hex(sha256(kind + "/1\n" + bytes))
factHash   = hash("sumo-fact",    canonical(fact without meta.contentHash))
nodeId     = hash("sumo-node",    canonical(node without id))
claimId    = hash("sumo-claim",   canonical(claim without id and sig))
proofId    = hash("sumo-proof",   canonical(proof without id))
verdictId  = hash("sumo-verdict", canonical(verdict without id))
ruleId     = hash("sumo-rule",    canonical(rule without id, vars normalized ?v0…))
policyPin  = hash("sumo-policy",  canonical(sorted rules by ruleId))
bundleId   = hash("sumo-bundle",  canonical(bundle without id and sig))
```

"Without X" means: remove key `X` (and `sig` where stated), then canonicalize.

### 2.3 Policy identity

- `policyPin` hashes **parsed, normalized rules**, not KIF bytes: whitespace and comments never change identity; variable names are normalized by first occurrence (C6).
- Rule identity is the hash; human labels (`NoFirewallAllowance`) are metadata. There is no `policy#2` (S/G). A synthesized taxonomy rule has its own hash and therefore cannot shift numbering.

### 2.4 Regex dialect

`stringMatch` uses an RE2 subset: literals, `.`, `[]`, `()`, `|`, `*`, `+`, `?`, `{m,n}`, `^`, `$`, `\d \w \s`. Lookahead, lookbehind and backreferences are **rejected at parse time** in both engines (`unsupportedRegex`). Budget: pattern ≤ 1 KiB, input ≤ 1 KiB, and a linear-time RE2 engine. A budget overrun makes the literal **blocked** (`resourceLimitExceeded`), never false.

### 2.5 Budgets (logical, not wall-clock)

| Budget | Default | On exceed |
|---|---|---|
| term depth / nodes per fact | 64 / 4,096 | `schemaInvalid` |
| facts per claim chunk | 10,000 | `resourceLimitExceeded` |
| claim bytes | 1 MiB | `resourceLimitExceeded` |
| materialized atoms | 2,000,000 | `resourceLimitExceeded` |
| derived atoms | 500,000 | `resourceLimitExceeded` |
| refutation instances | 10,000 | `resourceLimitExceeded` |
| `count`/`licensePolicyCheck` witnesses | 10,000 | `resourceLimitExceeded` |
| proof nodes / proof bytes | 50,000 / 4 MiB | `resourceLimitExceeded` |
| regex pattern / input | 1 KiB / 1 KiB | `blocked` |

Unification steps are **not** a budget: an implementation-dependent step count would make T1 fail at the boundary (C8). Budgets are logical (atoms, nodes, instances) and are mandatory: semi-naive evaluation with hash indexes is required by §3.3, so two engines agree on *answers*, not on *steps*. Every budget in force is snapshotted in `proof.context.limits`.

---

## 3. Language

### 3.1 Surface grammar

```
document   = *form
form       = "(" sentence ")"
rule       = "=>" body head
body       = atom | "(" "and" 1*literal ")"
literal    = atom | "(" "not" atom ")"
head       = atom
atom       = pred 1*term
term       = variable | symbol | string | number | "[" 1*term "]"
```

- `or` is surface sugar, expanded to one rule per disjunct.
- `=>`, `<=>`, `forall`, `exists`, and `not` of a connective are **not accepted in a body**; the parser reports `unsupportedForm`.
- Two predicates are reserved: `violation/2` (the finding relation) and `inconsistent/1` (the consistency policy, S4). The legacy `policyViolation/2` is a compatibility alias mapped to `violation/2` at parse (§9.2).

### 3.2 Normalization

1. Flatten nested `and`; expand `or` into multiple rules.
2. Convert a body to **DNF-free** form: one rule per conjunctive body only; reject any remaining disjunction.
3. Rewrite `(not (and …))` and `(not (or …))` → `unsupportedForm`.
4. Normalize variables by first occurrence in the rule.
5. Sort body literals deterministically: ground atoms, then non-ground positives, then negatives, then builtins; ties by predicate then term order. This makes `ruleId` stable and removes the grammar/well-formedness mismatch (S2).

### 3.3 Well-formedness

| # | Rule | Code |
|---|---|---|
| 1 | every relation has one declared arity | `arityMismatch` |
| 2 | heads are single atoms | `schemaInvalid` |
| 3 | `not` applies only to atoms | `unsupportedForm` |
| 4 | every head variable occurs in a positive body literal | `rangeRestrictionViolated` |
| 5 | `form` appears only in facts, never in a deduced head | `functionalInHead` |
| 6 | no `var` in a ground fact | `schemaInvalid` |
| 7 | every rule set is stratifiable (§4.1) | `unstratifiable` |
| 8 | **no rule head predicate is negated in any body** (EDB-NAF) | `nafOverIdb` |
| 9 | a builtin-output variable appears only in builtin literals: never in an atom argument or a rule head | `rangeRestrictionViolated` |
| 10 | reserved predicates have the declared arity; `inconsistent/1` is a policy head only | `schemaInvalid` |

Rule 8 is the v1 soundness restriction (B1). It is enforced at policy admission; a policy pack containing an IDB negation is refused whole, not partially.

### 3.4 Builtins (closed list, v1)

Every builtin is total, deterministic and re-executable by the checker.

| Builtin | Inputs → outputs | Semantics |
|---|---|---|
| `versionCompare(a,b,ord)` | in,in,out | semver-2.0.0 order; `ord ∈ lt,eq,gt` |
| `versionInRange(v,r,bool)` | in,in,out | ranges `[a,b] (a,b] [a,b) (a,b) ^x ~x x.y.x exact` |
| `stringMatch(s,re,bool)` | in,in,out | RE2 subset (§2.4) |
| `arith(op,a,b,r)` | in,in,in,out | `+ − × ÷ mod`; overflow/÷0 ⇒ `err:overflow`/`err:divZero` |
| `count(family,k,n)` | **predicate ref**, in, out | `n = |{x : family(x,…) ∈ M}|`; witnesses carried in the node |
| `scopeContains(scope,scope,bool)` | in,in,out | prefix membership |
| `licensePolicyCheck(license,class,bool)` | in,in,out | true iff `licensePolicy(license,class)` is in the claim; witness ids carried |
| `greaterThan(a,b)` / `lessThan(a,b)` | in,in | integers, else semver, else code-point strings |
| `notEqual(a,b)` | in,in | term inequality; no coercion |
| `subsetOf(A,B)` / `supersetOf(A,B)` | in,in | sets (`["set",…]` or legacy Nix list literal) |

Notes:

- `greaterThan`/`lessThan`/`notEqual`/`subsetOf`/`supersetOf`/`licensePolicyCheck` exist because the pinned corpus uses them (`tests/unit/builtins.nix`); they are v1, not `full` (B3).
- Error results are values (`["err","overflow"]`), never exceptions. An error result makes the literal false and records the code in the `builtin` node; `builtinError` is the checker's code for a mismatch between recomputation and claim.
- `count` and `licensePolicyCheck` are **family-input** builtins: the PDG gains an edge from the input family to the head predicate, and the input family must be in a strictly lower stratum (§4.1). Their nodes carry the witness fact ids (sorted), which the checker verifies are in `M` (as cited axiom/rule nodes) and recounts.

### 3.5 Taxonomy

v1 expands only:

| Declaration | Synthesized |
|---|---|
| `(subclass A B)` | `(=> (A ?x) (B ?x))` |
| `(subrelation r s)` | `(=> (r ?x ?y) (s ?x ?y))`, arities equal |
| `(inverse r s)` | `(=> (r ?x ?y) (s ?y ?x))` |
| `(disjoint A B)` | `(=> (and (A ?x) (B ?x)) (inconsistent ?x))` |

`inconsistent/1`, when derived, forces `unknown(inconsistentPolicy)` for the policy set — the consumer that TODO9 lacked (S4). Synthesized rules enter the PDG exactly like written rules and get their own `ruleId`. Crosswalks map platform terms to core; an unmapped term returns `null`, never a guess.

**Core vocabulary is small and counted** (G4): **10 classes** (`Agent`, `Host`, `Service`, `Artifact`, `Listener`, `Dependency`, `Advisory`, `License`, `Version`, `Policy`) and **10 relations** (`dependsOn`, `provides`, `listensOn`, `runsAs`, `declaredRunning`, `observedRunning`, `vulnerable`, `licenseOf`, `versionOf`, `violation`). `completeFor` is **not** a relation. Adapters add domain relations (`declaredService`, `portDeclared`, `listenerDeclared`, `firewallTcpAllowed`, …). There is no "24-relation core"; that claim is withdrawn.

One policy over core relations, on both platforms (§9.6):

```lisp
(policy NoGPLInClosure
  (finding violation)
  (rule (=> (and (dependsOn ?a ?b) (licenseOf ?b "GPL-3.0-only"))
            (violation ?a NoGPLInClosure)))
  (repair (setOption ?licensePath ?replacement)))
```

NixOS lift emits `licenseOf` from `meta.license`; OCI lift emits it from labels/SBOM. Same rule, no adapter branch.

---

## 4. Semantics

### 4.1 Stratification (corrected direction)

```
PDG: node per predicate; edge p → q for a rule with head p and body literal q
     (including synthesized taxonomy rules and family-input builtin edges)
label an edge neg if q is under "not" or is a family input to count/licensePolicyCheck
SCC := tarjan(PDG)
if any SCC contains an internal neg edge: refuse(unstratifiable)
level(p) := 0                      if p has no outgoing rule-body edges
          := max over p → q of level(q) + (1 if the edge is neg else 0)
canonical order within a level: lexicographic by predicate
```

Edges go **head → body**, and `level(p)` is computed over **outgoing** edges (S1). Under rule 8 (EDB-NAF), every neg edge targets an EDB predicate with no outgoing rule edges, so every level-1 head is legal and the check is cheap. Aggregates (`count`, `licensePolicyCheck`) require their input family to be in a strictly lower stratum (`level(family) < level(p)`); otherwise `unstratifiable` (B1).

### 4.2 Fixpoint

```
U := constants in the pinned claims ∪ constants in the rules        # finite (rule 9)
M := ∅
B := ∅
repeat
  Δ := ∅
  for each rule instance (r, θ) at the current level:
    positive premise:  require rθ ∈ M, else fail this instance
    builtin literal:   evaluate; false/err ⇒ fail; blocked ⇒ B += (r, θ, missing)
    negative premise "not q(t)":
        if q(t) ∈ M                       ⇒ fail (cannot happen in v1: q is EDB)
        elif complete(q, family(q)) && fresh ⇒ premise holds
        else                                ⇒ B += (r, θ, family)
    if all premises hold: Δ += headθ
  M += Δ
until Δ = ∅ or a budget is exceeded (→ resourceLimitExceeded)
```

`complete(q, F)` means: a claim whose `completeFor` contains `F`, at the pinned artifact or snapshot, with `sensorGrade ∈ {artifact, sealed}`, fresh as of `evaluatedAt`, and (Mode F) exclusively owned. Chunked claims are all consulted (I5).

### 4.3 Resolution

**Ground goals only** (S5). `gate` is always ground: the subject is bound.

| Outcome | Condition | Status |
|---|---|---|
| derived | goal ∈ M | `violation` |
| refuted | a `refute` root covers **every** rule instance of the goal predicate | `clear` |
| blocked | some instance ∈ B, or a budget was hit | `unknown` |
| unsupported | form/profile/pin refused | `unsupported` |

**Refutation proof.** For goal atom `G` (ground), the checker independently enumerates every rule whose head unifies with `G`: heads are single atoms, all head variables bind from `G`, remaining body variables range over `U` (finite, from claims and rule constants — rule 9 forbids builtin-produced heads). Each instance must appear as a `refute` node, and each `refute` must name one failing premise whose `child` node is:

- `absent` — an EDB atom absent from all claims owning its family (complete, fresh, artifact/sealed);
- `builtin` — a false/err result, recomputed;
- `refute` — a recursively refuted positive premise.

If the goal predicate has no rules, the refutation root is a single `absent` node. The checker's enumeration is what makes `clear` sound: it never trusts the engine's instance list, and it never re-runs the fixpoint. Cost is bounded by `refutationInstances`; exceeding it returns `unknown(resourceLimitExceeded)` rather than `clear`.

**Open goals.** `ask '(violation ?x P)'` returns `violation` with one proof per finding (`proofs[]`), or `unknown(openGoalNotRefutable)`. It never returns `clear` or `pass`; absence over an open goal requires the enumeration that only the `pass` profile performs.

### 4.4 NAF blocked vs WFS (be explicit)

`blocked` is **not** well-founded semantics. WFS assigns a third truth value inside an unstratifiable program; `blocked` is a *refusal to answer* because the evidence is missing, stale, incomplete or unsupported. `tests/unit/wfs.nix` is the `full` profile's oracle and must not be read as the meaning of `blocked`. This distinction is load-bearing for V5 and for the `unknown` workflow (§6.7).

---

## 5. Proofs and the checker

### 5.1 Any valid proof

The engine emits one valid derivation (or refutation) DAG; it does not select a canonical proof. `proof.id` hashes the DAG, so any proof is citable and tamper-evident. Canonical proof selection is deliberately dropped; T3 is not required.

### 5.2 Checker (normative, independent)

`checker/sumo_check.py`: Python standard library only, no Go imports, no engine imports, no subprocesses (I13).

```
check(bundle) -> {valid, reasons[], status}
 1 require canonical(parse(bytes)) == bytes            else nonCanonicalInput
 2 verify bundle.id, proof.id                          else hashMismatch
 3 verify every node.id; reject duplicate ids          else hashMismatch
 4 order nodes topologically; reject cycles            else cycleDetected
 5 resolve context: claims, rules by ruleId, limits,
   evaluatedAt, semanticsVersion                       else ruleMissing/pinMismatch
 6 per node:
     axiom   : fact in claim; recompute factHash
     rule    : rule present; bindings ground it; premises resolve;
               recompute head
     builtin : re-execute under budget; verify witnesses; compare result
     naf     : every cited claim's completeFor contains the family; the
               cited claims share artifact/versionToken and cover the family;
               sensorGrade artifact/sealed; band fresh as of evaluatedAt;
               atom absent from every cited claim; the cited set equals every
               bundle claim owning the family, else familyIncomplete
     absent  : as naf, for the atom's family
     refute  : valid rule instance; failedPremise resolves to a false
               or refuted child
     blocked : the named family is genuinely missing/stale/unsupported
 7 for a `clear` claim: enumerate instances (§4.3) and require one
   refute per instance, ids sorted                   else refutationIncomplete
 8 recompute status; compare with the claimed status  else statusMismatch
 9 enforce node/byte budgets                         else resourceLimitExceeded
```

- Under rlimits (memory and CPU) in gate/CI contexts; logical budgets alone do not bound the process (I13).
- Mode S: no signatures. `federate`: a pure-Python ed25519 verify over the bundle id; never `ssh-keygen` (I13).
- A well-hashed but semantically wrong proof is refused at 6–8; that is the trust anchor (I10).

### 5.3 Evidence bundle (I1)

```json
{"v":"sumo-bundle/1","id":"sha256:...",
 "semanticsVersion":"sumo-sem/1",
 "proof":{...},"claims":[{...}],
 "policies":[{"id":"sha256:...","rules":[...]}],
 "context":{...},
 "checker":{"name":"sumo-check","version":"0.1.0"},
 "sig":null}
```

- `id = hash("sumo-bundle", canonical(bundle without id and sig))`.
- `sumo bundle PROOF|VERDICT > bundle.json`; `sumo check bundle.json` is fully offline: no store, no claim/policy flags, no network.
- The bundle is the product artifact: attach it to a build, a release or a CI run. Mode C signs `bundle.id`; CI re-checks it instead of re-running the gate (I3).
- A signed bundle is the CI job: `sumo cicheck bundle.json --pubkey ci.pub` verifies id, signature and checker result.

### 5.4 Cross-checking

- T1 = same status **and** same findings set (sorted by `findingId`) on the `core` partition; both proofs must validate in the Python checker (B4). "Same load-bearing fact set" is undefined and withdrawn.
- T2 = same engine, same inputs, same `evaluatedAt` ⇒ identical bytes, twice.
- T3 = not a gate. Two engines may optionally declare byte identity.

---

## 6. Policies, repairs, feeds

### 6.1 Policy object

```lisp
(policy NoFirewallAllowance
  (finding violation)                      ; reserved relation, optional (default violation)
  (rule
    (=> (and (declaredService ?svc ?svcPath)
             (declaredRunning ?svc ?svcPath)
             (portDeclared ?svc ?port ?portPath)
             (firewallTcpOption ?fwPath)              ; positive: binds the repair path
             (not (firewallTcpAllowed ?port ?fwPath))) ; EDB negation
        (violation ?svc NoFirewallAllowance)))
  (repair (appendOption ?fwPath ?port)))
```

- The finding subject is the resolution's first head argument; `subject` is **not** policy metadata (B6).
- A policy with no repair still yields a finding; `sumo plan` then returns `noEdit(reason)`.
- Parameterized templates live in `policies/templates/` (firewall, secrets, licenses, CVE severity, drift); `sumo policy new --template` and `sumo policy test` are part of M1 (I16).

### 6.2 Findings

One `violation` atom = one finding. `findingId = hash("sumo-finding", canonical(finding without id and status))` (status is mutable metadata); repairs cite `findingId` (G1). Findings are monotone: a stale witness makes the finding `historical`, never absent.

### 6.3 Repairs (ranked by blast radius, not edit count)

- v1: `setOption`, `appendOption`, `setImage`.
- A repair is instantiated from the proof bindings, rendered by the lens, then **re-lifted and re-gated with the whole policy set** (B6). It is `verified` only if the target finding is discharged **and no new finding appears**. This is the regression check, and it is where the ranking data comes from.
- Rank: (new findings, affected facts re-lift diff, edits, policy order, path). "Fewer edits" alone is degenerate when every repair is one edit (I9).
- `discharges[]` lists every `findingId` the edit discharges; one `appendOption` can discharge several port findings, and the example shows it (§A).

### 6.4 Packs

- Content-addressed set of policies, declarations and feeds.
- Duplicate `policyPin` with a different body ⇒ `policyConflict`; constraints are conjunctive; values compose by most-restrictive-wins; no cross-pack override in v1.
- A pack is untrusted input: size/depth limits and budget checks apply before evaluation.

### 6.5 Relaxation and opt-down (S7)

- `(relax P R author reason expiry)` yields `P@R` with a new `policyPin`; the verdict displays `pass(P@R)`/`clear(P@R)`, never unqualified.
- **Mode S has no keys**, so an unsigned opt-down is recorded as `verdict.relaxations[] = {author:"local", reason, expiry, signed:false}` and can only produce `clear`, never `pass`.
- Mode C/F require a signature over the opt-down; an unsigned opt-down there is `relaxationInvalid`.
- An expired relaxation is ignored; the suppressed finding becomes current again.
- A relaxation without author, reason or expiry is `relaxationInvalid`.

### 6.6 Feeds

```
(feed osv (pin "sha256:...") (feedTimestamp 1764000000) (maxAge 86400))
```

- `feedAge = evaluatedAt − feedTimestamp`; `feedAge > maxAge` ⇒ `staleKnowledge`: evidence survives, compliance is `unknown`, findings remain valid.
- A `pass` that depends on a feed needs a signed opt-down (Mode C/F) or is refused.
- `verdict.relativeTo = {feed:{pin,age}, evaluatedAt}`; an absolute "no known CVE" claim is `absoluteClaim`.

### 6.7 Vacuity, `why-not` and evidence repairs (I6–I8)

- **Vacuity:** `lint` and `gate` warn `policyMatchedNothing` when a policy's head predicate has zero candidate instances (computable from `describe()` families). `gate` prints it even in findings-first mode; a typo'd predicate must never look like a clean result (I6).
- **`why-not`:** `sumo why-not GOAL` renders the refutation root: failed instances, the failing premise, and the blocked/absent family. It is the debugging surface for `clear`/`unknown` (I16).
- **Evidence repairs:** every `unknown` code maps to the cheapest evidence upgrade — `observationNotSealed` → "observe with privilege / attest a snapshot", `staleEvidence` → "re-lift or refresh feed", `feedPinMissing` → "pin the feed". `sumo gate` prints them; they are the dual of config repairs (I7).

| Code | Evidence repair |
|---|---|
| `observationNotSealed` | run `sumo observe --seal` (systemd snapshot token) |
| `staleEvidence`, `expiredEvidence` | re-lift the source; re-observe |
| `feedPinMissing`, `feedUntrusted` | pin/authorize the feed |
| `familyIncomplete` | lift the missing family, or narrow the cell |
| `resourceLimitExceeded` | narrow the cell / raise the logical budget |

---

## 7. Store

```
.sumo/objects/<kind>/<sha256>.json   # canonical objects
.sumo/index.jsonl                   # one line per object
.sumo/refs.json                     # latest object per key
.sumo/LOCK                           # single-writer lock
```

- **Durability (P4):** write object to a temp file → `fsync` → `rename` → `fsync(dir)`; append index line → `fsync`; rewrite `refs.json` via temp + rename. One writer at a time (`flock`); a torn trailing index line is skipped on read, and the index is rebuildable from objects (`sumo store fsck`).
- Append-only, deduped by id. `sumo store add|list|show|export|fsck`.
- A snapshot is `{ids, hashes}`; no manifest format, no gossip. SQLite is an optional index, never the contract.
- **Memoization (I4):** the store caches lift results keyed by the evaluation-closure hash and verdicts keyed by `(claim ids, policyPin, profile, limits, semanticsVersion, evaluatedAt)`. Since `evaluatedAt` is pinned, a cache hit is exact; "re-check later" means verify as-of plus advisory staleness.

---

## 8. CLI

```
sumo lift nixos|oci --config FILE [--json]
sumo ask GOAL [--claim FILE] [--policy FILE] [--profile P] [--cell C] [--evaluated-at T] [--json]
sumo check PROOF|BUNDLE [--store PATH] [--json]
sumo bundle PROOF|VERDICT [-o FILE]
sumo cicheck BUNDLE --pubkey KEY [--json]
sumo explain PROOF|BUNDLE [--json]
sumo why-not GOAL [--claim FILE] [--policy FILE] [--json]
sumo plan GOAL [--claim FILE] [--policy FILE] [--json]
sumo gate --config FILE --policy FILE [--json]
sumo store add|list|show|export|fsck
sumo status [--json]
sumo version
```

- Exit codes: `0` clear/pass, `1` violation, `2` unknown/unsupported, `3` error.
- `--json` stable; `--evaluated-at` defaults to the intake clock and is pinned in the proof.
- **Migration mapping (P3).** Existing verbs are not silently removed; each maps with a shim for one release:

| Old | New |
|---|---|
| `guard` | `gate` |
| `repair` | `plan` → `apply` (control) |
| `refresh` | `lift`/`observe` + `store add` |
| `pack` | `store export` |
| `audit` | `bundle` + `check` |
| `caps`, `closure`, `whatif`, `drift`, `dashboard` | `status --json`, `why-not`, `explain` |
| `policy show` | `status --json` (policy pins) |
| `--facts`, `--rules` | `--claim` (imported as a fixture claim) + `--policy` |
| `fmt`, `lint` | `lint` profile |

`demo/run`, `tools/tour-session.sh` and the TUI are updated in M0b; the `demo/run` diff is reviewed, and a large diff is expected and budgeted.

---

## 9. Platforms

### 9.1 Adapter contract (five verbs)

| Verb | Signature | Effect | Contract |
|---|---|---|---|
| `describe` | `() → {name, version, profiles, families, sensors}` | pure | identity, profiles, families, sensor grades |
| `lift` | `(source) → Claim` | pure | deterministic; provenance on every fact |
| `observe` | `() → Claim` | effectful | facts + `sensorGrade` + `window` + `versionToken` |
| `edit` | `(fact) → Patch` | pure | one edit, native syntax |
| `rebuild` | `(patch) → Result` | effectful | native actuation; prior-state handle |

`gate`, `export` and `apply` are kernel/store/control, not platform verbs. Levels: L0 `describe,lift`; L1 `+observe`; L2 `+edit`; L3 `+rebuild`. An unsupported verb returns `unsupported(code)`.

### 9.2 NixOS

- `lift`: evaluate the configuration to JSON, emit `declared` facts with option-path provenance through `reasoner/lift-config.nix` (`declaredService`, `portDeclared`, `listenerDeclared`, `firewallTcpAllowed`, `licenseOf`, …, as implemented today).
- `observe`: `systemctl`, `/proc`, `ss`; emitted facts carry `sensorGrade = scan`, or `sealed` when a **snapshot token** exists. The sealed model is the one `reasoner/drift.nix` already implements: `snapshot` + `attests(artifactHash, expiry)` + `completeFor(family, snapshot)`. Map: `snapshot` → `versionToken`, `attests.expiry` → `ttl`, `observedAt` → snapshot time. **No new invention is needed (B7).**
- `edit`: one-option patch; M0b writes a patch file, a human applies it.
- `rebuild`: `unsupported(rebuildNotImplemented)` in v1.

### 9.3 Engines

| Engine | Role | Profile |
|---|---|---|
| Go `sumo` | reference engine, stdlib only | `core` |
| Nix `datalog.nix`, `reasoner/*.nix` | frozen `lint` pre-gate and conformance oracle | `lint` |
| anything else | admitted only by conformance | declared |

The Nix engine is **not extended**. New semantics go to Go. Where the Nix engine cannot express a status (it has no `clear`/`unknown` distinction in places), the compatibility wrapper maps: no finding → `clear`.

### 9.4 Doors: eval-time refusal is the headline (I2)

| Stage | Mechanism | What it can claim |
|---|---|---|
| eval (pure Nix) | `reasoner/config-gate.nix` (`lint`) | parse, arity, simple checks; **no full semantics** |
| build (derivation) | `system.checks` runs `sumo gate`; the proof is a build input | full `gate`; a contradicting config **has no derivation** |
| distribution | the proof is a `/nix/store` path, **substitutable via a binary cache** | gate proofs shared and re-checked, SLSA-style |
| CI | `sumo cicheck bundle.json` | tamper-evident re-check without re-gating (Mode C) |

A config that fails policy cannot be built, because `system.checks` fails before the system closure is realized. Import-from-derivation is **not** required, which is why this door works on this kernel today. Pure-eval refusal by IFD remains a goal, not a v1 claim; its kill criterion is measurable (§16).

### 9.5 Lens laws (weakened, S13)

`lift(edit(a, δ)) = patch(lift(a), δ)` is false for NixOS: one option edit can move many facts through `mkIf`, defaults and imports. v1 requires:

- **source-byte locality:** the diff touches only the declared region;
- **deterministic re-lift:** same source ⇒ same claim id;
- **regression check:** re-gate the whole policy set, no new findings (§6.3).

Canonical round-trip (`parse(print(t)) = t`) is kept for terms only. `export` is unsigned, deterministic, pin-only; the SDK signs; the platform never holds a peer key; a gate that reads the network fails its negative test.

### 9.6 Domains

v1: NixOS (L2), OCI (L0/L1). Later: k8s, Graal, Linux, CI, Maven, Terraform, dbt, OpenAPI, git, env, IAM. Each supplies `describe`, `lift`, optional `observe`/`edit`/`rebuild`, and a conservative extension.

---

## 10. Coverage (`pass`)

`pass` is optional and is the only compliance claim.

```
closure(P):
  R := rules reachable from the finding head
  F := { family(q) | q a predicate in R, q not a builtin }
       ∪ { family input of count/licensePolicyCheck in R }        # builtin families
  return F
```

Discharge for cell `S` requires all seven:

| # | Condition | Code on failure |
|---|---|---|
| 1 | **scope cover:** every family in `closure(P)` is owned by a claim covering `S` | `coverageNotDischarged` |
| 2 | **family attestation:** every scope owning a family attests it in `completeFor` | `familyNotAttested` |
| 3 | **sensor grade:** `artifact` or `sealed` | `sensorGradeInsufficient` |
| 4 | **inventory:** `inventoryFor(subjectClass)` is complete and enumerable | `domainNotEnumerable` |
| 5 | **exclusive ownership:** one owner per `(scope,family)` in `peers.json`, key pinned, claim fresh, no conflicting owner | `ownerNotExclusive` |
| 6 | **freshness:** every claim fresh as of `evaluatedAt` | `staleEvidence` |
| 7 | **knowledge:** feed pin present, `feedAge ≤ maxAge` | `staleKnowledge` |

- Conditions 1 and 2 are **opposite directions**: "someone covers S" vs "the owner attests the family". They are not the same relation reversed (S6/G).
- No epochs or revocation (non-goals). Ownership and keys replace them.
- `fraction = {num, den}` integers; exact `pass` iff `num == den`. No floats (canonical JSON is integers-only).
- `coverage.id = hash("sumo-coverage", canonical(report without id))`; `Verdict.support.leaf` uses it when the status is `pass`.
- `cell` is bounded by `maxSubjects`; exceeding it is `cellTooLarge`.
- A fleet query returns findings, the fraction, and `unknown(fleetScopeNotBounded)`, never a fleet `pass`.
- **Kill refinement (I8):** if discharge is intractable, keep coverage **reporting** (`fraction`, missing families, gaps) even if the `pass` constructor dies. "80% covered, here is what is missing" is useful without a compliance claim.

---

## 11. Federation (`federate`, demand-gated)

HTTP+JSON only.

| Endpoint | Payload | Response |
|---|---|---|
| `POST /v1/hello` | `{instance, profiles, pins}` | `{accept, profiles, pins}` |
| `POST /v1/claim` | signed `Claim` | `{accepted, grade, reasons}` |
| `POST /v1/ask` | `{goal, scope}` | `Verdict` + proofs, or `REFUSE` |
| `GET /v1/proof/{id}` | — | `Proof` |
| `GET /v1/claim/{id}` | — | `Claim` |

- **Envelope (S11):** `{v, id, kind, from, peer, scope, seq, hash, sig, body}`; `seq` is a per-`(scope,family)` high-water mark (a content hash alone lets an in-TTL stale claim resurrect). HELLO must match `wire` and `semanticsVersion`; policy pins may differ per ASK (`pinMismatch` only when an ASK's pin is unresolved).
- REFUSE maps to HTTP: `429` quota, `409` conflict/seq, `403` authorization, `400` schema.
- The `absent` tuple is **removed** as a public noun: absence is `Claim.completeFor` + `snapshot` (S11).
- Identity: `instanceId`/`peerId` are key hashes; `peers.json` pins keys and scopes; no TOFU; no epochs/revocation in v1.
- Intake: canonical bytes → hash → signature → scope/family authorization → freshness → re-check. A remote proof that validates is `proved`; otherwise `believed`; a stale one is historical; a partition is `unknown(scopeUnavailable)`.
- **Residual risk (P6):** an authorized peer can sign a false `completeFor` and produce a false `clear`. V1 guards `pass`; V2 guards `clear`. Mitigation: high-stakes absence policies set `requireGrade {kind:"support",value:"proved"}` (requires a proof of completeness), plus corroboration by a second owner. This is stated, not fixed.
- **Mode C is the real adopter (I3):** one owner, CI re-checks the developer's bundle. That exercises signing, intake and refusal with obvious value (fast CI, tamper-evident pipeline) and does not need cross-org policy exchange.

---

## 12. Control (`control`, demand-gated)

```
sumo apply PATCH --dry-run
sumo apply PATCH
```

**The tick is M3, not M8.** `observe → freshness filter → derive → compare(declared, observed) → journal → publish` runs today without actuation: the SDK owns the tick, platforms supply sensors, and NixOS declared-vs-observed is the first instance (`reasoner/drift.nix`). That is why `unit/metavisor` is a core test while `apply` stays demand-gated.

States: `VERIFY → APPLY → POST_VERIFY → SETTLED`; failure: `REFUSED | ABORTED | ROLLED_BACK | NEEDS_OPERATOR`.

- `expectedHash` covers the **evaluation closure** (source bytes + `flake.lock` narHash + Nix version + module paths), not one file (S12/B5). Mismatch ⇒ `preconditionDrift`.
- `patchId` is the idempotency key; re-delivery replays the recorded result.
- Journal is append-only **before** the effect. POST_VERIFY compares the declared re-lift claim id **and** the observed state claim id with the prediction; divergence ⇒ rollback where supported, else `NEEDS_OPERATOR`.
- Crash at APPLY: re-lift and compare; if the effect is not idempotent, ambiguity ⇒ `NEEDS_OPERATOR`, never success.
- `nixos-rebuild --rollback` does not undo activation side effects; platforms declare `rollbackUnsupported` honestly (`rollbackUnsupported`), and v1 applies local patches only.

---

## 13. Conformance

### 13.1 Test partition (B3)

`run-tests.sh` has 27 test files, plus 3 smoke scripts and the README check. The partition is normative; the Go gate is **11 core tests**, not 27.

| Partition | Tests | Engine |
|---|---|---|
| **core** (11) | `rules`, `unit/stratify`, `unit/builtins`, `unit/lift-config`, `unit/drift`, `unit/repair`, `unit/diag`, `unit/runtime-policy`, `unit/metavisor`, `unit/synthesize`, `unit/relax` | Go + Python checker |
| **full** (7) | `unit/wfs`, `unit/congruence`, `unit/equivalents`, `unit/temporal`, `unit/soft-rules`, `unit/existentials`, `unit/disjunctive` | frozen Nix engine; Go later (`full`) |
| **nix-only** (9) | `default`, `bags`, `decide`, `hf`, `org`, `pyai`, `ingest-smoke`, `ingest-report`, `proof-check` | Nix only (ontology/corpus/imports; `proof-check` is the legacy comparator) |
| infra (4) | `metavisor-smoke`, `cache-smoke`, `sumo-facts`, README check | both |

- The M1 gate: **11 core tests on Go, 27 on the frozen Nix engine.** The full set never runs on Go in v1.
- Two core tests change vocabulary, not strength: `unit/drift` maps legacy `pass` → `clear` (drift has no coverage, so `pass` is impossible), and `rules` maps the `policyViolation` alias to `violation`. No assertion is dropped.
- `builtins` stays core because the comparison builtins are v1 (§3.4).

### 13.2 Vectors

```json
{"id":"core/clear-refuted-001","profile":"gate","semanticsVersion":"sumo-sem/1",
 "claim":{"file":"corpus/claims/firewall-5432.json"},
 "policy":{"file":"policies/firewall.kif"},
 "goal":["violation",["sym","services.postgresql"],["sym","NoFirewallAllowance"]],
 "expect":{"status":"clear","reasons":[],"proofRoot":"sha256:..."}}
```

- Every section has ≥1 vector; every reason code has a positive and a negative vector; every bug fix adds a vector.
- Vectors are pinned by `corpus/pins.json`.
- **Tamper vectors re-hash (I10):** mutate a fact, premise or binding, recompute **all** node ids and the proof id, and require the checker to refuse at steps 6–8. Naive tamper (unchanged ids) only tests step 2 and is insufficient arithmetic.

### 13.3 CI gates

- `go test ./...`, `go vet ./...`.
- `./conformance/run --suite slice,core,proof,gate`.
- 11 core tests pass on Go; 27 on Nix; T1 on `core`; T2 twice with a fixed `evaluatedAt`.
- Go parser output equals `lib/kif.nix` on the 5,505-form corpus. Parser oracle: **`lib/kif.nix`**. Root `kif.nix` is the older 37-line copy and still has six importers (`cli.nix`, `decide.nix`, `tq.nix`, `default.nix`, `policy/build-gate.nix`, `lib/kif-diag.nix`); M1 redirects them, then deletes the root copy.
- Python checker: 0 Go imports; 4 tamper variants fail; re-hashed tamper vectors fail.
- Fuzz parser, DAG checker, budget escape; no false `clear`.
- `./demo/run` diff reviewed; `./tools/check-readme.sh`; `./tools/check-appendix.sh`.

### 13.4 Differential and metamorphic testing (I11)

- `tests/differential/`: a naive Python evaluator, **test-only**, importing neither engine, run against random stratified programs (facts + rules + EDB-NAF + builtins + taxonomy). Not the checker.
- Metamorphic properties: claim-order permutation invariance; irrelevant-fact invariance; consistent symbol renaming; duplicate-fact idempotence.
- The 5,505 forms test parsing; these test *semantics*. Fixed corpora alone do not.

### 13.5 External corpus (I12)

`sumo.tests` holds 84 `.tq` files. Adopt the core-compatible subset as T1 vectors and publish the rest as the **capability atlas** (which features are unsupported, with codes). The atlas is generated by a script, so counts cannot drift (G9).

### 13.6 Threat model and quotas

- Untrusted KIF/JSON/proof: depth bombs, cyclic DAGs, quadratic joins, budget escapes, false `clear`. Defenses: canonical-only acceptance, hard budgets, independent refutation enumeration, sandboxed checker.
- Per-peer quotas (Mode F): 1 MiB/s, 8 MiB burst, 100 claims/s, 1 GiB store; excess ⇒ `quotaExceeded` + REFUSE.
- Hash agility: SHA-256 only in v1; a hash break requires a `semanticsVersion` bump and an N-1 path.

### 13.7 Simulator and scenes

`sim/`: single-threaded event loop, logical clock, seeded PRNG — partition, delay, reorder, duplicate, lie, pin mismatch, crash at APPLY. V1/V2 must hold under every explored schedule; equivalence is on answers, not bytes.

Scenes: 01 proof + re-hashed tamper; 02 capability atlas; 03 breadth; 04 crosswalk nulls; 05 gate + relaxation; 06 two instances (Mode C: CI re-check); 07 three platforms, one core policy.

### 13.8 Scale probe

Before the Go kernel: `bench/probe` over 10⁵ facts / 10³ subjects; transitive closure out-degree 3 depth 5; 10³ artifacts × 10⁵ advisories; 10⁴-node proof check; 10³ subjects × 4 families discharge. Miss ⇒ shrink the query model (scope-bounded closure, indexed joins, smaller cells) before the kernel. Budgets are set from measurement, in logical units (§2.5).

---

# Part II — Plan

## 14. Plan: milestones

No time estimates. Every milestone ends with a command.

### M0a — Fixture slice (reduced scope)

**Goal.** JSON claim fixture → `ask`/`check`/`explain`/`status`/`version`, EDB-NAF, one policy, no repairs, no lift.

- `go.mod`; `cmd/sumo`; stdlib only.
- `internal/term`, `internal/kif`, `internal/engine`, `internal/proof`, `internal/verdict`.
- `checker/sumo_check.py` (fixture only) + bundle.
- Vectors: derived, refuted, blocked, unstratifiable, `nafOverIdb`.

**Acceptance**

```console
$ sumo ask '(violation "services.postgresql" NoFirewallAllowance)' --claim fixtures/claim.json --policy policies/firewall.kif > /tmp/verdict.json
$ sumo bundle /tmp/verdict.json > /tmp/bundle.json && sumo check /tmp/bundle.json
$ ./conformance/run --suite slice
```

**Kill.** If the refutation proof cannot be checked within budget on a 3-rule policy, the sound-`clear` design is wrong; stop and ship findings-only (`clear` unavailable, `unknown(notImplemented)`).

### M0b — NixOS lift, gate, plan

**Goal.** Real config → claim → finding → proof → repair; drift.

- `platforms/nixos/lift` (through `reasoner/lift-config.nix`), `observe`, `edit` (patch file).
- `gate`, `plan`, `lift`, `store add`.
- `sumo gate` exit codes; `demo/` scenes 01–05.
- Drift acceptance: `scan` stop ⇒ `unknown(observationNotSealed)`; sealed snapshot ⇒ `drift` finding; rogue listener ⇒ finding (B7).

**Acceptance**

```console
$ sumo gate --config examples/nixos/configuration.nix --policy policies/firewall.kif
$ sumo plan '(violation "services.postgresql" NoFirewallAllowance)'
$ ./demo/run
```

**Kill.** If lift output is not stable across runs at a pinned nixpkgs, fall back to the hand-written claim fixture; the adapter must not block the proof.

### M1 — Core hardening and the test gate

**Goal.** Go is the reference for `core`; the partition is enforced.

- Canonical JSON + shared Go/Python vectors; domain separation; hash vectors.
- Stratification (correct direction), EDB-NAF admission, aggregate edges, budgets.
- Parser fuzz; well-formedness rules 1–10.
- **11 core tests pass on Go; 27 on Nix**; T1 on `core`; T2 twice.
- Parser oracle check against `lib/kif.nix` on the 5,505-form corpus.
- Closed reason-code registry lint; `policyMatchedNothing` warnings.
- Policy templates + `sumo policy new|test`.
- `sumo status --json` (profiles, pins, semanticsVersion, evaluator closure).

**Acceptance**

```console
$ go test ./... && go vet ./...
$ ./conformance/run --suite core
$ ./run-tests.sh                      # 27 on Nix; 11 of them on Go
```

**Kill.** If a core test needs `full` semantics, the partition is wrong: move the test, not the semantics.

### M2 — Proofs, checker, bundles

**Goal.** Any valid proof; re-hashed tamper refused; checker independent; bundle self-contained.

- Node kinds incl. `refute`/`absent`; refutation enumeration in the checker.
- `bundle`, `check`, `cicheck`, `explain`, `why-not`.
- Tamper suite: unchanged-id **and** re-hashed variants.
- Differential + metamorphic suites.
- Checker under rlimits; pure-Python ed25519.
- T1/T2 gates; `context` pins; `evaluatedAt` vectors.

**Acceptance**

```console
$ ./conformance/run --suite proof
$ sumo check /tmp/tampered.json      # fails, semantic code
$ sumo check /tmp/bundle.json        # offline, no store
```

**Kill.** If the checker needs engine code to verify `clear`, the refutation design failed: restrict `clear` to `violation`-shape policies or drop `clear` to `unknown`.

### M3 — Gate, repairs, drift, eval-time door

**Goal.** `sumo gate` on a real config; regression-checked repairs; `system.checks` door.

- Metavisor tick: observe → freshness → derive → compare(declared, observed) → journal → publish.
- Repair ranking by blast radius; `discharges[]`; `noEdit`.
- Full-policy-set re-gate for every repair; `verified` vs `proposed`.
- Drift: sealed snapshot mapping (`snapshot`/`attests`/`completeFor`).
- `system.checks` integration; proof as a store path; cache substitutability demo.
- Scenes 01–05 byte-stable.

**Acceptance**

```console
$ sumo gate --config examples/nixos/configuration.nix --policy policies/firewall.kif
$ nix build .#checks.x86_64-linux.policy      # fails on a violating config
$ ./demo/run
```

**Kill.** If `system.checks` cannot consume the proof without IFD, ship the CI door and retitle the headline honestly.

### M4 — Coverage and `pass`

Seven conditions (§10), builtin families in `closure(P)`, `{num,den}`, bounded cells, fractional fleet answers, `inconsistentPolicy`. Kill: tractability fails ⇒ coverage reporting without `pass` (I8).

### M5 — Store, memoization, dashboard

Durability order, lock, fsck, snapshots; lift/verdict caches keyed as in §7; TUI reads `--json`.

### M6 — Second adapter (OCI)

L0/L1, `licenseOf` from labels/SBOM, one core policy unchanged, LOC reported. Kill: engine change required ⇒ the adapter contract is wrong.

### Demand-gated appendix: M7 federation, M8 control

Moved out of the spine (I3): build only when a concrete adopter exists — the first is CI re-checking a developer bundle (Mode C). M8 waits for a real actuation requirement.

---

## 15. Requirements (52)

Generated into the doc from `corpus/reqs.json` so counts cannot drift (G9).

| Id | Requirement | Milestone | Usable form |
|---|---|---|---|
| R-01 | canonical JSON bytes | M1 | `sumo check`, vectors |
| R-02 | KIF surface parser | M0a | `sumo ask` |
| R-03 | fact/node/claim/proof/verdict hashes | M0a | `sumo check` |
| R-04 | FactMeta with provenance, family, sensorGrade | M0b | `sumo explain` |
| R-05 | Claim with `completeFor`, snapshot, chunking | M0a | `sumo bundle` |
| R-06 | proof DAG, any valid proof | M0a | `sumo ask` |
| R-07 | five statuses, exit codes | M0a | CLI |
| R-08 | normalization + rules 1–10 | M1 | parser rejection |
| R-09 | closed builtin list | M1 | `unit/builtins` |
| R-10 | stratification, correct direction | M0a | `unstratifiable` |
| R-11 | fixpoint with EDB-NAF | M0a | `sumo ask` |
| R-12 | `naf` basis and checker verification | M2 | `proof` suite |
| R-13 | refutation proof for `clear` | M2 | `proof` suite |
| R-14 | logical budgets | M1 | `resourceLimitExceeded` |
| R-15 | `evaluatedAt` pins freshness | M2 | freshness vectors |
| R-16 | independent Python checker | M2 | `sumo check` |
| R-17 | re-hashed tamper refusal | M2 | `proof` suite |
| R-18 | T1 = status + findings, both proofs valid | M2 | CI |
| R-19 | T2 byte stability | M2 | CI twice |
| R-20 | policy object, finding relation, no `subject` field | M0b | `sumo gate` |
| R-21 | monotone findings, historical band | M2 | feed suite |
| R-22 | repairs ranked by blast radius, `discharges[]` | M3 | `sumo plan` |
| R-23 | NixOS lift | M0b | `sumo lift nixos` |
| R-24 | NixOS observe + sealed snapshot mapping | M3 | `sumo gate` |
| R-25 | NixOS edit (patch file) | M3 | patch |
| R-26 | store objects + JSONL + fsync order + lock | M5 | `sumo store fsck` |
| R-27 | deterministic export, pin-only | M5 | negative network test |
| R-28 | editor/dashboard reads `--json` | M5 | TUI |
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
| R-48 | evidence bundle, offline check | M2 | `sumo cicheck` |
| R-49 | vacuity warnings + `why-not` + evidence repairs | M1 | `lint`, `why-not` |
| R-50 | memoization keyed by closure/verdict inputs | M5 | cache tests |
| R-51 | differential + metamorphic suites | M2 | `conformance --suite diff` |
| R-52 | cap the proof bytes and enforce iterative topo sort | M2 | `proof` suite |

---

# Part III — Rationale

## 16. Risks and kill criteria

| Risk | Signal | Response |
|---|---|---|
| Go port diverges from Nix | a core test fails; T1 fails | keep Nix; ship `lint`/`explain` only until parity |
| Refutation too expensive | `clear` hits `refutationInstances` | larger budget; narrow policy shape; or `unknown` |
| NixOS lift brittle | claim id changes across runs | JSON fixture; fix adapter; never fake determinism |
| NixOS eval-time door impossible | `system.checks` cannot consume the proof | ship the CI door; retitle the headline |
| NAF over IDB demanded | a real policy needs it | refuse with `nafOverIdb`; `full` only with witnesses |
| Coverage intractable | probe misses budget | coverage reporting; drop `pass` |
| Second adapter needs engine change | OCI needs new semantics | adapter contract is wrong; redesign |
| Checker not independent | imports Go or engine code | shrink the proof format |
| Canonical bytes diverge | Go ≠ Python | shared vectors; restrict further |
| Federation has no adopter | no cross-owner exchange | skip M7; Mode C only |
| Apply ambiguous | crash at APPLY | `NEEDS_OPERATOR`, never success |
| IFD-based eval refusal | eval time explodes | not a v1 claim; CI door only |

**Global kill:** if the vertical slice cannot produce a finding, a proof and a repair on a real NixOS config, the certificate thesis is wrong. Stop; keep the current `sumonix` loop.

---

## 17. Honest limits

- `clear` is not `pass`; most gates return `clear` or a finding.
- A bundle proves the verdict **relative to the claims it carries**; claim-set completeness is a separate trust decision, not a property of the proof.
- `pass` is rare: bounded cells, sealed sensors, pinned feeds, exclusive owners.
- Plain-Linux absence is unattainable with `ss` alone; findings work, `pass` does not.
- Knowledge is relative to a pin and an age as of `evaluatedAt`; absolute claims are non-conformant.
- An authorized peer can still sign a false `completeFor`; `clear` carries that residual risk (§11).
- Crosswalks are lossy; unmapped terms are `null`.
- The Nix engine is a pre-gate and an oracle, not the reference engine.
- Coverage may be intractable; reporting survives, `pass` may not.
- Rollback is not universal; unsupported platforms return `NEEDS_OPERATOR`.
- IFD-based eval refusal is a goal, not a claim.

---

## 18. Open items

1. **Licensing (P5).** Go binaries are statically linked by default, so LGPL-2.1 §6 relinking obligations need explicit analysis for the combined work (distribute source + build scripts + object files, add a linking exception, or obtain review). Not legal advice; the TODO9 rationale was incomplete. Owner: maintainer; required before the first binary release.
2. **NixOS eval door.** `system.checks` is the v1 mechanism; pure-eval refusal by IFD is deferred with a measurable kill criterion.
3. **Hash agility.** SHA-256 only; a break requires `semanticsVersion` N-1 handling.
4. **Checker runtime costs.** Refutation enumeration is bounded; publish measured costs per policy shape.
5. **SUMO corpus licensing.** Atlas publication must respect the SUMO license before shipping vectors.

---

## Appendix A — Worked example (generated, consistent)

**Configuration** (`examples/nixos/configuration.nix`)

```nix
{ ... }:
{
  services.postgresql.enable = true;             # port 5432 (declared)
  networking.firewall.allowedTCPPorts = [ 80 ];  # 5432 absent
}
```

**Policy** (`policies/firewall.kif`)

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

**Claim** (abridged; `id` = claim hash)

```json
{"v":"sumo-claim/1","id":"sha256:CLAIM","scope":"host:web-1",
 "facts":[
  {"pred":"declaredService","args":[["sym","services.postgresql"],["sym","services.postgresql"]],
   "meta":{"source":"declared","lens":"nixos","provenance":"services.postgresql.enable",
     "scope":"host:web-1","family":"declaredService","sensorGrade":"artifact",
     "window":null,"observedAt":0,"ttl":0,"versionToken":null,"contentHash":"sha256:F1"}},
  {"pred":"declaredRunning","args":[["sym","services.postgresql"],["sym","services.postgresql"]],
   "meta":{"source":"declared","lens":"nixos","provenance":"services.postgresql.enable",
     "scope":"host:web-1","family":"declaredService","sensorGrade":"artifact",
     "window":null,"observedAt":0,"ttl":0,"versionToken":null,"contentHash":"sha256:F2"}},
  {"pred":"portDeclared","args":[["sym","services.postgresql"],["str","5432"],["sym","services.postgresql.port"]],
   "meta":{"source":"declared","lens":"nixos","provenance":"services.postgresql.port",
     "scope":"host:web-1","family":"declaredService","sensorGrade":"artifact",
     "window":null,"observedAt":0,"ttl":0,"versionToken":null,"contentHash":"sha256:F3"}},
  {"pred":"firewallTcpAllowed","args":[["str","80"],["sym","networking.firewall.allowedTCPPorts"]],
   "meta":{"source":"declared","lens":"nixos","provenance":"networking.firewall.allowedTCPPorts",
     "scope":"host:web-1","family":"declaredFirewall","sensorGrade":"artifact",
     "window":null,"observedAt":0,"ttl":0,"versionToken":null,"contentHash":"sha256:F4"}},
  {"pred":"firewallTcpOption","args":[["sym","networking.firewall.allowedTCPPorts"]],
   "meta":{"source":"declared","lens":"nixos","provenance":"networking.firewall.allowedTCPPorts",
     "scope":"host:web-1","family":"declaredFirewall","sensorGrade":"artifact",
     "window":null,"observedAt":0,"ttl":0,"versionToken":null,"contentHash":"sha256:F5"}}
 ],
 "source":{"lens":"nixos","artifact":"sha256:ARTIFACT"},
 "completeFor":[{"family":"declaredService"},{"family":"declaredFirewall"}],
 "snapshot":null,"issuedAt":1765000000,"ttl":0,"sig":null}
```

**Proof** (abridged; every node id is a node hash)

```json
{"v":"sumo-proof/1","id":"sha256:PROOF","status":"violation","root":"sha256:RULE",
 "goal":{"pred":"violation","args":[["sym","services.postgresql"],["sym","NoFirewallAllowance"]]},
 "context":{"profile":"gate","semanticsVersion":"sumo-sem/1",
   "claims":["sha256:CLAIM"],"policies":["sha256:POLICY"],
   "limits":{"proofNodes":50000,"refutationInstances":10000},
   "evaluatedAt":1765000000,"clock":{"maxSkew":300},
   "engine":{"name":"sumo","version":"0.1.0"}},
 "nodes":[
   {"id":"sha256:A1","kind":"axiom","fact":{"pred":"declaredService", "...":"..."}},
   {"id":"sha256:A2","kind":"axiom","fact":{"pred":"declaredRunning", "...":"..."}},
   {"id":"sha256:A3","kind":"axiom","fact":{"pred":"portDeclared", "...":"..."}},
   {"id":"sha256:A5","kind":"axiom","fact":{"pred":"firewallTcpOption", "...":"..."}},
   {"id":"sha256:N1","kind":"naf",
    "atom":{"pred":"firewallTcpAllowed","args":[["str","5432"],["sym","networking.firewall.allowedTCPPorts"]]},
    "family":"declaredFirewall","claims":["sha256:CLAIM"],
    "basis":{"claim":"sha256:CLAIM","family":"declaredFirewall",
      "sensorGrade":"artifact","versionToken":null,"ageAtEval":0}},
   {"id":"sha256:RULE","kind":"rule","rule":"sha256:RULEID",
    "fact":{"pred":"violation","args":[["sym","services.postgresql"],["sym","NoFirewallAllowance"]]},
    "premises":["sha256:A1","sha256:A2","sha256:A3","sha256:A5","sha256:N1"],
    "bindings":{"svc":["sym","services.postgresql"],"port":["str","5432"],
      "svcPath":["sym","services.postgresql"],"portPath":["sym","services.postgresql.port"],
      "fwPath":["sym","networking.firewall.allowedTCPPorts"]}}
 ]}
```

**Verdict**

```json
{"v":"sumo-verdict/1","id":"sha256:VERDICT","status":"violation",
 "goal":{"pred":"violation","args":[["sym","services.postgresql"],["sym","NoFirewallAllowance"]]},
 "findings":[{"id":"sha256:FIND","policy":"NoFirewallAllowance",
   "subject":["sym","services.postgresql"],
   "fact":{"pred":"violation","args":[["sym","services.postgresql"],["sym","NoFirewallAllowance"]]},
   "status":"current"}],
 "coverage":null,"cell":null,
 "relativeTo":{"feed":null,"evaluatedAt":1765000000},
 "support":{"grade":"proved","freshness":"fresh","leaf":"sha256:RULE"},
 "reasons":[],"proof":"sha256:PROOF","proofs":["sha256:PROOF"],
 "repairs":[{"id":"sha256:REP","kind":"appendOption",
   "path":"networking.firewall.allowedTCPPorts","value":["str","5432"],
   "edits":1,"status":"verified","discharges":["sha256:FIND"]}]}
```

**Repair result:** `allowedTCPPorts = [ 80 5432 ]`; re-lift emits `firewallTcpAllowed("5432", …)`; the finding is discharged; the whole policy set is re-gated and produces no new finding; hence `verified`. With 80 kept, no other port finding appears.

---

## Appendix B — Canonical hardening vectors

| # | Case | Expected |
|---|---|---|
| H1 | `9007199254740993` | accepted (int64); Go must not use float64 |
| H2 | `9223372036854775808` | `integerOutOfRange` |
| H3 | `1.0`, `1e3`, `-0`, `+1`, `01` | `nonCanonicalInput` |
| H4 | `{"a":1,"a":2}` | `duplicateKey` (Go and Python) |
| H5 | key order differing from byte order | `nonCanonicalInput` |
| H6 | non-ASCII object key | `schemaInvalid` |
| H7 | `"\u001f"` vs raw control byte | escape required; raw rejected |
| H8 | invalid UTF-8, lone surrogate | `invalidUtf8` |
| H9 | NFC vs NFD input | distinct hashes (no normalization) |
| H10 | `"\\"` | accepted escape (TODO9 list omitted it) |
| H11 | unsorted `completeFor` | `nonCanonicalInput` |
| H12 | duplicate id in `nodes` | `hashMismatch` |
| H13 | cross-type hash reuse (fact bytes as proof) | different hash (domain separation) |
| H14 | 50,001-node proof | `resourceLimitExceeded` |
| H15 | 4 MiB + 1 byte proof | `resourceLimitExceeded` |

---

## Appendix C — Bundle schema

```json
{"v":"sumo-bundle/1","id":"sha256:BUNDLE","semanticsVersion":"sumo-sem/1",
 "proofs":[{ ... }],
 "claims":[{ "v":"sumo-claim/1", "...":"..." }],
 "policies":[{"id":"sha256:POLICY","rules":[{"id":"sha256:RULEID","normalized":{ ... }}]}],
 "context":{ "evaluatedAt":1765000000, "clock":{"maxSkew":300},
   "limits":{ ... }, "source":{ ... },
   "engine":{"name":"sumo","version":"0.1.0"} },
 "checker":{"name":"sumo-check","version":"0.1.0"},
 "sig":null}
```

Rules:

- Self-contained: proofs (one per finding, or one per ground goal), claims, policies, context, semantics version, checker version.
- `id` excludes `id` and `sig`.
- Mode C: `sig` is ed25519 over `id`; the checker verifies with a pinned public key.
- `sumo check bundle.json` and `sumo cicheck bundle.json --pubkey` accept no store, no network, no `--claim`/`--policy` flags.

---

## Appendix D — Revision ledger (TODO9 → TODO10)

**Blockers**

| # | Fix | Section |
|---|---|---|
| B1 | EDB-only NAF (rule 8); `naf` checked against complete families; `clear` needs a refutation DAG enumerated by the checker; blocked ⇒ `unknown`; limit refutation instances | §3.3, §4.2–4.3, §5.2 |
| B2 | `evaluatedAt` pinned; age at intake; no mono-minus-wall clock; staleness truth table; current age advisory | §1.9, §5.2 |
| B3 | test partition (11/7/9); M1 = 11 core on Go; comparison builtins in v1; `ingest-smoke` is nix-only | §13.1, §3.4 |
| B4 | T1 = status + findings + both proofs validate | §5.4 |
| B5 | lift pins the evaluation closure; `context` pins; same config under two pins ⇒ different ids | §1.4, §9.4 |
| B6 | Appendix A config `[ 80 ]`; `appendOption`; regression-checked verification; no `subject` metadata; no `policy#2` | §6.1–6.3, App. A |
| B7 | drift is sealed-snapshot semantics (existing `reasoner/drift.nix`); scan ⇒ `unknown(observationNotSealed)` | §9.2, §14/M0b |

**Semantic bugs**

| # | Fix | Section |
|---|---|---|
| S1 | stratification over outgoing head→body edges, corrected formula, aggregate edges | §4.1 |
| S2 | grammar narrowing + normalization; rule ids stable | §3.1–3.2 |
| S3 | `form` only in facts; head sort check | §1.1, §3.3 |
| S4 | `disjoint` ⇒ `inconsistent/1` ⇒ `unknown(inconsistentPolicy)` | §3.5, §1.7 |
| S5 | ground goals only; open goals findings-only (`proofs[]`) | §4.3, §1.6 |
| S6 | coverage: ownership/keys replace epochs; `{num,den}`; directions 1 vs 2 separated; builtin families in `closure` | §10 |
| S7 | Mode S unsigned opt-down ⇒ `clear` only; Mode C signed; expiry | §6.5 |
| S8 | `naf.basis` (claim, family, sensorGrade, versionToken, age); `blocked` semantics | §1.5, §4.4 |
| S9 | builtin binding modes, error values, semver, range grammar | §3.4 |
| S10 | mixed-scope status join | §1.7 |
| S11 | wire `seq`, HELLO pins, no `absent` noun, HTTP mapping | §11 |
| S12 | `expectedHash` = evaluation closure; POST_VERIFY compares re-lift + observed | §12 |
| S13 | lens law weakened to locality + determinism + regression | §9.5 |

**Model/schema gaps**

| # | Fix | Section |
|---|---|---|
| G1 | `findingId`; repairs cite it | §6.2 |
| G2 | `verdictId`; `support.leaf` defined | §1.6 |
| G3 | axioms embed fact + meta | §1.5 |
| G4 | `completeFor` is metadata; families in App. A; `subject` is a term; core counted 10/10 | §1.3, §3.5, App. A |
| G5 | closed registry incl. `policyConflict`, `relaxationInvalid`, `quotaExceeded`, `versionIncompatible`, `pinMismatch`, `packWindowDivergent` | §1.8, §11, §12 |
| G6 | verb table + old→new mapping | §8 |
| G7 | units and shapes (`{num,den}`, inclusive windows, int64) | §2.5, §10 |
| G8 | `sensorGrade` / `supportGrade` / typed `requireGrade` | §1.2 |
| G9 | requirements and counts generated from `corpus/` | §15 |
| G10 | parser oracle is `lib/kif.nix`; root `kif.nix` still imported by 6 modules, so redirect it in M1 instead of claiming it is dead | §13.3 |

**Canonical bytes**

| # | Fix | Section |
|---|---|---|
| C1 | int64, no float, no `-0`/`+`/leading zeros | §2.1 |
| C2 | duplicate keys rejected in both languages | §2.1, App. B |
| C3 | ASCII keys only ⇒ ordering ambiguity removed | §2.1 |
| C4 | exact escape set incl. `\\`; no normalization; invalid UTF-8 rejected | §2.1 |
| C5 | set-like arrays sorted+deduped; domain separation | §2.1–2.2 |
| C6 | policy pin over parsed rules; rule hashes | §2.3 |
| C7 | RE2 subset; unsupported constructs rejected | §2.4 |
| C8 | logical budgets; proof byte cap; iterative topo sort | §2.5, §5.2 |

**Process**

| # | Fix | Section |
|---|---|---|
| P1 | CI generates Appendix A, lints codes/vectors/verbs | §0.2, §13.3 |
| P2 | M0 split into M0a (fixture) and M0b (lift/gate/plan) | §14 |
| P3 | migration mapping + shims | §8 |
| P4 | store write order, lock, torn lines, fsck | §7 |
| P5 | static-link licensing analysis recorded as an open item | §18 |
| P6 | residual trust risk stated | §11 |
| P7 | no LOC gate; "no engine change" is the adapter gate | §17, M6 |
| P8 | split spec/plan/rationale; the self-check becomes Appendix D plus §16 | Header, App. D |

**Beyond the defects**

| # | Improvement | Section |
|---|---|---|
| I1 | evidence bundle, offline check | §5.3 |
| I2 | eval-time refusal as the headline (`system.checks`) | §0.1, §9.4 |
| I3 | Mode C = CI re-checks the bundle; M7/M8 demand-gated | §11, §14 |
| I4 | memoization keyed by closure and verdict inputs | §7 |
| I5 | claim chunking per family; composed absence | §1.3 |
| I6 | vacuity warnings (`policyMatchedNothing`) | §6.7 |
| I7 | evidence repairs for every `unknown` | §6.7 |
| I8 | M4 kill keeps coverage reporting | §10 |
| I9 | repair ranking by blast radius | §6.3 |
| I10 | re-hashed tamper vectors | §13.2 |
| I11 | differential + metamorphic tests | §13.4 |
| I12 | `sumo.tests` corpus as external vectors | §13.5 |
| I13 | hermetic, sandboxed, pure-Python checker | §5.2 |
| I14 | spec/plan/rationale split; versioned node kinds | Header, §1.5 |
| I15 | blocked-NAF ≠ WFS; monotonicity vs validity; core counted; one core policy on two platforms | §4.4, §3.5 |
| I16 | policy templates + `why-not` + evidence repairs | §6.7 |

---

## Appendix E — Glossary

| Term | Meaning |
|---|---|
| **claim** | facts + provenance about one source, signed in `federate` |
| **proof** | derivation or refutation DAG; any valid DAG accepted |
| **bundle** | proof + claims + policies + context + checker version; self-contained |
| **verdict** | status, findings, coverage, support, reasons, proofs, repairs |
| **clear** | no finding, every absence refuted under complete, fresh, artifact/sealed evidence. Not compliance. |
| **pass** | `clear` + bounded cell + exact coverage + fresh feeds. `pass` profile only. |
| **unknown** | a premise is missing, blocked, stale or over budget |
| **finding** | a derived violation; monotone |
| **historical** | a finding whose witness is stale/expired; still visible |
| **repair** | one lens edit that discharges findings; verified by a full re-gate |
| **refutation** | per-instance failure witness; what makes `clear` checkable |
| **EDB-NAF** | negation only over predicates with no rule head |
| **blocked** | refusal to answer; not WFS |
| **T1/T2/T3** | semantic parity / within-engine byte stability / cross-engine bytes (not required) |

---

## Appendix F — One line

**Findings first. Refutations make `clear` checkable. Any valid proof, an independent checker, a self-contained bundle. One binary that explains a gate and offers a ranked repair — coverage, federation and control as profiles, never as prerequisites.**
