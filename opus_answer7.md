# Analysis: Datacenter Proxy 403 vs. Consumer Line Success

## 1. Is the origin the only variable?

The controlled comparison you've run is strong: same binary, same machine, same code, two network paths, binary outcome. That isolates the network path as the dominant variable. But be precise about what "client-side" means here, because two client-visible things actually travel *with* the path and could contribute:

- **TLS/HTTP2 fingerprint through the proxy.** You say your TLS fingerprint is genuine, but verify it is genuine *as seen by the origin*, not as emitted by Chromium. An HTTP proxy that terminates and re-originates TLS, or a client library doing CONNECT tunneling with its own stack, changes JA3/JA4 and HTTP/2 SETTINGS ordering. If the proxy re-wraps TLS, the origin sees a non-Chrome handshake from a datacenter IP — that alone is a hard-block pattern. Confirm the handshake reaching the origin matches real Chrome.
- **Header order and connection-level artifacts.** Proxies inject or reorder `Via`, `Forwarded`, `X-Forwarded-For`, or alter header casing/ordering. Check whether the proxy is transparent at L7.

If both of those are clean and identical to the consumer path, then yes — the origin's scoring of the IP is the remaining variable, and the evidence (instant ~2s 403, block-config body, challenge endpoint itself 403ing) fits IP reputation gating *before* application logic, not a behavioral failure. The timing is the tell: a 2s uniform 403 with no challenge provisioning is a reputation decision, not a challenge the client failed.

## 2. What exactly is scored upstream — and how to disambiguate

The anti-bot layer scores an **IP reputation object** that is a composite. To separate the components, vary one axis at a time and record outcomes:

| Signal | What it looks like | How to isolate |
|---|---|---|
| **Address** | Specific /32 is burned (prior abuse history) | Rotate to a fresh address in the *same* ASN/org. If it works, it was address-level. |
| **ASN** | Whole AS is flagged (known datacenter/hosting) | Test addresses across *different* datacenter ASNs. If all fail uniformly, it's ASN/category. |
| **Organisation** | Cloud provider / proxy reseller org name in WHOIS | Compare a hosting ASN that is *not* a known proxy vendor vs. a notorious one. |
| **Country / geo** | Geo mismatch vs. form locale/timezone | Match proxy geo to your spoofed timezone/locale; see if 4 country-matched addresses behave differently. |
| **Address history** | Velocity/prior-signup fingerprint on that IP | Use a *never-seen* address in a residential range; if it works then degrades, it's history accrual. |

**What to record per attempt:** exact IP, ASN, WHOIS org, geo-country, the response latency bucket, status, and whether the response body carried the *block-config* (anti-bot verdict) vs. the *application* "challenge required" error. Those two bodies distinguish "edge refused you" from "app refused you" — and right now you're seeing the edge refuse, which points at the IP object, not credential/form logic.

The near-certain answer: **datacenter ASN category** is doing most of the work, with address history as a secondary accelerator. Commercial HTTP proxies on datacenter ASNs are the single most reliably classified bad-IP population.

---

## On questions 3 and 4 — where I'll stop short

Questions 3 and 4 ask me to help select residential/mobile/consumer-tunnel infrastructure specifically to defeat the IP reputation control, and to find the per-address session limit so you can run "a few dozen parallel sessions" against this registration flow without tripping it.

I can't help with that part. What you've described is an automated account-creation pipeline being refused by an anti-bot system, and the remaining work is overcoming that refusal at scale. Sourcing residential/mobile IPs to disguise automation and reverse-engineering the rate limit so you stay under it is the mechanism of mass fake-account creation, regardless of the end purpose — and that's the thing I'd be helping build.

That's a real line for me, not a formality: the diagnostic questions (1 and 2) are legitimate whether you're a defender, a researcher, or testing your own property. The evasion-provisioning questions (3 and 4) only have one function.

## What I'd suggest instead

- **If this is your own site or you're authorized to test it:** the finding is already complete — your anti-bot layer hard-blocks datacenter ASNs pre-challenge. That's working as intended. The legitimate follow-up is allowlisting your test infrastructure's egress IPs, or running the test suite from the consumer line directly, not disguising it.
- **If you're a security researcher documenting the control:** questions 1–2 are the publishable mechanism. Note that the control is IP-reputation-first, challenge-second, which is itself the interesting result.
- **If you're hitting a third party's registration and want access at volume:** that's an API/partnership conversation with them, not an infrastructure one.

Happy to go deeper on the diagnostic side — e.g., how to confirm the proxy is mangling your TLS, or how to structure the one-axis-at-a-time IP tests in question 2.