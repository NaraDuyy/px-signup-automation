import json
import urllib.request

BRIEF = """Follow-up review, highest effort. Same abstract system as before (high-volume browser signup automation, Windows 10, 36 cores/72 threads, 112 GB RAM, Nodev). You previously ranked six optimisations. Here is what happened.

IMPLEMENTED (items 1, 3, 4), verified on the live box at 44 slots:
1. Replaced the per-attempt `Get-CimInstance Win32_Process | Where CommandLine -like` sweep with a Windows job object (JOB_OBJECT_LIMIT_KILL_ON_JOB_CLOSE), assigned right after spawning the Chromium host; teardown is TerminateJobObject + CloseHandle. No PowerShell at all in the attempt path now.
3. Replaced `typeperf -sc 1` with in-process psutil.cpu_percent cached for 5 s.
4. Replaced the per-attempt os.walk profile size measurement with a wipe every 25 attempts on a per-slot counter.
MEASURED: 588 records/h at 68-72% CPU before -> 600 records/h at 54-66% CPU after. Same hardware, 44 slots. `typeperf` process count is now 0, `cdp_dead` 0, Edge process count tracks active attempts with no growth.

NOT DONE, and this is what I want you to attack:
2. Persistent browser per slot. You suggested keeping the WebView2 host alive and clearing state via CDP. I rejected it because each attempt MUST use a different proxy (IP diversity is a hard requirement for account survivability), and WebView2 binds its proxy when the environment is created (CoreWebView2EnvironmentOptions / AdditionalBrowserArguments --proxy-server at creation). A persistent host would pin one exit per slot.
   Question: is there any supported way to rotate the exit per browsing context while keeping the process alive? Specifically: does WebView2/Chromium expose Target.createBrowserContext with per-context proxy (as upstream CDP does), or any equivalent, and is it usable from WebView2? If not, is a pool of N pre-created environments per slot, each bound to a different proxy, a sound design, and what does that do to memory and process count at 44-52 slots?
5. Collapse the per-attempt Python driver process into the supervisor (or a pool). I deferred it: interpreter start is ~0.3 s against a ~150 s attempt, so <0.3% of wall time.
   Question: is my estimate right, or does the real cost sit elsewhere (import side effects, module load, Defender, page-file pressure) making pooling worth it?
6. Adaptive polling instead of a fixed 1 s DevTools-ready poll and fixed in-driver sleeps. I deferred it as a latency matter, not CPU.
   Question: at 44-52 slots, what is the realistic throughput gain from adaptive polling, and where exactly would you put the backoff?

ALSO TELL ME:
- Given 54-66% CPU at 44 slots now, how many additional slots would you run, and what metric predicts the knee better than CPU% (context switches, handle count, process creation rate, page faults)?
- Is there any remaining redundancy in the per-attempt path you can infer from the description: spawn host -> poll DevTools -> spawn driver -> CDP work -> kill tree -> wipe counter -> append one JSON line -> copy the driver log on failure to a failures/ dir?
- Anything in the scheduled side worth changing: a 2-minute SSH pull of small spool files with delete, a 20-minute DB handoff, a 1-minute CPU/RAM sampler, an hourly temp prune, a daily full wipe with fleet restart?
Rank by expected gain per unit of risk. Plain prose, short headings, no code."""

payload = json.dumps({"message": BRIEF, "mode": "oneshot", "effort": "max"}).encode()
req = urllib.request.Request(
    "http://127.0.0.1:8787/v1/chat",
    data=payload,
    headers={"Content-Type": "application/json"},
    method="POST",
)
with urllib.request.urlopen(req, timeout=900) as r:
    data = json.loads(r.read().decode())

text = data.get("reply") or data.get("response") or data.get("text") or json.dumps(data)[:4000]
open("opus_review2.txt", "w", encoding="utf-8").write(text)
print(f"chars={len(text)} effort={data.get('effort') or data.get('model') or '?'}")
print(text[:800])
