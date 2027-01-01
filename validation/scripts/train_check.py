# tx train against scikit-learn (instead of the R packages of tests/reference/train_r.R). python train_check.py repo stata workdir
import sys, subprocess, csv, numpy as np, sklearn
from sklearn.naive_bayes import MultinomialNB, BernoulliNB
from sklearn.linear_model import LogisticRegression
from sklearn.svm import LinearSVC
from sklearn.tree import DecisionTreeClassifier
from sklearn.ensemble import RandomForestClassifier
repo, stata, work = sys.argv[1:4]
rng = np.random.default_rng(7)
n, V, K = 400, 150, 3
base = rng.exponential(size=V)
topic = np.array([np.where(np.isin(np.arange(V), rng.choice(V, 20, replace=False)), 3, 1) * base for _ in range(K)])
topic /= topic.sum(1, keepdims=True)
y = rng.choice(K, n, p=[.5, .3, .2]) + 1
words = [f"w{chr(97 + i // 26)}{chr(97 + i % 26)}" for i in range(V)]
docs = [" ".join(rng.choice(words, rng.poisson(25) + 5, p=topic[c - 1])) for c in y]
with open(f"{work}/data.csv", "w") as f:
    f.write("key,text,y,two,learn\n")
    for i in range(n):
        f.write(f"d{i+1},{docs[i]},{y[i]},{int(y[i]==1)},{int(i<300)}\n")
do = ["clear all", f'adopath ++ "{repo}/ado"', f'adopath ++ "{repo}/plugins/macos"',
      "import delimited using data.csv, clear varnames(1)", "tx set text, id(key)", "tx dtm if learn, name(a)", "tx dtm if !learn, name(b)"]
runs = {"nb": "y, method(nb)", "nbdoc": "y, method(nb) prior(docfreq) smooth(.5)", "nbber": "y, method(nb) bernoulli",
        "nbtf": "y, method(nb) weighting(tfidf)", "logit2": "two, method(logit) lambda(2)",
        "logit3": "y, method(logit) lambda(2) weighting(tfidf)", "svm2": "two, method(svm) cost(.05)",
        "svm3": "y, method(svm) cost(.05) weighting(prop) unit",
        "tree": "y, method(forest) trees(1) nobootstrap mtry(1000000) leaf(7)", "forest": "y, method(forest)"}
for r, spec in runs.items():
    v, o = spec.split(", ")
    do += [f"tx train {v} if learn, dtm(a) name({r}) {o}", f"tx predict g_{r} if !learn, model({r}) dtm(b) probability(p_{r}_)"]
do += ["format p_* %24.17g", "export delimited key g_* p_* using out.csv if !learn, replace datafmt", "exit, clear STATA"]
open(f"{work}/run.do", "w").write("\n".join(do) + "\n")
subprocess.run([stata, "-b", "do", "run.do"], cwd=work)
rows = list(csv.DictReader(open(f"{work}/out.csv")))
col = lambda name: np.array([float(r[name]) for r in rows])
P = lambda name, k: np.column_stack([col(f"p_{name}_{j}") for j in range(1, k + 1)])
toks = [d.split() for d in docs]
voc = sorted({w for t in toks[:300] for w in t})
X = np.array([[t.count(w) for w in voc] for t in toks], float)
a, b, ya, yb = X[:300], X[300:], y[:300], y[300:]
idf = np.log10(300 / (a > 0).sum(0))
print(f"scikit-learn {sklearn.__version__}; 300 training and 100 new documents, {len(voc)} words")
def report(name, ref, cls, got):
    g = col(f"g_{name}")
    print(f"{name:8s} largest difference {np.abs(got - ref).max():.2e}; class differs in {int((g != cls).sum())} of 100")
for name, m, xa, xb in [("nb", MultinomialNB(alpha=1, fit_prior=False), a, b), ("nbdoc", MultinomialNB(alpha=.5), a, b),
                        ("nbber", BernoulliNB(alpha=1, fit_prior=False), a, b), ("nbtf", MultinomialNB(alpha=1, fit_prior=False), a * idf, b * idf)]:
    m.fit(xa, ya)
    report(name, m.predict_proba(xb), m.predict(xb), P(name, 3))
m = LogisticRegression(C=.5, tol=1e-12, max_iter=100000).fit(a, ya == 1)
report("logit2", m.predict_proba(b)[:, 1], None, col("p_logit2_1")) if False else print(f"logit2   largest difference {np.abs(col('p_logit2_2') - m.predict_proba(b)[:, 1]).max():.2e}")
m = LogisticRegression(C=.5, tol=1e-12, max_iter=100000).fit(a * idf, ya)
report("logit3", m.predict_proba(b * idf), m.predict(b * idf), P("logit3", 3))
m = LinearSVC(C=.05, tol=1e-10, max_iter=10**6, dual=False).fit(a, ya != 1)
d = m.decision_function(b)
g = [np.abs(col(c) - s * d).max() for c in ("p_svm2_1", "p_svm2_2") if f"{c}" in rows[0] for s in (1, -1)]
print(f"svm2     decision value, largest difference {min(g):.2e}")
unit = lambda m: (m / m.sum(1, keepdims=True)) / np.linalg.norm(m / m.sum(1, keepdims=True), axis=1, keepdims=True)
m = LinearSVC(C=.05, tol=1e-10, max_iter=10**6, dual=False).fit(unit(a), ya)
report("svm3", m.decision_function(unit(b)), m.predict(unit(b)), P("svm3", 3))
same = [(DecisionTreeClassifier(min_samples_leaf=7, random_state=s).fit(a, ya).predict(b) == col("g_tree")).sum() for s in range(5)]
print(f"tree     same class as sklearn (ties broken at random, 5 seeds) for {min(same)}-{max(same)} of 100; right: tx {np.mean(col('g_tree') == yb):.2f}")
acc = [(RandomForestClassifier(500, random_state=s).fit(a, ya).predict(b) == yb).mean() for s in range(5)]
print(f"forest   share right: tx {np.mean(col('g_forest') == yb):.2f}; sklearn {min(acc):.2f}-{max(acc):.2f} over five seeds")
