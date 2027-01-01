# tx embed against sentence-transformers (same model: all-MiniLM-L6-v2, cached), and a small tx topics check.
#   HF_HUB_OFFLINE=1 python embed_check.py repo stata workdir minilm.gguf
import sys, subprocess, csv, random, numpy as np, sentence_transformers, transformers
from sentence_transformers import SentenceTransformer
from sklearn.metrics import adjusted_rand_score
repo, stata, work, gguf = sys.argv[1:5]
rng = random.Random(1)
themes = {"health": "doctor hospital patient nurse vaccine surgery clinic disease medicine treatment",
          "sport": "football match goal league coach player stadium season tournament referee",
          "economy": "inflation tax budget interest bank market wages unemployment trade investment",
          "climate": "emissions warming solar wind carbon flood drought forest energy pollution"}
texts, truth = [], []
for i in range(400):
    k = i % 4
    w = rng.sample(list(themes.values())[k].split(), 4)
    texts.append(f"The {w[0]} and the {w[1]} were discussed, because the {w[2]} affects the {w[3]}.")
    truth.append(k)
texts += ["The cat sat on the mat.", "I can't say I enjoyed it.", "cafe naive resume, quoted text", "a", "Unemployment rose to 7.5% in Q3."]
texts += [" ".join(rng.choice(" ".join(themes.values()).split()) for _ in range(n)) for n in (50, 120, 200)]
for i, t in enumerate(texts, 1):
    open(f"{work}/doc{i}", "w").write(t)
do = ["clear all", f'adopath ++ "{repo}/ado"', f'adopath ++ "{repo}/plugins/macos"', f"set obs {len(texts)}", "gen long id = _n",
      f'gen strL body = fileread("{work}/doc" + string(_n))', "tx set body, id(id)",
      f'tx embed, model("{gguf}") name(v) generate(e) cpu', "tx topics if id <= 400, emb(v) generate(topic)",
      "format e* %16.9g", "export delimited id topic e* using out.csv, replace nolabel", "exit, clear STATA"]
open(f"{work}/run.do", "w").write("\n".join(do) + "\n")
subprocess.run([stata, "-b", "do", "run.do"], cwd=work)
rows = list(csv.DictReader(open(f"{work}/out.csv")))
E = np.array([[float(r[f"e{k}"]) for k in range(1, 385)] for r in rows])
ref = SentenceTransformer("sentence-transformers/all-MiniLM-L6-v2", device="cpu").encode(texts, batch_size=1, normalize_embeddings=True)
En = E / np.linalg.norm(E, axis=1, keepdims=True)
cos = (En * ref).sum(1)
print(f"sentence-transformers {sentence_transformers.__version__}, transformers {transformers.__version__}; {len(texts)} texts")
print(f"norms of tx vectors {np.linalg.norm(E, axis=1).min():.6f}-{np.linalg.norm(E, axis=1).max():.6f}")
print(f"embed: cosine between tx and reference vector, lowest {cos.min():.8f}; largest element difference after scaling {np.abs(En - ref).max():.2e}")
t = [int(float(r["topic"])) if r["topic"] not in ("", ".") else -1 for r in rows[:400]]
print(f"topics on 4 themes of 100 (smoke test): {len(set(t) - {-1})} topics, {t.count(-1)} unassigned, adjusted Rand index {adjusted_rand_score(truth, t):.3f}")
