# host_organic — the working OS-input signup scripts (2026-12-21)

See `../docs/HOST-ORGANIC-ROUTE.md` for the investigation result.

These scripts ran from `C:\Users\ADMIN\rbxwv2` on the host (paths in `sys.path.insert` still point
there). They expect:

- Chrome at `C:\Program Files\Google\Chrome\Application\chrome.exe`
- a local relay on `127.0.0.1:8903` → `authproxy.py 8903 <host:port> <user:pass>` (proxy line 10)
- `RBX_PASSWORD` env var (the original hard-coded passwords were removed)

Run order:

- **wizard route (organic12):** `o12_a.py` → `o12_b.py`/`o12_b2.py` → `o12_c.py` → `o12_d.py` →
  `o12_e.py` → `o12_f.py` → `o12_g.py`
- **classic route (organic11):** `o11_a.py` → `o11_b.py` → `o11_c.py` → `o11_d.py` → `o11_e.py` →
  `o11_f.py`
- **one-shot wizard (organic10):** `human_signup2.py`
- **automatic 10-IP CDP sweep:** `python auto_signup.py <start_idx> <count>`
  (`DIRECT=1` = jump straight to `/CreateAccount`)

`hitest_run.py` / `hitest_cdp.py` → `hitest_stats.py` measure the keystroke telemetry of the OS and
CDP input paths.
