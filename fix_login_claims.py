import json, os
B = r"C:\px-signup"
st = json.load(open(os.path.join(B, "autojoin_state.json"), encoding="utf-8"))
n = 0
for nm, v in st.items():
    if isinstance(v, dict) and v.get("final") == "login_fail":
        p = os.path.join(B, "claims", nm + ".claim")
        if os.path.exists(p):
            os.remove(p)
            n += 1
print("removed claims for login_fail:", n)
