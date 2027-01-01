# tx topics against BERTopic, umap-learn and the hdbscan package, on six of the 20 Newsgroups.
#   python topics_bertopic.py <repo> <stata> <empty work folder> <folder with minilm.gguf>
# Needs bertopic, umap-learn, hdbscan, scikit-learn; the engine must be built in <repo>/build. BERTopic gets the
# embeddings tx made, so only the methods differ.
import csv, os, shutil, subprocess, sys, warnings

import numpy as np
from sklearn.datasets import fetch_20newsgroups
from sklearn.metrics import adjusted_rand_score as ari, normalized_mutual_info_score as nmi

warnings.filterwarnings("ignore")
repo, stata, work, models = sys.argv[1:5]
cats = ["rec.sport.hockey", "sci.space", "talk.politics.guns", "comp.graphics", "sci.med", "rec.autos"]
news = fetch_20newsgroups(subset="all", categories=cats, remove=("headers", "footers", "quotes"), data_home=work + "/data")
docs, truth = [], []
for text, t in zip(news.data, news.target):
    text = " ".join(text.split())
    if len(text.split()) >= 20:
        docs.append(text[:4000])
        truth.append(t)
truth = np.array(truth)
with open(work + "/news.csv", "w", newline="", encoding="utf-8") as f:
    w = csv.writer(f)
    w.writerow(["id", "body"])
    w.writerows(enumerate(docs, 1))
shutil.copy(models + "/minilm.gguf", work)

open(work + "/run.do", "w").write(f'''clear all
set more off
adopath ++ "{repo}/ado"
adopath ++ "{repo}/plugins/macos"
import delimited using news.csv, clear varnames(1) encoding(utf-8) bindquotes(strict) maxquotedrows(unlimited)
tx set body, id(id)
tx embed, model(minilm.gguf) name(v) maxlength(256) generate(e)
set rmsg on
tx topics, emb(v) generate(once)
tx topics, emb(v) generate(found) stability(5) frame(words)
tx topics, emb(v) generate(six) k(6) stability(5)
set rmsg off
forvalues s = 2/5 {{
    quietly tx topics, emb(v) generate(found`s') seed(`s')
}}
sort id
format e* %16.0g
export delimited id found* six e* using out.csv, replace nolabel
frame words: export delimited using words.csv, replace
display "STATA FINISHED"
exit, clear STATA
''')
subprocess.run([stata, "-b", "do", "run.do"], cwd=work)
log = open(work + "/run.log", errors="replace").read()
if "\nSTATA FINISHED" not in log:
    sys.exit(log[-3000:])
for line in log[log.index("tx topics, emb(v) generate(once)"):].splitlines():
    if line.startswith(("r; t=", "documents:", "stability", ". tx topics")):
        print(line)

with open(work + "/out.csv", encoding="utf-8") as f:
    rows = list(csv.DictReader(f))
E = np.array([[float(r[f"e{k}"]) for k in range(1, 385)] for r in rows], dtype=np.float32)
label = lambda name: np.array([int(float(r[name])) if r[name] not in ("", ".") else -1 for r in rows])
ours = [label("found")] + [label(f"found{s}") for s in range(2, 6)]
six = label("six")

from bertopic import BERTopic
from sklearn.cluster import KMeans
from sklearn.feature_extraction.text import CountVectorizer
from umap import UMAP
import hdbscan


def reference(seed):
    reducer = UMAP(n_neighbors=15, n_components=5, min_dist=0.0, metric="cosine", random_state=seed)
    model = BERTopic(umap_model=reducer, vectorizer_model=CountVectorizer(stop_words="english"), calculate_probabilities=False)
    topics, _ = model.fit_transform(docs, E)
    return np.array(topics)


import time

reference(0)  # compile once, so the timing below is of the work alone
start = time.time()
theirs = [reference(1)]
print(f"BERTopic, one run on given embeddings: {time.time() - start:.1f} seconds")
theirs += [reference(s) for s in range(2, 6)]


def describe(name, runs):
    k = [len(set(r[r >= 0])) for r in runs]
    none = [float(np.mean(r < 0)) for r in runs]
    in_topic = [ari(truth[r >= 0], r[r >= 0]) for r in runs]
    everything = [ari(truth, r) for r in runs]
    within = np.mean([ari(a, b) for i, a in enumerate(runs) for b in runs[i + 1:]])
    print(f"{name:10s} topics {min(k)}-{max(k)}  in no topic {np.mean(none):.2f}  agreement with the newsgroups: "
          f"all documents {np.mean(everything):.3f}, documents in a topic {np.mean(in_topic):.3f}  between seeds {within:.3f}\n"
          f"{'':10s} by seed, all documents: {[round(float(a), 3) for a in everything]}")


print(f"{len(docs)} documents, {len(cats)} newsgroups; five seeds")
describe("tx", ours)
describe("BERTopic", theirs)
print(f"tx against BERTopic, same documents: adjusted Rand {np.mean([ari(a, b) for a in ours for b in theirs]):.3f}")
km = KMeans(6, n_init=10, random_state=1).fit_predict(E)
print(f"k(6): adjusted Rand with newsgroups  tx {ari(truth, six):.3f}  scikit-learn KMeans {ari(truth, km):.3f}"
      f"  between them {ari(six, km):.3f}")

# single steps
tool = work + "/topics_tool"
subprocess.run(["c++", "-O3", "-std=c++17", "-I", repo + "/engine/include", repo + "/tests/reference/topics_tool.cpp",
                repo + "/build/libtx_engine.a", repo + "/build/libtx_third_party.a", "-o", tool], check=True)


def step(which, x, dtype):
    x.astype(np.float32).tofile(work + "/in.bin")
    subprocess.run([tool, which, str(x.shape[0]), str(x.shape[1]), work + "/in.bin", work + "/out.bin"], check=True)
    return np.fromfile(work + "/out.bin", dtype=dtype)


reduced = UMAP(n_neighbors=15, n_components=5, min_dist=0.0, metric="cosine", random_state=1).fit_transform(E)
mine = step("hdbscan", reduced, np.int32)
lib = hdbscan.HDBSCAN(min_cluster_size=10, algorithm="generic", approx_min_span_tree=False).fit_predict(reduced.astype(np.float32).astype(np.float64))
from sklearn.cluster import HDBSCAN
skl = HDBSCAN(min_cluster_size=10).fit_predict(reduced)
print(f"HDBSCAN on the same reduced points: adjusted Rand with the hdbscan package {ari(mine, lib):.4f}, "
      f"with scikit-learn {ari(mine, skl):.4f}; points in no cluster: tx {np.sum(mine < 0)}, package {np.sum(lib < 0)}, "
      f"scikit-learn {np.sum(skl < 0)}")


def kept(y):
    from sklearn.neighbors import NearestNeighbors
    a = NearestNeighbors(n_neighbors=16, metric="cosine").fit(E).kneighbors(E)[1][:, 1:]
    b = NearestNeighbors(n_neighbors=16).fit(y).kneighbors(y)[1][:, 1:]
    return np.mean([len(set(p) & set(q)) / 15 for p, q in zip(a, b)])


y = step("umap", E, np.float32).reshape(len(docs), 5)
print(f"UMAP: share of each point's 15 nearest neighbours kept after reducing: tx {kept(y):.3f}, umap-learn {kept(reduced):.3f}")

# keywords: BERTopic's weighting on the word counts of the same grouping
from bertopic.vectorizers import ClassTfidfTransformer
import scipy.sparse as sp

with open(work + "/words.csv", encoding="utf-8") as f:
    words = list(csv.DictReader(f))
open(work + "/dtm.do", "w").write(f'''clear all
adopath ++ "{repo}/ado"
adopath ++ "{repo}/plugins/macos"
import delimited using news.csv, clear varnames(1) encoding(utf-8) bindquotes(strict) maxquotedrows(unlimited)
tx set body, id(id)
tx dtm, name(m) stopwords(english) numbers(drop)
tx export, dtm(m) frame(cells)
frame cells: export delimited using cells.csv, replace
exit, clear STATA
''')
subprocess.run([stata, "-b", "do", "dtm.do"], cwd=work)
vocab, groups = {}, sorted(set(ours[0]))
counts = {}
with open(work + "/cells.csv", encoding="utf-8") as f:
    for r in csv.DictReader(f):
        j = vocab.setdefault(r["term"], len(vocab))
        g = groups.index(ours[0][int(r["docid"]) - 1])
        counts[g, j] = counts.get((g, j), 0) + int(r["count"])
X = sp.csr_matrix((list(counts.values()), tuple(zip(*counts))), shape=(len(groups), len(vocab)), dtype=float)
W = ClassTfidfTransformer().fit_transform(X).toarray()
terms = list(vocab)
worst, total = 0.0, 0
for r in words:
    g = groups.index(int(float(r["topic"])))
    worst = max(worst, abs(W[g, vocab[r["term"]]] - float(r["score"])))
    total += 1
top_same = sum(set(np.array(terms)[np.argsort(-W[groups.index(t)])[:10]]) ==
               {r["term"] for r in words if int(float(r["topic"])) == t} for t in groups if t >= 0)
# a differing word is only a tie if its score equals BERTopic's tenth best
untied = sum(W[groups.index(t), vocab[r["term"]]] < np.sort(W[groups.index(t)])[-10] - 1e-9
             for t in groups if t >= 0 for r in words if int(float(r["topic"])) == t)
print(f"keywords of tx that score below BERTopic's tenth word: {untied}")
print(f"keywords: {total} scores, largest difference from BERTopic's c-TF-IDF {worst:.1e}; "
      f"topics with the same ten words {top_same} of {sum(g >= 0 for g in groups)}")
