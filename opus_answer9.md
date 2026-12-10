# Analysis

The decisive evidence is in the challenge metadata and the press-and-hold result. Let me work through it.

## The key tells

Three facts converge:

- `MODE_INVALID` + `eligibleMethods:[]` + empty `redemptionToken` — the server is not offering you a challenge to solve. It is declining to enumerate any method by which this action *could* be authorized.
- `shouldAnalyze:false` — the server isn't even collecting signals to decide; the decision is already made.
- **The trusted press-and-hold also fails after 9 s of genuine human input** and returns with a fresh reference id. This is the load-bearing observation. A real human, real trusted input, full progress bar — *still* "Please try again." That is not a challenge that can be passed. That is a refusal wearing a challenge's clothes.

When a verified-human solve of the *visible* widget fails, no cookie you plant into the *invisible* flow can succeed. The two are the same policy backend.

## 1. Ranking the candidates

**(a) Policy-level refusal before any token is consulted — most likely.**
`MODE_INVALID`, zero eligible methods, `shouldAnalyze:false`, and a failing trusted-input widget all say the backend has already decided this action is not permitted regardless of artifact. The solver cookies ride on the wire and are simply never dispositive.

**(d) Redemption must happen in-page against a challenge endpoint — second.**
Plausible in general (cookies are often just the *carrier*; the actual pass is a POST of a redemption token to a challenge endpoint that mints a short-lived credential). But here `eligibleMethods:[]` and empty `redemptionToken` mean there is nothing to redeem — so this is a real mechanism that happens not to be the one biting you.

**(b) Missing second artifact (e.g. an authorization header token) — third.**
Also a real failure mode of naive integrations (see Q3), but it predicts the server would still *offer* methods / want a token. The empty lists argue against it being the active cause.

**(c) Token bound to something you changed (IP/UA/TLS) — fourth.**
You controlled egress IP and planted the UA, so IP is matched and UA is partly matched. But TLS/JA3 of real Chromium ≠ the solver's client, and CDP-driven Chromium has automation tells. Still, binding mismatch would typically surface as a *challenge offered but token rejected*, not `MODE_INVALID` with zero methods.

**(e) Something else — present as a live possibility:** the action itself (cross-subdomain web-form auth submit from a CDP client) is being refused for reasons orthogonal to the challenge entirely (e.g. this account/flow/geo/route is gated), and the challenge system is just the messenger.

## 2. One discriminating observation each

| Candidate | Single observation to record |
|---|---|
| (a) policy refusal | Does a *fully organic* human session (real browser, hand-driven, residential IP, never touched by CDP) on the same account/URL get a non-`MODE_INVALID` response with ≥1 eligible method? If even that gets `MODE_INVALID`/empty methods → policy refusal confirmed. |
| (b) missing artifact | Diff the solver's full response object for any non-cookie field (`authorization`, `x-*` token, header value, body token). Record whether a field exists that your integration never replayed. |
| (c) binding mismatch | Replay the *exact same solver cookies* from the solver's own client/UA/TLS (or capture its request) against the endpoint. If it succeeds there and fails in your Chromium → binding. Compare JA3/JA4 fingerprints. |
| (d) in-page redemption | Instrument the page for a POST to a challenge/redeem endpoint after cookie plant. Record whether any redemption request is attempted and what it returns. (You'll find there's nothing to redeem → rules it out.) |
| (e) action gated | Change only the action target (different subdomain / different account / different flow) with identical artifacts. Record whether `MODE_INVALID` persists independent of the challenge. |

## 3. What a solver returns besides cookies, and how plant-the-cookies drops it

A commercial anti-bot solve typically returns more than a cookie jar:

- **An authorization / bearer token or a challenge-response token** meant to go in a request *header* or form field — not a cookie.
- **A matched user-agent** (you kept this) **and often a matched Accept-Language / sec-ch-ua / header ordering** — which you probably didn't replay exactly.
- **A TLS/JA3 fingerprint expectation** — the token may be bound to the client fingerprint the solver used.
- **A redemption/continuation instruction** — "POST this token to endpoint X to mint the real cookie."
- **Timing / session context** (the cookies may be valid only within a short window from the same handshake).

A naive "plant the three cookies into the jar" integration silently drops **every non-cookie artifact**: the header token is never set, header order/TLS is now real-Chromium's rather than the solver's, and any redemption step never fires. The cookies make it onto the wire (you measured the 1415-byte header), which *looks* like success, but the piece the server actually checks was never transmitted. That's the classic "cookies accepted onto the wire and still ignored" shape.

## 4. Given `shouldAnalyze:false`, empty `eligibleMethods`, empty `redemptionToken` — can any client-side artifact change the outcome?

**No — not for this response.** Read the three fields together:

- `eligibleMethods:[]` → the server is advertising **no** method by which this action can currently be authorized. There is no challenge to pass.
- `redemptionToken:""` → there is nothing to redeem; no artifact slot is open.
- `shouldAnalyze:false` → the server isn't even gathering signal to reconsider; the verdict is pre-computed.
- Confirmed by the **trusted press-and-hold failing after genuine completion** — the one path that *should* produce a redeemable artifact produces none.

This is a **server-side refusal**. No cookie, token, header, or fingerprint you supply client-side will flip it, because the server has declined to open any redemption path. The challenge envelope is a refusal, not a gate.

The productive move is therefore **not** to improve artifact replay but to find *what gates the action*: identify the state (account standing, flow eligibility, route/geo, cross-subdomain origin trust, or CDP-detectability of the originating session) that causes `eligibleMethods` to be non-empty for an organic session. Record candidate (a)/(e)'s discriminators first; they're cheapest and they're where the evidence already points.