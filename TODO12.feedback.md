# TODO13 — Reduction Specification
**A self-contained recommendation for totally revising `TODO12.md`.**
Status: recommendation draft 1.0. Supersedes TODO12 *as a document*, not as a capability set. Every capability claimed in TODO12 §35 is retained at the same phase; every V‑invariant is retained; the reduction is validated by TODO12's own vectors.

---

## 0. Thesis, legitimacy, normative order

**Thesis.** TODO12 is correct but over‑specified: it reinvents canonicalization, storage, framing, an ontology language, and a two‑engine parity regime, and it states each rule 3–6 times. TODO13 keeps the *guarantees* and replaces the *machinery* with mature standards, then finishes TODO12's own "tables are views" principle recursively. Target: a semantics a third‑party implementer reads in one sitting — the real audience of the portability claim.

**Why this does not violate the stop rule.** TODO12's stop rule forbids a revision that *changes scope in response to a failing probe*. TODO13 changes no scope: it is a capability‑preserving refactor of the specification, accepted only if every TODO12 vector still passes (§11). The stop rule is reaffirmed verbatim in §13: after TODO13, measurement revises the product, not the document.

**Normative order.** (1) generated schemas in `spec/schemas/`; (2) this document's numbered rules; (3) generated views; (4) pinned `TODO8.spec.md` for the `full` oracle only; (5) `docs/sumos/*` historical, never normative. A table that repeats a rule is a view; if it disagrees with its section, the table is a bug.

**Never simplified (the capability).** unknown ≠ clear; zero‑shared‑code checker; closure integrity; the five absence conditions and sensor grades; cell‑bounded `pass`, no fleet `pass`; the clear‑eligible fragment (checker never re‑runs a policy fixpoint); mandatory pins; domain separation in hashes; ontology closure verified by recomputation; honesty of rejection (every refusal names a reason); conflicts as facts; no global fixpoint; the boundary rule; local, verified, reversible actuation; immutable provenance; feed‑relativized knowledge.

---

## 1. Document architecture

Three artifacts, one source of truth:

| Artifact | Content | Budget |
|---|---|---|
| **Semantics** (`TODO13.md`) | §§2–6 below: model, bytes, language, ontology, engine/checker, products | ≤ 20 KB |
| **Protocol** (`TODO13.protocol.md`) | §7: wire, roots, control, planner, self‑governance; phase‑tagged v1.2+ | ≤ 8 KB |
| **Plan registry** (`plan/registry.jsonl`) | one record per obligation: `{id, rule, phase, test, milestone, kill, tags}` | machine‑readable |

Generated from the registry: the phase ladder, capability matrix, requirements table, milestones, CI gate list, risk/kill table. Generated from terms: the glossary. **Deleted from the normative text:** the TODO11 delta, the revision ledger (git is the ledger), the standalone limits list (each limit sits beside the rule it qualifies), duplicated test inventories.

**One vector format, one runner.** `{id, tags[], input, operation, expect: {status?|reason?|bytes?|cid?}}`. Tamper, hardening, stability, compose, scene, wire, control, ontology, and capability checks are *tags*, not suites. V14 ("no claim without a vector") becomes mechanically checkable: `check-registry.sh` fails if any claimed capability lacks a vector, or any vector lacks a registry id.

---

## 2. Bytes, objects, identity

**Canonical bytes = DAG‑CBOR.** Deterministic CBOR (RFC 8949 §4.2), integers only, no floats, no indefinite lengths, NFC strings. **Identity = CIDv1, sha2‑256, dag‑cbor codec.** One rule replaces fifteen:

> `id(obj) = CID(DAG‑CBOR(obj − {id, sig}))`, and every object carries a `kind` field *inside* the hashed bytes.

Domain separation (V7) is the `kind` in the preimage; a fact CID can never be accepted as a claim CID. Canonicalization rules are inherited from DAG‑CBOR, not re‑specified.

**Bundle = a CAR closure.** A bundle is a CARv1 file whose root is a `context` object committing transitively to every object it cites (claims, policies, ontology module, proofs, coverage, roots, journal). Dropped‑chunk detection (R‑20) is closure integrity; `manifestMismatch` becomes `closureInvalid`. The separate manifest/bundle/store structures collapse into "append‑only CAR store; a snapshot is a root CID." Oversize bundles split into linked CARs, never truncate; hashes are over uncompressed bytes.

**Context = the pins, as fields of one pinned object.** Equality is one CID compare; on mismatch, diff the two context objects and name the offending field (`pinMismatch(field)`). Negotiation is still refused. Fields (all mandatory):

```
semantics, engine{cid,lang}, checker{cid,lang}, evalProfile,
ontology{profile, moduleCid}, claims[rootCid…], policies[packCid…],
closure{rulesCid, synthesisCid, builtinsVersion, liftInputsCid},
limits{fuel, maxBytes, maxWireHops}, evaluatedAt, clock{mode}, roots[rootCid…]
```

**Claims, families, completeness.** A claim is one source's facts + provenance, signed in Modes C/F; all facts in a claim share one source. A family is a predicate namespace + population contract (`enumerating | sampling`); `completeFor` is family‑level claim metadata keyed by `versionToken`. Facts are deduplicated by CID. `sourceClass ∈ {declared, observed, fixture, derived}` is immutable; `fixture` never upgrades; `derived` exists only inside proofs. Sensor grades `artifact | sealed | scan | sampled`; only `artifact/sealed` license absence.

---

## 3. Semantics

**Language.** Stratified Datalog + NAF + a closed builtin set (14, type‑directed, never coercing; errors are values with reasons). Heads are single positive atoms; no disjunctive/existential heads, no head negation, no IDB negation in `core`; unstratifiable programs refused (`unsupportedForm`). Rule ids `name#index` stable under unrelated edits. Determinism: sorted literal order, left‑deep hash joins, sorted set outputs, canonical tie‑breaks; no wall‑clock/locale/map‑order in any hashed body.

**Statuses: engine emits 3, CLI renders 5.** Engine: `violation | clear | unknown`. Rendering: `pass` = `clear` + a valid coverage certificate; `unsupported` = `unknown(reason)` with reason in the unsupported class (`unsupportedForm`, `phaseNotImplemented`, `crossOrgUnsupported`, …). Exit codes unchanged: `0` clear/pass, `1` violation, `2` unknown/unsupported, `3` input error, `4` bundle/checker failure. `unknown` and `unsupported` are never collapsed into `clear`.

**Freshness: one interval rule.** Every fact/feed/policy carries `valid = [from, to]` pinned at lift (`to = from + ttl`; timeless ⇒ unbounded, `evaluatedAt = 0`). Usable for a current finding iff `evaluatedAt ∈ valid`; a finding citing an expired fact is `historical`. Absence licensing uses the derived boundary `to + ttl` (the 2·ttl rule); `pass` requires every load‑bearing leaf fresh (`≤ to`). `aging` is a display label. Skew/measured‑clock is a wire‑intake concern (Protocol). Feed‑dependent claims are relativized to a feed pin + age; `maxAge` exceeded ⇒ `unknown(staleKnowledge)`; absolute completeness phrasing is non‑conformant.

**Absence: five conditions, re‑checked from the bundle.** A `naf` basis is valid iff: family `enumerating`; `completeFor` names the family at the fact's `versionToken`; sensor grade `artifact|sealed`; not stale (within the 2·ttl boundary); policy `requireGrade` met. Missing ⇒ `incompleteFamily | sensorGradeInsufficient | staleKnowledge`, in that priority.

**Grades are derived, not stored.** One predicate `licensesAbsence(fact)` = the five conditions; `proved | believed | assumed` and weakest‑leaf reporting are labels computed from bases. `believed`/`assumed` never support `pass`.

**Refutation and `clear`.** `clear` requires a `refuted` certificate: a guard inventory (the positive EDB atom binding subjects) plus per‑subject survivors satisfying every positive premise; the checker recomputes the inventory and rejects an omitted survivor (`refutationIncomplete`). Clear‑eligible fragment: every body literal of a negated goal is EDB or builtin; a positive IDB premise ⇒ findings only, absence `unknown(clearNotEligible)`. Refutation is join‑driven, never Cartesian.

**`pass` = `clear` + coverage certificate.** The certificate is an integer fraction `num/den` over the violation rule's dependency closure, scoped to a named cell. Seven validity conditions, re‑checked by the checker: (1) valid `refuted` certificate; (2) cell bounded and named (no `fleet:*`); (3) `num == den` exact; (4) every closure family `completeFor` at its `versionToken`; (5) sensor grades meet `requireGrade`; (6) feeds within `maxAge`, relativized; (7) all load‑bearing leaves fresh, no unresolved conflict, roots valid. `den` unstable across runtimes ⇒ coverage reported `estimated:true`, cannot license `pass`. No fleet‑wide `pass` at any profile.

**Conflict.** Contradicting claims are both retained; `conflict` is derivable with both bases; packs decide; never last‑write‑wins.

**Budgets: 3.** `fuel` (deterministic WASM instruction count; subsumes work and join‑candidate blowup), `maxBytes`, `maxWireHops` (Protocol). Old counters (facts/nodes/items/depth/candidates) become reported diagnostics. Exceeding ⇒ `unknown(resourceLimitExceeded(name))`. The checker has its own bounds (`maxBytes`, max proof objects). Fuel is calibrated by probe P1 and pinned per engine CID.

---

## 4. Ontology — optional, load‑bearing when enabled, verified

**Ontology as data, not language.** An ontology module is a pinned set of EDB declarations (`subclass`, `instanceOf`, `domain`, `disjoint`, `transitive`, `symmetric`, `inverse`, `subrelation`) plus a fixed set of **synthesis templates** compiled into the pinned rule set (the existing `synthesize.nix` pattern). `domain/range` generate ingestion checks, not inferences.

**Profiles (a context field; answers under different profiles never silently compared):**
- `none` — PURL‑keyed joins only (minimal composition).
- `core` — the frozen domain vocabulary below; subsumption makes a policy over `Artifact` fire on `NixPackage`, `MavenArtifact`, `OCIImage`.
- `core+sumo` — pinned SUMO upper terms as additional taxonomy; load‑bearing for breadth scenes.

**Frozen domain core (19 classes, 8 relations):**
`Service, DeclaredService, ObservedService, Artifact, Image, Version, Process, Host, Cell, Listener, Socket, User, Secret, File, Capability, Dependency, Advisory, License, Policy` ·
`dependsOn, listensOn, runsAs, provides, declaresRunning, observedListening, instanceOf, subclass`.
Protocol objects (`claim, root, context, proof, verdict, coverage, patch, journal, message, feed, receipt`) and machinery relations (`completeFor, attests, conflict, supersedes`) are **schema, versioned with `semantics`** — resolving the frozen‑vs‑versioned tension.

**Materialize at lift; verify by recomputation.** The engine materializes taxonomy closure (instanceOf through subclass; declared‑transitive closures) into EDB facts, so policies stay clear‑eligible. The checker **recomputes that closure from the pinned ontology module** — a bounded graph closure over a small static input — and verifies each policy step as a join. It never re‑runs the policy fixpoint. Ontology is therefore *verified, not asserted*: enabling it adds capability without adding a trust hole. Keep the kit's namespace/subclass **check**; drop the `conservativeExtension` *declaration* (under exact pins it adds nothing the checker can use).

**Interop and measurement.** KIF survives as a **corpus adapter** (SUMO `.kif` → ontology facts; the 5,505‑form oracle and crosswalks‑with‑explicit‑nulls remain conformance assets), not as the internal or wire language. The **ablation** lives in `bench/` and decides the default profile per deployment (term‑ and rule‑level effects recorded). **Advanced reasoning** (congruence, WFS, `absent/refute`) is the `full` profile = one line, "pinned `TODO8.spec.md`," with the existing Nix engine as frozen oracle; not re‑specified, not maintained.

---

## 5. Engine and checker

**Engine: one pure WASM module.** Bytes‑in (a CAR: context + claims + policies) → bytes‑out (a CAR: verdict + proofs + coverage + repairs). No WASI, no host imports, no floats, no clock/random/map‑order; fuel‑metered; sandboxed by the module boundary. Determinism and byte stability are by construction; the two‑engine T1/T3 parity regime ceases to exist. Engine and checker **must be different languages with zero shared code** (e.g., engine Go/TinyGo, checker Rust). The module runs on Nix (build‑time), Graal, k8s, CLI, browser.

**Cross‑runtime stability (replaces T1/T3, cheaper and real).** Same module + input on two runtimes ⇒ identical output bytes *and* identical fuel consumption. A conformance tag (`stability`) pins a fuel‑exhaustion vector so metering semantics cannot drift.

**Checker: separate, small, verifies‑never‑evaluates.** Stdlib‑only, own DAG‑CBOR reader, ~1–2 kLOC. Algorithm: verify CAR closure integrity and root signatures; recompute ontology closure from the pinned module; re‑check each proof node as a join against cited premises; re‑check the five absence conditions; recompute the guard inventory; verify the coverage certificate's seven conditions; verify pins by context CID. An invalid proof is **rejected, never downgraded**; a derivation the engine missed is `internalError`. It shares no code with the engine (V12) and is small precisely because proofs are join‑certificates and the fragment forbids fixpoint re‑execution.

**Nix doors and the boundary rule.** Tier‑1: a small pure‑Nix lint (well‑typedness/schema, no Datalog) at eval. Tier‑2: the WASM gate at the build moment (no IFD). The wire feeds the store; the store feeds the gate; gates perform no network I/O and read only pinned CAR closures. The existing Nix engine is retained only as the `full` oracle.

---

## 6. Products and CLI

Findings (monotone, `historical` when stale) with reasons; ranked single‑lens repairs, each re‑lifted and re‑gated to `clear`, `repairId` over rendered‑fragment hashes; `why-not`; metavisor tick (observe → freshness filter → derive → compare → journal → publish); append‑only CAR store with a reasoning cache keyed by `(closure, evaluatedAt)`; import/export. Compact verb set with `--json` everywhere and byte‑stable `--dump`: `lift, gate, check, status, why, why-not, repair, verify, diff, replay, slice, audit, test, lint, push, pull, sim`. Modes are three rules, not a taxonomy: foreign claims signed; root claims threshold‑signed; cross‑org roots refused.

---

## 7. Protocol (v1.2+; separate file)

**Four performatives over HTTP/SSE:** `HELLO, CLAIM, ASK, TELL`. `REFUSE` = `TELL(unknown(reason))`; objects fetched by `GET /obj/{cid}` (CAR); `SUBSCRIBE/NOTIFY` = standing ASK over SSE; `PROPOSE/ACCEPT` = `ASK(patch)` to the owner / `TELL(verdict)` — a proposal is a request to the owner, never a claim about another's scope. Identity = pinned roots + mTLS/JWT; replay/idempotency by content‑hash + `Idempotency-Key`. No performative carries a bare derived fact or a trusted verdict.

**Roots, epochs, revocation, N‑of‑M.** A root is a claim in a root‑owned family: keys, ownership, revoked, epoch, `supersedes`. Epochs monotone; rotation = a superseding root; revocation never deletes (re‑check refuses); N‑of‑M = a signature set over fixed bytes; trust‑root changes are out‑of‑band, never via bundles. Roots travel in the bundle, so all of this is offline‑re‑checkable.

**Control: the journal is the state machine.** Three durable records — `intent(bundleId, expectedSourceHash)`, `effect`, `verdict` — plus one recovery rule (replay; intent‑without‑verdict ⇒ re‑lift and compare; ambiguous ⇒ `needsOperator`). CAS, idempotency, WAL, rollback, ambiguity resolution are properties of the record set; states are derived views. Rollback declared per lens; pack rollout = evaluate under both contexts and report the delta (two‑version window).

**Planner and self‑governance.** Recursion is computed locally over a pinned manifest union (`maxWireHops`); no cross‑instance iteration; federated completeness is a named conjunction; federated `pass` requires all conjuncts and one cell. Peers/roots/messages are claims in protocol families; `roguePeer` (positive evidence only), `stalePeer`, `conflict`, `divergentPeer` are derived by the same engine. A deterministic seeded simulator exercises lying peers, partitions, crashes, replays.

---

## 8. Conformance and plan

One vector runner; tags replace suites. Probes unchanged in question, re‑expressed in substrate: **P1 refute** (calibrates fuel), **P2 lift** (byte‑stable claims across stores/`NIX_PATH`), **P3 door** (eval‑to‑refusal latency; tier‑1 ≤ 2 s else lint‑only headline), **P4 compose** (two adapters, one join, checker verifies both without the wire). CI gates are generated from the registry, fail‑closed; a skipped gate is reported skipped, never passed. Phase ladder preserved: v1 (Mode S, nixos+oci, refusal/proof/repair/coverage‑reporting/core vocabulary/composition), v1.1 (coverage exactness, `pass`, ablation, linux/k8s), v1.2 (wire), v2 (roots/control), v3 (self‑governance, codegen, L0 breadth). Entry rule and honesty rule (`unsupported(phaseNotImplemented)`, no "partially") unchanged.

---

## 9. Additional capabilities achieved at low effort

These ride on the standardized substrate; each is small because the hard part is already done. Each gets a registry id and a vector.

| Capability | Rides on | Effort | Phase |
|---|---|---|---|
| **Browser proof verifier/viewer** — drop a CAR on a static page, verify + render the proof tree client‑side | checker is small and compiles to WASM; zero‑shared‑code preserved | compile target + ~1 page | v1 |
| **Proof slicing / minimal reproducer** — `sumo slice` keeps only objects reachable from a proof's leaves | CAR is a DAG; reachability is a set walk | ~100 LOC | v1 |
| **CID diff & `verify --against`** — "what changed" = set‑diff of two closures; drift deltas free | content addressing | set ops | v1 |
| **Replay & bisect** — `replay <cid>` re‑checks any historical verdict; `bisect` over claim roots finds the lift that introduced a violation | pinned `evaluatedAt` + deterministic engine | loop over CIDs | v1 |
| **Change‑impact query** — "what breaks if I remove redis?" = diff‑as‑facts + `dependsOn` closure | diff + ontology transitive synthesis | a query | v1.1 |
| **Policy test runner** — adopters write policy tests as vectors; `sumo test` uses the same runner | one vector format | runner reuse | v1 |
| **Generic L0 lens** — one data‑driven JSON‑pointer→facts adapter covers env/openapi/git/ci/iam exports without per‑platform code | DAG‑CBOR + PURLs; L0 is lift‑only | one adapter + mapping files | v1.1 (pulls breadth forward; full lens DSL stays v3, only if mappings prove insufficient) |
| **OCI registry transport & in‑toto/SLSA interop** — `push/pull` bundles/packs as OCI artifacts; import/export attestations as claims | store and registries are both content‑addressed | ORAS + one adapter each way | v1.2 (async distribution without a fleet transport) |
| **Signed receipts & proof badges** — a receipt is a root‑signed claim citing a verdict CID; an SVG badge links to it | root‑as‑claim + CID | rendering + one claim kind | v1 |
| **Offline supply‑chain audit** — `audit` = gate with pinned OSV/SPDX feed claims; relativized receipt | feeds are pinned CARs; caches already in repo | policies + claims | v1 |
| **Pack‑window delta report** — evaluate under both pack contexts, report `answerA/answerB/delta`; incomparable policies refused | CID diff + two contexts | reuse | v2 |

---

## 10. Revision map (TODO12 → TODO13)

| TODO12 | TODO13 action |
|---|---|
| §0.1/0.2 delta, App. D ledger, App. E glossary, §42 limits list | delete / generate / fold beside rules |
| §0.9, §35, §37, §39, §40, §41 | generate from `plan/registry.jsonl` |
| §7 canonical bytes + 15 hash domains + §7.3–7.4 | replace with §2 (DAG‑CBOR/CID/kind, one identity rule) |
| §2.2 manifest, §15 bundle, §20 store | merge into §2 "CAR closure / append‑only store" |
| §4.2 five statuses, §19 seven conditions | §3: 3 engine statuses + rendering; `pass` = coverage certificate |
| §5 freshness bands, §5.4 feeds, §5.5 windows | §3 one interval rule + derived 2·ttl boundary |
| §8 seven budgets | §3 three (fuel/bytes/hops); counters → diagnostics |
| §9 KIF grammar, §24 30 frozen classes, §24.5 ablation, `conservativeExtension` fact | §4: Datalog + ontology‑as‑data; 19/8 domain frozen, protocol versioned; ablation → bench; keep check, drop declaration |
| §11.5–11.6 congruence/preferences, `full` profile | preferences stay (ranking); `full` = one line pinned TODO8 |
| §14–16 checker/bundles/parity T1/T2/T3 | §5: independent verifier + cross‑runtime stability tag |
| §23–26 adapters/backlog/codegen | §6 + generic L0 lens (§9); lens DSL stays v3 |
| §28–33 wire/epochs/blobs/planner/control/self‑gov | §7 Protocol file: 4 performatives, root‑as‑claim, journal‑as‑records |
| §34/§36/§37 + 24 vectors + 9 tamper + 65 reqs | §8 one vector format/runner + registry |
| §29 epochs/N‑of‑M, §32 control states | §7 root‑as‑claim; journal 3 records + recovery rule |

**Reason/status rendering table:** `unsupportedForm/profileNotImplemented/phaseNotImplemented/crossOrgUnsupported` → `unknown(reason)` rendered `unsupported`; `manifestMismatch` → `closureInvalid`; `pinMismatch` keeps field naming; all other codes retained. Public labels and exit codes unchanged.

---

## 11. Reduction acceptance, guardrails, kill criteria

The reduction is accepted only if:
- **R0** every TODO12 §35 capability row maps to a TODO13 row with the same claim and phase; nothing removed except documented machinery equivalences.
- **R1** every TODO12 vector (24 hardening, 9 tamper, legacy‑27 core partition, semantic entries, compose/degrade) passes under TODO13, modulo the §10 rename table.
- **R2** size budgets met (Semantics ≤ 20 KB, Protocol ≤ 8 KB); no rule appears in two places.
- **R3** probes P1–P4 run and answer the same questions; P1 recalibrates fuel; a failing probe changes scope per the stop rule, not the document.
- **R4** checker independence verified (different language, zero shared modules, own CBOR reader); cross‑runtime stability vector green on two runtimes.
- **R5** ontology ablation still decides the profile; the `core+sumo` breadth scene and the compose scene pass with ontology closure recomputed by the checker.

**Order of moves (leverage/risk):** dedup + one vector runner → DAG‑CBOR/CID + CAR closure → pass‑as‑certificate + 3 statuses + interval freshness + derived grades → WASM engine + independent verifier + 3 budgets → ontology‑as‑data + core split + KIF adapter → root‑as‑claim + journal‑as‑records + 4 performatives + single‑CID context → low‑effort capabilities (§9). **Kill criterion per move:** if a vector breaks and cannot be fixed within that move, revert *the move*, not the document.

---

## 12. Honest limits

A lying owner can still sign a false `completeFor` (recorded, detectable later, not prevented). `believed` is not proof. Coverage `den` is a model of the rule graph; `unaccounted` is the escape valve. `full` is frozen, not maintained. The simulator tests the state machine, not the world. A wrong ontology bridge is invisible to the checker (the bridge is asserted; the *closure* is verified, the *mapping* is not). Fuel metering must follow the WASM instruction semantics; the stability vector is what keeps runtimes honest. The two‑tier door is a substrate limit. v1 is one instance; cross‑instance claims are v1.2. No fleet‑scale performance claim. Canonical emission is bounded by fuel; pathological programs refuse rather than lie.

## 13. One line, and the stop rule

**SumOS is a deterministic WASM Datalog engine over content‑addressed claims, with an optional checker‑verified ontology layer, an independent verifier, and a four‑performative wire — refusal, portability, and composition, with every guarantee checked by construction rather than stated in prose.**

**Stop rule (reaffirmed).** This is the last specification revision. Build the probes, publish `bench/RESULTS.md`, and let measurement revise the product. A failing probe changes scope; it does not produce a TODO14.

