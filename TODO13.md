# TODO13 — SUMO: the reduced specification

**Status.** Normative. Supersedes `TODO12.md` as a *document*, not as a capability set. Companion: `TODO13.protocol.md`. Machine source of truth: `plan/registry.jsonl`.

## 0. Thesis, legitimacy, normative order

**Thesis.** TODO12 is correct and over-specified: each rule is stated three to six times, canonicalization, storage and framing are reinvented, and a two-engine parity regime is maintained. TODO13 keeps every guarantee and replaces the machinery with pinned standards, applying TODO12's own principle — a table that repeats a rule is a view — recursively.

**Scope.** No scope change: acceptance is §9, and the argument is `TODO13.review.md`. TODO13 consumes the last revision slot; a failing probe changes scope, never a TODO14.

**Normative order.** Schemas, then this document, then the protocol, then generated views; `TODO8.spec.md` only for `full`; `docs/sumos/*` is historical. A generated table that disagrees with its section is a bug.

**Guarantees.** V1–V14 in the registry; a change to any is a scope change.

## 1. Model

**Term.** An atom, integer, string, variable or list. No floats, maps or nulls in facts.

**Fact.** A ground atom `(predicate, args…)` plus immutable `meta` inside its bytes: `source{lens, artifact}`, `sensorGrade`, `observedAt`, `ttl` (so `valid = [from, from+ttl]`), `versionToken`, `seq` (dense from 0 within a chunk), and `attest?` for foreign facts. A fact without a `source` is refused (`unsupportedForm`). Facts are sorted and deduplicated by CID; equal CIDs mean equal facts, because the hash covers `meta`.

**Claim.** One source's facts plus provenance: `{kind, source, sourceClass, facts[], sig?}`. All facts in a claim share one `source`. A claim is in Modes C/F signed, in Mode S unsigned. Claims are addressed by CID and deduplicated by CID.

**Family.** A predicate namespace plus a population contract, `enumerating | sampling`. `completeFor` is claim-level metadata keyed by `versionToken`: it says "this claim enumerates family F at version V". It is a claim by the owner, not a proof; §3.7 checks it.

**Provenance.** `sourceClass ∈ {declared, observed, fixture, derived}` is immutable. `fixture` never upgrades. `derived` exists only inside a proof, never in a claim.

**Grades.** A sensor grade is `artifact | sealed | scan | sampled`; only `artifact` and `sealed` license absence. A fact's belief is `proved | believed | assumed`, derived from its bases (§3.7), never stored as a field.

## 2. Bytes, objects, identity

**Canonical bytes.** `sumo-cbor/1`: a named subset of DAG-CBOR over RFC 8949 core deterministic encoding — integers in shortest form, no floats, no bignums, no indefinite lengths, tags limited to 42 (links), text strings NFC, map keys sorted by bytewise lexicographic order of their deterministic encodings.

**Identity, one rule.** `id(o) = CIDv1(dag-cbor, sha2-256, sumo-cbor/1(o − {id, sig}))`, and `namespace` is inside the hashed bytes. `namespace` is mandatory (`sumo/fact/v1`), so a fact CID is never accepted as a claim CID. Every hash has this form — fact, claim, node, proof, verdict, repair, wire message, receipt; no hash is over bare bytes. Canonicalization is inherited from `sumo-cbor/1`; it is not re-specified. `sig` is over `id`'s bytes with the same `kind` in the preimage.

**Bundle = a CAR closure.** A bundle is a CARv1 whose single root is a `context` committing transitively to every object it cites. It is self-contained: it verifies offline. Closure integrity replaces the manifest: every cited block is present exactly once, every present block is cited, and no block's bytes differ from its CID. A violation is `manifestMismatch` (code unchanged; `closureInvalid` is its display group). A bundle is never truncated: oversize splits into linked CARs whose root commits to the previous root. A chunk is at most 10,000 facts and 1 MiB of canonical bytes; exceeding it is `resourceLimitExceeded` at lift, never truncation. `completeFor` names families, never facts. Hashes are over uncompressed bytes.

**Store.** Append-only CAR files under `claims/`, `policies/`, `bundles/`, `proofs/`, `journal/`; the path is the CID. Indexes are rebuildable; the reasoning cache is keyed by `(closure, evaluatedAt)`. A timeless claim (`evaluatedAt = 0`) is the only kind that may be a substitutable store path.

**Context = the pins, one object, one compare.** Equality is one CID compare; a mismatch is `pinMismatch(field)`, naming the first differing field. Negotiation is refused. Mandatory fields: `semantics`, `engine{cid, lang, meteringVersion}`, `checker{cid, lang}`, `evalProfile`, `ontology{profile, moduleCid}`, `claims[rootCid…]`, `policies[packCid…]`, `closure{rulesCid, synthesisCid, builtinsVersion, liftInputsCid}`, `limits{fuel, maxBytes, maxProofBytes, maxWireHops, maxSkew}`, `evaluatedAt`, `clock{mode}`, `roots[rootCid…]`, `trustedRoots[fingerprint…]`.

**Modes.** S: one instance, one owner, no wire (v1). C: one owner, one host, host-local wire (v1.2). F: one organization, federated wire (v1.2). X: multiple organizations, refused (`crossOrgUnsupported`).

**Two comparison modes.** `cidEqual`: same `semantics`, `engine.cid`, `evalProfile`, `evaluatedAt`, else refused. `answerEqual`: `{status, reasons, findings, cell, coverage.num/den}`, no proof bytes; the only cross-implementation equality.

## 3. Semantics and engine

**§3.1 Language.** Stratified Datalog plus NAF over a closed builtin set (14, `det`/`semidet`/`test`, type-directed, never coercing; an error is a value with a reason; two `semidet` bindings of one variable are checked by `equal` at solve time). Aggregates are monotone and stratified; a non-monotone aggregate is `unsupportedForm`. Heads are single positive atoms: no disjunctive, existential or negated heads; no IDB negation in `core`; an unstratifiable program is refused (`unsupportedForm`). Rule ids are `name#index`, stable under unrelated edits.

**§3.2 Determinism (emission).** Sorted literal order (key: kind, predicate, arity, alpha-normalized bytes); left-deep hash joins in that order; sorted set outputs; canonical tie-break by smaller bytes; a distinct-literal tie refuses the rule set. No wall-clock, locale, map order or hostname in a hashed body. Byte identity is claimed per `engine.cid`; across implementations the claim is `answerEqual`.

**§3.3 Engine.** Profiles: `core` = stratified Datalog, monotone aggregates, subsumption, intervals, preferences as ranking; `full` = `core` plus congruence and `absent`/`refute`, pinned `TODO8.spec.md`, no second engine. One pure WASM module. Bytes in: a CAR of context, claims and policies. Bytes out: a CAR of verdict, proofs, coverage, repairs. No WASI, no host imports, no floats, no clock, no randomness. ABI: one export `run(ptr, len) -> i64` returning `(ptr, len)` of the output CAR in linear memory. Fuel is an in-module counter with pinned per-instruction weights (`meteringVersion`); exhaustion is an output object `unknown(resourceLimitExceeded(fuel))`, never a trap, so output stays byte-deterministic. Same module on two runtimes must produce identical output bytes and identical fuel. The module runs on Nix, Graal, k8s, the CLI and a browser.

**§3.4 Statuses.** The engine emits three: `violation | clear | unknown`. The CLI renders five: `pass` (= `clear` plus a valid coverage certificate, §3.8), `clear` (no certificate), `violation`, `unknown`, `unsupported` (= `unknown(reason)` for `unsupportedForm`, `phaseNotImplemented`, `profileNotImplemented`, `crossOrgUnsupported`, `ontologyConflict`). Exit codes unchanged: `0` clear or pass, `1` violation, `2` unknown or unsupported, `3` input error, `4` bundle or checker failure. `unknown` is never rendered `clear`.

**§3.5 Freshness: one interval rule.** Every fact, feed and policy carries `valid = [from, to]`, pinned at lift with `to = from + ttl`; timeless means unbounded and `evaluatedAt = 0`. A fact is usable for a current finding iff `evaluatedAt ∈ valid`; a finding citing an expired fact is `historical`. Absence licensing uses the derived boundary `to + ttl`; `pass` requires every load-bearing leaf fresh (`≤ to`). `aging` is a display label, not a state. A feed-dependent claim is relativized to its feed pin and age; exceeding `maxAge` is `unknown(staleKnowledge)`. Absolute completeness phrasing is non-conformant.

**§3.6 Absence: five conditions.** A NAF basis is valid iff: the family is `enumerating`; `completeFor` names the family at the fact's `versionToken`; the sensor grade is `artifact` or `sealed`; the bound is within `to + ttl`; the policy's `requireGrade` is met. Otherwise `incompleteFamily`, `sensorGradeInsufficient` or `staleKnowledge`, in that priority. Belief grades are derived by one predicate `licensesAbsence(fact)`; `believed` and `assumed` never support `pass`.

**§3.7 Refutation, join-driven.** The guard family is the policy's `scope.family`. `inventory(policy) = sort({x : (g x) ∈ claims, family(g) = scope.family})`, recomputed by the checker, never trusted. Per subject: bind from the guard; semi-join positive literals in sorted order; never a Cartesian product; candidates minus NAF failures and builtin failures are survivors; zero survivors is refuted. The certificate is one node per policy: `{kind: refuted, policy, inventory[], items[{subject, survivors[]}]}`, both lists sorted and complete. A missing subject, dropped survivor or shrunk inventory is `refutationIncomplete`. `clear` needs this certificate. Clear-eligible means every body literal of the negated goal is EDB or builtin; a positive IDB premise gives findings only and `unknown(clearNotEligible)`.

**§3.8 `pass`: `clear` plus a coverage certificate, seven conditions.** (1) A valid `refuted` certificate for every absent population. (2) A named, bounded cell; never `fleet:*`, never `org:*` unless the org is the cell. (3) `num == den` and `unaccounted` empty. (4) Every closure family `completeFor` at its `versionToken`. (5) Sensor grades meet `requireGrade`. (6) Feeds within `maxAge`, relativized. (7) Every load-bearing leaf fresh, no unresolved conflict, roots valid, `evaluatedAt > 0` and the clock pinned or measured within `maxSkew`. `den` counts population units `(family, scope)` once each: head families of every rule reachable from the goal predicate; families of positive body literals; families of negated body literals; nothing for builtins; nothing for `instanceOf`/`subclass`, which are materialized. `num` counts units accounted by a present fact or by `completeFor` plus a valid refutation. `den` is a function of the rule set and scope, not the data. An implementation whose closure construction is not canonical reports `estimated: true`; it cannot license `pass`. No fleet `pass` at any profile.

**§3.9 Budgets: three.** `fuel` (deterministic WASM instruction count; subsumes work and join-candidate blowup), `maxBytes` (input and output CAR), `maxWireHops` (Protocol); `maxProofBytes` and `maxSkew` are limit pins beside them. Old counters become reported diagnostics. Exceeding a limit yields `unknown(resourceLimitExceeded(name))`.

**§3.10 Conflict.** Contradicting claims are both retained; `conflict` is derivable with both bases; packs decide; never last-write-wins.

## 4. Ontology: optional, load-bearing, verified

**Ontology is data.** A module is a pinned set of EDB declarations — `subclass, instanceOf, domain, range, disjoint, transitive, symmetric, inverse, subrelation` — plus a fixed set of synthesis templates compiled into the pinned rule set. `domain`/`range` generate checks, not inferences.

**Profiles.** `none`: PURL joins only. `core-only`: the required vocabulary below. `core+sumo`: pinned SUMO upper terms, load-bearing for breadth. Profiles are context pins; answers are never compared across them.

**Required core.** The `core-only` module — 19 classes, 8 relations, 4 subclass edges — is generated from the registry and pinned by `moduleCid`. A module may carry more terms; a `core` policy citing a non-required term is `portable: false`, and its answers are not compared across deployments. The 11 non-required classes and 4 machinery relations are schema, versioned with `semantics`. Relation arity, relation domains and the 14 builtin semantics are schema (`spec/schemas/`), not restated here. A core-relation fact must match its declared domains: a string port is a violation (`domainViolation`), never a coercion; no taxonomy chain crosses claims.

**Materialize at lift; verify by recomputation.** The engine materializes taxonomy closure (instanceOf through subclass, declared transitives) into EDB facts, so policies stay clear-eligible. The checker recomputes that closure from the pinned module — a bounded graph closure over a small static input — and re-checks each policy step as a join against cited premises. It never re-runs the policy fixpoint. Ontology is verified, not asserted. A module that renames or re-parents a required term is refused (`ontologyConflict`).

**Adapter contract.** `lift` emits `instanceOf` into required classes, the taxonomy bridge, `sourceClass`, `sensorGrade`, `observedAt`, `versionToken`, family `completeFor`, and one claim per artifact; it is pure, byte-stable and chunk-bounded. No taxonomy chain crosses claims. `requiresPlatforms` is enforced by the checker. Adapters implement `describe` and `lift` at levels L0/L1/L2 (L3 adds `speak`); an unsupported verb is `unsupported(verbNotAtLevel)`, never an empty success. The ablation records term- and rule-level effects. Interop: KIF is a corpus adapter (SUMO `.kif` to ontology facts), not the internal or wire language; WFS is `unsupportedForm`.

## 5. Checker: independent, verifies, never evaluates

**Independence.** Different language (Rust against Go/TinyGo), zero shared code, own `sumo-cbor/1`, CID and CAR readers.

Node kinds: `fact, builtin, rule, naf, present, aggregate, subtree, foreign, congruence, refuted`. Every node carries `namespace` `sumo/node/v1` and its kind; the same id with different bytes is `proofInvalid`.

**Algorithm.** Verify CAR closure integrity and root signatures; match the bundle root to the context; recompute ontology closure; re-check each proof node as one join against cited premises; re-check the five absence conditions; recompute the guard inventory and each survivor set; verify the seven `pass` conditions; verify pins by context CID; bound input by `maxBytes` and proof by `maxProofBytes`. It never computes a policy fixpoint.

**Rejection.** An invalid proof is rejected with a reason, never downgraded. A derivation the engine missed is `internalError`. Refusal names the failing node, the premise and the condition.

## 6. Products and CLI

Findings are monotone, with reasons, `historical` when stale. Repairs rank by preference, then blast radius, then `repairId`; each is re-lifted and re-gated to `clear`. `why-not` names blocked premises and the cheapest fact that would change the answer; an empty inventory is `vacuous`, a lint warning, never `clear`. **Relaxation.** `sim` applies `P@R` with author, reason and expiry; unsigned in Mode S it is `signed:false` and can yield `clear`, never `pass`; Modes C/F require a signature; an expired relaxation is `expiredRelaxation`, never absence. The metavisor tick is observe, filter by freshness, derive, compare, journal, publish.

Verbs, `--json` everywhere, `--dump` byte-stable. Shipped and kept: `status, caps, closure, query, ask, whatif, drift, init, version, dashboard, pack, audit, plan, apply`. Specified: `lint, explain, gate, pass, lift, observe, repair, bundle, check, verify, federate, control, why-not, peers`. Added: `tui, diff, replay, slice, audit, test, push, pull, sim`.

**Migration.** The shipped `bin/sumo` keeps working until M5: `why` to `explain --proof`; `proof` to `explain --certificate`; `relax` to `repair --relax`; `dashboard` to `tui`; `refresh` to `observe`; the rest are kept. A removal is breaking. The Nix dispatcher remains the `full` oracle and the demo harness, not the v1 engine.

## 7. Conformance and plan (Protocol: `TODO13.protocol.md`)

**One vector format.** `{id, tags[], input, operation, expect: {status?|reason?|bytes?|cid?}}`. Tamper, hardening, stability, compose, scene, wire and control checks are **tags**, not suites. One runner. A vector without a registry id is not normative; a claimed capability without a vector fails `check-registry.sh` (V14).

**Registry.** `plan/registry.jsonl`, one record per obligation: `{id, kind, claim, rule, phase, test, milestone, status, tags}`, plus optional `name`, `required`, `note`, `kill`. `kind ∈ {capability, invariant, requirement, reason, name, test, adapter, scene, gate, open, vector, probe, milestone}`. `status ∈ {claimed, specified}`: `claimed` means the phase ships it; `specified` is reported skipped, never passed. A name that is not a row — verb, reason code, field, builtin, kind, test — is not normative. Generated: ladder, capability matrix, requirements, milestones, gates, risks, glossary.

**Gates, generated, fail-closed.** `lint, build, unit, parity, tamper, vectors, requirements, readme, demo, wire, adapter, compose, registry`. A skipped gate is reported skipped. A gate whose artifact is missing fails; it is never a pass. A gate reads only pinned CAR closures; it never uses the network.

**Probes.** P1 `refute` calibrates `fuel` on a host-shaped claim; P2 `lift` proves byte-stable claims across two stores and two `NIX_PATH`s; P3 `door` measures eval-to-refusal latency; P4 `compose` proves one join over two adapters verifies without the wire. Kill criteria are the registry's `kill` fields.

**Phase ladder (generated).** A phase starts only when its predecessor's probes pass; a capability outside its phase returns `unsupported(phaseNotImplemented)`, never `partially`. Entry and honesty are one rule, not two.

## 8. Revision map

Non-normative: `TODO13.review.md`; acceptance: §9.

## 9. Reduction acceptance, moves, kill criteria

Accepted only if:

- **R0** every TODO12 §35 row maps to a registry row with the same claim and phase; the only text change is `Federation`, whose mechanism becomes four performatives plus four patterns, with the capability unchanged.
- **R1** every TODO12 vector passes under TODO13, modulo `TODO13.review.md`.
- **R2** Semantics ≤ 20 KB, Protocol ≤ 8 KB; no rule appears twice.
- **R3** P1–P4 answer the same questions; a failing probe changes scope, not the document.
- **R4** checker independence is verified by module list; the stability vector passes on two runtimes, fuel included.
- **R5** the ablation still decides the profile; the `core+sumo` breadth scene and the compose scene pass with ontology closure recomputed by the checker.

**Order of moves.** Dedup and one runner; bytes and CAR; `pass` and freshness; engine and checker; ontology; wire; low-effort capabilities. **Kill:** a failing vector reverts the move; a move that needs a second document is a scope change.

## 10. Honest limits

A lying owner can sign a false `completeFor`: recorded, detectable, not prevented. `believed` is not proof. `den` is a model of the rule graph; `unaccounted` is the escape valve. `den` across independent implementations may differ; `estimated: true` then forbids `pass`. `full` is frozen, not maintained. The simulator tests the state machine, not the world. A wrong adapter mapping yields a well-formed proof of the wrong thing: the closure is verified, the mapping is not. Fuel metering follows WASM instruction semantics; the stability vector is what keeps runtimes honest. The two-tier door is a substrate limit. v1 is one instance; cross-instance claims are v1.2. No fleet-scale performance claim. Canonical emission is bounded by fuel; a pathological program refuses rather than lies.

## 11. One line, and the stop rule

SumOS is a deterministic WASM Datalog engine over content-addressed claims, with an optional checker-verified ontology layer, an independent verifier, and a four-performative wire — refusal, portability and composition, with every guarantee checked by construction rather than stated in prose.

**Stop rule (reaffirmed).** TODO13 is the last specification revision. Build P1–P4, publish `bench/RESULTS.md`, and let measurement revise the product. A failing probe changes scope; it does not produce a TODO14.
