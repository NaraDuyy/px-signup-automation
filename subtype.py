"""Split the no_answer failures: did the submit request ever leave the browser?"""
import collections
import glob

counts = collections.Counter()
examples = {}
for f in glob.glob("failures/*no_answer*.log"):
    try:
        text = open(f, encoding="utf-8", errors="replace").read()
    except Exception:
        continue
    if "submit swallowed" in text:
        key = "request_never_fired"
    elif "no answer +" in text:
        key = "request_fired_no_reply"
    elif "px hold challenge" in text:
        key = "challenge_late"
    else:
        key = "unclassified"
    counts[key] += 1
    examples.setdefault(key, text.strip().splitlines()[-1][:110] if text.strip() else "")

total = sum(counts.values())
print(f"no_answer logs: {total}")
for k, n in counts.most_common():
    print(f"  {k:22s} {n:5d}  {100*n/total:5.1f}%")
for k, v in examples.items():
    print(f"  [{k}] last line: {v}")
