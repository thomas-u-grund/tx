# scikit-learn's variational LDA on the same counts as models_check.R, scored the same way. python lda_sklearn.py workdir
import sys, itertools, numpy as np, sklearn
from sklearn.decomposition import LatentDirichletAllocation as LDA
from sklearn.linear_model import RidgeCV
w = sys.argv[1]
read = lambda f: np.genfromtxt(f"{w}/{f}", delimiter=",", skip_header=1, missing_values="NA")
X, theta, beta, yp = read("counts.csv"), read("theta.csv"), read("beta.csv"), read("y.csv")
def score(est, rows):
    best = max(itertools.permutations(range(4)), key=lambda o: np.mean([np.corrcoef(est[:, o[k]], theta[rows, k])[0, 1] for k in range(4)]))
    return np.mean([np.corrcoef(est[:, best[k]], theta[rows, k])[0, 1] for k in range(4)]), np.abs(est[:, list(best)] - theta[rows]).mean()
res = []
for seed in range(5):
    m = LDA(4, doc_topic_prior=.2, max_iter=200, random_state=seed).fit(X[:400])
    res.append(score(m.transform(X[:400]), slice(0, 400)) + score(m.transform(X[400:]), slice(400, 500)))
r = np.array(res)
print(f"sklearn {sklearn.__version__} LDA, 5 starts: 400 docs correlation {r[:,0].min():.3f}-{r[:,0].max():.3f} mae {r[:,1].min():.3f}-{r[:,1].max():.3f}; 100 new {r[:,2].min():.3f}-{r[:,2].max():.3f} mae {r[:,3].min():.3f}-{r[:,3].max():.3f}")
y, pred = yp[:, 0], yp[:, 1]
base = RidgeCV(alphas=np.logspace(-3, 3, 25)).fit(X[:400] / X[:400].sum(1, keepdims=True), y[:400]).predict(X[400:] / X[400:].sum(1, keepdims=True))
print(f"supervised lda, 100 held-out documents, correlation with y: tx {np.corrcoef(pred[400:], y[400:])[0,1]:.3f}; ridge on word shares {np.corrcoef(base, y[400:])[0,1]:.3f}")
