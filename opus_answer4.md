# Mechanism Analysis

## 1. Which layer produces (a) vs (b)

**(b) is the edge/bot-management layer's own output.** The tell is in the body itself: it returns the bot-management vendor's bootstrap config — `appId`, `jsClientSrc` pointing at `client.<provider>.net/.../main.min.js`, `firstPartyEnabled`, `vid`/`uuid`. That is not an application payload; it is the WAF saying "this request carries no acceptable token, here is the client script you were supposed to have run to mint one." The `no-cache, no-store` headers are the edge refusing to let a block/clearance response be cached. **Token state: effectively absent or unrecognized** — the edge never saw a valid token tied to a completed client-side execution, so it hands back the material to start that execution.

**(a) is produced closer to the application / authorization tier.** `"Challenge is required to authorize the request"` with `code:0` is a semantic verdict: the request *reached* the point where authorization is evaluated, and the verdict was "you need a challenge-cleared token to proceed." **Token state: present and parsed, but not at the required assurance level** — the request got far enough to be adjudicated rather than bounced at the gate.

So the two bodies correspond to two different failure depths: (b) = never admitted, (a) = admitted but under-privileged.

## 2. Token states: "present but rejected"

For authorization the token must be: minted by the genuine client script, carried on the right cookie/header, and **still satisfying every binding the edge recorded at mint time**. Ways a present token is still rejected:

| State | Mechanism |
|---|---|
| **Never validated** | Token was *minted* (cookie set) but the client-side verification round-trip that elevates it never completed. It exists but carries no "cleared" assertion. This matches your case: page sets cookies, you read them, but you deliberately never solve → token stays at mint-level, never promoted. |
| **Expired** | Validation has a TTL. Your 135 s pin is suggestive — if the token's validity window is shorter than your fill-and-submit time, a once-valid token is stale at submit. |
| **Bound to a different address** | At mint the edge records the exit IP. If submit arrives from another IP, the binding check fails. (You've pinned this out — good — so this is now *excluded*, which is diagnostically useful.) |
| **Bound to a different User-Agent** | UA (and often a hash of client hints / JS-visible fingerprint) is folded into the token. If the UA the JS saw ≠ the UA on the XHR, reject. |
| **Wrong cookie domain / first-party path** | `firstPartyEnabled:false` is directly relevant. If the token cookie was set on the vendor third-party domain but the submit XHR needs a first-party cookie (or vice versa), the cookie simply isn't presented on the request and the edge sees nothing. |
| **Replayed from another session** | Token bound to a session nonce/`vid`. Reused across sessions → mismatch. |

## 3. Normal browser mint→validate sequence

1. **Page load** → HTML includes/boots `main.min.js`. 
2. **Client script executes** in the real JS context: collects environment signals, sets an initial **mint cookie** (unvalidated — this is what you're reading).
3. **Validation round-trip**: the script posts the collected proof (and, when required, a solved/invisibly-cleared challenge) to the edge. The edge verifies and **issues or elevates** the token — now it carries a "cleared at level N, bound to {IP, UA, session}" assertion.
4. **Token promoted** into the cookie jar / header the application XHR will carry.
5. **User interacts, submits** → XHR carries the *elevated* token. Edge re-checks bindings + TTL, admits, application authorizes → 2xx.

The critical point: **minting and validating are two separate events.** A cookie appearing after load is step 2, not step 4. Authorization requires step 3 to have happened. By never solving, you stop at step 2 — which is exactly the (b)-then-(a) pattern: either the edge sees only mint-level (bounce, b) or the app sees it and asks for the missing clearance (a).

## 4. Distinguishing "never validated" from "was valid but binding changed"

Both can yield 403. To separate them, exploit that **a never-validated token fails identically regardless of time/consistency**, while a **binding failure requires a token that once passed and then diverged**.

**Record, per attempt:**

- **Full cookie lifecycle with timestamps**: every `Set-Cookie` from page load onward — name, domain, path, value, time set. Separately log which cookies are actually *sent* on the submit XHR. (Catches wrong-domain / first-party: token set but not presented.)
- **Time delta** from the validation cookie being set → the submit request (against the 135 s figure and any observed TTL).
- **Exact response body** of (a) vs (b) per attempt, and the DOM "Unknown error" correlation.
- **Whether the validation XHR (step 3) ever fired at all** — grep the network log for a POST to the vendor domain *other than* the bootstrap fetch.

**The discriminating test:**

Run two controlled arms, both IP-pinned and identity-consistent:

- **Arm A — submit immediately** (minimal delay after cookies appear).
- **Arm B — submit after a long deliberate hold** (e.g. >150 s, past the pin/TTL).

Then read the outcome:

- **If both arms 403 identically with body (b)**, and you never observe a step-3 validation POST → **token never validated.** It's stuck at mint level; time is irrelevant because nothing was ever elevated.
- **If Arm A passes (or returns a *different*, softer verdict) and Arm B fails**, or if the body shifts from (a) to (b) with delay → **token was valid and a time/binding changed** (expiry, or TTL-bound).
- **If you never see a validation round-trip in the network log at all**, that alone settles it: there is no "was valid" state to lose — it is *never validated*, which given your stated procedure (deliberately never solving) is the expected answer.

**The one record that resolves it fastest:** confirm presence/absence of the **step-3 validation POST** and inspect whether the submit XHR actually carries the validated cookie on the correct domain. No validation POST → never validated. Validation POST present + 200, but submit still 403 → look at bindings (UA hash, TTL, first-party cookie scope) as the changed variable.