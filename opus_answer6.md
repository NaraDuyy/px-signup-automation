You've isolated the variable well. Let me answer each directly.

## 1. Are origin reputation and fingerprint consistency in the same decision?

In this class of layer, generally **no** — they are evaluated at different stages, and origin class is upstream.

The architecture is tiered. IP/ASN reputation is scored at or before the edge accepts the connection, before any meaningful client telemetry is parsed. Fingerprint consistency is a *client-trust* signal that feeds a later scoring stage. When the origin lands in a hard-block band, the later stage often doesn't get a chance to matter — the decision is already made, and the consistency score, however perfect, is scored against a ceiling it cannot raise.

So to your framing: a perfectly consistent client does **not** compensate for a datacenter origin in the hard-block band. They are not fungible inputs to one score. Consistency buys you headroom *within* a trusted-enough origin band; it does not move you between bands. Datacenter ASN across multiple ASNs and countries producing the identical result is the signature of a band assignment, not a score you can out-argue.

## 2. If origin is binding, does any client signal change the outcome?

For a hard-block band: effectively no. The decision is final before the client "speaks" in any way that counts. The 403 with the edge's block config is the tell — that's an edge-level verdict, not an application verdict. The challenge endpoint also answering 403 instead of provisioning is the confirming detail: a challenge is what you get when the system is *undecided* and wants more signal. Refusing to provision a challenge means the system is not soliciting client input because it has already concluded. There is nothing the client can say because the microphone is off.

The only thing that moves a hard-block origin decision is the origin.

## 3. Discriminating "hard-blocked by origin" vs. "hard-blocked by a hidden inconsistency"

Using only what you can record, here are the discriminators. Each is a single observation that separates the two causes:

| Signal | Origin-blocked | Hidden inconsistency |
|---|---|---|
| **Challenge endpoint behavior** | Refuses (403), never provisions | Provisions a challenge, *then* fails it — the system wanted more signal and your client gave a wrong answer |
| **Invariance across ASN/country** | Identical result everywhere (you have this) | Result *varies* with something other than origin — some sessions get further |
| **Block-config identity** | Byte-identical edge block body every time, same headers | Different block reasons / varying bodies / application-layer 403 rather than edge-layer |
| **Where the 403 originates** | Edge config, before app logic | Application 403 with app-specific body |
| **Timing of refusal** | Refusal is flat and early, no variance tied to client behavior | Refusal correlates with a specific client action or field |

Now apply them to your recorded facts:

- Identical result across multiple ASNs and countries → **origin band**.
- Challenge endpoint refuses rather than provisions → **origin band**. This is your strongest single discriminator. A hidden-inconsistency block would still typically *offer* the challenge and let you fail it.
- The 403 carries the edge's block configuration, not an application body → **edge-level, origin band**.

The one fact that is *not* explained by origin alone:

- **The ~20% that fail at 2 s with a generic error and no form.** That's a different failure mode. A pure origin block is uniform; a 2-second post-load generic error that suppresses the form is an application-side or render-path failure, possibly a separate heuristic (early bot-check script making its own call and short-circuiting). This 20% is where a hidden inconsistency, if one exists, would actually live. The 90%-refused-at-submit population is behaving exactly like an origin band and is not worth further client-side investigation.

**Bottom line:** the submit-path 403s are origin-bound and final; no client signal in that path changes the verdict. If you want to prove there's *also* a consistency defect, the only place the data leaves room for it is the 20% early-failure cohort — diff those sessions against the ones that at least reach the submit, and look specifically for a signal that provisions a challenge somewhere. If nothing ever provisions, there is no inconsistency to find; there is only the origin.