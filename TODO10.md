# Critical review of TODO9 (draft 0.1)

**Bottom line:** the product inversion is right, and most of the architecture is sound. But three load-bearing claims don't survive scrutiny: the checker as specified **cannot soundly verify `clear`/NAF** (and is weaker than the `proof-check.nix` you already have), **time is not pinned**, so freshness breaks determinism and re-checkability, and the **M1 "27 tests on both engines" gate contradicts the v1 feature set**. There's also a cluster of concrete spec bugs — including a flagship example that is internally inconsistent and a repair that would break port 80. All of it is fixable on paper, before M0. Below: what to keep, blockers, semantic bugs, schema gaps, parity hardening, and process fixes, with section refs.

---

## 1. What's genuinely right — keep it

- **Findings-first sequencing with kill criteria per milestone** and a global kill. Rare discipline; don't dilute it.
- **Any-valid-proof + independent checker** is the correct trust architecture. Dropping T3 removes real pressure. (But see B1 — the witness design must carry the weight T3 used to.)
- **Blocked-NAF ⇒ `unknown`, never `clear`**; grades that can't license absence; `clear ≠ pass`. This matches the repo's own culture (the D1 tour honestly returns `unknown` for rootless `ss`).
- **Probe-before-kernel** (§14.9), planes/import discipline (§0.6), export pin-only with a network negative test (§10.8).
- **Keeping the old tests/corpus as oracle** and the Nix engine as a frozen conformance port.

---

## 2. Blockers — resolve before writing code

**B1. The checker's NAF/clear verification is unsound as specified (§5.2, §5.3, §6.2).**
§5.2 evaluates `not q(t)` against **M** (materialized atoms, including *derived* ones). §6.2 step 5 verifies a `naf` node by checking the atom is "absent from **the claim**." Those are different universes. If `firewallAllows` is derivable by any rule (a port-range rule, a `subrelation`/`inverse` expansion), an atom can be absent from claims yet present in M — a forged `naf` node passes the checker. Separately, step 6 requires "every goal instance is refuted" for `clear`, but a DAG of *successful* derivations carries no witness of universal failure; verifying it requires enumerating instances over M — i.e., re-running the engine, contradicting "the checker is not the engine."

Your existing `proof-check.nix` already solved this: it requires **every universe fact to be axiom-or-stepped** and checks NAF against the full universe. TODO9 silently drops that closure property. Options, pick explicitly:
1. **v1: NAF only over EDB predicates** (no rule head may be negated; add well-formedness rule 8 + refusal code). Absence-from-*all-context-claims* + `completeFor` is then sound. This fits the flagship example and the risk table's "positive Horn" fallback — make it the default, not the fallback.
2. **Failure witnesses**: `refuted` nodes per failed instance, so `clear` is checkable without re-derivation.
3. **Full-universe proofs** (the old design) — but note the 50k proof-node cap vs 2M materialized atoms makes this infeasible at scale.

Recommendation: (1) for v1, plus a stated restriction that `clear`-bearing policy bodies are non-recursive over EDB; absence queries over recursive IDB ⇒ `unknown(unsupported)` until `full`. Also: `count` has the identical witness problem (the node must carry the counted set) and needs **aggregate stratification** — counting a predicate still deriving in the same stratum oscillates. Add builtin-argument edges to the PDG and require the counted family to be in a strictly lower stratum; include aggregate input families in `closure(P)` (§11).

**B2. Time is not pinned; freshness breaks I4/T2 and re-checkability (§2.6, §6.2).**
`age = nowMono - observedAt` subtracts a wall-clock timestamp from a monotonic clock — a type error; monotonic clocks have no epoch. Worse, the checker recomputes status (which depends on "fresh") with **no evaluation time pinned in the proof**: identical bytes checked at different times give different verdicts, and removing `validAsIssued/validNow` leaves no way to say "valid as issued." Fix:
- Add `context.evaluatedAt` (+ receiver clock policy); checker verifies freshness **as of `evaluatedAt`**; current staleness is advisory CLI output, not proof invalidity.
- Compute age at intake against receiver wall clock with a skew bound (`clockAnomaly`), store it; define units (Unix seconds) everywhere (`observedAt`, `ttl`, `window`, `feedTimestamp`).
- Pin everything semantic in context: limits, engine id/version, mode, builtin dialect versions.
- Write the **staleness→status truth table**: when does stale evidence yield `unknown(staleEvidence)` vs a `historical` finding vs `clear`? What's the gate exit code with only historical findings? §2.6 and §5.3 currently don't compose. Note the Nix port already fakes `observedAt=0` for reproducible proofs — the port needs the same `evaluatedAt` discipline or T2 fails.

**B3. M1 acceptance contradicts v1 semantics (§4.3, §5.5, M1; repo tests).**
The 27 tests include `wfs`, `congruence`, `temporal`, `soft-rules`, `existentials`, `disjunctive` — all deferred or forbidden in v1 — plus `ingest-smoke` (SUMO ingestion, an optional import) and builtins (`greaterThan`, `lessThan`, `notEqual`, `subsetOf`, `supersetOf`, `licensePolicyCheck`) absent from §4.3. "27 tests pass on both engines" is unachievable as written. Fix: publish a **test partition table** (core / full / Nix-only); M1 gate = core partition on Go, full partition stays on the frozen Nix engine. Add the cheap comparison builtins to v1 (or define them as `arith` sugar) since existing policies use them.

**B4. T1 contradicts "any valid proof" (§6.3, §10.4).**
"Same load-bearing fact set" is undefined and unenforceable: two engines may legitimately use different axioms/paths for the same goal. As written, T1 either reintroduces canonical proof selection or is untestable. Redefine: **T1 = same status + same findings set (sorted) + each engine's proof validates in the Python checker.** Drop "load-bearing."

**B5. The NixOS artifact is not `configuration.nix` (§5.2, §10.1, M0b).**
Evaluation depends on nixpkgs revision, Nix version, module closure, `NIX_PATH` — and the repo's `nix-eval.sh` runs `--impure`. Same file + different nixpkgs ⇒ different facts ⇒ different hashes ⇒ proofs don't re-check elsewhere; "artifact-complete by construction" is false without hermetic eval. Fix: `claim.source` pins the **full evaluation closure** (flake.lock narHash — you already have one — evaluator version, module paths+hashes); completeness is keyed by that tuple; lift runs pure; add a negative test: same config under two nixpkgs pins ⇒ different claim ids, and a proof citing pin A refuses under pin B. This makes the "lift is brittle" kill criterion measurable.

**B6. The flagship example is inconsistent, and its repair is wrong (§1.2, §7.1, Appendix A).**
- Appendix A's config has `allowedTCPPorts = [ ]` but the claim contains `firewallAllows(host, 80)`. Pick one.
- The policy/appendix use `setOption(..., 5432)` — that **replaces** the list, dropping 80; the CLI transcript shows `+= [5432]`. Use `appendOption` (§7.3 already has it), config `[ 80 ]`.
- Deeper: repair verification re-runs only the *same* policy, so a clobbering repair still verifies. **Verification must re-run the full policy set and require no new findings** (regression check), not just discharge of the target.
- `subject "com.acme.app"` is a string while facts use a symbol, and `subject` never appears in the rule body — dead metadata. Define it as a class/term compiled into a body literal or a binding filter; fix term-kind consistency.
- Minor: `expected.json` vs `expected.proof.json`; `policy#2` numbering is undefined (there's one rule).

**B7. Drift acceptance conflicts with the grade rules (M3; §2.5–2.6; repo D1).**
"`systemctl stop` produces a finding" requires NAF over `observedRunning` — a `scan` family, where absence is forbidden ⇒ `unknown`, not a finding. Your own D1 tour documents exactly this (rootless `ss` → `unknown`). Fix: either define **sealed attestation for systemd enumeration** (boot-id + generation snapshot token; `drift.nix` already says "attested") and grade it `sealed`, or change acceptance to "finding when absence is attestable, else `unknown(observationNotSealed)`; never `clear`/`pass`." The detectable direction with scan grade is *unexpected presence* (rogue listener), which works — say so.

---

## 3. Semantic spec bugs

1. **Stratification direction inverted (§5.1).** Edges are head→body (`p→q`), but `level(p)` is computed over *incoming* `q→p`. Should be `level(p) = max over outgoing p→q of level(q) + (neg?1:0)`. Include synthesized taxonomy rules and builtin edges in the PDG.
2. **Grammar vs well-formedness (§4.1/§4.2).** `sentence` permits nested `and/or/not/=>` anywhere; rules only allow literal bodies. Specify normalization (`or`→multiple rules, body DNF, reject nested implications and `not` of connectives) with vectors, or tighten the grammar.
3. **Functional terms (§2.1/§4.2).** "Derivable universe is function-free" contradicts rules like `(=> (p ?x) (q ?x))` firing on `p(f(a))`. Either allow opaque functionals in derived facts or add a sort check on heads.
4. **`contradiction` has no consumer (§4.4).** `disjoint` synthesizes it; no status/finding semantics. Define a built-in consistency policy or `unknown(inconsistent)` + code.
5. **Open goals vs single-root proofs (§2.3, M4).** `ask '(violation ?x P)'` yields many findings; `root` is one node. Define one proof per finding or `roots[]`, and a deterministic findings order (T2 needs it).
6. **Coverage (§11).** Condition 5 requires "epoch-valid, unrevoked" — epochs/revocation are non-goals (§0.4, §12.2) ⇒ federated `pass` is impossible as written; replace with "exclusive owner per `peers.json`, key pinned." `fraction = 1.0` clashes with integers-only canonical JSON (§3.1): use `{num, den}`, exact pass iff `num == den`. Add inventory families for quantified subject classes to `closure(P)`. Conditions 1/2 read as the same relation reversed — fix quantifiers.
7. **Signed opt-down vs Mode S no keys (§2.7, §7.6 vs §1.5).** Feed-dependent `pass` and relaxation require signatures that don't exist in the default mode. Define a local owner key or an explicit unsigned opt-down recorded in the verdict.
8. **NAF/blocked nodes lack verifiable basis (§2.3, §6.2).** `naf` should cite the completeness *basis* (claim id + artifact hash/versionToken, grade, freshness as-of `evaluatedAt`), not just `complete:true`. Define exactly how the checker verifies a `blocked` node ("genuinely incomplete" = no context claim provides the family at required grade/freshness). Clarify whether blocked nodes are required only for goal-relevant instances (else violation proofs bloat), and rewrite §5.3's "the goal's derivation" for the not-derived case.
9. **Builtins (§4.3).** Specify binding modes (which args are inputs/outputs), overflow/division-by-zero semantics ("total" needs defined error results), the `versionCompare` scheme (semver vs dpkg differ — pick one + vectors), and `versionInRange` syntax.
10. **Status combination (§2.7).** The lattice has three elements; statuses are five. Define the join for mixed-scope answers (any finding ⇒ violation; else any unknown/unsupported ⇒ unknown; else clear/pass per coverage).
11. **Wire (§12.1).** `seq` is required by the ordering rule but absent from the envelope schema; add a receiver high-water mark per `(scope,family)` — content-hash idempotency alone lets an old in-TTL claim resurrect stale facts. Clarify which pins must match at HELLO (wire/canonical version) vs may differ (policies). The `absent` tuple (§12.4) is a sixth public noun — fold it into `Claim.completeFor` + snapshot. Map `REFUSE` to HTTP statuses (429/409/403).
12. **Control (§13).** `expectedHash` must cover the evaluation closure (B5), not one file; POST_VERIFY should compare declared re-lift *and* observed state; `nixos-rebuild --rollback` doesn't undo activation side effects — declare `rollbackUnsupported` honestly there. Define the crash-at-APPLY comparison basis so "ambiguity" is decidable.
13. **Lens law too strong (§10.7).** `lift(edit(a,δ)) = patch(lift(a),δ)` fails for NixOS: one option change can alter many facts via global evaluation (`mkIf`, defaults, imports). Weaken to source-byte locality + deterministic re-lift + regression check; keep canonical round-trip for terms. As written, NixOS fails L2 by construction.

---

## 4. Model/schema gaps

- **Finding has no `id`** but `repair.discharges` cites sha256 ids (§2.4). Define `findingId` (or reference the witness `contentHash`).
- **Verdict has no hash** (§3.3) yet the store is content-addressed (§8). Add `verdictId`. Define `support.leaf` (undefined anywhere).
- **Derived facts' meta is undefined** (§2.2 says `derived` exists only in proofs; `factHash` requires meta). Appendix A axiom nodes omit meta while the checker checks `fact.contentHash`. Decide: axioms embed full fact+meta, or reference claim facts by hash (smaller proofs).
- **Family/predicate drift**: §2.5 defaults `family(pred)=pred`; Appendix A uses `declaredService`/`declaredFirewall` in meta but predicates in `completeFor` and `firewallAllows` in the `naf` node. The checker would reject the appendix. `completeFor` lists **families**; regenerate the example. Also resolve claim-level vs fact-level `completeFor` duplication.
- **Registry is closed but violated**: `policyConflict` (§7.4), `relaxationInvalid` (§7.5), `quotaExceeded` (§14.5), `versionIncompatible`/`pinMismatch` (§12.1), `packWindowDivergent` (§13.3) are missing from §2.8.
- **Verb table reconciliation (§9)**: `sumo fmt` (R-01), `lint` (M1), `policy show` (R-31), `wire` (M7), `apply` (M8) appear elsewhere but not in §9; `plan` is in M0 tasks but M3 owns repairs. Declare additive verbs per milestone.
- **Units/shapes**: `relativeTo:{}` vs `{feed:{pin,age}}`; `window` bounds inclusive/exclusive; integer units everywhere.
- **"Grade" is three vocabularies** (sensor grade, support grade, `requireGrade` targets mixing families and claim kinds). Rename: `sensorGrade`, `supportGrade`, and a typed `requireGrade` target.
- **Counts**: 113 vs 114 requirements; 30 vs 31 groups. Generate the completeness matrix from TODO8 ids so it can't drift.
- **Oracle path**: the parser is root `kif.nix`; `lib/kif.nix` is shared helpers (per the refactor commit). Name the actual oracle files.

---

## 5. Canonical bytes & cross-engine parity hardening

- **Integers**: pin a range (signed 64-bit) and lexical grammar (no leading zeros/`+`/`-0`). Go's `encoding/json` decodes to float64 (precision loss >2⁵³) — require `UseNumber`/custom parsing; Python ints are unbounded. Vectors at the boundary.
- **Duplicate keys**: both Go and Python decoders accept them silently by default; both sides need explicit rejection (`object_pairs_hook`, token-stream pass).
- **Key order**: code-point order == UTF-8 byte order (convenient), but differs from JCS's UTF-16 order for non-BMP keys. §18 says "ASCII keys," §3.1 doesn't — decide and vector it.
- **Strings**: specify the exact escape set (the §3.1 list is missing the backslash entry), raw UTF-8 elsewhere, **no** NFC/NFD normalization, reject invalid UTF-8 and lone surrogates.
- **Hashes**: add domain-separation prefixes per type (`sumo-fact/1`…); define "without id" as key removal; sort+dedup set-like arrays (`completeFor`, `claims`, `reasons`); dedup identical facts / define tie-break; keep `premises` positional.
- **Policy pin**: hash the canonical JSON of parsed rules, not KIF bytes (whitespace must not change identity). Replace positional `policy#2` with `ruleId = hash(canonical(rule))` + human label — synthesized taxonomy rules shift numbering.
- **Regex**: Go RE2 ≠ Python `re` (lookahead/backrefs, worst-case behavior). Pin a common restricted dialect, reject unsupported constructs at parse time in both, budget by pattern/input size rather than wall time.
- **Budgets**: "unification steps" is implementation-dependent (indexed vs nested-loop joins) ⇒ engines diverge at the boundary and T1 fails. Define budgets in logical terms or claim T1 only when both complete; put the regime in context. The probe's 10³×10⁵ advisory join needs semi-naive + indexed evaluation to fit 5M steps — make that mandatory in §5.2. Add a **proof byte cap** (claims are capped; proofs aren't) and require iterative topological sort in the checker.

---

## 6. Process, migration, and plan

1. **Dogfood the spec in CI — highest leverage.** Generate Appendix A with real hashes and run the Python checker on it; lint registry closure (grep backticked codes vs §2.8), code→vector coverage, verb-table consistency, requirement counts. Most drift above is mechanically detectable.
2. **Cut M0**: M0a = JSON fixture → `ask/check/explain`, EDB-NAF, one policy, no repairs; M0b adds lift/gate/plan. Eight verbs + parser + engine + proof + checker + lift is still a big first milestone.
3. **Migration verb breakage**: existing `bin/sumo` has `guard`, `repair`, `refresh`, `pack`, `audit`, and the tours use `caps/closure/whatif` — §9 removes them while §19.1 promises stable verbs. Publish an old→new mapping (`repair`→`plan`, `guard`→`gate`…), keep shims per §19 rule 8, and budget the `demo/run` diff (it will be large).
4. **Store durability (§8)**: specify write order (object → fsync → index append → fsync → refs rename), single-writer lock, torn-line recovery, and that the index is rebuildable from objects.
5. **Licensing (§16.3)**: the rationale only addresses native-image, but **Go binaries are statically linked by default** — LGPL-2.1 §6 relinking obligations need explicit analysis for the new combined work (source+build-scripts distribution, a linking exception, or review). Not legal advice; the stated reasoning is incomplete.
6. **Threat model (§14.4)**: an *authorized* malicious peer can sign false `completeFor` ⇒ false absence ⇒ false `clear` (I1 guards `pass` only). State this residual risk and mitigations (corroboration, `requireGrade proved` for absence in high-stakes policies).
7. **Metrics**: LOC-per-adapter as a gate invites Goodhart; gate on "no engine change required" (already the M6 kill) and keep LOC reported.
8. **§22 self-verification overclaims**: "Python checker viability: pass" should be *conditional* pending B1 — align the checklist with the document's own honesty principle.

---

## 7. Do-now patch list (ordered)

1. Decide the `clear`/NAF witness design (B1) — EDB-only NAF for v1, written into well-formedness + checker.
2. Pin `evaluatedAt` + fix the clock math + staleness truth table (B2).
3. Partition the 27 tests; fix M1 acceptance and the builtin registry (B3).
4. Redefine T1 (B4).
5. Hermetic lift + evaluation-closure pins (B5).
6. Rebuild Appendix A end-to-end with real hashes, `appendOption`, regression-checked verification; wire it into CI (B6 + process 1).
7. Fix drift acceptance / define sealed systemd attestation (B7).
8. Stratification direction + aggregate stratification (S1).
9. Registry closure + missing ids (`findingId`, `verdictId`, rule hashes) + family/`completeFor` consistency.
10. Canonical-JSON hardening vectors (integers, dup keys, escapes, domain separation).

The thesis survives all of this — that's the point of fixing it now. Happy to turn any of these into concrete spec patches (e.g., rewritten §5.1–§6.2 with the EDB-NAF restriction and a checkable `clear` design), or draft the M0a skeleton to pressure-test B1/B2 in code.

----

Yes — beyond the defect list, there are improvements that would change the *outcome* more than fixing any single bug. Ordered by leverage:

## Make the proof actually portable — the thesis lives or dies here

**1. Ship an evidence bundle, not just an export.** Today `sumo check` needs `--store/--claim/--policy` resolution (§9), and §10.8's export is gate *inputs*. But the product promise is "a proof a separate checker can re-run" — potentially years later, on another machine, by an auditor. Define a single self-contained, content-addressed **verdict bundle**: proof + all cited claims + pinned policy set + `semanticsVersion` + checker version, one canonical JSON file. `sumo check bundle.json` works offline forever, with no store. This is what turns I2 from a property into a product, and it's the artifact that makes sumo interesting for audit/supply-chain contexts (a signed gate verdict attached to a build, SLSA-style). Without it, proofs are local curiosities.

**2. Lean into the one thing OPA/conftest can't do: refuse to *build*.** The repo already has eval-time gating ("the image itself cannot be built from a contradicting config" — D1). TODO9 treats this as one "door" among many (§10.5). It should be the headline: *a NixOS configuration that cannot evaluate unless it satisfies policy, with the proof embedded in the derivation*. Proofs in `/nix/store` are content-addressed, immutable, and **substitutable via a binary cache** — a genuinely novel distribution story (share/re-check gate proofs through cachix). This aligns with the Nix identity instead of routing around it, and it's a stronger adoption wedge than a standalone CLI in a niche ecosystem.

**3. Give Mode C a concrete job: CI re-checks the developer's proof.** The risk table admits federation has no adopter. The plausible first scenario isn't cross-org policy exchange — it's "developer runs `sumo gate`, CI runs `sumo check` on the bundle instead of re-running the gate." That exercises signatures, wire, and intake minimally, has obvious value (fast CI, tamper-evident pipeline), and makes M7 demand-driven rather than speculative. Consider moving M7/M8 out of the milestone spine into a demand-gated appendix so they stop exerting gravitational pull on v1.

## Exploit what the architecture already paid for

**4. Content-addressing gives you memoization free — use it.** Everything is hashed, yet every gate re-lifts and re-derives from scratch (the repo shows ~5s ranking, ~90s rebuild). Cache lift results keyed by the evaluation-closure hash (B5), and verdicts keyed by `(claim ids, policy pin, profile, semanticsVersion)`. Incremental re-gating on config edits is the difference between a tool people run constantly and one they run in CI. Design the cache keys now; retrofitting is painful.

**5. Real hosts will break the claim limits.** 10k facts / 1 MiB per claim (§5.4) vs. a full NixOS package graph (10⁵+ packages × version × license). "One claim about one source" needs a **chunking story**: lift emits per-family claims (packages, services, network…) sharing `source.artifact`, and completeness composes — absence means absent from *every* chunk owning the family at the pinned artifact. Specify this composition rule before M0b, and make `naf` nodes cite the specific claim(s), not "the claim set."

**6. Detect vacuous policies — the silent-clear footgun.** A typo'd predicate or a family no adapter produces makes a policy vacuously `clear`. Arity checks won't catch it. Add to `lint`: warn on predicates with no producing lens/family (computable from `describe()`), and have `gate` surface "policy P matched 0 facts" as a smell even in findings-first mode. This is cheap and prevents the worst failure mode of a findings-first product: confident silence.

**7. Make `unknown` a workflow, not a dead end.** If most real gates return `unknown` (scan grade, stale feeds), users will experience sumo as "the tool that always shrugs." For each reason code, attach the **cheapest evidence-upgrade action**: "run observe with privilege to attribute sockets," "pin the feed," "attest the systemd snapshot." Call them *evidence repairs* — the dual of config repairs, and perfectly on-thesis. A static code→hint map in the CLI is a day of work and changes the felt usefulness of the honesty model.

**8. Refine the M4 kill criterion.** "Coverage intractable ⇒ findings-only permanently" throws away the coverage machinery. Better fallback: keep **coverage reporting** (fraction, missing families, gaps) even if the `pass` constructor dies. "You're 80% covered, here's what's missing" is valuable without any compliance claim, and it de-risks M4 by giving it a deliverable that survives its own kill.

**9. Rank repairs by blast radius, and share them.** "Fewer edits" is degenerate when every repair is one edit. Rank by re-lift diff size / number of affected facts and policies (you're computing the regression check anyway), and exploit `discharges[]`: one `appendOption` can fix several port findings — show that in the example. Meaningful ranking is what makes `plan` feel intelligent rather than templated.

## Deepen verification where it actually matters

**10. Tamper tests must re-hash.** With hash-first checking, naive tampering dies at step 2 and **never exercises the semantic checker** — the actual trust anchor. Require "re-hashed tamper" vectors: mutate a fact/premise/binding, recompute all node ids and the proof id, and confirm steps 5–7 refuse it. Add plausible-invalid proofs (well-hashed, wrong semantics) to the fuzz corpus. This is the single most important test-suite upgrade.

**11. T1 needs generated *programs*, not just a parser corpus.** The 5,505 forms test parsing; the 27 tests are fixed points. Semantic parity Go↔Nix deserves a small **random stratified-Datalog generator** (facts + rules + NAF over complete/incomplete families) run differentially, plus metamorphic properties: claim-order permutation invariance, irrelevant-fact invariance, consistent symbol renaming. These catch engine bugs no fixed corpus will.

**12. Use the SUMO tq corpus as external semantic vectors.** `sumo.tests` already has 84 tq files with verdicts (10 pass / 31 open / 43 unsupported). Adopt the core-subset ones as T1 vectors and publish the unsupported set as the capability atlas. External, non-self-authored tests strengthen the conformance story far more than another internal suite.

**13. Make the checker hermetic and sandboxed.** Commit to the pure-Python ed25519 verifier (no `ssh-keygen` subprocess) — hermeticity is the brand. Define canonical acceptance as exactly `canonical(parse(bytes)) == bytes`, not ad-hoc checks. Run the checker under memory/time rlimits in gate/CI contexts; logical budgets don't bound the process itself.

## Structural and conceptual clarifications

**14. Split the monolith.** TODO9 criticizes "two large documents" and produces a 74KB one mixing spec, plan, and rationale. The plan will churn weekly; the spec should be stable and hash-pinned (your own CONSTITUTION plane). Split into `spec/` (schemas, semantics, vectors — pinned), `plan/` (milestones), `rationale/` (the §0 arguments). Add `semanticsVersion` to proof context with an explicit N-1 policy, and treat proof-node kinds as a versioned registry so `full` features extend rather than break old checkers.

**15. Small conceptual fixes worth a paragraph each:** state that v1's blocked-NAF is *not* well-founded semantics (the repo has `wfs.nix`; contributors will conflate them); distinguish logical monotonicity (union within an evaluation) from temporal validity (stale→historical retracts over time); reconcile "24-relation core" (§0.2) with the 9 relations actually listed (§4.4); and show one policy written against *core* relations that runs unchanged on NixOS and OCI — scene 07 promises "three platforms, one policy" but no example exists, and without it the ontology looks like pure overhead.

**16. Policy authoring is the real adoption bottleneck.** Most users can't write KIF rules. A small library of parameterized, documented policy templates (firewall, secrets, licenses, CVE severity, drift) plus `sumo policy new/test` and a **`why-not`** command (render the failed/blocked instances for a clear/unknown goal — the engine already has them) would do more for adoption than federation. You removed `whatif`; a restricted `why-not` is cheaper, proof-compatible, and the first thing anyone debugging a policy will want.

If I had to pick three: **evidence bundles** (makes the thesis real), **eval-time gating as the headline** (makes it uniquely Nix), and **re-hashed tamper vectors** (makes the trust anchor trustworthy). Happy to draft the bundle schema, the `why-not`/evidence-repair UX, or the metamorphic/differential test plan as concrete additions to the doc.

