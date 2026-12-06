# TODO9 — SUMO: fresh specification and plan

**Status:** draft `0.1` — fresh start.
**Supersedes:** `TODO7.md` and `TODO8.spec.md` for new work.
**TODO8 remains:** the reference for the full semantics (coverage, federation, control, trust). TODO9 defines the product slice and the architecture that reaches it.

---

## 0. Why a fresh start

TODO8 is a good constitution and a poor first product. It specifies 113 requirements, 13 milestones, 50+ reason codes, a Java reference engine, a custom wire protocol, and a coverage calculus before the first useful gate exists. That is backwards. The valuable core is simple:

> **Given a declared configuration and a policy, return a finding, a proof that a separate checker can re-run, and a ranked repair.**

Everything else — coverage, federation, control, breadth — is a profile on top of that sentence.

### 0.1 What we keep

| Asset | Keep because |
|---|---|
| The existing Nix engine (`datalog.nix`, `reasoner/*.nix`) | It is the repo’s identity and the only pure-eval path. It becomes the `lint` implementation, not the only engine. |
| The 27 tests + 5,505-form corpus | They are the conformance seed and the parser oracle. |
| `demo/`, TUI, container harness | They are the acceptance surface and the scenes. |
| `reasoner/lift-config.nix`, `tools/observe.sh`, repair ranking | They already lift NixOS and observe runtime. |
| `lib/kif.nix` | It is the parser oracle for the new engine. |
| LGPL-2.1 | Licensing is already settled; do not reopen it in v1. |
| Proof-carrying verdicts, independent checker, honest `unknown` | These are the ideas worth keeping. |

### 0.2 What we challenge

| Current choice | Problem | Fresh choice |
|---|---|---|
| 113 requirements before a working slice | No usable product until late; feedback arrives after the architecture is frozen | **Vertical slice first**: NixOS config → finding + proof + repair |
| KIF canonical bytes + JSON envelope | Two canonicalizers, two hash definitions, two parser bugs | **Canonical JSON is normative**; KIF is a surface syntax parsed into JSON terms |
| Nix is the primary engine | Slow, hard to maintain, no crypto/network; every feature becomes a Nix puzzle | **Go engine** (stdlib only); Nix engine kept as `lint` pre-gate and conformance port |
| Java 25 + GraalVM reference engine | Adds a toolchain and a port before value; native-image licensing | **No Java engine in v1**; Graal is an adapter later |
| claim / belief / proof / answer / verdict | Five public nouns; belief is internal | **Claim, Proof, Verdict**; belief is a store record |
| Coverage before product | The hardest calculus blocks the first useful gate | **Findings-first**; `pass` is a later profile |
| SUMO upper ontology in the core | 20k terms, licensing, crosswalk overhead | **24-relation core**; SUMO is an optional import |
| Custom wire protocol | Seven performatives, epochs, revocation, ceremony | **HTTP+JSON** with signed bodies; no custom framing |
| Custom store + gossip | Manifest/gossip code before a second instance | **Files + JSONL index**; snapshots are queries; gossip only in `federate` |
| Canonical proof selection | Brittle across engines; drives T3 pressure | **Any valid proof DAG**; `proof.id = hash(DAG)`; T1/T2 only |
| Epochs, revocation, ceremony in v1 | Key management before any peer | **Mode S has no keys**; Mode C signs claims; Mode F adds a trust root |
| T3 cross-engine byte identity | Forces identical algorithms | **Dropped**; T1 semantic parity + T2 within-engine stability |
| All adapters in the plan | N×M commitment without one proven adapter | **NixOS + one cheap adapter** first |
| Two large documents | Duplication and drift | **One fresh document**; TODO8 is historical reference |

### 0.3 Design principles

1. **Vertical slice first.** Every milestone ends with a command a user can run.
2. **One canonical format.** JSON bytes are the contract. KIF is a human surface.
3. **Native core, Nix edge.** Go reasons; Nix lifts, gates at eval, and packages.
4. **Findings first, compliance later.** `clear` is not `pass`.
5. **Small public model.** Claim, Proof, Verdict. Everything else is internal.
6. **Any valid proof.** The checker verifies a DAG; it does not demand a canonical proof.
7. **Modes, not features.** S → C → F. Federation never blocks value.
8. **Refuse explicitly.** Every unsupported profile or form returns a code.
9. **No distributed fixpoint.** Recursion is local over pinned inputs.
10. **Reuse the old tests.** The Go engine must pass the 27 tests and the corpus oracle.

### 0.4 Non-goals for v1

- No fleet-wide `pass`.
- No distributed fixpoint, consensus, or global clock.
- No SUMO upper ontology in the core.
- No cross-engine byte identity.
- No Java/Graal engine.
- No custom wire framing.
- No gossip or multi-writer store.
- No apply state machine beyond a local journal.
- No epochs, revocation, or ceremony.
- No IAM, dbt, Terraform, or OpenAPI adapters.

---

### 0.5 Invariants

| Id | Invariant | Test |
|---|---|---|
| **I1** | Never a false `pass`. `pass` requires a bounded cell, exact coverage, no current findings, required grade, and fresh feeds. | coverage suite |
| **I2** | Every verdict carries a proof re-checkable by an independent checker. | proof suite |
| **I3** | Provenance is immutable. `source` never upgrades through transport or derivation. | model vectors |
| **I4** | Canonical bytes are the contract. Same engine, same inputs, same bytes, twice. | hash vectors |
| **I5** | Every gap is an explicit `unknown`/`unsupported` with a code. | reason-code suite |
| **I6** | Actuation is local and verified by the target. | control suite |
| **I7** | Knowledge is relative to a pin and an age. | feed suite |
| **I8** | No distributed fixpoint, consensus, or global clock. | federation suite |

These are the compact form of TODO8 `R1–R15`. A profile that cannot satisfy an invariant **MUST** return `unsupported`, never a weaker verdict.

### 0.6 Planes

```
CONSTITUTION  spec/ + corpus/ + conformance/      hash-pinned
CORE          internal/ + checker              pure reasoning + adjudication
EDGE          cli/ + platforms/ + store/          I/O and effects
WIRE          optional HTTP claims                no gate dependency
```

| Concern | Owner |
|---|---|
| parse, stratify, fixpoint, proof | engine |
| check proof, recompute verdict | checker |
| lift, observe, edit, rebuild | platform |
| gate, plan, store, apply, wire | CLI/SDK |
| freshness, trust, limits, feeds | receiver policy |

The engine never imports a platform. The checker never imports the engine. The CLI imports only the public library.

## 1. Product

### 1.1 One sentence

> **`sumo` turns a declared configuration and a policy into a finding, a proof, and a repair — offline, in one binary.**

### 1.2 The vertical slice

```
examples/nixos/
  configuration.nix      # a service declares port 5432; the firewall does not allow it
  policy.kif              # NoFirewallAllowance
  expected.json           # finding + proof + repair
```

```console
$ sumo gate --config examples/nixos/configuration.nix --policy examples/nixos/policy.kif
violation: NoFirewallAllowance
  needsPort      com.acme.app 5432 host:web-1     declared
  firewallAllows host:web-1   5432                absent
  proof          sha256:...
  repair         set networking.firewall.allowedTCPPorts += [ 5432 ]  (1 edit)
exit 1

$ sumo check examples/nixos/expected.proof.json
valid ✓

$ sumo explain examples/nixos/expected.proof.json
(violation com.acme.app NoFirewallAllowance)  by policy#2
  (needsPort ...)       axiom  [declared, services.acme.port]
  (not (firewallAllows ...))  complete  [artifact:configuration.nix]
  (firewallAllows ...)   absent
```

The slice is the product. Coverage, federation, and control are profiles that add to it.

### 1.3 Profiles

| Profile | Delivers | Requires | Default |
|---|---|---|---|
| **`lint`** | parse, arity, simple policy checks; no proofs | KIF/JSON, Nix engine or Go engine | pure Nix eval |
| **`explain`** | findings + proof + independent checker | engine, proof DAG, checker | CLI `sumo check` |
| **`gate`** | explain + repairs + exit code | explain + repair ranking | CLI `sumo gate` |
| **`pass`** | coverage + bounded cells + `pass` | gate + coverage calculus | opt-in |
| **`federate`** | claims, HTTP, signed bodies | explain + wire | opt-in |
| **`control`** | apply + journal + rollback | gate + control | opt-in |

An implementation declares profiles in `sumo status --json` / `describe`. An undeclared profile returns `unsupported(profileNotImplemented)`.

### 1.4 Definition of done for v1

- [ ] `sumo gate` on a real NixOS config returns a finding, a proof, and a one-edit repair; exit `1`.
- [ ] `sumo check` validates the proof; a tampered proof is refused.
- [ ] `sumo explain` prints the proof tree with provenance.
- [ ] A Python checker with no Go imports validates the same proof.
- [ ] The Go engine passes the 27 existing tests and the 5,505-form parser oracle.
- [ ] `./conformance/run --suite slice` passes twice, byte-stable.
- [ ] `./demo/run` remains byte-stable or its diff is reviewed.
- [ ] README documents the slice, the profiles, and the limits.

---

### 1.5 Modes

| Mode | Shape | Wire | Default |
|---|---|---|---|
| **S** | One instance, one or more platforms, one owner | none | yes |
| **C** | Two or more instances, one owner, one host | host-local | opt-in |
| **F** | Multiple owners, one organization | required | opt-in |
| **X** | Multiple organizations | — | refused (`crossOrgUnsupported`) |

Mode S must not be a degenerate path: the same `Claim`, `Proof`, and `Verdict` objects serve all modes.

## 2. Model

### 2.1 Terms

Terms are JSON values with a tagged encoding. The encoding is unambiguous and canonical.

```
Term :=
  ["sym", "nginx"]
| ["str", "hello"]
| ["num", 42]
| ["var", "x"]
| ["form", head, arg...]
```

Rules:

- Symbols are case-sensitive; `[A-Za-z_][A-Za-z0-9_.:-]*`.
- Variables are `["var","x"]` for engine rules; they never appear in a ground fact.
- Functional terms are `["form", ["sym","f"], ...]`; they are opaque identifiers, canonicalized and hashed, never decomposed by unification.
- Functional terms appear only in ground input facts. The derivable universe is function-free.
- Numbers are integers only in v1. No floats, no exponents.

### 2.2 Facts and FactMeta

A fact is:

```json
{"pred":"needsPort",
 "args":[["sym","com.acme.app"],["num",5432],["sym","host:web-1"]],
 "meta":{
   "source":"declared",
   "lens":"nixos",
   "provenance":"services.acme.port",
   "scope":"host:web-1",
   "family":"declaredService",
   "grade":"artifact",
   "window":null,
   "observedAt":0,
   "ttl":0,
   "contentHash":"sha256:..."
 }}
```

Core `FactMeta` fields:

| Field | Type | Rule |
|---|---|---|
| `source` | `declared \| observed \| fixture` | Immutable. `derived` exists only inside a proof. |
| `lens` | string | Producing lens or sensor. |
| `provenance` | string | Option path, JSON pointer, field path, or file:line. |
| `scope` | string \| null | Optional in v1. Required by `federate`. |
| `family` | string \| null | Required for NAF and coverage. |
| `grade` | `artifact \| sealed \| scan \| sampled \| null` | Required for `observed`; `artifact` for `declared`. |
| `window` | `{start,end} \| null` | Required for `observed`; null otherwise. |
| `observedAt` | integer | `0` for declarations and fixtures. |
| `ttl` | integer | `0` for declarations and fixtures. |
| `contentHash` | string | `sha256(canonical(fact without meta.contentHash))`. |

Federation adds:

```
origin, claimChain, completeFor, epoch, seq, versionToken
```

These fields are optional in `core` and mandatory in `federate`. A core fact without them is complete for its own local scope by construction.

### 2.3 Claim, Proof, Verdict

**Claim** — a signed or unsigned set of facts about one source.

```json
{"v":"sumo-claim/1",
 "id":"sha256:...",
 "scope":"host:web-1",
 "facts":[ ... ],
 "source":{"lens":"nixos","artifact":"sha256:..."},
 "completeFor":["declaredService","listener"],
 "issuedAt":0,
 "ttl":0,
 "sig":null}
```

- `id = sha256(canonical(claim without id and sig))`.
- Facts are sorted by `contentHash` before hashing.
- A claim is local in Mode S; `sig` is `null`. Mode C requires a signature.

**Proof** — a derivation DAG.

```json
{"v":"sumo-proof/1",
 "id":"sha256:...",
 "goal":{"pred":"violation","args":[["sym","com.acme.app"],["sym","NoFirewallAllowance"]]},
 "status":"violation",
 "context":{"profile":"gate","claims":["sha256:..."],"pins":{"policy":"sha256:..."}},
 "nodes":[ ... ],
 "root":"sha256:..."}
```

- `id = sha256(canonical(proof without id))`.
- `context.claims` names the claim ids; the checker resolves them locally.
- `status` is `violation`, `clear`, `pass`, `unknown`, or `unsupported`.
- `root` is the node id of the goal.
- No canonical proof selection. Any valid DAG is accepted.
- Same engine, same inputs, same bytes, twice (T2). Cross-engine byte identity is not required.

**Proof node**:

```json
{"id":"sha256:...",
 "kind":"axiom",
 "fact":{ ... }}
```

```json
{"id":"sha256:...",
 "kind":"rule",
 "rule":"policy#2",
 "fact":{ ... },
 "premises":["sha256:...","sha256:..."],
 "bindings":{"app":["sym","com.acme.app"],"port":["num",5432]}}
```

```json
{"id":"sha256:...",
 "kind":"builtin",
 "builtin":"versionInRange",
 "args":[ ... ],
 "result":true}
```

```json
{"id":"sha256:...",
 "kind":"naf",
 "atom":{"pred":"firewallAllows","args":[["sym","host:web-1"],["num",5432]]},
 "family":"firewallAllows",
 "complete":true}
```

```json
{"id":"sha256:...",
 "kind":"blocked",
 "rule":"policy#2",
 "reason":"observationNotSealed",
 "missing":"listener"}
```

- Node `id = sha256(canonical(node without id))`.
- A `naf` node records a successful negative premise and the completeness basis.
- Blocked nodes are mandatory: a proof claiming `clear` with an unresolved negative premise is invalid.

**Verdict** — the public result.

```json
{"v":"sumo-verdict/1",
 "goal":{ ... },
 "status":"violation",
 "findings":[{"policy":"NoFirewallAllowance","subject":["sym","com.acme.app"],"fact":{ ... }}],
 "coverage":null,
 "cell":null,
 "relativeTo":{},
 "support":{"grade":"proved","freshness":"fresh","leaf":"sha256:..."},
 "reasons":[],
 "proof":"sha256:...",
 "repairs":[ ... ]}
```

| Field | Type |
|---|---|
| `goal` | fact |
| `status` | `violation \| clear \| pass \| unknown \| unsupported` |
| `findings` | finding[] |
| `coverage` | coverage report \| null |
| `cell` | scope \| null; required for `pass` |
| `relativeTo` | `{feed:{pin,age}}` |
| `support` | `{grade,freshness,leaf} \| null` |
| `reasons` | code[] |
| `proof` | proof id \| null |
| `repairs` | repair[] |

Statuses:

| Status | Meaning | Exit |
|---|---|---|
| `violation` | A finding was derived. | `1` |
| `clear` | No finding under the stated evidence. **Not a compliance pass.** | `0` |
| `pass` | No finding, bounded cell, exact coverage, fresh feed. `pass` profile only. | `0` |
| `unknown` | A premise is missing, stale, blocked, or unsupported. | `2` |
| `unsupported` | Form, profile, or pin not supported. | `2` |

A tool/input failure is a CLI error (exit `3`), not a verdict status. `clear` is the default for the `gate` profile. It never claims absence. `pass` is the only compliance claim and requires coverage.

### 2.4 Findings and repairs

**Finding**:

```json
{"policy":"NoFirewallAllowance",
 "subject":["sym","com.acme.app"],
 "fact":{ ... },
 "status":"current"}
```

A finding is monotone. A stale finding becomes `historical`; it remains visible.

**Repair**:

```json
{"id":"sha256:...",
 "kind":"setOption",
 "target":"host:web-1",
 "path":"networking.firewall.allowedTCPPorts",
 "value":["num",5432],
 "edits":1,
 "status":"verified",
 "discharges":["sha256:..."]}
```

- A repair names the finding it discharges.
- One lens edit per repair in v1.
- Ranking: fewer edits, then policy order, then path.
- A repair that cannot be rendered returns `noEdit(reason)`.
- A repair is `verified` after re-lift + re-run; otherwise it is `proposed`.

### 2.5 Scopes and families

```
scope := kind ":" name ("/" kind ":" name)*
kind  := fleet | cell | host | unit | pod | ns | registry | repo
```

- A scope is a string under that grammar: `host:web-1`, `cell:prod-eu`, `fleet:acme`.
- A family is a string: `declaredService`, `observedListener`, `listener`, `unitActive`.
- At most one effective owner per `(scope,family)`; overlap ⇒ `scopeOverlap`. Ownership is declared in `peers.json`.
- `family(pred)` defaults to `pred` in v1; a pack may declare an explicit mapping.
- In `core`, scope and family are optional metadata. In `federate`, both are mandatory.
- `completeFor` is a claim about a family. A local `declared` family is complete relative to its artifact hash. An `observed` family is complete only with `artifact` or `sealed` grade.
- `scan` and `sampled` families never license absence. NAF over them is blocked.

---

### 2.6 Sensor grades and freshness

`FactMeta.grade` is required for `observed` facts and `artifact` for `declared` facts.

| Grade | Mechanism | May support absence? |
|---|---|---|
| `artifact` | full parse of a content-hashed source | yes, keyed by artifact hash |
| `sealed` | authoritative enumerable registry with a snapshot token | yes, keyed by `versionToken` |
| `scan` | `/proc`, `ss`, filesystem walk | no; presence only |
| `sampled` | JFR/event stream | no; presence only |

Observed facts also carry `window:{start,end}`. `scan`/`sampled` cannot satisfy `completeFor`; NAF over them is blocked.

Freshness:

```
age     = nowMono - observedAt
fresh   : age <= ttl
stale   : ttl < age <= 2*ttl
expired : age > 2*ttl
```

- `ttl=0` means timeless: `declared` and `fixture`. An `observed` fact requires `ttl > 0`; otherwise `schemaInvalid`.
- A stale finding is `historical`; it supports neither a current finding nor a `pass`.
- Sender clocks are claims. A skew beyond the receiver bound is `clockAnomaly`, which can only tighten the verdict.

### 2.7 Answer invariants and lattices

`Verdict.status` is `violation | clear | pass | unknown | unsupported`.

| Status | Meaning |
|---|---|
| `violation` | A finding was derived. |
| `clear` | No finding under the stated evidence. Not a compliance pass. |
| `pass` | No finding, bounded cell, exact coverage, fresh feed. |
| `unknown` | A premise is missing, stale, blocked, or unsupported. |
| `unsupported` | Form, profile, or pin not supported. |

Compliance lattice: `unsupported ⊑ unknown ⊑ pass`. Findings combine by union (monotone). Support: `assumed ⊏ believed ⊏ proved`; freshness: `expired ⊏ stale ⊏ fresh`.

`requireGrade` defaults:

```
(requireGrade completeFor believed)
(requireGrade advisory believed)
(requireGrade observedRunning believed)
(requireGrade policyViolation proved)
```

A pack may opt down with a signed declaration; the opt-down appears in the verdict. Defaults are never loosened implicitly.

Legacy `tq` mapping: `pass`→`pass`, `fail`→`violation`, `open`→`unknown`, `unsupported`→`unsupported`. `clear` has no `tq` equivalent and must never be rendered as `pass`.

### 2.8 Reason codes

The v1 registry is small and closed. A code not in this table is non-conformant.

| Group | Codes |
|---|---|
| Input | `schemaInvalid`, `nonCanonicalInput`, `unstratifiable`, `resourceLimitExceeded`, `cycleDetected` |
| Proof | `proofInvalid`, `hashMismatch`, `ruleMissing`, `bindingMismatch`, `premiseMissing`, `blockedNodeInvalid` |
| Evidence | `observationNotSealed`, `sensorGradeInsufficient`, `gradeInsufficient`, `staleEvidence`, `expiredEvidence`, `clockAnomaly` |
| Coverage | `coverageNotDischarged`, `domainNotEnumerable`, `fleetScopeNotBounded`, `cellTooLarge`, `familyNotAttested` |
| Knowledge | `staleKnowledge`, `feedPinMissing`, `feedUntrusted`, `absoluteClaim` |
| Federation | `signatureInvalid`, `peerUnauthorized`, `scopeNotOwned`, `scopeOverlap`, `conflictUnresolved`, `scopeUnavailable` |
| Control | `preconditionDrift`, `applyAmbiguous`, `rollbackUnsupported` |
| System | `profileNotImplemented`, `crossOrgUnsupported`, `notImplemented`, `internalError` |

The full TODO8 §7.4 registry is the reference for `full`. Adding a code is a spec change with a vector.

## 3. Canonical bytes

### 3.1 Canonical JSON

A canonical JSON document:

- is UTF-8 with no insignificant whitespace;
- sorts object keys by Unicode code point;
- rejects duplicate keys;
- emits integers only; no floats, no exponents, no `-0`;
- uses minimal escapes: `\"`, `\\`, `\n`, `\t`, `\uXXXX` lowercase hex;
- preserves array order.

This is a restricted JCS profile. The restriction avoids float and Unicode normalization differences between Go and Python. Test vectors are shared.

### 3.2 KIF surface

KIF/S-expressions are a human surface, not the wire format.

```
(policy NoFirewallAllowance
  (subject "com.acme.app")
  (violation
    (=> (and (needsPort ?app ?port ?host)
             (not (firewallAllows ?host ?port)))
        (violation ?app NoFirewallAllowance)))
  (repair (setOption ?host "networking.firewall.allowedTCPPorts" ?port)))
```

The parser converts KIF to `Term` JSON. The canonical bytes are JSON. The legacy `lib/kif.nix` is the parser oracle.

### 3.3 Hashes

```
factHash    = "sha256:" + sha256(canonical(fact without meta.contentHash))
claimId     = "sha256:" + sha256(canonical(claim without id and sig))
proofId     = "sha256:" + sha256(canonical(proof without id))
nodeId      = "sha256:" + sha256(canonical(node without id))
```

- Claims, proofs, and nodes are content-addressed.
- No `derivationId` in v1. The proof id is the derivation id.
- No `contextHash` in v1. The proof includes its context; the checker hashes the whole proof.
- Federation adds `contextHash` when it needs to cite context separately.

---

### 3.4 Identifiers

```
instanceId = "inst:" + sha256(instancePublicKey)
peerId     = "peer:" + sha256(peerIdentityPublicKey)
```

Platform, toolchain, and pins are attested attributes, not identity inputs. Mode S has no identity keys; `federate` requires them.

## 4. Language

### 4.1 Grammar

```
document   = *form
form       = "(" sentence ")"
sentence   = atom / connective / rule
atom       = relation 1*term
connective = "and" 1*sentence
           / "or" 1*sentence
           / "not" atom
           / "=>" sentence sentence
rule       = "=>" body head
body       = atom / "(" "and" 1*literal ")"
literal    = atom / "(" "not" atom ")"
head       = atom
term       = variable / symbol / string / number / functional
variable   = "?" [A-Za-z] [A-Za-z0-9_-]*
symbol     = [A-Za-z_] [A-Za-z0-9_.:-]*
string     = '"' escaped '"'
number     = "-"? digits
functional = "(" symbol 1*term ")"
```

`or` expands to multiple rules. `=>` is the only rule form. No `<=>`, `forall`, or `exists` in v1; they are sugar that can be added later without changing the model.

### 4.2 Well-formedness

1. **Arity.** Every relation has a declared arity; mismatch ⇒ `schemaInvalid`.
2. **Single head.** Heads are single atoms; no disjunctive heads.
3. **Negation form.** `not` applies only to atoms.
4. **Range restriction.** Every head variable appears in a positive body literal.
5. **Functional terms.** Only in ground input facts.
6. **Stratifiability.** Every rule set must be stratifiable; otherwise `unstratifiable`.
7. **Ground facts.** A fact is ground; a rule is not.

### 4.3 Builtins

| Builtin | Arity | Semantics |
|---|---|---|
| `versionCompare` | 3 | total order over version strings |
| `versionInRange` | 3 | range membership |
| `stringMatch` | 3 | RE2-style bounded regex |
| `arith` | 4 | bounded integer arithmetic |
| `count` | 3 | count over materialized sets |
| `scopeContains` | 3 | prefix membership |

Every builtin is total, budgeted, and re-executable by the checker. No user-defined builtins.

---

### 4.4 Taxonomy

v1 expands only:

| Declaration | Synthesized |
|---|---|
| `(subclass A B)` | `(=> (A ?x) (B ?x))` |
| `(subrelation r s)` | `(=> (r ?x ?y) (s ?x ?y))`, arities equal |
| `(inverse r s)` | `(=> (r ?x ?y) (s ?y ?x))` |
| `(disjoint A B)` | `(=> (and (A ?x) (B ?x)) (contradiction ?x))` |

Core classes: `Agent`, `Host`, `Service`, `Artifact`, `Listener`, `Dependency`, `Advisory`, `License`, `Version`, `Policy`.

Core relations: `dependsOn`, `runsAs`, `provides`, `listensOn`, `declaredRunning`, `observedRunning`, `vulnerable`, `completeFor`, `violation`.

Crosswalks map platform terms to core; an unmapped term returns `null`, never a guess. Congruence (`sameAs`/`equivalent`), intervals, and soft rules are `full` profile features. The core model does not change when they return; only the engine and proof nodes grow.

## 5. Semantics

### 5.1 Stratification

```
PDG: node per predicate; edge p → q for a rule with head p and body literal q
label an edge neg if q occurs under "not"
SCC := tarjan(PDG)
if any SCC contains an internal neg edge: refuse(unstratifiable)
level(p) := 0 if no incoming edges
            else max over q → p of (level(q) + (1 if neg else 0))
canonical order within a level: lexicographic by predicate symbol
```

### 5.2 Fixpoint

```
U = ground terms in admitted facts ∪ constants in rules
M = materialized atoms
B = blocked instances
```

```
repeat:
  Δ := ∅
  for each rule instance (r, θ) with head at this level:
    positive premises: must be in M
    negative premise "not q(t)":
      if q(t) ∈ M                         → instance fails
      elif complete(q, family(q)) and fresh → negative premise holds
      else                                 → B += (r, θ, missing); instance BLOCKED
    if all premises hold: Δ += headθ
  M += Δ
until Δ = ∅ or budget exceeded (→ resourceLimitExceeded)
```

`complete(q, family)` is true for:

- a local `declared` fact whose artifact hash is pinned;
- a local `observed` fact whose sensor grade is `artifact` or `sealed`;
- a foreign fact with a fresh, owner-signed `completeFor` claim at the required grade.

In Mode S, NixOS declared facts are artifact-complete by construction, so local NAF works without signatures.

### 5.3 Goal resolution

| Outcome | Condition |
|---|---|
| `derived` | goal ∈ M |
| `refuted` | every grounding instance fails, with complete knowledge for every premise family |
| `blocked` | some instance ∈ B, or a premise family lacks completeness |

- `violation` = `derived`.
- If the goal is `violation` and no violation is in `M`: any blocked instance in the goal's derivation ⇒ `unknown`; otherwise ⇒ `clear`.
- If the goal is not `violation`: `refuted` ⇒ `clear`; `blocked` ⇒ `unknown`.
- `pass` requires `refuted` plus coverage (`pass` profile).

`clear` is not `pass`. It says “no finding under the stated evidence”.

### 5.4 Limits

| Limit | Default |
|---|---|
| term depth / nodes per fact | 64 / 4,096 |
| facts per claim | 10,000 |
| materialized atoms | 2,000,000 |
| unification steps | 5,000,000 |
| proof nodes | 50,000 |
| claim bytes | 1 MiB |

Exceeding a limit ⇒ `resourceLimitExceeded` ⇒ `unknown`. Limits are in the proof context when they affect the answer.

### 5.5 Deferred semantics

Not in v1:

- congruence / `sameAs`;
- interval algebra;
- soft rules;
- taxonomy beyond `subclass` expansion;
- `<=>`, `forall`, `exists`.

These are `full` profile features. The core model does not change when they return; only the engine and proof nodes grow.

---

## 6. Proofs and checker

### 6.1 Any valid proof

The engine emits a derivation DAG. It does **not** select a canonical proof. The checker verifies that the DAG is a valid derivation of the goal.

Why: canonical proof selection forces identical algorithms and a fragile total order across engines. Any valid proof preserves the trust anchor and removes the T3 pressure. `proof.id` is the hash of the DAG, so a proof is citable and tamper-evident without being canonical.

### 6.2 Checker

The normative checker is a separate Python program with no Go imports. It may use the Python standard library; independence is about code, not `json`.

```
check(proof, policySet, claimSet):
  1 parse JSON; reject non-canonical bytes; enforce budgets
  2 verify proof.id = sha256(canonical(proof without id))
  3 verify every node.id = sha256(canonical(node without id))
  4 build node map; reject duplicate ids; detect cycles; topologically order
  5 for each node:
      axiom   : fact.contentHash matches; fact is in the claim set
      rule    : rule exists in the pinned policy; bindings ground the rule;
                premises match; recompute head; compare
      builtin : re-execute under budget; compare result
      naf     : verify family is in completeFor; atom is absent from the claim; else invalid
      blocked : verify the missing family is genuinely incomplete
  6 recompute status: violation if root is a violation; clear if every goal
    instance is refuted; unknown if any instance is blocked
  7 compare with the claimed verdict; mismatch ⇒ invalid
  8 return {valid, reasons}
```

- `valid` is a boolean.
- `reasons` is a list of codes.
- No `validAsIssued` / `validNow` in v1; freshness is part of the claim and the proof.
- A tampered proof fails at step 2, 3, 5, or 7.
- Mode S has no signatures. In `federate`, signature verification is an external `ssh-keygen -Y verify` call or a small pure verifier; it is not part of the core checker.

### 6.3 Cross-checking

- The Go engine’s proofs are checked by the Python checker.
- The Nix engine’s proofs are checked by the Python checker.
- A disagreement fails the build with both proofs attached.
- T1: same verdict and same load-bearing fact set on `core`.
- T2: same engine, same inputs, same bytes, twice.
- T3: not required. If two engines declare `canonicalProof`, a test may compare bytes; it is not a gate.

---

## 7. Policies and repairs

### 7.1 Policy

```
(policy NoFirewallAllowance
  (subject "com.acme.app")
  (violation
    (=> (and (needsPort ?app ?port ?host)
             (not (firewallAllows ?host ?port)))
        (violation ?app NoFirewallAllowance)))
  (repair
    (setOption ?host "networking.firewall.allowedTCPPorts" ?port)))
```

- `subject` names the class or subject the policy applies to.
- `violation` is the head relation.
- `repair` is a template instantiated from the proof bindings.
- A policy without a repair still produces a finding; `sumo plan` returns `noEdit(reason)`.

### 7.2 Findings

A finding is one `violation` fact. It names the policy, the subject, and the witness fact. Findings are monotone: a fresh witness yields a finding; a stale witness yields a `historical` finding.

### 7.3 Repairs

A repair is a single-lens edit. The first implementation supports:

- `setOption(target, path, value)`;
- `appendOption(target, path, value)`;
- `setImage(target, digest)` (OCI, later).

Ranking: fewer edits, then policy order, then path. A repair is verified by re-lifting and re-running the engine before it is displayed as `verified`; otherwise it is `proposed`.

---

### 7.4 Packs

A pack is a content-addressed set of policies, declarations, and feeds.

- Duplicate policy id with a different body ⇒ `policyConflict`, refuse the set.
- Constraints are conjunctive; all apply.
- Policy values compose by most restrictive wins.
- Cross-pack override is forbidden in v1.
- A pack is an untrusted input: size/depth limits apply.

### 7.5 Relaxation

`(relax P R author reason expiry)` yields `P@R` with a new `policyId`.

- A verdict displays `pass(P@R)`, never `pass(P)`.
- The relaxation appears in the verdict and the proof.
- A relaxation without author, reason, or expiry is `relaxationInvalid`.
- Relaxation is opt-in and never applied implicitly.

### 7.6 Feeds

```
(feed osv (pin "sha256:...") (feedTimestamp 1764000000)
      (maxAge 86400) (completenessClaim upstream-attested))
```

- `feedAge = now - feedTimestamp`.
- `feedAge > maxAge` ⇒ `staleKnowledge` ⇒ compliance `unknown`; findings remain valid.
- A `pass` depending on a feed requires an explicit signed opt-down.
- Every verdict carries `relativeTo:{feedId:{pin,age}}`.
- Absolute “no known CVE” claims are non-conformant (`absoluteClaim`).

## 8. Store

v1 uses files and a JSONL index, not a database.

```
.sumo/
  objects/<sha256>.json       # canonical claims, proofs, verdicts
  index.jsonl                 # one line per object
  refs.json                   # latest object per key
```

Index line:

```json
{"kind":"proof","id":"sha256:...","goal":"violation:com.acme.app:NoFirewallAllowance","at":0}
```

- Append-only. A duplicate id is ignored.
- `sumo store add|list|show|export`.
- A snapshot is a JSON array of ids and hashes. No manifest format, no gossip.
- SQLite is an optional index if query volume demands it; it is not part of the contract.
- Retention: `{horizon, checkpoints:retained}`. v1 keeps all; a horizon and a checkpoint chain are `full`.

---

## 9. API and CLI

| Surface | Entry | Contract |
|---|---|---|
| CLI | `sumo` | stable verbs, `--json`, stable exit codes |
| Go library | `internal/` | not public; the CLI is the contract |
| Nix library | `lib/` | `lint` only; no new semantics |
| HTTP | `/v1/*` | signed claims; `federate` profile |
| Files | `.sumo/` | content-addressed objects + JSONL index |

One binary, small surface, `--json` everywhere.

```
sumo lift nixos --config FILE [--json]
sumo ask GOAL [--facts FILE] [--rules FILE] [--policy FILE] [--profile P] [--cell C] [--json]
sumo check PROOF [--store PATH] [--claim FILE] [--policy FILE] [--json]
sumo explain PROOF|GOAL [--store PATH] [--json]
sumo plan GOAL [--facts FILE] [--rules FILE] [--profile P] [--cell C] [--json]
sumo gate --config FILE --policy FILE [--json]
sumo store add|list|show|export
sumo status [--json]
sumo version
```

Rules:

- `gate` = `lift + ask + plan`; it is the product command.
- `ask` runs the engine and emits a verdict + proof.
- `check` runs the independent checker over a proof.
- `explain` renders a proof tree; `--json` returns the proof.
- `plan` returns ranked repairs.
- `status` reports profiles, pins, store path, and versions.
- Exit codes: `0` clear/pass, `1` violation, `2` unknown/unsupported, `3` error.
- No `caps`, `closure`, `whatif`, `drift`, `repair`, `dashboard` verbs in v1. The TUI reads `status --json` and `ask --json`.

---

## 10. Platforms

### 10.1 Adapter contract

Five verbs, not seven:

| Verb | Signature | Effect | Contract |
|---|---|---|---|
| `describe` | `() → {name, version, profiles, families}` | pure | identity, profiles, pins, scopes owned, families + sensor grades |
| `lift` | `(source) → Claim` | pure | deterministic, provenance on every fact |
| `observe` | `() → Claim` | effectful | facts + grade + window |
| `edit` | `(fact) → Patch` | pure | one edit, native syntax |
| `rebuild` | `(patch) → Result` | effectful | native actuation; prior-state handle |

`gate` is the kernel, not a platform verb. `export` is the store, not a platform verb. `apply` is the SDK.

Levels:

| Level | Verbs |
|---|---|
| **L0** | `describe`, `lift` |
| **L1** | + `observe` |
| **L2** | + `edit` |
| **L3** | + `rebuild` |

A platform that does not support a verb returns `unsupported(code)`.

| Level | Verbs |
|---|---|
| **L0** | `describe`, `lift` |
| **L1** | + `observe` |
| **L2** | + `edit` |
| **L3** | + `rebuild` |

### 10.2 NixOS adapter

- `lift`: evaluate the NixOS configuration to JSON, extract option paths, emit a `Claim` with `source=declared`. Reuse `reasoner/lift-config.nix` through `nix eval --json`.
- `observe`: `systemctl`, `/proc`, `ss`; emit a `Claim` with `source=observed`, `grade=scan` or `sealed` where a token exists.
- `edit`: emit a single-option patch; v1 writes a patch file and a human applies it.
- `rebuild`: `nixos-rebuild` later; v1 returns `unsupported(rebuildNotImplemented)`.
- Door: `sumo gate` runs at build time; pure-eval `lint` uses the Nix engine for simple checks.

### 10.3 Second adapter

Choose **OCI** first:

- read image config, labels, SBOM, and tags;
- L0/L1;
- cheap, read-only, high-value for CVE policies;
- no daemon.

Maven/Graal/k8s/Linux remain later adapters. The adapter contract is falsified by the second adapter, not by ten designs.

---

### 10.4 Engines

| Engine | Role | Profile |
|---|---|---|
| Go `sumo` | reference engine; stdlib only; single binary | `core` |
| Nix `datalog.nix` | `lint` pre-gate, conformance port | `lint` |
| future | admitted only by conformance | declared |

T1: identical verdict and load-bearing fact set on `core`.
T2: same engine, same inputs, same bytes, twice.
T3: not required.

The Nix engine is not extended. New semantics go to Go.

### 10.5 Doors

| Platform | Cheap pre-gate | Authoritative door | Actuation |
|---|---|---|---|
| NixOS | pure-Nix `lint` | `sumo gate` at build time | option patch → `nixos-rebuild` (later) |
| OCI | — | publish-time gate | tag/digest patch (proposed) |
| CI | — | `sumo gate` exit code | pipeline patch |
| k8s/Graal/etc. | — | later | later |

The door is offline. A gate that reads the network fails its negative test.

### 10.6 Application domains

v1: NixOS (L2/L3), OCI (L0/L1). Later: Graal, k8s, Linux, CI, Maven, Terraform, dbt, OpenAPI, git, env, IAM. Each domain supplies `describe`, `lift`, optional `observe`/`edit`/`rebuild`, and a conservative extension.

### 10.7 Edit and lens laws

- Semantic round-trip: `lift(edit(a, δ)) = patch(lift(a), δ)`.
- Canonical round-trip: `parse(print(t)) = t` on the core.
- Edit locality: a diff touches only the lens’s declared region; comments outside are byte-identical.

v1 supports `setOption`, `appendOption`, and `setImage`. A binding is data:

```
(lensBinding name platform pointer kind)
kind = option | json | yaml | toml | field | manifest
```

Codegen is deferred until three hand-written or interpreted lens bindings pass the laws. Sealed types and exhaustive pattern matching are defense in depth; the checker enforces.

### 10.8 Export and pin-only

`export` produces an unsigned, deterministic manifest; the SDK signs it. The platform never holds a peer key.

- Determinism: identical inputs ⇒ identical bytes.
- Closure: every artifact the gate reads is named transitively with hashes.
- Negative test: a gate that attempts network I/O or reads outside its pins **MUST** fail.

## 11. Coverage (`pass` profile)

`pass` is optional. It is the only compliance claim.

```
closure(P):
  R := all rules reachable from the violation head
  F := { family(q) | q a predicate in R, q not a builtin }
  return F
```

Discharge for cell `S` requires:

1. **Scope cover** — every family covers `S`.
2. **Family cover** — every scope attests the family.
3. **Grade** — `artifact` or `sealed`; `scan`/`sampled` is refused.
4. **Inventory** — `inventoryFor(subjectClass)` is complete; otherwise `domainNotEnumerable`.
5. **Ownership** — the claim is from the exclusive owner, epoch-valid, unrevoked.
6. **Freshness** — the claim is fresh under receiver policy.
7. **Knowledge** — the feed pin is present and `age ≤ maxAge`.

`cell` is bounded by `maxSubjects`. `fraction = covered / enumerated`. `pass` iff `fraction = 1.0` exact, no current findings, all seven conditions hold. Otherwise `unknown` with codes.

Findings federate freely. A fleet query returns findings + fractional coverage + `unknown(fleetScopeNotBounded)`, never a fleet `pass`.

---

## 12. Federation (`federate` profile)

HTTP+JSON, no custom framing.

| Endpoint | Payload | Response |
|---|---|---|
| `POST /v1/hello` | `{instance, profiles, pins}` | `{accept, profiles, pins}` |
| `POST /v1/claim` | `Claim` (signed) | `{accepted, grade, reasons}` |
| `POST /v1/ask` | `{goal, scope}` | `Verdict` + `Proof` or `REFUSE` |
| `GET /v1/proof/{id}` | — | `Proof` |
| `GET /v1/claim/{id}` | — | `Claim` |

- Claims are signed with ed25519. The Go SDK uses `crypto/ed25519`; the Python checker verifies with `ssh-keygen -Y verify` or a small verifier.
- `peers.json` pins peer public keys and authorized scopes. No TOFU.
- Intake: verify canonical bytes, hash, signature, scope, freshness; grade `proved` if the proof re-checks, else `believed`.
- A gate never reads the network. It reads an exported claim file (`sumo store export`).
- No epochs, revocation, ceremony, gossip, or subscriptions in v1.

---

### 12.1 Wire envelope and performatives

```json
{"v":"sumo-wire/1","id":"msg-...","kind":"HELLO|CLAIM|ASK|TELL|REFUSE",
 "from":"inst:sha256:...","peer":"peer:sha256:...","scope":"host:web-1",
 "hash":"sha256:...","sig":"ed25519:...","body":{ ... }}
```

- `HELLO` exchanges profiles, pins, and scopes; mismatch ⇒ `REFUSE(versionIncompatible|pinMismatch)`.
- `CLAIM` admits facts; `ASK`/`TELL` carry a goal and a proof; `REFUSE` carries a code.
- At-least-once, idempotent by content hash; per-`(instance,scope)` sequence.
- Authorization by `(scope,family)`; redaction downgrades a proof to `believed`.
- Quotas apply before the store; claims are untrusted input.

### 12.2 Identity and trust

- Claims are signed with ed25519. `instanceId`/`peerId` are key hashes.
- `peers.json` pins peer public keys and authorized scopes. No TOFU.
- Mode S has no keys. `federate` requires signed claims.
- `roguePeer` requires positive evidence: invalid signature, unlisted key, or unauthorized scope. Absence of evidence ⇒ `unknown`; a partitioned peer is not rogue.
- Epochs, revocation, and ceremony are `full` profile; v1 trusts pinned keys until rotation.

### 12.3 Intake

```
intake(claim):
  1 canonical bytes + hash        mismatch => REFUSE(hashMismatch)
  2 signature + pinned peer       invalid   => REFUSE(signatureInvalid)
  3 scope/family authorization    denied    => REFUSE(peerUnauthorized)
  4 freshness                     stale     => believed/historical
  5 proof present?                re-check  => proved, else believed
```

Rejection produces evidence, not a belief.

### 12.4 Federated reasoning

- A remote proof is re-checked locally: valid ⇒ `proved`; invalid ⇒ reject; absent ⇒ `believed`.
- Completeness for a foreign scope is at best `believed`; it must be owner-signed and fresh.
- NAF requires a fresh completeness claim; otherwise `unknown`.
- Conflicts retain both claims and yield `conflictUnresolved`.
- No cross-instance iteration; recursion is local over a pinned claim set.
- A partition yields `unknown(scopeUnavailable)`.
- A remote leaf is a claim fact; its grade is `believed` unless its proof re-checks.
- An absence claim `(absent peer scope family factHash snapshot sig)` is usable for NAF only when owner-signed and fresh; it never substitutes for `completeFor`.
- A federated query decomposes by `(scope,family)`, joins locally, and recurses only over pinned claims. No rule iterates across instances.

### 12.5 What v1 does not do

No epochs, revocation, ceremony, gossip, subscriptions, or automatic peer discovery. Those are `full`; until then, a peer list is a file and rotation is manual.

## 13. Control (`control` profile)

Local only.

```
sumo plan GOAL              # repairs
sumo apply PATCH --dry-run  # verify preconditions
sumo apply PATCH            # journal + apply + verify
```

State machine:

```
VERIFY → APPLY → POST_VERIFY → SETTLED
failure: REFUSED | ABORTED | ROLLED_BACK | NEEDS_OPERATOR
```

Rules:

1. `expectedHash` must match the current source; mismatch ⇒ `preconditionDrift`.
2. `patchId` is the idempotency key; re-delivery replays the result.
3. The journal is append-only before the effect.
4. POST_VERIFY re-lifts and re-runs the engine; divergence ⇒ rollback if supported, else `NEEDS_OPERATOR`.
5. No `PROPOSE`/`ACCEPT` in v1; control is local.
6. A platform without rollback declares `unsupported`; the result is `NEEDS_OPERATOR`, never silent success.

---

### 13.1 Bundle

```
Bundle := {id, target, expectedHash, patch, findingRefs, rollback, expiry}
```

`id` is the idempotency key. `expectedHash` is the compare-and-swap precondition.

### 13.2 Repair menu and ranking

- One edit per repair; each repair names the finding it discharges.
- Rank: fewer edits, then policy order, then path.
- A repair that cannot be rendered returns `noEdit(reason)`.
- A repair is `verified` after re-lift + re-run, otherwise `proposed`.

### 13.3 Rollout

A two-version pack window is `full` profile. v1 applies local patches only. A divergent window returns both answers and `packWindowDivergent`; incomparable policies are refused.

### 13.4 Metavisor tick

```
observe → freshness filter → derive → compare(declared, observed) → journal → publish
```

The SDK owns the tick; platforms supply sensors. NixOS declared vs observed is the first instance.

## 14. Conformance

### 14.1 Suites

| Suite | Content |
|---|---|
| `slice` | NixOS fixture → finding + proof + repair; Python checker validates; exit codes |
| `core` | parser, canonical JSON, hashes, stratification, fixpoint, NAF, limits |
| `proof` | DAG validity, tamper, blocked nodes, checker independence |
| `gate` | policies, findings, repairs, ranking |
| `coverage` | closure, seven conditions, bounded cell, fraction |
| `adapter` | NixOS lift/observe/edit; OCI lift; unsupported verbs |
| `federate` | HTTP, signature, scope, intake, refusal |
| `control` | precondition drift, idempotence, rollback, ambiguity |

### 14.2 Vector format

```json
{"id":"core/naf-blocked-001",
 "profile":"explain",
 "claim":{ ... },
 "policy":"policies/no-firewall-allowance.kif",
 "goal":["violation",["sym","com.acme.app"],["sym","NoFirewallAllowance"]],
 "expect":{"status":"unknown","reasons":["observationNotSealed"]}}
```

Rules:

- Every section has at least one vector.
- Every reason code has a positive and a negative vector.
- Every bug fix adds a vector.
- Vectors are hash-pinned.

### 14.3 CI gates

- [ ] `go test ./...` and `go vet ./...`.
- [ ] `./conformance/run --suite slice,core,proof,gate`.
- [ ] The Go engine passes the 27 existing tests.
- [ ] The Go parser matches `lib/kif.nix` on the 5,505-form corpus.
- [ ] T1 semantic parity Go vs Nix on `core`; T2 byte stability twice.
- [ ] Python checker validates Go and Nix proofs; four tamper variants fail.
- [ ] No Go import in `checker/`; no engine import in the checker.
- [ ] Fuzz parser and proof checker; no crash, hang, budget escape, false `clear`.
- [ ] `./demo/run` diff reviewed.
- [ ] `./tools/check-readme.sh`.

---

### 14.4 Threat model

Untrusted KIF/JSON/proof input: depth bombs, cyclic DAGs, quadratic unification, budget escapes, false `clear`. Canonical-only acceptance and hard limits are the defenses.

### 14.5 Quotas

Per-peer quotas apply in `federate`: 1 MiB/s sustained, 8 MiB burst, 100 claims/s, 1 GiB store. Excess ⇒ `quotaExceeded` + `REFUSE`.

### 14.6 Hash agility

SHA-256 is fixed in v1. Agility is deferred; the risk is recorded. A hash break requires a version bump and an N-1 path.

### 14.7 Deterministic simulator

`sim/` is a single-threaded event loop with a logical clock and seeded PRNG: partition, delay, reorder, duplicate, lie, pin mismatch, crash during APPLY. I1 must hold under every explored schedule; answer equivalence, not byte identity, is asserted on the real harness.

### 14.8 Scenes

| Scene | Proves | Mode |
|---|---|---|
| 01 | proof + tamper: checker accepts, four tamper variants refused | S |
| 02 | capability atlas: known/unknown/why | S |
| 03 | breadth: org pages, engine-agnostic | S |
| 04 | crosswalk: explicit nulls | S |
| 05 | gate + relaxation: one-edit repairs | S |
| 06 | two instances, one proof, grades visible | C |
| 07 | three platforms, one policy | F |

### 14.9 Scale probe

Before the Go kernel is built, `bench/probe` measures:

| Workload | Target |
|---|---|
| 10⁵ facts, 10³ subjects | ingest within budget |
| transitive closure, out-degree 3, depth 5 | materialize within memory cap |
| 10³ artifacts × 10⁵ advisories | join within budget |
| 10⁴-node proof | check within budget |
| 10³ subjects × 4 families | discharge within budget |

If a target is missed, shrink the query model before the kernel: scope-bounded closure, indexed joins, smaller cells. Budgets are re-set from measurement.

## 15. Implementation plan

No time estimates. Each milestone ends with a working command.

### M0 — Vertical slice

**Goal.** One NixOS config, one policy, one finding, one proof, one repair, one checker.

**Tasks**

- [ ] M0a: parser + engine + proof + checker on a JSON claim fixture.
- [ ] M0b: NixOS lift + gate + repair.
- [ ] `go.mod`; `cmd/sumo/main.go`; stdlib only.
- [ ] `internal/term`: tagged JSON term encoding; canonical encoder.
- [ ] `internal/kif`: KIF surface parser → `Term`.
- [ ] `internal/engine`: stratification, fixpoint, blocked NAF, goal resolution.
- [ ] `internal/proof`: DAG emission; node ids; proof id.
- [ ] `internal/verdict`: `violation | clear | unknown | unsupported`; findings.
- [ ] `internal/repair`: one-edit templates; ranking.
- [ ] `checker/sumo_check.py`: independent checker; no Go imports.
- [ ] `policies/no-firewall-allowance.kif`.
- [ ] `platforms/nixos/lift.nix` or `lift.sh`: config → `Claim`.
- [ ] `examples/nixos/configuration.nix`.
- [ ] `conformance/run --suite slice`.
- [ ] CLI: `gate`, `ask`, `check`, `explain`, `plan`, `lift`, `status`, `version`.

**Acceptance**

```console
$ sumo gate --config examples/nixos/configuration.nix --policy policies/no-firewall-allowance.kif
violation: NoFirewallAllowance
  ...
exit 1

$ sumo check /tmp/proof.json
valid ✓

$ ./conformance/run --suite slice
```

- [ ] Finding, proof, and repair are emitted.
- [ ] Tampering with a fact fails the checker.
- [ ] Exit codes are `0/1/2/3`.
- [ ] The proof is byte-stable twice.

**Kill.** If the NixOS lift cannot produce a stable claim, start with a hand-written JSON claim fixture; the engine and checker still ship. The adapter is not allowed to block the proof.

---

### M1 — Core hardening

**Goal.** The Go engine is the reference for `core`; the Nix engine is the `lint` conformance port.

**Tasks**

- [ ] Canonical JSON encoder + test vectors shared with Python.
- [ ] Hash vectors for facts, claims, proofs, nodes.
- [ ] Parser fuzz and depth limits.
- [ ] Arity, range restriction, stratifiability, NAF tests.
- [ ] 27 existing tests run against the Go engine.
- [ ] 5,505-form corpus: Go parser output equals `lib/kif.nix` output.
- [ ] Error code registry (small, closed).
- [ ] `sumo lint` via the Nix engine for pure-eval checks.
- [ ] Nix compatibility wrapper maps old statuses to `violation/clear/unknown/unsupported`; where the Nix engine cannot express `clear`, no findings maps to `clear`.
- [ ] `sumo status --json` profiles and pins.

**Acceptance**

```console
$ go test ./...
$ ./conformance/run --suite core
$ ./run-tests.sh
$ ./bin/sumo status --json
```

- [ ] 27 tests pass on both engines.
- [ ] Canonical bytes match across Go and Python.
- [ ] No false `clear` under NAF blocking.
- [ ] Limits return `resourceLimitExceeded`.

---

### M2 — Proofs and checker

**Goal.** Any valid proof is accepted; tamper is refused; checker independence is enforced.

**Tasks**

- [ ] Proof DAG schema + validator.
- [ ] Python checker: own canonicalizer, hash, rule application, budgets.
- [ ] Tamper suite: changed fact, swapped premise, added node, removed blocked node, wrong rule, wrong binding.
- [ ] `sumo check`.
- [ ] `sumo explain` human tree.
- [ ] T1 parity Go vs Nix; T2 byte stability.
- [ ] Import test: checker has zero Go/engine imports.
- [ ] Fuzz proof DAG.

**Acceptance**

```console
$ ./conformance/run --suite proof
$ sumo check /tmp/proof.json
$ sumo check /tmp/tampered.json   # must fail
```

- [ ] Both engines’ proofs validate.
- [ ] All tamper variants fail with codes.
- [ ] Checker runs with Python stdlib only.
- [ ] A cyclic DAG fails with `cycleDetected`.

---

### M3 — Gate and repairs

**Goal.** `sumo gate` is the product command on a real NixOS config; repairs are ranked and verified.

**Tasks**

- [ ] `platforms/nixos/lift`: config → claim with option-path provenance.
- [ ] `platforms/nixos/observe`: systemd/proc/ss; `scan` grade.
- [ ] `platforms/nixos/edit`: single-option patch; patch file in v1.
- [ ] `sumo gate` exit codes and JSON.
- [ ] `sumo plan` ranking; `noEdit(reason)`.
- [ ] Re-lift + re-run verification for a repair.
- [ ] Scenes 01–05 as `demo/` scripts; byte-stable transcripts.
- [ ] README slice and limits.

**Acceptance**

```console
$ sumo gate --config examples/nixos/configuration.nix --policy policies/no-firewall-allowance.kif
$ sumo plan '(violation com.acme.app NoFirewallAllowance)'
$ ./demo/run
```

- [ ] A real config produces a finding and a verified repair.
- [ ] Drift (`systemctl stop`) produces a finding, not a `pass`.
- [ ] `demo/run` diff is reviewed and stable.
- [ ] A gate attempting network I/O fails its negative test.

---

### M4 — Coverage and `pass`

**Goal.** `pass` is possible only inside a bounded, sealed, fully covered cell.

**Tasks**

- [ ] `closure(P)` over the full rule graph.
- [ ] Seven discharge conditions.
- [ ] `inventoryFor` and `maxSubjects`.
- [ ] Fraction and `fractionKind`.
- [ ] `sumo ask --profile pass --cell C`.
- [ ] Fleet query returns findings + fraction + `unknown(fleetScopeNotBounded)`.
- [ ] Vectors for every condition positive and negative.
- [ ] `pass` constructor rejects missing cell/coverage.

**Acceptance**

```console
$ sumo ask '(violation ?x NoCriticalRunningCVE)' --profile pass --cell cell:prod-eu
$ ./conformance/run --suite coverage
```

- [ ] No `pass` outside a bounded cell.
- [ ] A missing family names the family and the code.
- [ ] `scan`/`sampled` cannot discharge `completeFor`.
- [ ] Fractional coverage is reported for fleet queries.

**Kill.** If closure/discharge is not tractable within the probe budget, keep findings-only permanently; `pass` is not required for the product.

---

### M5 — Store and dashboard

**Goal.** Durable local evidence; a TUI that reads JSON.

**Tasks**

- [ ] `.sumo/objects` + `index.jsonl` + `refs.json`.
- [ ] `sumo store add|list|show|export`.
- [ ] Snapshot = array of ids; no custom manifest.
- [ ] TUI reads `sumo status --json` and `sumo ask --json`.
- [ ] Retention horizon (optional).
- [ ] Export file for a gate; pin-only negative test.

**Acceptance**

```console
$ sumo store add /tmp/proof.json
$ sumo store export --scope host:web-1 > /tmp/export.json
$ sumo status --json
$ ./demo/tui/sumo-tui --dump
```

- [ ] Store is append-only and deduped by id.
- [ ] Export is deterministic.
- [ ] A gate reads only the export.

---

### M6 — Second adapter

**Goal.** The adapter contract is proven by a second platform.

**Tasks**

- [ ] OCI lift: image config, labels, SBOM, tags.
- [ ] OCI `edit`: digest/tag patch (proposed).
- [ ] `sumo lift oci`.
- [ ] CVE policy over OCI facts.
- [ ] Hand-written LOC report.
- [ ] Adapter kit: L0/L1; unsupported verbs with codes.

**Acceptance**

```console
$ sumo lift oci ./fixtures/image.json
$ sumo gate --facts /tmp/oci.claim.json --policy policies/no-critical-running-cve.kif
$ ./conformance/run --suite adapter
```

- [ ] The second adapter needs no engine change.
- [ ] Hand-written LOC is bounded and reported.
- [ ] An unsupported verb returns a code.

**Kill.** If the second adapter needs engine changes, the adapter contract is wrong; redesign before adding a third.

---

### M7 — Federation

**Goal.** Two instances exchange a signed claim and a proof over HTTP; a gate reads only the export.

**Tasks**

- [ ] `POST /v1/hello`, `/v1/claim`, `/v1/ask`, `GET /v1/proof/{id}`.
- [ ] ed25519 signing in Go; verification in Python.
- [ ] `peers.json` trust root.
- [ ] Intake and belief grade.
- [ ] `sumo wire serve|send`.
- [ ] Scene 06 on the container harness.
- [ ] Tamper, rogue peer, partition, pin mismatch.

**Acceptance**

```console
$ ./container/run.sh wire-scene06
$ sumo wire send /tmp/claim.json --to http://localhost:8080
```

- [ ] A signed claim is admitted at `believed`; a re-checked proof is `proved`.
- [ ] A tampered claim is refused with a code.
- [ ] A partition yields `unknown(scopeUnavailable)`.
- [ ] The gate never reads the network.

---

### M8 — Control

**Goal.** A local apply with a journal, precondition hash, and rollback.

**Tasks**

- [ ] `sumo apply PATCH --dry-run`.
- [ ] Journal: `VERIFY → APPLY → POST_VERIFY → SETTLED`.
- [ ] Precondition hash (`preconditionDrift`).
- [ ] Idempotency by patch id.
- [ ] Post-verify; rollback or `NEEDS_OPERATOR`.
- [ ] NixOS rebuild primitive.
- [ ] Crash injection at every state.

**Acceptance**

```console
$ sumo apply /tmp/patch.json --dry-run
$ sumo apply /tmp/patch.json
$ ./conformance/run --suite control
```

- [ ] CAS mismatch refuses.
- [ ] Re-delivery does not double-apply.
- [ ] A crash at APPLY resolves by re-lift; ambiguity => `NEEDS_OPERATOR`.
- [ ] Post-verify divergence rolls back or names the exact prior source.

---

### M9 — Reach

**Goal.** Add adapters and profiles only when demanded.

**Tasks**

- [ ] Graal adapter (L1/L2) via a `Feature`; no Java engine.
- [ ] k8s adapter (L1/L2); watch with `sealed`.
- [ ] Linux L1; CI guard.
- [ ] Maven L0; Terraform L0.
- [ ] `full` profile: congruence, intervals, soft rules, `<=>`, `forall`, `exists`.
- [ ] Third engine only by conformance.
- [ ] WASM/embedding forms only if demanded.

**Acceptance**

```console
$ ./conformance/run --suite all
$ ./conformance/run --suite negative --network
```

- [ ] Each adapter passes its level.
- [ ] No kernel internals reached from platform code.
- [ ] `full` profile passes on the common corpus.
- [ ] A gate attempting network I/O fails.

---

## 16. Build, distribution, and metrics

### 16.1 One pin authority

`corpus/pins.json` is the single source for corpus, policy, and feed hashes. CI asserts generated lockfiles equal committed.

### 16.2 Build matrix

Linux x64/aarch64; macOS aarch64 for the CLI/checker. No Java/Graal requirement.

### 16.3 Licensing

LGPL-2.1. No statically linked native-image distribution in v1, so relinking obligations do not arise. Revisit before distributing a native embedding.

### 16.4 Metrics

Hand-written LOC per adapter, adapter LOC per level, `unknown` rate by code, coverage fraction, proof size, engine latency. Reported; not a gate except LOC per adapter.

### 16.5 Product acceptance

W1: “Why is this service non-compliant, and what single change fixes it?” on a real NixOS config. Correctness: proof re-checks. Minimality: one edit. Honesty: `clear` is not `pass`; every gap has a code.

### 16.6 Reference repository

```
spec/ corpus/ lib/ cmd/ internal/ checker/ platforms/ policies/
conformance/ examples/ demo/ tests/ tools/ container/ sim/
```

`internal/` is Go; `lib/` is the Nix lint engine; `checker/` is Python; `platforms/` uses only the public claim schema.

## 17. Requirements traceability

Forty-eight requirements, not 114. Each has a milestone and a usable form.

| Requirement | Milestone | Usable form |
|---|---|---|
| **R-01** canonical JSON bytes | M1 | `sumo fmt`, vectors |
| **R-02** KIF surface parser | M0 | `sumo lift`, `sumo ask` |
| **R-03** fact/claim/proof/node hashes | M1 | `sumo check` |
| **R-04** FactMeta with provenance | M0 | `sumo explain` |
| **R-05** Claim envelope | M0 | `sumo lift`, `sumo store` |
| **R-06** Proof DAG | M0 | `sumo ask`, `sumo explain` |
| **R-07** Verdict statuses `violation/clear/unknown/pass/unsupported` | M0 | CLI exit codes |
| **R-08** Grammar and well-formedness | M1 | parser rejection |
| **R-09** Builtins | M1 | `lib.engine`, vectors |
| **R-10** Stratification | M0 | `unstratifiable` |
| **R-11** Fixpoint `(M, B)` | M0 | `sumo ask` |
| **R-12** Blocked-aware NAF | M0 | `sumo explain`, `unknown` |
| **R-13** Goal resolution | M0 | `Verdict` |
| **R-14** Limits and budgets | M1 | `resourceLimitExceeded` |
| **R-15** Any valid proof, no canonical selection | M2 | `sumo check` |
| **R-16** Independent Python checker | M2 | `checker/sumo_check.py` |
| **R-17** Tamper refusal | M2 | `conformance --suite proof` |
| **R-18** T1 parity Go vs Nix | M2 | CI |
| **R-19** T2 byte stability | M2 | CI twice |
| **R-20** Policy object and subject | M0 | `sumo gate` |
| **R-21** Findings are monotone | M0 | `sumo ask` |
| **R-22** One-edit repairs and ranking | M3 | `sumo plan` |
| **R-23** NixOS lift | M3 | `sumo lift nixos` |
| **R-24** NixOS observe and drift | M3 | `sumo gate` |
| **R-25** NixOS edit | M3 | patch file |
| **R-26** File store + JSONL index | M5 | `sumo store` |
| **R-27** Export and pin-only gate | M5 | `sumo store export` |
| **R-28** TUI reads `--json` | M5 | `sumo-tui --dump` |
| **R-29** Adapter contract five verbs | M6 | `describe` |
| **R-30** OCI adapter | M6 | `sumo lift oci` |
| **R-31** Coverage closure | M4 | `sumo policy show` |
| **R-32** Seven discharge conditions | M4 | `CoverageReport` |
| **R-33** Bounded cell and `pass` | M4 | `sumo ask --profile pass` |
| **R-34** Fractional fleet coverage | M4 | fleet answer |
| **R-35** HTTP+JSON wire | M7 | `sumo wire` |
| **R-36** ed25519 claims and `peers.json` | M7 | `sumo wire send` |
| **R-37** Local apply + journal + rollback | M8 | `sumo apply` |
| **R-38** No distributed fixpoint or fleet pass | all | `unknown` |
| **R-39** Refuse undeclared profiles | all | `unsupported(profileNotImplemented)` |
| **R-40** README, demo, conformance gates | M0–M9 | `./run-tests.sh` |
| **R-41** sensor grades, windows, and freshness bands | M0 | model/vectors |
| **R-42** modes S/C/F/X and plane ownership | M0 | `status --json` |
| **R-43** packs, relaxation, and feeds | M1 | policy/feed suites |
| **R-44** engines, doors, and domain catalog | M1/M6 | `conformance --suite adapter` |
| **R-45** edit/lens laws and export pin-only | M3 | `conformance --suite lens` |
| **R-46** trust, intake, and federated reasoning | M7 | `conformance --suite federate` |
| **R-47** control bundle, rollout, and simulator | M8 | `conformance --suite control` |
| **R-48** honest limits and verification matrix | v1 | §20–§22 review |

---

## 18. Risks and kill criteria

| Risk | Signal | Response |
|---|---|---|
| The Go port diverges from Nix | 27 tests fail or T1 parity fails | Keep the Nix engine; ship `lint`/`explain` only until parity. |
| The NixOS lift is brittle | lift output changes across runs | Start with a JSON claim fixture; fix the adapter before `gate`. |
| NAF is too hard | blocked cases return `clear` | Reduce the rule language to positive Horn + builtins; NAF becomes `unknown`. |
| Coverage is intractable | probe misses budget; closure explodes | Ship findings-only permanently; drop `pass`. |
| The second adapter needs engine changes | OCI case requires new semantics | The adapter contract is wrong; redesign before a third. |
| The proof checker is not independent | it imports Go or engine code | Shrink the proof format; independence is the trust anchor. |
| Canonical JSON diverges | Go/Python bytes differ | Shared vectors; restrict to integers, ASCII keys, minimal escapes. |
| The wire has no adopter | no cross-owner policy | Skip M7; Mode S is the product. |
| Apply is ambiguous | crash at APPLY | Re-lift and compare; ambiguity => `NEEDS_OPERATOR`, never success. |
| The Java/Graal path returns | native-image licensing or port cost | It is an adapter, not an engine; refuse if it needs a second engine. |

**Global kill:** if the vertical slice cannot produce a finding, a proof, and a repair on a real NixOS config, the certificate thesis is wrong; stop and keep the current `sumonix` loop.

---

## 19. Migration from TODO7/TODO8

1. **TODO7/TODO8 become historical.** Add a note at the top of each pointing to TODO9.
2. **Keep the Nix engine.** Do not extend it. It becomes the `lint` implementation and a conformance port.
3. **Keep the 27 tests and corpus.** They are the acceptance seed for the Go engine.
4. **Keep `demo/`, TUI, container.** Update commands to the new CLI.
5. **Keep `proof-check.nix` as a legacy comparator.** The normative checker is Python.
6. **Add the Go engine beside the Nix engine.** No big-bang move; `bin/sumo` selects the engine by profile.
7. **Move corpus paths to `corpus/` only when the new engine is stable.**
8. **Delete a shim only when no import remains and the conformance suite passes.**

### 19.1 Compatibility surfaces

| Surface | Promise |
|---|---|
| `bin/sumo` | Stable verbs; new verbs additive; `--json` stable. |
| `datalog.nix`, `reasoner/*` | Kept as the Nix `lint` engine; no new features. |
| `lib/kif.nix` | Parser oracle; deprecated for new code. |
| `proof-check.nix` | Legacy comparator; not normative. |
| `demo/run` | Byte-stable or diff reviewed. |
| README | Generated; never hand-edited. |

---

## 20. Honest limits

- `clear` is not `pass`; most gates will be `clear` or a finding, not a compliance claim.
- Compliance is expensive and rare: bounded cells, sealed sensors, fresh feeds.
- Plain-Linux absence is unobtainable with `ss`; findings work, `pass` does not.
- Knowledge is relative to a pin and an age; absolute claims are non-conformant.
- Rollback is not universal; unsupported platforms return `NEEDS_OPERATOR`.
- Crosswalks are lossy; unmapped concepts return `null`.
- The Nix engine remains a pre-gate, not the reference engine.
- The Go port may diverge; the 27 tests and corpus are the gate.
- Coverage may be intractable; findings-only is the fallback.
- Federation is deployable only where a trust root is acceptable.

## 21. Completeness matrix

Every TODO8 requirement group has a destination. Every `REQ-*` in TODO8 §23 belongs to exactly one group below; the group destination is the requirement destination.

Deliberate changes, named by TODO8 id: `REQ-CAN-01` (canonical KIF → canonical JSON), `REQ-CERT-02` (canonical proof selection → any valid proof), `REQ-ABI-01` (seven verbs → five), `REQ-MOD-03` (claim/belief/proof/answer/verdict → claim/proof/verdict), `REQ-CHK-04` (T3 → not required), `REQ-ENG-01` (Java reference → Go reference + Nix lint). “v1” means implemented in M0–M3; “deferred” means specified here and implemented in the named milestone/profile.

| TODO8 group | TODO9 section | Status | Test |
|---|---|---|---|
| MOD facts/meta/claims | 2.2–2.6 | v1 | model vectors |
| MODE modes | 1.5 | v1 | CLI mode tests |
| INV invariants | 0.5 | v1 | invariant suite |
| PLANE ownership | 0.6 | v1 | import test |
| CAN canonical bytes | 3.1–3.4 | v1 | hash vectors |
| KIF grammar | 4.1–4.4 | v1 | parser suite |
| EVAL core | 5.1–5.4 | v1 | core suite |
| EVAL full | 5.5, 4.4 | deferred `full` | TODO8 §10 |
| ENG engines | 10.4 | v1 | T1/T2 |
| POL policies | 7.1, 7.4, 7.5 | v1 | policy suite |
| FEED feeds | 7.6 | v1 | feed suite |
| VER verdicts | 2.7, 2.8 | v1 | verdict suite |
| FRESH freshness | 2.6 | v1 | freshness vectors |
| COV coverage | 11 | M4 | coverage suite |
| CERT proofs | 6 | v1 proof DAG; canonical selection deliberately removed | proof suite |
| CHK checker | 6.2–6.3 | v1 | proof suite |
| STORE store | 8 | M5 | store suite |
| ABI adapter | 10.1–10.8 | v1 five verbs; `gate`/`export` removed | adapter suite |
| DOM domains | 10.6 | v1 NixOS/OCI; rest deferred | adapter suite |
| LENS edit laws | 10.7 | v1 edit; codegen deferred | lens suite |
| WIRE HTTP | 12 | M7 minimal; full wire deferred | federate suite |
| TRUST identity | 12.2 | M7 minimal; epochs/ceremony deferred | trust suite |
| FED reasoning | 12.3–12.4 | M7 basic; full recursion/conflicts deferred | federation suite |
| CTL control | 13 | M8 local; rollout/propose deferred | control suite |
| SEC limits | 14.4–14.6 | v1/M8 | security suite |
| CONF conformance | 14 | v1 | conformance |
| SIM simulator | 14.7 | M8 | simulator |
| BUILD distribution | 16 | v1 | CI |
| SCENE 01–07 | 14.8 | M3/M7 | demo |
| OPS dashboard | 8, M5 | v1 | TUI |
| LIMIT honest limits | 20 | v1 | review |

## 22. Verification checklist

Verification method: compare TODO9 against the 114 TODO8 requirements (30 groups), check every group for a destination, inspect the public surface for missing fields, and check current repo constraints (Go, Nix, Python).

### 22.1 Gaps found and fixed

| Gap | Fix |
|---|---|
| Sensor grade and window were named but absent from `FactMeta` | Added `grade` and `window` to §2.2 and §2.6. |
| `clear` could be returned for a blocked negative premise | §5.3 now resolves blocked ⇒ `unknown`, refuted ⇒ `clear`. |
| No packs, relaxation, or feeds | §7.4–§7.6. |
| No engines, doors, domains, lens laws, or export pin-only | §10.4–§10.8. |
| No wire envelope, negotiation, or ordering | §12.1. |
| No identity, intake, or federated reasoning | §12.2–§12.4. |
| No bundle, repair menu, rollout, or metavisor tick | §13.1–§13.4. |
| No threat model, quotas, simulator, or scenes | §14.4–§14.8. |
| No scale probe | §14.9. |
| No pin authority, build matrix, licensing, metrics, or repo | §16.1–§16.6. |
| `Verdict` lacked `cell` and `relativeTo` | Added to §2.3. |
| Checker CLI could not resolve claims/policies | Added `--store`, `--claim`, `--policy` to §9. |
| Proof example used `blocked` for a successful NAF | Replaced with a `naf` node; `blocked` remains for missing completeness. |
| No group-level completeness proof | §21 maps all 31 TODO8 groups; §17 has 48 requirements. |

### 22.2 Checklist

| Check | Status | Evidence |
|---|---|---|
| **Architecture: no cycles** | pass | `internal/` does not import `platforms/`; `checker/` does not import `internal/`; `lib/` is the Nix lint engine only. |
| **Architecture: one canonical format** | pass | JSON is normative; KIF is parsed to JSON; one hash function. |
| **API: three public objects** | pass | `Claim`, `Proof`, `Verdict`; belief is internal. |
| **API: profiles** | pass | `lint`, `explain`, `gate`, `pass`, `federate`, `control`; undeclared => `unsupported`. |
| **API: adapter contract** | pass | `describe`, `lift`, `observe`, `edit`, `rebuild`; five verbs, no platform reasoning. |
| **API: CLI** | pass | `ask`, `check`, `explain`, `plan`, `gate`, `lift`, `store`, `status`, `version`; stable exit codes. |
| **API: JSON schema** | pass | `Claim`, `Proof`, `Verdict` carry `v`; facts are embedded and hashed. |
| **Viability: Go engine** | conditional | Stdlib only; must pass the 27 tests and the corpus oracle in M1. |
| **Viability: NixOS lift** | conditional | `nix eval --json` must produce a stable claim; fallback is a JSON fixture in M0. |
| **Viability: Python checker** | pass | Mode S uses stdlib only; federation verifier uses `ssh-keygen` or a small pure verifier. Independent of Go; four tamper variants in M2. |
| **Viability: vertical slice** | pass | M0 acceptance commands are concrete. |
| **Viability: coverage** | conditional | M4 may kill `pass`; findings-only is the fallback. |
| **Completeness** | pass | §21 maps every TODO8 group; no orphan. |
| **Elegance: public nouns** | pass | Three nouns; no belief/answer/certificate public API. |
| **Elegance: duplicate config paths** | pass | One `pins.json`, one canonical format, one store. |
| **Elegance: no over-modeling** | conditional | `federate` and `control` are profiles; they must not add public nouns. |

### 22.3 Verdict

**Verification verdict:** the plan is complete at the group level, viable with named conditions, and coherent. Architecture: one canonical format, three public nouns, a separate checker, and no engine/platform cycle. Flexibility: profiles (`lint`, `explain`, `gate`, `pass`, `federate`, `control`) and a five-verb adapter contract. Elegance: no duplicated config paths, no public belief/answer/certificate objects, and one CLI.

Viability is conditional on three evidence gates: M0 NixOS lift, M1 Go/Nix parity, and M4 coverage. Each has a fallback: JSON claim fixture, keep `lint`/`explain` only, and findings-only. This verifies the plan, not the implementation.

## Appendix A — Full slice example

**Configuration**

```nix
{ ... }:
{
  services.acme = {
    enable = true;
    port = 5432;
  };
  networking.firewall.allowedTCPPorts = [ ];
}
```

**Policy**

```lisp
(policy NoFirewallAllowance
  (subject "com.acme.app")
  (violation
    (=> (and (needsPort ?app ?port ?host)
             (not (firewallAllows ?host ?port)))
        (violation ?app NoFirewallAllowance)))
  (repair
    (setOption ?host "networking.firewall.allowedTCPPorts" ?port)))
```

**Claim** (abridged)

```json
{"v":"sumo-claim/1",
 "id":"sha256:...",
 "scope":"host:web-1",
 "facts":[
   {"pred":"needsPort",
    "args":[["sym","com.acme.app"],["num",5432],["sym","host:web-1"]],
    "meta":{"source":"declared","lens":"nixos",
            "provenance":"services.acme.port","scope":"host:web-1",
            "family":"declaredService","grade":"artifact","window":null,
            "observedAt":0,"ttl":0,"contentHash":"sha256:..."}},
   {"pred":"firewallAllows",
    "args":[["sym","host:web-1"],["num",80]],
    "meta":{"source":"declared","lens":"nixos",
            "provenance":"networking.firewall.allowedTCPPorts","scope":"host:web-1",
            "family":"declaredFirewall","grade":"artifact","window":null,
            "observedAt":0,"ttl":0,"contentHash":"sha256:..."}}
 ],
 "source":{"lens":"nixos","artifact":"sha256:..."},
 "completeFor":["needsPort","firewallAllows"],
 "issuedAt":0,"ttl":0,"sig":null}
```

**Proof** (abridged)

```json
{"v":"sumo-proof/1",
 "id":"sha256:...",
 "goal":{"pred":"violation",
         "args":[["sym","com.acme.app"],["sym","NoFirewallAllowance"]]},
 "status":"violation",
 "context":{"profile":"gate","claims":["sha256:..."],"pins":{"policy":"sha256:..."}},
 "nodes":[
   {"id":"sha256:...","kind":"axiom",
    "fact":{"pred":"needsPort","args":[ ... ]}},
   {"id":"sha256:...","kind":"naf",
    "atom":{"pred":"firewallAllows","args":[["sym","host:web-1"],["num",5432]]},
    "family":"firewallAllows","complete":true},
   {"id":"sha256:...","kind":"rule","rule":"policy#2",
    "fact":{"pred":"violation", ...},
    "premises":["sha256:...","sha256:..."],
    "bindings":{"app":["sym","com.acme.app"],"port":["num",5432]}}
 ],
 "root":"sha256:..."}
```

**Verdict**

```json
{"v":"sumo-verdict/1",
 "goal":{"pred":"violation", ...},
 "status":"violation",
 "findings":[{"policy":"NoFirewallAllowance",
              "subject":["sym","com.acme.app"],
              "fact":{"pred":"violation", ...},
              "status":"current"}],
 "coverage":null,
 "support":{"grade":"proved","leaf":"sha256:..."},
 "reasons":[],
 "proof":"sha256:...",
 "repairs":[
   {"id":"sha256:...","kind":"setOption","target":"host:web-1",
    "path":"networking.firewall.allowedTCPPorts","value":["num",5432],
    "edits":1,"discharges":["sha256:..."]}
 ]}
```

---

## Appendix B — Glossary

| Term | Meaning |
|---|---|
| **claim** | A set of facts with provenance about one source; signed in `federate`. |
| **proof** | A derivation DAG that establishes a goal. Any valid DAG is accepted. |
| **verdict** | The public result: status, findings, coverage, support, reasons, proof, repairs. |
| **clear** | No finding under the stated evidence. Not a compliance pass. |
| **pass** | No finding plus bounded cell and exact coverage. `pass` profile only. |
| **unknown** | A premise is missing, blocked, stale, or refused. |
| **finding** | A derived violation. Monotone. |
| **repair** | One lens edit that discharges a finding. |
| **belief** | Internal store record: fact + grade + basis + freshness. Not public. |
| **profile** | `lint`, `explain`, `gate`, `pass`, `federate`, `control`. |
| **T1** | Semantic parity across engines. |
| **T2** | Within-engine byte stability. |
| **T3** | Cross-engine byte identity; not required. |

---

## Appendix C — One line

**Findings first. One canonical format. Any valid proof. A separate checker. A small binary that explains a gate and offers one repair — then coverage, federation, and control as profiles, never as prerequisites.**
