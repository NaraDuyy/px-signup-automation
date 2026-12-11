import sqlite3, os, sys

def dump(path, label):
    print("=== %s ===" % label)
    if not os.path.exists(path):
        print("  missing"); return
    con = sqlite3.connect(path)
    cur = con.cursor()
    try:
        cols = [r[1] for r in cur.execute("PRAGMA table_info(cookies)")]
        print("  cols: %s" % ",".join(cols))
        for host, name, vl, el in cur.execute(
                "select host_key,name,length(value),length(encrypted_value) from cookies order by host_key"):
            print("  host=%-28s name=%-24s vlen=%s elen=%s" % (host, name, vl, el))
    except Exception as e:
        print("  no cookies table: %s" % e)
        for (t,) in cur.execute("select name from sqlite_master where type='table'"):
            print("  table: %s" % t)
    con.close()

dump(r"C:\px-signup\awdata\Default\Cookies", "WebView Cookies")
dump(r"C:\px-signup\awdata\files\appData\rbx-storage.db", "rbx-storage.db")
