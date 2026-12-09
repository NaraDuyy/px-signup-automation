"""Show vp_refill.py config lines with the password masked."""
import re

for i, line in enumerate(open(r"C:\px-signup\vp_refill.py", encoding="utf-8"), 1):
    if i > 24:
        break
    print(re.sub(r'(PWD\s*=\s*")[^"]*', r"\1***", line.rstrip()))
