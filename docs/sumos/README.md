# SUMO Fabric — historical drafts

These files are **historical design inputs**, not normative.

| File | Role |
|---|---|
| `sumo_os1.md`, `sumo_os2.md` | Early SUMO-OS drafts: platform SPI, wire, boundary rule. |
| `sumo_os3.md` | Federation draft: adapter ABI, FactStore, transports, trust framing. |
| `sumo_os4.md` | Fabric draft: five verbs, metavisor functor, codegen, conservative extensions. |
| `sumo-os.intersect1234.md` | Intersection model: claim/belief/proof, grades, modes S/C/F/X, parity tiers. |
| `sumo_os.union1234.md` | Union semantics: KIF/1 grammar, evaluation, coverage, certificates, control. |

**Fresh specification and plan:** [`../../TODO9.md`](../../TODO9.md) — product-first: vertical slice, Go engine, canonical JSON, any valid proof.

**Reference semantics:** [`../../TODO8.spec.md`](../../TODO8.spec.md) — version `3.0`, merges the union semantics with the intersection model. Superseded for new work by TODO9, but remains the full reference for coverage, federation, control, and trust.

**Historical implementation plan:** [`../../TODO7.md`](../../TODO7.md) — milestone-gated plan for TODO8.

Do not edit these drafts to change behavior. Change `TODO9.md` for new work, or `TODO8.spec.md` for the full reference; add a conformance vector for every semantic change.
