# Reference results for tx ppi, tx dsl and tx validate, and the comparison.
#   python correction.py <repo> <stata binary> <empty work folder>
# Needs numpy, ppi-python (MIT), scikit-learn.
import os, subprocess, sys
import numpy as np
from ppi_py import ppi_logistic_ci, ppi_ols_ci
from sklearn.metrics import accuracy_score, cohen_kappa_score, precision_recall_fscore_support

repo, stata, work = sys.argv[1], sys.argv[2], sys.argv[3]
rng = np.random.default_rng(11)
N = 3000
x1 = rng.normal(size=N)
x2 = (rng.random(N) < 0.4).astype(float)
y = 0.5 + x1 - 0.5 * x2 + rng.normal(size=N)
yhat = 0.8 * y + 0.3 * x1 + 0.5 * rng.normal(size=N)
z = (rng.random(N) < 1 / (1 + np.exp(-(0.2 + x1 - 0.6 * x2)))).astype(float)
zhat = np.where(rng.random(N) < 0.1 + 0.2 * (x1 > 0), 1 - z, z)
lab = rng.random(N) < 0.12
prob = np.where(x2 == 1, 0.2, 0.08)  # unequal probabilities for the design-based estimator
lab_d = rng.random(N) < prob
cats = np.array(["neg", "neu", "pos"])
hand = cats[rng.integers(0, 3, N)]
machine = np.where(rng.random(N) < 0.7, hand, cats[rng.integers(0, 3, N)])

with open(work + "/data.csv", "w") as f:
    f.write("x1,x2,yhat,zhat,y,z,yd,zd,sel,seld,pr,hand,machine\n")
    for i in range(N):
        cell = lambda v, on: repr(float(v)) if on else ""
        f.write(",".join([repr(float(x1[i])), repr(float(x2[i])), repr(float(yhat[i])), repr(float(zhat[i])),
                          cell(y[i], lab[i]), cell(z[i], lab[i]), cell(y[i], lab_d[i]), cell(z[i], lab_d[i]),
                          str(int(lab[i])), str(int(lab_d[i])), repr(float(prob[i])), hand[i], machine[i]]) + "\n")

X = np.column_stack([x1, x2, np.ones(N)])
ref = {}
def ppi(name, fun, yy, yh, lam):
    lo, hi = fun(X[lab], yy[lab], yh[lab], X[~lab], yh[~lab], alpha=0.05, lam=lam)
    ref[name] = ((lo + hi) / 2, (hi - lo) / (2 * 1.959963984540054))
ppi("ppi_reg", ppi_ols_ci, y, yhat, 1)
ppi("ppipp_reg", ppi_ols_ci, y, yhat, None)
ppi("ppi_logit", ppi_logistic_ci, z, zhat, 1)
ppi("ppipp_logit", ppi_logistic_ci, z, zhat, None)

def design(yy, yh, logit):
    pseudo = yh + lab_d / prob * (np.where(lab_d, yy, 0) - yh)
    b = np.zeros(3)
    for _ in range(100):
        mu = 1 / (1 + np.exp(-X @ b)) if logit else X @ b
        H = X.T @ (X * (mu * (1 - mu) if logit else np.ones(N))[:, None])
        step = np.linalg.solve(H, X.T @ (pseudo - mu))
        b += step
        if np.abs(step).max() < 1e-12:
            break
    mu = 1 / (1 + np.exp(-X @ b)) if logit else X @ b
    H = X.T @ (X * (mu * (1 - mu) if logit else np.ones(N))[:, None])
    B = np.linalg.inv(H)
    V = B @ (X.T @ (X * ((pseudo - mu) ** 2)[:, None])) @ B
    return b, np.sqrt(np.diag(V))
ref["dsl_reg"] = design(y, yhat, False)
ref["dsl_logit"] = design(z, zhat, True)

do = ["clear all", "set more off", f'adopath ++ "{repo}/ado"', f'adopath ++ "{repo}/plugins/macos"',
      f'import delimited using "{work}/data.csv", asdouble clear',
      f'file open h using "{work}/stata.csv", write replace']
runs = [("ppi_reg", "tx ppi regress yhat x1 x2, gold(y) lambda(1)"), ("ppipp_reg", "tx ppi regress yhat x1 x2, gold(y)"),
        ("ppi_logit", "tx ppi logit zhat x1 x2, gold(z) lambda(1)"), ("ppipp_logit", "tx ppi logit zhat x1 x2, gold(z)"),
        ("dsl_reg", "tx dsl regress yhat x1 x2, gold(yd) sample(seld) probability(pr)"),
        ("dsl_logit", "tx dsl logit zhat x1 x2, gold(zd) sample(seld) probability(pr)")]
for name, cmd in runs:
    do.append(cmd)
    for j, term in enumerate(["x1", "x2", "_cons"]):
        do.append(f'file write h "{name},{j}," %21.16e (_b[{term}]) "," %21.16e (_se[{term}]) _n')
do += ["tx validate machine hand"]
do += [f'file write h "validate,{j},0," %21.16e (r({s})) _n' for j, s in enumerate(["agreement", "kappa", "macro_f1", "alpha"])]
do += ["file close h", "exit, clear STATA"]
open(work + "/run.do", "w").write("\n".join(do) + "\n")
subprocess.run([stata, "-b", "do", "run.do"], cwd=work, check=False)

got = {}
for line in open(work + "/stata.csv"):
    name, j, b, s = line.strip().split(",")
    got[name, int(j)] = (float(b), float(s))
for name, (b, se) in ref.items():
    db = max(abs(got[name, j][0] - b[j]) / max(1, abs(b[j])) for j in range(3))
    ds = max(abs(got[name, j][1] - se[j]) / se[j] for j in range(3))
    print(f"{name:12s} coefficients {db:.1e}  standard errors {ds:.1e}")
# Krippendorff's alpha from the coincidence matrix
pairs = np.zeros((3, 3))
for a, b in zip(hand, machine):
    i, k = list(cats).index(a), list(cats).index(b)
    pairs[i, k] += 1
    pairs[k, i] += 1
m = pairs.sum(0)
alpha = 1 - (pairs.sum() - np.trace(pairs)) / ((m.sum() ** 2 - (m ** 2).sum()) / (m.sum() - 1))
val = [accuracy_score(hand, machine), cohen_kappa_score(hand, machine),
       precision_recall_fscore_support(hand, machine, average="macro")[2], alpha]
print("validate     largest difference", f"{max(abs(got['validate', j][1] - v) for j, v in enumerate(val)):.1e}")
