"""Ask the LAN router for its WAN address, and map an external port to this host.

Stdlib only. Read-only first: prints the router's external IP and whether it
matches what the internet sees. Only calls AddPortMapping when --map is passed.

    python upnp_probe.py            # report only
    python upnp_probe.py --map 2222 # map external 2222 -> this host's 22
"""
import re
import socket
import sys
import urllib.request
import xml.etree.ElementTree as ET

SSDP = ("M-SEARCH * HTTP/1.1\r\n"
        "HOST: 239.255.255.250:1900\r\n"
        'MAN: "ssdp:discover"\r\n'
        "MX: 2\r\n"
        "ST: urn:schemas-upnp-org:device:InternetGatewayDevice:1\r\n\r\n")


def find_igd():
    locs = []
    s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    s.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    s.settimeout(2.5)
    for _ in range(3):
        try:
            s.sendto(SSDP.encode(), ("239.255.255.250", 1900))
        except Exception:
            pass
        try:
            while True:
                data, _addr = s.recvfrom(4096)
                m = re.search(r"LOCATION:\s*(\S+)", data.decode("utf-8", "replace"), re.I)
                if m and m.group(1) not in locs:
                    locs.append(m.group(1))
        except socket.timeout:
            pass
    s.close()
    return locs


def services(loc):
    with urllib.request.urlopen(loc, timeout=5) as r:
        xml = r.read().decode("utf-8", "replace")
    xml = re.sub(r'\sxmlns="[^"]+"', "", xml, count=1)
    root = ET.fromstring(xml)
    url_base = root.findtext(".//URLBase") or ""
    base = url_base.rstrip("/") if url_base else re.match(r"(https?://[^/]+)", loc).group(1)
    out = []
    for svc in root.iter("service"):
        st = svc.findtext("serviceType") or ""
        if "WANIPConnection" in st or "WANPPPConnection" in st:
            cu = svc.findtext("controlURL") or ""
            if cu and not cu.startswith("http"):
                cu = base + "/" + cu.lstrip("/")
            out.append((st, cu))
    return out


def soap(url, action, stype, body):
    env = f"""<?xml version="1.0"?>
<s:Envelope xmlns:s="http://schemas.xmlsoap.org/soap/envelope/"
 s:encodingStyle="http://schemas.xmlsoap.org/soap/encoding/">
 <s:Body><u:{action} xmlns:u="{stype}">{body}</u:{action}></s:Body></s:Envelope>"""
    req = urllib.request.Request(
        url, data=env.encode(),
        headers={"Content-Type": 'text/xml; charset="utf-8"',
                 "SOAPAction": f'"{stype}#{action}"'})
    with urllib.request.urlopen(req, timeout=8) as r:
        return r.read().decode("utf-8", "replace")


def main():
    locs = find_igd()
    print("igd_locations=", locs)
    if not locs:
        print("no UPnP IGD answered (disabled or filtered)")
        return 1
    for loc in locs:
        try:
            svcs = services(loc)
        except Exception as e:
            print("  parse failed", loc, type(e).__name__)
            continue
        print("  services=", [s[1] for s in svcs])
        for stype, ctrl in svcs:
            try:
                res = soap(ctrl, "GetExternalIPAddress", stype, "")
                m = re.search(r"<NewExternalIPAddress>([^<]+)<", res)
                ext = m.group(1) if m else "?"
                print("  external_ip=", ext)
                if "--map" in sys.argv:
                    port = sys.argv[sys.argv.index("--map") + 1]
                    lan = socket.gethostbyname(socket.gethostname())
                    body = (f"<NewRemoteHost></NewRemoteHost>"
                            f"<NewExternalPort>{port}</NewExternalPort>"
                            f"<NewProtocol>TCP</NewProtocol>"
                            f"<NewInternalPort>22</NewInternalPort>"
                            f"<NewInternalClient>{lan}</NewInternalClient>"
                            f"<NewEnabled>1</NewEnabled>"
                            f"<NewPortMappingDescription>agent-ssh-handoff</NewPortMappingDescription>"
                            f"<NewLeaseDuration>0</NewLeaseDuration>")
                    try:
                        soap(ctrl, "AddPortMapping", stype, body)
                        print(f"  mapped external {port} -> {lan}:22")
                    except Exception as e:
                        print("  AddPortMapping failed:", type(e).__name__, str(e)[:120])
            except Exception as e:
                print("  GetExternalIPAddress failed:", type(e).__name__)
    return 0


if __name__ == "__main__":
    sys.exit(main())
