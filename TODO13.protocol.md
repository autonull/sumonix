# TODO13.protocol — the wire

**Status.** Normative; companion to `TODO13.md`, cited wherever it says Protocol. Phase-tagged: `v1.2` federation, `v2` roots, epochs, control. Every object named here is a §2 object; every id is in `plan/registry.jsonl`.

## 1. Transport and envelope

HTTP/1.1 over loopback for Mode C, TLS for Mode F; one endpoint per instance, `POST /sumo/v1/{performative}`, bodies canonical (`sumo-cbor/1`). Objects are fetched by `GET /obj/{cid}` as a CAR. No custom framing. A subscription is a standing ASK answered by a `text/event-stream`.

Envelope: `{seq, from, to, epoch, kind, replyTo, pins, body, sig}`. `seq` is per-sender and monotone; at or below the last seen it is `replay`, discarded. `from`, `to`, `kind`, `seq` are inside the signed bytes, so a kind swap is not forgeable. The envelope never carries a bare derived fact and never a trusted verdict.

## 2. Four performatives, four patterns

| Kind | Request | Response |
|---|---|---|
| `HELLO` | identity, epoch, levels, profiles, pins | `HELLO` or `REFUSE` |
| `CLAIM` | a signed claim or a root claim | ack or `REFUSE` |
| `ASK` | goal pattern and scope | `TELL` (facts, manifest, proof) or `REFUSE` |
| `TELL` | facts, manifest, optional proof, optional verdict | ack or `REFUSE` |

Four patterns, no new performatives: `REFUSE = TELL(unknown(reason))`; `FETCH = GET /obj/{cid}` carrying a blob hash; `SUBSCRIBE/NOTIFY = ASK` held open over SSE; `PROPOSE/ACCEPT = ASK(patch)` to the owner, answered `TELL(verdict)`. A proposal is a request to the owner, never a claim about another's scope. Silence is never "no": a timeout is `cancelled` for the caller and is recorded as such.

## 3. Roots, epochs, revocation, N-of-M

A root is a claim in a root-owned family: keys, ownership, `revoked`, `epoch`, `supersedes`. Epochs are monotone; rotation is a superseding root; revocation never deletes an object, it makes re-check refuse (`unauthorizedClaim`). N-of-M is a signature set over fixed bytes. **Trust is external:** `context.trustedRoots` is a verifier-side pin; a root carried in a bundle is checked for internal consistency only, never trusted because it signs itself. A trust-root change is out-of-band. Roots travel in the bundle, so every one of these checks is offline and re-checkable.

## 4. Journal: the state machine is the record set

Three durable records: `intent(bundleId, expectedSourceHash)`, `effect(effectId, beforeCid, afterCid)`, `verdict(intentId, status, proofCid)`. States are derived views; CAS, idempotency, WAL and rollback are properties of the record set, not a separate machine. One recovery rule: replay intents; intent without verdict means re-lift, compare `expectedSourceHash`, and journal; ambiguous effect means `needsOperator`. Rollback is declared per lens. A pack rollout is evaluated under both contexts, and the report is `answerA`, `answerB`, `delta`; incomparable policies are refused.

## 5. Planner

Recursion is computed locally over a pinned manifest union, bounded by `maxWireHops`; there is no cross-instance iteration. Federated completeness is a named conjunction; federated `pass` needs every conjunct and one bounded cell. Peers, roots and messages are claims in protocol families, evaluated by the same engine: `roguePeer` (positive evidence only), `stalePeer`, `conflict`, `divergentPeer` are derived, never asserted. A deterministic seeded simulator exercises lying peers, partitions, crashes and replays.

## 6. Refusal discipline, idempotency, limits

Every `REFUSE` names the performative, the reason code, the responsible pin or family, and `retryable`. `HELLO` pins are compared by exact equality; a mismatch is `semanticsMismatch`, `profileMismatch` or `pinMismatch(field)`, and there is no negotiation, no version range. Every mutating performative carries `idempotencyKey = CID(from, seq, kind, body.id)`; a duplicate returns the cached response byte-identically, so a retry after a lost ack is safe. `FETCH` is bounded by `maxBytes`; an oversize object refuses rather than truncates.

## 7. Redaction, quotas

A claim may mark a fact `redacted: true` with a hash-only body. It participates in proofs by CID and supports `believed`, never `proved`: it cannot be re-derived, so it cannot carry a `proved` proof.

Per peer: `maxAsks/s`, `maxBytes/s`, `maxOpenSubscriptions`. Exceeding a quota is `REFUSE(quotaExceeded)`, retryable, per-epoch and per-key, so a rotated key does not inherit a ban.
