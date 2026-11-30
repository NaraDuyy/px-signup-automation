import json
import urllib.request

BRIEF = """Please review this system for redundant work and CPU efficiency. It is a high-volume browser signup automation service. I have deliberately abstracted the domain; treat it as generic web automation.

SCALE
- 1 Windows host, 36 cores / 72 threads, 112 GB RAM.
- 44 parallel workers ("slots"); each slot drives one browser window.
- Throughput ~590 successful records/hour. CPU sits at 68-72% of 72 threads.

ARCHITECTURE
- Supervisor: one Python process with 44 threads, one thread per slot. Each thread loops: acquire a proxy line (HTTP probe with 90s positive / 30min negative cache), run one attempt, then sleep 2-6s jittered.
- One attempt:
  1. spawn an embedded-Chromium host process (WebView2) on its own localhost port with its own user-data profile directory;
  2. poll http://127.0.0.1:port/json/list once per second for up to 60s until the DevTools endpoint answers;
  3. spawn a second Python process ("driver") that attaches over CDP WebSocket, reads the DOM, sends input events, and writes one record on success;
  4. when the driver exits, kill the host by PID (taskkill /F /T), then run a PowerShell CIM query (Get-CimInstance Win32_Process | Where-Object { $_.CommandLine -like '*<profile-path>*' }) and stop every match.
- Profile hygiene: after each attempt it os.walk()s the entire profile directory to sum file sizes, wiping the profile if it exceeds 300 MB. Profiles are reused per slot across attempts; cookies/state are cleared in-page instead of on disk.
- CPU gate before each launch: subprocess typeperf "\\Processor(_Total)\\% Processor Time" -sc 1; blocks while >= 85%.
- Logging: driver log truncated and rewritten per attempt; supervisor appends one JSON line per attempt; a 1-minute scheduled task appends CPU/RAM/process counts.
- 2-minute scheduled task pulls small spool files off the box over SSH and deletes them; a 20-minute task hands new records to a local DB CLI.
- Defender exclusions set for the working directory, python.exe and the Chromium processes.

WHAT I SUSPECT IS WASTEFUL
a) the PowerShell CIM process query per attempt;
b) os.walk over the profile directory per attempt (thousands of small files);
c) typeperf subprocess per launch;
d) process churn: 2 Python processes plus several Chromium processes started and stopped every 2-3 minutes per slot;
e) fixed 1s polling and fixed sleeps inside the driver.

QUESTIONS
1. Which of (a)-(e) are genuinely expensive on Windows, and which are noise?
2. What redundant work or architectural simplifications do you see?
3. Rank concrete CPU reductions by expected impact, with rough effort.
4. What breaks first if concurrency is raised to 70-80 slots on this host?
Answer in plain prose with short headings; no code needed."""

payload = json.dumps({"message": BRIEF, "mode": "oneshot"}).encode()
req = urllib.request.Request(
    "http://127.0.0.1:8787/v1/chat",
    data=payload,
    headers={"Content-Type": "application/json"},
    method="POST",
)
with urllib.request.urlopen(req, timeout=600) as r:
    data = json.loads(r.read().decode())

text = data.get("reply") or data.get("response") or data.get("text") or json.dumps(data)[:4000]
open("opus_review.txt", "w", encoding="utf-8").write(text)
print(f"chars={len(text)}")
print(text[:1200])
