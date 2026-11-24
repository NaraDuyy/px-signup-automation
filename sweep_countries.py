"""Sweep every ISO 3166-1 alpha-2 code through the Nettify generator.

A code is CONFIRMED when the built exit resolves to that same country code. The
sweep paces itself because the geo check uses ip-api's free tier (~45 req/min):
each build does 2 geo lookups, so 5 concurrent builds stay under the limit.
Failures are retried once (a rate-limit or empty answer is not proof a country
is unsupported).

Writes: nettify_confirmed_countries.txt (one comma-separated line, no creds)
Scratch: <scratch>/nettify_sweep/<CC>.txt  (output files stay out of the project)
"""
import concurrent.futures as cf
import pathlib
import re
import subprocess
import sys
import time

HERE = pathlib.Path(__file__).resolve().parent
PY = sys.executable
SCRATCH = pathlib.Path(r"C:/Users/ADMIN/AppData/Local/hermes/cache/scratch/nettify_sweep")
OUTFILE = HERE / "nettify_confirmed_countries.txt"

ISO = """AD AE AF AG AI AL AM AO AQ AR AS AT AU AW AX AZ BA BB BD BE BF BG BH BI BJ BL BM BN BO BQ BR BS BT BV BW BY BZ
CA CC CD CF CG CH CI CK CL CM CN CO CR CU CV CW CX CY CZ DE DJ DK DM DO DZ EC EE EG EH ER ES ET FI FJ FK FM FO FR
GA GB GD GE GF GG GH GI GL GM GN GP GQ GR GS GT GU GW GY HK HM HN HR HT HU ID IE IL IM IN IO IQ IR IS IT JE JM JO JP
KE KG KH KI KM KN KP KR KW KY KZ LA LB LC LI LK LR LS LT LU LV LY MA MC MD ME MF MG MH MK ML MM MN MO MP MQ MR MS MT
MU MV MW MX MY MZ NA NC NE NF NG NI NL NO NP NR NU NZ OM PA PE PF PG PH PK PL PM PN PR PS PT PW PY QA RE RO RS RU RW
SA SB SC SD SE SG SH SI SJ SK SL SM SN SO SR SS ST SV SX SY SZ TC TD TF TG TH TJ TK TL TM TN TO TR TT TV TW TZ UA UG
UM US UY UZ VA VC VE VG VI VN VU WF WS YE YT ZA ZM ZW""".split()


def build(code):
    out = SCRATCH / f"{code}.txt"
    cmd = [PY, "nettify_tool.py", "build", "--country", code, "--count", "1",
           "--server", "eu", "--protocol", "http", "--threads", "1",
           "--no-speed", "--out", str(out), "--creds-from", "nettify_creds.txt"]
    try:
        r = subprocess.run(cmd, cwd=str(HERE), capture_output=True, text=True, timeout=90)
        txt = (r.stdout or "") + (r.stderr or "")
        m = re.search(r"countries:\s*\[\('([A-Z]{2})',\s*\d+\)\]", txt)
        if m and m.group(1) == code:
            return code, True, "match"
        return code, False, (m.group(1) if m else "no-country-line")
    except Exception as e:
        return code, False, type(e).__name__


def main():
    SCRATCH.mkdir(parents=True, exist_ok=True)
    t0 = time.time()
    confirmed, failed = [], {}
    with cf.ThreadPoolExecutor(max_workers=5) as ex:
        for code, ok, why in ex.map(build, ISO):
            if ok:
                confirmed.append(code)
                print(f"  {code} ok ({len(confirmed)})", flush=True)
            else:
                failed[code] = why
    # one retry pass for anything that did not confirm
    if failed:
        print(f"retrying {len(failed)}: {' '.join(sorted(failed))}", flush=True)
        with cf.ThreadPoolExecutor(max_workers=3) as ex:
            for code, ok, why in ex.map(build, sorted(failed)):
                if ok:
                    confirmed.append(code)
                    failed.pop(code, None)
                    print(f"  {code} ok on retry", flush=True)

    confirmed = sorted(set(confirmed))
    OUTFILE.write_text(",".join(confirmed) + "\n", encoding="utf-8")
    print(f"SWEEP_DONE tested={len(ISO)} confirmed={len(confirmed)} failed={len(failed)} "
          f"seconds={int(time.time()-t0)}", flush=True)
    print(f"failed: {' '.join(sorted(failed))}", flush=True)
    return 0


if __name__ == "__main__":
    sys.exit(main())
