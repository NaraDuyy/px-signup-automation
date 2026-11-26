import os
os.environ["ZEROFARM_REQUIRE_JOIN"] = "1"
import zerofarm_bridge as z
rows = z.read_created()
print("eligible:", len(rows))
print("names:", [u for u, _ in rows][:8])
