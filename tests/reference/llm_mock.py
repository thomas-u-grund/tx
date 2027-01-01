# tx llm code against a local stand-in for the three services. No real service is called and no real key used.
#   python llm_mock.py <repo> <stata> <empty work folder>
import json, os, subprocess, sys, threading, time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

repo, stata, work = sys.argv[1:4]
seen, lock, tries = [], threading.Lock(), {}


class Mock(BaseHTTPRequestHandler):
    def log_message(self, *a):
        pass

    def send(self, status, body, headers=()):
        data = body if isinstance(body, bytes) else json.dumps(body).encode()
        self.send_response(status)
        for k, v in headers:
            self.send_header(k, v)
        self.send_header("content-type", "application/json")
        self.send_header("content-length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    def do_POST(self):
        req = json.loads(self.rfile.read(int(self.headers["content-length"])))
        head = {k.lower(): v for k, v in self.headers.items()}
        doc = req["messages"][-1]["content"].split("<document>\n")[1].rsplit("\n</document>")[0]
        with lock:
            seen.append((self.path, head, req, doc))
            tries[doc] = tries.get(doc, 0) + 1
            n = tries[doc]
        if "BUSY" in doc and n <= 2:
            return self.send(429, {"error": {"message": "slow down"}}, [("retry-after", "0.2")])
        if "OVERLOADED" in doc:
            return self.send(529, {"error": {"message": "overloaded"}})
        if "DENIED" in doc:
            return self.send(401, {"error": {"message": "invalid x-api-key"}})
        if "TOOLONG" in doc:
            return self.send(400, {"error": {"message": "prompt is too long"}})
        if "GARBLED" in doc and n == 1:
            return self.send(200, b"<html>proxy</html>")
        answer = json.dumps({"category": "Positive" if "good" in doc else "negative"})
        if "WRONGWORD" in doc:
            answer = json.dumps({"category": "maybe"})
        if self.path == "/v1/messages":
            body = {"model": req["model"], "stop_reason": "end_turn", "usage": {"input_tokens": 10, "output_tokens": 3},
                    "content": [{"type": "thinking", "thinking": ""}, {"type": "text", "text": answer}]}
            if "REFUSE" in doc:
                body.update(stop_reason="refusal", content=[])
            if "CUT" in doc:
                body.update(stop_reason="max_tokens")
            if "OTHERMODEL" in doc:
                body["model"] = "claude-opus-4-8"
        elif self.path == "/v1/chat/completions":
            message = {"content": answer}
            if "REFUSE" in doc:
                message = {"content": None, "refusal": "no"}
            body = {"model": req["model"], "usage": {"prompt_tokens": 7, "completion_tokens": 2},
                    "choices": [{"finish_reason": "length" if "CUT" in doc else "stop", "message": message}]}
        else:
            body = {"model": req["model"], "message": {"content": answer}, "prompt_eval_count": 5, "eval_count": 2,
                    "done_reason": "length" if "CUT" in doc else "stop"}
        self.send(200, body)


server = ThreadingHTTPServer(("127.0.0.1", 0), Mock)
threading.Thread(target=server.serve_forever, daemon=True).start()
url = f"http://127.0.0.1:{server.server_address[1]}"

open(f"{work}/book.txt", "w").write('Code the tone. "Positive" means praise. Uses $dollar and `ticks`.\n')
open(f"{work}/key.txt", "w").write("sk-test-not-a-real-key\n")
do = r'''
clear all
set more off
sysdir set PLUS "@W@/plus"
net install tx, from("@R@") replace
net install txllm, from("@R@") replace
input str40 body byte id
"good day"        1
"bad day"         2
"good day"        3
""                4
"BUSY good"       5
"REFUSE this"     6
"CUT short"       7
"GARBLED good"    8
"WRONGWORD"       9
"TOOLONG"        10
end
tx set body, id(id)
local c codebook("@W@/book.txt") categories(positive negative) baseurl(@U@) model(m1)

tx llm code, provider(anthropic) `c' keyfile("@W@/key.txt") cache("@W@/a.jsonl") dryrun
assert r(N_to_send) == 8 & r(N_cached) == 0 & r(N_empty) == 1

tx llm code, provider(anthropic) `c' keyfile("@W@/key.txt") cache("@W@/a.jsonl") generate(a)
assert r(N_coded) == 5 & r(N_refused) == 1 & r(N_failed) == 3 & r(N_empty) == 1
assert a[1] == 1 & a[2] == 2 & a[3] == 1 & a[5] == 1 & a[8] == 1
assert missing(a[4]) & missing(a[6]) & missing(a[7]) & missing(a[9]) & missing(a[10])
assert "`: label (a) 1'" == "positive"

* a second run sends only what was not answered
tx llm code, provider(anthropic) `c' keyfile("@W@/key.txt") cache("@W@/a.jsonl") generate(a2)
assert r(N_cached) == 5 & r(N_coded) == 0
assert a2 == a

foreach p in openai ollama {
    tx llm code, provider(`p') `c' generate(`p') parallel(8)
    assert `p'[1] == 1 & `p'[2] == 2 & `p'[5] == 1 & missing(`p'[7])
}

* a key from the environment is named explicitly when the address is not the provider's own
tx llm code in 1/2, provider(openai) `c' keyenv(TX_TEST_KEY) generate(e)
capture noisily tx llm code in 1/2, provider(openai) `c' keyenv(TX_NO_SUCH_KEY) generate(x)
assert _rc == 498
capture noisily tx llm code in 1/2, provider(openai) model(m1) codebook("@W@/book.txt") categories(a b) ///
    baseurl(http://example.com) generate(x)
assert _rc == 498
capture noisily tx llm code in 1/2, provider(openai) model(m1) codebook("@W@/book.txt") categories(a) generate(x)
assert _rc == 198
capture confirm variable x
assert _rc

* errors that would hit every request stop the command; a passing overload is retried and then given up
replace body = "DENIED" in 1
capture noisily tx llm code in 1/1, provider(anthropic) `c' generate(x)
assert _rc == 498
replace body = "OVERLOADED" in 1
tx llm code in 1/2, provider(ollama) `c' generate(x) retries(1)
assert r(N_failed) == 1 & r(N_coded) == 1
replace body = "OTHERMODEL good" in 1
tx llm code in 1/1, provider(anthropic) `c' generate(x) replace
assert r(N_fallback) == 1
assert "$TX_LLM_MODEL$TX_LLM_KEYFILE" == ""
display "STATA FINISHED"
exit, clear STATA
'''.replace("@W@", work).replace("@R@", repo).replace("@U@", url)
open(f"{work}/run.do", "w").write(do)
subprocess.run([stata, "-b", "do", "run.do"], cwd=work, env=dict(os.environ, TX_TEST_KEY="sk-env-not-real"))
log = open(f"{work}/run.log", errors="replace").read()
ok = "STATA FINISHED\n" in log
if not ok:
    print(log[-3500:])


def check(what, cond):
    global ok
    print(("ok    " if cond else "WRONG ") + what)
    ok &= bool(cond)


first = [s for s in seen if s[0] == "/v1/messages"][0]
check("anthropic headers", first[1].get("x-api-key") == "sk-test-not-a-real-key" and first[1].get("anthropic-version") == "2026-10-21"
      and "anthropic-beta" not in first[1])
check("anthropic body", first[2]["output_config"]["format"]["schema"]["properties"]["category"]["enum"] == ["positive", "negative"]
      and first[2]["system"][0]["cache_control"] == {"type": "ephemeral"} and "$dollar and `ticks`" in first[2]["system"][0]["text"]
      and "temperature" not in first[2] and first[2]["max_tokens"] == 16000)
o = [s for s in seen if s[0] == "/v1/chat/completions"]
check("openai sends no key to another address unless told", "authorization" not in o[0][1])
check("openai key from the named variable", any(s[1].get("authorization") == "Bearer sk-env-not-real" for s in o))
check("identical documents sent once per run", sum(1 for s in seen if s[0] == "/api/chat" and s[3] == "good day") == 1)
check("the key appears nowhere in the log or the cache", "sk-test-not" not in log + open(f"{work}/a.jsonl").read())
print("PASS" if ok else "FAIL")
sys.exit(0 if ok else 1)
