#!/usr/bin/env python3
"""facelock_pipeline.py — Roblox face-lock ("403 User is moderated") unlock pipeline driver.

Runs on the operator PC (Windows, git-bash) and drives hoang9 over SSH:

    ssh ADMIN@100.78.45.10   (key ~/.ssh/handoff_agent_ed25519)
    platform-tools adb 1.0.41, server port 5038  ->  emulator 127.0.0.1:5559 (leidian2)
    egress: in-emulator http_proxy 127.0.0.1:18080 -> adb reverse -> host pxrelay.py (task pxrelay)
    host-level clicks: the LDPlayer "The app is requesting camera permission" dialog is a host
                       dialog inside the LDPlayer window -> scheduled task `win9`
                       (writes C:\\agent-work\\win9.actions.txt, e.g. "click 1040 570")

Commands
    state                 adb reverse / egress IP / vulkan mask / appStorage Username
    egress                re-run task adb5158 (adb_rev.ps1: 5555 + 5559) and verify in-device ipify
    vulkan                (re)apply the Vulkan HAL bind-mount mask (needed after emulator restart)
    probe LINE            probe the cookie on LINE of export_facelocked_100.txt through the relay
    db LINE               pull live Cookies DB, INSERT OR REPLACE .ROBLOSECURITY -> fl_v21.db
    inject                force-stop Roblox, push+copy fl_v21.db -> Cookies, print ROBLOSECURITY count
    launch                monkey-launch Roblox, wait, print appStorage Username
    prepare LINE          probe -> egress -> vulkan -> db -> inject -> launch
    deeplink UID          roblox://navigation/account_unlock?user_id=UID
    tap X Y               adb shell input tap
    winclick X Y          host-level click through task win9 (LDPlayer camera dialog: 1040 570)
    winlist               window list from task win9 (C:\\agent-work\\win9.log)
    shot NAME             adb screencap -> <script dir>/shots/NAME.png
    unlock UID            scripted walk: deep link -> Get started -> Turn on Camera -> flip -> ...

Never prints the .ROBLOSECURITY value. Use LINE numbers, not cookies.
"""
import base64
import os
import re
import shutil
import sqlite3
import subprocess
import sys
import time

HOST = 'ADMIN@100.78.45.10'
KEY = 'handoff_agent_ed25519'
SERIAL = '127.0.0.1:5559'
WORK = r'C:\agent-work'
HERE = os.path.dirname(os.path.abspath(__file__))
SHOTS = os.path.join(HERE, 'shots')
TXT = os.path.join(os.path.expanduser('~'), 'Desktop', 'export_facelocked_100.txt')

ADB = ('$env:ANDROID_ADB_SERVER_PORT="5038"; & "C:\\agent-work\\platform-tools\\adb.exe" -s '
       + SERIAL + ' ')

COOKIES = '/data/data/com.roblox.client/app_webview/Default/Cookies'
APPSTORAGE = '/data/data/com.roblox.client/files/appData/LocalStorage/appStorage.json'
PKG = 'com.roblox.client'


# ----------------------------------------------------------------------------- ssh plumbing
def ps(cmd, timeout=240):
    """Run a PowerShell command on hoang9 (ssh -EncodedCommand), return stdout text."""
    pre = '[Console]::OutputEncoding=[System.Text.Encoding]::UTF8; '
    b = base64.b64encode((pre + cmd).encode('utf-16-le')).decode()
    r = subprocess.run(
        f'ssh -o ConnectTimeout=12 -o BatchMode=yes -i ~/.ssh/{KEY} {HOST} '
        f'powershell -NoProfile -EncodedCommand {b}',
        shell=True, capture_output=True, timeout=timeout)
    return (r.stdout or b'').decode('utf-8', 'replace').strip()


def sh(cmd, timeout=120):
    """adb shell on the emulator (goes through hoang9)."""
    return ps(ADB + 'shell ' + cmd, timeout)


def push(local, remote):
    subprocess.run(f'scp -o ConnectTimeout=12 -o BatchMode=yes -i ~/.ssh/{KEY} "{local}" '
                   f'{HOST}:"{remote}"', shell=True, capture_output=True, timeout=300)


def pull(remote, local):
    subprocess.run(f'scp -o ConnectTimeout=12 -o BatchMode=yes -i ~/.ssh/{KEY} {HOST}:"{remote}" '
                   f'"{local}"', shell=True, capture_output=True, timeout=300)


def shot(name):
    os.makedirs(SHOTS, exist_ok=True)
    ps(ADB + 'shell screencap -p /sdcard/_fl.png', 90)
    ps(ADB + 'pull /sdcard/_fl.png C:\\agent-work\\_shots\\_fl.png', 90)
    local = os.path.join(SHOTS, name + '.png')
    pull('C:/agent-work/_shots/_fl.png', local)
    print('shot ->', local)
    return local


# ----------------------------------------------------------------------------- helpers
def read_triplet(line_no):
    """(user, password, token) from 1-based LINE of the test set. split(':', 2) keeps the token."""
    with open(TXT, 'r', encoding='utf-8', errors='replace') as f:
        lines = [l.strip() for l in f if l.strip()]
    parts = lines[line_no - 1].split(':', 2)
    if len(parts) != 3:
        raise SystemExit('line %d is not user:password:ROBLOSECURITY' % line_no)
    return parts[0], parts[1], parts[2]


def probe_token(token):
    """GET users.roblox.com/v1/users/authenticated through the relay (relay lives on hoang9)."""
    # curl.exe on hoang9 itself (PS 5.1's `curl` would be Invoke-WebRequest); the relay
    # listens on 127.0.0.1:18080 of that host, so the probe must run there.
    cmd = ('& "C:\\Windows\\System32\\curl.exe" -s -m 25 -x http://127.0.0.1:18080 '
           '-A "Roblox/WinInet" -H "Cookie: .ROBLOSECURITY=' + token + '" '
           'https://users.roblox.com/v1/users/authenticated')
    return ps(cmd, 60)


def classify(txt):
    if '"User is moderated"' in txt:
        return '403 moderated (face-locked)'
    if '"is not authenticated"' in txt or '9002' in txt:
        return '401 not authenticated (cookie dead / wrong egress)'
    if '"name"' in txt or '"id"' in txt:
        return '200 clear'
    if not txt.strip():
        return 'NO ANSWER (transport: relay/reverse down?)'
    return 'other: ' + txt[:160].replace('\n', ' ')


def winclick(x, y):
    ps('Set-Content -Path C:\\agent-work\\win9.actions.txt -Value "click %d %d" -Encoding ASCII; '
       'Start-ScheduledTask -TaskName win9; Start-Sleep -Seconds 4' % (x, y), 90)


# ----------------------------------------------------------------------------- steps
def cmd_state(_):
    print('reverse   :', ps(ADB + 'reverse --list', 60).replace('\n', ' | '))
    print('egress IP :', sh('curl -s --max-time 12 -x http://127.0.0.1:18080 https://api.ipify.org'))
    print('vulkan    :', repr(sh('head -c 1 /vendor/lib/hw/vulkan.default.so')))
    js = sh('su 0 cat ' + APPSTORAGE)
    m = re.search(r'"Username":"([^"]*)"', js)
    print('appStorage:', m.group(1) if m else None)
    print('cookie cnt:', sh('su 0 grep -c ROBLOSECURITY ' + COOKIES))


def cmd_egress(_):
    ps('Start-ScheduledTask -TaskName adb5158; Start-Sleep -Seconds 6', 90)
    print('reverse   :', ps(ADB + 'reverse --list', 60).replace('\n', ' | '))
    print('egress IP :', sh('curl -s --max-time 12 -x http://127.0.0.1:18080 https://api.ipify.org'))


def cmd_vulkan(_):
    v = sh('head -c 1 /vendor/lib/hw/vulkan.default.so').strip()
    if v == 'x':
        print('vulkan HAL already masked (/vendor/lib/hw/vulkan.default.so == "x")')
        return
    ps(ADB + 'push C:\\agent-work\\vkdis.sh /data/local/tmp/vkdis.sh', 60)
    print(sh('su 0 sh /data/local/tmp/vkdis.sh', 60)[-300:])
    print('after:', repr(sh('head -c 1 /vendor/lib/hw/vulkan.default.so')))


def cmd_probe(args):
    _, _, token = read_triplet(int(args[0]))
    print(classify(probe_token(token)))


def cmd_db(args):
    _, _, token = read_triplet(int(args[0]))
    sh('su 0 cp ' + COOKIES + ' /sdcard/_fl_live.db')
    sh('su 0 chmod 666 /sdcard/_fl_live.db')
    ps(ADB + 'pull /sdcard/_fl_live.db C:\\agent-work\\_fl_live.db', 90)
    live = os.path.join(HERE, '_fl_live.db')
    pull('C:/agent-work/_fl_live.db', live)
    work = os.path.join(HERE, 'fl_v21.db')
    shutil.copyfile(live, work)

    con = sqlite3.connect(work)
    cols = [r[1] for r in con.execute('PRAGMA table_info(cookies)')]
    now = int(time.time())
    c = (now + 11644473600) * 1000000
    exp = (now + 365 * 86400 + 11644473600) * 1000000
    val = {
        'creation_utc': c, 'host_key': '.roblox.com', 'top_frame_site_key': '',
        'name': '.ROBLOSECURITY', 'value': token, 'encrypted_value': b'', 'path': '/',
        'expires_utc': exp, 'is_secure': 1, 'is_httponly': 1, 'last_access_utc': c,
        'has_expires': 1, 'is_persistent': 1, 'priority': 1, 'samesite': -1,
        'source_scheme': 2, 'source_port': 443, 'last_update_utc': c,
    }
    common = [x for x in cols if x in val]
    con.execute('DELETE FROM cookies WHERE host_key=? AND name=?', ('.roblox.com', '.ROBLOSECURITY'))
    con.execute('INSERT INTO cookies(%s) VALUES (%s)' % (
        ','.join(common), ','.join('?' * len(common))), [val[x] for x in common])
    con.commit()
    n = con.execute("select count(*) from cookies where name='.ROBLOSECURITY'").fetchone()[0]
    con.close()
    print('db columns used:', len(common), 'of', len(cols), '| ROBLOSECURITY rows:', n)

    push(work, 'C:/agent-work/fl_v21.db')
    print(ps(ADB + 'push C:\\agent-work\\fl_v21.db /sdcard/rbxv21.db', 120)[:200])


def cmd_inject(_):
    sh('am force-stop ' + PKG)
    print(sh('su 0 sh /data/local/tmp/inj3.sh', 60))   # cp /sdcard/rbxv21.db -> Cookies; chown 10026; chmod 600; rm journal; grep -c


def cmd_launch(_):
    sh('monkey -p ' + PKG + ' -c android.intent.category.LAUNCHER 1', 60)
    time.sleep(8)
    js = sh('su 0 cat ' + APPSTORAGE)
    m = re.search(r'"Username":"([^"]*)"', js)
    print('appStorage Username:', m.group(1) if m else None)
    print('cookie cnt:', sh('su 0 grep -c ROBLOSECURITY ' + COOKIES))


def cmd_prepare(args):
    line = int(args[0])
    user, _, token = read_triplet(line)
    print('line %d user: %s' % (line, user))          # never print the cookie
    print('probe   :', classify(probe_token(token)))
    cmd_egress(None)
    cmd_vulkan(None)
    cmd_db([str(line)])
    cmd_inject(None)
    cmd_launch(None)


def cmd_deeplink(args):
    uid = args[0]
    print(sh('am start -a android.intent.action.VIEW -d '
             '"roblox://navigation/account_unlock?user_id=%s"' % uid, 60))
    time.sleep(5)
    shot('deeplink')


def cmd_tap(args):
    print(sh('input tap %s %s' % (args[0], args[1]), 30))


def cmd_winclick(args):
    winclick(int(args[0]), int(args[1]))


def cmd_winlist(_):
    print(ps('Set-Content -Path C:\\agent-work\\win9.actions.txt -Value "list" -Encoding ASCII; '
             'Start-ScheduledTask -TaskName win9; Start-Sleep -Seconds 4; '
             'Get-Content C:\\agent-work\\win9.log -Tail 25', 90))


def cmd_shot(args):
    shot(args[0] if args else 'shot')


def cmd_unlock(args):
    """Measured walk from home -> liveness screen on 5559 (verify each shot by eye!)."""
    uid = args[0]
    sh('am start -a android.intent.action.VIEW -d '
       '"roblox://navigation/account_unlock?user_id=%s"' % uid, 60)
    time.sleep(6)
    shot('u1_intro')                 # "Let's make sure you're you" -> Get started
    sh('input tap 360 1217', 30)     # Get started
    time.sleep(3)
    shot('u2_liveness')              # camera opens; LDPlayer host dialog appears
    winclick(1040, 570)              # "Turn on Camera" (host dialog, inside LDPlayer window)
    time.sleep(3)
    shot('u3_camera_on')
    sh('input tap 654 1185', 30)     # flip camera -> camera 0 (app default camera 1 = black)
    time.sleep(3)
    shot('u4_flipped')
    winclick(1040, 570)              # dialog again after the flip
    time.sleep(3)
    shot('u5_ready')                 # "Get ready to take a picture of your face ..."


CMDS = {k[4:]: v for k, v in list(globals().items()) if k.startswith('cmd_')}


def main():
    if len(sys.argv) < 2 or sys.argv[1] not in CMDS:
        print(__doc__)
        print('commands:', ', '.join(sorted(CMDS)))
        return 1
    CMDS[sys.argv[1]](sys.argv[2:])
    return 0


if __name__ == '__main__':
    sys.exit(main())
