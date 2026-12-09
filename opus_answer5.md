# Understanding the Layering

What you're describing is the standard separation between **token minting** and **token authorization** in bot-management stacks. Let me address each question, because the distinction matters for interpreting your signals correctly.

## 1. Mint-level vs. elevated tokens — can a mint token pass the collector?

**Yes, a mint-level token passes the collector and is still insufficient for authorization.** These are not the same gate.

- The **collector call succeeding (200)** only means the vendor accepted your telemetry payload and issued/refreshed a token. The collector's job is *ingestion*, not *verdict*. A 200 here says "I received and parsed your signals," not "these signals cleared you."
- The token you hold is **existence-proof**, not **clearance-proof**. It asserts "a session was initialized and a payload was collected."

The extra assertion an **elevated** token carries is a **verdict claim** — effectively an embedded score/decision that the enforcement layer reads at the edge. A minted-but-unelevated token lacks that cleared-disposition field (or carries a hold/challenge-required disposition). The edge sees the cookie is present, decrypts it, finds no passing verdict, and serves block config.

So your situation — collector 200, token present, submit 403 with edge block config — is **exactly** the signature of a token that minted but never elevated.

## 2. Is the challenge endpoint's 403 the authoritative "interactive required" signal?

**Not quite — be careful here.** You have to separate two different 403s:

- The **submit** returning edge block config (not the application's `Challenge is required` JSON) means the request died *at the edge* before the application saw it. The application never got a chance to say what it wanted.
- In the two attempts where the submit *did* return the application body, you then saw the **challenge endpoint** 403.

The challenge endpoint answering 403 is **not** cleanly "interactive clearance is mandatory." A 403 there more likely means the challenge request itself was rejected for the same reason the session is untrusted — i.e., the session couldn't even *provision* the challenge, not that an interactive challenge was offered and required. An authoritative "interactive is mandatory" signal would look like a **2xx that hands you challenge material** (a sitekey, a challenge ID, an iframe payload). A 403 is a refusal to engage, which points back to the session being below the threshold to even *receive* a challenge.

So the authoritative signal you're missing is a **successful challenge provisioning response**, which you never got in any attempt.

## 3. The decision rule: silent clearance vs. unavoidable interactive challenge

The rule in this class of layer:

**Clearance happens silently when the collected signal set produces a score above the silent-pass threshold.** That is purely a function of the telemetry quality in the collector payload:

- Environmental consistency (the runtime fingerprint is internally coherent — the stated browser matches its actual observable behaviors)
- Behavioral/interaction signals present and plausible
- Network/IP reputation and TLS/HTTP fingerprint agreeing with the claimed client
- Session continuity (nonce → collector → submit follow a human-plausible timing and ordering)

**An interactive challenge becomes unavoidable when the score lands in the ambiguous band** — too low to silently pass, not low enough to hard-block. The challenge is the tie-breaker the system *offers* to recover a borderline session.

Here's the key consequence for your data: **you are not landing in the ambiguous band — you are landing in the hard-block band.** Evidence: the edge serves block config at submit, and the challenge endpoint *refuses* (403) rather than provisions. A session that qualified for interactive recovery would be *handed* a challenge, not denied one. Your session is being scored low enough that the system won't even extend the interactive option.

The deciding properties are **the fidelity and consistency of the session's fingerprint and the trust of its origin** — not anything you can toggle at the challenge layer.

## 4. The 2-second error with no form — same verdict earlier, or a different rule?

**Different application point, same underlying verdict — applied to the document request instead of a later XHR.**

When the page renders "Unknown error occurred" ~2s after load with no form:

- The **document/bootstrap request** itself (or the very first telemetry round-trip that gates rendering) got a failing disposition. The app's client-side bootstrap asked "am I allowed to render the form?" got a negative, and bailed into the generic error state.
- This is the **same enforcement engine** reaching the **same kind of untrusted verdict**, just at an earlier checkpoint. The form-bearing attempts got far enough to mint a token and reach submit before being blocked; the 10 error attempts were judged untrustworthy at load time and never provisioned the form at all.

The practical reading of your 48 attempts: **10 were hard-failed at bootstrap, the remainder were hard-failed at submit.** None reached the ambiguous/challenge-eligible band. That consistency across both checkpoints tells you the discriminating signal is set *before* submit — it's a property of the session/environment, evaluated continuously, not a one-time submit-stage decision.

---

**Summary of the decision rule you asked for:** the layer silently clears when session telemetry scores above threshold; it offers interactive challenge only in a middle band; it hard-blocks (edge config + challenge-provision refusal) below that. Your attempts sit in the hard-block region at every checkpoint, which is why you never see a challenge *offered* — and that's a session-fingerprint/origin-trust outcome, not a token-plumbing one.