# Spike: corrected linear regression with a machine-coded outcome

Throwaway code. Run 2026-12-26, Apple M5 Pro, StataNow 19.5.

All documents have a machine label and covariates; a random subset also has a hand-coded label.

## Agreement with the reference (4,000 documents, 314 hand-coded)
| Method | Reference | Largest relative difference, coefficients and standard errors |
|---|---|---|
| hand-coded subset only | statsmodels, HC0 | 4e-15 |
| machine labels only | statsmodels, HC0 | 3e-15 |
| PPI | `ppi_py` 0.2.3 | 7e-15 |
| PPI++ (tuned) | `ppi_py` 0.2.3 | 1e-14 |
| design-based pseudo-outcome | Stata `regress`, robust, rescaled to HC0 | 8e-16 |

`ppi_py` chooses the tuning weight slightly differently for its point estimate and its interval. We follow the
interval, so estimate and standard error belong together.

## Coverage of 95% intervals (5,000 documents, about 300 hand-coded, 2,000 replications)
The machine labels are wrong in a way that depends on the regressor x1. Figures are for its coefficient.

| Method | Continuous: mean (truth 1) | coverage | width | Binary: mean (truth 0.191) | coverage | width |
|---|---|---|---|---|---|---|
| hand-coded only | 0.998 | 0.936 | about 0.2 | 0.191 | 0.945 | 0.090 |
| machine only | 1.100 | 0.000 | 0.052 | 0.109 | 0.000 | 0.026 |
| PPI | 1.000 | 0.953 | 0.138 | 0.191 | 0.945 | 0.109 |
| PPI++ | 1.000 | 0.950 | 0.132 | 0.191 | 0.939 | 0.080 |
| design-based | 1.000 | 0.949 | 0.137 | 0.191 | 0.947 | 0.106 |

Untuned PPI was *wider* than using the hand-coded documents alone in the binary case. PPI++ should be the default.

## Not covered
Logistic and other models; machine-coded regressors; the cross-fitted design-based estimator and comparison with the R
package `dsl`; unequal sampling probabilities; clustering; weights.
