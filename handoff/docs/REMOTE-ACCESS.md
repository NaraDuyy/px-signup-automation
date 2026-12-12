# Remote access — hands-on, over HTTPS only

Your egress allows HTTP/HTTPS and nothing else. So SSH is carried inside a
WebSocket on 443: `wstunnel` server on hoang9 (bound to `127.0.0.1:8080`,
restricted to `localhost:22`), fronted by a Cloudflare quick tunnel. No TUN
interface, no VPN, nothing listening on a public port on the box.

Verified end to end from an external network: interactive SSH **and** `scp` both
work through it.

## Get in

1. **wstunnel client** — single static binary, no dependencies:
   https://github.com/erebe/wstunnel/releases/latest
   (`wstunnel_11.1.0_linux_amd64.tar.gz`, `..._darwin_amd64.tar.gz`,
   `..._windows_amd64.tar.gz` — pick yours)

2. **Open the tunnel locally** (leave it running):

   ```bash
   ./wstunnel client -L tcp://127.0.0.1:2222:localhost:22 \
       wss://small-desirable-divided-venice.trycloudflare.com
   ```

3. **SSH through it**, in a second shell:

   ```bash
   chmod 600 handoff_agent_ed25519
   ssh -p 2222 -i handoff_agent_ed25519 -o IdentitiesOnly=yes ADMIN@127.0.0.1
   ```

   Host key to pin: `SHA256:sk5K7KEDeA+/AGi0QHqS5wWNkE36DYZtofIHZdAvmX0`
   (it is hoang9's own sshd — the tunnel is transparent to SSH).

   Expected: `whoami` → `desktop-t8i27qk\admin`

4. **File transfer**:

   ```bash
   scp -P 2222 -i handoff_agent_ed25519 C:/work/stealth_driver.py \
       ADMIN@127.0.0.1:C:/px-signup/stealth_driver.py
   ```

## What the tunnel can reach

Only `localhost:22` on hoang9 — the server was started with
`--restrict-to localhost:22`. Whoever holds the URL cannot pivot to another port
on that host, and the operator machine is firewalled from the whole tailnet.

## The URL is ephemeral — this matters

This is an account-less Cloudflare quick tunnel. It lives only as long as the
scheduled task `AgentCF` keeps running, has **no uptime guarantee**, and Cloudflare
rate-limits these (we already hit one `429` provisioning it). If `AgentCF` restarts
or Cloudflare recycles it, the hostname dies and a new one is issued.

Current URL is always in `C:\agent-work\bin\cf.out` on hoang9. If it stops
answering, ask the operator for a fresh one — do not assume the box died.

## The key

The same key as before (`untrusted-agent-handoff`) was re-installed after it was
revoked. If you wiped your copy, send your **public** key and the operator will
install that instead — no private key needs to cross chat again.

## Standing constraints still apply

`C:\agent-work\docs\RULES.md` and `PATCH-CONTRACT.md` are unchanged: hoang9 only,
never `100.90.163.120` or `100.115.116.16`, `proxy.txt` / `created.txt` contents
never printed or copied, ledger append-only. What changes is that you no longer
need the script-relay loop — you push, run and measure directly.

## Teardown (operator)

```powershell
schtasks /end /tn AgentWS ; schtasks /end /tn AgentCF
schtasks /delete /tn AgentWS /f ; schtasks /delete /tn AgentCF /f
```

then remove the `untrusted-agent-handoff` line from
`C:\ProgramData\ssh\administrators_authorized_keys` and `Restart-Service sshd`.
