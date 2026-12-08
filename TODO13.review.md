# TODO13.review — review of `TODO12.feedback.md`, and the revision map

**Status.** Non-normative. Reviews the reduction draft (draft 1.0) and records the TODO12 → TODO13 map. The normative text is `TODO13.md`; the wire is `TODO13.protocol.md`; the obligations are `plan/registry.jsonl`.

## 1. Verdict

The draft is **accepted as the plan**, with nine corrections. Its three structural decisions are right and should not be reopened:

1. **DAG-CBOR + CID + CAR closure** replaces fifteen hash domains, the manifest, the bundle layout and the store layout. This is the largest real reduction, and it is sound: domain separation survives as the `domain` inside the hashed bytes (`TODO12.md:120,445`).
2. **`pass` as a certificate, three engine statuses, one freshness interval, derived grades.** Each replaces a taxonomy that TODO12 had to explain repeatedly (`TODO12.md:317–409,940–978`). The interval rule is also a cache fix: TODO12 keyed the reasoning cache on a freshness *band* (`TODO12.md:989`), which is over-keyed once the band is only a display label.
3. **One WASM engine + an independent checker.** This removes the two-engine parity regime, which was the least testable claim in TODO12 (`TODO12.md:780–818`). The checker stays small precisely because proofs are join certificates.

## 2. Defects found, with evidence

| # | Draft 1.0 | Why it fails | TODO13 fix |
|---|---|---|---|
| D1 | `pass` certificate defined as "integer fraction `num/den` over the closure"; the five counting rules are absent | `den` is unimplementable, so `num == den` cannot be checked, so `pass` is a guess. TODO12 defines `den` as population units, `(family, scope)` counted once by five rules (`TODO12.md:951–959`) | `TODO13.md` §3.8 restores the five rules in two lines |
| D2 | refutation compressed to "guard inventory plus per-subject survivors" | the *semi-join* rule is what makes refutation bounded and what `fuel` measures; without it a refutation may be computed by Cartesian product and still be "valid" (`TODO12.md:645–655`) | §3.7 restores semi-join, sorted inventory, sorted survivors, and the certificate shape |
| D3 | R1 says "legacy-27 core partition" | TODO12's partition is 33 `core` + 16 `oracle` + 6 `infra`, 55 entries (`TODO12.md:823–831`). A wrong count in the acceptance rule makes R1 unverifiable | §0 removes counts from prose; the registry is the only counter |
| D4 | rendering table renames `manifestMismatch → closureInvalid` | nine tamper classes assert *specific* codes, including `manifestMismatch` (`TODO12.md:841`); renaming breaks them and V6's "every refusal names a reason" | §2 keeps code strings; `closureInvalid` is a display group only |
| D5 | `core` frozen at 19 classes / 8 relations | TODO12 freezes 30 classes and 12 relations (`TODO12.md:1159–1183`), including protocol objects and machinery relations; an undocumented shrink can silently break a `core` test that cites a dropped term | §4 requires 19 classes and the 8 domain relations, permits more, versions the 11 protocol objects and 4 machinery relations with `semantics`, and marks a policy citing a non-required term `portable: false` |
| D6 | "roots travel in the bundle, so all of this is offline-re-checkable" | re-checkable is not trusted. A bundle that carries its own root lets an attacker self-sign a root; TODO12 had trust-root changes out-of-band (`TODO12.md:1425`) | §2 adds `trustedRoots` to the context; bundle roots are checked for internal consistency only |
| D7 | "determinism and byte stability by construction" (one module), while keeping proof parity in the acceptance | true for two runtimes of one module; false for an independent implementation, whose valid proof has different bytes | §2 splits `cidEqual` (same `engine.cid`) from `answerEqual` (any implementation) |
| D8 | `pass` renderable at v1, while `pass` is v1.1 | V1 ("never a false `pass`") and the phase ladder disagree with the draft's own §3 (`TODO12.md:158,978`) | §3 renders `clear` with `passEligible: false` until v1.1 |
| D9 | §21.4 CLI migration deleted with no shim | the repo ships `bin/sumo` and a byte-identical demo (`AGENTS.md`); deleting the migration leaves the shipped CLI unspecified | §6 keeps a shim table, removed at M5 |
| D10 | the draft counts the suite twice: "legacy-27" and "33 `core`" | TODO12 itself is inconsistent: it states 33 `core` and "Nineteen contract entries", but lists 35 and 21 (`TODO12.md:827-831` vs `:1564-1611`); a count in prose cannot be checked | no inventory counts in prose; `plan/registry.jsonl` is the only counter and `tools/check-registry.sh` compares it to TODO12 |

## 2.1 Second pass: what the draft dropped, now restored

| # | Draft 1.0 | Restored in TODO13 |
|---|---|---|
| S1 | a 17-verb set; `federate`, `control`, `peers`, `observe`, `bundle`, `explain`, `pass` absent | the 24 TODO12 verbs are kept or specified, plus `why`, `store` and 8 additions (34), §6 |
| S2 | a fact with four fields | the full `meta`: `source{lens, artifact}`, `sensorGrade`, `observedAt`, `ttl`, `versionToken`, `seq`, `attest?`, §1 |
| S3 | no chunk rule, so `completeFor` could name a predicate | chunks are at most 10k facts and 1 MiB, split never truncate; `completeFor` names families, §2 |
| S4 | no proof-node inventory | the 10 node kinds and `id({namespace, node minus id})`, §5 |
| S5 | no modes, no engine profiles | S/C/F/X, `core`/`full`, and three ontology profiles, §2, §3.3, §4 |
| S6 | no adapter contract | `lift` emits `instanceOf`, the bridge, classes, grades, `completeFor`, one claim per artifact; `requiresPlatforms` is checked, §4 |
| S7 | `T1`/`T3` dropped while byte parity was still claimed | `cidEqual` per `engine.cid`, `answerEqual` across implementations, cross-runtime byte and fuel stability, §2 and §3.3 |
| S8 | no requirement inventory | R-1 to R-65 are registry rows with phase and test; `Federation` is the only mechanism change (R0) |


## 2.2 Viability audit: can an implementer build this?

Completeness says every TODO12 capability has a row. Viability says the row can be executed. Eleven defects were found and fixed:

| # | Was unsettled | Why it blocks implementation | Fix |
|---|---|---|---|
| V1 | relation arity and domains | a type check with no domains cannot reject `listensOn(s,"80")`; TODO12 declares 12 relations with arity and domains (`TODO12.md:1165-1181`) | relation rows carry `arity` and `domains`; domains and builtins are schema (`spec/schemas/`) |
| V2 | the 4 subclass edges | without `DeclaredService ⊑ Service`, a policy over `Service` never fires on a declared service; subsumption is the core capability (`TODO12.md:1163`) | the `core-only` module is generated from the registry and pinned by `moduleCid`; the 4 edges are rows |
| V3 | 14 builtin semantics, named only | an engine cannot compute `count` or `versionInRange` from a name; TODO12 gives arity and result (`TODO12.md:547-568`) | rows carry `arity` and `result`; the table is pinned by `builtinsVersion` |
| V4 | `maxSkew` and `maxProofBytes` unpinned | a clock tolerance and a checker bound that are not pins cannot be compared; V9 fails | both are context limits |
| V5 | `den` had no goal anchor; the guard family was undefined | `den` over "every reachable rule" is infinite; `inventory` cited an undefined `guardFact`; TODO12 anchors both (`TODO12.md:951`) | `den` counts from the goal predicate; the guard family is `scope.family` |
| V6 | the fact field list carried `kind` beside `namespace` | two identity fields, one of them the namespace, is two sources of truth | `namespace` is the identity field; the fact meta is `source, sensorGrade, observedAt, ttl, versionToken, seq, attest?` |
| V7 | `sim` had no semantics, and the draft's rule was wrong | `whatif → sim` maps a verb to nothing; TODO12 allows an unsigned opt-down in Mode S, recorded `signed:false`, yielding `clear`, never `pass` (`TODO12.md:930-933`); the draft's "refused unsigned" would delete that capability | `P@R` with author, reason and expiry; unsigned in Mode S yields `clear`, never `pass`; expiry is `expiredRelaxation`, never absence |
| V8 | the draft's 11 low-effort capabilities were missing | the draft listed 12 capabilities in its §9; TODO13 v1.2 dropped them | 11 registry rows, phases preserved |
| V9 | `why-not` was a one-line stub | TODO12 answers per policy with blocked premises and the cheapest changing fact, and treats an empty inventory as `vacuous`, a lint warning (`TODO12.md:934-937`) | `why-not` names blocked premises and the cheapest fact; `vacuous` is never `clear` |
| V10 | `repairId`'s preimage and `name#index` were unstated | a repair id that cannot be recomputed cannot be verified against the file a human edits (`TODO12.md:459`) | both formulas are schema rows (`field.repairId`, `field.ruleId`) |
| V11 | probe kill criteria were duplicated in prose | a kill criterion stated twice is a criterion that can disagree with itself (`TODO12.md:133-138`) | one source: the registry `kill` fields; §7 cites them |

Two deliberate non-code strings: `closureInvalid` is a *display group* for `manifestMismatch` (exit 4), not a reason code; `partially` is forbidden, not defined. Neither is registered, which is the point.

## 2.3 Earlier iterations: what TODO9–TODO12 lost

I compared TODO9, TODO10, TODO11 and TODO12 with `bin/sumo`, the shipped CLI. TODO10 has 52 requirements, TODO11 56, TODO12 65; TODO11's K1–K8 and TODO12's R-A to R-I and its eight declared cuts cover the deltas. Ten losses or drifts were found; two are TODO12's own count and alias errors.

| # | Lost between iterations | Evidence | Restored |
|---|---|---|---|
| H1 | TODO12 calls the shipped CLI "twenty verbs"; `bin/sumo` ships **24** — `pack`, `audit`, `plan`, `apply` are absent from its table, which claims "None is removed" | `TODO12.md` §21.4 vs `bin/sumo:447-500` | all 24 are rows; the gate parses `bin/sumo` |
| H2 | the alias table: `why`, `proof`, `relax`, `dashboard`, `refresh`, `guard` | `TODO12.md` §21.4, alias rows; dropping an alias breaks every existing script and the demo | §6 migration names each; `alias` rows are normative |
| H3 | draft 1.0 renamed `caps` and `query`, which TODO12 keeps | `TODO12.md` §21.4, kept rows | both kept; the bogus shim is gone |
| H4 | the adapter contract: `describe`, levels L0–L3, `verbNotAtLevel` | `TODO12.md:1099-1121`; without `describe` and levels, adapter conformance cannot be tested | §4 + rows with `level` |
| H5 | the repair ranking order | `TODO12.md:616`: preference, then blast radius, then `repairId`; "ranked" without an order is not deterministic | §6 states the order |
| H6 | the offline gate rule | `TODO12.md:764`: a bundle reproduces offline, years later; `TODO11.md` R-27: export is pin-only with a negative network test | §7 states it |
| H7 | the `naive` differential engine | `TODO12.md:789`: a deliberately dumb Python engine in the `core` partition | registry row `component.naive` |
| H8 | the KIF corpus adapter | `TODO12.md:884`: the corpus is KIF; the internal grammar is gone, the parser is not | registry row `adapter.kif` |
| H9 | TODO11's V2 ("never a false `clear`") and V9 (vacuity) disappeared from TODO12's invariant table | `TODO11.md` invariants, kept as rules at `TODO12.md:934-940` | `clear` needs a certificate; `vacuous` is a lint warning, never `clear` |
| H10 | TODO10 → TODO11 → TODO12 renumbering | 52 → 56 → 65 requirements; the 18 test-ref mismatches are renames, not losses | verified by text matching; TODO12's eight declared cuts stay cut with reasons |

TODO12's eight declared cuts (WFS, disjunctive and existential heads, IDB negation, distributed fixpoint, Mode X, a Java engine, custom framing, gossip) remain cut in TODO13. They are cuts, not losses, and §10 keeps their reasons.

## 3. Revision map (TODO12 → TODO13)

| TODO12 | TODO13 action |
|---|---|
| §0.1/0.2 delta, App. D ledger, App. E glossary, §42 limits, §0.9 ladder, §35 matrix, §37 gates, §39 milestones, §40 requirements | generated from `plan/registry.jsonl`; only obligations and rules stay normative |
| §7 canonical bytes, 15 hash domains, §7.3/7.4 | `sumo-cbor/1`, one identity rule, `namespace` inside the bytes |
| §2.2 manifest, §15 bundle, §20 store | CAR closure, root CID, append-only store |
| §4.2 five statuses, §19 seven conditions | three engine statuses, five rendered; `pass` as a certificate |
| §5 freshness bands, §5.4/5.5 | one interval rule, derived `to + ttl`, cache key `(closure, evaluatedAt)` |
| §8 seven budgets | `fuel`, `maxBytes`, `maxWireHops`; counters become diagnostics |
| §9 KIF grammar, §24 30 classes, §24.5 ablation, `conservativeExtension` | Datalog plus ontology-as-data; 19 required, more permitted; ablation to `bench`; keep the term check, drop the declaration |
| §11.5/11.6 congruence, preferences, `full` | preferences stay as ranking; `full` is one pinned line |
| §14–16 checker, bundles, T1/T2/T3 | independent verifier; `cidEqual` within an engine, `answerEqual` across |
| §23–26 adapters, backlog, codegen | §6 and the generic L0 lens; lens DSL stays v3 |
| §28–33 wire, epochs, blobs, planner, control, self-governance | Protocol: four performatives, roots as claims, journal as records |
| §34/§36/§37 vectors, scenes, gates, §40 requirements | one vector format, tags, registry-generated gates |
| §21.4 CLI migration | explicit shim table, removed at M5 |

## 4. Measured state

```
./tools/check-registry.sh
  TODO13.md: 20394/20480 bytes
  TODO13.protocol.md: 4453/8192 bytes
  names: verb=24, field=7, builtin=14, node=10, domain=15, class=30, relation=12,
         partition=3, mode=4, profile=6, adapter=11, gate=12, exit=5, status=8, quota=3
  registry: 443 rows, 377 claimed, 0 with a vector artifact
FAIL: 1 defect(s)
  - V14: 377 claimed rows have no vector artifact
```

Everything else is green: budgets, schema, unique ids, section references, test references, and the whole TODO12 inventory (29 capabilities, 65 requirements, 22 reason codes, 24 hardening vectors, 9 tamper classes, 57 test entries, 30 classes, 12 relations, 4 subclass edges, 24 verbs, 14 builtins, 12 node kinds, 15 domains, 12 gates, 11 adapters, 7 scenes, 7 open items). The single red row is correct and deliberate: V14 cannot pass before `spec/vectors/` exists, which is M0's first deliverable. `--soft` reports the same state without failing.

## 5. Risks that survive the reduction

1. **`den` across independent implementations.** The rule set is pinned, so `den` should be a function of it; but a non-canonical closure construction gives a different `den`. Mitigation: `estimated: true` forbids `pass`. Residual risk: two honest implementations disagree and one refuses `pass` correctly.
2. **`answerEqual` is weaker than byte identity.** Two implementations may agree on status and disagree on the *set* of findings (order and identity). Mitigation: compare findings by fact CID set, not by list order; state this in the schema.
3. **Registry drift.** Generated views are only as good as the registry. Mitigation: `check-registry.sh` fails on an unknown rule reference, a `claimed` row without a present vector, or a capability row missing from §35's map.
4. **Two documents, one protocol.** Splitting the wire risks divergence. Mitigation: gate `wire` compares protocol ids against registry ids; a protocol id absent from the registry fails.
5. **The stop rule is now spent.** TODO13 is the last revision. Any later correction is a *patch to the product* recorded in the registry (`status` change), not a new document.
6. **The ledger is larger than the spec.** The prose is 20 KB; the registry is about 80 KB of rows. The audience test applies to the prose, which is the point of the split: the ledger is queried, never read. A reader who needs the inventory reads one row.
7. **R1 cannot run yet.** The reduction proves that every TODO12 vector has a registry id; it cannot prove the vectors pass until `spec/vectors/` exists. That is M0, and the gate says so.
8. **TODO12 is still the reference for R0/R1.** The gate reads TODO12's tables. When TODO12 is retired, its tables must be frozen as `spec/legacy/todo12-inventory.json`; otherwise R0/R1 lose their oracle.
