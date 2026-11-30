import json
import pathlib
import requests

QUESTION = """Native Windows game client, launched by a custom URI scheme, web platform
backend. I need your best mechanism-level analysis. Please don't ask me which
product it is; the mechanics are the question.

FLOW
1. I obtain a short-lived auth ticket from the platform's web API using a valid
   session cookie (works: HTTP 200, ticket ~555 chars).
2. I launch the installed client:  gameclient:1+launchmode:play+gameinfo:<ticket>
   +launchtime:<ms>+placelauncherurl:<https launcher url with placeId>
   +browsertrackerid:<id>+locale...
3. The client starts, and ~2 s later its log says:
       WebLogin HTTP error, statusCode: 403
   and it never opens a game window.

WHAT I HAVE VERIFIED
- The same account cookie authenticates fine over HTTP (200) from the same proxy
  exit that the ticket was minted on, so the session is valid.
- The machine's WinINET and WinHTTP proxy settings are pointed at a local
  forwarder that exits through that same proxy, so the client's requests should
  leave from the same IP as the ticket.
- The failure is always at WebLogin, before any game server connection.

QUESTIONS
1. What is WebLogin in this class of client, and what would make it 403 when the
   ticket is fresh and valid? Rank: ticket/IP binding, browser-tracker-id
   mismatch, missing device headers, anti-automation interstitial in the embedded
   web view, clock skew, launch URI encoding.
2. In browsers the platform shows a press-and-hold human-verification widget
   before letting a session through. If that same gate sits in front of
   WebLogin, can a pre-solved cookie set from a browser session be injected so
   the client's WebLogin passes? Which cookie families are typically consulted,
   and does the client share the browser cookie jar or keep its own?
3. Does the client normally rely on the browser to have already established the
   anti-automation state (i.e. the browser handshake passes a token into the
   launch URI), and if so what field carries it?
4. Concretely: what is the cheapest sequence of experiments to distinguish
   'IP/ticket mismatch' from 'the client must present a pre-solved challenge
   state'? I can capture the client's HTTP requests if that helps.

Prioritised and concrete, please; I can act on specific tests."""

r = requests.post("http://127.0.0.1:8787/v1/chat",
                  headers={"Content-Type": "application/json"},
                  json={"model": "claude-opus-5-5", "message": QUESTION,
                        "mode": "oneshot", "max_tokens": 7000, "effort": "high"},
                  timeout=900)
print("status:", r.status_code)
d = r.json()
pathlib.Path("opus_join.txt").write_text(d.get("text") or json.dumps(d)[:4000],
                                         encoding="utf-8")
print((d.get("text") or "")[:3000])
