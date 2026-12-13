"""Generates static HTML mockups (dark Sesori/Prego look) for the MCP sign-in redesign."""
import pathlib

OUT = pathlib.Path("/tmp/mcpux/mock/html")
OUT.mkdir(parents=True, exist_ok=True)

CSS = """
*{box-sizing:border-box} body{margin:0;width:700px;height:1017px;background:#0b0b0c;font-family:-apple-system,'SF Pro Text',Helvetica,sans-serif;color:#f2f2f2;overflow:hidden}
.top{height:128px;padding:22px 24px;display:flex;align-items:flex-start;justify-content:space-between;opacity:.45}
.brand{font-size:24px;font-weight:600;margin-top:16px} .icons{display:flex;gap:10px}.icons span{width:58px;height:58px;border:1.5px solid #555;border-radius:50%;display:inline-block}
.sheet{position:absolute;top:128px;left:0;right:0;bottom:0;background:#1a1b1d;border-radius:34px 34px 0 0;padding:0 40px}
.grab{width:54px;height:6px;border-radius:3px;background:#555;margin:9px auto 0}
.hdr{height:90px;display:flex;align-items:center;justify-content:center;position:relative;font-size:24px;font-weight:700}
.x{position:absolute;right:-8px;width:62px;height:62px;border:1.5px solid #666;border-radius:50%;display:flex;align-items:center;justify-content:center;font-size:30px;font-weight:300}
.tags span{border:1px solid #333;border-radius:8px;padding:4px 9px;font-size:15px;color:#aaa;margin-right:6px}
h1{font-size:25px;margin:18px 0 10px;line-height:1.25} p{font-size:17px;line-height:1.45;color:#d6d6d6;margin:8px 0}
.muted{color:#9a9a9a;font-size:15px}
.btn{display:flex;align-items:center;justify-content:center;gap:10px;height:58px;border-radius:29px;font-size:18px;font-weight:600;margin:12px 0}
.primary{background:#0060e6;color:#fff}.secondary{background:#2a2b2e;color:#e8e8e8}.ghost{color:#9fb8ff}
.row{display:flex;gap:10px}.row .btn{flex:1}
.chips span{display:inline-block;padding:12px 20px;border-radius:24px;background:#242527;color:#777;font-size:16px;margin-right:6px}
.logo{width:64px;height:64px;border-radius:16px;background:#6c5fc7;color:#fff;font-weight:800;font-size:30px;display:flex;align-items:center;justify-content:center}
.pair{display:flex;align-items:center;gap:14px;margin:26px 0 8px}.pair .arrow{color:#777;font-size:24px}
.sesori{background:#e9e9e9;color:#111}
.steps{margin:26px 0;padding:0;list-style:none}.steps li{display:flex;gap:14px;align-items:flex-start;padding:12px 0;font-size:17px;color:#9a9a9a}
.steps .dot{width:28px;height:28px;border-radius:50%;border:2px solid #444;flex:none;display:flex;align-items:center;justify-content:center;font-size:15px}
.steps .done{color:#e6e6e6}.steps .done .dot{background:#1f8f4e;border-color:#1f8f4e;color:#fff}
.steps .now{color:#fff;font-weight:600}.steps .now .dot{border-color:#4d8dff;border-top-color:transparent}
.card{background:#232427;border-radius:18px;padding:18px 20px;margin:14px 0}
.ok{width:96px;height:96px;border-radius:50%;background:#1f8f4e;margin:34px auto 12px;display:flex;align-items:center;justify-content:center;font-size:52px;color:#fff}
.warn{width:96px;height:96px;border-radius:50%;background:#3a2a12;margin:34px auto 12px;display:flex;align-items:center;justify-content:center;font-size:50px;color:#f0a53a}
.center{text-align:center}
.banner{background:#13301f;border:1px solid #1f8f4e;border-radius:16px;padding:14px 18px;color:#bff0cf;font-size:16px;margin:14px 0}
.note{position:absolute;bottom:14px;left:40px;right:40px;font-size:13px;color:#e0a000;text-align:center}
.spin{display:inline-block;width:20px;height:20px;border:3px solid #9fc0ff;border-top-color:transparent;border-radius:50%}
.kv{font-size:15px;color:#9a9a9a}.kv b{color:#ddd;font-weight:500}
"""


def page(name, body, label):
    html = f"""<!doctype html><html><head><meta charset=utf-8><style>{CSS}</style></head><body>
<div class=top><div class=brand>Sesori · Test ⌄</div><div class=icons><span></span><span></span><span></span><span></span></div></div>
<div class=sheet><div class=grab></div>{body}</div><div class=note>{label}</div></body></html>"""
    (OUT / f"{name}.html").write_text(html)


def hdr(title):
    return f'<div class=hdr>{title}<div class=x>×</div></div>'


PAIR = '<div class=pair><div class="logo sesori">S</div><div class=arrow>→</div><div class=logo>A</div><div><b style="font-size:19px">Acme Issues</b><div class=muted>for Issue triager</div></div></div>'

# ---------- Option A: one focused sign-in sheet ----------
page("A1-todo", hdr("To-do") + """
<div class=tags><span>Normal</span><span>for Issue triager</span></div>
<h1>Sign in to Acme Issues for Issue triager</h1>
<p>Issue triager needs your Acme Issues sign-in to read new errors.</p>
<a class="btn primary">Sign in to Acme Issues</a>
<p class="muted center">Opens Acme Issues in a browser. This To-do closes by itself once you're signed in.</p>
<div style="height:70px"></div>
<p class=muted>Note (optional)</p><div class=card style="height:80px"></div>
<div class=row><a class="btn secondary">Not now</a><a class="btn secondary">Refine</a></div>
""", "Option A · 1/5 · The To-do: one clear action; 'Done' is replaced by 'Not now' while sign-in is pending")

page("A2-preparing", hdr("Sign in to Acme Issues") + PAIR + """
<p>Issue triager will use your Acme Issues account to read new errors.</p>
<ul class=steps>
<li class=now><span class=dot></span><div>Getting your computer ready…<div class=muted>Starting Issue triager's session</div></div></li>
<li><span class=dot>2</span><div>Approve access in your browser</div></li>
<li><span class=dot>3</span><div>Finish on your computer</div></li></ul>
<a class="btn secondary">Cancel</a>
""", "Option A · 2/5 · Tap → this sheet opens at once (feedback within 100 ms); the browser opens by itself when ready")

page("A3-browser", hdr("Sign in to Acme Issues") + PAIR + """
<ul class=steps>
<li class=done><span class=dot>✓</span><div>Computer ready</div></li>
<li class=now><span class=dot></span><div>Approve access in your browser<div class=muted>The page may say “Claude Code”: that's the tool Issue triager runs on.</div></div></li>
<li><span class=dot>3</span><div>Finish on your computer</div></li></ul>
<a class="btn primary">Open the sign-in page again</a>
<a class="btn secondary">Cancel</a>
""", "Option A · 3/5 · Shown while the browser is up or after the user returns without finishing")

page("A4-success", hdr("Sign in to Acme Issues") + """
<div class=ok>✓</div>
<h1 class=center>Acme Issues is connected</h1>
<p class=center>Issue triager can read your Acme Issues errors now.<br>We marked the To-do done and told Issue triager.</p>
<div style="height:120px"></div>
<a class="btn primary">Done</a>
""", "Option A · 4/5 · Clear success; closing returns to the To-do list with the To-do under Done")

page("A5-cancelled", hdr("Sign in to Acme Issues") + """
<div class=warn>!</div>
<h1 class=center>Sign-in wasn't finished</h1>
<p class=center>You closed the Acme Issues page before approving. Nothing changed.</p>
<div style="height:100px"></div>
<a class="btn primary">Try again</a>
<a class="btn secondary">Not now</a>
""", "Option A · 5/5 · Cancel / declined / failed share one layout; failures say what to do, e.g. 'Ask Sesori for help' sends it back")

page("A6-failed", hdr("Sign in to Acme Issues") + """
<div class=warn>!</div>
<h1 class=center>Couldn't connect Acme Issues</h1>
<p class=center>Your computer couldn't finish the sign-in. It may be offline, or Acme Issues refused the request.</p>
<div class=card><div class=kv>Details for Sesori<br><b>Claude Code · acme-issues · sign-in failed on the computer</b></div></div>
<div style="height:30px"></div>
<a class="btn primary">Try again</a>
<a class="btn secondary">Ask Sesori for help</a>
""", "Option A · failure: no 'check the bridge logs' dead end; 'Ask Sesori' refines the To-do with the error attached")

# ---------- Option B: inline in the To-do ----------
page("B1-inline-waiting", hdr("To-do") + """
<div class=tags><span>Normal</span><span>for Issue triager</span></div>
<h1>Sign in to Acme Issues for Issue triager</h1>
<p>Issue triager needs your Acme Issues sign-in to read new errors.</p>
<div class=card>
<div style="display:flex;gap:12px;align-items:center;font-size:17px;font-weight:600"><span class=spin></span>Waiting for you to approve in the browser</div>
<p class=muted style="margin-top:10px">Step 2 of 3 · The page may say “Claude Code”.</p>
<div class=row><a class="btn secondary">Open page again</a><a class="btn secondary">Cancel</a></div></div>
<div style="height:40px"></div>
<p class=muted>Note (optional)</p><div class=card style="height:80px"></div>
""", "Option B · 1/2 · No extra sheet: the Sign in button turns into a live status card inside the To-do")

page("B2-inline-success", hdr("To-do") + """
<h1>Sign in to Acme Issues for Issue triager</h1>
<p>Issue triager needs your Acme Issues sign-in to read new errors.</p>
<div class=banner><b>✓ Signed in to Acme Issues.</b><br>Issue triager can use it now. This To-do is done.</div>
<div style="height:300px"></div>
<a class="btn primary">Close</a>
""", "Option B · 2/2 · Success lands where the user started; the To-do then moves to Done")

# ---------- Option C: keep MCP screens, deep-link and fix copy ----------
page("C1-deeplinked-controls", hdr("Acme Issues") + """
<p class=muted>Used by Issue triager · from your computer's Claude Code setup</p>
<div class=card><div style="font-size:18px;font-weight:600">Sign-in needed</div>
<p class=muted>Sign in so Issue triager can read Acme Issues. Opens your browser.</p>
<a class="btn primary">Sign in</a></div>
<div class=card><div style="display:flex;gap:12px;align-items:center;font-size:17px"><span class=spin></span>Opening Acme Issues in your browser…</div></div>
<p class=muted style="margin-top:30px">More</p>
<a class="btn secondary">Reconnect</a><a class="btn secondary">Turn off</a><a class="btn secondary">Sign out</a>
""", "Option C · The To-do opens straight onto the server (no list, no details sheet); jargon rewritten; Sign in first")

page("C2-deeplinked-success", hdr("Acme Issues") + """
<p class=muted>Used by Issue triager · from your computer's Claude Code setup</p>
<div class=card><div style="font-size:18px;font-weight:600;color:#7fe0a5">✓ Signed in</div>
<p class=muted>Issue triager can use Acme Issues now. The To-do is done.</p>
<a class="btn secondary">Back to To-do</a></div>
<p class=muted style="margin-top:30px">More</p>
<a class="btn secondary">Reconnect</a><a class="btn secondary">Turn off</a><a class="btn secondary">Sign out</a>
""", "Option C · success state refreshes the server status itself; no 'refresh or reconnect' homework")

print("ok")
