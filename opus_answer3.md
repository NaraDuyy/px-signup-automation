# Browser Automation Input Fidelity & Response Triage

## Part 1: Input Fidelity

### 1.1 Key events: `dispatchKeyEvent` vs `insertText`

**What a real key event sequence produces (via `Input.dispatchKeyEvent`):**

For a normal printable character, the full DOM observable sequence is:

```
keydown  → beforeinput → input → keyup
   └─ (keypress is fired for printable chars, legacy but still dispatched)
```

Order for a single character `a`:
1. `keydown`   — `KeyboardEvent`, `key:"a"`, `code:"KeyA"`, `isTrusted:true`
2. `keypress`  — legacy, fires for character-producing keys
3. `beforeinput` — `InputEvent`, `inputType:"insertText"`, `data:"a"`
4. (default action mutates the value)
5. `input`     — `InputEvent`, `inputType:"insertText"`, `data:"a"`
6. `keyup`     — `KeyboardEvent`

Properties a page-side listener can read on the key events:
- `key` — the character/named key (`"a"`, `"Shift"`, `"Enter"`)
- `code` — physical key (`"KeyA"`, `"Digit1"`, `"ShiftLeft"`)
- `keyCode`/`which` — legacy numeric (deprecated but populated by CDP)
- `location`, `repeat`, `getModifierState()`
- `isTrusted: true` — because the event originates from the browser's input pipeline, not `dispatchEvent()`

On the `InputEvent` (`beforeinput`/`input`):
- `inputType` — `"insertText"`, `"deleteContentBackward"`, etc.
- `data` — the inserted string
- `isComposing` — false for non-IME input
- `dataTransfer`, `getTargetRanges()` (for contenteditable)

**What `Input.insertText` produces:**

`insertText` injects text directly into the focused element as if committed by an IME. The page observes:
- `beforeinput` and `input` **only** — with `inputType:"insertText"` and `data` populated, `isTrusted:true`
- **No** `keydown`, `keypress`, `keyup`
- Therefore **no** `KeyboardEvent.key`/`code`/`keyCode` at all
- No per-character granularity — the entire string can arrive as one `input` event

**The distinguishing DOM signals:**

| Signal | Real keys | `insertText` |
|---|---|---|
| `keydown`/`keyup`/`keypress` | present | **absent** |
| `KeyboardEvent.code`/`key` | present | n/a (no key events) |
| `beforeinput`/`input` | present | present |
| `inputType` / `data` | present | present |
| `isTrusted` | true | true |
| Per-character timing | one set/char | often one batch |
| Modifier state via `getModifierState()` | present | n/a |

A page that validates by hanging logic on `keydown`/`keyup`, or reads `event.code`, sees nothing with `insertText`. A page that only listens to `input` sees both identically. This is the core trade-off: `insertText` is faster and locale-independent but omits the entire keyboard layer.

**Composition / IME events:** Neither path fires `compositionstart`/`compositionupdate`/`compositionend` by default. `insertText` emulates a *committed* IME result, so `isComposing` is false and no composition events are emitted. To produce composition events you must drive `Input.imeSetComposition` explicitly.

### 1.2 How frameworks build the key sequence

**Playwright** (`keyboard.type` / `keyboard.press`): maintains an internal US keyboard layout table mapping each character to `{key, code, keyCode, text, location}` and shift requirements. For a character requiring shift (e.g. `A` or `!`):
1. dispatches `keydown` for `ShiftLeft`, updating its modifier bitmask
2. dispatches `keydown` (with `text` set so the character is produced), then the browser emits `keypress`/`beforeinput`/`input`
3. dispatches `keyup` for the character
4. dispatches `keyup` for `ShiftLeft`

`keyboard.type(text)` loops `press` per character with an optional `delay`. `keyboard.insertText()` is the separate API that calls `Input.insertText` and bypasses all of the above.

**Puppeteer**: nearly identical — a `USKeyboardLayout` map, `Keyboard.down`/`up` dispatch `Input.dispatchKeyEvent` with `type: "keyDown"`/`"keyUp"`/`"rawKeyDown"`, and `sendCharacter` uses `Input.insertText`. `page.type` iterates characters.

Key detail: the `text` field on the `keyDown` event is what makes the browser generate `keypress`/`input`. A `rawKeyDown` without `text` (used for non-text keys like arrows) produces no character.

### 1.3 Pointer input: single jump vs. real stream

**`dispatchMouseEvent(mouseMoved)` single jump:**
- Fires one `mousemove`/`pointermove` at the destination coordinate
- `getCoalescedEvents()` returns a single event (or just the event itself)
- `movementX`/`movementY` is the full delta in one step (or 0 depending on how CDP computes it against last position)
- One timestamp; no intermediate samples

**A real pointer stream:**
- Many `pointermove`/`mousemove` events along the trajectory, at the compositor/input sampling rate (often 60–120+ Hz, device-dependent)
- `getCoalescedEvents()` can return **multiple** sub-events per dispatched `pointermove` — the browser batches high-frequency hardware samples between animation frames. Synthetic CDP events essentially never populate this.
- `movementX/Y` are small per-event deltas that sum to the path
- Monotonically increasing `event.timeStamp` with realistic inter-event spacing

A page that inspects `getCoalescedEvents().length`, the density of `mousemove` events, or straight-line vs. curved paths can distinguish a single teleport from a hardware stream. Frameworks can approximate a real stream by calling `mouse.move(x, y, {steps: N})` (Playwright/Puppeteer both support `steps`), which issues N intermediate `dispatchMouseEvent` calls — but these still won't produce coalesced sub-events.

### 1.4 `<select>` / dropdown: scripted value vs. gesture

**`selectOption` / assigning `el.value` from script** (Playwright's `selectOption` sets the value in-page and dispatches `input`+`change`):
- Fires `input` and `change` on the `<select>`
- **Skips**: `pointerdown`/`pointerup`/`mousedown`/`mouseup`/`click` on the control, the native popup open, focus transitions driven by the gesture, `pointerover`/`mouseover` on options, and the `click` on the chosen `<option>`
- `change.isTrusted` is false when dispatched from in-page script (Playwright dispatches these via injected script → `isTrusted:false`), whereas a native click produces `isTrusted:true`
- No focus ring / `focus`/`blur` ordering that a real click would produce

**A real click sequence** on a native select: `pointerdown → mousedown → focus → (popup opens) → pointerup → mouseup → click → … → change` once an option is committed. Custom dropdown widgets (div-based) rely entirely on these pointer/click events and will not react at all to a scripted `value` assignment — they have no native `change` binding.

---

## Part 2: Response Triage — immediate empty 403

An empty-body 403 returned in 2–3 s is an edge decision (not origin). The latency says a proxy/WAF terminated the request after inspecting headers and possibly the body, without proxying to origin. Enumerate causes and their client-side discriminators:

### 2.1 Candidate causes and distinguishing evidence

**(a) Cookie / token bound to a different session**
- Signature: a required anti-CSRF / bot-clearance cookie (e.g. `__cf_bm`, `cf_clearance`, `datadome`, `_abck`, `reese84`) is stale, missing, or minted under a different IP/UA.
- Evidence: 403 flips to 200 after refetching the token in the same context; `Set-Cookie` on the 403 re-issues the clearance cookie (edge is telling you to re-challenge). Decode `_abck` (`~0~` sentinel vs `~-1~`) — a failed/absent sensor posts yields a non-valid cookie. Repeatability: fails deterministically with the old cookie, succeeds immediately after reacquiring.

**(b) Header / TLS / HTTP2 fingerprint mismatch**
- Signature: ordering/casing of headers, missing `sec-ch-ua`/`sec-fetch-*`, a JA3/JA4 TLS fingerprint or HTTP/2 SETTINGS+pseudo-header order that doesn't match the claimed UA.
- Evidence: 403 is **independent of cookies and body** — fails on the very first request before any session exists. Changing only the TLS/HTTP2 stack (e.g. same request from the real browser vs. a raw HTTP client) flips the result while headers stay identical. Server echoes nothing useful in body; look for vendor headers (`cf-ray`, `x-datadome`, `server`). Highly repeatable, instantaneous (no body inspection needed), latency tends toward the lower end.

**(c) IP / ASN reputation**
- Signature: datacenter/VPN/Tor ASN, previously flagged IP.
- Evidence: identical request succeeds from a residential IP and fails from datacenter — **IP is the only variable**. Often consistent across all endpoints on that host, not just the POST. May carry a `Retry-After`-less perimeter block. Check whether GETs to static assets also 403.

**(d) Request-body / field-level validation at the edge**
- Signature: WAF body rule (SQLi/XSS heuristic, unexpected field, malformed JSON/multipart, content-length/content-type mismatch).
- Evidence: 403 **depends on payload content** — mutate a single field and it flips. Latency slightly higher because the body was read. GET to the same path succeeds. May include a WAF incident/ray ID header (`x-amz-cf-id`, `cf-ray`, `x-sucuri-id`) you can correlate to a rule.

**(e) Rate / perimeter rule**
- Signature: velocity threshold, concurrency, or geo/path rule.
- Evidence: first N requests 200, then 403 — the **transition is count/time-based**, not content-based. Backing off restores 200. May include `Retry-After` or rate headers; the 200/403 ratio correlates with request frequency, not with any field value.

### 2.2 Discriminator matrix

| Cause | Fails on 1st request (no session)? | Depends on body content? | Depends on IP? | Flips with token refresh? | Count/time dependent? | Telltale headers |
|---|---|---|---|---|---|---|
| Cookie/token binding | no | no | no | **yes** | no | `Set-Cookie` re-issued; `__cf_bm`/`_abck` |
| TLS/HTTP2/header FP | **yes** | no | no | no | no | vendor `cf-ray`/`x-datadome`; stack-dependent |
| IP/ASN reputation | **yes** | no | **yes** | no | no | consistent across all paths |
| Body/field validation | no | **yes** | no | no | no | WAF incident/ray ID |
| Rate/perimeter | no (first