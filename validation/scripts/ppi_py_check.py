# tx ppi against ppi_py. Run in the work folder of infer_check.do, with ppi-python and scikit-learn < 1.8 installed.
import sys, numpy as np, pandas as pd
from ppi_py import ppi_ols_pointestimate, ppi_ols_ci, ppi_logistic_pointestimate, ppi_logistic_ci
tx = pd.read_csv("tx.csv"); worst_b = 0; worst_se = 0
for k in (1, 2, 3, 4):
    d = pd.read_csv(f"data{k}.csv"); lab = d.s == 1
    X = np.column_stack([d.x, np.ones(len(d))])
    for model, point, ci, yv, gv in (("regress", ppi_ols_pointestimate, ppi_ols_ci, "m", "hh"), ("logit", ppi_logistic_pointestimate, ppi_logistic_ci, "mz", "hz")):
        a = (X[lab], d[gv][lab].to_numpy(float), d[yv][lab].to_numpy(float), X[~lab], d[yv][~lab].to_numpy(float))
        kw = {} if model == "regress" else {"optimizer_options": {"ftol": 1e-15, "gtol": 1e-10, "maxiter": 100000}}
        b = point(*a, **kw); lo, hi = ci(*a, alpha=0.05, **kw); se = (hi - lo) / (2 * 1.959963984540054)
        t = tx[(tx.data == k) & (tx.method == "ppi") & (tx.model == model) & (tx.clustered == 0)]
        db = np.abs(t.b.to_numpy() - b).max(); dm = np.abs(t.b.to_numpy() - (lo+hi)/2).max(); ds = np.abs(t.se.to_numpy() / se - 1).max()
        print(f"data {k} {model:8s} coefficients differ by {db:.1e}, standard errors by {100*ds:.3f}%, interval centres by {dm:.1e}")
