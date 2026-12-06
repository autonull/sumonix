# TODO7 — SUMO Fabric implementation plan

> **Historical plan.** `TODO9.md` is the fresh specification and plan. This document implements `TODO8.spec.md` and remains as the detailed reference for coverage, federation, control, and trust. Requirement IDs are in `TODO8.spec.md` §23.
> **Inputs.** `docs/sumos/*.md` (history), and the current `sumonix` codebase.
>
> **Output.** A milestone-gated, no-time-estimate plan that turns the specification into one usable system. Every milestone ends with a command that works and a test that proves it.
>
> **Normative spec moves to `spec/`.** `docs/sumos/*.md` becomes history. The two supersets are merged, not copied: the union supplies the semantics; the intersect supplies the vocabulary, grades, modes, and parity tiers. `TODO8.spec.md` is the merged source; the `spec/` tree is its chapter split.

---

## 0. What we are building

One sentence:

> **A claim is what a peer says; a belief is what you hold, graded and defeasible; a proof is what anyone can re-run; and an answer is a proof-carrying verdict relative to a stated context.**

The product has three legitimate shapes, in this order:

| Mode | Shape | Wire | Why it ships |
|---|---|---|---|
| **S** | One instance, one or more platforms, one owner | none | The default product: explainable gates, drift, repair, audit. Complete and useful alone. |
| **C** | Two or more instances, one owner, one host/cluster | host-local | Provenance separation and independently gated actuation. |
| **F** | Multiple owners, one organization | required | Policies no single instance can state. Requires `peers.kif` governance. |
| **X** | Cross-organization | — | Out of scope. The governance does not exist; say so rather than imply it. |

**Design rule for this plan:** every milestone must be usable in Mode S before it depends on the wire. Federation is never a prerequisite for value.

### 0.1 Definition of done

The project is done when all of the following are true:

- [ ] `sumo gate` blocks a real NixOS configuration with a finding and a certificate, offline.
- [ ] A separate checker with its own KIF reader re-checks that certificate in both directions.
- [ ] A `pass` is impossible outside a bounded cell with discharged coverage.
- [ ] A stale feed, a missing scope claim, or a partition yields `unknown` with a code, never `pass`.
- [ ] `sumo explain` prints the proof tree and the weakest leaf.
- [ ] `sumo plan` produces ranked single-edit bundles, each verified by its owner.
- [ ] Mode C works between two instances on one host; tamper and rogue peers are refused with reasons.
- [ ] Mode F answers one policy across three scopes with one certificate and fractional coverage.
- [ ] `./run-tests.sh`, `./conformance/run --suite all`, and `./demo/run` are green and byte-stable.
- [ ] Every spec section in §13 has a milestone and a test vector.

### 0.2 Engineering rules

1. **Reuse before rewrite.** The Nix engine, the 27 tests, the demo, the TUI, the container harness, and the policy/repair modules are the seed. Move them behind stable APIs; do not reimplement them.
2. **Pure core, effectful edges.** `lib/` is pure Nix: no network, no clock, no writes, no subprocesses. I/O lives in `cli/`, `sdk/`, `platforms/`, and `wire/`.
3. **One canonical byte form.** KIF and JSON each have exactly one printer. All hashes are defined over those bytes. Non-canonical input is rejected, never normalized.
4. **Independence is a test, not a slogan.** The checker imports nothing from `lib/engine` and has its own reader. A shared parser is a failed trust anchor.
5. **Every rejection has a code.** `unknown`, `null`, `unsupported`, and `REFUSE` are first-class and machine-readable.
6. **No distributed fixpoint, no global clock, no fleet-wide `pass`.** These are semantic constraints, not maturity gates.
7. **Interpret before you generate.** Lens bindings are data first; code generation is extracted only after the interpreter passes the laws.
8. **No big-bang directory move.** Add the target tree, keep shims at old paths, migrate tests, then delete shims in a dedicated change.

---

## 1. Decisions that revise `docs/sumos`

These are deliberate changes. Each one makes the system smaller, more honest, or more implementable. The canonical text lands in `spec/`; the old drafts stay as history.

| # | Decision | Why it is better |
|---|---|---|
| **D1** | Canonical vocabulary: **claim / belief / proof / answer / verdict**. Drop overloaded “attestation”. Grades are `proved \| believed \| assumed`. | The drafts used one word for a speech act, a receiver state, a leaf form, and a trust class. Two nouns with separate jobs remove five ambiguities at once. |
| **D2** | Merge `union1234` and `intersect1234` into one normative spec. Do not keep two “complete” specs. | Two supersets that disagree on vocabulary are a conformance bug waiting to happen. One spec, one glossary, one version. |
| **D3** | **Version the core; do not freeze it.** Freeze only the conformance vector set per core version. | A frozen upper domain either becomes too thin or is violated silently. Versioning plus deprecation windows is honest and testable. |
| **D4** | The first independent checker is **Python**, not Java. Java/native is the second production engine, built later. | Checker independence, not language, is the invariant. Python with a hand-written KIF reader is cheap, auditable, and adds no build dependency. Java arrives when embedding or Graal needs it. |
| **D5** | Codegen starts as a **lens interpreter**, then extracts generated code. | A generator designed from two samples is fragile. An interpreter makes bindings data, testable immediately; generation is a later optimization. |
| **D6** | The wire is **optional from day one**. Mode S is the product; Mode C is the first wire. | The certificate is the valuable core. Federation is an optional module justified only by cross-owner policies. |
| **D7** | `compliance = pass` is constructively impossible without a bounded `cell` and exact coverage. | Enforce R1/R2 in the `Answer` constructor, not in documentation. Fleet-scale `pass` becomes a type/API error. |
| **D8** | Coverage closure is computed over **all families** in the rule dependency graph, not only negated families. | The union’s correction is sound. “Negative families only” is unsound; keep the closure. |
| **D9** | Identity is `instanceId = sha256(instancePublicKey)`; platform, toolchain, and pins are **attested HELLO attributes**, not identity inputs. | Binding platform and pins into identity makes every patch a fleet-wide trust ceremony. Rotate keys without re-identifying the instance. |
| **D10** | `store/` is a **filesystem content-addressed store + manifest index**, not a database. | Append-only files, atomic rename, and `flock` are enough. A DB adds deployment and transaction complexity with no semantic gain. |
| **D11** | `apply` is **SDK-owned**; platforms expose only `rebuild` (the native actuation primitive) and a prior-state handle. | The drafts sometimes let `apply` drift into the platform. Keeping it in the SDK makes the state machine, journal, CAS, and rollback uniform. |
| **D12** | **T1 semantic parity + T2 within-engine byte stability are normative.** T3 cross-engine byte identity is a declared capability per engine pair. | T3 is the most likely schedule hazard; T1+T2 already give trust. T3 is enabled only when both engines implement canonical proof selection. |
| **D13** | Proof selection is **first derivation under fixed rule/round/tuple order**, not minimal-proof search. | Datalog’s least fixpoint is unique; proofs are not. A fixed selection rule makes byte identity achievable without exponential search. |
| **D14** | Lens laws are **semantic round-trip**, **canonical KIF round-trip**, and **edit locality**. Byte-identical re-rendering of arbitrary artifacts is not a law. | Comments, anchors, defaults, and server-side mutation break byte identity. Lossless CST rewriting delivers the real requirement. |
| **D15** | One pin authority: `corpus/pins.json` generates `flake.lock` entries, Gradle verification metadata, and conformance pins. CI asserts generated equals committed. | “Pinned” must mean one hash, not four copies that drift. |
| **D16** | In Nix, KIF terms stay **lists** at runtime; typed views are accessors. Java/Python use sealed ADTs. The contract is canonical bytes, not in-memory shape. | A full typed rewrite would churn the engine for no semantic gain. Boundary types plus byte vectors keep Nix fast and cross-language honest. |
| **D17** | Feed-dependent claims are always **relativized** (`relativeTo` + age). Absolute “no known CVE” phrasing is non-conformant. | A pinned feed cannot attest the current world. Relativization is the only honest claim. |
| **D18** | `export(scope, asOf)` is the **only** remote input a gate may read. A gate that performs network I/O fails its own negative test. | Pure Nix eval and closed-world native images cannot do network I/O. The wire feeds the store; the store feeds the gate. |
| **D19** | Split the current `proof-check.nix` role: keep it as a legacy comparator; make `checker/` the normative independent checker. | Today the checker imports `kif.nix`. That is shared code. The new checker must own its reader. |
| **D20** | `well-founded semantics` stays removed; soft rules are **preferences only** and never enter `M`. | Two truth semantics for one language is a bug factory. Preferences belong to ranking and relaxation. |

### 1.1 What is adopted from each draft

| Source | Kept |
|---|---|
| `union1234` | KIF/1 grammar, evaluation semantics, blocked-aware NAF, intervals, coverage closure, bounded cells, certificate/context, checker algorithm, control state machine, rollout window, limits |
| `intersect1234` | claim/belief/proof split, grades, belief intake, deployment modes S/C/F/X, versioned core, parity tiers T1–T3, lens laws, risk-ordered milestones |
| `sumo_os1/2` | the platform SPI, the boundary rule, hub-and-spoke crosswalks |
| `sumo_os3` | adapter ABI, FactStore, transport tiers, wire security framing |
| `sumo_os4` | “one function, many doors”, metavisor functor, conservative extensions, dogfooding |

### 1.2 Canonical glossary

| Term | Owner | Meaning |
|---|---|---|
| **fact** | anyone | A ground relational atom `(r t₁ … tₙ)` plus mandatory `FactMeta`. |
| **claim** | sender | A signed statement about a scope the sender owns: facts + metadata + optional certificate. |
| **belief** | receiver | A fact the receiver holds after intake, with `sourceClass`, `grade`, `basis`, and freshness. Defeasible by expiry, conflict, or supersession. |
| **proof / certificate** | anyone | A re-runnable object establishing a conclusion from stated premises and pins. |
| **answer** | query/gate | `{ findings, coverage, compliance, cell, relativeTo, support, reasons, certRef }`. |
| **verdict** | local | `pass \| violation \| drift \| conflict \| unknown \| unsupported` — a local object, never a trusted wire message. |
| **grade** | receiver | `proved \| believed \| assumed`. The receiver assigns it; `sourceClass` never changes. |
| **sourceClass** | producer | `declared \| observed \| fixture \| derived`; immutable across transport and derivation. |
| **scope** | owner | `kind:name` segments joined by `/`; the unit of ownership and completeness. |
| **family** | lens/sensor | A named group of predicates produced as a unit. |
| **door** | platform | The platform’s build moment where a verdict blocks or annotates. |

---

## 2. Target architecture

```
                         spec/ + corpus/ + conformance/
                         = the constitution (hash-pinned)
                                      │
                    ┌─────────────────┴─────────────────┐
                    │            lib/ (pure Nix)         │
                    │  kif · model · engine · verdict   │
                    │  coverage · cert · store · lens   │
                    └─────────────────┬─────────────────┘
                                      │
        ┌──────────────┬──────────────┼──────────────┬──────────────┐
        │  cli/sumo    │  sdk/{sh,py} │  platforms/   │  checker/    │
        │  one binary  │  agents      │  lift·observe │  independent │
        │  --json      │  apply·wire  │  gate·rebuild │  zero shared │
        └──────────────┴──────┬───────┴──────────────┴──────────────┘
                              │
                         wire/ (optional: Modes C/F)
                    claims · asks · tells · refusals · blobs
```

### 2.1 Dependency rule

| Layer | May import | Must never import |
|---|---|---|
| `spec/` | nothing | code |
| `corpus/` | nothing | code |
| `lib/` | `spec` (schemas as data), `corpus` paths passed in | `checker/`, `platforms/`, `wire/`, shell |
| `engine/` | `lib` | platform code, I/O |
| `checker/` | `spec` vectors only | `lib/engine`, `lib/kif`, engine code |
| `cli/` | `lib`, `sdk` | platform internals |
| `platforms/` | `lib` public API, `spec` | `lib/engine/*` internals, other platforms |
| `wire/` | `lib/model`, `sdk` | platform internals |
| `conformance/` | `spec` vectors, adapter protocol | any implementation internals |

**The rule is enforceability.** `checker/` has no `import` of `lib/`. `platforms/` may call only the public `lib/default.nix` surface. A conformance test greps for forbidden imports.

### 2.2 Data flow

```
source artifact
   │ lift (pure, provenance per fact)
   ▼
claim (facts + FactMeta + scope + snapshot + optional proof + sig)
   │ intake (pins, hash, signature, freshness, grade)
   ▼
belief (immutable cell; grade assigned once; never upgraded in place)
   │ eval (stratify → synthesize → congruence → materialize → NAF)
   ▼
(M, B)  materialized atoms + blocked instances
   │ verdict + coverage
   ▼
answer  findings · coverage · compliance · cell · relativeTo · support · reasons
   │ certificate emission (first derivation, canonical)
   ▼
certificate
   │ check (independent checker, stated context)
   ▼
checked answer (validAsIssued, validNow)
   │ edit + rank
   ▼
bundle (preconditions + one edit + simulated answer)
   │ apply (owner only, journaled, CAS, rollback)
   ▼
re-lift → re-gate → settled | rolled back | needs operator
```

### 2.3 Deployment modes in the API

| Mode | Constructor | Wire code |
|---|---|---|
| S | `sumo.mode.single { instance, platforms }` | absent |
| C | `sumo.mode.cell { instances, owner, transport = "stdio" }` | required |
| F | `sumo.mode.federated { peers, trustRoot, transport }` | required |
| X | refused | `unsupported("crossOrg")` |

Mode S must not be a degenerate code path. The same `Answer`, `Certificate`, and `Checker` objects serve all modes.

---

## 3. Repository layout

Target tree. Existing paths remain until their milestone completes; shims keep old imports working.

```
sumonix/
├── flake.nix                     # apps, packages, checks, lib, nixosModules
├── default.nix                   # stable library entry
├── spec/                         # NORMATIVE, language-neutral
│   ├── VERSION                   # spec + core version
│   ├── README.md
│   ├── kif.abnf
│   ├── canonical.md
│   ├── semantics.md
│   ├── facts.md
│   ├── knowledge.md
│   ├── verdicts.md
│   ├── freshness.md
│   ├── coverage.md
│   ├── certificate.md
│   ├── checker.md
│   ├── policies.md
│   ├── domain.md
│   ├── lens.md
│   ├── abi.md
│   ├── wire.md
│   ├── trust.md
│   ├── control.md
│   ├── limits.md
│   ├── profiles.md
│   └── schema/
│       ├── factmeta.schema.json
│       ├── claim.schema.json
│       ├── belief.schema.json
│       ├── certificate.schema.json
│       └── answer.schema.json
├── corpus/                       # pinned data, byte-identical
│   ├── pins.json                 # SINGLE PIN AUTHORITY
│   ├── sumo.full/                # moved from ../sumo.full
│   ├── sumo.tests/               # moved from ../sumo.tests
│   ├── core/core.kif
│   ├── rules/rules.kif
│   ├── crosswalks/
│   ├── packs/
│   └── caches/                   # .osv-cache.json .spdx-cache.json
├── lib/                          # PURE Nix; the only public library
│   ├── default.nix
│   ├── kif/{parse,print,canonical,hash}.nix
│   ├── model/{term,fact,meta,claim,belief,certificate,answer}.nix
│   ├── engine/{stratify,synthesize,congruence,materialize,naf,interval,builtins,limits}.nix
│   ├── verdict/{lattice,reasons,finding,repair}.nix
│   ├── coverage/{closure,discharge,cell,fraction}.nix
│   ├── policy/{object,pack,compose,relax,requiredGrade}.nix
│   ├── feed.nix
│   ├── cert/{select,emit,context}.nix
│   ├── control/bundle.nix
│   ├── store/{cas,manifest,index,retention}.nix
│   ├── scope.nix
│   ├── family.nix
│   └── lens/{read,patch,provenance}.nix
├── checker/                      # INDEPENDENT; no imports from lib/
│   ├── sumo_check/{kif,canonical,model,verify,context,cli}.py
│   └── tests/
├── engine-java/                  # later: Java 25 → native
│   ├── src/main/java/.../kif|ontology|engine|proof
│   ├── src/main/java/.../dist
│   └── build.gradle.kts
├── codegen/
│   ├── interpret.nix             # lens bindings as data (first)
│   ├── validate.nix
│   ├── rules.nix
│   └── codec.nix
├── cli/
│   ├── sumo                        # shell wrapper; one nix eval per verb
│   └── _sumo.nix                   # dispatcher; no semantics
├── platforms/
│   ├── nixos/{lift,observe,gate,edit,door}.nix
│   ├── linux/{observe,gate}.sh
│   ├── oci/{lift,gate}.nix
│   ├── k8s/{lift,observe,gate}.nix
│   ├── graal/{lift,observe,gate}.java
│   ├── ci/{gate}.sh
│   └── l0/{maven,openapi,git,env,dbt,iam,terraform}.nix
├── wire/
│   ├── schema/
│   ├── codec/
│   ├── transport/{stdio,http}.py
│   └── sdk/{common,sign,peer}.py
├── sdk/
│   ├── sh/sumo.sh
│   └── py/sumo/
├── conformance/
│   ├── run
│   ├── adapters/{nix,checker-py,cli}
│   ├── vectors/
│   ├── suites/
│   └── baseline.json
├── bench/probe.nix
├── sim/
├── demo/ tests/ tools/ docs/
├── container/
└── .sumo/                        # runtime state, gitignored
    ├── store/objects/
    ├── store/manifests/
    ├── store/index/
    ├── store/journal/
    └── peers.kif
```

### 3.1 Module contracts

| Module | Contract |
|---|---|
| `lib/kif` | `parse : string → form[]`, `print : form → string`, `canonical : form → string`, `hash : form → sha256`. Total on bounded input; rejects non-canonical input at the boundary. |
| `lib/model` | Typed accessors over lists: `kind`, `args`, `pred`, `meta`, `withMeta`, `factHash`, `claim`, `belief`. No hidden state. |
| `lib/engine` | `eval { facts, rules, policies, builtins, feeds, limits } → { facts, blocked, ask, why }`. Pure, deterministic, no I/O. |
| `lib/verdict` | `answer { findings, coverage, compliance, cell, relativeTo, support, reasons, cert } → Answer`. Rejects `pass` without a cell. |
| `lib/coverage` | `closure policy rules → family[]`; `discharge { cell, attestations, closure } → CoverageReport`. |
| `lib/policy` | `load pack`, `compose packs`, `relax policy relaxation`, `show policy`. Conflicts refuse with codes. |
| `lib/cert` | `select (M, B) → steps`; `emit → certificate`; `context → ctxHash`. First derivation under fixed order. |
| `lib/store` | `put object`, `snapshot manifest`, `read hash`, `retain policy`. Pure functions over paths; the SDK does the writes. |
| `lib/lens` | `read binding source → facts`; `patch binding facts → edit`; `provenance fact → path`. Interpreted first. |
| `checker` | `check cert ctx → { validAsIssued, validNow, reasons }`. Own parser; zero engine imports. |
| `cli` | Argument parsing and formatting only. Calls one `lib` function per verb. `--json` always. |
| `platforms` | `describe`, `lift`, `observe`, `gate`, `edit`, `rebuild`, `export`. No inference, no ranking, no verdict computation. `apply` and `speak` are SDK-owned. |

### 3.2 Migration map

| Current | Target | Action |
|---|---|---|
| `lib/kif.nix` | `lib/kif/*.nix` | Split; keep `lib/kif.nix` as a re-export shim. |
| `datalog.nix` | `lib/engine/materialize.nix` | Move derivation; keep `datalog.nix` shim. |
| `reasoner/stratify.nix` | `lib/engine/stratify.nix` | Move; shim. |
| `reasoner/synthesize.nix` | `lib/engine/synthesize.nix` | Move; shim. |
| `reasoner/congruence.nix` | `lib/engine/congruence.nix` | Move; shim. |
| `reasoner/builtins.nix` | `lib/engine/builtins.nix` | Move; add budget + total checks. |
| `reasoner/temporal.nix` | `lib/engine/interval.nix` | Move; shim. |
| `reasoner/wfs.nix` | removed | Soft rules become preferences; delete after tests migrate. |
| `reasoner/repair.nix` | `lib/verdict/repair.nix` + `sdk/control` | Ranking stays in `lib/verdict`; apply moves to SDK. |
| `reasoner/transition-bundle.nix` | `lib/control/bundle.nix` | Move; `lib/control` also holds bundle ranking helpers. |
| `reasoner/policy-pack.nix` | `lib/policy/pack.nix` | Move. |
| `reasoner/schema.nix` | `codegen/interpret.nix` | Move; the mapper becomes the lens interpreter. |
| `proof-check.nix` | `checker/` (normative) + legacy shim | Keep for comparison only; mark deprecated. |
| `bin/_sumo.nix` | `cli/_sumo.nix` | Move; `bin/_sumo.nix` shim. |
| `bin/sumo` | `cli/sumo` | Move; root wrapper. |
| `system.kif`, `rules.kif`, `policies.kif` | `corpus/system/`, `corpus/rules/`, `corpus/policies/` | Move; root symlinks during transition. |
| `sumo.full/`, `sumo.tests/` | `corpus/sumo.full/`, `corpus/sumo.tests/` | `git mv`; update path references in one commit. |
| `demo/tui` | `cli/dashboard` | Keep Go binary; read `sumo status --json`. |

---

## 4. Public APIs

### 4.1 CLI

One binary, stable verbs, `--json` everywhere.

```
sumo ask GOAL [--scope S] [--cell C] [--facts F] [--rules R] [--json]
sumo gate POLICY [--config PATH | --facts F] [--profile production|conformance] [--json]
sumo explain GOAL|CERT [--json]
sumo check CERT [--context CTX] [--json]
sumo policy list|show|compose|relax [--json]
sumo pack build|verify|inspect|rollout [--json]
sumo store add|snapshot|show|gc [--json]
sumo peer hello|list|trust|revoke [--json]
sumo wire serve|send|subscribe [--json]
sumo plan FINDING|GOAL [--json]
sumo apply BUNDLE [--dry-run] [--json]
sumo lift PLATFORM SOURCE [--json]
sumo export --scope S --as-of SNAPSHOT [--json]
sumo observe PLATFORM [--json]
sumo status|caps|doctor|spec [--json]
sumo init [--platform nixos]
sumo fmt [--check]
sumo lint
```

Rules:

- Every verb has a JSON form and a human form.
- `--json` is stable and schema-versioned; human output is a rendering of the same object.
- `pass` exits `0`; findings exit `1`; `unknown`/`unsupported` exit `2`; input/tool failure exits `3`.
- No verb mutates state unless it is `store`, `peer`, `wire`, `apply`, or `init`.

Example:

```console
$ sumo ask '(policyViolation com.acme.app NoFirewallAllowance)' --scope host:nixos-1
violation
  (needsPort "com.acme.app" 5432 "host:nixos-1")        believed  [graal-app, owner ✓ fresh ✓]
  (firewallTcpOption "networking.firewall.allowedTCPPorts" ())  proved  [local]
  (completeFor firewall "host:nixos-1")                   believed  [nixos-1, 34s/120s]
weakest grade: believed · weakest leaf: sc1
certificate: 2 scopes, 7 steps, independently re-checked ✓
coverage: 1.00 exact over host:nixos-1
```

### 4.2 Nix library

```nix
# default.nix
{ engine ? "nix", corpus ? ./corpus, limits ? { } }:
let
  core = import ./lib { inherit corpus limits; };
in
{
  version = "0.2.0";
  api = 2;

  kif = core.kif;                 # parse / print / canonical / hash
  model = core.model;             # term / fact / meta / claim / belief
  engine = core.engine;           # eval / ask / why
  verdict = core.verdict;         # answer / lattice / reasons
  coverage = core.coverage;       # closure / discharge / fraction
  policy = core.policy;           # load / compose / relax / show
  cert = core.cert;               # select / emit / context
  store = core.store;             # put / snapshot / read / retain
  lens = core.lens;               # read / patch / provenance
}
```

Ergonomic call:

```nix
let
  sumo = import ./default.nix { };
  db = sumo.engine.eval {
    facts = map sumo.kif.parse [
      (builtins.readFile ./facts.kif)
      (builtins.readFile ./declared.kif)
    ];
    rules = map sumo.kif.parse [
      (builtins.readFile ./corpus/rules/rules.kif)
    ];
    policies = [ ./corpus/packs/no-critical-running-cve.kif ];
    feeds = {
      osv = { pin = "sha256:…"; feedTimestamp = 1764000000; maxAge = 86400; };
    };
  };
in
db.answer "NoCriticalRunningCVE"
```

`eval` returns:

```nix
{
  facts;        # materialized atoms (M)
  blocked;      # blocked instances (B): rule, bindings, missing family
  answer;       # Answer object
  ask;          # goal -> answer
  why;          # goal -> proof tree
  certificate;  # sumo-cert/1 object
}
```

### 4.3 Python checker and SDK

```console
$ python -m sumo_check check cert.kif --context ctx.json --json
{"validAsIssued":true,"validNow":{"compliance":"unknown","reasons":["expiredEvidence"]},
 "reasons":[],"weakestGrade":"believed","weakestLeaf":"sc1"}
```

```python
from sumo_check import check, parse_kif, canonical

cert = parse_kif(open("cert.kif").read())
result = check(cert, context=ctx, store=store, peers=peers)
```

The checker package:

- stdlib only, no third-party dependencies;
- own KIF reader, own canonicalizer, own hash;
- no import from `lib/` or any engine;
- bounded: depth, nodes, steps, wall-clock budget;
- rejects non-canonical bytes instead of normalizing.

### 4.4 Local ABI (`sumo-abi/1`)

Every implementation exposes the same JSON-over-stdio protocol. This is how conformance drives Nix, Python, Java, and future engines without linking them.

Request:

```json
{"v":"sumo-abi/1","id":"req-1","verb":"eval",
 "input":{"profile":"core","facts":["(p a)"],"rules":["(=> (p ?x) (q ?x))"],
          "query":"(q a)","limits":{}}}
```

Response:

```json
{"v":"sumo-abi/1","id":"req-1","ok":true,
 "output":{"compliance":"pass","findings":[],"reasons":[],
           "certificate":"sha256:…","contextHash":"sha256:…"}}
```

Verbs: `describe`, `eval`, `ask`, `check`, `canonicalize`, `hash`. Unknown verbs return `unsupported` with a code.

### 4.5 Wire ABI (`sumo-wire/1`, later)

Seven normative performatives: `HELLO`, `CLAIM`, `ASK`, `TELL`, `REFUSE`, `FETCH`, `BLOB`.

Deferred: `PROPOSE`, `ACCEPT`, `NOTIFY`, `SUBSCRIBE`.
`VERDICT` is removed: a verdict is a local object and travels inside a certificate.

Envelope:

```json
{"v":"sumo-wire/1","id":"msg-…","kind":"CLAIM",
 "from":"inst:sha256:…","peer":"peer:sha256:…","epoch":7,"seq":412,
 "scope":"host:nixos-1","ts":1764000000,"ttl":120,
 "snapshot":"snap-…","sourceClass":"observed","completeFor":["listener"],
 "core":["2.1","sha256:…"],"corpus":"sha256:…","packs":["sha256:…"],
 "contextHash":"sha256:…","hash":"sha256:…","sig":"ed25519:…",
 "body":{"kif":"(observedListener …) …"}}
```

### 4.6 NixOS module

```nix
services.sumo = {
  enable = true;
  profile = "core";                 # core | full
  policies = [ ./policies/no-critical-running-cve.kif ];
  feeds.osv = { pin = "sha256:…"; maxAge = 86400; };
  gate.mode = "eval";               # eval | build | off
  store.path = "/var/lib/sumo";
  peers = [ ./peers.kif ];           # optional; absent in Mode S
  dashboard.enable = true;
};
```

The module is a thin door: it constructs facts with `lift`, optionally observes, calls `sumo gate`, and fails the assertion with the certificate. It never reasons.

---

## 5. Canonical data model

### 5.1 KIF and hashes

```text
factHash       = sha256(canonicalKif(fact))
contentHash    = sha256(canonicalJson({ "fact": fact, "meta": meta }))
derivationId   = sha256(goal + rule hashes + leaf fact hashes + DAG topology)
proofId        = sha256(canonicalCert without sig)
contextHash    = sha256(canonicalJson(evaluationContext))
bundleId       = contentHash(bundle without sig)
```

Rules:

- KIF: UTF-8, LF, no comments, one space between tokens, no space after `(` or before `)`.
- JSON: sorted keys, no insignificant whitespace, UTF-8, no duplicate keys.
- Numbers: integers when integral; minimal decimal digits otherwise.
- Strings: minimal escapes; lowercase `\uXXXX`.
- Non-canonical input is rejected (`nonCanonicalInput`), never normalized.
- `derivationId` excludes context, time, and signatures so proof reuse works across ticks.
- `proofId` includes context so a certificate is a citable, contextual artifact.

### 5.2 Fact and FactMeta

```nix
FactMeta = {
  sourceClass = "declared" | "observed" | "fixture" | "derived";
  origin = { instance; lensId; provenanceKind = "source" | "rendered"; path; };
  scopeId; family;
  snapshotId;
  observedAt;                 # sender claim; 0 for fixtures and pure declarations
  window = { scanStartMono; scanEndMono; } | null;
  versionToken = string | null;   # sealed sensors only
  ttl; epoch; seq;
  contentHash;
  provenance;                 # option path / JSON pointer / field path / file:line
  pins;                       # corpus, core, rules, packs
  attestationChain;           # remote only
};
```

Mandatory on every fact. A fact without metadata is a conformance error.

### 5.3 Claim and belief

```nix
Claim = {
  facts;
  meta;                       # snapshot-level: scope, sourceClass, completeFor, snapshot, ttl
  certificate;                # optional, embedded or by hash
  sig;
};

Belief = {
  fact;
  sourceClass;                # copied unchanged
  grade = "proved" | "believed" | "assumed";
  basis = "local" | "remote" | "fixture";
  freshness = "fresh" | "stale" | "expired";
  snapshot; ttl; hash; sig;
};
```

Intake order:

1. wire version + pins → mismatch: `REFUSE`;
2. canonical + `contentHash` → mismatch: reject, journal;
3. signature + pinned peer → unknown: reject + `roguePeer`;
4. scope authorization → denied: reject + `roguePeer`;
5. freshness → expired: no belief; stale band: admit, mark stale;
6. certificate present → re-check → `proved` or reject; absent → `believed`;
7. contradiction → keep both, derive `conflict`.

**Beliefs are never upgraded in place.** A later re-check creates a new belief at `proved`, superseding by snapshot; the prior belief remains for audit.

### 5.4 Answer and verdict

```nix
Answer = {
  findings; coverage; compliance; cell; relativeTo; support; reasons; certRef;
};
Finding = { policyId; subject; witness; observedAt; status = "current" | "historical"; };
CoverageReport = {
  required; discharged; missing; fraction; fractionKind; unknownSubjects;
};
support = { weakestGrade; weakestLeaf; freshness; };
```

Constructor invariants:

- `compliance = "pass"` requires a non-null `cell`, `fraction = 1.0`, `fractionKind = "exact"`, no `current` findings, `weakestGrade` meeting every load-bearing `requiredGrade`, all feeds within age policy.
- A `violation` is a **finding**, never a compliance status.
- `unknown` and `unsupported` always carry at least one reason code.
- `null` is a crosswalk “no mapping”, never “no”.
- `open` is the test suite’s “not yet decided”, never a production answer.

### 5.5 Certificate

```nix
Certificate = {
  certVersion; derivationId; proofId; goal; evaluationContext;
  leaves; rules; nodes; coverage; answer; sig;
};
Node =
  { kind = "leaf"; leafRef; }
| { kind = "rule"; ruleId; bindings; premises; round; }
| { kind = "builtin"; builtinId; inputs; result; }
| { kind = "naf"; atom; scopeAttestation; snapshotRef; }
| { kind = "blocked"; ruleId; bindings; missingAttestation; reasonCode; };
```

- `round(leaf) = 0`; `round(n) = 1 + max(round(premises))`.
- Canonical node order: `(round, kind, ruleId, sorted premise hashes, canonical bindings)`.
- **Blocked nodes are mandatory content.** A `pass` with incomplete coverage and no blocked nodes is invalid. An `unknown` must name its blocking nodes.
- Proof selection: rules ordered by `name#n`; rounds in order; tuples lexicographic; first derivation wins. No minimal-proof search.

### 5.6 Evaluation context

```nix
EvaluationContext = {
  profile = "conformance" | "production";
  ontologyProfile = "core-only" | "core+sumo";
  engineProfile = "core" | "full";
  issuedAt; issuedMonoSeq;
  corpusPin; ontologyPins; packPins; ruleSetHashes;
  freshnessPolicyHash; trustPolicyHash; limitsProfileHash;
  retentionPolicyHash; peerKeySetHash; revocationListHash;
  feedPins; scopeManifestUnion; cell; receipts;
};
```

`check(cert, ctx) → { validAsIssued; validNow; reasons; }`.

- `validAsIssued` recomputes freshness from `ctx.receipts`.
- `validNow` recomputes from the verifier’s own receipt store.
- Never conflate the two.

---

## 6. Milestones

No time estimates. Each milestone is a gate: the acceptance commands must pass before the next starts. Each milestone leaves a usable command.

### M0 — Constitution and baseline

**Goal.** One normative spec, one pin authority, one conformance runner, and a measured baseline. No engine changes.

**Tasks**

- [ ] `spec/VERSION` = `0.2.0`; `spec/README.md` names the normative chapters and points `docs/sumos/` to history.
- [ ] Merge `union1234` and `intersect1234` into `spec/{kif.abnf,semantics.md,canonical.md,facts.md,verdicts.md,coverage.md,certificate.md,checker.md,policies.md,domain.md,lens.md,abi.md,wire.md,trust.md,control.md,limits.md,profiles.md}`.
- [ ] Add `spec/schema/{factmeta,claim,belief,certificate,answer}.schema.json`.
- [ ] Add `spec/glossary.md` with the D1 vocabulary.
- [ ] Add `corpus/pins.json` with corpus, core, rule, pack, and cache hashes.
- [ ] Add `conformance/run` with `baseline`, `kif`, `core`, `verdict`, `coverage`, `cert`, `scene` suites.
- [ ] Add `bench/probe.nix` with synthetic workloads; print a table, do not gate yet.
- [ ] Record `conformance/baseline.json` from `./run-tests.sh` and `./demo/run`.

**Acceptance**

```console
$ ./conformance/run --suite baseline
$ ./run-tests.sh
$ ./tools/check-readme.sh
$ ./bench/probe.nix
```

- [ ] All three pass.
- [ ] `corpus/pins.json` hashes match the files.
- [ ] `docs/sumos/` is marked historical, not deleted.

**Kill.** If the spec cannot be split without contradictions, stop and resolve vocabulary before writing code.

---

### M1 — Core model and KIF/1 codec

**Goal.** One canonical KIF codec, typed boundary model, and stable hashes. The old engine still runs.

**Tasks**

- [ ] `lib/kif/parse.nix`: tokenizer + parser with depth/node limits; rejects non-canonical input at the boundary.
- [ ] `lib/kif/print.nix`: human printer.
- [ ] `lib/kif/canonical.nix`: the single canonical printer.
- [ ] `lib/kif/hash.nix`: `factHash`, `contentHash`, `proofId` helpers.
- [ ] `lib/model/{term,fact,meta,claim,belief}.nix`: typed accessors over list forms.
- [ ] `lib/scope.nix` + `lib/family.nix`: grammar, prefix order, subject ownership.
- [ ] `lib/default.nix`: the stable facade.
- [ ] Keep `lib/kif.nix` as a re-export shim.
- [ ] Move `sumo.full/` and `sumo.tests/` to `corpus/`; update references.

**Acceptance**

```console
$ ./conformance/run --suite kif
$ ./run-tests.sh
$ nix eval --raw --expr '(import ./lib {}).kif.hash "(p a)"'
```

- [ ] 5,505-form corpus round-trips byte-identically.
- [ ] Canonical output is stable across two runs.
- [ ] Malformed and over-limit input is rejected with codes.
- [ ] Old imports still work through shims.

---

### M2 — Evaluation semantics

**Goal.** The engine computes `(M, B)` with stratified Horn rules, taxonomy synthesis, congruence, blocked-aware NAF, intervals, and soft preferences.

**Tasks**

- [ ] `lib/engine/stratify.nix`: PDG, Tarjan, negative-cycle refusal, level order.
- [ ] `lib/engine/synthesize.nix`: taxonomy declarations to Horn rules with `syn:<hash>:<n>` ids.
- [ ] `lib/engine/congruence.nix`: union-find, canonical representative, rewrite before hashing.
- [ ] `lib/engine/materialize.nix`: semi-naive fixpoint, `(M, B)` output, round tracking.
- [ ] `lib/engine/naf.nix`: blocked-aware negation; local and attested variants.
- [ ] `lib/engine/interval.nix`: validity intervals; empty intersection discards.
- [ ] `lib/engine/builtins.nix`: fixed allowlist, total, budgeted; `RE2`-style `stringMatch`.
- [ ] `lib/engine/limits.nix`: atom, step, depth, and time budgets.
- [ ] `datalog.nix` becomes a shim.
- [ ] Add vectors for: unstratifiable refusal, taxonomy synthesis, congruence, blocked NAF, interval discard, soft preference non-entry, builtin budget.

**Acceptance**

```console
$ ./conformance/run --suite core
$ ./run-tests.sh
$ ./demo/run > /tmp/after && diff .demo-baseline.txt /tmp/after
$ ./bin/sumo status --json > /tmp/a && ./bin/sumo status --json > /tmp/b && diff /tmp/a /tmp/b
```

- [ ] Existing 27 tests pass through shims.
- [ ] Blocked instances are visible in the result.
- [ ] Soft rules never appear in `M`.
- [ ] Unstratifiable rule sets refuse with `unstratifiable`.

---

### M3 — Verdicts, findings, policies

**Goal.** `Answer`, findings, reason codes, policy objects, pack composition, relaxation, and feed relativization. No `pass` yet.

**Tasks**

- [ ] `lib/verdict/{answer,lattice,reasons,finding}.nix`.
- [ ] `lib/policy/{object,pack,compose,relax,requiredGrade}.nix`.
- [ ] `lib/feed.nix`: manifest, pin, age, relativization.
- [ ] `Answer` constructor rejects `pass` without cell/coverage; in M3 it emits `unknown` with `notImplemented`.
- [ ] `sumo policy show` prints the static closure families and the cost of a `pass`.
- [ ] `sumo ask` prints findings, coverage placeholder, reasons, and `relativeTo`.
- [ ] Vectors: pack conflict, duplicate policy, most-restrictive value, relaxation new `policyId`, stale feed, missing feed pin, fixture in production.

**Acceptance**

```console
$ ./conformance/run --suite verdict
$ ./bin/sumo ask '(vulnerable nginx CVE-2026-9999)' --json
$ ./bin/sumo policy show NoCriticalRunningCVE
```

- [ ] Findings are monotone and survive an `unknown` elsewhere.
- [ ] `pass` is refused by the constructor with a code.
- [ ] Relaxation displays `P@R`, never `P`.
- [ ] Stale feed yields `staleKnowledge`; the finding remains `historical`.

---

### M4 — Coverage and compliance

**Goal.** Compute closure, discharge coverage, enforce bounded cells, and make `pass` possible only inside a sealed, fully covered cell.

**Tasks**

- [ ] `lib/coverage/closure.nix`: static closure over the full rule graph + `inventoryFor` + `knowledgeDeps`.
- [ ] `lib/coverage/discharge.nix`: all seven conditions, positive and negative.
- [ ] `lib/coverage/cell.nix`: bounded cell, cell size policy.
- [ ] `lib/coverage/fraction.nix`: exact vs lower bound, partial inventory, unknown subjects.
- [ ] `Answer` constructor now accepts `pass` only with `fraction = 1.0`, `fractionKind = "exact"`, bounded cell, no current findings.
- [ ] `sumo policy show` prints the closure and the maximum cell cost.
- [ ] Vectors: every discharge condition positive/negative, `domainNotEnumerable`, `observationNotSealed`, delegation, non-owner claim, cell too large, fractional lower bound.

**Acceptance**

```console
$ ./conformance/run --suite coverage
$ ./bin/sumo ask '(policyViolation pod/api NoCriticalRunningCVE)' --cell cell:prod-eu --json
```

- [ ] Fleet-scope query returns findings + fraction + `unknown(fleetScopeNotBounded)`.
- [ ] A `pass` outside a cell is impossible.
- [ ] A missing family names the family and the code.
- [ ] Scan/sampled families cannot discharge `completeFor`.

**Kill.** If closure discharge is not tractable within the probe budget, ship findings-only and drop `pass`; record the decision in `spec/coverage.md`.

---

### M5 — Certificates and independent checker

**Goal.** Canonical proof selection, certificate emission, a separate checker with its own KIF reader, and a stated evaluation context.

**Tasks**

- [ ] `lib/cert/select.nix`: first-derivation-under-fixed-order; round assignment.
- [ ] `lib/cert/emit.nix`: `sumo-cert/1`; canonical node order; blocked nodes mandatory.
- [ ] `lib/cert/context.nix`: context fields + `contextHash`.
- [ ] `checker/sumo_check/kif.py`: own tokenizer/parser; no imports from `lib/`.
- [ ] `checker/sumo_check/canonical.py`: own canonical printer and hash.
- [ ] `checker/sumo_check/verify.py`: `check(cert, ctx)` algorithm; budgets; cycle detection.
- [ ] `checker/sumo_check/cli.py`: `python -m sumo_check check`.
- [ ] Add `sumo check` to the CLI.
- [ ] Mark `proof-check.nix` deprecated; keep it as a comparator.
- [ ] Vectors: four tamper variants, flipped axiom, swapped binding, missing blocked node, non-canonical input, budget escape.

**Acceptance**

```console
$ ./conformance/run --suite cert
$ ./bin/sumo check /tmp/cert.kif --context /tmp/ctx.json --json
$ python -m sumo_check check /tmp/cert.kif --context /tmp/ctx.json --json
```

- [ ] Nix-produced certificates re-check on Python; Python-produced certificates re-check on the Nix comparator.
- [ ] All tamper variants are refused.
- [ ] T1 semantic parity and T2 byte stability pass.
- [ ] The checker has no `import` of `lib/` or `engine/`.
- [ ] `validAsIssued` and `validNow` differ correctly when receipts change.

**Kill.** If the checker needs engine internals to pass, the certificate is underspecified; fix the spec before proceeding.

---

### M6 — Mode S product

**Goal.** A complete single-instance product: store, metavisor tick, NixOS adapter, CLI, dashboard, and scenes 01–05. No wire, no peers, no keys.

**Tasks**

- [ ] `lib/store/{cas,manifest,index,retention}.nix`: pure functions over paths.
- [ ] `sdk/py/sumo/store.py`: atomic writes, `flock`, snapshots, retention.
- [ ] `lib/metavisor/tick.nix`: observe → filter → derive → compare → journal → publish.
- [ ] `platforms/nixos/lift.nix`: wrap `reasoner/lift-config.nix`; option-path provenance.
- [ ] `platforms/nixos/observe.nix`: wrap `tools/observe.sh`; sensor grades.
- [ ] `platforms/nixos/gate.nix`: eval assertion + build-phase door.
- [ ] `platforms/nixos/edit.nix`: single-option patch via lossless CST.
- [ ] `platforms/nixos/export.nix`: signed, pinned manifest of the scope; the only remote input a gate may read.
- [ ] `nixosModules.default` with `services.sumo`.
- [ ] CLI: `ask`, `gate`, `explain`, `status`, `store`, `doctor`, `init`.
- [ ] Dashboard: existing TUI reads `sumo status --json`; add coverage and feed age.
- [ ] Scenes 01–05 byte-stable; update `.demo-baseline.txt`.
- [ ] Add `.sumo/` to `.gitignore`.

**Acceptance**

```console
$ ./conformance/run --suite scene --scene 01..05
$ ./bin/sumo gate --config ./demo/nixos/configuration.nix --json
$ ./bin/sumo explain '(policyViolation com.acme.app NoFirewallAllowance)'
$ ./bin/sumo store snapshot --scope host:$(hostname)
$ ./demo/run
```

- [ ] W1 answered locally: why non-compliant, and one edit that fixes it.
- [ ] Gate fails the build with a certificate.
- [ ] Post-apply re-lift converges.
- [ ] No network access occurs during the gate (negative test).
- [ ] `./run-tests.sh` and `./demo/run` pass.

**Kill.** If W1 is not useful to a real operator after this milestone, stop; keep the single-platform loop and do not build the wire.

---

### M7 — Lenses, codegen v0, second adapter

**Goal.** Lens bindings as data, a working interpreter, edit locality, and one cheap L0/L1 adapter. Code generation follows the interpreter.

**Tasks**

- [ ] `spec/lens.md`: binding grammar, provenance, explicit nulls, laws.
- [ ] `lib/lens/read.nix`: artifact + binding → facts.
- [ ] `lib/lens/patch.nix`: binding + fact delta → single edit.
- [ ] `lib/lens/provenance.nix`: fact → option path / JSON pointer / field path.
- [ ] `codegen/interpret.nix`: execute `(lensBinding …)` declarations.
- [ ] `codegen/{validate,rules,codec}.nix`: first generated artifacts.
- [ ] `platforms/oci/lift.nix` (L1) and `platforms/maven/lift.nix` (L0).
- [ ] `sumo lift PLATFORM SOURCE` and `sumo gate` over lifted facts.
- [ ] Laws: semantic round-trip, canonical KIF round-trip, edit locality on commented fixtures.
- [ ] Report hand-written LOC per adapter and generated-artifact ratio.

**Acceptance**

```console
$ ./conformance/run --suite lens
$ ./bin/sumo lift oci ./fixtures/image.json --json
$ ./bin/sumo gate ./corpus/packs/no-critical-running-cve.kif --facts /tmp/oci.kif
$ ./tools/check-lens-laws.sh
```

- [ ] `lift(edit(a, δ)) = patch(lift(a), δ)` on fixtures.
- [ ] `parse(print(t)) = t` on the corpus.
- [ ] An edit touches only its declared region; comments outside are byte-identical.
- [ ] Unmapped concepts return `null`, not a guess.
- [ ] Generated output is committed and diffable.

**Kill.** If a platform needs clever hand-written code or the LOC budget is exceeded, simplify the ABI before adding another adapter.

---

### M8 — Mode C: wire core

**Goal.** Two instances on one host, host-local transport, signed claims, belief intake, and a re-checked tell. Scene 06 steps 1–2.

**Tasks**

- [ ] `spec/wire.md`: envelope, seven performatives, version negotiation, canonical bytes.
- [ ] `wire/codec`: canonical envelope encode/decode; hash and signature.
- [ ] `wire/sdk/sign.py`: ed25519 via `ssh-keygen -Y sign`; verify with `ssh-keygen -Y verify`.
- [ ] `wire/transport/stdio.py`: newline-delimited envelopes over stdio/UNIX socket.
- [ ] `wire/peers.kif`: identity keys, scopes owned, family authorization.
- [ ] `sdk/py/sumo/peer.py`: `HELLO`, `CLAIM`, `ASK`, `TELL`, `REFUSE`, `FETCH`.
- [ ] `sdk/py/sumo/intake.py`: pins, hash, signature, scope, freshness, grade.
- [ ] CLI: `sumo peer hello|list|trust`, `sumo wire serve|send`.
- [ ] Scene 06 steps 1–2 on the compose harness.
- [ ] Vectors: tampered claim, rogue peer, unauthorized scope, expired epoch, pin mismatch, replay, quota.

**Acceptance**

```console
$ ./conformance/run --suite wire
$ ./container/run.sh wire-scene06
```

- [ ] Two instances exchange one claim and one tell with certificates.
- [ ] Tampered claim refused with `hashMismatch` or `signatureInvalid`.
- [ ] Rogue peer refused with `peerUnauthorized`; no silence-as-no.
- [ ] Partition yields `unknown(scopeUnavailable)`.
- [ ] Mixed-version handshake refuses cleanly.
- [ ] The gate never reads the wire directly; only the store.

---

### M9 — Mode F: federation

**Goal.** One policy, three scopes, one certificate, fractional coverage, and honest trust. Scene 07.

**Tasks**

- [ ] `wire/sdk/planner.py`: decompose by `(scope, family)`, push sub-queries, join locally.
- [ ] `wire/sdk/recheck.py`: recursive re-check by hash, depth-bounded, cycle-detected.
- [ ] `wire/sdk/trust.py`: grades, `requiredGrade`, weakest leaf, opt-down.
- [ ] `wire/sdk/conflict.py`: retain both beliefs, derive `conflict`.
- [ ] `wire/sdk/revoke.py`: peer identity revocation, epoch invalidation.
- [ ] `lib/cert/export.nix`: `export(scope, asOf)` manifest; closure; signature.
- [ ] `peers.kif` root ceremony tooling: signed diff + quorum record; refuses unsigned.
- [ ] Scene 07: NixOS + Graal + k8s scopes; one proof.
- [ ] Vectors: partition, missing scope claim, grade shortfall, conflict, revocation mid-flight, scope overlap.

**Acceptance**

```console
$ ./conformance/run --suite federated
$ ./container/run.sh scene07
$ ./bin/sumo ask '(violation ?x NoCriticalRunningCVE)' --scope fleet:acme --json
```

- [ ] One answer names three origins, one certificate, one weakest leaf.
- [ ] A partition yields `unknown(scopeUnavailable)` with fractional coverage.
- [ ] A grade shortfall yields `unknown(trustClassInsufficient)` naming the predicate.
- [ ] A conflict retains both proofs and yields `unknown(conflictUnresolved)`.
- [ ] A revoked key is rejected regardless of TTL.

**Kill.** If no organization will adopt `peers.kif` governance, Mode F is a demo, not a product; say so and keep Mode C.

---

### M10 — Control: bundles, apply, rollback, rollout

**Goal.** A crash-safe, idempotent apply state machine; ranked single-edit bundles; rollback; and a two-version pack window.

**Tasks**

- [ ] `spec/control.md`: bundle schema, state machine, CAS, journal, rollback, windows.
- [ ] `lib/control/bundle.nix`: preconditions, patches, simulated answer, rollback flag.
- [ ] `lib/verdict/repair.nix`: ranking over soft preferences and inverse-lens availability.
- [ ] `sdk/py/sumo/control/apply.py`: durable journal; `RECEIVED → … → SETTLED`; failure exits.
- [ ] `sdk/py/sumo/control/rollout.py`: adoption window; comparable policies; measured adoption.
- [ ] Platform `rebuild` primitives: NixOS first; return a prior-state handle.
- [ ] CLI: `sumo plan`, `sumo apply`, `sumo bundle verify`, `sumo pack rollout`.
- [ ] Crash injection at every state; re-delivery idempotence; post-gate rollback.
- [ ] Vectors: precondition drift, ambiguous APPLYING, unsupported rollback, divergent pack window.

**Acceptance**

```console
$ ./conformance/run --suite control
$ ./bin/sumo plan '(policyViolation com.acme.app NoFirewallAllowance)' --json
$ ./bin/sumo apply /tmp/bundle.json --dry-run
$ ./bin/sumo apply /tmp/bundle.json
```

- [ ] CAS mismatch refuses with `preconditionDrift`.
- [ ] Re-delivery replays the recorded result; no double apply.
- [ ] A crash at APPLYING resolves by re-lift; ambiguous → `NEEDS_OPERATOR`.
- [ ] Post-gate failure with rollback reverts and re-gates.
- [ ] Post-gate failure without rollback yields the exact prior source.
- [ ] A divergent pack window reports both answers and `packWindowDivergent`.

**Kill.** If rollback cannot be declared per lens, mark it `unsupported` and fall back to `NEEDS_OPERATOR`; never pretend.

---

### M11 — Production engine and Graal

**Goal.** A second production engine, native distribution, and the Graal adapter. T1 parity is mandatory; T3 is declared, not assumed.

**Tasks**

- [ ] `engine-java/`: port the semantics; sealed ADTs; canonical proof selection.
- [ ] `engine-java/dist`: native `sumo`, `sumo-check`, jar, optional C-ABI shared library.
- [ ] `sumo-abi/1` adapter for the Java engine; conformance runner drives it.
- [ ] `platforms/graal/lift.java`: metadata, flags, GAV; provenance.
- [ ] `platforms/graal/observe.java`: JFR, `jcmd`, `/proc`; sensor grades.
- [ ] `platforms/graal/gate.java`: `SumoGateFeature.duringAnalysis`.
- [ ] `platforms/graal/edit.java`: metadata/flag single edit.
- [ ] T1: identical verdicts and load-bearing leaf sets; cross-check both directions.
- [ ] T2: same engine, same inputs, byte-identical twice.
- [ ] T3: declared only if both engines implement canonical proof selection; gate per pair.
- [ ] Licensing decision before binaries ship: dynamic shared library default.
- [ ] `describe()` reports engine id, profile, independence, and `canonicalProof`.

**Acceptance**

```console
$ ./conformance/run --suite cross-engine
$ ./engine-java/dist/sumo --version
$ ./bin/sumo gate --platform graal --json
```

- [ ] T1 parity on the core profile.
- [ ] All tamper variants refused by both checkers.
- [ ] Within-engine byte stability across runs.
- [ ] T3 passes only where declared.
- [ ] No platform code reaches into engine internals.

**Kill.** If the Java port requires engine changes, the spec is underspecified; fix the spec, not the port.

---

### M12 — Reach and hardening

**Goal.** Breadth adapters, full codegen, limits, fuzzing, chaos, soak, metrics, and product acceptance.

**Tasks**

- [ ] `platforms/{k8s,linux,ci,terraform,dbt,openapi,git,env,iam}` at their declared levels.
- [ ] `platforms/k8s`: manifests, NetworkPolicy, SBOM; watch (`sealed`); admission door.
- [ ] `platforms/linux`: graduate `observe.sh` to L1/L2; `sumo guard` in CI.
- [ ] `platforms/ci`: pipeline order, fork-secret exposure, exit-code door.
- [ ] `codegen` full: validators, rule synthesis, codecs, CLI verbs, `--json` schemas, docs, fixtures.
- [ ] `sim/`: seeded event loop, logical clock, deterministic delivery, fault injection.
- [ ] Limits: term depth, facts per envelope, blob bytes, closure depth, proof nodes, unification budget, materialized atoms, answer bindings.
- [ ] Quotas: per-peer token buckets, store quota, `quotaExceeded` + `REFUSE`, journaled.
- [ ] Fuzzing: grammar-aware KIF/JSON/cert fuzz; crash, hang, budget escape, false pass fail the build.
- [ ] Chaos peers: partition, delay, reorder, duplicate, lie, pin mismatch, revocation mid-flight, clock jump.
- [ ] Long-running two-peer, two-architecture soak; checkpoint chain retained.
- [ ] Metrics: hand-written LOC per platform, kernel-internal reaches (must be 0), adapter time, coverage distribution, `unknown` rate by code.
- [ ] Product acceptance across NixOS + Graal + k8s: correctness, minimality, honesty, budget.
- [ ] Pin-only negative test: a gate that attempts network I/O or reads outside its pins fails.
- [ ] Docs and README generation: `tools/build-readme.sh` includes the new spec and commands.

**Acceptance**

```console
$ ./conformance/run --suite all
$ ./conformance/run --suite negative --network
$ ./tools/check-readme.sh
$ ./run-tests.sh
$ ./demo/run
```

- [ ] Every adapter declares its level and refuses unsupported verbs with codes.
- [ ] The subclass rule is enforced: a parallel `Listener` is rejected.
- [ ] `unknown` reasons are closed-enum only.
- [ ] A false `pass` under any explored schedule fails the build.
- [ ] The negative network test fails the gate as required.
- [ ] Generated equals committed; README is generated.

---

## 7. Dependency graph and order

```
M0 ─▶ M1 ─▶ M2 ─▶ M3 ─▶ M4 ─▶ M5 ─▶ M6
                              │      │
                              │      ├─▶ M7 ─▶ M8 ─▶ M9
                              │      │           │
                              │      │           └─▶ M10
                              │      └─▶ M11 (after M5; product after M6)
                              └────────▶ M12 (after M7/M9/M10/M11)
```

Rules:

- M6 is the **product gate**. Do not start M8 before M6 proves W1 useful.
- M7 may start after M6; it depends on M1 and the NixOS adapter.
- M8 depends on M5 and M6; M9 depends on M8.
- M10 depends on M6 and M7.
- M11 depends on M5 for the checker and M2 for the semantics; it can run in parallel with M7–M10, but its integration gate comes after M6.
- M12 is the only milestone that may depend on all others.

Parallel workstreams that are safe:

| Stream | Milestones | Constraint |
|---|---|---|
| Spec/conformance | M0, M1 | must not change semantics after M2 without a vector |
| Engine | M2 | freezes the public `eval` shape after M2 |
| Verdict/coverage | M3, M4 | `Answer` constructor is fixed after M3; coverage adds fields only |
| Checker | M5 | independent; can start once the cert schema is stable |
| Product | M6 | depends on M2–M5 |
| Adapters | M7, M11 | must not add core semantics |
| Wire | M8, M9 | optional; never blocks M6 |
| Control | M10 | depends on bundles and adapters |
| Hardening | M12 | last, but fuzz harness starts at M1 |

---

## 8. Conformance and test strategy

### 8.1 Test layers

| Layer | What it proves | Where |
|---|---|---|
| Unit | Each function is total and bounded | `tests/unit/` |
| Property | Canonical round-trip, hash stability, idempotence, edit locality | `tests/property/` |
| Vector | Spec semantics, one case per rule and reason code | `conformance/vectors/` |
| Differential | Engine vs checker, engine vs engine on the common profile | `conformance/adapters/` |
| Golden | CLI output, certificate bytes, scene transcripts | `conformance/golden/` |
| Adversarial | Tamper, rogue peer, pin mismatch, quota, fuzz, budget escape | `conformance/adversarial/` |
| Integration | NixOS build, container harness, two-peer cell | `demo/`, `container/` |
| Simulator | R1-F under explored schedules | `sim/` |

### 8.2 Vector format

Language-neutral JSON with KIF strings:

```json
{
  "id": "core/naf-blocked-001",
  "spec": "10.5",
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

- Every spec section has at least one vector.
- Every reason code has a positive and a negative vector.
- Every bug fix adds a vector; the vector is the regression test.
- Vectors are hashed in `corpus/pins.json`; changing a vector is a spec change.

### 8.3 Adapter protocol

Every implementation exposes the same local ABI:

```console
$ adapter describe --json
$ adapter eval < vector.json --json
$ adapter check < cert.kif --context ctx.json --json
```

The conformance runner:

1. reads vectors;
2. invokes each adapter;
3. compares semantic fields (T1);
4. compares canonical bytes twice per engine (T2);
5. compares bytes across engines only when both declare `canonicalProof` (T3);
6. records failures with both outputs.

### 8.4 CI gates

Every commit:

- [ ] `./run-tests.sh` (the original 27 + new unit tests).
- [ ] `./conformance/run --suite kif,core,verdict,coverage,cert`.
- [ ] T1 semantic parity across available engines on `core`.
- [ ] T2 byte stability twice.
- [ ] Cross-checker both directions; four tamper variants refused.
- [ ] Negative pin-only test: no network, no out-of-pin reads.
- [ ] Canonical-only acceptance: non-canonical input rejected.
- [ ] Fuzz smoke: no crash, hang, budget escape, false pass.
- [ ] Generated equals committed; README equals generated.

At M6 and later, add:

- [ ] Scenes 01–05 byte-stable twice.
- [ ] NixOS gate integration.
- [ ] `sumo status --json` schema check.

At M8 and later, add:

- [ ] Wire goldens: hash, signature, epoch, replay, negotiation.
- [ ] Rogue/tamper/partition reason codes byte-stable.

At M12, add:

- [ ] Chaos suite under all explored schedules.
- [ ] Long-running soak with checkpoint retention.
- [ ] Adapter kit per declared level.

### 8.5 Determinism rules

- Same engine, same inputs, same bytes, twice.
- Cross-engine byte identity is not required unless declared.
- Proof selection is fixed, not search-based.
- Test fixtures are timeless; production rejects fixtures for current verdicts.
- The simulator is single-threaded, logical clock, seeded PRNG.
- The real harness asserts **answer equivalence**, not byte identity.

---

## 9. Security, limits, and failure behavior

### 9.1 Defaults

| Limit | Default | Behavior on exceed |
|---|---|---|
| term depth / nodes per fact | 64 / 4,096 | `resourceLimitExceeded` |
| facts per envelope / bytes | 10,000 / 1 MiB | `resourceLimitExceeded` |
| blob bytes / closure depth | 64 MiB / 8 | `blobUnavailable` / refuse |
| proof nodes / steps / rounds | 50,000 / 100,000 / 1,024 | `resourceLimitExceeded` |
| unification budget | 5,000,000 steps | `resourceLimitExceeded` |
| materialized atoms | 2,000,000 | `resourceLimitExceeded` |
| answer bindings | 100,000 | `resourceLimitExceeded` |
| pack bytes / depth | 256 KiB / 32 | `resourceLimitExceeded` |

Limits are in the evaluation context because they change answers.

### 9.2 Failure behavior

- Parse failure → `schemaInvalid` or `nonCanonicalInput`; never a guess.
- Missing premise → `unknown` with the missing family; never `false`.
- Unattested negation → blocked instance; `unknown(observationNotSealed)`.
- Missing feed pin → `unknown(feedPinMissing)`; no absolute claim.
- Stale feed → `staleKnowledge`; findings stay `historical`.
- Pin mismatch → `REFUSE(pinMismatch)`; no coercion.
- Signature/hash failure → `signatureInvalid` / `hashMismatch`; journal.
- Unauthorized scope → `peerUnauthorized` / `scopeNotOwned`; journal.
- Expired epoch/revoked key → reject regardless of TTL.
- Quota exceeded → `quotaExceeded` + `REFUSE`; journal.
- Apply precondition drift → `REFUSED(preconditionDrift)`.
- Ambiguous apply → `NEEDS_OPERATOR(applyAmbiguous)`; never assume success.

### 9.3 Crypto boundary

- `instanceId = sha256(instancePublicKey)`; platform and pins are HELLO attributes.
- Peer identity keys are offline and pinned in `peers.kif`.
- Instance keys are short-lived, epoch-bound, certified by the peer identity key.
- Revocation is signed by peer identity keys; `revocationListHash` is in the context.
- First signer implementation: `ssh-keygen -Y sign` / `-Y verify` with ed25519; no custom crypto.
- The Nix side never signs or verifies in pure eval; the agent SDK does.

### 9.4 Negative tests are mandatory

- A gate that performs network I/O **must fail**.
- A gate that reads outside its pin set **must fail**.
- A checker that shares code with the engine **must fail** an import test.
- A pack that escapes its budget **must fail**.
- A non-canonical envelope **must be rejected**, not normalized.
- A `pass` outside a cell **must be impossible**.

---

## 10. Migration and compatibility

### 10.1 Strangler sequence

1. Add `lib/` and `spec/`; keep every old path.
2. Move one module; add a shim; run all tests.
3. Move the next module; repeat.
4. Delete a shim only when `grep` shows no imports and one full conformance run passes.
5. Move corpus directories in one commit; update paths; run all tests.
6. Move the CLI last; keep `bin/sumo` as the root wrapper.

### 10.2 Compatibility promises

| Surface | Promise |
|---|---|
| `bin/sumo` commands | Stable verbs; new verbs additive; `--json` schema versioned. |
| `lib/kif.nix` | Shims until M6; deprecated after. |
| `datalog.nix` | Shim until M6; deprecated after. |
| `proof-check.nix` | Legacy comparator only; not normative after M5. |
| `system.kif`, `rules.kif` | Root paths until M2; then `corpus/` with symlinks. |
| `.demo-baseline.txt` | Updated only with a reviewed semantic change; diff is the review. |
| README | Generated; never hand-edited. |

### 10.3 Baseline discipline

- `./demo/run` output is a test.
- A semantic change updates `.demo-baseline.txt` in the same commit and explains the diff.
- `./conformance/run --suite baseline` compares the current output to the baseline and reports the first differing line.
- A baseline change without a spec/vector change is a bug.

---

## 11. Risks and kill criteria

| Risk | Signal | Response |
|---|---|---|
| Coverage closure is intractable | probe misses the budget; closure size explodes | Restrict to bounded cells by construction; ship findings-only; drop `pass`. |
| Checker is not independent | it imports `lib/` or needs engine internals | Shrink the checkable core; fix the spec before adding features. |
| W1 is not useful | an operator does not use the gate after M6 | Stop; keep the single-platform loop; do not build the wire. |
| Lens laws fail on real artifacts | edit locality or round-trip fails | Lenses stay one-way; repair stays hand-written for that adapter. |
| No cross-owner policy | no named policy requires two owners | Do not build Mode F; Mode C remains a demo. |
| Java port needs engine changes | the port cannot conform without changing `lib/engine` | The spec is underspecified; fix the spec, not the port. |
| Adapter LOC too high | hand-written platform code exceeds the budget | Redesign the ABI; do not add another adapter. |
| Scale probe fails | the query model misses an order of magnitude | Redesign the query model before M2; do not build the kernel. |
| Wire adds no trust | a colocated cell is no better than centralizing facts | Stay at Mode S; the wire is optional. |
| Codegen drifts | generated output is not committed or not diffable | Generate only what has a law and a review path. |

**Global kill:** if a `pass` cannot be made sound and tractable, ship findings-only. Findings federate freely; `pass` is the expensive, rare product. That is the honest outcome, not a failure.

---

## 12. Non-goals and deferred work

### 12.1 Non-goals (semantic, permanent)

- No distributed fixpoint, consensus, or global clock.
- No fleet-wide `pass`, ever.
- No cross-engine byte-identical certificates by default.
- No well-founded semantics; unstratifiable rule sets are refused.
- No absence claims from `scan` or `sampled` sensors.
- No absolute, non-relativized knowledge claims.
- No TOFU, anonymous attestation, or auto-applied trust root.
- No atomic fleet pack cutover.
- No remote execution bus; actuation is local.
- No schema mapper that guesses; unmapped concepts return `null`.
- No belief logic, introspection, or nested belief reasoning.

### 12.2 Deferred, but in scope eventually

- [ ] Mode X (cross-organization) — out of scope for v1; named, not implied.
- [ ] `NOTIFY` / `SUBSCRIBE` — after Mode F is stable.
- [ ] NATS, mDNS, HTTP+SSE, mTLS — after stdio and HTTP+JSON.
- [ ] IAM semantics — research, not an afternoon.
- [ ] Terraform plan gate — after the L0 lift is stable.
- [ ] dbt/OpenAPI/git/env adapters — L0 breadth after the contract is falsified.
- [ ] WASM/Truffle embeddings — only after the C-ABI form.
- [ ] Hash agility — deferred; risk accepted and recorded in `spec/limits.md`.
- [ ] Generated native-image reachability metadata for arbitrary target programs — not derivable; only the kernel’s own image metadata is generated.
- [ ] FactStore-as-a-product — the store is a module, not a service to sell.

---

## 13. Spec coverage matrix

Every section of the merged spec maps to a milestone and a test suite. No section is orphaned.

| Spec area | Milestone | Suite |
|---|---|---|
| §0 thesis, design rules, boundary | M0 | baseline |
| §1 invariants R1–R15 | M0, M3, M5, M8 | verdict, cert, wire |
| §2 architecture, ownership, repo | M0 | baseline |
| §3 canonicalization, profiles, ids | M1 | kif |
| §4 terms, facts, source classes, FactMeta | M1 | kif |
| §5 scopes, families, ownership, sensor grades | M1, M2, M4 | core, coverage |
| §6 feeds and relativization | M3 | verdict |
| §7 verdicts, lattices, reason codes | M3 | verdict |
| §8 freshness and time | M3, M5 | verdict, cert |
| §9 KIF/1 grammar and rule fragment | M1 | kif |
| §10 evaluation semantics | M2 | core |
| §11 policies, packs, relaxation | M3 | verdict |
| §12 certificates and context | M5 | cert |
| §13 coverage calculus | M4 | coverage |
| §14 independent checker | M5 | cert |
| §15 engines, profiles, parity | M2, M5, M11 | core, cert, cross-engine |
| §16 upper domain, extensions, crosswalks | M1, M6, M7 | core, lens |
| §17 codegen, lens laws, exhaustiveness | M7, M12 | lens |
| §18 platform ABI, levels, doors, adapters | M6, M7, M11, M12 | adapter |
| §19 FactStore | M6 | store |
| §20 wire, performatives, transports | M8, M9 | wire |
| §21 identity, trust, revocation, ceremony | M8, M9 | wire, federated |
| §22 federated reasoning, conflicts, recursion | M9 | federated |
| §23 control, bundles, apply, rollout | M10 | control |
| §24 dashboard and self-observation | M6, M9 | scene, dashboard |
| §25 security, limits, fuzz, quotas | M2, M12 | limits, adversarial |
| §26 build, CI, simulator, metrics, licensing | M0, M11, M12 | all |
| §27 scenes 01–07 | M6, M8, M9 | scene |
| §28 phases, probe, kill criteria | M0, all gates | probe, conformance |
| §29 non-goals | M0 | review |
| §30 honest limits | all | review |

---

## 14. First actions (next PR-sized changes)

These are the immediate steps, in order. Each is independently reviewable.

### PR 1 — Constitution skeleton

- [ ] `spec/VERSION`, `spec/README.md`, `spec/glossary.md`.
- [ ] `spec/schema/{factmeta,claim,belief,certificate,answer}.schema.json`.
- [ ] `corpus/pins.json` with current hashes.
- [ ] `conformance/run` skeleton with `baseline`.
- [ ] `docs/sumos/README.md` marks the old drafts historical.
- [ ] No code changes.

**Review:** the D1 vocabulary is used consistently; no section still says “attestation” where it means claim/belief.

### PR 2 — Canonical KIF

- [ ] `lib/kif/{parse,print,canonical,hash}.nix`.
- [ ] `lib/kif.nix` shim.
- [ ] `lib/model/{term,fact,meta}.nix`.
- [ ] `tests/property/kif-roundtrip.nix`, `tests/property/hash-stability.nix`.
- [ ] `conformance/vectors/kif/*.json`.

**Review:** 5,505 forms round-trip; hashes match; old tests pass.

### PR 3 — Engine `(M, B)`

- [ ] `lib/engine/{stratify,synthesize,congruence,materialize,naf,interval,builtins,limits}.nix`.
- [ ] `datalog.nix` shim.
- [ ] `conformance/vectors/core/*.json` for every semantic rule.
- [ ] `tests/property/determinism.nix`.

**Review:** blocked instances visible; soft rules excluded; unstratifiable refused; demo diff explained.

### PR 4 — Answer and findings

- [ ] `lib/verdict/{answer,lattice,reasons,finding}.nix`.
- [ ] `lib/policy/{object,pack,compose,relax,requiredGrade}.nix`.
- [ ] `lib/feed.nix`.
- [ ] `conformance/vectors/verdict/*.json`.
- [ ] `bin/_sumo.nix` uses the new answer; `bin/sumo ask` JSON.

**Review:** `pass` refused without cell/coverage; findings monotone; relaxation shows `P@R`.

### PR 5 — Coverage and `pass`

- [ ] `lib/coverage/{closure,discharge,cell,fraction}.nix`.
- [ ] `conformance/vectors/coverage/*.json`.
- [ ] `sumo policy show` prints the closure.
- [ ] `Answer` constructor accepts `pass` only inside a bounded, fully covered cell.

**Review:** no false `pass`; every missing family named; fleet query returns fraction + code.

---

## Appendix A — Command examples

```console
# Mode S
$ sumo init --platform nixos
$ sumo gate --config ./configuration.nix
$ sumo explain '(policyViolation com.acme.app NoFirewallAllowance)'
$ sumo check ./cert.kif --context ./ctx.json
$ sumo plan '(policyViolation com.acme.app NoFirewallAllowance)'
$ sumo apply ./bundle.json --dry-run

# Breadth
$ sumo lift oci ./fixtures/image.json
$ sumo lift maven ./fixtures/pom.xml
$ sumo ask '(vulnerable ?a CVE-2026-9999)' --scope cell:prod-eu

# Mode C
$ sumo peer hello --peers ./peers.kif
$ sumo wire serve --peers ./peers.kif
$ sumo wire send ./claim.json --to peer:sha256:…

# Mode F
$ sumo ask '(violation ?x NoCriticalRunningCVE)' --scope fleet:acme --json
$ sumo export --scope host:nixos-1 --as-of snap-…
$ sumo peer revoke --key peer:sha256:… --reason keyCompromise
```

## Appendix B — API stability

| Surface | Stability | Change process |
|---|---|---|
| Canonical KIF bytes | Frozen per spec version | Spec change + vectors + re-conformance |
| Canonical JSON bytes | Frozen per spec version | Spec change + vectors + re-conformance |
| `Answer` JSON | Versioned (`sumo-answer/1`) | Additive fields only in a minor version |
| `Certificate` KIF | Versioned (`sumo-cert/1`) | New version + N−1 adapter |
| CLI verbs | Stable | Additive; removal needs a deprecation window |
| `lib` facade | Stable after M2 | Additive; internals move freely behind it |
| Local ABI | Versioned (`sumo-abi/1`) | N−1 adapter for one release cycle |
| Wire | Versioned (`sumo-wire/1`) | N−1 adapter; mixed-version fleet is a test |

## Appendix C — One-page mental model

```
fact      = atom + meta
claim     = signed facts about a scope I own
belief    = what I hold, graded, defeasible
proof     = what anyone can re-run
answer    = findings + coverage + compliance + cell + relativeTo + support + reasons
verdict   = local object: pass | violation | drift | conflict | unknown | unsupported

lift      → claim → intake → belief → eval → (M, B)
(M, B)    → answer → select → certificate → check → checked answer
checked   → edit → rank → bundle → apply → re-lift → re-gate → settled
```

**The spec, corpus, and conformance suite are the platform. Engines are profile-certified plugins. Platforms are lenses plus one door with declared sensor grades. The SDK owns the tick and a crash-safe apply. The wire is proof-carrying KIF between checkers that adjudicate trust, freshness, and coverage against an explicit context.**

> Findings federate freely. `pass` is earned only inside a bounded, sealed, fully covered cell. Knowledge is always relative to its pin. Every gap is an `unknown` with a machine-readable reason.
