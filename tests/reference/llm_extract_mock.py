# tx llm extract against a local stand-in for the three services. No real service is called and no real key used.
#   python llm_extract_mock.py <repo> <stata> <empty work folder>
import json, subprocess, sys, threading
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

repo, stata, work = sys.argv[1:4]
seen = []


class Mock(BaseHTTPRequestHandler):
    def log_message(self, *a):
        pass

    def do_POST(self):
        req = json.loads(self.rfile.read(int(self.headers["content-length"])))
        doc = req["messages"][-1]["content"].split("<document>\n")[1].rsplit("\n</document>")[0]
        seen.append((self.path, req, doc))
        # "actor:stance:year" pieces separated by ; are the records the "model" finds
        rows = [dict(zip(["actor", "stance", "year"], p.split(":"))) for p in doc.split(";") if ":" in p]
        for r in rows:
            r["year"] = float(r["year"])
        schema = req.get("format") or req.get("response_format", {}).get("json_schema", {}).get("schema") \
            or req["output_config"]["format"]["schema"]
        if "records" in schema["properties"]:
            answer = json.dumps({"records": rows})
        else:
            answer = json.dumps(rows[0] if rows else {"actor": "", "stance": "", "year": None})
        if "BAD" in doc:
            answer = "I cannot say."
        if self.path == "/v1/messages":
            body = {"model": req["model"], "stop_reason": "end_turn", "usage": {}, "content": [{"type": "text", "text": answer}]}
        elif self.path == "/v1/chat/completions":
            body = {"model": req["model"], "usage": {}, "choices": [{"finish_reason": "stop", "message": {"content": answer}}]}
        else:
            body = {"model": req["model"], "message": {"content": answer}, "done_reason": "stop"}
        data = json.dumps(body).encode()
        self.send_response(200)
        self.send_header("content-length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)


server = ThreadingHTTPServer(("127.0.0.1", 0), Mock)
threading.Thread(target=server.serve_forever, daemon=True).start()
url = f"http://127.0.0.1:{server.server_address[1]}"

open(f"{work}/book.txt", "w").write("Who takes which position, and when.\n")
do = r'''
clear all
set more off
sysdir set PLUS "@W@/plus"
net install tx, from("@R@") replace
net install txllm, from("@R@") replace
input str60 body str4 key
"Ann:favor:2001"                     "a"
"Bob:AGAINST:2002;Cy:favor:2003"     "b"
""                                   "c"
"nothing here"                       "d"
"BAD"                                "e"
"Ann:favor:2001"                     "f"
end
tx set body, id(key)
local o provider(ollama) model(m1) codebook("@W@/book.txt") baseurl(@U@)
local f fields(actor stance(favor against) year(number))

tx llm extract, `o' `f' generate(x) cache("@W@/c.jsonl")
assert r(N_coded) == 4 & r(N_failed) == 1 & r(N_empty) == 1
assert x_actor[1] == "Ann" & x_actor[2] == "Bob" & x_actor[6] == "Ann" & x_actor[4] == "" & x_actor[5] == ""
assert x_stance[1] == 1 & x_stance[2] == 2 & missing(x_stance[4])
assert "`: label (x_stance) 2'" == "against"
assert x_year[1] == 2001 & x_year[2] == 2002 & missing(x_year[3])

* a second run reads everything it can from the cache
tx llm extract, `o' `f' generate(x) cache("@W@/c.jsonl") replace
assert r(N_cached) == 4 & r(N_coded) == 0
assert x_actor[2] == "Bob" & x_year[6] == 2001

tx llm extract, `o' `f' many frame(st) cache("@W@/m.jsonl")
assert r(N_records) == 4
frame st {
    assert _N == 4
    assert key[1] == "a" & key[2] == "b" & key[3] == "b" & key[4] == "f"
    assert record[3] == 2 & actor[3] == "Cy" & stance[3] == 1 & year[3] == 2003
}
capture noisily tx llm extract, `o' `f' many frame(st)
assert _rc
foreach p in openai anthropic {
    tx llm extract in 1/2, provider(`p') model(m1) codebook("@W@/book.txt") baseurl(@U@) `f' many frame(st) replace
    frame st: assert _N == 3
}
capture noisily tx llm extract, `o' `f' many generate(y) frame(z)
assert _rc == 198
capture noisily tx llm extract, `o' fields(a a) generate(y)
assert _rc == 198
tx llm extract, `o' `f' dryrun many
assert r(N_to_send) == 4

* a long document makes ollama read with a larger window
clear
set obs 2
generate strL body = "Ann:favor:2001"
replace body = body + ";" + 4000 * "word " in 2
tx llm extract body, `o' `f' generate(x)
assert x_actor[2] == "Ann"
display "STATA FINISHED"
exit, clear STATA
'''.replace("\\`", "`").replace("@W@", work).replace("@R@", repo).replace("@U@", url)
open(f"{work}/run.do", "w").write(do)
subprocess.run([stata, "-b", "do", "run.do"], cwd=work)
log = open(f"{work}/run.log", errors="replace").read()
ok = "STATA FINISHED\n" in log
if not ok:
    print(log[-3500:])


def check(what, cond):
    global ok
    print(("ok    " if cond else "WRONG ") + what)
    ok &= bool(cond)


ollama = [s for s in seen if s[0] == "/api/chat"]
check("short documents leave the window alone", "num_ctx" not in ollama[0][1]["options"])
check("a long document asks for a larger window", ollama[-1][1]["options"].get("num_ctx") == 8192)
print("PASS" if ok else "FAIL")
sys.exit(0 if ok else 1)
