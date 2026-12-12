# Access to the sandbox

Everything here is factual as of the handover. There are no credentials in this
file: the private key is delivered separately.

## Target

| | |
|---|---|
| host | `desktop-t8i27qk` |
| tailnet address | `100.78.45.10` |
| LAN address | `172.168.0.110/23`, gateway `172.168.0.1` |
| public egress | `116.107.170.27` (NAT — see "Reachability") |
| user | `ADMIN` (local administrator) |
| SSH | OpenSSH on **22**, key-only, no password |

**Host key** (pin this, do not trust on first use):

```
SHA256:sk5K7KEDeA+/AGi0QHqS5wWNkE36DYZtofIHZdAvmX0
```

## The key you were given

| | |
|---|---|
| type | ed25519, no passphrase |
| public fingerprint | `SHA256:KFgOrV53XMWEJ+k9soJaxD9NhF8cDGu7fXjwgJShezU` |
| private file sha256 | `c58b5a8475c7e8ba6a0b182a6963ba7661f0e037ad4737a9353886f5871402ba` |
| installed in | `C:\ProgramData\ssh\administrators_authorized_keys` on hoang9 |

Verify before you use it: `ssh-keygen -lf <file>.pub` must print the fingerprint
above, and `sha256sum` of the private file must match. If either differs, stop and
report it — the key was altered in transit.

It is a **separate** key from the operator's. It grants `ADMIN` on hoang9 and
nothing else: the sandbox holds no other key material, and every protected service
on the operator machine is firewalled against the whole tailnet.

```bash
chmod 600 handoff_agent_ed25519
ssh -i handoff_agent_ed25519 -o IdentitiesOnly=yes ADMIN@<address>
```

Expected on success:

```
whoami   -> desktop-t8i27qk\admin
hostname -> DESKTOP-T8I27QK
```

## Reachability — pick one, the box has no public SSH today

Measured from an unrelated network: `116.107.170.27:22` refuses. The router has
UPnP disabled, and reverse-SSH relays are blocked from that network (pinggy,
serveo and bore.pub all fail, outbound 7835 filtered). So there is **no public
address right now**; one of these has to happen:

### Option A — join the tailnet (recommended, stable, no new exposure)

The operator generates a one-off auth key in the Tailscale admin console
(Settings → Keys → Generate auth key: ephemeral, non-reusable). Then, on your side:

```bash
tailscale up --authkey tskey-auth-XXXX --hostname agent-repair --accept-routes=false
ssh -i handoff_agent_ed25519 ADMIN@100.78.45.10
```

Your node gets a `100.x` address and reaches only what the ACL allows. The
operator machine's inbound is blocked for `100.64.0.0/10` on 27 ports, so joining
does not open the operator's desktop to you.

### Option B — forward a port on the router

Only the operator can do this: `https://172.168.0.1` → port forwarding →
TCP **2222** → `172.168.0.110:22`. Then the address is
`116.107.170.27:2222` (confirm it is a real public address first; if the router's
WAN IP differs from `116.107.170.27`, the line is behind CGNAT and forwarding will
not work — Option A is the answer).

```bash
ssh -p 2222 -i handoff_agent_ed25519 ADMIN@116.107.170.27
```

### Ruled out by measurement — do not retry

| path | why it fails |
|---|---|
| `116.107.170.27:22` direct | connection refused from an external network |
| UPnP port mapping | no IGD answers SSDP on that LAN |
| pinggy / serveo / bore.pub | connection closed during key exchange; `bore.pub:7835` unreachable |
| hoang9 firewall outbound rules | firewall `State OFF` on all profiles, so outbound denies are inert |

## What you may do with this login

- Restart the fleet without the console: `schtasks /end /tn WinCacheSvc`, then
  `powershell C:\px-signup\restart_clean.ps1` (it relaunches the task).
- Edit `C:\px-signup\*` and run `C:\agent-work\tools\verify_env.py`.
- Read `cdp_live.jsonl`; append only, never rewrite.
- Read `proxy.txt` **programmatically** for the fleet; never print it, never copy
  it off the host, never paste it anywhere.

## What stays out of reach, by design

`100.90.163.120` (operator machine): TCP `135 139 445 902 912 3389 5040 5357 5800
5900 5905 7680 8766 8791 47984 47989 47990 48010 49664-49703` are blocked inbound
from `100.64.0.0/10`.

`100.115.116.16` (hoang10): reachable on the network, **forbidden by contract**.
The ban is policy, not enforcement — hoang9's firewall is off. Touching it is
detectable in its logs.

## Revoking this key

On hoang9, remove the line whose comment is `untrusted-agent-handoff` from
`C:\ProgramData\ssh\administrators_authorized_keys`, then restart `sshd`. Nothing
else in the handoff grants access, so that single edit ends the engagement's access.
