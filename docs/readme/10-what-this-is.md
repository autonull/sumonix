## What it is

NixOS made the machine a **declared value**. It did not make the *implications*
of that value inspectable. A configuration can be valid and still contradict a
policy. A host can be declared healthy and still drift. A lockfile can resolve
and still ship a critical CVE. Today those questions are answered by a mix of
linters, ad-hoc scripts, and human memory.

sumonix puts the declarations, the package graph, and the observations into
**one SUMO-native knowledge base**, then reasons over them with Horn rules. It
does not replace Nix. It gives Nix a semantic layer: a place where facts are
typed, conclusions are derived, and every ground conclusion has a proof.

**The shape of the system:**

```text
facts  +  rules  +  a forward-chaining engine  →  { verdict, proof, repair }
```

Facts are data (declarations, observations, external evidence). Rules are logic
(SUMO axioms, synthesized relation properties, and your policy rules). The
engine is small and deterministic. The proof is the product.

**It holds a semantic model of itself — declared and observed.** The
configuration is the declared side. The running host is the observed side. The
engine reasons over both, so a contradiction is a fact before the build, and a
drift is a fact while the system runs.

**Who it is for:**

- **Platform engineers** who want a build to fail for a reason, not a log line.
- **Security and release engineers** who need to prove that a CVE path, a
  license, or a firewall rule is what they think it is.
- **Nix tooling developers** who want a small, pure kernel to build semantic
  layers on, without adopting a solver or a service.

**What makes it different:**

- **Not a linter.** A linter matches patterns. sumonix derives conclusions from
  a typed ontology and tells you which facts produced them.
- **Not a model.** There is no LLM in the reasoning path. The result is
  deterministic and reproducible from pinned inputs.
- **Not a dashboard.** A dashboard shows state. sumonix shows *why* the state is
  what it is, and what would have to change for the verdict to flip.
- **Not a new package manager.** The input is your existing NixOS configuration,
  `flake.lock`, nixpkgs metadata, and runtime telemetry.

**The long view:** configuration, nixpkgs derivations, CI pipelines, cloud
plans, APIs, data lineage, and runtime telemetry all contribute facts to one
knowledge base. The kernel does not change. Each new source is a converter, a
policy pack, and a demo query — see
[Application bootstraps](#application-bootstraps).

The layer map and data flow are in [Architecture](#architecture).

### Design principles

1. **The proof is the product.** A verdict without a re-checkable proof is an
   opinion.
2. **Honest by construction.** Unknown is a first-class answer. Unsupported
   forms are rejected with a reason, never dropped.
3. **Pure and offline.** Reasoning runs under `nix eval`; fetching is a separate,
   visible step.
4. **Extend by design.** New capabilities arrive as modules with their own test
   and demo, behind a flag, never on the eval path by default.
