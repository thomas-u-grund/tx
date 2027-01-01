# tx embed and tx classify against Hugging Face transformers.
#   python models_transformers.py <repo> <stata> <work folder> <model folder>
# <model folder>: minilm/ and sst2/ (all-MiniLM-L6-v2 and distilbert-base-uncased-finetuned-sst-2-english as downloaded)
# and minilm.gguf, sst2.gguf, converted with the patched llama.cpp (plugin/txnn). Needs torch, transformers,
# sentence-transformers.
import random, subprocess, sys
import numpy as np, torch
from sentence_transformers import SentenceTransformer
from transformers import AutoModelForSequenceClassification, AutoTokenizer

repo, stata, work, models = sys.argv[1:5]
texts = [
    "The cat sat on the mat.", "I absolutely loved this film; it was wonderful!", "This is the worst service I have ever had.",
    "The committee will meet on Tuesday to discuss the budget.", "Not bad at all.",
    "I can't say I enjoyed it, but it wasn't terrible either.", "Unemployment rose to 7.5% in Q3, the ministry said.",
    "WE MUST ACT NOW!!!", "caf\xe9 na\xefve r\xe9sum\xe9 - quoted text...", "a", "https://example.org is down again :(",
    "Immigration policy divides the parliament along familiar lines.",
]
rng = random.Random(1)
vocab = [w for w in open(models + "/minilm/vocab.txt", encoding="utf-8").read().split()
         if w.isalpha() and w.isascii() and len(w) > 2]
texts += [" ".join(rng.choice(vocab) for _ in range(rng.randint(3, 120))) + "." for _ in range(40)]
texts.append(" ".join(rng.choice(vocab) for _ in range(900)))  # longer than either model reads

embedder = SentenceTransformer(models + "/minilm", device="cpu")
want_e = embedder.encode(texts, batch_size=1)
tok = AutoTokenizer.from_pretrained(models + "/sst2")
clf = AutoModelForSequenceClassification.from_pretrained(models + "/sst2").eval()
with torch.no_grad():
    want_p = np.array([torch.softmax(clf(**tok(t, return_tensors="pt", truncation=True, max_length=512)).logits, -1)[0].numpy()
                       for t in texts])

for i, t in enumerate(texts, 1):
    open(f"{work}/doc{i}", "w", encoding="utf-8").write(t)
do = ["clear all", "set more off", f'sysdir set PLUS "{work}/plus"', f'global TX_MODELS "{work}/installed"',
      f'net install tx, from("{repo}") replace', f'net install txnn, from("{repo}") replace',
      f"set obs {len(texts)}", "gen long id = _n", f'gen strL body = fileread("{work}/doc" + string(_n))',
      "tx set body, id(id)",
      f'tx setup mini, from("{models}/minilm.gguf")', f'tx setup sst, from("{models}/sst2.gguf")',
      "tx setup", 'assert "`r(models)\'" == "mini sst"',
      "capture noisily tx classify, model(mini) generate(x_)", "assert _rc == 498",
      "capture noisily tx embed, model(nothing) generate(x_)", "assert _rc == 601"]
for device, cpu in (("gpu", ""), ("cpu", "cpu")):
    do += [f"tx embed, model(mini) generate(e_) name(v) maxlength(256) replace {cpu}",  # what the model was trained with
           "assert r(N_dim) == 384 & r(N_truncated) >= 1",
           "format e_* %24.17g", f'export delimited e_* using "{work}/emb_{device}.csv", replace datafmt', "drop e_*",
           f"tx classify, model(sst) generate(s_) {cpu}", "assert r(N_truncated) == 1", "format s_negative s_positive %24.17g",
           f'export delimited s_negative s_positive using "{work}/cls_{device}.csv", replace datafmt nolabel',
           "drop s_*"]
do += ["tx describe v", "assert r(N_dim) == 384", "tx dir",
       "tx sim, emb(v) to(2) generate(like2)", "assert abs(like2[2] - 1) < 1e-6", "format like2 %24.17g",
       f'export delimited like2 using "{work}/sim.csv", replace datafmt',
       "tx sim, emb(v) frame(near) top(3)", "frame near: assert _N == 3 * " + str(len(texts)),
       f'tx save "{work}/objects", replace', "tx drop _all", f'tx use "{work}/objects"', "tx sim, emb(v) to(2) generate(again)",
       "assert again == like2",
       'replace body = "changed" in 3', "capture noisily tx sim, emb(v) to(2) generate(x)", "assert _rc == 459",
       # unloading the plugin and leaving Stata must not crash
       "clear all", "set obs 1", "gen long id = 1", 'gen body = "once more"', "tx set body, id(id)",
       f'tx embed, model("{models}/minilm.gguf") name(w)', 'display "STATA FINISHED"', "exit, clear STATA"]
open(work + "/run.do", "w").write("\n".join(do) + "\n")
code = subprocess.run([stata, "-b", "do", "run.do"], cwd=work).returncode
log = open(work + "/run.log", errors="replace").read()
if "STATA FINISHED\n" not in log or code:
    print(log[-3000:])
    sys.exit(f"Stata failed, exit code {code}")

load = lambda f: np.loadtxt(f"{work}/{f}", delimiter=",", skiprows=1, ndmin=2)
for device in ("gpu", "cpu"):
    e, p = load(f"emb_{device}.csv"), load(f"cls_{device}.csv")
    cos = (e * want_e).sum(1) / np.linalg.norm(e, axis=1) / np.linalg.norm(want_e, axis=1)
    print(f"{device} embeddings: smallest cosine with sentence-transformers {cos.min():.6f}, "
          f"largest element difference {np.abs(e - want_e).max():.1e}")
    print(f"{device} classifier: largest probability difference {np.abs(p - want_p).max():.4f}, "
          f"labels that differ {(p.argmax(1) != want_p.argmax(1)).sum()} of {len(texts)}")
unit = want_e / np.linalg.norm(want_e, axis=1, keepdims=True)
print(f"similarity to document 2: largest difference {np.abs(load('sim.csv')[:, 0] - unit @ unit[1]).max():.1e}")
