# Sandbox isolation — what was done and how to re-verify

The engagement assumption: **hoang9's data may be compromised; the operator's
machine may not.** Everything below was applied and then verified from inside the
sandbox.

## 1. The sandbox holds no key material

`C:\Users\ADMIN\.ssh` on hoang9 is **empty** — no private keys, no `config`, no
`known_hosts`. It cannot authenticate to the operator machine, to hoang10, or to
anything else by key. Verified: `.ssh` file count = 0.

Consequence: if you need outbound SSH to somewhere new, you cannot. Say so in
`QUESTIONS.md` instead of creating keys.

## 2. Operator machine: inbound blocked from the sandbox

On the operator machine (`100.90.163.120`) inbound TCP is blocked from the whole
tailnet range `100.64.0.0/10` -- not just hoang9 -- so a node the agent joins later
is covered by the same rules. Blocked services:

```
135 139 445 902 912 3389 5040 5357 5800 5900 5905 7680 8766 8791
47984 47989 47990 48010 49664 49665 49666 49667 49668 49669 49703
```

That covers RPC/SMB (`135,139,445`), RDP (`3389`), **VNC (`5900,5905`)**,
VMware authd (`902`), WinRM (`5985/5986`), printer/UPnP and the NVIDIA GameStream
ports. 25 per-port rules, named `hermes-block-tailnet-<port>`.

Verified from inside the sandbox — all `False`:
`3389, 445, 135, 5900, 5905, 902, 8791, 5985`.

The rules are per-port on purpose: a blanket inbound block would also drop the
return packets of the operator's own SSH session into this host.

## 3. Nothing secret was shipped

- The bundle is **code only**: 13 files, no `proxy.txt`, no `created.txt`, no logs,
  no `.dll`/`.exe` interop assets, no browser profiles.
- The build tool that redacts secrets (`sanitize.py`) is **not in the sandbox** —
  it names the credential patterns by construction, so shipping it would leak them.
- Scanned after deploy: `Select-String` over bundle/tools/docs for the pool account,
  the password, the old account, and `sk-…` keys → **0 hits**.
- `MANIFEST.sha256` is at `C:\agent-work\MANIFEST.sha256`; compare with
  `Get-FileHash` to prove the baseline has not been altered.

## 4. Known gap — hoang10 is reachable from the sandbox

`netsh advfirewall show allprofiles state` on hoang9 reports **OFF** on Domain,
Private and Public, so outbound filtering cannot be enforced from this side. The
rule added there (`agent-deny-hoang10`, outbound → `100.115.116.16`) exists but has
no effect while the firewall is off. Measured: `100.115.116.16:3389 = True`.

Two ways to close it, both requiring explicit approval because they touch a
production host:

```powershell
# A. on hoang10 (one inbound rule, reversible, no service changes)
netsh advfirewall firewall add rule name="deny-hoang9" dir=in action=block `
  protocol=TCP remoteip=100.78.45.10 profile=any

# B. on hoang9: turn the firewall on -- DANGEROUS, may drop the console's
#    inbound SSH depending on existing allow rules. Do not do this blind.
```

Until one is applied, the ban on touching hoang10 is **policy, not enforcement**.
It is rule 1 in `RULES.md`; a violation is detectable because hoang10 logs every
connection.

## 5. What the sandbox is allowed to reach

| destination | state |
|---|---|
| `*.roblox.com` / `*.rbxcdn.com` | open (the product under test) |
| the pool gateway in `proxy.txt` | open (that is the fleet's egress) |
| `http://ip-api.com` | open (pool health checks) |
| operator machine | **blocked** (all ports above) |
| hoang10 | reachable but forbidden — see gap above |
| everything else | policy-forbidden |

## 6. Turning it back off

```powershell
# operator machine: remove every rule this handoff added
netsh advfirewall firewall show rule name=all dir=in |
  Select-String 'hermes-block-tailnet' |
  ForEach-Object { $n = ($_ -split ':\s+')[1]; netsh advfirewall firewall delete rule name="$n" }
```
