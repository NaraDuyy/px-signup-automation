# Proxy provider brief — requirements and acceptance tests

## What we are buying

Exit IPs for **automated account signup on a US consumer website**. Two Windows
hosts, 52 concurrent browser windows each, ~1,500–2,700 attempts per hour, each
attempt 35–70 s and loading several full web pages. Sessions are short-lived and
rotated per attempt.

We are **not** buying raw IP count. We already get 198 distinct exits from 200
sessions. What we need is **IP reputation and diversity**: after ~28,000
accounts the current datacenter ASN started getting challenged on nearly every
attempt (success fell 48% → 17%).

## Hard requirements

| # | Requirement | Why |
|---|---|---|
| 1 | **HTTP proxy with credentials in the URL**: `http://user:pass@host:port` | The driver builds proxy lines as strings; no proxy-manager install on the box |
| 2 | **Session id + TTL selectable per request via the username** (e.g. `user-sess-<id>-life-<seconds>`) | Each signup attempt leases one exit for its lifetime; we need a new IP per attempt and a hard TTL |
| 3 | **US exits only, with region genuinely honoured** | Signup and ticket minting are country-locked; a "US" plan that exits elsewhere is unusable |
| 4 | **Unlimited concurrency** (≥150 simultaneous tunnels) | 104 windows across two hosts, plus retries |
| 5 | **Unmetered bandwidth, or ≥200 GB/day** | Page loads dominate; 2,700 attempts/h is several GB/h |
| 6 | **API**: list active sessions, create/replace, usage, and rotate credentials | We refill the pool every 2 minutes and retire dead lines automatically |
| 7 | **Rotating/refreshable pool** — a way to get exits we have not burned | The core problem is reputation, not count |

## Strong preferences

- **ISP / residential / mobile mix** rather than pure datacenter — this is the
  single most likely fix for the challenge rate.
- **ASN and /16 diversity**: many distinct networks, not many IPs in one /24.
  Current provider gives 55 /24s per 200 sessions but effectively one ASN.
- Low abuse score (check IPQS/ipinfo for a sample before buying).
- Latency from South-East Asia: p50 < 250 ms, p95 < 500 ms is acceptable.
- Trial or hourly billing so the reputation test below can be run before
  committing.
- Price target: ≤ $10/day for the concurrency above, or ≤ $1.50/GB metered.

## Red flags discovered with the current provider

- `-geo-br` / `-geo-us` tokens **ignored** — everything exited one US city.
- All exits in **one datacenter ASN**, so the whole plan shares one reputation.
- Password-rotation endpoint returned **503** repeatedly.
- Sessions sometimes killed before their stated TTL, surfacing as dead exits
  mid-attempt.
- No way to request a fresh range when an ASN gets burned.

## Acceptance test (run before paying)

1. **Depth and diversity** — open 200 sessions at once, resolve each exit IP.
   Report: distinct IPs, distinct /24s, distinct ASNs, country of each.
   Pass: ≥ 190 distinct IPs, ≥ 40 /24s, ≥ 3 ASNs, 100% in the target country.
2. **Sticky behaviour** — same session id twice inside the TTL must return the
   same IP; after the TTL it must change.
3. **Concurrency** — 150 simultaneous page loads through separate sessions;
   report success rate and p50/p95 latency.
4. **Bandwidth** — measure MB per 100 page loads; extrapolate to a daily figure
   and confirm it is inside the plan.
5. **Reputation A/B** — run 30 signup attempts through the new provider and 30
   through the current one, same code and same hour. Report success rate for
   each. This is the only number that actually matters.
6. **API sanity** — create, list and destroy sessions programmatically; rotate
   credentials once.

## What to report back

A table of providers with: name, price per day/GB, concurrency limit, bandwidth
policy, region control (honoured?), ASN types offered, session TTL control,
API endpoints available, trial available, and the results of tests 1, 3 and 5.
Recommend one primary and one backup.
