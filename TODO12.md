# TODO12 — SUMO: the complete implementable specification

**Status:** draft `1.0` — supersedes `TODO11.md`, `TODO10.md`, `TODO9.md` for specification, plan and rationale.
**Reference semantics:** `TODO8.spec.md` remains the historical full semantics; where this file is silent, nothing else is normative.
**Basis:** `TODO10.feedback.md`, `TODO9.feedback.md`, and the gap analysis of `TODO11` against `docs/sumos/*`.
**Self-contained.** Every normative rule is in this file. Pinned corpora and generated schemas are inputs, not rules.
**One thesis per phase.** §0.9 is the ladder: v1 is one instance with two adapters; the wire is v1.2; epochs and control are v2; self-governance and codegen are v3.

The product, without qualification:

> **`sumo` refuses to evaluate a configuration that fails policy, returns a finding, a proof that an independent checker re-runs from a self-contained bundle, and a ranked repair — and the same policy fires on facts lifted from more than one platform, with the proof naming every platform it cites.**

v1 delivers that inside **one instance** with the NixOS and OCI adapters. Many *instances* on one wire is v1.2, not v1. §0.9 is the ladder and the only authority on which phase a capability ships in.

Three claims in one sentence, each independently testable:

1. **Refusal** — a failing configuration does not evaluate (tier 1, §21.4).
2. **Portability** — any third party re-checks the verdict offline, without our code (§14).
3. **Composition** — one rule, facts from N platforms, one proof (§24, §27).

Claims 1 and 2 are TODO11's thesis, hardened. Claim 3 is the fabric thesis, restored. Both are measurable by a probe before any product code exists (§0.7).

---

## 0. Delta and scope

### 0.1 What TODO12 restores, and why each is implementable

TODO11 was a deliberate vertical slice: certificate core first, fabric deferred. It cut nine capabilities. Six of those cuts were sound; the other three were omissions that made "one semantic control plane, many platforms" untestable. TODO12 restores the omissions and the four cheap cuts, and keeps the three expensive ones cut with stated reasons.

| # | Capability | TODO11 | TODO12 | Why it is implementable now |
|---|---|---|---|---|
| **R-A** | Core vocabulary contract + conservative-extension check | absent | §24, §23.2 | 30 classes, 12 relations, one table; the check is a set comparison, not a reasoner. |
| **R-B** | Subsumption in the core profile | non-goal | §11.3 | Materialized at lift, verified by recomputation (§14.3); the checker never runs a fixpoint. |
| **R-C** | Cross-engine byte identity (T3) | non-goal | §16.3 | Split the contract: **canonical emission, liberal acceptance**. T3 compares emitters on one corpus, not verifiers. |
| **R-D** | Intervals, preferences, congruence-by-form | non-goal | §10.3, §11.5–11.6 | All three are term-level or ordering-level; none needs a fixpoint change. |
| **R-E** | Epochs, revocation, N-of-M ceremony | cut | §29 | Signing bytes are specified; the rest is a pinned list. |
| **R-F** | Federated planner, manifest-union recursion | cut | §31 | Deterministic recursion over pinned manifests with a budget. |
| **R-G** | Peers as facts; `roguePeer`, `stalePeer`, `conflict` | cut | §33 | The mesh is one more claim family; the same engine evaluates it. |
| **R-H** | Lens DSL → lifter/parser/printer/edit + laws | cut | §25 | Gated on 3 hand-written adapters (union §17's own condition), then generated. |
| **R-I** | Adapter breadth: 10 L0 + `linux` + `k8s` | OCI only | §26 | L0 needs a fixture and a parser, no daemon, no wire. |

### 0.2 What stays cut, and why

| Cut | Reason | Cost of reversing later |
|---|---|---|
| Well-founded semantics | Unstratifiable rule sets are a modelling smell; refusing them is cheaper and sounder than a WFS engine in two languages. | High — a second truth definition. |
| Disjunctive and existential heads | Neither has a bounded checker story; both break the "verify joins, never a fixpoint" rule. | High. |
| IDB negation | Same reason; `clearNotEligible` keeps the audit trail honest. | Medium. |
| Distributed fixpoint, consensus, global clock | Freshness is per-claim and pinned (§5); a global clock buys nothing a pin does not. | High. |
| Cross-organization federation (`Mode X`) | Ownership and liability are legal, not technical. Refused with a code. | Low. |
| Java/Graal second engine | Two languages already implement the semantics (§16.1); a third adds cost, not independence, until an external adopter asks. | Low — the ABI is language-neutral. |
| Custom wire framing | HTTP/1.1 + canonical JSON is enough and debuggable with `curl`. | Low. |
| Gossip, multi-writer store | One writer per claim; conflicts are facts (`conflict`), not merges. | Medium. |

### 0.3 Profiles and modes

**Engine profiles** (what the engine computes):

| Profile | Semantics | Used by |
|---|---|---|
| `core` | Stratified Datalog + monotone aggregates + subsumption + intervals + preferences (ranking only) | v1 default; Nix and Go both implement it |
| `full` | `core` + congruence closure + `absent`/`refute` node kinds for IDB-positive absence | reference only; Nix oracle, no Go requirement |

**Ontology profiles** (what vocabulary is load-bearing):

| Profile | Control plane | Corpus role |
|---|---|---|
| `core-only` (default) | `core.kif` — the 30 classes, 12 relations of §24.2 | pinned for crosswalks and reproducibility |
| `core+sumo` | `core.kif` + SUMO upper terms as an additional taxonomy | required by breadth scenes; load-bearing |

The profile is in `context` (§3.4), so answers under different profiles are never silently compared. §24.5 specifies the ablation that decides the default per deployment.

**Modes** (who is talking):

| Mode | Shape | Wire | Keys | Gate | Phase |
|---|---|---|---|---|---|
| **S** | one instance, one owner | none | none | local | **v1** |
| **C** | ≥2 instances, one owner, one host | host-local | claims + manifest signed | local + CI | **v1.2** |
| **F** | ≥2 owners, one organization | required | claims, peers, epoch | federated | **v1.2** |
| **X** | multiple organizations | — | — | refused (`crossOrgUnsupported`) | never |

Mode S is the v1 product. Modes C and F are v1.2 (§0.9): specified here, built there, conformance-tested in §34. A wire that is never built is a wire that is never true, which is why it is a phase and not an aspiration.

### 0.4 The frozen core, in outline

Thirty classes and twelve relations, frozen in §24.2, under which every platform domain is a conservative extension:

```
Service, DeclaredService, ObservedService, Artifact, Image, Version, Process,
Host, Cell, Listener, Socket, User, Secret, File, Capability, Dependency,
Advisory, License, Policy, Peer, Message, Claim, Manifest, Proof, Verdict,
Repair, Patch, Journal, Epoch, Attestation

dependsOn, listensOn, runsAs, provides, declaresRunning, observedListening,
instanceOf, subclass, completeFor, attests, conflict, supersedes
```

Two rules make the core load-bearing rather than decorative:

1. **Every adapter emits `instanceOf` facts into core classes** for its natives (§23.3).
2. **No adapter may define a core relation** or a class name in the core namespace; the conformance kit fails an adapter that invents a parallel `Listener` (§24.4).

That is the whole seam. It is a namespace rule plus a set comparison, which is why it belongs in v1 and not in a later phase.

### 0.5 Non-goals, stated plainly

Fleet-wide `pass`; distributed fixpoint; consensus; global clock; WFS; disjunctive heads; existential heads; head negation; IDB negation in `core`; cross-org federation; gossip or multi-writer store; Java/Graal engine; custom framing; cross-*engine* byte identity of *accepted* proofs (emitted proofs are canonical, §16.3); remote actuation (the wire proposes, never executes); automatic policy authoring; ML ranking.

### 0.6 Invariants

| # | Invariant | Enforced by |
|---|---|---|
| **V1** | Never a false `pass` | §19 conditions 1–7 |
| **V2** | Absence of evidence is `unknown`, never a negative | §4.2 |
| **V3** | Every `proved` verdict carries a proof an independent checker re-runs offline | §14, §17 |
| **V4** | An invalid proof is *rejected*, never downgraded | §14.2 |
| **V5** | Provenance never upgrades: `fixture` never becomes `observed` | §1.5 |
| **V6** | Every refusal names a reason code | §4.3 |
| **V7** | The prefix is part of the hash: store paths, feed pins and domain tags are canonical | §7 |
| **V8** | Evaluation is deterministic: same inputs, same bytes, same verdict | §8.2 |
| **V9** | Pins are mandatory: profile, semantics version, claim ids, manifest id, policy ids, closure, limits, `evaluatedAt`, clock policy, engine id | §3.4 |
| **V10** | A core relation means the same thing on every platform | §24.4 |
| **V11** | Actuation is local, verified and reversible | §32 |
| **V12** | The checker shares no code with any engine | §14.1 |
| **V13** | The mesh is evaluated by the same semantics it carries | §33 |
| **V14** | No capability is claimed that a conformance vector does not exercise | §34.5 |

### 0.7 The four probes, and the stop rule

Four probes, each a single Go program under `bench/probe/`, synthetic inputs, no VM, no network. They run **before M1** and their numbers set the budgets. Each has a kill criterion that changes the product, not the document.

| Probe | Question | Kill |
|---|---|---|
| **P1 `refute`** | On a host-shaped claim (10³ services, 10³ ports, 10² paths), what are join candidates, survivors per subject, certificate bytes and check time for the firewall policy? | If `clear` is permanently `unknown`, the product is findings-only; retitle and cut §19. |
| **P2 `lift`** | Does the NixOS lift produce byte-identical claims across two runs, two stores, two `NIX_PATH`s? | If not, fix the lift before any checker work; `T2` is the trust boundary. |
| **P3 `door`** | Time from `nix eval` to refusal on the 395-fact postgres config; time for the full gate in CI. | If tier 1 exceeds 2 s, tier 1 is lint-only and the headline says so. |
| **P4 `compose`** | Two adapters, one join: can a policy cite premises lifted from NixOS and from an image manifest, and does the checker verify both without the wire? | If not, §24 is wrong; fix the seam before any second adapter. |

**Stop rule.** This is the last specification revision. Build P1–P4, publish the numbers in `bench/RESULTS.md`, and let measurement revise the product. A failing probe changes scope; it does not produce TODO13.

### 0.8 Normative order

When two statements conflict, the earlier wins: (1) JSON Schemas in `spec/schemas/`, generated from §1–§4, §18, §19; (2) this document's numbered sections; (3) generated Appendices A–C; (4) `TODO8.spec.md`; (5) narrative in `docs/sumos/*`, which is historical and never normative.

A table that repeats a rule is a view of the section it names. If a table and its section disagree, the section wins and the table is a bug.

**Contents.** §0 delta and scope · §1–6 model, claims, context, verdict, freshness, ownership · §7–8 bytes and determinism · §9–13 language, builtins, semantics, refutation, conflict · §14–17 proofs, checker, bundles, parity, conformance · §18–22 products, coverage, store, CLI, metavisor · §23–27 adapters, core vocabulary, codegen, backlog, cross-platform policies · §28–33 wire, epochs, blobs, planner, control, self-governance · §34–38 test suite, honesty, scenes, CI, threats · §39–43 milestones, requirements, risks, limits, open items · Appendices A–F.

---

### 0.9 The convergence ladder

TODO11 cut too much and TODO12 restored everything at once. Both fail the same test: a phase that ships nothing cannot be evaluated, and a phase that ships everything cannot be finished. The ladder is the synthesis. Each phase is a product with its own probes, its own acceptance, and its own kill criteria.

| Phase | Ships | Modes | Milestones | Requirements |
|---|---|---|---|---|
| **v1** | refusal, finding, proof, offline re-check, bundle, ranked repair, coverage **reporting**, frozen core vocabulary, composition of NixOS + OCI in one instance | S | M0, M1, M2, M3, M5, M6 | R-1–R-51, R-62–R-65 |
| **v1.1** | coverage **exactness**, `pass`, the ablation, `linux` and `k8s` adapters (declared vs observed join) | S | M4, M7 | R-59, R-60, R-61 |
| **v1.2** | the wire: eight performatives, pins, FETCH/BLOB, SUBSCRIBE/NOTIFY, federated `clear` and federated `pass` | C, F | M8 | R-52, R-53 |
| **v2** | epochs, ownership, revocation, N-of-M, PROPOSE/ACCEPT, control apply + journal + rollback | C, F | M9 | R-54–R-57 |
| **v3** | peers as facts, the mesh verdict, lens codegen, L0 breadth | C, F | M10 | R-58 |

**The entry rule.** A phase starts only when the previous phase's probes pass and its acceptance is green. A phase that slips does not delay its predecessor, and it is not re-labelled as part of it.

**The honesty rule.** A capability is claimed in v1 only if it appears in the v1 row. Everything in the other rows is *specified* and *not implemented*; the CLI returns `unsupported(phaseNotImplemented)` for it, and §35 marks it unclaimed. There is no "partially".

**The phase order is forced by the substrate, not by preference:**

1. Portability needs a checker before a wire, because a wire that cannot be re-checked is a wire that cannot be trusted.
2. Composition needs two adapters before many, because the second adapter is where the vocabulary contract is tested.
3. Coverage needs the ablation before `pass`, because a `pass` without a measured `den` is a guess.
4. The wire needs two engines before federation, because a peer that cannot reproduce our bytes cannot verify our proofs.
5. Epochs need the wire, because revocation is a wire fact.
6. Self-governance needs everything, because the mesh is one more system under the semantics.

Each ordering has a kill criterion in §41, and a phase that fails it is cut, not deferred.

## 1. Model

### 1.1 Terms

| Kind | Syntax | Notes |
|---|---|---|
| `sym` | `nginx`, `CVE-2026-9999`, `systemd.unit` | `[A-Za-z][A-Za-z0-9._-]*`, ≤ 255 bytes |
| `str` | `"a b"`, `"sha256:…"` | UTF-8, ≤ 4 KiB, escapes `\\ \" \n \t \uXXXX` |
| `num` | `443`, `-1`, `0` | signed 64-bit integer. No floats, no exponents, ever |
| `var` | `?x`, `?port` | rules only; a fact with a `var` is `unsupportedForm` |
| `list` | `[80, 443]` | ordered, ≤ 1024 elements, homogeneous after normalization |
| `iv` | `iv(80, 90)`, `iv(80, inf)` | closed integer interval; §10.3 |
| `form` | `form("a","b")` | nested; ≤ 8 depth |

Term comparison for ordering is canonical-byte comparison of the encoded term (§7.2). There is no numeric coercion between kinds: `"443"` and `443` are different terms, and a builtin that needs a number rejects a string with `{"err":"type"}`.

### 1.2 Facts

```json
{"pred":"listensOn","args":[{"sym":"postgres"},{"num":5432}],
 "family":"service.listener","form":"fact",
 "meta":{"seq":12,"sensorGrade":"artifact","observedAt":1765000000,"ttl":86400,
         "versionToken":"v1","source":{"lens":"nixos","artifact":"sha256:…","flakeLock":"sha256:…"}}}
```

`form ∈ {fact, taxonomy, observation, import}`. Only `fact` and `taxonomy` may carry `ttl = 0`. A derived fact is a proof node, never a claim fact (§11.1, §7.3).

### 1.3 FactMeta

| Field | Type | Rule |
|---|---|---|
| `seq` | int | position within the chunk, ascending, dense from 0 |
| `sensorGrade` | `artifact \| sealed \| scan \| sampled` | §1.4 |
| `observedAt` | int | unix seconds, pinned by the lift, never `now` |
| `ttl` | int | seconds; `0` means timeless |
| `versionToken` | string | opaque identity of the observed version; compared, never parsed |
| `source` | object | `{lens, artifact, flakeLock?}`; `artifact` is a content hash |
| `attest` | object? | `{peer, sig, epoch}` for foreign facts |

### 1.4 Grades

**Sensor grades** describe how a fact was obtained:

| Grade | Meaning | Licenses absence? |
|---|---|---|
| `artifact` | read from a declaration or manifest file | yes, for families it enumerates |
| `sealed` | read from a registry or store that enumerates the family completely | yes |
| `scan` | read from a runtime probe that may miss | no |
| `sampled` | read from a sample | no |

**Support grades** describe why a verdict is believed:

| Grade | Meaning | May support `pass`? |
|---|---|---|
| `proved` | a valid proof exists | yes |
| `believed` | the proof is absent but the claim is attested and fresh | no |
| `assumed` | fixture or simulation | no |

Absence is licensed only by `artifact`/`sealed` for the exact family, and only for the exact `versionToken` seen at `observedAt` (§5.3). A `scan` fact may prove presence; it can never prove absence.

### 1.5 Provenance invariants

1. `sourceClass` never upgrades. `fixture` stays `fixture` through transport, derivation and repair.
2. A receiver assigns the grade; the sender's grade is advisory and is recorded as `claimedGrade`.
3. `versionToken` never mutates for a fact identity; a new observation is a new fact with a new `seq`.
4. Re-labelling a fact is a new claim with a new manifest; the old claim stays.

---

## 2. Claims, manifests, families, chunks

### 2.1 Claim

```json
{"id":"sha256:…","source":{"lens":"nixos","artifact":"sha256:…","flakeLock":"sha256:…"},
 "completeFor":[{"family":"service.listener","grade":"artifact","versionToken":"v1"}],
 "facts":[…],"chunk":{"index":0,"of":2},"manifest":"sha256:…","sig":null}
```

A claim is the unit of provenance. Its `id` is a hash over the canonical claim body without `id` and `sig`. All facts in one claim share one `source`; a lift that reads two artifacts emits two claims.

### 2.2 Manifest

A manifest states which claims and chunks exist, so that dropping one is detectable:

```json
{"id":"sha256:…","claims":[{"id":"sha256:…","chunks":2,"facts":12043}],
 "families":{"service.listener":12043},"totalFacts":12043,"sig":null}
```

The manifest is pinned in `context` (§3.4). A bundle whose claims do not equal `manifest.claims` is `manifestMismatch`; so is a claim whose `chunk.of` exceeds the manifest count.

### 2.3 Families and chunks

- A **family** is a predicate namespace plus a population contract: `(family service.listener)` means "every listener of every service in scope".
- A family may span chunks. A **chunk** is at most 10,000 facts and at most 1 MiB of canonical bytes; exceeding either is `resourceLimitExceeded` at lift time, never a truncation.
- A truncated chunk never claims completeness. `completeFor` lists families, never predicates and never facts.
- `facts` is sorted by `contentHash` and deduplicated: equal hashes mean equal facts, because the hash covers the whole fact including `meta`.

### 2.4 Family population contract

Every family declares, in its adapter manifest: `enumerating` (the adapter sees the whole population) or `sampling`. `naf` and `completeFor` are legal only over `enumerating` families. This is a static property of the adapter, not a runtime claim, and the conformance kit checks it against fixtures.

---

## 3. Context, pins, budgets

### 3.1 Context

The context is the immutable envelope of one evaluation. It travels inside every bundle and inside every proof node that cites it.

```json
{"profile":{"engine":"core","ontology":"core-only","eval":"production"},
 "semantics":"12.0","claims":["sha256:…"],"manifest":"sha256:…","policies":["sha256:…"],
 "closure":"sha256:…","limits":{"maxFacts":200000,"maxNodes":200000,"maxItems":10000,
 "maxCandidates":5000000,"maxDepth":64,"maxBytes":8388608,"maxWireHops":8},
 "evaluatedAt":1765000000,"clock":{"mode":"pinned","skew":0},
 "engine":{"id":"go/1.0.0","checker":"py/1.0.0"},"ontologyProfile":"core-only"}
```

### 3.2 Closure

`closure` is the hash of the evaluation closure: the lift inputs (`flake.lock`, adapter version, artifact hashes) plus the rule set plus the policy pack plus the builtin table version. Two evaluations with the same closure and the same `evaluatedAt` must produce the same bytes (V8).

### 3.3 Budgets are logical

Every budget counts work, not wall-clock: `maxCandidates` counts join candidates, `maxNodes` counts proof nodes allocated, `maxItems` counts refutation survivors per subject. Wall-clock appears only in the CLI's `--timeout`, which is a *client* concern and produces `cancelled`, never `unknown`.

### 3.4 Pins are mandatory

Eleven pins, all required, all compared by exact equality: engine profile, ontology profile, eval profile, semantics version, claim ids, manifest id, policy ids, closure, limits, `evaluatedAt`, clock policy, engine id. A missing or unequal pin is `pinMismatch` with the pin named in `missing` (§4.3). There is no "best effort" match, and no version range negotiation: a peer one semantics version behind is `refuse(semanticsMismatch)`, because a verifier that guesses is not a verifier.

### 3.5 Timeless evaluations

`evaluatedAt = 0` means "timeless": every fact must have `ttl = 0`, `ageAtEval = 0`, and the resulting bundle is a pure function of its closure, so it is a substitutable store path. A claim with any `ttl > 0` fact requires `evaluatedAt > 0` and `evaluatedAt >= observedAt`; otherwise `pinMismatch`. Negative ages never exist.

---

## 4. Verdict, status, reasons, exits

### 4.1 Verdict

```json
{"status":"violation","findings":[…],"coverage":null,
 "support":{"grade":"proved","freshness":"fresh"},"reasons":[],
 "proofs":[…],"repairs":[…]}
```

### 4.2 Statuses

| Status | Condition | Exit |
|---|---|---|
| `violation` | a proof derives a finding instance and every root fact is a fact (not a fixture in `production` mode) | 1 |
| `clear` | no finding, and every absence in scope is refuted by a valid `refuted` certificate | 0 |
| `pass` | `clear` + bounded cell + exact coverage + fresh feeds (§19) | 0 |
| `unknown` | a premise is missing, blocked, stale or over budget | 2 |
| `unsupported` | the input is outside the implemented fragment | 2 |

`unknown` and `unsupported` are first-class answers and are never collapsed into `clear`. `proofs` is empty for `unknown`/`unsupported`; one element for a ground goal; one per finding for an open goal; one certificate per policy for `clear`/`pass`.

### 4.3 Reasons

A refusal names exactly one primary reason plus optional secondary reasons.

| Code | Meaning |
|---|---|
| `missingFamily` | the family is not in any claim |
| `incompleteFamily` | the family is present but not `completeFor` this `versionToken` |
| `staleKnowledge` | `ageAtEval > maxAge` for a feed or a fact's `ttl` |
| `sensorGradeInsufficient` | a `naf`/`completeFor` basis is below the policy's required grade |
| `clearNotEligible` | the policy body has a positive IDB premise |
| `domainNotEnumerable` | the guard family is not `enumerating` |
| `resourceLimitExceeded` | a budget was hit; `missing` names it |
| `pinMismatch` | a pin is missing or unequal; `missing` names it |
| `manifestMismatch` | claims and manifest disagree |
| `proofInvalid` | the checker rejected a proof |
| `refutationIncomplete` | a certificate omitted a survivor |
| `inconsistentPolicy` | `disjoint` fired within one policy's scope |
| `internalError` | the engine derived a violation the proof does not contain |
| `unsupportedForm` | outside the fragment (§9.3) |
| `profileNotImplemented` | the profile is not built |
| `crossOrgUnsupported` | Mode X |
| `semanticsMismatch` | a wire peer is on another semantics version |
| `cancelled` | client timeout |

### 4.4 Exit codes

`0` clear/pass · `1` violation · `2` unknown/unsupported · `3` CLI or input error (parse, usage, missing file) · `4` bundle or checker failure (a verdict exists but it cannot be trusted as delivered).

Distinction that matters: `3` is "you asked wrongly", `4` is "we produced something and it failed its own check". `4` is always a bug on our side, never the user's.

---

## 5. Freshness and knowledge

### 5.1 Age

```
ageAtEval(f) = 0                        if f.meta.ttl == 0
             = evaluatedAt - f.meta.observedAt      otherwise
```

Freshness bands from `ageAtEval` and `ttl`: `fresh` (≤ `ttl`), `aging` (≤ 2·`ttl`), `stale` (> 2·`ttl`). A `stale` fact may still support a `violation` finding, marked `historical`; it may never support `clear` or `pass`.

### 5.2 Skew

`clock.mode ∈ {pinned, measured}`. In `pinned`, `skew = 0` and `intakeAt` is unused. In `measured`, the receiver records `intakeAt` and the contract requires `|intakeAt - observedAt| ≤ clock.skew`; a violation is `clockAnomaly`, which blocks absence licensing but not findings.

### 5.3 Absence licensing

A `naf` node is valid only if, for its ground atom and family:

1. the family is `enumerating` (§2.4),
2. `completeFor` names the family at the fact's `versionToken`,
3. the sensor grade is `artifact` or `sealed`,
4. the fact is not `stale`,
5. the policy's `requireGrade`, if set, is met.

All five are re-checked by the checker from the bundle. A missing condition is `incompleteFamily`, `sensorGradeInsufficient` or `staleKnowledge`, in that priority order.

### 5.4 Knowledge relativization

Facts that depend on an external feed (advisories, licenses, price lists) carry a **feed pin**: `{"feed":"osv","digest":"sha256:…","asOf":1765000000}`. A policy may declare `maxAge`. If `evaluatedAt - asOf > maxAge`, the verdict is `unknown(staleKnowledge)` and any claim of completeness becomes `absoluteClaim` — non-conformant, and the checker rejects it.

### 5.5 Windows

A policy may carry `window: {from, to}`. Outside the window the policy is `inactive`, reports `[]`, and contributes nothing to coverage. Windows are compared against `evaluatedAt`, never against wall-clock.

---

## 6. Scopes, cells, ownership, epochs

### 6.1 Scope

A scope is a named set of families plus a boundary: `host:<id>`, `cell:<id>`, `org:<id>`. Coverage and `pass` are always scoped. There is no unscoped `pass` in this specification, at any profile.

### 6.2 Cell

A cell is the largest unit that may carry a `pass`: one owner, one clock policy, one policy pack, one closure family set. `cell` is declared, not inferred, and a bundle names it. `fleetScopeNotBounded` is returned for any `pass` request whose cell is `fleet:*`.

### 6.3 Ownership

Every family has exactly one owner (a public key) per epoch. Ownership is asserted by an `epoch` record (§29.2), signed. A claim whose `source.lens` is not owned by the signer at that epoch is `unauthorizedClaim` and is rejected at intake, not at evaluation.

### 6.4 Epoch

An epoch is a monotone integer per owner. Keys rotate by publishing a new epoch that lists: `owner`, `epoch`, `keys[]` (with `notAfter`), `revoked[]`, `families[]`, and `supersedes`. An epoch record is itself a claim, so it is pinned and archivable like any other.

---

## 7. Canonical bytes and identity

### 7.1 Canonical JSON

UTF-8, no BOM, no trailing newline inside a hashed body. Object keys sorted by UTF-8 byte order. No insignificant whitespace. Integers only: no floats, no exponents, no `-0`. Strings NFC-normalized, escaped only for `"`, `\`, and code points below `0x20`. Arrays keep their declared order; where a set is meant, the producing rule sorts it (§8.3).

### 7.2 Hashes

```
hash(domain, bytes) = "sha256:" + hex(sha256(domain || 0x00 || bytes))
```

Domain tags, one per object kind: `sumo-fact`, `sumo-claim`, `sumo-manifest`, `sumo-context`, `sumo-proof`, `sumo-node`, `sumo-verdict`, `sumo-policy`, `sumo-pack`, `sumo-bundle`, `sumo-patch`, `sumo-epoch`, `sumo-wire`, `sumo-lens`, `sumo-corpus`.

The tag prevents a fact hash from ever being accepted as a claim hash. A hash computed without the tag is not a `sumo` hash; there is no legacy mode.

### 7.3 Identity rules

| Object | Identity |
|---|---|
| fact | `hash("sumo-fact", canonical(fact))` — includes `meta` |
| claim | `hash("sumo-claim", canonical(claim without id, sig))` |
| manifest | `hash("sumo-manifest", canonical(manifest without id, sig))` |
| proof | `hash("sumo-proof", canonical(proof))` |
| node | `hash("sumo-node", canonical(node without id))` |
| patch | `hash("sumo-patch", canonical(patch without id, status))` |
| bundle | `hash("sumo-bundle", canonical(bundle without id, sig))` |

A `derived` fact is not hashable and never exists as data (§1.2), so the fact domain is total over claims.

### 7.4 Repairs

`repairId = hash("sumo-patch", canonical({lens, pointer, beforeHash, afterHash}))`. `beforeHash`/`afterHash` are hashes of the *rendered* source fragment, not of facts, so a repair is verifiable against the file a human will edit.

---

## 8. Budgets and determinism

### 8.1 Budgets

| Budget | Default | Unit | On exceed |
|---|---|---|---|
| `maxFacts` | 200,000 | facts per evaluation | `resourceLimitExceeded(maxFacts)` |
| `maxNodes` | 200,000 | proof nodes | `resourceLimitExceeded(maxNodes)` |
| `maxItems` | 10,000 | refutation survivors per subject | `resourceLimitExceeded(maxItems)` |
| `maxCandidates` | 5,000,000 | join candidates, counted during joins | `resourceLimitExceeded(maxCandidates)` |
| `maxDepth` | 64 | derivation depth | `resourceLimitExceeded(maxDepth)` |
| `maxBytes` | 8 MiB | bundle size, uncompressed | `resourceLimitExceeded(maxBytes)` |
| `maxWireHops` | 8 | planner recursion | `resourceLimitExceeded(maxWireHops)` |

A budget is checked when the work is done, not after: candidate counting happens inside the join loop, so a runaway join stops at the bound rather than after materializing.

### 8.2 Determinism contract

Same closure, same claim bytes, same policy bytes, same profile, same `evaluatedAt` ⇒ **byte-identical verdicts** across runs, across stores, across machines, and across the two engines (`T2`, `T3`).

Determinism is achieved by fixing, in normative order:

1. **Literal order** in a rule body: sort by `(kind, predicate, arity, canonical bytes of the literal after alpha-normalizing its own variables)`. Dedupe only raw-equal literals; if two distinct literals tie under the key, refuse the rule set (`unsupportedForm`) — never drop a distinct literal.
2. **Join order**: left-deep in literal order; hash joins on already-bound variables; the first unbound literal in sorted order becomes the next driver.
3. **Set outputs**: sort by canonical bytes.
4. **Tie-breaks**: whenever two results are equally valid, the lexicographically smaller canonical bytes wins.
5. **Iteration**: fixpoint iterates to convergence; the final set is sorted, so iteration order never leaks.

### 8.3 What is not deterministic, and is therefore not emitted

Wall-clock, memory, GC, goroutine/promise order, map iteration order, filesystem order, locale, timezone, `NIX_PATH` order (the lift sorts and pins it), and hostname. Any of these appearing in a hashed body is a bug in the emitter, not a limitation of the model.

---

## 9. Language

### 9.1 Grammar KIF/1

```
program   := form*
form      := fact | rule | decl
fact      := '(' sym term* ')'
rule      := '(' 'rule' name '(' head ')' ('(' 'when' lit ')')+ ('(' 'then' lit ')')? ')'
head      := '(' sym term* ')'                      ; no disjunction, no negation, no 'exists'
lit       := '(' sym term* ')'                      ; positive
           | '(' 'not' '(' sym term* ')' ')'        ; NAF
           | '(' 'builtin' name term* ')'           ; sugar for the builtin predicate
decl      := '(' 'family' sym prop* ')'
           | '(' 'class' sym ')' | '(' 'subclass' sym sym ')'
           | '(' 'relation' sym ('domain' sym)+ ')'
           | '(' 'disjoint' sym sym ')'
           | '(' 'policy' sym prop* ')' | '(' 'prefer' name name ')'
           | '(' 'default' name term ')'            ; soft value, ranking only
           | '(' 'lens' sym prop* ')'
           | '(' 'conservativeExtension' sym sym str ')'   ; §24.4
prop      := '(' sym term ')'
```

Whitespace and `;`-to-end-of-line comments are insignificant. `#` is not a comment.

### 9.2 Normalization

1. NFC strings; strip leading `+` from numbers; reject `007`-style leading zeros except `0`.
2. Sort rule bodies per §8.2 rule 1.
3. Alpha-normalize rule variables to `?v0..?vn` in first-occurrence order after body sorting.
4. `rule` name plus a dense index within the program is the rule id: `firewall#3`. Rule ids are stable under unrelated edits because they are assigned from source order, which the lift pins.
5. `default` values are resolved at load time, never at match time.

### 9.3 Well-formedness and the implemented fragment

A program is rejected (`unsupportedForm`) if it has:

1. a variable in a fact; 2. an unsafe rule (a head or NAF variable not bound by a positive body literal); 3. an arity or type mismatch against the relation declaration; 4. negation of an IDB predicate in `core`; 5. an aggregate over a recursive predicate; 6. a `subclass` cycle; 7. a class name in the core namespace not declared in `core.kif` (§24.4); 8. two distinct literals tying under the sort key (§8.2); 9. a `policy` without `scope`, `requireGrade` or `maxAge` where required; 10. an unstratifiable program (§9.4).

**Clear-eligible fragment.** A policy's absence answer (`clear`) is computable only if every body literal of the negated goal is EDB or a builtin. A policy with a positive IDB premise still produces findings; its absence answer is `unknown(clearNotEligible)`. The lift materializes taxonomy closure into EDB facts (§11.3), so ordinary policies remain clear-eligible.

### 9.4 Stratification

Build the predicate dependency graph with edges: head → body (positive), head → body (negative, marked), head → aggregate source, and `subclass` closure edges. Compute SCCs (Tarjan). A negative or aggregate edge inside an SCC is unstratifiable ⇒ `unsupportedForm`. Levels are computed on the condensation DAG. Positive family inputs must be EDB families; an IDB family input to an aggregate is unstratifiable.

---

## 10. Builtins

Fourteen, closed. A program using a fifteenth name is `unsupportedForm`.

| Builtin | Arity | Result |
|---|---|---|
| `arith(op,a,b,r)` | 4 | `op ∈ {+,−,×,÷,mod}`; `r = {"ok":num} \| {"err":"overflow"\|"divZero"}` |
| `count(F,n)` | 2 | `n = card{f : family(f)=F, f in any chunk of any pinned claim}`; witness ids carried |
| `sum(F,field,n)` | 3 | integer sum over a numeric field; overflow ⇒ `{"err":"overflow"}` |
| `greaterThan(a,b)` / `lessThan(a,b)` | 2 | `num/num`; `str/str` where both match semver ⇒ version order; otherwise code-point order; mixed ⇒ `{"err":"type"}` |
| `equal(a,b)` | 2 | canonical-byte identity, never coercion |
| `inList(x,L)` | 2 | membership by canonical bytes |
| `versionInRange(v,lo,hi)` | 3 | semver range, `lo`/`hi` inclusive, `inf` allowed |
| `intervalContains(iv,x)` | 2 | §10.3 |
| `intervalOverlaps(iv1,iv2)` | 2 | §10.3 |
| `familyComplete(F,tok)` | 2 | true iff `completeFor` names `F` at `tok` with grade `artifact`/`sealed` |
| `licenseAllows(spdx,use)` | 2 | from the pinned license table; `{"err":"unknownLicense"}` otherwise |
| `owns(pubkey,family)` | 2 | epoch lookup (§6.3) |
| `withinWindow(policy,t)` | 2 | §5.5 |

**Binding modes.** Builtins are `det` (all inputs bound), `semidet` (one output), or `test` (no output). `count/2` and `sum/3` are `semidet`; a rule that binds a variable from `count` is legal and the variable is functional. Two `semidet` builtins binding the same variable is checked by `equal` semantics at solve time, not by unification.

### 10.1 Error values

Errors are values, not exceptions: `{"err":"type"|"overflow"|"divZero"|"unknownLicense"|"arity"}`. A literal that yields an error **fails the match** and records the error as a reason on the enclosing node, so `unknown` can be explained. An error never aborts the evaluation.

### 10.2 Semantics of comparison

`greaterThan`/`lessThan` never coerce. `"10" < "9"` is true (code-point); `10 < 9` is false. If either side is a semver-shaped string *and* the relation declares `semver` domain, version order applies; otherwise code-point. The relation declaration is authoritative, so the same rule means the same thing on every platform (V10).

### 10.3 Intervals

`iv(lo,hi)` with integer bounds, `hi = inf` allowed, `lo ≤ hi`. Normalization merges adjacent intervals in a list; overlapping intervals in one term are `unsupportedForm`. `intervalContains(iv(lo,hi), x)` is `lo ≤ x ≤ hi`. `intervalOverlaps` is `max(lo1,lo2) ≤ min(hi1,hi2)`. Intervals are a term kind, not a new evaluation: no fixpoint change, which is why they are in `core`.

### 10.4 Aggregates

Monotone only: `count`, `sum`, `max`, `min` over a family that is EDB and stratified above its sources. An aggregate is computed once per stratum from the final set of its source stratum. Non-monotone aggregates (e.g. "the maximum is unique") are `unsupportedForm`.

---

## 11. Semantics

### 11.1 Fixpoint

Least fixpoint of the immediate-consequence operator over the stratified program. Strata evaluated in level order; within a stratum, naive iteration with dedup on fact identity until no new facts. Only `derived` facts enter during evaluation and none leave: the proof records them.

### 11.2 Subsumption (core)

Classes are a DAG over `subclass`. A ground `instanceOf(x, C)` holding for `C` also holds for every ancestor of `C`. Two implementations are conformant only if they agree on the *materialized* form: the lift emits `instanceOf` facts for each native class, and the claim also carries the closure (`instanceOf(x, Service)` for every `NixosService x`), with `taxonomy` form and the source `subclass` facts cited in `source`.

Why materialized: the checker must verify subsumption without running a fixpoint (§14.3), and the closure is small (classes ≤ 200, instances ≤ facts). The materialized facts are *checked*, not trusted: the checker recomputes the closure from the `subclass` facts in the same claim and compares sets. A mismatch is `proofInvalid`.

Subsumption is not optional in `core`; a program that needs it and lacks the closure is `incompleteFamily`, never silently under-derived.

### 11.3 Taxonomy closure contract

For every claim:

1. `subclass` facts are `taxonomy` form, `ttl = 0`, `sensorGrade = artifact`.
2. `instanceOf` closure facts carry `source.derivedFrom = [subclass fact ids]`.
3. The closure is the transitive closure of `subclass` composed with the asserted `instanceOf` facts, restricted to classes reachable in one claim.
4. No `subclass` fact crosses claims: a cross-claim subclass is `unsupportedForm`, because a claim must be self-verifying.

### 11.4 Negation as failure

NAF over a ground atom is true iff the atom is absent from the claim **and** §5.3 holds. NAF is legal only over EDB predicates whose family is `enumerating`. `absent`/`refute` are `full`-profile node kinds; `core` uses the `refuted` certificate (§12.4).

### 11.5 Preferences

`(prefer A B)` and `(default rule value)` affect **ordering only**: repair ranking, finding order, and the order of `reasons`. They never change truth, never suppress a finding, and never produce `clear`. A preference cycle is `unsupportedForm`. Ranking is: preference order first, then blast radius (number of affected subjects), then `repairId` bytes.

### 11.6 Congruence (`full` profile only)

`equal` facts over ground terms induce a union-find; congruence closure rewrites ground terms to their representative before matching. Refused in `core` with `unsupportedForm`, because congruence changes the meaning of every predicate and the checker would need the same rewrite to verify absence.

### 11.7 What the semantics deliberately does not do

No WFS, no disjunctive heads, no existential heads, no head negation, no IDB negation in `core`, no non-monotone aggregates, no arithmetic over floats, no string interpolation, no user-defined builtins, no rewriting, no probabilistic facts, no temporal operators beyond `window`.

---

## 12. Gate decomposition and refutation

### 12.1 Decomposition

`gate` has no goal argument. It decomposes into one sub-question per policy:

| Policy shape | Question | Answer |
|---|---|---|
| `(policyViolation P ...)` with a bound subject | "does P hold for some subject?" | `violation` with each instance |
| the same, for absence | "does P hold for **every** subject in the guard family?" | `clear` iff every subject is refuted |

The guard family is declared by the policy (`scope`), and its population defines the subject inventory. No inventory ⇒ `unknown(domainNotEnumerable)`.

### 12.2 Guard inventory

`inventory(policy) = sort({x : guardFact(x, …) ∈ claim, family(guardFact) = scope.family})`. The inventory is recomputed by the checker from the bundle, not trusted from the verdict (`X6`).

### 12.3 Join-driven refutation

For each subject `x`, refutation enumerates candidates by **semi-join over positive body literals**, never by Cartesian product over the universe:

1. Bind the subject from the guard.
2. For each positive literal in sorted order, semi-join against matching EDB facts.
3. Each surviving binding is a **candidate**; candidates minus those satisfying a NAF premise or a builtin failure are **survivors**.
4. A subject with zero survivors is **refuted**.
5. Budgets count post-guard candidates, and `maxItems` counts survivors per subject.

The checker performs the same joins. It never computes a policy fixpoint; it evaluates one ground goal per subject against the pinned claims.

### 12.4 The `refuted` certificate

One node per policy, not per subject:

```json
{"kind":"refuted","goal":"(policyViolation firewall ?s)","policy":"sha256:…",
 "inventory":["postgres","nginx"],"items":[{"subject":"postgres","survivors":[]},
 {"subject":"nginx","survivors":[]}],"children":[…]}
```

`inventory` is sorted and complete; `items` is sorted by subject and covers `inventory` exactly. A missing subject or a dropped survivor is `refutationIncomplete`. This node is the root of `clear`: absence always has a named, recheckable basis.

### 12.5 Refutation of IDB-positive policies

Not available in `core` (`clearNotEligible`). In `full`, a positive IDB premise requires the nested `refute` node, which is a bounded search over the premise's own guard inventory, depth-limited by `maxDepth`.

---

## 13. Inconsistency and conflict

### 13.1 `disjoint`

`(disjoint A B)` for two classes is the only consistency rule the lift may emit. If a subject is `instanceOf` both, the policy scope containing it is `unknown(inconsistentPolicy)`; other scopes are unaffected (`X` in the ledger: scope the poison).

### 13.2 Conflicting observations

Two facts for the same functional relation (`listensOn`, `runsAs`, `declaredRunning`) with different values and overlapping validity produce a `conflict` fact: `(conflict pred args1 claim1 args2 claim2)`. A conflict blocks absence licensing in that family and marks the finding as `contested`. It never silently picks a winner, and it never blocks a positive finding.

### 13.3 Contested absence

If any family in a `naf` basis is contested, the `naf` node is invalid and the answer is `unknown(conflict)` — a distinct code from `incompleteFamily`, because the fix is different (resolve the conflict, not extend the scan).

---

## 14. Proofs and the checker

### 14.1 Independence

The checker is `checker/sumo_check.py`, Python standard library only, with two vendored files: an ed25519 verifier and a canonical-JSON encoder. It imports no engine code, starts no subprocess, opens no socket, and reads nothing outside the bundle. Its own hash is pinned in `context.engine.checker`.

This is a hard boundary: a shared canonical encoder is a shared bug. The vendored encoder is a separate 120-line transcription of §7.1 with its own test vectors, not an import.

### 14.2 Node kinds

| Kind | Fields | Meaning |
|---|---|---|
| `fact` | `id` | cites a claim fact by content hash |
| `builtin` | `name`, `args`, `result` | a builtin application with a checked result |
| `rule` | `rule`, `bindings`, `children[]` | one rule instance; `bindings` is sorted by variable |
| `naf` | `atom`, `basis{claim,family,grade,versionToken,age}` | proven absence; basis must satisfy §5.3 |
| `present` | `atom`, `id` | the atom exists, so a NAF premise failed |
| `aggregate` | `op`, `family`, `witnesses[]` | a monotone aggregate with its witness ids |
| `subtree` | `id` | structural sharing; the referenced node must appear earlier |
| `foreign` | `peer`, `attest`, `sig`, `epoch` | an attested foreign fact, signature checked |
| `congruence` | `lhs`, `rhs`, `witness` | `full` only |
| `refuted` | §12.4 | a clear certificate |

Every node has `id = hash("sumo-node", canonical(node without id))`. The same id appearing in two proofs must have identical bytes; otherwise `proofInvalid` (this closes the splice attack).

### 14.3 The checker, step by step

1. Canonical-parse the bundle; reject on any parse error (`proofInvalid`).
2. Verify `bundle.id` and every object hash; a re-hashed object that changes semantics is caught at step 8, not here.
3. Verify `manifest.claims == claims` and each claim's chunk count; `manifestMismatch`.
4. Verify `context` equality across all proofs; `pinMismatch`.
5. Verify pins: profile, ontology, semantics, closure, `evaluatedAt`, limits, engine ids.
6. Recompute each claim id and each fact id.
7. **Recompute taxonomy closure** from `subclass` facts and asserted `instanceOf` facts; compare to the closure facts in the claim; mismatch ⇒ `proofInvalid`.
8. Re-derive each proof bottom-up: every `fact` node must exist in the pinned claims; every `rule` node must be an instance of the named rule with the stated bindings; every child must be present.
9. **Recompute the guard inventory** per policy from the claims; compare to `refuted.inventory`; a shrink is `refutationIncomplete`.
10. **Re-run the joins** per subject from the claims; compare survivors; a dropped survivor is `refutationIncomplete`.
11. Verify every `naf` basis against §5.3 (family, `completeFor`, grade, versionToken, age).
12. Verify `foreign` signatures and epochs against the pinned epoch record.
13. Verify `verdict.findings` ⊆ derived findings; a finding with no proof is `internalError`.
14. Verify budgets are within limits; then re-check size ≤ `maxBytes`.

The checker never computes a policy fixpoint. It verifies joins over an EDB and checks that the closure it needs was materialized and is correct.

### 14.4 Acceptance and canonical emission

**Acceptance is liberal:** any valid DAG is accepted, regardless of shape, order or redundancy. The product promise is "a proof exists and re-checks", not "the proof is the one we would have written".

**Emission is canonical:** `sumo` emits the *canonical minimal* proof, defined as the least element of the total order on proofs by: (1) height, (2) node count, (3) lexicographic order of the sorted tuple of node ids. This is what makes cross-engine byte identity possible (§16.3) without narrowing acceptance.

`--canonical-proof` is on by default for `gate` and `bundle`; `--first-proof` exists for speed in interactive use and is never used for parity tests.

### 14.5 Rejection, not downgrade

A proof that fails any check is `proofInvalid` and the verdict is `unknown`, never `believed`. `believed` means "no proof was attempted", which is a different state and is labelled as such in `support`.

---

## 15. Bundles

### 15.1 Layout

```
bundle.json
  id, sig, context, manifest, claims[], policies[], proofs[],
  verdict, repairs[], corpus{core.kif, lens manifests},
  checker{release, hash}, schemaVersion
```

One file, uncompressed on the wire, gzip at rest. Hashing is over uncompressed canonical bytes; compression is a transport concern and never part of identity.

### 15.2 What a bundle guarantees

A bundle is self-contained: a third party with the bundle and the checker release can reproduce the verdict byte-for-byte, offline, years later. The only external input is the policy pack, which is embedded; the corpus is embedded; the epoch record is embedded.

### 15.3 Size

`maxBytes` = 8 MiB uncompressed. A larger claim is split at lift boundaries, never truncated. A bundle over the limit is a lift error (`resourceLimitExceeded`), reported before any proof work.

### 15.4 Cross-instance bundles

A Mode C/F bundle embeds the *pinned* claims it cites plus their manifests, so the receiver does not need the sender's store. The receiver re-checks hashes; it does not re-lift. Re-lifting is a separate verb (`verify --re-lift`) used for drift detection, not for verification.

### 15.5 Archival

Bundles are immutable and content-addressed. The CLI provides `sumo bundle export --json` and `sumo bundle import`. Archival retention is an operator policy, not a spec rule; the spec requires only that a bundle never changes and that a verdict's bundle id is recorded in the journal.

---

## 16. Parity and N-version trust

### 16.1 Three implementations, two engines, one checker

| Implementation | Language | Profile | Role |
|---|---|---|---|
| `sumo` | Go | `core` | primary engine, CLI, wire |
| `sumonix` | Nix (existing `_sumo.nix`) | `core` + `full` | independent derivation, oracle for `full` |
| `sumo_check` | Python stdlib | verifier | the trust anchor |
| `naive` | Python, `bench/naive.py` | `core` | deliberately dumb differential engine for tests only |

Independence is structural: different languages, different data structures, different authors' assumptions. The Nix engine is not a re-implementation of the Go code; it is the code that existed before Go, kept as the semantic oracle.

### 16.2 T1 and T2

**T1 — semantic parity.** On the shared corpus with pinned claims, the Go and Nix engines must agree on: `status`, the finding set as `(goal, subject, ruleId)`, the coverage id, and the reason code when not `violation`. They need not agree on proof shape.

**T2 — byte stability.** Within one engine, two runs with the same closure produce byte-identical verdicts and bundles. Tested for Go and for Nix separately.

### 16.3 T3 — cross-engine byte identity, by canonical emission

With `--canonical-proof`, Go and Nix must emit byte-identical proofs for the shared corpus. This is achievable because emission is canonical (§14.4) and because the ordering rules of §8.2 are normative for both.

The tension TODO11 flagged — "any valid proof" versus byte identity — is resolved by splitting the contract: **the verifier is liberal, the emitter is canonical.** A canonically emitted proof is one valid proof among many; the checker still accepts others.

T3 is a *test* property, not a product requirement: a user may receive a non-canonical proof from a peer and it is valid.

### 16.4 Differential and metamorphic

- **Differential:** on every corpus case, `go`, `nix` and `naive` must agree on status and findings. `naive` is allowed to be slow and is allowed to fail on `full`; it is never allowed to agree with a wrong answer.
- **Metamorphic:** renaming variables, reordering independent facts, reordering rule bodies (pre-normalization), splitting a claim into more chunks, and adding unused facts must not change the verdict. Adding a *relevant* fact may only add findings, never remove one (monotonicity).
- **Negation metamorphic:** adding a fact that satisfies a `naf` premise must turn `clear` into `violation` and never leave `clear`.

### 16.5 What parity does not promise

That two engines agree on `full`; that a peer's proof is canonical; that a future engine will reproduce an old proof's shape. It promises: same decision, same finding set, verifiable offline.

---

## 17. Conformance

### 17.1 Partitions

Three partitions, no overlap:

| Partition | Count | Runs on | Rule |
|---|---|---|---|
| `core` | 33 | Go + Nix + naive | T1 and T3 apply |
| `oracle` | 16 | Nix only | `full` semantics, frozen |
| `infra` | 6 | both | smoke, cache, facts, README, wire, epoch |

Total 55 entries: 33 `core`, 16 `oracle`, 6 `infra`. The `core` partition is the contract; the `oracle` partition is the reference. An entry is a file; the named cases inside it (`compose/degrade`, `vectors/hash`, …) are its assertions.

### 17.2 Tamper suite

Nine classes, each a mutation of a valid bundle with an expected rejection:

| Class | Mutation | Expected |
|---|---|---|
| `naive` | change a fact, keep ids | `proofInvalid` (hash) |
| `re-hashed` | recompute node and proof ids | semantic refusal (steps 8–12) |
| `dropped chunk` | remove a chunk from bundle, `context.claims`, `naf.claims` | `manifestMismatch` |
| `dropped claim` | remove a family claim, shrink `completeFor` | `manifestMismatch` |
| `child swap` | swap a `present` child for a false `builtin` | `refutationIncomplete` |
| `full-only kind` | use `absent`/`refute` in a `core` proof | `unsupportedForm` |
| `survivor drop` | omit an `items` entry | `refutationIncomplete` |
| `inventory shrink` | remove a subject from `refuted.inventory` | `refutationIncomplete` |
| `splice` | reuse a node id with different bytes in a second proof | `proofInvalid` |

Each class ships a fixture and a test that asserts the *specific* code, not merely "fails".

### 17.3 Hardening vectors

Twenty-four vectors (H1–H24) over the canonical form, each with an input and an expected hash or rejection. Representative set:

| Id | Vector | Expect |
|---|---|---|
| H1 | key order inverted | same hash |
| H2 | unicode NFC vs NFD | same hash after normalization |
| H3 | `-0` | rejected |
| H4 | float `1.0` | rejected |
| H5 | duplicate object key | rejected |
| H6 | trailing newline in hashed body | rejected |
| H7 | 1024-element list boundary | accepted |
| H8 | 1025-element list | rejected |
| H9 | term depth 8 | accepted |
| H10 | term depth 9 | rejected |
| H11 | 4 KiB string boundary | accepted |
| H12 | 4 KiB + 1 byte string | rejected |
| H13 | domain tag omitted | different hash, caught at parse |
| H14 | two nodes, same id, different bytes | `proofInvalid` |
| H15 | `ttl = 0` with `evaluatedAt > 0` | accepted, `ageAtEval = 0` |
| H16 | `observedAt > evaluatedAt` | `pinMismatch` |
| H17 | semver vs code-point ordering | declared by relation domain |
| H18 | `count` over an incomplete family | `unknown` |
| H19 | `subclass` cycle | `unsupportedForm` |
| H20 | cross-claim `subclass` | `unsupportedForm` |
| H21 | closure fact without `source.derivedFrom` | `proofInvalid` |
| H22 | inventory unsorted | `proofInvalid` |
| H23 | survivor list duplicated | `proofInvalid` |
| H24 | epoch revoked after signing | `unauthorizedClaim` |

The full 24 are generated into `spec/vectors/hardening/*.json` from this table; the table is the source, and a vector that is not in the table is not normative.

### 17.4 Corpus

`corpus/core.kif` — classes, relations, disjointness, and the 14 `core` policies. `corpus/full.kif` — the oracle-only semantics. `corpus/sumo.kif` — the SUMO upper terms for `core+sumo`. All three are pinned by hash in `closure`, versioned by semantics version, and never edited in place: a change is a new file and a new closure.

### 17.5 Claim coverage

Every requirement in §40 names the test that exercises it. A requirement with no test is a documentation bug and fails CI (`check-requirements.sh`). This is V14: no capability is claimed that a vector does not exercise.

---

## 18. Policies, findings, repairs

### 18.1 Policy

```
(policy firewall
  (scope (family service.listener) (cell host:web-1))
  (requireGrade (kind sensor) (value artifact))
  (maxAge 86400)
  (window (from 0) (to inf))
  (goal (policyViolation firewall ?service ?port))
  (rule firewall#3))
```

Required: `scope`, `goal`, and exactly one `rule`. `requireGrade` and `maxAge` are required for any policy whose answer may be `clear`; a policy that can only yield findings may omit them, and then it can never contribute to `pass`.

### 18.2 Findings

A finding is `(goal instance, ruleId, subject, cited fact ids)`. Findings are **monotone**: adding facts can only add findings. A finding derived from a stale fact is marked `historical` and still reported. Findings are sorted by `(goal bytes, subject bytes)`.

### 18.3 Repairs

A repair is one lens edit, verified by a full re-lift and re-gate of the affected claim:

```json
{"repairId":"sha256:…","lens":"nixos","pointer":"services.postgresql.settings.port",
 "before":5432,"after":5433,"beforeHash":"sha256:…","afterHash":"sha256:…",
 "verdict":{"status":"clear","findings":[]},"rank":{"preference":0,"blastRadius":1}}
```

Rules: every repair variable must be positive-bound (§9.3); a repair that does not re-gate to `clear` is not offered; a repair whose edit changes a file outside its lens pointer is `unsupportedForm`. Ranking follows §11.5.

### 18.4 Packs

A pack is a set of policies plus a pin set. `(pack p (policies …) (requires "closure" "sha256:…"))`. Rollout uses a two-version window: both packs are evaluated during the window, and a divergence is a `packDivergence` finding, never a silent switch.

### 18.5 Relaxation

`(relax P R author reason expiry)` yields `P@R` and a new `policyPin`; the verdict displays the relaxation. Mode S has no keys: an unsigned opt-down is recorded `signed:false` and can produce `clear`, never `pass`. Modes C/F require a signature; an expired relaxation is ignored and reported as `expiredRelaxation`, not as absent.

### 18.6 Vacuity and why-not

`sumo explain --why-not` answers "what would have to be true for this policy to fire?" by reporting, per policy: the guard inventory size, the survivors per subject, the blocked premises with their reasons, and the cheapest fact that would change the answer. A policy with an empty inventory is `vacuous` and is a lint warning, never a silent `clear`.

---

## 19. Coverage and `pass`

### 19.1 Coverage

Coverage is computed over the **whole rule graph** for a policy: the closure of predicates reachable from the goal, each split into *accounted* (facts present, or absence refuted) and *unaccounted*. It is an integer fraction, never a float:

```json
{"coverage":{"id":"sha256:…","num":41,"den":41,"directions":{"declared":1,"observed":1},
 "unaccounted":[],"cell":"host:web-1","profile":"core"}}
```

A **population unit** is a pair `(family, scope)`. `den` counts the population units required by the closure of the goal under the PDG of §9.4, counted once each:

1. the head family of every rule reachable from a goal predicate;
2. the family of every positive body literal;
3. the family of every negated body literal (absence needs its population);
4. nothing for a builtin, whose inputs are already counted;
5. nothing for `instanceOf`/`subclass`, which are materialized (§11.2), not populations.

`num` counts units **accounted**: a unit is accounted iff either the pinned claims hold at least one fact in that family, or `completeFor` names that family at the pinned `versionToken` **and** a valid `refuted` certificate covers its inventory with the grade the policy requires. Otherwise the unit appears in `unaccounted` with a reason code (§4.3). `den` is a property of the rule set and scope, never of the data, so two engines must compute the same `den` (T1).

### 19.2 The seven conditions for `pass`

`pass` requires all seven, and a good implementation reports which one failed:

1. `clear` with a valid `refuted` certificate for every absent population.
2. The cell is bounded and named: not `fleet:*`, not `org:*` unless the org is the cell.
3. `coverage.num == coverage.den` and `unaccounted` is empty.
4. Every feed pin satisfies its `maxAge` (§5.4).
5. Every load-bearing fact meets its policy's `requireGrade`.
6. No conflict and no `inconsistentPolicy` in scope.
7. `evaluatedAt > 0` and the clock policy is pinned or measured-within-skew.

No fleet-wide `pass`, ever, at any profile (`fleetScopeNotBounded`). Without coverage, the answer is `clear`, and `clear` is not compliance.

**Phase.** Coverage is **reported** in v1 with `pass: null`; `pass` itself is v1.1 (§0.9), because a `pass` without a measured ablation is a guess.

---

## 20. Store and caches

### 20.1 Store

Content-addressed, append-only: `claims/`, `bundles/`, `policies/`, `epochs/`, `proofs/`, `journal/`. Every path is the object's hash. No mutable metadata is authoritative; an index is a cache that can be rebuilt.

### 20.2 Reasoning cache

Key: `hash("sumo-verdict", canonical({closure, claims, policies, limits, evaluatedAt, profile}))`. `evaluatedAt` is part of the key — TODO10's bug was the inverse (it was excluded, so freshness changes silently reused stale verdicts). A *freshness band* key is added so that a fact ageing from `fresh` to `aging` is a different entry, not a stale hit.

### 20.3 Memoization and time

Memoization is over the logical clock only. A `ttl > 0` evaluation is never served from a cache whose `evaluatedAt` differs. A timeless evaluation (`evaluatedAt = 0`) is a pure function of its closure and is the only kind that may be a substitutable store path.

### 20.4 Export and import

`sumo store export <id>` writes a bundle; `sumo store import <file>` verifies before writing. An import that fails verification writes nothing and returns `4`.

---

## 21. CLI

### 21.1 Verbs

Kept unchanged from the shipped CLI: `status`, `caps`, `closure`, `query`, `ask`, `whatif`, `drift`, `init`, `version`, `tui`. The table lists the verbs this specification adds or extends; §21.4 maps all twenty shipped verbs and every alias.

| Verb | Purpose | Exit |
|---|---|---|
| `sumo lint` | parse, arity, well-formedness, vacuity; no proofs | 0/2 |
| `sumo explain` | findings + proof + checker re-run | 0/1/2 |
| `sumo gate` | full policy gate, repairs, bundle | 0/1/2 |
| `sumo pass` | coverage + `pass` | 0/1/2 |
| `sumo lift <platform>` | produce a claim + manifest | 0/2 |
| `sumo observe` | runtime facts with grades | 0/2 |
| `sumo repair` | ranked repairs for a verdict | 0/1/2 |
| `sumo bundle` | write a bundle | 0/2 |
| `sumo check` | verify a bundle (checker only) | 0/2/4 |
| `sumo verify --against prior.bundle` | new/discharged findings, coverage delta | 0/1/2 |
| `sumo federate` | serve/ask over the wire | 0/2 |
| `sumo control` | apply, journal, rollback | 0/2 |
| `sumo why-not` | counterfactual explanation | 0/2 |
| `sumo peers` | peer facts and mesh verdict | 0/2 |

Every verb supports `--json`. JSON is the product surface; human output is a rendering and is never parsed by our own tools.

### 21.2 Determinism of the CLI

`--json` output is canonical JSON (§7.1) so that CLI output can be hashed and compared. A demo that changes bytes is a semantic change (this is the `demo/run` test).

### 21.3 Errors

A CLI error prints one line to stderr, a reason code, and exits `3`. A verdict is never printed on stderr. `RUST_BACKTRACE`-style diagnostics are opt-in and never affect exit codes.

### 21.4 Migrating the shipped CLI

The repository already ships twenty verbs (`bin/sumo`). None is removed. Five are aliases, ten are kept, five are extended, and ten are new.

| Shipped | In TODO12 | Mechanism |
|---|---|---|
| `status` | `status` | kept; adds pins and `support.grade` |
| `caps` | `caps` | kept; capability atlas now reads claims |
| `closure <pkg>` | `closure` | kept; dependency tree over claims |
| `query <goal>` | `query` | kept; ground goal, verdict + `proofs[]` |
| `ask <pattern>` | `ask` | kept; bindings, now with `why-not` |
| `why <goal>` | `explain --proof` | alias |
| `proof <goal>` | `explain --certificate` | alias; emits the canonical proof |
| `check <file>` | `check` | extended: accepts a bundle **or** a KIF certificate |
| `relax` | `repair --relax` | alias |
| `whatif` | `whatif` | kept; two warm runs, exit 1 on a flip |
| `dashboard` | `tui` | alias; same dump mode |
| `refresh` | `observe` | alias; grades are assigned, never upgraded |
| `guard` | `gate --policy` | kept; exit 1 on violation |
| `lift` | `lift` | extended: emits claim + manifest |
| `drift` | `drift` | kept; drift facts, source-labelled |
| `repair` | `repair` | extended: ranked bundles, not single edits |
| `gate` | `gate` | kept; full gate, two-tier door |
| `init`, `lint`, `version` | same | kept |

New: `explain`, `pass`, `bundle`, `verify`, `federate`, `control`, `peers`, `why-not`, `observe`, `tui`.

Transition is mechanical and testable: (1) the dispatcher gains the new verbs while the aliases call them; (2) `_sumo.nix` keeps its shapes and grows a `--claim` wrapper (§39 M1); (3) `run-tests.sh` grows from 27 to the `core` partition; (4) `demo/run`, `tools/tour.sh` and `tools/shot.sh` keep their byte-identical contract; (5) `README.md` is regenerated from parts and documents the alias table. A removal is a breaking change and needs a major version, which this specification does not authorize.

### 21.5 Environment

`SUMO_FACTS`, `SUMO_RULES`, `SUMO_POLICIES`, `SUMO_DECLARED`, `SUMO_OBSERVED`, `SUMO_CACHE_DIR` keep their meanings. Two are added: `SUMO_STORE` (content-addressed store root) and `SUMO_ORACLE=1` (run the Nix oracle). No existing variable changes meaning.

### 21.6 The two-tier door

| Tier | Mechanism | Refuses | Latency |
|---|---|---|---|
| 1 eval | pure-Nix `config-gate.nix` + `mkChecked` throw + `proof-check.nix` re-check | evaluation, for the **lint-level** slice | ≤ 2 s (`P3`) |
| 2 CI | Go `sumo gate` → bundle → `system.checks` / `flake check` / CI | a check, not `system.build.toplevel` | seconds to minutes |
| — | IFD refusal of the system derivation | — | **not claimed** |

The headline is exact: *a configuration that fails the lint-level policy slice cannot be evaluated; the full-gate proof is a substitutable check artifact.* A check derivation does not stop `system.build.toplevel`, and this document does not claim it does. This is forced by the substrate, not chosen for convenience: on the reference host `kernel.unprivileged_userns_clone = 0`, so no derivation can run a binary during evaluation.

`config-gate.nix:22` queries `policyViolation` as an **open** goal and `:57` sets `pass` on zero results. Under this spec that is `clear` only with a complete guard inventory; otherwise `unknown(domainNotEnumerable)`. That is the soundness fix in the shipped gate, and it lands in M1.

---

## 22. The metavisor tick

One loop, implemented once, platform-agnostic:

```
observe → freshness filter → derive → compare(declared, observed) → journal → publish
```

- `observe` yields facts with grades; the tick never upgrades a grade.
- The freshness filter drops `stale` facts from absence licensing but keeps them for findings.
- `compare` produces `drift` facts: `(drift subject declared observed since)`. Drift is sealed-snapshot semantics: a `scan` observation cannot prove drift is absent, only present.
- `journal` appends a hash-chained entry: `entry.id = hash("sumo-journal", prev || canonical(entry))`.
- `publish` emits a claim or a bundle according to mode.

The tick is M3 and works without actuation. Actuation is §32 and is separate, because reading the world and changing it are different trust levels.

---

## 23. The adapter contract

### 23.1 Verbs

| Verb | Signature | Purity | Effect |
|---|---|---|---|
| `describe` | `() → {name, version, abi, levels, families[], ontologyProfile, loc?}` | pure | none |
| `lift` | `(source) → Claim × Manifest` | pure, deterministic | none |
| `observe` | `(scope) → Claim` | effectful | reads the world |
| `edit` | `(fact) → Patch` | pure | none |
| `rebuild` | `(patch) → Result` | effectful | changes the world |
| `speak` | `(message) → Message` | effectful | wire only, L3 |

An unsupported verb returns `unsupported(verbNotAtLevel)`; it never returns an empty success. `gate`, `export` and `apply` are kernel/store/control, not adapter verbs.

### 23.2 Levels

| Level | Has | Can | Cannot |
|---|---|---|---|
| **L0** | `describe`, `lift` from files | feed facts to any instance | observe, edit, speak |
| **L1** | L0 + `observe` | detect drift from runtime | edit, speak |
| **L2** | L1 + `edit`, `rebuild` | repair and re-gate | speak |
| **L3** | L2 + `speak` | participate in a cell | actuate across owners |

The level is declared and tested: a conformance fixture exists per level, and a level claim with no fixture is a CI failure.

### 23.3 What `lift` must emit

Every adapter emits, for each native thing it lifts:

1. `(instanceOf <native> <NativeClass>)` — the platform's own class;
2. `(subclass <NativeClass> <CoreClass>)` — the bridge, `taxonomy` form, `ttl = 0`;
3. `(instanceOf <native> <CoreClass>)` — the materialized closure fact, with `source.derivedFrom` naming the subclass fact (§11.3);
4. core relations for what it actually knows: `listensOn`, `runsAs`, `dependsOn`, `provides`, `declaresRunning`, `observedListening`.

Rule 3 is not optional and not a convenience: it is what makes one policy fire on two platforms. An adapter that emits only native classes fails §24.4 and cannot ship.

### 23.4 Lift purity

`lift` is a pure function of `(source file bytes, flake.lock, adapter version, `NIX_PATH` sorted and pinned)`. Same inputs ⇒ byte-identical claim. The lift may not read the network, the environment's clock, the user's home, or unordered directory listings. `P2` measures this; `T2` enforces it in CI.

### 23.5 Adapter manifest

```json
{"name":"nixos","abi":"1.0","levels":["L0","L1","L2"],
 "ontologyProfile":"core-only",
 "families":{"service.listener":"enumerating","service.package":"enumerating",
             "service.runtime":"sampling"},
 "classes":{"NixosService":"Service","NixPackage":"Artifact"},
 "version":"1.4.0","loc":1840}
```

`classes` is the bridge table, and it is what the conformance kit checks against the emitted `subclass` facts. A mismatch is `adapterContractViolation`, which fails the build rather than a run.

---

## 24. The core vocabulary

### 24.1 Namespace rule

The core namespace is frozen. An adapter may define `NixosService`, `K8sDeployment`, `OciImage`. It may not define `Listener`, `listensOn`, or anything else in §24.2. A name collision is `adapterContractViolation` at load, not a shadowing at runtime. This is the rule that makes "many platforms" mean one semantic plane instead of N dialects.

### 24.2 The frozen table

**Classes (30).** `Service`, `DeclaredService`, `ObservedService`, `Artifact`, `Image`, `Version`, `Process`, `Host`, `Cell`, `Listener`, `Socket`, `User`, `Secret`, `File`, `Capability`, `Dependency`, `Advisory`, `License`, `Policy`, `Peer`, `Message`, `Claim`, `Manifest`, `Proof`, `Verdict`, `Repair`, `Patch`, `Journal`, `Epoch`, `Attestation`.

Core subclass edges: `DeclaredService ⊑ Service`, `ObservedService ⊑ Service`, `Image ⊑ Artifact`, `Listener ⊑ Socket`.

**Relations (12), with domains:**

| Relation | Arity | Domains | Meaning |
|---|---|---|---|
| `dependsOn` | 2 | Artifact Artifact / Service Service | declared dependency |
| `listensOn` | 2 | Service, `num` | declared port |
| `observedListening` | 2 | Service, `num` | observed port |
| `runsAs` | 2 | Process, User | identity |
| `provides` | 2 | Artifact, Capability | capability |
| `declaresRunning` | 2 | DeclaredService, `sym` | declared state |
| `instanceOf` | 2 | any, class | typing |
| `subclass` | 2 | class, class | taxonomy |
| `completeFor` | 3 | `sym` family, `sym` versionToken, grade | enumeration claim |
| `attests` | 3 | Peer, Claim, `sym` | attestation |
| `conflict` | 5 | pred, args, claim, args, claim | contradiction |
| `supersedes` | 2 | Claim, Claim | history |

A relation not in this table is a platform relation and lives in a platform family. A core relation may be *extended* by a platform only by adding facts, never by redefining its domains.

### 24.3 Why materialize

The checker must reach the same answer without a fixpoint (§14.3 step 7). Materializing the closure at lift makes subsumption a *data* property: the closure is emitted, and the checker recomputes it from the `subclass` edges and compares. If the closure were computed at solve time, the checker would need the taxonomy algorithm, the stratification of it, and the same tie-breaks — three more chances to disagree with the engine. The cost is one extra fact per instance per ancestor, bounded by the class DAG's depth (≤ 4 by construction), so ≤ 4× facts on taxonomy-bearing families.

### 24.4 The conservative-extension check

Four checks, run by `sumo conformance adapter` and by CI on every adapter:

1. **Bridge completeness.** Every emitted native class has a `subclass` edge to exactly one core class (§23.5 `classes` table agrees with the facts).
2. **Closure correctness.** Every `instanceOf x CoreClass` has a `source.derivedFrom` chain that the checker can recompute, and no closure fact is missing.
3. **Namespace.** No emitted predicate or class shadows a core name (§24.1).
4. **Domain conformance.** Every core-relation fact matches its declared domains; a port that is a string is a violation, not a coercion.

`(conservativeExtension <platform-domain> core "sha256:…")` is emitted by each adapter and is itself a taxonomy fact, so a deployment reasons about compatibility instead of assuming it. A platform domain that fails check 3 does not ship — this is the "invent a parallel `Listener`" failure, made mechanical.

### 24.5 Ontology profile and the ablation

Two profiles, both with vectors:

| Profile | Load-bearing | Use |
|---|---|---|
| `core-only` (default) | §24.2 only | control plane |
| `core+sumo` | §24.2 + `corpus/sumo.kif` upper terms | breadth scenes, crosswalk targets |

The default is decided by measurement, not taste. `bench/ablation` runs the fleet-CVE and listener-agreement policies under both profiles and records, per term and per rule, which classes make which difference. A deployment may switch; the profile is in `context`, so answers under different profiles are never compared.

If the ablation shows no load-bearing difference on the sampled policies, `core-only` is the default permanently and `core+sumo` becomes a documented demo. If it shows a difference, the specification's claim is that the difference is *visible in the proof* — the class named in an `instanceOf` child — and the ablation records that too.

### 24.6 Failure modes

| Situation | Code | Fix |
|---|---|---|
| adapter invents `Listener` | `adapterContractViolation` | use the core name, extend with a subclass |
| closure missing | `proofInvalid` at check, `incompleteFamily` at gate | emit rule 3 of §23.3 |
| two core classes for one native thing | `adapterContractViolation` | one bridge edge |
| cross-claim `subclass` | `unsupportedForm` | keep taxonomy inside one claim |

---

## 25. Lens DSL and codegen

### 25.1 The declaration

```
(lens servicePort
  (platform nix)
  (selector "services.postgresql.settings.port")
  (sourceClass option)
  (fact (listensOn ?service ?port))
  (bind ?service (const postgres))
  (bind ?port (value)))
```

`selector` is a pointer into the source artifact; `fact` is the shape of the lifted fact; `bind` says where each argument comes from (`value`, `const`, `default`, `transform`). A lens is the *only* place a platform pointer appears, so a policy never mentions `services.postgresql`.

### 25.2 Projections

From one lens declaration, generate:

| Projection | Used by | Checked by |
|---|---|---|
| lifter | `sumo lift` | round-trip law L1 |
| parser | bundle import | L2 |
| printer | `sumo edit --dry-run` | L2 |
| edit template | `sumo repair` | L3 |
| fact-shape validator | `sumo lint` | schema test |
| doc row | `README` | generated-file check |

### 25.3 The laws

| Law | Statement | Test |
|---|---|---|
| **L1** | `lift ∘ edit = id` on fixtures (edit to the same value changes nothing) | `lens-roundtrip` |
| **L2** | `parse ∘ print = id` on the corpus | `lens-print` |
| **L3** | an edit produces exactly one canonical byte-diff in the source | `lens-diff` |
| **L4** | re-lift after edit reproduces the post-edit claim | `lens-relift` |
| **L5** | source-byte locality: a lens reads only its selector's subtree | `lens-locality` |

Generators are trusted only up to L1–L5. A generated lifter that fails L4 is not used, regardless of how plausible its output looks.

### 25.4 Source classes

The type system distinguishes `raw`, `observed`, `derived`, `certifiedForeign`. A lens declares its `sourceClass`, and the lift may not emit a higher class than the lens declares. This makes V5 (`fixture` never becomes `observed`) partly a build error rather than a discipline.

### 25.5 When codegen is built

After three hand-written adapters exist (NixOS, OCI, linux), per union §17's own condition: a lens DSL designed from two idiosyncratic samples will not survive multi-document YAML and overlays. Until then, lenses are data that the hand-written lifter reads, so the *declaration* is stable even though the *generator* is not yet emitted. This is what makes M10 cheap: the data model ships at M1, the generator at M10.

### 25.6 Output is committed

Generated code is byte-stable and committed, so a regeneration diff is a reviewable change. A generated file whose bytes differ from the committed file fails CI.

---

## 26. Adapter backlog

| Adapter | Level | Lifts / observes | Families | Acceptance |
|---|---|---|---|---|
| `nixos` | L2 | `nixosConfigurations`, options, systemd units | listener, package, runtime, firewall | exists; §34 `core` partition green |
| `oci` | L1 | image config, labels, SBOM, digest, runtime socket | image, license, package | `lift oci --image fixtures/image.json`; `fleetCVE` fires on nixos + oci |
| `linux` | L1 | `/proc`, `ss`, systemd state | runtime, process, listener | `observe` on a live host; drift fact from a stopped unit |
| `k8s` | L2 | manifests, Helm, NetworkPolicy, watch | deployment, service, listener, secret | admission dry-run rejects a listener disagreement |
| `maven`/`gradle` | L0 | GAV closure, licenses | package, license, advisory | `lift maven --pom fixtures/pom.xml` |
| `dbt`/`sql` | L0 | DDL, manifest | lineage, column | `lift dbt --manifest fixtures/manifest.json` |
| `openapi` | L0 | schema | endpoint, breaking change | `lift openapi --spec fixtures/api.yaml` |
| `git`/`CODEOWNERS` | L0 | ownership, hygiene | owner, file | `lift git --repo .` |
| `ci` | L0→L2 | pipeline order, fork secrets | pipeline, secret | `lift ci --file .github/workflows/x.yml` |
| `iam` | L0 | RBAC/ABAC | grant | `lift iam --policy fixtures/iam.json` |
| `env` | L0 | `.env` completeness | secret, env | `lift env --file fixtures/.env` |

Cost: L0 is 1–4 hours each (parser + fixture + vectors); L1 1–2 days; L2 3–5 days. **Phases (§0.9):** `nixos` + `oci` ship in v1; `linux` + `k8s` in v1.1; the L0 adapters are v3 breadth. The cheap path to breadth is L0, which is exactly why an L0 adapter needs no daemon, no wire and no keys.

**Definition of done for any adapter:** `describe` reports the level and families; `lift` is byte-stable twice; §24.4 passes; one core policy fires on its facts; one cross-platform policy fires on its facts *plus* another adapter's (`P4`).

---

## 27. Cross-platform policies — the payoff

This is the section TODO11 lacked. A policy may require facts from more than one platform, and the proof must name each platform it cites.

### 27.1 The mechanism

```
(policy listenerAgreement
  (scope (family service.listener) (cell host:web-1))
  (requiresPlatforms 2)
  (requireGrade (kind sensor) (value artifact))
  (maxAge 86400)
  (goal (policyViolation listenerAgreement ?svc ?port ?observed))
  (rule listenerAgreement#1))
```

`requiresPlatforms n` is checked by the checker: the cited facts of the proof must have at least `n` distinct `source.lens` values. A proof that satisfies the goal but cites one platform is `crossPlatformInsufficient` — a refusal, not a weak pass. This is the whole difference between "two adapters installed" and "composition demonstrated".

### 27.2 The catalogue

Four policies, each with a fixture pair of claims from different adapters:

| Policy | Join | Platforms | Proves | Phase |
|---|---|---|---|---|
| `listenerAgreement` | `listensOn(s,p)` vs `observedListening(s,p')`, `p ≠ p'` | nixos + k8s | declared vs observed across the substrate boundary | `v1.1` |
| `fleetCVE` | `dependsOn*` closure × `(advisory cve "3.0.1" Critical)` | nixos + oci | one rule over two substrates; artifact from the derivation, advisory from the image label | `v1` |
| `firewallContradiction` | `listensOn(s,p)` × `firewallAllows(p')` × `p ∉ p'` | nixos + k8s | a policy no single platform can even state | `v1.1` |
| `dependencyDrift` | `dependsOn(a,s)` × `declaresRunning(s)` × `drift(s)` | nixos + linux | os3 §4's example, verbatim | `v1.1` |

### 27.3 A worked proof

```
(policyViolation listenerAgreement postgres 5432 5433)   by listenerAgreement#1
  (instanceOf postgres Service)                          by taxonomy#2   [nixos]
  (listensOn postgres 5432)                              asserted        [nixos]
  (observedListening postgres 5433)                      foreign         [linux, attested]
  (not (equal 5432 5433))                                by builtin
```

Two `source.lens` values, named in the leaves. A reader sees *which* platform asserted what, which is the only thing that makes a cross-platform verdict auditable.

### 27.4 The `compose` probe (P4)

Three claims, two adapters, one policy, one checker. Pass conditions:

1. the verdict is `violation` with the expected subject, using the `fleetCVE` row of §27.2 (nixos artifact + oci advisory); `listenerAgreement` repeats the same five conditions at M7 with a real observer;
2. the proof cites ≥ 2 distinct `source.lens`;
3. the checker verifies without the wire, from the bundle alone;
4. removing either claim turns the verdict into `unknown(missingFamily)`, not `clear`;
5. the same policy over one claim alone yields `crossPlatformInsufficient`.

Condition 4 is the anti-regression that matters: a cross-platform policy must never degrade to a single-platform `clear`.

---

## 28. Wire: transport, envelope, performatives

### 28.1 Transport

HTTP/1.1 over loopback for Mode C and over TLS for Mode F. One endpoint per instance: `POST /sumo/v1/{performative}`. Message bodies are canonical JSON. No custom framing, no long-poll hack: subscriptions use `NOTIFY` with an SSE-style `text/event-stream` response.

### 28.2 Envelope

```json
{"seq":41,"from":"ed25519:…","to":"ed25519:…","epoch":7,
 "kind":"ASK","replyTo":null,"pins":{…},"body":{…},"sig":"…"}
```

`seq` is per-sender, monotone, and used for replay detection: a `seq` at or below the last seen is `replay` and discarded. The envelope is signed over `canonical(body) || 0x00 || canonical(pins)`; `seq`, `from`, `to`, `kind` are inside `body` for the purposes of the signature, so a kind swap is not forgable.

### 28.3 Performatives

Eight, FIPA-shaped, no more:

| Kind | Request | Response |
|---|---|---|
| `HELLO` | identity, epoch, capability levels, profiles, pins | `HELLO` or `REFUSE` |
| `ASK` | goal pattern + scope | `TELL` (facts + proof) or `REFUSE` |
| `TELL` | facts + manifest + optional proof | ack or `REFUSE` |
| `FETCH` | blob hash | `BLOB` or `REFUSE` |
| `NOTIFY` | subscription id + delta | stream, or `REFUSE` |
| `PROPOSE` | repair bundle + rationale | `ACCEPT` or `REFUSE` |
| `ACCEPT` | proposal id + signature | ack |
| `REVOKE` | epoch delta (revocation list) | ack or `REFUSE` |

`REFUSE` always carries a reason code and never carries a partial answer. Silence is never "no": a timeout is `cancelled` on the caller's side and is recorded as such, not as absence.

### 28.4 HELLO pins

Pins are compared by exact equality (§3.4): semantics version, engine and ontology profiles, corpus hash, policy pack ids. A mismatch is `REFUSE(semanticsMismatch)` or `REFUSE(profileMismatch)` with the offending pin named. There is no negotiation and no version range: a peer we cannot verify is a peer we do not use.

### 28.5 Refusal discipline

Every refusal names: the performative, the reason code, the pin or family responsible, and whether a retry could succeed (`retryable: true|false`). A non-retryable refusal from a well-formed peer is a `roguePeer` candidate only if the refusal is *wrong*, which the mesh evaluates as a fact (§33), not as an opinion.

### 28.6 Idempotency

Every mutating performative carries `idempotencyKey = hash("sumo-wire", canonical({from, seq, kind, body.id}))`. A duplicate key returns the cached response, byte-identical, so a retry after a lost ack is safe.

---

## 29. Epochs, keys, revocation, ceremony

### 29.1 Epoch record

```json
{"owner":"ed25519:…","epoch":7,"keys":[{"key":"ed25519:…","notAfter":1790000000}],
 "revoked":["ed25519:…"],"families":["service.listener","service.package"],
 "supersedes":"sha256:…","sig":"…"}
```

An epoch record is a claim: content-addressed, pinned, archivable. Epoch is monotone per owner; a lower epoch than one already seen is `staleEpoch` and is ignored, never merged.

### 29.2 Ownership resolution

`owns(pubkey, family, epoch)` resolves through the epoch chain in force at `evaluatedAt`. A claim signed by a key not in the chain, or not owning that family at that epoch, is `unauthorizedClaim` and is rejected at intake. This replaces TODO11's "keys + ownership" hand-wave with a checkable rule.

### 29.3 Revocation

Revocation is a `REVOKE` carrying a signed delta, appended to the epoch record. Revocation never deletes: a revoked claim stays in the store, marked `revokedAt`, and every verdict that cited it records the revocation in `reasons`. A certificate citing a revoked claim is `unauthorizedClaim` on re-check — which is the correct behaviour: the proof was valid when made, and is no longer admissible.

### 29.4 N-of-M thresholds

A policy pack or a cross-org waiver may require `threshold: {n, m, keys[]}`. The ceremony is:

1. the proposal is canonicalized (§7.1);
2. each key signs `hash("sumo-wire", canonical(proposal))`;
3. signatures are collected into `approvals[]`, each with its epoch;
4. the threshold is satisfied iff `n` distinct, unrevoked keys at their epochs signed the same bytes.

No secret sharing, no multi-sig account, no ceremony protocol. A threshold is a set of signatures over fixed bytes, which is the only version of this that a checker can verify offline.

### 29.5 Signing bytes

```
sig = ed25519(sk, "sumo-v1" || 0x00 || canonical(payload))
```

payloads: claim body (without sig), manifest, epoch, envelope, proposal. The prefix prevents a signature over a claim from being replayed as a signature over a manifest.

---

## 30. Blobs, subscriptions, proposals

### 30.1 FETCH and BLOB

Large artifacts (SBOMs, image configs, journals) are not inlined. A fact may carry `{"blob":"sha256:…","size":n}`; the receiver `FETCH`es by hash and verifies before use. A missing blob makes the fact `blocked(missingBlob)`, never a silent skip.

### 30.2 SUBSCRIBE and NOTIFY

A subscription is `{families[], since, cell}`; `NOTIFY` streams deltas as claims, each with its manifest fragment. A subscriber that misses a delta detects it from `seq` gaps and re-`ASK`s. There is no exactly-once promise; there is a detect-and-refetch promise, which is the only one a store can keep.

### 30.3 PROPOSE and ACCEPT

A repair discovered on instance B for a fact owned by A travels as `PROPOSE`, never as a command (V11). A accepts only if it can re-lift and re-gate the patch locally; the acceptance is signed and becomes a journal entry on both sides. A refused proposal is a `refusedRepair` fact, which is itself useful evidence about the two instances' disagreement.

### 30.4 Redaction

A claim may mark facts `redacted: true` with a hash-only body. A redacted fact participates in proofs by hash and cannot be re-derived; a proof citing it is valid only in `believed`, never `proved`. This is stated rather than discovered.

---

## 31. The federated planner

### 31.1 Inputs

A federated query is a goal pattern plus a cell, evaluated against the union of pinned manifests the planner can reach.

### 31.2 Recursion

```
plan(goal, cell, budget):
  if goal is local and completeFor: return local
  peers := peersIn(cell) minus those already asked
  for each peer in sorted(peers):
     if peer owns a family the goal needs and the peer's manifest is not pinned:
        m := FETCH manifest                      ; one hop
        if m adds families the goal needs: recurse  ; bounded by maxWireHops
     ask := ASK(goal, scope(peer))
  return union of answers, plus the conjunction of completeness claims
```

Deterministic: peers sorted by key bytes, families sorted, recursion depth bounded by `maxWireHops`, total asks bounded by `maxCandidates`.

### 31.3 Completeness conjunction

Federated completeness is the conjunction of each peer's `completeFor` for the families it supplied, plus the local claim's. A missing conjunct is *named*, and the answer is `unknown(incompleteFamily, missing=[peer, family])` — never a silently smaller world. This is where TODO11's federation stopped and where a federated `pass` would have to be defined; here it is defined:

> A federated `clear` is admissible; a federated `pass` requires every conjunct to be `artifact`/`sealed`, fresh, owned, and within one bounded cell. `fleet:*` is still refused.

### 31.4 Plan output

`sumo federate --plan --json` emits the plan tree, the pins it would use, and the expected completeness conjunction, without executing. That makes the planner reviewable before it spends a budget.

---

## 32. Control: apply, journal, rollback

### 32.1 State machine

```
verified → staged → applied → committed
                ↘         ↙
                  rolled_back
```

Each transition is a journal entry. A crash between `applied` and `committed` is recovered by re-checking the observable state, not by assuming success: the machine is idempotent by `patchId`.

### 32.2 Journal

Append-only, hash-chained: `entry.id = hash("sumo-journal", prev || canonical(entry))`. Entries record: who, what patch, which verdict licensed it, which bundle, and the resulting observation. A journal that does not chain is corrupt and refuses further writes.

### 32.3 Rollback

Rollback applies the inverse patch, re-lifts, and re-gates. A rollback that does not restore `clear` is `rollbackFailed` and raises the cell to `unknown` until a human intervenes. Rollback is never "restore a snapshot": snapshots hide the intermediate state that the journal exists to record.

### 32.4 Idempotency and two-version packs

`patchId` is the idempotency key. Pack rollout uses a two-version window: both packs are evaluated, a divergence is a `packDivergence` finding, and the window closes when the divergence count is zero for one full tick. No atomic cutover, because an atomic cutover is an outage with extra steps.

### 32.5 What control refuses

Cross-owner actuation (`refusedRemoteActuation`), actuation without a passing gate (`refusedUnlicensed`), actuation on a `believed` verdict (`refusedUnproved`), and actuation of a patch that does not re-gate to `clear` (`refusedIneffective`).

---

## 33. Self-governance: the mesh under its own semantics

### 33.1 Peers as facts

The mesh is one more claim family, produced by `sumo peers observe`:

```
(instanceOf peerA Peer)  (attests peerA claimX "sha256:…")  (epoch peerA 7)
(seen peerA 1765000000)  (refused peerA semanticsMismatch 3)
```

### 33.2 Rules

| Rule | Fires when | Finding |
|---|---|---|
| `roguePeer` | a peer attests a claim whose facts it does not own at its epoch | `(policyViolation mesh ?peer RoguePeer)` |
| `stalePeer` | `evaluatedAt - seen > maxAge` | `(policyViolation mesh ?peer StalePeer)` |
| `conflict` | two peers attest contradictory facts for a functional relation | `(policyViolation mesh ?p Conflict)` |
| `divergentPeer` | a peer's answer to the same ASK disagrees with ours on a pinned claim | `(policyViolation mesh ?p Divergence)` |

These are ordinary policies over ordinary facts, evaluated by the same engine, proof-checked by the same checker (V13). The mesh's own trust is therefore auditable with the mechanism it provides.

### 33.3 Mesh verdict

`sumo peers --json` returns a verdict over the `peer` family: status, findings, proofs. A cell with a `roguePeer` finding is `unknown` for `pass` purposes (§19.2 condition 6), so a compromised instance cannot be laundered into compliance.

### 33.4 Dashboard

The TUI renders the mesh verdict with the same proof tree as any policy. There is no separate trust dashboard, because a second dashboard is a second truth.

---

## 34. The test suite

### 34.1 Naming

`tests/<partition>/<name>.nix` or `.go`; the name is stable and appears in the requirement table (§40). A test name is never reused for a different assertion.

### 34.2 `core` — 33 entries, Go + Nix + naive

Fourteen semantic entries:

| Test | Asserts |
|---|---|
| `rules` | rule ids stable under unrelated edits |
| `unit/stratify` | SCC levels; unstratifiable refused |
| `unit/builtins` | all 14 builtins, boundary errors |
| `unit/interval` | interval normalization and the two interval builtins |
| `unit/subsumption` | closure materialization equals recomputation |
| `unit/lift-config` | one config → one claim, byte-stable |
| `unit/drift` | sealed-snapshot drift; `scan` cannot prove absence |
| `unit/repair` | repair re-gates to `clear`; ranked |
| `unit/diag` | every reason code reachable and named |
| `unit/runtime-policy` | declared vs observed listener |
| `unit/metavisor` | tick produces journal entries |
| `unit/synthesize` | taxonomy rules synthesized once |
| `unit/relax` | signed vs unsigned relaxation |
| `gate/firewall` | `gate` returns `clear` with a `refuted` certificate |

Nineteen contract entries, one file each, all in the `core` partition:

| Entry | Asserts |
|---|---|
| `adapter` | §24.4 four checks: `adapter/namespace`, `adapter/extension`, `adapter/cross-claim` |
| `compose` | §27.4 conditions 1–5: `compose/nixos-oci` (v1); `compose/insufficient`, `compose/degrade` (v1.1) |
| `coverage` | §19.1 population units (`coverage/*`); `den` identical across engines |
| `pass` | §19.2 seven conditions: `pass/seven`, `pass/fleet`, `pass/federated` |
| `peers` | §33 rules over peer facts (`peers/*`), same engine, same checker |
| `control` | §32 state machine, journal chain, rollback (`control/*`) |
| `cli` | `cli/exits` (§4.4); `--json` is canonical JSON |
| `bundle` | §15 layout; `bundle/size` split; `bundle/gzip` hash invariance |
| `check` | §14.3 steps; `check/independence`; `check/offline` |
| `proof` | `proof/any` (§14.4) and `proof/timeless` (§3.5) |
| `parity` | `T1`, `T2`, `T3` |
| `vectors` | canonical form (`vectors/canonical`), hashes (`vectors/hash`), H1–H24 (`vectors/hardening`) |
| `tamper` | §17.2 nine classes: `tamper/rehashed`, `tamper/dropped-chunk`, `tamper/inventory-shrink`, `tamper/splice`, … |
| `unit/profile` | ontology profile declared and pinned in `context` (§24.5) |
| `wire` | §28 pins (`wire/hello`), replay, refusal codes, `wire/federated-clear` |
| `epoch` | §29 chain (`epoch/chain`), ownership resolution, revocation (`epoch/revoke`) |
| `threshold` | §29.4 N-of-M over fixed bytes (`threshold/*`) |
| `bench` | `P1`–`P4` numbers (`bench/refute` and siblings) and `bench/ablation` |
| `demo` | demo output byte-identical |
| `readme` | README generated, no drift |
| `requirements` | every `R-n` in §40 names an existing test |

### 34.3 `oracle` — 16 tests, Nix only, `full` profile

`full-kinds`, `absent`, `refute`, `idb-negation`, `congruence`, `aggregate-nonmono`, `wfs-refused`, `existential-refused`, `disjunction-refused`, `arith-overflow`, `semver-range`, `license-table`, `feed-age`, `window`, `blocked-vs-wfs`, `conflict-family`.

### 34.4 `infra` — 6 tests, both

`lift-stable`, `cache-smoke`, `sumo-facts`, `readme-generated`, `journal-chain`, `schema-drift`.

### 34.5 No unexercised claim

`tools/check-requirements.sh` parses §40 and asserts that every `R-n` names a test that exists.

**Phase rule.** The suite is complete from M0. Before a phase ships, its tests run and assert `unsupported(phaseNotImplemented)`; the phase's milestone flips them to their real assertion. A test is never deleted to make a phase look green, and a phase is never declared by skipping.

`tools/check-requirements.sh` also asserts that every `R-n` names a test that exists. A name may be an entry (`pass`) or a case within one (`pass/seven`); the entry is the file, the case is the assertion. A requirement with no test fails CI. A test with no requirement is a warning, not an error, so exploration is allowed.

### 34.6 Wall-clock budgets

| Operation | Cold | Warm |
|---|---|---|
| `sumo status --json` | ≤ 3 s | ≤ 1 s |
| `sumo lint` | ≤ 0.5 s | ≤ 0.2 s |
| tier-1 eval gate | ≤ 2 s | — |
| full `gate` on the postgres fixture | ≤ 10 s | ≤ 2 s |
| `sumo check` on a 1 MiB bundle | ≤ 5 s | — |

These are the pacing budget for the demo and the acceptance budget for M1–M2. Missing them is a finding, not a footnote.

---

## 35. Capability matrix and honesty targets

| Capability | Claim | Exercised by | Phase |
|---|---|---|---|
| Refusal of a failing config | yes, lint-level slice | `gate/firewall`, `P3` | `v1` |
| Offline re-check | yes, stdlib checker | `check/*`, tamper suite | `v1` |
| Any valid proof | yes | `proof/any` | `v1` |
| Canonical emission | yes, `--canonical-proof` | `T3` | `v1` |
| Cross-platform policy | yes, `requiresPlatforms` | `P4`, `compose/*` | `v1 (nixos+oci)` |
| Subsumption | yes, `core` | `unit/subsumption` | `v1` |
| Intervals | yes, `core` | `unit/interval` | `v1` |
| Preferences | ranking only | `unit/repair` | `v1` |
| Congruence | `full` only | `oracle/congruence` | `v1` |
| Absence | licensed, five conditions | `unit/drift`, `naf/*` | `v1` |
| Coverage | integer fraction, cell-bounded | `coverage/*` | `v1 (report only)` |
| `pass` | seven conditions, no fleet | `pass/*` | `v1.1` |
| Federation | ASK/TELL/FETCH/NOTIFY | `wire-*` | `v1.2` |
| Epochs and revocation | yes | `epoch/chain` | `v2` |
| N-of-M | yes, signature set | `threshold/*` | `v2` |
| Actuation | local, journaled, reversible | `control/*` | `v2` |
| Mesh self-governance | yes, same engine | `peers/*` | `v3` |
| Codegen | M10, after 3 adapters | `lens/*` | `v3` |

Honesty target: every row is either exercised or marked "not claimed". There is no "partially".

---

## 36. Scenes

Seven recordable scenes, each a script over the real CLI, each byte-comparable in CI:

1. **Refuse** — a bad firewall config fails eval; the proof names the rule and the option path.
2. **Explain** — find a CVE in a dependency closure; rank three repairs.
3. **Compose** — v1: a dependency CVE closed over a NixOS derivation and declared by an image label; one rule, two lenses.
   v1.1: a listener disagreement across NixOS and a k8s Service; declared vs observed.
4. **Drift** — stop a unit; the metavisor tick produces drift; re-gate.
5. **Coverage** (v1.1) — `clear` without coverage, then `pass` inside a cell.
6. **Federation** (v1.2) — two instances, one ASK, a pinned answer, a refused peer.
7. **Self** (v3) — the mesh's own verdict, with a `roguePeer` finding and its proof.

Scene 3 is the one that did not exist before TODO12, and it is the acceptance test for the fabric claim.

---

## 37. CI gates

Fail-closed, in this order:

1. `lint` — the spec's own examples parse and gate.
2. `build` — Go build, checker imports nothing, vendored files hash-pinned.
3. `unit` — `core` on Go.
4. `parity` — `T1` and `T3` across Go and Nix.
5. `tamper` — nine classes, each with its specific code.
6. `vectors` — 24 hardening vectors.
7. `requirements` — every `R-n` exercised.
8. `readme` — generated, no drift.
9. `demo` — byte-identical output.
10. `wire` — HELLO pins, replay, refusal codes.
11. `adapter` — §24.4 for every adapter.
12. `compose` — `P4` conditions 1–5.

A gate that is skipped is reported as skipped, never as passed. CI has no "allow failure" for any of these.

---

## 38. Threat model, quotas, adversarial simulation

### 38.1 Threats and answers

| Threat | Answer | Residual |
|---|---|---|
| Lying peer | attestation + ownership + `roguePeer` | a peer that lies consistently is indistinguishable from a wrong adapter; visible, not preventable |
| Replay | `seq` monotone, idempotency key | none within an epoch |
| Dropped chunk | signed manifest pinned in `context` | none |
| Tampered proof | node-id identity + checker | none |
| Stale knowledge laundered as fresh | pinned `evaluatedAt`, feed pins, `maxAge` | a lying owner can sign a fresh `asOf` |
| False `completeFor` | owner-signed, graded | **an authorized owner can sign a false completeness claim** — stated, not fixed (§42) |
| Split brain | two claims, `conflict` fact, no merge | operator must resolve |
| Compromised key | revocation, epoch bump | verdicts already issued stay valid until re-checked |

### 38.2 Quotas

Per peer: `maxAsks/s`, `maxBytes/s`, `maxOpenSubscriptions`. Exceeding a quota is `REFUSE(quotaExceeded)`, retryable. Quotas are per-epoch and per-key, so a rotated key does not inherit a ban.

### 38.3 The simulator

`sumo sim` runs a deterministic schedule over N instances: which peer lies, when a partition heals, when a process crashes between `applied` and `committed`, when a replay arrives. The schedule is a seed and a table of events, so a failure is reproducible by seed alone. Every scenario in §36 that involves two instances runs under the simulator in CI.

### 38.4 What the simulator cannot show

That a real network partitions the way we scheduled it; that a real operator behaves like the script. The simulator tests our state machine, not the world.

---

## 39. Milestones

Ordered by risk, cheapest decisive test first. No milestone starts before the previous milestone's acceptance passes, and its boxes are checked in the commit that makes them true.

### M0 — Spec schemas, corpus, four probes

- [ ] `spec/schemas/` generated from §1–§4, §18, §19; drift fails CI.
- [ ] `corpus/core.kif`, `corpus/full.kif`, `corpus/sumo.kif` pinned by hash in `closure`.
- [ ] `bench/probe/{refute,lift,door,compose}` build and run with synthetic inputs, no VM.
- [ ] `bench/RESULTS.md` published with raw numbers.

**Acceptance:** all four probes run; each prints its numbers and its pass/fail against §0.7's kill criteria.

**Kill:** `P4` (`compose`) fails on paper *and* in the smallest fixture ⇒ §24 is wrong; fix before M1. `P1` shows `unknown` everywhere ⇒ retitle findings-only before M1.

### M1 — Core engine, NixOS lift, core vocabulary, tier-1 door

- [ ] Go engine: §1–§13 `core`; the fourteen semantic entries of §34.2 green on Go and Nix.
- [ ] `sumo lift nixos` produces a byte-stable claim + manifest (`lift-stable`).
- [ ] §24.1–§24.4 implemented: core classes, one bridge table, closure materialization, four checks.
- [ ] `sumo gate` on the 395-fact postgres fixture; tier-1 door ships and `config-gate.nix` is fixed.
- [ ] `sumo lint` in `lib`/`checks`; no network; `--option sandbox false` documented.
- [ ] **Nix oracle retrofit:** `_sumo.nix` gains a `--claim` wrapper that emits claim + manifest + canonical bytes, behind `SUMO_ORACLE=1`. It reuses the existing `why`/`proof`/`check` machinery; it does not re-implement the engine.
- [ ] **CLI aliases (§21.4):** the ten new verbs exist and the five aliases dispatch to them; `run-tests.sh` runs the `core` partition alongside the legacy 27.

**Acceptance:** `sumo status --json` ≤ 3 s cold; postgres fixture verdicts match the Nix oracle on the `core` partition; `P3` numbers met.

**Kill:** `P2` shows unstable lift ⇒ no checker work until fixed. Tier-1 > 2 s ⇒ headline becomes lint-only. The Nix retrofit exceeds 3× the Go engine's effort ⇒ `T1` runs against `naive` (§16.1) instead of Nix for `core`, and §16.2 says so; the Nix engine stays the `full`-profile oracle.

### M2 — Checker, bundles, tamper, parity

- [ ] `checker/sumo_check.py` (`14.1`) passes §14.3 steps on every `core` fixture.
- [ ] Bundle (§15) with manifest pinning and §15.3 size limit.
- [ ] Nine tamper classes; each asserts its own code.
- [ ] `T1` and `T2` in CI; `T3` on the `core` corpus with `--canonical-proof`.
- [ ] 24 hardening vectors.

**Acceptance:** `sumo check` re-verifies a bundle produced on another store; `T3` byte equality on 14/14 `core` cases.

**Kill:** `T3` cannot be made byte-identical for `core` ⇒ drop the T3 claim from §16.3 and say so; keep T1/T2.

### M3 — Products: repairs, drift, metavisor, tier-2 door

- [ ] Findings with reasons; ranked repairs that re-gate to `clear` (§18.3).
- [ ] `why-not` (§18.6).
- [ ] Metavisor tick + journal (§22); drift from a stopped unit, observed.
- [ ] Tier-2 door: `sumo gate` → bundle → `system.checks`/CI; no IFD claim.

**Acceptance:** scene 1, 2, 4, 7 byte-identical; a repair applies and re-gates; a stopped unit yields `drift` and a re-gate.

**Kill:** repairs that re-gate to `clear` fewer than half the time ⇒ repairs are advisory; retitle.

### M4 (v1.1) — Coverage and `pass`

- [ ] Closure over the rule graph; integer fractions; directions.
- [ ] Seven `pass` conditions enforced; `fleetScopeNotBounded`.
- [ ] `sumo verify --against prior.bundle` deltas.

**Acceptance:** coverage on the postgres fixture is exact (`num == den`) and `pass` holds inside one cell; any fleet request refuses.

**Kill:** coverage `den` unstable between engines ⇒ coverage is reported as an estimate with `estimated: true` and cannot license `pass`.

### M5 — Store, caches, CLI, TUI

- [ ] Content-addressed store; reasoning cache keyed as §20.2; import/export.
- [ ] All 14 verbs with `--json`; exit codes §4.4.
- [ ] TUI renders the same proof tree; `--dump` for screenshots.

**Acceptance:** cache hit reproduces bytes; warm `status` ≤ 1 s; `--json` parses as canonical JSON.

**Kill:** cache serves a stale verdict across an `evaluatedAt` change ⇒ cache off by default.

### M6 — Second adapter (OCI) and composition acceptance

- [ ] `describe`/`lift` for OCI at L0/L1; `licenseOf` from labels/SBOM.
- [ ] `subclass` bridge into §24.2 core classes; §24.4 passes.
- [ ] **`P4` as a product test:** `fleetCVE` cites nixos + oci; the proof names both lenses.
- [ ] OCI `observe` at L1 reads the runtime socket when present (`scan` grade) and never licenses absence.
- [ ] Removing one claim ⇒ `unknown(missingFamily)`, not `clear`.

**Acceptance:** one core policy fires unchanged on OCI facts; `fleetCVE` composes nixos + oci; `compose` conditions 1–5; scene 3 byte-identical.

**Kill:** OCI needs an engine change ⇒ the adapter contract is wrong; redesign before a third adapter. `requiresPlatforms` cannot be satisfied ⇒ §27's claim is false; retitle to single-platform and record it.

### M7 (v1.1) — `linux`, `k8s`, admission

- [ ] `linux` L1: `/proc`, `ss`, systemd; drift on a live host.
- [ ] `k8s` L2: manifests, NetworkPolicy, watch; admission dry-run rejects a listener disagreement.
- [ ] `firewallContradiction` and `dependencyDrift` policies from §27.2.

**Acceptance:** three-platform scene (nixos + oci + k8s) with one rule; §24.4 for all three.

**Kill:** k8s needs a daemon in the eval path ⇒ k8s is CI-only; say so.

### M8 (v1.2) — Wire (Modes C and F)

- [ ] Eight performatives; envelope signing bytes; `seq` replay detection.
- [ ] `HELLO` pin equality and refusal codes.
- [ ] `FETCH`/`BLOB`; `SUBSCRIBE`/`NOTIFY` with gap detect.
- [ ] Federated planner with `maxWireHops` and completeness conjunction (§31).
- [ ] `PROPOSE`/`ACCEPT` for cross-instance repair.

**Acceptance:** two instances reach a federated `clear` with a named conjunction; the checker verifies a federated bundle offline; a lie is a `roguePeer` finding with a proof.

**Kill:** federated verdicts cannot be re-checked offline ⇒ the wire is an advisory channel only; Mode F is withdrawn.

### M9 (v2) — Epochs, revocation, N-of-M, control apply, self-governance

- [ ] Epoch records, ownership resolution, revocation as delta, threshold signing (§29).
- [ ] Control state machine, journal chain, rollback, pack window (§32).
- [ ] Peers as facts; `roguePeer`, `stalePeer`, `conflict`, `divergentPeer` (§33).
- [ ] Simulator scenarios: lying peer, partition, crash, replay.

**Acceptance:** a revoked claim is rejected at re-check with the right reason; a rollback restores `clear`; a rogue peer is caught with a proof.

**Kill:** revocation cannot be made offline-verifiable ⇒ revocation is an advisory list; state it.

### M10 (v3) — Codegen and L0 breadth

- [ ] Lens DSL parser; lifter/printer/edit projections; laws L1–L5 in CI.
- [ ] Generated output committed and diff-stable.
- [ ] L0 adapters from §26 (maven, dbt, openapi, git, ci, iam, env).

**Acceptance:** regenerating changes no bytes; a generated lifter passes `lens-relift`; each L0 adapter passes §24.4 and one core policy.

**Kill:** a generated lifter fails L4 ⇒ hand-write that adapter and record it.

---

## 40. Requirements

Traceability only; Part I is normative. Every requirement names a test (§34.5).

| Id | Requirement | Test | Phase |
|---|---|---|---|
| R-1 | Verdict statuses are exactly §4.2 | `unit/diag` | `v1` |
| R-2 | `unknown` never means `clear` | `gate/firewall` | `v1` |
| R-3 | Every refusal names one primary reason | `unit/diag` | `v1` |
| R-4 | Exit codes are §4.4 | `cli/exits` | `v1` |
| R-5 | Canonical JSON is §7.1 | `vectors/canonical` | `v1` |
| R-6 | Hashes are domain-separated | `vectors/hash` | `v1` |
| R-7 | Fact identity includes `meta` | `vectors/hash` | `v1` |
| R-8 | Rule ids are stable under unrelated edits | `rules` | `v1` |
| R-9 | Unstratifiable programs are refused | `unit/stratify` | `v1` |
| R-10 | 14 builtins, closed | `unit/builtins` | `v1` |
| R-11 | Builtins are type-directed, never coercing | `unit/builtins` | `v1` |
| R-12 | Errors are values with reasons | `unit/builtins` | `v1` |
| R-13 | Intervals normalize and merge | `unit/interval` | `v1` |
| R-14 | Aggregates are monotone and stratified | `oracle/aggregate-nonmono` | `v1` |
| R-15 | Preferences affect ranking only | `unit/repair` | `v1` |
| R-16 | Congruence is `full`-only | `oracle/congruence` | `v1` |
| R-17 | NAF needs a complete, graded, fresh family | `unit/drift` | `v1` |
| R-18 | `completeFor` is family-level claim metadata | `unit/lift-config` | `v1` |
| R-19 | Chunks are ≤ 10k facts and ≤ 1 MiB | `unit/lift-config` | `v1` |
| R-20 | Manifest pins claims and chunks | `tamper/dropped-chunk` | `v1` |
| R-21 | Claims never mix sources | `unit/lift-config` | `v1` |
| R-22 | `gate` decomposes over a guard inventory | `gate/firewall` | `v1` |
| R-23 | Refutation is join-driven, not Cartesian | `bench/refute` | `v1` |
| R-24 | Survivors are the budget unit | `bench/refute` | `v1` |
| R-25 | `clear` always has a `refuted` certificate | `gate/firewall` | `v1` |
| R-26 | An incomplete certificate is rejected | `tamper/inventory-shrink` | `v1` |
| R-27 | The checker shares no code with engines | `check/independence` | `v1` |
| R-28 | An invalid proof is rejected, not downgraded | `tamper/rehashed` | `v1` |
| R-29 | Same node id ⇒ same bytes | `tamper/splice` | `v1` |
| R-30 | The checker recomputes the guard inventory | `tamper/inventory-shrink` | `v1` |
| R-31 | Bundles are self-contained and verify offline | `check/offline` | `v1` |
| R-32 | Bundle size is bounded; oversize splits, never truncates | `bundle/size` | `v1` |
| R-33 | Hashes are over uncompressed bytes | `bundle/gzip` | `v1` |
| R-34 | Pins are mandatory and exact | `wire/hello` | `v1` |
| R-35 | Timeless claims are substitutable store paths | `proof/timeless` | `v1` |
| R-36 | `T1` semantic parity on the `core` partition | `parity/t1` | `v1` |
| R-37 | `T2` byte stability per engine | `parity/t2` | `v1` |
| R-38 | `T3` byte identity of canonical emission | `parity/t3` | `v1` |
| R-39 | Any valid proof is accepted, including non-canonical | `proof/any` | `v1` |
| R-40 | Nine tamper classes assert their own code | `tamper/*` | `v1` |
| R-41 | 24 hardening vectors | `vectors/hardening` | `v1` |
| R-42 | Each adapter emits `instanceOf` into core classes | `unit/subsumption` | `v1` |
| R-43 | Each adapter emits the taxonomy bridge and closure | `unit/subsumption` | `v1` |
| R-44 | No adapter redefines a core name | `adapter/namespace` | `v1` |
| R-45 | `conservativeExtension` is emitted and checked | `adapter/extension` | `v1` |
| R-46 | Two adapters compose under one rule | `compose/nixos-oci` | `v1` |
| R-47 | `requiresPlatforms` is enforced by the checker | `compose/insufficient` | `v1` |
| R-48 | Removing a claim degrades to `unknown`, not `clear` | `compose/degrade` | `v1` |
| R-49 | No chain crosses claims | `adapter/cross-claim` | `v1` |
| R-50 | The ontology profile is declared and in `context` | `unit/profile` | `v1` |
| R-51 | The ablation records term- and rule-level effects | `bench/ablation` | `v1` |
| R-52 | Federated completeness is a named conjunction | `wire/federated-clear` | `v1.2` |
| R-53 | A federated `pass` requires all conjuncts and one cell | `pass/federated` | `v1.2` |
| R-54 | Epochs are monotone; ownership is resolved by epoch | `epoch/chain` | `v2` |
| R-55 | Revocation never deletes; re-check refuses | `epoch/revoke` | `v2` |
| R-56 | N-of-M is a signature set over fixed bytes | `threshold/*` | `v2` |
| R-57 | Actuation is local, journaled, reversible | `control/*` | `v2` |
| R-58 | Peers are facts, evaluated by the same engine | `peers/*` | `v3` |
| R-59 | `pass` requires all seven conditions | `pass/seven` | `v1.1` |
| R-60 | No fleet-wide `pass` at any profile | `pass/fleet` | `v1.1` |
| R-61 | Coverage is an integer fraction over the rule graph | `coverage/*` | `v1.1` |
| R-62 | Every claim in §35 is exercised or marked unclaimed | `requirements` | `v1` |
| R-63 | The lift is pure and byte-stable | `lift-stable` | `v1` |
| R-64 | The demo output is byte-identical | `demo` | `v1` |
| R-65 | The README is generated | `readme` | `v1` |

---

## 41. Risks and kill criteria

| Risk | Mitigation | Kill |
|---|---|---|
| Refutation is intractable at real scale | join-driven, survivor budget, `P1` | findings-only, retitle |
| The lift is unstable across stores | pure lift, pinned `NIX_PATH`, `P2` | no checker work until fixed |
| The eval door is too slow | lint-only slice, `P3` | tier 1 is lint-only, headline says so |
| Cross-platform composition does not verify | `P4`, `requiresPlatforms`, §24.4 | single-platform claim, retitle honestly |
| T3 is unreachable | canonical emission only, split contract | drop T3, keep T1/T2 |
| Two engines drift | `T1` + differential + oracle | freeze Go as primary, Nix as oracle |
| Coverage `den` is estimate | `estimated: true`, no `pass` | coverage is reporting only |
| Wire is never exercised | Mode F under the simulator + real peers | wire is advisory |
| Codegen is unstable | laws L1–L5, committed output | hand-write adapters |
| Scope creep returns | §0.5 non-goals, §0.7 stop rule, §0.9 ladder | the probe decides |
| A phase ships unverified | §34.5 phase rule, `unsupported(phaseNotImplemented)` | the phase is cut, not relabelled |

---

## 42. Honest limits

1. **A lying owner can sign a false `completeFor`.** No local mechanism prevents it; the receiver can only record it and detect inconsistency later. This is documented, not fixed.
2. **`believed` is not proof.** It is a labelled absence of proof, and it never supports `pass`.
3. **Coverage `den` is a model of the rule graph.** If a rule reaches a source we do not model, `den` is too small; the `unaccounted` list is the escape valve.
4. **`full` semantics is frozen, not maintained.** It is specified and oracle-tested; it has no Go implementation and no promise of one.
5. **The simulator is not the world.** It proves the state machine, not the network.
6. **A cross-platform claim needs a shared vocabulary.** If an adapter maps into a core class wrongly, the composition is wrong and the checker cannot see it, because the bridge is an asserted fact.
7. **The two-tier door is a substrate limit**, not a design preference.
8. **v1 is one instance.** "Many platforms" is delivered per instance until v1.2; a claim about many instances is a v1.2 claim and is not made now.
9. **The v1 product does not include the wire, epochs, control or codegen.** They are specified, phase-tagged and refused with `unsupported(phaseNotImplemented)`; §35 lists them as unclaimed until their phase.
10. **No claim about fleet-scale performance**; no benchmark beyond the fixture sizes in §34.6.
11. **Canonical emission is a search.** In pathological programs it is exponential; the budget refuses rather than lying.

---

## 43. Open items

None of these are load-bearing; all are post-v1.

- Graal/Java engine, if an external adopter asks.
- Cross-engine byte identity for `full`.
- Non-monotone aggregates.
- WFS, if a modelling need is demonstrated with a bounded checker.
- Codegen for Kubernetes multi-document YAML.
- Fleet-scale benchmarks beyond the fixture sizes.
- A second wire transport.

---

## Appendix A — Worked examples (generated, consistent)

Generated by `tools/gen-appendix` from `spec/schemas` and `corpus/`; the generator is CI-checked. Appendix A is never hand-edited.

### A.1 Violation

```lisp
(policy firewall
  (scope (family service.listener) (cell host:web-1))
  (requireGrade (kind sensor) (value artifact))
  (goal (policyViolation firewall ?svc ?port))
  (rule firewall#3))

(rule firewall#3 (policyViolation firewall ?svc ?port)
  (when (instanceOf ?svc Service))
  (when (listensOn ?svc ?port))
  (when (not (firewallAllows ?port))))
```

Config: `services.nginx.listen = [ { addr = "0.0.0.0"; port = 8080; } ]`, `networking.firewall.allowedTCPPorts = [ 80 5432 ]`.

Proof:

```
(policyViolation firewall nginx 8080)            by firewall#3
  (instanceOf nginx Service)                     by taxonomy#7   [nixos]
  (listensOn nginx 8080)                         asserted        [nixos]
  (not (firewallAllows 8080))                    by naf#2
    basis {claim sha256:…, family firewall.allowed, grade artifact, versionToken v1, age 0}
```

Verdict: `violation`, `findings[1]`, `proofs[1]`, `support {grade proved, freshness fresh}`, exit `1`. Repair: `networking.firewall.allowedTCPPorts = [ 80 5432 8080 ]`, re-gated to `clear`.

### A.2 Clear with a certificate

Config: `allowedTCPPorts = [ 80 5432 ]`, `services.postgresql.enable = true`.

```
(policy firewall ... (goal (policyViolation firewall ?svc ?port)))

refuted:
  inventory = ["postgres"]
  items = [{subject: "postgres", survivors: []}]
```

Verdict: `clear`, `findings: []`, `proofs[1]`, exit `0`. Not `pass`: no coverage claim.

### A.3 Compose — declared join (the fabric case, M6)

Two claims: `[nixos]` carries the package closure (`dependsOn postgres openssl`); `[oci]` carries the image's advisory label (`advisory CVE-2026-9999 "3.0.1" critical`).

```
(policyViolation fleetCVE postgres CVE-2026-9999)        by fleetCVE#2
  (instanceOf postgres Artifact)                          by taxonomy#4   [nixos]
  (dependsOnTransitive postgres openssl)                  by fleetCVE#1
    (dependsOn postgres openssl)                          asserted        [nixos]
  (advisory CVE-2026-9999 "3.0.1" critical)               asserted        [oci]
  (versionInRange "3.0.1" "3.0.0" "3.0.9")                by builtin
```

Verdict: `violation`, exit `1`. The checker asserts `platforms = {nixos, oci}` ≥ `requiresPlatforms 2`. Removing the `[oci]` claim turns the answer into `unknown(missingFamily)`, never `clear` — requirement R-48, tested by `compose/degrade`.

### A.4 Compose — observed join (the fabric case, M7)

`[nixos]` declares `listensOn postgres 5432`; `[k8s]` observes `observedListening postgres 5433` from the Service/pod watch.

```
(policyViolation listenerAgreement postgres 5432 5433)   by listenerAgreement#1
  (instanceOf postgres Service)                           by taxonomy#2   [nixos]
  (listensOn postgres 5432)                               asserted        [nixos]
  (observedListening postgres 5433)                       foreign         [k8s, attested]
  (not (equal 5432 5433))                                 by builtin
```

Verdict: `violation`, exit `1`, `platforms = {nixos, k8s}`. The difference from A.3 is load-bearing: here one side is *observed*, so the finding can be `proved` only if the observation carries grade `artifact` or `sealed`; a `scan` observation yields `believed`, never `pass`.

---

## Appendix B — Hardening vectors (generated)

The 24 vectors of §17.3 are generated into `spec/vectors/hardening/`. Representative sample; all 24 are normative.

| Id | Input | Expect |
|---|---|---|
| H1 | object keys in reverse order | identical hash |
| H2 | NFC vs NFD | identical hash |
| H3 | `-0` | rejected |
| H4 | `1.0` | rejected |
| H5 | duplicate object key | rejected |
| H6 | trailing newline in hashed body | rejected |
| H14 | node id repeated, different bytes | `proofInvalid` |
| H19 | `subclass` cycle | `unsupportedForm` |
| H22 | unsorted inventory | `proofInvalid` |
| H24 | revoked epoch after signing | `unauthorizedClaim` |

---

## Appendix C — Bundle

```json
{"schemaVersion":"1","id":"sha256:…","sig":null,
 "context":{…§3.1…},
 "manifest":{"id":"sha256:…","claims":[{"id":"sha256:…","chunks":2}],"totalFacts":12043},
 "claims":[…],"policies":[…],
 "proofs":[{"goal":"…","nodes":[…]},{"kind":"refuted","policy":"sha256:…","inventory":[…],"items":[…]},
           {"kind":"pass","coverage":{"num":41,"den":41,"cell":"host:web-1"}}],
 "verdict":{…§4.1…},"repairs":[…],
 "corpus":{"core":"sha256:…","lenses":"sha256:…"},
 "checker":{"release":"py/1.0.0","hash":"sha256:…"},
 "journal":[…]}
```

Three rules that must not drift: `proofs[]` is an array (never `proof`); `context` must equal every proof's context; hashing is over uncompressed canonical bytes.

---

## Appendix D — Revision ledger

### From TODO11, retained

All of TODO11's D1–D10, A, B, C1–C8, I1–I16, X1–X6, K1–K8 are retained. The semantic content of TODO11's §1–§22, §19, §21.4, §34 is this document's §1–§22 with the restorations listed below.

### TODO12 changes

| Id | Change | Section |
|---|---|---|
| **R-A** | Frozen core vocabulary, bridge table, closure materialization, conservative-extension check, namespace rule | §24 |
| **R-A2** | `instanceOf` into core classes is a lift requirement, not a convenience | §23.3 |
| **R-B** | Taxonomy closure verified by recomputation in the checker | §14.3 step 7, §11.3 |
| **R-C** | Canonical emission + liberal acceptance; T3 restored on the split contract | §14.4, §16.3 |
| **R-D** | Intervals, preferences, congruence (`full`) specified and implementable | §10.3, §11.5, §11.6 |
| **R-E** | Epochs, ownership, revocation, N-of-M, signing bytes | §29 |
| **R-F** | Federated planner, completeness conjunction, federated `pass` definition | §31 |
| **R-G** | Peers as facts; `roguePeer`, `stalePeer`, `conflict`, `divergentPeer` | §33 |
| **R-H** | Lens DSL, five laws, source classes, codegen gate at M10 | §25 |
| **R-I** | Adapter backlog with per-adapter acceptance | §26 |
| **R-J** | Control state machine, hash-chained journal, rollback, pack window | §32 |
| **R-K** | Ontology profile with the ablation, not a flat non-goal | §24.5 |
| **P4** | The `compose` probe and §27.4 as the anti-regression | §0.7, §27.4 |
| **C1** | Literal dedupe never drops a distinct literal | §8.2 |
| **C2** | A derivation missed by the engine is `internalError`, not a wrong verdict | §4.3, §14.3 |
| **C3** | `greaterThan` is type-directed; semver stated | §10 |
| **C4** | Chunk limits are per chunk; a family may span chunks | §2.3 |
| **C5** | `requireGrade` enforced where a fact licenses absence | §5.3 |
| **C6** | `ttl = 0 ⇒ evaluatedAt = 0`, declared timeless | §3.5 |
| **C7** | Exit `2` includes `unsupported` | §4.4 |
| **C8** | Refixtable claims only inside one claim: no cross-claim `subclass` | §11.3, §9.3 |

### What TODO12 still does not claim

WFS; disjunctive or existential heads; head negation; IDB negation in `core`; cross-org federation; gossip or multi-writer store; a Java/Graal engine; custom framing; remote actuation; automatic policy authoring; ML ranking; fleet-scale performance. §0.5 lists them, and §35 marks them unclaimed.

---

## Appendix E — Glossary

| Term | Meaning |
|---|---|
| **claim** | facts + provenance about one source; signed in Modes C/F |
| **manifest** | the lift's signed statement of which claims and chunks exist |
| **context** | the pinned envelope of one evaluation (§3.1) |
| **closure** | hash of the evaluation inputs; with `evaluatedAt` it determines bytes |
| **fact** | predicate + ground args + family + form + meta |
| **family** | predicate namespace plus a population contract |
| **chunk** | ≤ 10k facts, ≤ 1 MiB; a family may span chunks |
| **guard** | the positive EDB atom that binds a policy's subject inventory |
| **survivor** | a refutation candidate satisfying every positive premise |
| **refuted** | the certificate that licenses `clear` |
| **naf basis** | the claim, family, grade, versionToken and age that license absence |
| **finding** | a derived violation; monotone; `historical` when stale |
| **repair** | one lens edit, verified by a full re-gate |
| **lens** | the only place a platform pointer appears |
| **core vocabulary** | the frozen 30 classes and 12 relations (§24.2) |
| **conservative extension** | a platform domain that adds, never redefines |
| **ablation** | the measurement that decides the ontology profile |
| **cell** | the largest unit that may carry a `pass` |
| **`pass`** | `clear` + bounded cell + exact coverage + fresh feeds |
| **`unknown`** | a premise is missing, blocked, stale or over budget |
| **`believed`** | no proof attempted; never supports `pass` |
| **epoch** | monotone ownership state; keys, revocation, families |
| **performative** | one of the eight wire message kinds |
| **plan** | the federated planner's reviewable tree of asks |
| **journal** | append-only hash chain of product state |
| **probe** | a measured Go program that decides the product shape |

---

## Appendix F — One line, and the stop rule

**Refusal, portability and composition, in that order of proof: a fragment and a join make `clear` checkable; a deterministic manifest-bearing lift and a frozen core make the trust boundary honest across platforms; an independent checker and a self-contained bundle make the verdict portable; and one canonical emission makes two engines comparable.**

**Stop rule.** This is the last specification revision. Build `bench/probe refute|lift|door|compose`, publish `bench/RESULTS.md`, and let measurement revise the product. A failing probe changes scope; it does not produce a TODO13.

The four probes decide the four things a document cannot:

| Probe | Decides |
|---|---|
| `refute` | whether `clear` exists at real scale |
| `lift` | whether the trust boundary is stable |
| `door` | whether refusal happens before evaluation |
| `compose` | whether many platforms are one semantic plane |
