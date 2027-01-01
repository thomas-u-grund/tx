// The structural topic model part is a C++ port of the R package stm 1.3.10,
// Copyright (c) 2017 Margaret Roberts, Brandon Stewart and Dustin Tingley, MIT licence (ado/tx_thirdparty.txt).
// The line search follows Nash (1990), Compact Numerical Methods, algorithm 21.
#include "tx/topicmodel.hpp"

#include <algorithm>
#include <cmath>
#include <limits>
#include <memory>
#include <numeric>
#include <random>
#include <stdexcept>
#include <thread>

namespace tx {
namespace stm {
namespace {

constexpr double kPi = 3.14159265358979323846;
constexpr std::size_t kParts = 16;  // sums are made in this many parts, whatever the number of threads

template <class F>
void parts(std::size_t n, unsigned threads, const F& work) {  // work(part, from, to)
    const std::size_t used = std::max<std::size_t>(1, std::min<std::size_t>(threads, kParts));
    auto run = [&](std::size_t t) {
        for (std::size_t p = t; p < kParts; p += used) work(p, n * p / kParts, n * (p + 1) / kParts);
    };
    std::vector<std::thread> pool;
    for (std::size_t t = 1; t < used; ++t) pool.emplace_back(run, t);
    run(0);
    for (auto& t : pool) t.join();
}

void check(const Cancel& cancel) {
    if (cancel && cancel()) throw Stopped{};
}

// Upper triangular u with u'u = a. False if a is not positive definite.
bool cholesky(const std::vector<double>& a, std::size_t n, std::vector<double>& u) {
    u.assign(n * n, 0);
    for (std::size_t i = 0; i < n; ++i)
        for (std::size_t j = i; j < n; ++j) {
            double s = a[i * n + j];
            for (std::size_t k = 0; k < i; ++k) s -= u[k * n + i] * u[k * n + j];
            if (i == j) {
                if (!(s > 0)) return false;
                u[i * n + i] = std::sqrt(s);
            } else
                u[i * n + j] = s / u[i * n + i];
        }
    return true;
}

// inverse of u'u
std::vector<double> inverse_from(const std::vector<double>& u, std::size_t n) {
    std::vector<double> w(n * n, 0), out(n * n, 0);  // w: inverse of u
    for (std::size_t j = 0; j < n; ++j) {
        w[j * n + j] = 1 / u[j * n + j];
        for (std::size_t i = j; i-- > 0;) {
            double s = 0;
            for (std::size_t k = i + 1; k <= j; ++k) s += u[i * n + k] * w[k * n + j];
            w[i * n + j] = -s / u[i * n + i];
        }
    }
    for (std::size_t i = 0; i < n; ++i)
        for (std::size_t j = i; j < n; ++j) {
            double s = 0;
            for (std::size_t k = j; k < n; ++k) s += w[i * n + k] * w[j * n + k];
            out[i * n + j] = out[j * n + i] = s;
        }
    return out;
}

// The a on the simplex (a >= 0, sum 1) that minimises a'Ha/2 - y'a, for positive definite H, by a primal active
// set method: exact, in finitely many steps.
std::vector<double> simplex_fit(const std::vector<double>& H, const std::vector<double>& y) {
    const std::size_t k = y.size();
    std::size_t start = 0;
    for (std::size_t j = 1; j < k; ++j)
        if (.5 * H[j * k + j] - y[j] < .5 * H[start * k + start] - y[start]) start = j;
    std::vector<double> a(k, 0);
    a[start] = 1;
    std::vector<std::size_t> free{start};
    std::vector<double> A, u, one, rhs;
    double scale = 0;
    for (std::size_t j = 0; j < k; ++j) scale = std::max(scale, H[j * k + j]);
    for (std::size_t step = 0; step < 20 * k + 100; ++step) {
        // the best point with the sum fixed, over the free coordinates
        const std::size_t n = free.size();
        A.resize(n * n);
        for (std::size_t i = 0; i < n; ++i)
            for (std::size_t j = 0; j < n; ++j) A[i * n + j] = H[free[i] * k + free[j]];
        if (!cholesky(A, n, u)) throw std::runtime_error("two topics of the starting model coincide; try fewer topics");
        const std::vector<double> inv = inverse_from(u, n);
        one.assign(n, 0);
        rhs.assign(n, 0);
        double s1 = 0, s2 = 0;
        for (std::size_t i = 0; i < n; ++i) {
            for (std::size_t j = 0; j < n; ++j) one[i] += inv[i * n + j], rhs[i] += inv[i * n + j] * y[free[j]];
            s1 += one[i];
            s2 += rhs[i];
        }
        const double shift = (s2 - 1) / s1;
        double reach = 1;
        std::size_t blocked = n;
        for (std::size_t i = 0; i < n; ++i) {
            const double target = rhs[i] - shift * one[i];
            if (target < 0 && a[free[i]] / (a[free[i]] - target) < reach) {
                reach = a[free[i]] / (a[free[i]] - target);
                blocked = i;
            }
        }
        for (std::size_t i = 0; i < n; ++i) a[free[i]] += reach * (rhs[i] - shift * one[i] - a[free[i]]);
        if (blocked < n) {
            a[free[blocked]] = 0;
            free.erase(free.begin() + blocked);
            continue;
        }
        // optimal over the free coordinates: is there another that should become free?
        std::size_t enter = k;
        double lowest = -1e-12 * scale;
        for (std::size_t j = 0; j < k; ++j) {
            if (std::find(free.begin(), free.end(), j) != free.end()) continue;
            double g = -y[j] + shift;
            for (std::size_t i : free) g += H[j * k + i] * a[i];
            if (g < lowest) lowest = g, enter = j;
        }
        if (enter == k) break;
        free.push_back(enter);
    }
    return a;
}

// ---- one document -----------------------------------------------------------------------------------------------

struct Document {
    std::size_t k, nw;                 // topics, different words
    const double *count, *mu, *siginv;  // nw, k-1, (k-1)^2
    std::vector<double> beta;          // k x nw
    std::vector<double> expeta, mass, diff;
    double total = 0;

    void shares(const double* eta) {  // fills expeta and the weight of each word, sum_k expeta_k beta_kw
        expeta.assign(k, 1);
        for (std::size_t j = 0; j + 1 < k; ++j) expeta[j] = std::exp(eta[j]);
        mass.assign(nw, 0);
        for (std::size_t j = 0; j < k; ++j) {
            const double e = expeta[j], *row = &beta[j * nw];
            for (std::size_t w = 0; w < nw; ++w) mass[w] += e * row[w];
        }
    }
    double value(const double* eta) {
        shares(eta);
        double fit = 0, sum = 0, prior = 0;
        for (std::size_t w = 0; w < nw; ++w) fit += std::log(mass[w]) * count[w];
        for (double e : expeta) sum += e;
        const std::size_t n = k - 1;
        for (std::size_t i = 0; i < n; ++i) {
            double s = 0;
            for (std::size_t j = 0; j < n; ++j) s += siginv[i * n + j] * (eta[j] - mu[j]);
            prior += (eta[i] - mu[i]) * s;
        }
        return .5 * prior - (fit - total * std::log(sum));
    }
    void gradient(const double* eta, double* g) {
        shares(eta);
        const std::size_t n = k - 1;
        double sum = 0;
        for (double e : expeta) sum += e;
        diff.resize(nw);
        for (std::size_t w = 0; w < nw; ++w) diff[w] = count[w] / mass[w];
        for (std::size_t i = 0; i < n; ++i) {
            const double* row = &beta[i * nw];
            double fit = 0, prior = 0;
            for (std::size_t w = 0; w < nw; ++w) fit += row[w] * diff[w];
            for (std::size_t j = 0; j < n; ++j) prior += siginv[i * n + j] * (eta[j] - mu[j]);
            g[i] = prior - (fit * expeta[i] - total / sum * expeta[i]);
        }
    }
};

// Minimises the document's objective, with the settings of R's optim(method = "BFGS").
void minimise(Document& d, std::vector<double>& b) {
    const std::size_t n = b.size();
    const double acctol = 1e-4, stepredn = .2, reltest = 10, reltol = std::sqrt(std::numeric_limits<double>::epsilon());
    std::vector<double> g(n), t(n), x(n), c(n), h(n * n);
    double f = d.value(b.data());
    if (!std::isfinite(f)) return;
    double fmin = f;
    d.gradient(b.data(), g.data());
    std::size_t grads = 1, iterations = 1, last = 1, count = 0;
    do {
        if (last == grads) {
            h.assign(n * n, 0);
            for (std::size_t i = 0; i < n; ++i) h[i * n + i] = 1;
        }
        x = b;
        c = g;
        double slope = 0;
        for (std::size_t i = 0; i < n; ++i) {
            double s = 0;
            for (std::size_t j = 0; j < n; ++j) s -= h[i * n + j] * g[j];
            t[i] = s;
            slope += s * g[i];
        }
        if (slope < 0) {
            double step = 1;
            bool accept = false;
            do {
                count = 0;
                for (std::size_t i = 0; i < n; ++i) {
                    b[i] = x[i] + step * t[i];
                    if (reltest + x[i] == reltest + b[i]) ++count;
                }
                if (count < n) {
                    f = d.value(b.data());
                    accept = std::isfinite(f) && f <= fmin + slope * step * acctol;
                    if (!accept) step *= stepredn;
                }
            } while (!(count == n || accept));
            if (!(std::fabs(f - fmin) > reltol * (std::fabs(fmin) + reltol))) {
                count = n;
                fmin = f;
            }
            if (count < n) {
                fmin = f;
                d.gradient(b.data(), g.data());
                ++grads;
                ++iterations;
                double d1 = 0;
                for (std::size_t i = 0; i < n; ++i) {
                    t[i] *= step;
                    c[i] = g[i] - c[i];
                    d1 += t[i] * c[i];
                }
                if (d1 > 0) {
                    double d2 = 0;
                    for (std::size_t i = 0; i < n; ++i) {
                        double s = 0;
                        for (std::size_t j = 0; j < n; ++j) s += h[i * n + j] * c[j];
                        x[i] = s;
                        d2 += s * c[i];
                    }
                    d2 = 1 + d2 / d1;
                    for (std::size_t i = 0; i < n; ++i)
                        for (std::size_t j = 0; j < n; ++j)
                            h[i * n + j] += (d2 * t[i] * t[j] - x[i] * t[j] - t[i] * x[j]) / d1;
                } else
                    last = grads;
            } else if (last < grads) {
                count = 0;
                last = grads;
            }
        } else {
            count = 0;
            if (last == grads)
                count = n;
            else
                last = grads;
        }
        if (iterations >= 500) break;
        if (grads - last > 2 * n) last = grads;
    } while (count != n || last != grads);
}

// The Laplace approximation at eta: expected word counts by topic (into phi, k x nw), covariance (nu) and bound.
double laplace(Document& d, const std::vector<double>& eta, double half_logdet_sigma, std::vector<double>& phi,
               std::vector<double>& nu) {
    const std::size_t k = d.k, n = k - 1, nw = d.nw;
    d.shares(eta.data());
    double sum = 0;
    for (double e : d.expeta) sum += e;
    std::vector<double> theta(k);
    for (std::size_t j = 0; j < k; ++j) theta[j] = d.expeta[j] / sum;
    phi.assign(k * nw, 0);
    for (std::size_t j = 0; j < k; ++j)
        for (std::size_t w = 0; w < nw; ++w)
            phi[j * nw + w] = d.expeta[j] * d.beta[j * nw + w] * (std::sqrt(d.count[w]) / d.mass[w]);
    std::vector<double> hess(n * n);
    for (std::size_t i = 0; i < n; ++i)
        for (std::size_t j = i; j < n; ++j) {
            double s = 0;
            for (std::size_t w = 0; w < nw; ++w) s += phi[i * nw + w] * phi[j * nw + w];
            hess[i * n + j] = hess[j * n + i] = s - d.total * theta[i] * theta[j];
        }
    for (std::size_t j = 0; j < k; ++j)
        for (std::size_t w = 0; w < nw; ++w) phi[j * nw + w] *= std::sqrt(d.count[w]);
    for (std::size_t i = 0; i < n; ++i) {
        double s = 0;
        for (std::size_t w = 0; w < nw; ++w) s += phi[i * nw + w];
        hess[i * n + i] -= s - d.total * theta[i];
    }
    for (std::size_t i = 0; i < n * n; ++i) hess[i] += d.siginv[i];
    std::vector<double> u;
    if (!cholesky(hess, n, u)) {  // not yet at the optimum: make the matrix diagonally dominant
        for (std::size_t i = 0; i < n; ++i) {
            double others = 0;
            for (std::size_t j = 0; j < n; ++j)
                if (j != i) others += std::fabs(hess[i * n + j]);
            if (hess[i * n + i] < others) hess[i * n + i] = others;
        }
        if (!cholesky(hess, n, u)) throw std::runtime_error("the model became numerically unstable; try fewer topics");
    }
    double det = 0;
    for (std::size_t i = 0; i < n; ++i) det -= std::log(u[i * n + i]);
    nu = inverse_from(u, n);
    double fit = 0, prior = 0;
    for (std::size_t w = 0; w < nw; ++w) fit += std::log(d.mass[w] / sum) * d.count[w];
    for (std::size_t i = 0; i < n; ++i) {
        double s = 0;
        for (std::size_t j = 0; j < n; ++j) s += d.siginv[i * n + j] * (eta[j] - d.mu[j]);
        prior += (eta[i] - d.mu[i]) * s;
    }
    return fit + det - .5 * prior - half_logdet_sigma;
}

// Columns of beta for the words of document d.
void columns(const Corpus& c, const std::vector<double>& beta, std::size_t k, std::size_t d, std::vector<double>& out) {
    const std::uint64_t from = c.first[d], nw = c.first[d + 1] - from;
    out.resize(k * nw);
    for (std::size_t j = 0; j < k; ++j)
        for (std::size_t w = 0; w < nw; ++w) out[j * nw + w] = beta[j * c.terms + c.term[from + w]];
}

void normalise_rows(std::vector<double>& m, std::size_t rows, std::size_t cols) {
    for (std::size_t r = 0; r < rows; ++r) {
        double s = 0;
        for (std::size_t c = 0; c < cols; ++c) s += m[r * cols + c];
        for (std::size_t c = 0; c < cols; ++c) m[r * cols + c] /= s;
    }
}

// Variational linear regression of y on x (n x p, first column 1) with a half-Cauchy prior on the slopes.
std::vector<double> regression(const std::vector<double>& x, std::size_t n, std::size_t p,
                               const std::vector<double>& xx, const std::vector<double>& y) {
    std::vector<double> xy(p, 0), w(p, 0), old(p), precision(p * p), u;
    for (std::size_t i = 0; i < n; ++i)
        for (std::size_t a = 0; a < p; ++a) xy[a] += x[i * p + a] * y[i];
    const double an = (1 + static_cast<double>(n)) / 2, cn = static_cast<double>(p);
    double error = 1, expected = cn, ba = 1, change = 1000;
    for (int iteration = 1; change > 1e-4; ++iteration) {
        if (iteration > 1000) throw std::runtime_error("the prevalence regression did not converge");
        old = w;
        for (std::size_t a = 0; a < p * p; ++a) precision[a] = error * xx[a];
        for (std::size_t a = 1; a < p; ++a) precision[a * p + a] += expected;
        if (!cholesky(precision, p, u)) throw std::runtime_error("the covariates are collinear");
        const std::vector<double> v = inverse_from(u, p);
        for (std::size_t a = 0; a < p; ++a) {
            double s = 0;
            for (std::size_t b = 0; b < p; ++b) s += v[a * p + b] * xy[b];
            w[a] = error * s;
        }
        double sse = 0, trace = 0;
        for (std::size_t i = 0; i < n; ++i) {
            double s = -y[i];
            for (std::size_t a = 0; a < p; ++a) s += x[i * p + a] * w[a];
            sse += s * s;
        }
        for (std::size_t a = 0; a < p; ++a)
            for (std::size_t b = 0; b < p; ++b) trace += xx[a * p + b] * v[b * p + a];
        const double bn = .5 * (sse + trace) + ba;
        error = an / bn;
        ba = 1 / (error + 1);
        double ww = 0, vv = 0;
        for (std::size_t a = 1; a < p; ++a) ww += w[a] * w[a], vv += v[a * p + a];
        const double da = 2 / (expected + 1);
        expected = cn / (2 * da + ww + vv);
        change = 0;
        for (std::size_t a = 0; a < p; ++a) change += std::fabs(w[a] - old[a]);
    }
    return w;
}

// The word weights with a content covariate (stm's jeffreysKappa): log beta of group a and topic k is the overall
// word frequency plus a deviation for the topic, one for the group and one for both, each with a variance set by
// its own last value. One pass over the deviations, each maximised given the others.
struct Kappa {
    std::size_t k, V, groups;
    std::vector<double> m, params, sum;  // params: (k + groups + k groups) x V; sum: groups x k x V

    // maximises  count . x - sum_j total_j log(other_j . exp(x)) - precision . x^2 / 2, by Newton's method
    void solve(const std::vector<double>& count, const std::vector<double>& total, const std::vector<double>& other,
               const std::vector<double>& precision, std::vector<double>& x) const {
        const std::size_t J = total.size();
        std::vector<double> p(J * V), grad(V), diag(V), step(V), trial(V);
        auto value = [&](const std::vector<double>& at, std::vector<double>* shares) {
            double f = 0;
            for (std::size_t w = 0; w < V; ++w) f += count[w] * at[w] - .5 * precision[w] * at[w] * at[w];
            for (std::size_t j = 0; j < J; ++j) {
                double top = -std::numeric_limits<double>::infinity();
                for (std::size_t w = 0; w < V; ++w) top = std::max(top, other[j * V + w] + at[w]);
                double s = 0;
                for (std::size_t w = 0; w < V; ++w) s += std::exp(other[j * V + w] + at[w] - top);
                f -= total[j] * (top + std::log(s));
                if (shares)
                    for (std::size_t w = 0; w < V; ++w) (*shares)[j * V + w] = std::exp(other[j * V + w] + at[w] - top) / s;
            }
            return f;
        };
        double f = value(x, &p);
        for (int iteration = 0; iteration < 100; ++iteration) {
            double largest = 0;
            for (std::size_t w = 0; w < V; ++w) {
                grad[w] = count[w] - precision[w] * x[w];
                diag[w] = precision[w];
                for (std::size_t j = 0; j < J; ++j) grad[w] -= total[j] * p[j * V + w], diag[w] += total[j] * p[j * V + w];
                diag[w] = std::max(diag[w], 1e-12);
                largest = std::max(largest, std::fabs(grad[w]));
            }
            if (largest < 1e-9) break;
            // the Hessian is diagonal less a matrix of rank J: invert it through J x J (Woodbury)
            std::vector<double> small(J * J, 0), right(J, 0), u;
            for (std::size_t a = 0; a < J; ++a) {
                for (std::size_t b = 0; b < J; ++b)
                    for (std::size_t w = 0; w < V; ++w) small[a * J + b] -= p[a * V + w] * p[b * V + w] / diag[w];
                small[a * J + a] += 1 / std::max(total[a], 1e-12);
                for (std::size_t w = 0; w < V; ++w) right[a] += p[a * V + w] * grad[w] / diag[w];
            }
            for (std::size_t w = 0; w < V; ++w) step[w] = grad[w] / diag[w];
            if (cholesky(small, J, u)) {
                const std::vector<double> inverse = inverse_from(u, J);
                for (std::size_t a = 0; a < J; ++a) {
                    double c = 0;
                    for (std::size_t b = 0; b < J; ++b) c += inverse[a * J + b] * right[b];
                    for (std::size_t w = 0; w < V; ++w) step[w] += p[a * V + w] * c / diag[w];
                }
            }
            double length = 1;
            bool moved = false;
            for (int halving = 0; halving < 40 && !moved; ++halving, length /= 2) {
                for (std::size_t w = 0; w < V; ++w) trial[w] = x[w] + length * step[w];
                const double next = value(trial, nullptr);
                if (next > f) x = trial, f = value(x, &p), moved = true;
            }
            if (!moved) break;
        }
    }

    // stats: groups x k x V expected counts
    void update(const std::vector<double>& stats, const Cancel& cancel) {
        const std::size_t parts_of = k + groups + k * groups;
        std::vector<double> total(groups * k, 0);
        for (std::size_t a = 0; a < groups; ++a)
            for (std::size_t j = 0; j < k; ++j)
                for (std::size_t w = 0; w < V; ++w) total[a * k + j] += stats[(a * k + j) * V + w];
        for (std::size_t i = 0; i < parts_of; ++i) {
            check(cancel);
            // the cells (group, topic) this deviation enters, and the counts it has to explain
            std::vector<std::size_t> cells;
            if (i < k)
                for (std::size_t a = 0; a < groups; ++a) cells.push_back(a * k + i);
            else if (i < k + groups)
                for (std::size_t j = 0; j < k; ++j) cells.push_back((i - k) * k + j);
            else
                cells.push_back(i - k - groups);
            double* current = &params[i * V];
            std::vector<double> count(V, 0), sums, other(cells.size() * V), precision(V, 1), x(current, current + V);
            for (std::size_t n = 0; n < cells.size(); ++n) {
                sums.push_back(total[cells[n]]);
                for (std::size_t w = 0; w < V; ++w) {
                    count[w] += stats[cells[n] * V + w];
                    other[n * V + w] = sum[cells[n] * V + w] - current[w];
                }
            }
            for (int round = 0; round < 10000; ++round) {
                bool zero = true;
                for (double v : x) zero = zero && v == 0;
                for (std::size_t w = 0; w < V; ++w) precision[w] = zero ? 1 : std::min(1 / (x[w] * x[w]), 1e5);
                const std::vector<double> before = x;
                solve(count, sums, other, precision, x);
                double change = 0;
                for (std::size_t w = 0; w < V; ++w) change += std::fabs(before[w] - x[w]) / V;
                if (change < 1e-5) break;
            }
            for (std::size_t w = 0; w < V; ++w) current[w] = x[w];
            for (std::size_t n = 0; n < cells.size(); ++n)
                for (std::size_t w = 0; w < V; ++w) sum[cells[n] * V + w] = other[n * V + w] + x[w];
        }
    }

    // groups x k x V probabilities
    std::vector<double> beta() const {
        std::vector<double> out(sum.size());
        for (std::size_t c = 0; c < groups * k; ++c) {
            double top = -std::numeric_limits<double>::infinity(), s = 0;
            for (std::size_t w = 0; w < V; ++w) top = std::max(top, sum[c * V + w]);
            for (std::size_t w = 0; w < V; ++w) s += out[c * V + w] = std::exp(sum[c * V + w] - top);
            for (std::size_t w = 0; w < V; ++w) out[c * V + w] /= s;
        }
        return out;
    }
};

// The word weights with a content covariate, stm's default (mnreg): for every word a Poisson regression, with an L1
// penalty (Friedman, Hastie and Tibshirani 2010; written from the paper), of its expected count in each group and
// topic on indicators of the topic, the group and both, with the group and topic totals and the word's overall share
// as offset. The penalty is the one of 250 on a path that minimises deviance + 2 (number of coefficients), with
// glmnet's rules for where the path ends. Each coordinate has its minimum in closed form.
std::vector<double> lasso_content(const std::vector<double>& stats, const std::vector<double>& m, std::size_t k,
                                  std::size_t V, std::size_t groups, unsigned threads, const Cancel& cancel) {
    const std::size_t rows = groups * k, J = k + groups + rows;
    std::vector<std::vector<std::size_t>> in(J);  // the rows (group, topic) each coefficient enters
    for (std::size_t a = 0; a < groups; ++a)
        for (std::size_t j = 0; j < k; ++j) {
            const std::size_t r = a * k + j;
            in[j].push_back(r), in[k + a].push_back(r), in[k + groups + r].push_back(r);
        }
    std::vector<double> total(rows, 0), out(rows * V, 0);
    for (std::size_t r = 0; r < rows; ++r)
        for (std::size_t w = 0; w < V; ++w) total[r] += stats[r * V + w];
    check(cancel);
    parts(V, threads, [&](std::size_t, std::size_t from, std::size_t to) {
        std::vector<double> y(rows), offset(rows), mu(rows), coef(J), best(J);
        for (std::size_t w = from; w < to; ++w) {
            double sum_y = 0;
            for (std::size_t r = 0; r < rows; ++r) {
                y[r] = stats[r * V + w];
                sum_y += y[r];
                offset[r] = m[w] + std::log(std::max(total[r], 1e-300));
                mu[r] = std::exp(offset[r]);
            }
            auto deviance = [&] {
                double d = 0;
                for (std::size_t r = 0; r < rows; ++r)
                    d += 2 * ((y[r] > 0 ? y[r] * std::log(y[r] / std::max(mu[r], 1e-300)) : 0) - (y[r] - mu[r]));
                return d;
            };
            std::fill(coef.begin(), coef.end(), 0.0);
            std::fill(best.begin(), best.end(), 0.0);
            double largest = 0;  // the smallest penalty at which every coefficient is zero
            for (std::size_t j = 0; j < J; ++j) {
                double g = 0;
                for (std::size_t r : in[j]) g += y[r] - mu[r];
                largest = std::max(largest, std::fabs(g) / rows);
            }
            const double null = deviance();
            double lowest = null, ratio_before = 0;
            for (int step = 0; step < 250 && largest > 0 && sum_y > 0; ++step) {
                const double penalty = largest * std::pow(0.001, step / 249.0), scaled = penalty * rows;
                for (int sweep = 0; sweep < 10000; ++sweep) {
                    double moved = 0;
                    for (std::size_t j = 0; j < J; ++j) {
                        double seen = 0, without = 0;
                        const double was = std::exp(coef[j]);
                        for (std::size_t r : in[j]) seen += y[r], without += mu[r] / was;
                        double next = 0;
                        if (seen - scaled > without) next = std::log((seen - scaled) / without);
                        else if (seen + scaled < without) next = std::log((seen + scaled) / without);
                        const double delta = next - coef[j];
                        if (delta == 0) continue;
                        const double factor = std::exp(delta);
                        double weight = 0;
                        for (std::size_t r : in[j]) mu[r] *= factor, weight += mu[r];
                        coef[j] = next;
                        moved = std::max(moved, weight / rows * delta * delta);
                    }
                    if (moved < 1e-9 * std::max(null, 1.0) / rows) break;
                }
                const double dev = deviance();
                const auto used = std::count_if(coef.begin(), coef.end(), [](double v) { return v != 0; });
                if (dev + 2.0 * used < lowest) lowest = dev + 2.0 * used, best = coef;
                const double ratio = null > 0 ? 1 - dev / null : 0;
                if (step >= 5 && (ratio > 0.999 || ratio - ratio_before < 1e-5 * ratio)) break;
                ratio_before = ratio;
            }
            for (std::size_t r = 0; r < rows; ++r) out[r * V + w] = m[w];
            for (std::size_t j = 0; j < J; ++j)
                for (std::size_t r : in[j]) out[r * V + w] += best[j];
        }
    });
    for (std::size_t r = 0; r < rows; ++r) {
        double top = -std::numeric_limits<double>::infinity(), s = 0;
        for (std::size_t w = 0; w < V; ++w) top = std::max(top, out[r * V + w]);
        for (std::size_t w = 0; w < V; ++w) s += out[r * V + w] = std::exp(out[r * V + w] - top);
        for (std::size_t w = 0; w < V; ++w) out[r * V + w] /= s;
    }
    return out;
}

// stm's gamma.prior = "L1": a lasso over all columns of y at once (each covariate kept or dropped for every topic),
// as glmnet's "mgaussian" family fits it (Friedman, Hastie and Tibshirani 2010; written from the paper): covariates
// standardised, 100 penalties from the smallest that drops everything downwards, the path ending where the fit stops
// improving. The penalty kept minimises residual sum of squares + 2 (non-zero coefficients). Returns x's fit.
static std::vector<double> lasso_means(const std::vector<double>& x, std::size_t docs, std::size_t p,
                                       const std::vector<double>& y, std::size_t n, const Cancel& cancel) {
    std::vector<double> z(docs * p), centre(n, 0), r(docs * n), b(p * n, 0), best(p * n, 0);
    for (std::size_t a = 0; a < p; ++a) {
        double mean = 0, square = 0;
        for (std::size_t d = 0; d < docs; ++d) mean += x[d * p + a] / docs;
        for (std::size_t d = 0; d < docs; ++d) square += std::pow(x[d * p + a] - mean, 2) / docs;
        for (std::size_t d = 0; d < docs; ++d) z[d * p + a] = square > 0 ? (x[d * p + a] - mean) / std::sqrt(square) : 0;
    }
    for (std::size_t d = 0; d < docs; ++d)
        for (std::size_t j = 0; j < n; ++j) centre[j] += y[d * n + j] / docs;
    double null = 0;
    for (std::size_t d = 0; d < docs; ++d)
        for (std::size_t j = 0; j < n; ++j) r[d * n + j] = y[d * n + j] - centre[j], null += r[d * n + j] * r[d * n + j];
    std::vector<double> g(n);
    auto gradient = [&](std::size_t a) {
        std::fill(g.begin(), g.end(), 0.0);
        for (std::size_t d = 0; d < docs; ++d)
            for (std::size_t j = 0; j < n; ++j) g[j] += z[d * p + a] * r[d * n + j] / docs;
    };
    double largest = 0;
    for (std::size_t a = 0; a < p; ++a) {
        gradient(a);
        double s = 0;
        for (double v : g) s += v * v;
        largest = std::max(largest, std::sqrt(s));
    }
    const double smallest = docs > p ? 1e-4 : 1e-2;
    double lowest = null, explained = 0;
    for (int step = 0; step < 100 && largest > 0; ++step) {
        check(cancel);
        const double penalty = largest * std::pow(smallest, step / 99.0);
        for (int sweep = 0; sweep < 100000; ++sweep) {
            double moved = 0;
            for (std::size_t a = 0; a < p; ++a) {
                gradient(a);
                double s = 0;
                for (std::size_t j = 0; j < n; ++j) g[j] += b[a * n + j], s += g[j] * g[j];
                const double shrink = s > penalty * penalty ? 1 - penalty / std::sqrt(s) : 0;
                double change = 0;
                for (std::size_t j = 0; j < n; ++j) {
                    g[j] = shrink * g[j] - b[a * n + j];
                    b[a * n + j] += g[j];
                    change += g[j] * g[j];
                }
                if (change > 0)
                    for (std::size_t d = 0; d < docs; ++d)
                        for (std::size_t j = 0; j < n; ++j) r[d * n + j] -= z[d * p + a] * g[j];
                moved = std::max(moved, change);
            }
            if (moved < 1e-7 * null / (docs * n)) break;  // glmnet's threshold
        }
        double rss = 0;
        for (double v : r) rss += v * v;
        std::size_t used = 0;
        for (double v : b) used += v != 0;
        if (rss + 2.0 * used < lowest) lowest = rss + 2.0 * used, best = b;
        const double share = 1 - rss / null;
        if (step >= 4 && (share - explained < 1e-5 * (1 - share) || share > .999)) break;  // glmnet's end of the path
        explained = share;
    }
    std::vector<double> out(docs * n);
    for (std::size_t d = 0; d < docs; ++d)
        for (std::size_t j = 0; j < n; ++j) {
            double v = centre[j];
            for (std::size_t a = 0; a < p; ++a) v += z[d * p + a] * best[a * n + j];
            out[d * n + j] = v;
        }
    return out;
}

// stm's init.type "LDA" (a short Gibbs sampler: 50 sweeps, alpha 50/k, eta 0.01) and "Random" (gamma(0.1) draws).
static std::vector<double> other_start(const Corpus& c, const Options& o, const Cancel& cancel) {
    const std::size_t k = o.k, V = c.terms;
    if (o.init == 1) {
        GibbsOptions go;
        go.k = k;
        go.iterations = 50;
        go.optimise = false;
        go.alpha = 50.0 / k;
        go.seed = o.seed;
        return gibbs(c, {}, go, cancel).model.beta;
    }
    std::mt19937_64 random(o.seed);
    std::gamma_distribution<double> draw(.1, 1.0);
    std::vector<double> beta(k * V);
    for (double& v : beta) v = draw(random) + 1e-12;
    normalise_rows(beta, k, V);
    return beta;
}

Model fit_stm(const Corpus& c, const std::vector<double>& x, std::size_t p, const Options& o, const Cancel& cancel) {
    const std::size_t docs = c.docs(), k = o.k, n = k - 1, V = c.terms;
    const std::size_t max_iterations = o.max_iterations ? o.max_iterations : 500;
    const double tolerance = o.tolerance > 0 ? o.tolerance : 1e-5;
    Model m;
    m.k = k;
    m.beta = o.init ? other_start(c, o, cancel) : spectral(c, k, o.threads, cancel);
    m.eta.assign(docs * n, 0);
    m.mu.assign(docs * n, 0);
    m.sigma.assign(n * n, 0);
    for (std::size_t i = 0; i < n; ++i) m.sigma[i * n + i] = 20;

    std::size_t groups = 1;
    for (std::uint32_t g : o.group) groups = std::max<std::size_t>(groups, g + 1);
    const bool content = !o.group.empty() && groups > 1;
    Kappa kappa{k, V, groups, {}, {}, {}};
    std::vector<std::vector<double>> by_group;
    std::vector<double> base;
    if (content) {
        kappa.m.assign(V, 0);
        double total = 0;
        for (std::size_t i = 0; i < c.term.size(); ++i) kappa.m[c.term[i]] += c.count[i], total += c.count[i];
        for (double& v : kappa.m) {
            base.push_back(std::log(v / total));              // stm's lasso: the word's overall share
            v = std::log(v / total) - std::log(1.0 / V);     // as stm's jeffreysKappa: less the log of the mean share
        }
        kappa.params.assign((k + groups + k * groups) * V, 0);
        for (std::size_t cell = 0; cell < groups * k; ++cell) kappa.sum.insert(kappa.sum.end(), kappa.m.begin(), kappa.m.end());
        by_group.assign(groups, m.beta);
    }

    std::vector<double> design, xx;
    const std::size_t q = p ? p + 1 : 0;
    if (p) {
        design.resize(docs * q);
        for (std::size_t d = 0; d < docs; ++d) {
            design[d * q] = 1;
            for (std::size_t a = 0; a < p; ++a) design[d * q + a + 1] = x[d * p + a];
        }
        xx.assign(q * q, 0);
        for (std::size_t d = 0; d < docs; ++d)
            for (std::size_t a = 0; a < q; ++a)
                for (std::size_t b = 0; b < q; ++b) xx[a * q + b] += design[d * q + a] * design[d * q + b];
    }

    struct Sums {
        std::vector<double> sigma, beta;
        std::string failed;
    };
    double before = 0;
    for (std::size_t iteration = 1; iteration <= max_iterations; ++iteration) {
        check(cancel);
        std::vector<double> u;
        if (!cholesky(m.sigma, n, u)) throw std::runtime_error("the model became numerically unstable; try fewer topics");
        double half = 0;
        for (std::size_t i = 0; i < n; ++i) half += std::log(u[i * n + i]);
        const std::vector<double> siginv = inverse_from(u, n);

        std::vector<Sums> sums(kParts);
        std::vector<double> bound(docs, 0);
        parts(docs, o.threads, [&](std::size_t part, std::size_t from, std::size_t to) {
            Sums& s = sums[part];
            s.sigma.assign(n * n, 0);
            s.beta.assign(groups * k * V, 0);
            try {
                Document d;
                std::vector<double> eta, phi, nu;
                for (std::size_t i = from; i < to; ++i) {
                    d.k = k;
                    d.nw = c.first[i + 1] - c.first[i];
                    d.count = &c.count[c.first[i]];
                    d.mu = &m.mu[i * n];
                    d.siginv = siginv.data();
                    d.total = 0;
                    for (std::size_t w = 0; w < d.nw; ++w) d.total += d.count[w];
                    const std::size_t g = content ? o.group[i] : 0;
                    columns(c, content ? by_group[g] : m.beta, k, i, d.beta);
                    eta.assign(&m.eta[i * n], &m.eta[i * n] + n);
                    minimise(d, eta);
                    bound[i] = laplace(d, eta, half, phi, nu);
                    std::copy(eta.begin(), eta.end(), &m.eta[i * n]);
                    for (std::size_t a = 0; a < n * n; ++a) s.sigma[a] += nu[a];
                    for (std::size_t j = 0; j < k; ++j)
                        for (std::size_t w = 0; w < d.nw; ++w)
                            s.beta[(g * k + j) * V + c.term[c.first[i] + w]] += phi[j * d.nw + w];
                }
            } catch (const std::exception& e) {
                s.failed = e.what();
            }
        });
        std::vector<double> nu(n * n, 0);
        std::vector<double> stats(groups * k * V, 0);
        for (const Sums& s : sums) {
            if (!s.failed.empty()) throw std::runtime_error(s.failed);
            for (std::size_t a = 0; a < n * n; ++a) nu[a] += s.sigma[a];
            for (std::size_t a = 0; a < stats.size(); ++a) stats[a] += s.beta[a];
        }
        if (!content) m.beta = stats;

        // prior means of the documents
        if (p && o.gamma_l1) {
            m.mu = lasso_means(x, docs, p, m.eta, n, cancel);
        } else if (p) {
            std::vector<double> y(docs);
            for (std::size_t j = 0; j < n; ++j) {
                for (std::size_t d = 0; d < docs; ++d) y[d] = m.eta[d * n + j];
                const std::vector<double> w = regression(design, docs, q, xx, y);
                for (std::size_t d = 0; d < docs; ++d) {
                    double s = 0;
                    for (std::size_t a = 0; a < q; ++a) s += design[d * q + a] * w[a];
                    m.mu[d * n + j] = s;
                }
            }
        } else {
            for (std::size_t j = 0; j < n; ++j) {
                double s = 0;
                for (std::size_t d = 0; d < docs; ++d) s += m.eta[d * n + j];
                for (std::size_t d = 0; d < docs; ++d) m.mu[d * n + j] = s / docs;
            }
        }
        // covariance
        m.sigma = nu;
        for (std::size_t d = 0; d < docs; ++d)
            for (std::size_t a = 0; a < n; ++a)
                for (std::size_t b = 0; b < n; ++b)
                    m.sigma[a * n + b] += (m.eta[d * n + a] - m.mu[d * n + a]) * (m.eta[d * n + b] - m.mu[d * n + b]);
        for (double& v : m.sigma) v /= docs;
        for (std::size_t a = 0; a < n; ++a)
            for (std::size_t b = 0; b < n; ++b)
                if (a != b) m.sigma[a * n + b] *= 1 - o.sigma_prior;
        if (content) {
            if (o.jeffreys) {
                kappa.update(stats, cancel);
                m.content = kappa.beta();
            } else
                m.content = lasso_content(stats, base, k, V, groups, o.threads, cancel);
            for (std::size_t g = 0; g < groups; ++g)
                by_group[g].assign(m.content.begin() + g * k * V, m.content.begin() + (g + 1) * k * V);
        } else
            normalise_rows(m.beta, k, V);

        const double total = std::accumulate(bound.begin(), bound.end(), 0.0);
        m.iterations = iteration;
        m.bound = total;
        if (iteration > 1 && (total - before) / std::fabs(before) < tolerance) {
            m.converged = true;
            break;
        }
        before = total;
    }
    if (content) {  // the words of the topics overall: the groups' weighted by their documents
        std::vector<double> share(groups, 0);
        for (std::uint32_t g : o.group) share[g] += 1.0 / docs;
        m.beta.assign(k * V, 0);
        for (std::size_t g = 0; g < groups; ++g)
            for (std::size_t a = 0; a < k * V; ++a) m.beta[a] += share[g] * m.content[g * k * V + a];
    }
    m.theta.assign(docs * k, 0);
    for (std::size_t d = 0; d < docs; ++d) {
        double top = 0;
        for (std::size_t j = 0; j < n; ++j) top = std::max(top, m.eta[d * n + j]);
        double s = 0;
        for (std::size_t j = 0; j < k; ++j) {
            m.theta[d * k + j] = std::exp((j < n ? m.eta[d * n + j] : 0) - top);
            s += m.theta[d * k + j];
        }
        for (std::size_t j = 0; j < k; ++j) m.theta[d * k + j] /= s;
    }
    return m;
}

// ---- LDA --------------------------------------------------------------------------------------------------------

double digamma(double x) {
    double r = 0;
    while (x < 6) r -= 1 / x++;
    const double f = 1 / (x * x);
    return r + std::log(x) - .5 / x -
           f * (1. / 12 - f * (1. / 120 - f * (1. / 252 - f * (1. / 240 - f * (1. / 132)))));
}

double trigamma(double x) {
    double r = 0;
    for (; x < 6; ++x) r += 1 / (x * x);
    const double f = 1 / (x * x);
    return r + 1 / x + .5 * f + f / x * (1. / 6 - f * (1. / 30 - f * (1. / 42 - f * (1. / 30))));
}

double log_gamma(double x) {  // std::lgamma writes a global, which threads must not share
    double r = 0;
    while (x < 8) r -= std::log(x++);
    const double f = 1 / (x * x);
    return r + (x - .5) * std::log(x) - x + .5 * std::log(2 * kPi) +
           (1. / 12 - f * (1. / 360 - f * (1. / 1260 - f * (1. / 1680)))) / x;
}

Model fit_lda(const Corpus& c, const Options& o, const Cancel& cancel) {
    const std::size_t docs = c.docs(), k = o.k, V = c.terms;
    const std::size_t max_iterations = o.max_iterations ? o.max_iterations : 1000;
    const double tolerance = o.tolerance > 0 ? o.tolerance : 1e-4;
    Model m;
    m.k = k;
    m.beta = spectral(c, k, o.threads, cancel);
    m.alpha = o.alpha > 0 ? o.alpha : 50.0 / k;
    std::vector<double> gamma(docs * k, 0);
    struct Sums {
        std::vector<double> beta;
        double bound = 0, expected = 0;
    };
    double before = 0;
    std::vector<Sums> sums;
    const auto estep = [&] {
        check(cancel);
        sums.assign(kParts, Sums());
        const double alpha = m.alpha;
        parts(docs, o.threads, [&](std::size_t part, std::size_t from, std::size_t to) {
            Sums& s = sums[part];
            s.beta.assign(k * V, 0);
            std::vector<double> beta, phi, weight(k), next(k);
            for (std::size_t d = from; d < to; ++d) {
                const std::size_t nw = c.first[d + 1] - c.first[d];
                const double* count = &c.count[c.first[d]];
                double total = 0;
                for (std::size_t w = 0; w < nw; ++w) total += count[w];
                columns(c, m.beta, k, d, beta);
                phi.resize(k * nw);
                double* g = &gamma[d * k];
                for (std::size_t j = 0; j < k; ++j) g[j] = alpha + total / k;
                phi.assign(k * nw, 1.0 / k);
                double bound = 0, last = 0;
                for (int step = 0; step < 500; ++step) {
                    // coordinate ascent: the document's gamma takes up each word's new phi at once
                    double sum = 0;
                    for (std::size_t j = 0; j < k; ++j) sum += g[j];
                    for (std::size_t j = 0; j < k; ++j) weight[j] = digamma(g[j]);
                    for (std::size_t w = 0; w < nw; ++w) {
                        double z = 0;
                        for (std::size_t j = 0; j < k; ++j) z += (next[j] = beta[j * nw + w] * std::exp(weight[j]));
                        for (std::size_t j = 0; j < k; ++j) {
                            const double now = next[j] / z, step_by = count[w] * (now - phi[j * nw + w]);
                            phi[j * nw + w] = now;
                            if (step_by != 0) g[j] += step_by, weight[j] = digamma(g[j]);
                        }
                    }
                    double gsum = 0;
                    for (std::size_t j = 0; j < k; ++j) gsum += g[j];
                    bound = log_gamma(k * alpha) - k * log_gamma(alpha) - log_gamma(gsum);
                    for (std::size_t j = 0; j < k; ++j) {
                        const double e = digamma(g[j]) - digamma(gsum);
                        bound += (alpha - g[j]) * e + log_gamma(g[j]);
                        for (std::size_t w = 0; w < nw; ++w) {
                            const double p = phi[j * nw + w];
                            if (p > 0) bound += count[w] * p * (e + std::log(beta[j * nw + w]) - std::log(p));
                        }
                    }
                    if (step && std::fabs((bound - last) / last) < 1e-6) break;
                    last = bound;
                }
                s.bound += bound;
                double sum = 0;
                for (std::size_t j = 0; j < k; ++j) sum += g[j];
                for (std::size_t j = 0; j < k; ++j) s.expected += digamma(g[j]) - digamma(sum);
                for (std::size_t j = 0; j < k; ++j)
                    for (std::size_t w = 0; w < nw; ++w)
                        s.beta[j * V + c.term[c.first[d] + w]] += count[w] * phi[j * nw + w];
            }
        });
    };
    for (std::size_t iteration = 1; iteration <= max_iterations; ++iteration) {
        estep();
        std::fill(m.beta.begin(), m.beta.end(), 1e-100);
        double bound = 0, expected = 0;
        for (const Sums& s : sums) {
            bound += s.bound;
            expected += s.expected;
            for (std::size_t a = 0; a < k * V; ++a) m.beta[a] += s.beta[a];
        }
        normalise_rows(m.beta, k, V);
        // alpha by Newton's method on its logarithm, unless it is held fixed
        double a = o.alpha > 0 ? o.alpha : 100;
        for (int step = 0; step < 1000 && !(o.alpha > 0); ++step) {
            const double df = docs * (k * digamma(k * a) - k * digamma(a)) + expected;
            const double d2f = docs * (static_cast<double>(k) * k * trigamma(k * a) - k * trigamma(a));
            const double next = std::exp(std::log(a) - df / (d2f * a + df));
            if (!std::isfinite(next) || next <= 0) {
                a *= 10;
                continue;
            }
            a = next;
            if (std::fabs(df) < 1e-5) break;
        }
        m.alpha = a;
        m.iterations = iteration;
        m.bound = bound;
        if (iteration > 1 && std::fabs((before - bound) / before) < tolerance) {
            m.converged = true;
            break;
        }
        before = bound;
    }
    // as lda-c, one more pass: proportions and bound then belong to the final word probabilities
    estep();
    m.bound = 0;
    for (const Sums& s : sums) m.bound += s.bound;
    m.theta = gamma;
    normalise_rows(m.theta, docs, k);
    return m;
}

// Ranks from 1, ties sharing the average, as data.table::frank.
std::vector<double> ranks(const std::vector<double>& x) {
    std::vector<std::size_t> order(x.size());
    std::iota(order.begin(), order.end(), std::size_t{0});
    std::sort(order.begin(), order.end(), [&](std::size_t a, std::size_t b) { return x[a] < x[b]; });
    std::vector<double> out(x.size());
    for (std::size_t i = 0; i < order.size();) {
        std::size_t j = i;
        while (j < order.size() && x[order[j]] == x[order[i]]) ++j;
        for (std::size_t r = i; r < j; ++r) out[order[r]] = (i + j + 1) / 2.0;
        i = j;
    }
    return out;
}

std::vector<std::uint32_t> best(const std::vector<double>& x, std::size_t top) {
    std::vector<std::uint32_t> order(x.size());
    std::iota(order.begin(), order.end(), 0u);
    top = std::min(top, x.size());
    std::partial_sort(order.begin(), order.begin() + top, order.end(), [&](std::uint32_t a, std::uint32_t b) {
        return x[a] != x[b] ? x[a] > x[b] : a < b;
    });
    order.resize(top);
    return order;
}

}  // namespace

std::vector<double> infer(const Corpus& c, const Model& m, const std::vector<double>& prior, unsigned threads,
                          const Cancel& cancel) {
    const std::size_t docs = c.docs(), k = m.k, n = k - 1;
    std::vector<double> theta(docs * k, 1.0 / k);
    std::vector<double> siginv;
    double half = 0;
    if (!prior.empty()) {
        std::vector<double> u;
        if (prior.size() != n || !cholesky(m.sigma, n, u)) throw std::runtime_error("the model cannot be used for new documents");
        for (std::size_t i = 0; i < n; ++i) half += std::log(u[i * n + i]);
        siginv = inverse_from(u, n);
    }
    check(cancel);
    std::vector<std::string> failed(kParts);
    parts(docs, threads, [&](std::size_t part, std::size_t from, std::size_t to) {
        try {
            std::vector<double> beta, eta, weight(k), next(k);
            for (std::size_t i = from; i < to; ++i) {
                const std::size_t nw = c.first[i + 1] - c.first[i];
                if (!nw) continue;
                const double* count = &c.count[c.first[i]];
                double total = 0;
                for (std::size_t w = 0; w < nw; ++w) total += count[w];
                double* out = &theta[i * k];
                if (!prior.empty()) {
                    Document d;
                    d.k = k;
                    d.nw = nw;
                    d.count = count;
                    d.mu = prior.data();
                    d.siginv = siginv.data();
                    d.total = total;
                    columns(c, m.beta, k, i, d.beta);
                    eta = prior;
                    minimise(d, eta);
                    double top = 0, sum = 0;
                    for (std::size_t j = 0; j < n; ++j) top = std::max(top, eta[j]);
                    for (std::size_t j = 0; j < k; ++j) sum += out[j] = std::exp((j < n ? eta[j] : 0) - top);
                    for (std::size_t j = 0; j < k; ++j) out[j] /= sum;
                    continue;
                }
                columns(c, m.beta, k, i, beta);
                std::vector<double> alpha = m.prior.empty() ? std::vector<double>(k, m.alpha) : m.prior;
                std::vector<double> g(k), phi(k * nw, 1.0 / k);
                for (std::size_t j = 0; j < k; ++j) g[j] = alpha[j] + total / k;
                for (int step = 0; step < 1000; ++step) {
                    double change = 0;
                    for (std::size_t j = 0; j < k; ++j) weight[j] = digamma(g[j]);
                    for (std::size_t w = 0; w < nw; ++w) {
                        double z = 0;
                        for (std::size_t j = 0; j < k; ++j) z += (next[j] = beta[j * nw + w] * std::exp(weight[j]));
                        for (std::size_t j = 0; j < k; ++j) {
                            const double now = next[j] / z, by = count[w] * (now - phi[j * nw + w]);
                            phi[j * nw + w] = now;
                            if (by != 0) g[j] += by, weight[j] = digamma(g[j]), change += std::fabs(by);
                        }
                    }
                    if (change / total < 1e-7) break;
                }
                double sum = 0;
                for (std::size_t j = 0; j < k; ++j) sum += g[j];
                for (std::size_t j = 0; j < k; ++j) out[j] = g[j] / sum;
            }
        } catch (const std::exception& e) {
            failed[part] = e.what();
        }
    });
    for (const auto& f : failed)
        if (!f.empty()) throw std::runtime_error(f);
    return theta;
}

namespace {

// The prior of every document's topics, prior[d, j] = exp(x[d]' lambda[j]), with lambda at the top of its posterior
// given the counts of the documents (a normal prior: standard deviation 1 on the slopes of the standardised
// covariates, 10 on the constant). Each call climbs from where lambda was.
struct Dmr {
    std::size_t docs, k, q;  // q: columns of z, the constant and the covariates
    std::vector<double> z, mean, scale, lambda;
    Dmr(const std::vector<double>& x, std::size_t p, std::size_t docs, std::size_t k, const std::vector<double>& alpha)
        : docs(docs), k(k), q(p + 1), z(docs * q, 1), mean(q, 0), scale(q, 1), lambda(k * q, 0) {
        for (std::size_t a = 1; a < q; ++a) {
            double sum = 0, squares = 0;
            for (std::size_t d = 0; d < docs; ++d) sum += x[d * p + a - 1];
            mean[a] = sum / docs;
            for (std::size_t d = 0; d < docs; ++d) squares += std::pow(x[d * p + a - 1] - mean[a], 2);
            scale[a] = squares > 0 ? std::sqrt(squares / docs) : 1;
            for (std::size_t d = 0; d < docs; ++d) z[d * q + a] = (x[d * p + a - 1] - mean[a]) / scale[a];
        }
        for (std::size_t j = 0; j < k; ++j) lambda[j * q] = std::log(alpha[j]);
    }
    void priors(const std::vector<double>& at, std::vector<double>& prior) const {
        for (std::size_t d = 0; d < docs; ++d)
            for (std::size_t j = 0; j < k; ++j) {
                double v = 0;
                for (std::size_t a = 0; a < q; ++a) v += z[d * q + a] * at[j * q + a];
                prior[d * k + j] = std::exp(std::min(20.0, std::max(-20.0, v)));
            }
    }
    double objective(const std::vector<double>& at, std::vector<double>& prior, const std::vector<double>& dk,
                     const std::vector<double>& length) const {
        priors(at, prior);
        double out = 0;
        for (std::size_t d = 0; d < docs; ++d) {
            double sum = 0;
            for (std::size_t j = 0; j < k; ++j) {
                const double a = prior[d * k + j], n = dk[d * k + j];
                sum += a;
                if (n > 1e-9) out += log_gamma(a + n) - log_gamma(a);
            }
            out += log_gamma(sum) - log_gamma(sum + length[d]);
        }
        for (std::size_t i = 0; i < at.size(); ++i) out -= at[i] * at[i] / (i % q ? 2.0 : 200.0);
        return out;
    }
    void climb(const std::vector<double>& dk, const std::vector<double>& length, std::vector<double>& prior, int steps) {
        double best = objective(lambda, prior, dk, length), step = 1;
        std::vector<double> gradient(k * q), curve(k * q), trial(k * q);
        for (int s = 0; s < steps; ++s) {
            priors(lambda, prior);
            for (std::size_t i = 0; i < k * q; ++i) {
                const double precision = i % q ? 1.0 : 0.01;
                gradient[i] = -lambda[i] * precision;
                curve[i] = precision;
            }
            for (std::size_t d = 0; d < docs; ++d) {
                double sum = 0;
                for (std::size_t j = 0; j < k; ++j) sum += prior[d * k + j];
                const double whole = digamma(sum) - digamma(sum + length[d]);
                for (std::size_t j = 0; j < k; ++j) {
                    const double a = prior[d * k + j], n = dk[d * k + j];
                    const double own = n > 1e-9 ? digamma(a + n) - digamma(a) : 0;
                    const double g = a * (whole + own);
                    for (std::size_t c = 0; c < q; ++c) {
                        gradient[j * q + c] += g * z[d * q + c];
                        curve[j * q + c] += a * own * z[d * q + c] * z[d * q + c];
                    }
                }
            }
            bool better = false;
            for (step = std::min(1.0, step * 4); step > 1e-6; step /= 2) {
                for (std::size_t i = 0; i < k * q; ++i) trial[i] = lambda[i] + step * gradient[i] / curve[i];
                const double value = objective(trial, prior, dk, length);
                if (value > best) {
                    better = value - best > 1e-7 * std::fabs(best);
                    best = value;
                    lambda = trial;
                    break;
                }
            }
            if (!better) break;
        }
        priors(lambda, prior);
    }
    // One draw of every lambda from its posterior, one at a time, by slice sampling: what keyATM does for its
    // covariate model, with its normal prior of standard deviation 1 on all of them, the constants too.
    void sample(const std::vector<double>& dk, const std::vector<double>& length, std::vector<double>& prior,
                std::mt19937_64& random) {
        auto uniform = [&] { return (static_cast<double>(random() >> 11) + 0.5) * 0x1.0p-53; };
        priors(lambda, prior);
        std::vector<double> sum(docs, 0), rest(docs), own(docs), trial(docs);
        for (std::size_t d = 0; d < docs; ++d)
            for (std::size_t j = 0; j < k; ++j) sum[d] += prior[d * k + j];
        for (std::size_t j = 0; j < k; ++j)
            for (std::size_t c = 0; c < q; ++c) {
                for (std::size_t d = 0; d < docs; ++d) {
                    own[d] = prior[d * k + j];
                    rest[d] = sum[d] - own[d];
                }
                const double old = lambda[j * q + c];
                auto density = [&](double at) {
                    double v = -at * at / 2;
                    for (std::size_t d = 0; d < docs; ++d) {
                        const double a = own[d] * std::exp((at - old) * z[d * q + c]), s = rest[d] + a,
                                     n = dk[d * k + j];
                        trial[d] = a;
                        v += log_gamma(s) - log_gamma(s + length[d]);
                        if (n > 1e-9) v += log_gamma(a + n) - log_gamma(a);
                    }
                    return v;
                };
                const double slice = density(old) + std::log(uniform());
                double low = old - uniform(), high = low + 1;
                for (int i = 0; i < 40 && density(low) > slice; ++i) low -= 1;
                for (int i = 0; i < 40 && density(high) > slice; ++i) high += 1;
                double at = old;
                for (int tries = 0; tries < 200; ++tries) {
                    const double next = low + (high - low) * uniform();
                    if (density(next) > slice) {
                        at = next;
                        break;
                    }
                    (next < old ? low : high) = next;
                }
                density(at);
                lambda[j * q + c] = at;
                for (std::size_t d = 0; d < docs; ++d) {
                    prior[d * k + j] = trial[d];
                    sum[d] = rest[d] + trial[d];
                }
            }
    }
    std::vector<double> coefficients() const {  // on the covariates as they are
        std::vector<double> out(lambda);
        for (std::size_t j = 0; j < k; ++j)
            for (std::size_t a = 1; a < q; ++a) {
                out[j * q + a] = lambda[j * q + a] / scale[a];
                out[j * q] -= lambda[j * q + a] * mean[a] / scale[a];
            }
        return out;
    }
};

// One draw of every alpha of the keyword model from its posterior, as keyATM does it: a Gamma prior (shape 1, rate 1
// for a topic with keywords; shape 2, rate 1 for one without), and slice sampling on p = alpha / (1 + alpha). Without
// the prior the estimates of alpha drift upwards where topics share many words, until all topics look alike. docs: the
// documents the alphas belong to.
void sample_alpha(double* alpha, std::size_t k, const std::vector<char>& keyed, const std::vector<std::size_t>& docs,
                  const std::vector<double>& dk, const std::vector<double>& length, std::mt19937_64& random) {
    auto uniform = [&] { return (static_cast<double>(random() >> 11) + 0.5) * 0x1.0p-53; };
    for (std::size_t j = 0; j < k; ++j) {
        double others = 0;
        for (std::size_t i = 0; i < k; ++i)
            if (i != j) others += alpha[i];
        const double shape = keyed[j] ? 1 : 2;
        auto density = [&](double p) {  // log posterior of p, up to a constant
            const double a = p / (1 - p), sum = others + a, own = log_gamma(a), whole = log_gamma(sum);
            double v = (shape - 1) * std::log(a) - a - 2 * std::log(1 - p);
            for (std::size_t d : docs) {
                v += whole - log_gamma(length[d] + sum);
                if (dk[d * k + j] > 1e-9) v += log_gamma(a + dk[d * k + j]) - own;
            }
            return v;
        };
        const double old = alpha[j] / (1 + alpha[j]), slice = density(old) + std::log(uniform());
        double low = 1e-9 / (1 + 1e-9), high = 100.0 / 101.0;
        for (int tries = 0; tries < 200; ++tries) {
            const double p = low + (high - low) * uniform();
            if (density(p) > slice) {
                alpha[j] = p / (1 - p);
                break;
            }
            (old < p ? high : low) = p;
        }
    }
}

// The time part of the dynamic model. Periods move through the states left to right; each step samples the states of
// the periods (forward filtering, backward sampling; first period in the first state, last in the last), the
// probabilities of staying, and each state's alpha from the documents of its periods.
struct Dynamic {
    std::size_t docs, k, R, T;
    const std::vector<std::uint32_t>& time;
    std::vector<std::uint32_t> state;
    std::vector<double> alpha, stay;
    Dynamic(const std::vector<std::uint32_t>& time, std::size_t states, std::size_t k, double start)
        : docs(time.size()), k(k), R(states), T(1 + *std::max_element(time.begin(), time.end())), time(time), state(T),
          alpha(states * k, start), stay(states, 0.9) {
        for (std::size_t t = 0; t < T; ++t) state[t] = static_cast<std::uint32_t>(t * R / T);
    }
    void priors(std::vector<double>& prior) const {
        for (std::size_t d = 0; d < docs; ++d)
            for (std::size_t j = 0; j < k; ++j) prior[d * k + j] = alpha[state[time[d]] * k + j];
    }
    void step(const std::vector<double>& dk, const std::vector<double>& length, std::vector<double>& prior,
              const std::vector<char>& keyed, std::mt19937_64& random) {
        std::vector<double> like(T * R, 0), sums(R, 0), filtered(T * R, 0);
        for (std::size_t r = 0; r < R; ++r)
            for (std::size_t j = 0; j < k; ++j) sums[r] += alpha[r * k + j];
        for (std::size_t d = 0; d < docs; ++d)
            for (std::size_t r = 0; r < R; ++r) {
                double v = log_gamma(sums[r]) - log_gamma(sums[r] + length[d]);
                for (std::size_t j = 0; j < k; ++j) {
                    const double n = dk[d * k + j], a = alpha[r * k + j];
                    if (n > 1e-9) v += log_gamma(a + n) - log_gamma(a);
                }
                like[time[d] * R + r] += v;
            }
        const double none = -std::numeric_limits<double>::infinity();
        for (std::size_t t = 0; t < T; ++t) {
            std::vector<double> v(R, none);
            double top = none;
            for (std::size_t r = 0; r < R; ++r) {
                double from = t == 0 ? (r == 0 ? 1 : 0)
                                     : filtered[(t - 1) * R + r] * (r + 1 < R ? stay[r] : 1) +
                                           (r ? filtered[(t - 1) * R + r - 1] * (1 - stay[r - 1]) : 0);
                if (from > 0) v[r] = std::log(from) + like[t * R + r], top = std::max(top, v[r]);
            }
            double total = 0;
            for (std::size_t r = 0; r < R; ++r) total += filtered[t * R + r] = v[r] > none ? std::exp(v[r] - top) : 0;
            for (std::size_t r = 0; r < R; ++r) filtered[t * R + r] /= total;
        }
        auto uniform = [&] { return static_cast<double>(random() >> 11) * 0x1.0p-53; };
        state[T - 1] = static_cast<std::uint32_t>(R - 1);
        for (std::size_t t = T - 1; t-- > 0;) {
            const std::size_t next = state[t + 1];
            // the period before is in the same state or the one below
            const double same = filtered[t * R + next] * (next + 1 < R ? stay[next] : 1);
            const double below = next ? filtered[t * R + next - 1] * (1 - stay[next - 1]) : 0;
            state[t] = static_cast<std::uint32_t>(uniform() * (same + below) < below ? next - 1 : next);
        }
        for (std::size_t r = 0; r + 1 < R; ++r) {
            double n = 0;
            for (std::size_t t = 0; t + 1 < T; ++t) n += state[t] == r && state[t + 1] == r;
            std::gamma_distribution<double> a(1 + n, 1), b(2, 1);  // Beta(1 + stays, 1 + the one move)
            const double x = a(random);
            stay[r] = x / (x + b(random));
        }
        for (std::size_t r = 0; r < R; ++r) {
            std::vector<std::size_t> in;
            for (std::size_t d = 0; d < docs; ++d)
                if (state[time[d]] == r) in.push_back(d);
            sample_alpha(&alpha[r * k], k, keyed, in, dk, length, random);
        }
        priors(prior);
    }
};

}  // namespace

// The keyword-assisted topic model. A word of a topic with keywords comes either from the topic's own distribution
// over all words or from one over its keywords only; which of the two is sampled with the topic. Words are weighted
// by the information they carry, -log2((count + 1) / (tokens + types)), as in keyATM. The alphas are sampled too.
static Gibbs keyword_model(const Corpus& c, const GibbsOptions& o, const Cancel& cancel) {
    const std::size_t docs = c.docs(), k = o.k, V = c.terms;
    const double beta = o.eta, beta_key = 0.1, g1 = 1, g2 = 1;
    Gibbs out;
    out.eta = beta;
    out.alpha.assign(k, o.alpha > 0 ? o.alpha : 1.0 / k);
    std::mt19937_64 random(o.seed);
    auto uniform = [&] { return static_cast<double>(random() >> 11) * 0x1.0p-53; };

    std::vector<std::uint32_t> word;
    std::vector<std::size_t> first{0};
    std::vector<double> frequency(V, 0);
    for (std::size_t d = 0; d < docs; ++d) {
        for (std::uint64_t i = c.first[d]; i < c.first[d + 1]; ++i) {
            frequency[c.term[i]] += c.count[i];
            for (std::size_t n = 0; n < static_cast<std::size_t>(c.count[i]); ++n) word.push_back(c.term[i]);
        }
        first.push_back(word.size());
    }
    const double tokens = static_cast<double>(word.size());
    std::vector<double> value(V, 0);
    for (std::size_t w = 0; w < V; ++w) value[w] = -std::log2((frequency[w] + 1) / (tokens + V));

    std::vector<char> key(V * k, 0);
    std::vector<double> size(k, 0);  // number of keywords of each topic
    std::vector<std::vector<std::uint32_t>> of(V);
    for (std::size_t j = 0; j < o.seeds.size() && j < k; ++j)
        for (std::uint32_t w : o.seeds[j]) {
            key[w * k + j] = 1;
            size[j] += 1;
            of[w].push_back(static_cast<std::uint32_t>(j));
        }

    std::vector<double> wk(V * k, 0), wk1(V * k, 0), n0(k, 0), n1(k, 0), dk(docs * k, 0), length(docs, 0), p(2 * k);
    std::vector<std::uint32_t> z(word.size());
    std::vector<char> s(word.size(), 0);
    std::vector<double> prior(docs * k);
    for (std::size_t d = 0; d < docs; ++d)
        for (std::size_t j = 0; j < k; ++j) prior[d * k + j] = out.alpha[j];
    std::unique_ptr<Dmr> dmr;
    if (o.p) dmr.reset(new Dmr(o.x, o.p, docs, k, out.alpha));
    std::unique_ptr<Dynamic> dynamic;
    if (o.states) {
        dynamic.reset(new Dynamic(o.time, o.states, k, out.alpha[0]));
        dynamic->priors(prior);
    }
    std::vector<double> mean_lambda(o.p ? k * (o.p + 1) : 0, 0);  // over the second half of the draws
    std::size_t drawn = 0;
    std::vector<char> keyed(k, 0);
    for (std::size_t j = 0; j < k; ++j) keyed[j] = size[j] > 0;
    std::vector<std::size_t> everyone(docs);
    for (std::size_t d = 0; d < docs; ++d) everyone[d] = d;
    auto change = [&](std::size_t d, std::size_t i, double by) {
        const std::uint32_t w = word[i], j = z[i];
        (s[i] ? wk1 : wk)[w * k + j] += by;
        (s[i] ? n1 : n0)[j] += by;
        dk[d * k + j] += by;
    };
    for (std::size_t d = 0; d < docs; ++d)
        for (std::size_t i = first[d]; i < first[d + 1]; ++i) {
            const std::uint32_t w = word[i];
            if (!of[w].empty()) {
                z[i] = of[w][random() % of[w].size()];
                s[i] = uniform() < 0.7;
            } else
                z[i] = static_cast<std::uint32_t>(random() % k);
            length[d] += value[w];
            change(d, i, value[w]);
        }

    for (std::size_t it = 1; it <= o.iterations; ++it) {
        check(cancel);
        for (std::size_t d = 0; d < docs; ++d)
            for (std::size_t i = first[d]; i < first[d + 1]; ++i) {
                const std::uint32_t w = word[i];
                change(d, i, -value[w]);
                double total = 0;
                for (std::size_t j = 0; j < k; ++j) {
                    const double a = dk[d * k + j] + prior[d * k + j];
                    double own = a * (wk[w * k + j] + beta) / (n0[j] + V * beta), special = 0;
                    if (size[j] > 0) {
                        const double all = n0[j] + n1[j] + g1 + g2;
                        own *= (n0[j] + g2) / all;
                        if (key[w * k + j])
                            special = a * (wk1[w * k + j] + beta_key) / (n1[j] + size[j] * beta_key) * (n1[j] + g1) / all;
                    }
                    total += own;
                    p[2 * j] = total;
                    total += special;
                    p[2 * j + 1] = total;
                }
                const double at = uniform() * total;
                std::size_t next = 0;
                while (next + 1 < 2 * k && p[next] < at) ++next;
                z[i] = static_cast<std::uint32_t>(next / 2);
                s[i] = next % 2;
                change(d, i, value[w]);
            }
        if (dynamic) {
            dynamic->step(dk, length, prior, keyed, random);
        } else if (dmr) {
            dmr->sample(dk, length, prior, random);
            if (it > o.iterations / 2) {
                for (std::size_t i = 0; i < mean_lambda.size(); ++i) mean_lambda[i] += dmr->lambda[i];
                ++drawn;
            }
        } else if (o.optimise) {
            sample_alpha(out.alpha.data(), k, keyed, everyone, dk, length, random);
            for (std::size_t d = 0; d < docs; ++d)
                for (std::size_t j = 0; j < k; ++j) prior[d * k + j] = out.alpha[j];
        }
    }

    if (dmr) {
        const std::vector<double> last = dmr->lambda;
        for (std::size_t i = 0; drawn && i < mean_lambda.size(); ++i) dmr->lambda[i] = mean_lambda[i] / drawn;
        out.prevalence = dmr->coefficients();
        dmr->lambda = last;
        dmr->priors(last, prior);
    } else if (dynamic) {
        out.state = dynamic->state;
        out.state_alpha = dynamic->alpha;
    } else {
        for (std::size_t d = 0; d < docs; ++d)
            for (std::size_t j = 0; j < k; ++j) prior[d * k + j] = out.alpha[j];
    }
    if (dmr || dynamic) {
        out.alpha.assign(k, 0);
        for (std::size_t d = 0; d < docs; ++d)
            for (std::size_t j = 0; j < k; ++j) out.alpha[j] += prior[d * k + j] / docs;
    }

    Model& m = out.model;
    m.k = k;
    m.iterations = o.iterations;
    m.converged = true;
    double alpha_sum = 0;
    for (double a : out.alpha) alpha_sum += a;
    m.alpha = alpha_sum / k;
    m.beta.assign(k * V, 0);
    out.keyword_share.assign(k, 0);
    for (std::size_t j = 0; j < k; ++j) {
        const double pi = size[j] > 0 ? (n1[j] + g1) / (n0[j] + n1[j] + g1 + g2) : 0;
        out.keyword_share[j] = pi;
        for (std::size_t w = 0; w < V; ++w) {
            double v = (1 - pi) * (wk[w * k + j] + beta) / (n0[j] + V * beta);
            if (key[w * k + j]) v += pi * (wk1[w * k + j] + beta_key) / (n1[j] + size[j] * beta_key);
            m.beta[j * V + w] = v;
        }
    }
    m.theta.assign(docs * k, 0);
    for (std::size_t d = 0; d < docs; ++d) {
        double sum = 0;
        for (std::size_t j = 0; j < k; ++j) sum += prior[d * k + j];
        for (std::size_t j = 0; j < k; ++j) m.theta[d * k + j] = (dk[d * k + j] + prior[d * k + j]) / (length[d] + sum);
    }
    m.bound = 0;
    for (std::size_t d = 0; d < docs; ++d)
        for (std::size_t i = first[d]; i < first[d + 1]; ++i) {
            double v = 0;
            for (std::size_t j = 0; j < k; ++j) v += m.theta[d * k + j] * m.beta[j * V + word[i]];
            m.bound += std::log(v);
        }
    return out;
}

// p(z|d) of the biterm model: the average over the document's pairs of words of p(z|pair), which is proportional to
// the share of the topic in the corpus times the probabilities of the two words; a document of one word: p(z|word).
std::vector<double> biterm_proportions(const Corpus& c, const std::vector<double>& beta, const std::vector<double>& share) {
    const std::size_t k = share.size(), terms = c.terms, docs = c.docs();
    std::vector<double> out(docs * k, 0), p(k);
    std::vector<std::uint32_t> words;
    for (std::size_t d = 0; d < docs; ++d) {
        words.clear();
        for (std::uint64_t i = c.first[d]; i < c.first[d + 1]; ++i)
            words.insert(words.end(), static_cast<std::size_t>(c.count[i]), c.term[i]);
        double* theta = out.data() + d * k;
        auto add = [&](std::uint32_t a, const std::uint32_t* other) {
            double sum = 0;
            for (std::size_t z = 0; z < k; ++z)
                sum += p[z] = share[z] * beta[z * terms + a] * (other ? beta[z * terms + *other] : 1);
            for (std::size_t z = 0; z < k; ++z) theta[z] += p[z] / sum;
        };
        if (words.size() == 1) add(words[0], nullptr);
        for (std::size_t i = 0; i < words.size(); ++i)
            for (std::size_t j = i + 1; j < words.size(); ++j) add(words[i], &words[j]);
        double sum = 0;
        for (std::size_t z = 0; z < k; ++z) sum += theta[z];
        for (std::size_t z = 0; z < k; ++z) theta[z] = sum > 0 ? theta[z] / sum : 1.0 / k;
    }
    return out;
}

Gibbs biterm(const Corpus& c, const GibbsOptions& o, const Cancel& cancel) {
    const std::size_t k = o.k, terms = c.terms, docs = c.docs();
    const double alpha = o.alpha > 0 ? o.alpha : 50.0 / k, eta = o.eta;
    std::vector<std::pair<std::uint32_t, std::uint32_t>> pairs;
    std::vector<std::uint32_t> words;
    for (std::size_t d = 0; d < docs; ++d) {
        words.clear();
        for (std::uint64_t i = c.first[d]; i < c.first[d + 1]; ++i)
            words.insert(words.end(), static_cast<std::size_t>(c.count[i]), c.term[i]);
        if (pairs.size() + words.size() * words.size() / 2 > 50000000)
            throw std::runtime_error("too many word pairs: the biterm model is for short texts");
        for (std::size_t i = 0; i < words.size(); ++i)
            for (std::size_t j = i + 1; j < words.size(); ++j) pairs.push_back({words[i], words[j]});
    }
    if (pairs.empty()) throw std::runtime_error("no document has two words");
    std::mt19937_64 random(o.seed);
    auto uniform = [&] { return static_cast<double>(random() >> 11) * 0x1.0p-53; };
    std::vector<double> size(k, 0), count(terms * k, 0), p(k);
    std::vector<std::uint32_t> topic(pairs.size());
    auto put = [&](std::size_t b, std::size_t z, double by) {
        size[z] += by;
        count[pairs[b].first * k + z] += by;
        count[pairs[b].second * k + z] += by;
    };
    for (std::size_t b = 0; b < pairs.size(); ++b) put(b, topic[b] = static_cast<std::uint32_t>(random() % k), 1);
    const double whole = terms * eta;
    for (std::size_t pass = 0; pass < o.iterations; ++pass) {
        if (cancel && cancel()) throw Stopped{};
        for (std::size_t b = 0; b < pairs.size(); ++b) {
            put(b, topic[b], -1);
            double sum = 0;
            for (std::size_t z = 0; z < k; ++z) {
                const double total = 2 * size[z] + whole;
                sum += p[z] = (size[z] + alpha) * (count[pairs[b].first * k + z] + eta) *
                              (count[pairs[b].second * k + z] + eta) / (total * (total + 1));
            }
            const double u = uniform() * sum;
            std::size_t z = 0;
            for (double acc = p[0]; acc < u && z + 1 < k; acc += p[++z]) {
            }
            put(b, topic[b] = static_cast<std::uint32_t>(z), 1);
        }
    }
    Gibbs g;
    Model& m = g.model;
    m.k = k;
    m.iterations = o.iterations;
    m.converged = true;
    m.alpha = alpha;
    g.alpha.assign(k, alpha);
    g.eta = eta;
    m.beta.assign(k * terms, 0);
    std::vector<double> share(k);
    for (std::size_t z = 0; z < k; ++z) {
        share[z] = (size[z] + alpha) / (pairs.size() + k * alpha);
        for (std::size_t w = 0; w < terms; ++w) m.beta[z * terms + w] = (count[w * k + z] + eta) / (2 * size[z] + whole);
    }
    g.share = share;
    m.theta = biterm_proportions(c, m.beta, share);
    for (std::size_t d = 0; d < docs; ++d) {
        const double* theta = m.theta.data() + d * k;
        for (std::uint64_t i = c.first[d]; i < c.first[d + 1]; ++i) {
            double q = 0;
            for (std::size_t z = 0; z < k; ++z) q += theta[z] * m.beta[z * terms + c.term[i]];
            m.bound += c.count[i] * std::log(q);
        }
    }
    return g;
}

Gibbs gibbs(const Corpus& c, const std::vector<double>& response, const GibbsOptions& o, const Cancel& cancel) {
    if (o.keyword) return keyword_model(c, o, cancel);
    const std::size_t docs = c.docs(), k = o.k, V = c.terms;
    const bool supervised = !response.empty();
    Gibbs out;
    out.eta = o.eta;
    out.alpha.assign(k, o.alpha > 0 ? o.alpha : 50.0 / k);
    std::mt19937_64 random(o.seed);
    auto uniform = [&] { return static_cast<double>(random() >> 11) * 0x1.0p-53; };

    std::vector<std::uint32_t> word, z;  // one per token
    std::vector<std::size_t> first{0};
    for (std::size_t d = 0; d < docs; ++d) {
        for (std::uint64_t i = c.first[d]; i < c.first[d + 1]; ++i)
            for (std::size_t n = 0; n < static_cast<std::size_t>(c.count[i]); ++n) word.push_back(c.term[i]);
        first.push_back(word.size());
    }
    std::vector<double> wk(V * k, 0), dk(docs * k, 0), nk(k, 0), p(k);
    // seeded LDA: extra counts for the seed words in their topics
    const bool seeded = !o.seeds.empty();
    std::vector<double> extra(seeded ? V * k : 0, 0), extra_sum(k, 0);
    std::vector<std::vector<std::uint32_t>> of(seeded ? V : 0);
    for (std::size_t j = 0; j < o.seeds.size() && j < k; ++j)
        for (std::uint32_t w : o.seeds[j]) {
            extra[w * k + j] = o.weight * static_cast<double>(word.size());
            extra_sum[j] += extra[w * k + j];
            of[w].push_back(static_cast<std::uint32_t>(j));
        }
    z.resize(word.size());
    for (std::size_t d = 0; d < docs; ++d)
        for (std::size_t i = first[d]; i < first[d + 1]; ++i) {
            z[i] = static_cast<std::uint32_t>(random() % k);
            if (seeded && !of[word[i]].empty()) z[i] = of[word[i]][random() % of[word[i]].size()];
            ++wk[word[i] * k + z[i]], ++dk[d * k + z[i]], ++nk[z[i]];
        }

    double mean = 0, variance = 1;
    std::vector<double> coefficient(k, 0);
    if (supervised) {
        for (double v : response) mean += v / docs;
        variance = 0;
        for (double v : response) variance += (v - mean) * (v - mean) / docs;
        if (!(variance > 0)) throw std::runtime_error("the response does not vary");
        // start: topics spread over the response's range
        for (std::size_t j = 0; j < k; ++j) coefficient[j] = mean + std::sqrt(variance) * (2.0 * (j + 0.5) / k - 1);
    }
    double residual = supervised ? variance : 0;
    // ridge regression of the response on the topic shares
    auto regress = [&] {
        std::vector<double> a(k * k, 0), b(k, 0), row(k), u;
        for (std::size_t d = 0; d < docs; ++d) {
            const double n = static_cast<double>(first[d + 1] - first[d]);
            for (std::size_t j = 0; j < k; ++j) row[j] = n > 0 ? dk[d * k + j] / n : 0;
            for (std::size_t j = 0; j < k; ++j) {
                b[j] += row[j] * response[d];
                for (std::size_t l = 0; l < k; ++l) a[j * k + l] += row[j] * row[l];
            }
        }
        const double ridge = 1e-6 * docs / k;
        for (std::size_t j = 0; j < k; ++j) a[j * k + j] += ridge, b[j] += ridge * mean;
        if (!cholesky(a, k, u)) return;
        const std::vector<double> inverse = inverse_from(u, k);
        for (std::size_t j = 0; j < k; ++j) {
            coefficient[j] = 0;
            for (std::size_t l = 0; l < k; ++l) coefficient[j] += inverse[j * k + l] * b[l];
        }
        residual = 0;
        for (std::size_t d = 0; d < docs; ++d) {
            const double n = static_cast<double>(first[d + 1] - first[d]);
            double fit = 0;
            for (std::size_t j = 0; j < k; ++j) fit += coefficient[j] * (n > 0 ? dk[d * k + j] / n : 0);
            residual += (response[d] - fit) * (response[d] - fit) / docs;
        }
        residual = std::max(residual, 1e-3 * variance);
    };

    std::vector<double> prior(docs * k), length(docs);
    for (std::size_t d = 0; d < docs; ++d) {
        length[d] = static_cast<double>(first[d + 1] - first[d]);
        for (std::size_t j = 0; j < k; ++j) prior[d * k + j] = out.alpha[j];
    }
    std::unique_ptr<Dmr> dmr;
    if (o.p) dmr.reset(new Dmr(o.x, o.p, docs, k, out.alpha));

    std::vector<double> factor(k, 1);
    for (std::size_t it = 1; it <= o.iterations; ++it) {
        check(cancel);
        double alpha_sum = 0;
        for (double a : out.alpha) alpha_sum += a;
        for (std::size_t d = 0; d < docs; ++d) {
            const double n = static_cast<double>(first[d + 1] - first[d]);
            if (!o.follows.empty() && o.follows[d])
                for (std::size_t j = 0; j < k; ++j) prior[d * k + j] = out.alpha[j] + o.gamma * dk[(d - 1) * k + j];
            double fit = 0;  // of the response, from the words now assigned
            if (supervised && n > 0)
                for (std::size_t j = 0; j < k; ++j) fit += coefficient[j] * dk[d * k + j] / n;
            for (std::size_t i = first[d]; i < first[d + 1]; ++i) {
                const std::uint32_t w = word[i], old = z[i];
                --wk[w * k + old], --dk[d * k + old], --nk[old];
                if (supervised) fit -= coefficient[old] / n;
                double total = 0, top = -std::numeric_limits<double>::infinity();
                if (supervised) {
                    const double miss = response[d] - fit;
                    for (std::size_t j = 0; j < k; ++j) {
                        const double step = coefficient[j] / n;
                        factor[j] = (2 * miss * step - step * step) / (2 * residual);
                        top = std::max(top, factor[j]);
                    }
                    for (std::size_t j = 0; j < k; ++j) factor[j] = std::exp(factor[j] - top);
                }
                for (std::size_t j = 0; j < k; ++j) {
                    total += (dk[d * k + j] + prior[d * k + j]) * (wk[w * k + j] + out.eta + (seeded ? extra[w * k + j] : 0)) /
                             (nk[j] + V * out.eta + extra_sum[j]) * factor[j];
                    p[j] = total;
                }
                const double at = uniform() * total;
                std::size_t next = 0;
                while (next + 1 < k && p[next] < at) ++next;
                z[i] = static_cast<std::uint32_t>(next);
                ++wk[w * k + next], ++dk[d * k + next], ++nk[next];
                if (supervised) fit += coefficient[next] / n;
            }
        }
        if (supervised && it % o.interval == 0) regress();
        if (dmr) {
            if (it > o.burnin / 2 && it % o.interval == 0) dmr->climb(dk, length, prior, 5);
        } else if (o.optimise && it > o.burnin / 2 && it % o.interval == 0) {
            // Minka's fixed point for the asymmetric alpha and the symmetric eta, a few steps each time
            for (int step = 0; step < 20; ++step) {
                double sum = 0, bottom = 0, change = 0;
                for (double a : out.alpha) sum += a;
                for (std::size_t d = 0; d < docs; ++d)
                    bottom += digamma(static_cast<double>(first[d + 1] - first[d]) + sum) - digamma(sum);
                for (std::size_t j = 0; j < k; ++j) {
                    double top = 0;
                    const double base = digamma(out.alpha[j]);
                    for (std::size_t d = 0; d < docs; ++d)
                        if (dk[d * k + j] > 0) top += digamma(dk[d * k + j] + out.alpha[j]) - base;
                    const double next = bottom > 0 ? std::max(1e-4, out.alpha[j] * top / bottom) : out.alpha[j];
                    change = std::max(change, std::fabs(next - out.alpha[j]) / out.alpha[j]);
                    out.alpha[j] = next;
                }
                if (change < 1e-4) break;
            }
            // the words are sampled with the alpha just estimated
            for (std::size_t d = 0; d < docs; ++d)
                for (std::size_t j = 0; j < k; ++j) prior[d * k + j] = out.alpha[j];
            for (int step = 0; step < 5 && !seeded; ++step) {
                double top = 0, under = 0;
                const double base = digamma(out.eta);
                for (double v : wk)
                    if (v > 0) top += digamma(v + out.eta) - base;
                for (std::size_t j = 0; j < k; ++j) under += digamma(nk[j] + V * out.eta) - digamma(V * out.eta);
                if (under > 0) out.eta = std::max(1e-5, out.eta * top / (V * under));
            }
        }
    }
    if (supervised) regress();
    if (dmr) {
        dmr->climb(dk, length, prior, 50);
        out.prevalence = dmr->coefficients();
        out.alpha.assign(k, 0);
        for (std::size_t d = 0; d < docs; ++d)
            for (std::size_t j = 0; j < k; ++j) out.alpha[j] += prior[d * k + j] / docs;
    } else {
        for (std::size_t d = 0; d < docs; ++d)
            for (std::size_t j = 0; j < k; ++j)
                prior[d * k + j] = out.alpha[j] + (!o.follows.empty() && o.follows[d] ? o.gamma * dk[(d - 1) * k + j] : 0);
    }

    Model& m = out.model;
    m.k = k;
    m.iterations = o.iterations;
    m.converged = true;
    double alpha_sum = 0;
    for (double a : out.alpha) alpha_sum += a;
    m.alpha = alpha_sum / k;
    m.beta.assign(k * V, 0);
    for (std::size_t j = 0; j < k; ++j)
        for (std::size_t w = 0; w < V; ++w)
            m.beta[j * V + w] = (wk[w * k + j] + out.eta + (seeded ? extra[w * k + j] : 0)) / (nk[j] + V * out.eta + extra_sum[j]);
    m.theta.assign(docs * k, 0);
    for (std::size_t d = 0; d < docs; ++d) {
        double sum = 0;
        for (std::size_t j = 0; j < k; ++j) sum += prior[d * k + j];
        for (std::size_t j = 0; j < k; ++j) m.theta[d * k + j] = (dk[d * k + j] + prior[d * k + j]) / (length[d] + sum);
    }
    // log p(words | topics), the usual summary of a sampler's state
    m.bound = 0;
    for (std::size_t d = 0; d < docs; ++d)
        for (std::size_t i = first[d]; i < first[d + 1]; ++i) {
            double s = 0;
            for (std::size_t j = 0; j < k; ++j) s += m.theta[d * k + j] * m.beta[j * V + word[i]];
            m.bound += std::log(s);
        }
    if (supervised) {
        out.coefficient = coefficient;
        out.residual = residual;
        for (std::size_t d = 0; d < docs; ++d) {
            const double n = static_cast<double>(first[d + 1] - first[d]);
            double fit = 0;
            for (std::size_t j = 0; j < k; ++j) fit += coefficient[j] * (n > 0 ? dk[d * k + j] / n : 0);
            out.fitted.push_back(fit);
        }
    }
    return out;
}


std::vector<double> spectral(const Corpus& c, std::size_t k, unsigned threads, const Cancel& cancel) {
    const std::size_t docs = c.docs(), V = c.terms;
    if (k >= V) throw std::runtime_error("there must be fewer topics than words");
    std::vector<double> prob(V, 0);
    for (std::size_t i = 0; i < c.term.size(); ++i) prob[c.term[i]] += c.count[i];
    const double all = std::accumulate(prob.begin(), prob.end(), 0.0);
    for (double& v : prob) v /= all;

    // at most the 10000 most frequent words take part
    std::vector<std::uint32_t> keep(V);
    std::iota(keep.begin(), keep.end(), 0u);
    bool subset = false;
    if (V > 10000) {
        keep = best(prob, 10000);
        subset = true;
    }
    std::vector<std::int64_t> at(V, -1);
    for (std::size_t i = 0; i < keep.size(); ++i) at[keep[i]] = static_cast<std::int64_t>(i);

    // word co-occurrence, normalised by document length
    const std::size_t n = keep.size();
    std::vector<std::vector<std::pair<std::uint32_t, double>>> in(n);  // (document, count) of each word
    std::vector<double> length(docs, 0);
    for (std::size_t d = 0; d < docs; ++d)
        for (std::uint64_t i = c.first[d]; i < c.first[d + 1]; ++i)
            if (at[c.term[i]] >= 0) length[d] += c.count[i];
    for (std::size_t d = 0; d < docs; ++d) {
        if (length[d] < 2) continue;
        for (std::uint64_t i = c.first[d]; i < c.first[d + 1]; ++i)
            if (at[c.term[i]] >= 0) in[at[c.term[i]]].push_back({static_cast<std::uint32_t>(d), c.count[i]});
    }
    std::vector<std::vector<std::pair<std::uint32_t, double>>> q(n);
    std::vector<double> qsum(n, 0);
    check(cancel);
    parts(n, threads, [&](std::size_t, std::size_t from, std::size_t to) {
        std::vector<double> sum(n, 0);
        std::vector<char> seen(n, 0);
        std::vector<std::uint32_t> touched;
        for (std::size_t a = from; a < to; ++a) {
            for (const auto& own : in[a]) {
                const std::size_t d = own.first;
                const double divisor = length[d] * (length[d] - 1);
                for (std::uint64_t i = c.first[d]; i < c.first[d + 1]; ++i) {
                    const std::int64_t b = at[c.term[i]];
                    if (b < 0) continue;
                    if (!seen[b]) seen[b] = 1, touched.push_back(static_cast<std::uint32_t>(b));
                    sum[b] += own.second * c.count[i] / divisor;
                    if (static_cast<std::size_t>(b) == a) sum[b] -= c.count[i] / divisor;
                }
            }
            std::sort(touched.begin(), touched.end());
            for (std::uint32_t b : touched) {
                q[a].push_back({b, sum[b]});
                qsum[a] += sum[b];
                sum[b] = 0;
                seen[b] = 0;
            }
            touched.clear();
        }
    });
    // words that share no document with any other leave the start
    std::vector<std::int64_t> row(n, -1);
    std::size_t m = 0;
    for (std::size_t a = 0; a < n; ++a)
        if (qsum[a] != 0) row[a] = static_cast<std::int64_t>(m++);
    if (m < n) subset = true;
    if (k >= m) throw std::runtime_error("there must be fewer topics than words that share documents");
    std::vector<std::vector<std::pair<std::uint32_t, double>>> Q(m);
    std::vector<std::uint32_t> word(m);
    std::vector<double> wprob(m);
    for (std::size_t a = 0; a < n; ++a) {
        if (row[a] < 0) continue;
        word[row[a]] = keep[a];
        wprob[row[a]] = prob[keep[a]];
        for (const auto& e : q[a])
            if (row[e.first] >= 0) Q[row[a]].push_back({static_cast<std::uint32_t>(row[e.first]), e.second / qsum[a]});
        q[a].clear();
        q[a].shrink_to_fit();
    }

    // anchor words: repeatedly the row furthest from the space of those chosen
    std::vector<double> norm(m, 0), basis;
    for (std::size_t a = 0; a < m; ++a)
        for (const auto& e : Q[a]) norm[a] += e.second * e.second;
    std::vector<std::size_t> anchor;
    for (std::size_t j = 0; j < k; ++j) {
        check(cancel);
        const std::size_t s = std::max_element(norm.begin(), norm.end()) - norm.begin();
        anchor.push_back(s);
        std::vector<double> b(m, 0);
        for (const auto& e : Q[s]) b[e.first] = e.second;
        for (std::size_t l = 0; l < j; ++l) {
            const double* u = &basis[l * m];
            double along = 0;
            for (const auto& e : Q[s]) along += e.second * u[e.first];
            for (std::size_t i = 0; i < m; ++i) b[i] -= along * u[i];
        }
        double length2 = 0;
        for (double v : b) length2 += v * v;
        for (double& v : b) v /= std::sqrt(length2);
        basis.insert(basis.end(), b.begin(), b.end());
        for (std::size_t a = 0; a < m; ++a) {
            double along = 0;
            for (const auto& e : Q[a]) along += e.second * b[e.first];
            norm[a] -= along * along;
        }
        for (std::size_t used : anchor) norm[used] = 0;
    }

    // each word as a mixture of the anchor words: the exact solution of the least squares problem on the simplex, as
    // stm with recoverEG = FALSE. (stm's default approximates it by exponentiated gradient steps that mostly do not
    // settle, so that its result can change with the last bit of the input.)
    std::vector<double> X(k * m, 0), XtX(k * k, 0);
    for (std::size_t j = 0; j < k; ++j)
        for (const auto& e : Q[anchor[j]]) X[j * m + e.first] = e.second;
    for (std::size_t i = 0; i < k; ++i)
        for (std::size_t j = 0; j < k; ++j)
            for (std::size_t w = 0; w < m; ++w) XtX[i * k + j] += X[i * m + w] * X[j * m + w];
    std::vector<std::int64_t> is_anchor(m, -1);
    for (std::size_t j = 0; j < k; ++j) is_anchor[anchor[j]] = static_cast<std::int64_t>(j);
    std::vector<double> mix(m * k, 0);
    check(cancel);
    parts(m, threads, [&](std::size_t, std::size_t from, std::size_t to) {
        std::vector<double> y(k);
        for (std::size_t w = from; w < to; ++w) {
            if (is_anchor[w] >= 0) {
                mix[w * k + is_anchor[w]] = 1;
                continue;
            }
            for (std::size_t j = 0; j < k; ++j) {
                double s = 0;
                for (const auto& e : Q[w]) s += e.second * X[j * m + e.first];
                y[j] = s;
            }
            const std::vector<double> a = simplex_fit(XtX, y);
            for (std::size_t j = 0; j < k; ++j)
                mix[w * k + j] = a[j] <= 0 ? std::numeric_limits<double>::epsilon() : a[j];
        }
    });
    std::vector<double> beta(k * V, 0);
    for (std::size_t j = 0; j < k; ++j) {
        double s = 0;
        for (std::size_t w = 0; w < m; ++w) s += mix[w * k + j] * wprob[w];
        for (std::size_t w = 0; w < m; ++w) beta[j * V + word[w]] = mix[w * k + j] * wprob[w] / s;
    }
    if (subset) {  // the words left out get a little weight
        for (double& v : beta) v += .001 / V;
        normalise_rows(beta, k, V);
    }
    return beta;
}

Model fit(const Corpus& c, const std::vector<double>& x, std::size_t p, const Options& options, const Cancel& cancel) {
    if (options.k < 2) throw std::runtime_error("at least 2 topics are needed");
    if (c.docs() < 2) throw std::runtime_error("at least 2 documents are needed");
    return options.lda ? fit_lda(c, options, cancel) : fit_stm(c, x, p, options, cancel);
}

Words describe(const Corpus& c, const Model& m, std::size_t top) {
    const std::size_t k = m.k, V = c.terms, docs = c.docs();
    std::vector<double> counts(V, 0), logbeta(k * V), lse(V), mean(V, 0);
    for (std::size_t i = 0; i < c.term.size(); ++i) counts[c.term[i]] += c.count[i];
    const double all = std::accumulate(counts.begin(), counts.end(), 0.0);
    for (std::size_t i = 0; i < k * V; ++i) logbeta[i] = std::max(std::log(m.beta[i]), -1000.0);
    for (std::size_t w = 0; w < V; ++w) {
        double high = -std::numeric_limits<double>::infinity(), s = 0;
        for (std::size_t j = 0; j < k; ++j) high = std::max(high, logbeta[j * V + w]);
        for (std::size_t j = 0; j < k; ++j) {
            s += std::exp(logbeta[j * V + w] - high);
            mean[w] += logbeta[j * V + w] / k;
        }
        lse[w] = high + std::log(s);
    }
    // exclusivity of each word, shrunk towards uniform by a James-Stein estimate (for FREX)
    std::vector<double> shrunk(k * V), share(k * V);
    std::vector<double> prob(k);
    for (std::size_t w = 0; w < V; ++w) {
        for (std::size_t j = 0; j < k; ++j) prob[j] = std::exp(logbeta[j * V + w] - lse[w]);
        double lambda = 1;
        if (counts[w] > 1) {
            double var = 0, deviation = 0;
            for (double v : prob) {
                var += v * (1 - v) / (counts[w] - 1);
                deviation += (v - 1.0 / k) * (v - 1.0 / k);
            }
            lambda = deviation == 0 ? 0 : std::min(1.0, std::max(0.0, var / deviation));
        }
        for (std::size_t j = 0; j < k; ++j)
            shrunk[j * V + w] = std::max(std::log(lambda / k + (1 - lambda) * prob[j]), -1000.0);
        double s = 0;
        for (std::size_t j = 0; j < k; ++j) s += std::exp(logbeta[j * V + w]);
        for (std::size_t j = 0; j < k; ++j) share[j * V + w] = std::exp(logbeta[j * V + w]) / s;
    }
    Words out;
    std::vector<std::vector<std::uint32_t>> first10(k);
    std::vector<double> row(V), other(V), x(V);
    for (std::size_t j = 0; j < k; ++j) {
        row.assign(&logbeta[j * V], &logbeta[j * V] + V);
        out.prob.push_back(best(row, top));
        first10[j] = best(row, 10);
        for (std::size_t w = 0; w < V; ++w) x[w] = row[w] - (std::log(counts[w]) - std::log(all));
        out.lift.push_back(best(x, top));
        for (std::size_t w = 0; w < V; ++w) x[w] = std::exp(row[w]) * (row[w] - mean[w]);
        out.score.push_back(best(x, top));
        other.assign(&shrunk[j * V], &shrunk[j * V] + V);
        const std::vector<double> freq = ranks(row), excl = ranks(other);
        for (std::size_t w = 0; w < V; ++w) x[w] = 1 / (.5 / (freq[w] / V) + .5 / (excl[w] / V));
        out.frex.push_back(best(x, top));
        // exclusivity (FREX at weight .7 over the 10 most probable words)
        other.assign(&share[j * V], &share[j * V] + V);
        for (std::size_t w = 0; w < V; ++w) row[w] = std::exp(row[w]);
        const std::vector<double> fr = ranks(row), ex = ranks(other);
        double s = 0;
        for (std::uint32_t w : first10[j]) s += 1 / (.7 / (ex[w] / V) + .3 / (fr[w] / V));
        out.exclusivity.push_back(s);
    }
    // semantic coherence: how often the top words of a topic share a document
    std::vector<std::int64_t> at(V, -1);
    std::vector<std::uint32_t> list;
    for (std::size_t j = 0; j < k; ++j)
        for (std::uint32_t w : first10[j])
            if (at[w] < 0) at[w] = static_cast<std::int64_t>(list.size()), list.push_back(w);
    const std::size_t u = list.size();
    std::vector<double> cross(u * u, 0);
    std::vector<std::size_t> here;
    for (std::size_t d = 0; d < docs; ++d) {
        here.clear();
        for (std::uint64_t i = c.first[d]; i < c.first[d + 1]; ++i)
            if (at[c.term[i]] >= 0) here.push_back(at[c.term[i]]);
        for (std::size_t a : here)
            for (std::size_t b : here) cross[a * u + b] += 1;
    }
    for (std::size_t j = 0; j < k; ++j) {
        double s = 0;
        for (std::uint32_t a : first10[j])
            for (std::uint32_t b : first10[j])
                if (at[a] > at[b]) s += std::log(.01 + cross[at[a] * u + at[b]]) - std::log(cross[at[b] * u + at[b]] + .01);
        out.coherence.push_back(s);
    }
    return out;
}

namespace {
struct Random {
    std::uint64_t state;
    explicit Random(std::uint64_t seed) : state(seed + 0x9E3779B97F4A7C15ull) {}
    std::uint64_t next() {  // splitmix64
        std::uint64_t z = (state += 0x9E3779B97F4A7C15ull);
        z = (z ^ (z >> 30)) * 0xBF58476D1CE4E5B9ull;
        z = (z ^ (z >> 27)) * 0x94D049BB133111EBull;
        return z ^ (z >> 31);
    }
    double uniform() { return (static_cast<double>(next() >> 11) + .5) * 0x1.0p-53; }
    std::size_t below(std::size_t n) { return static_cast<std::size_t>(uniform() * n); }
    double normal() { return std::sqrt(-2 * std::log(uniform())) * std::cos(2 * kPi * uniform()); }
};
}  // namespace

Heldout hold_out(Corpus& c, std::uint64_t seed) {
    Random random(seed);
    const std::size_t docs = c.docs();
    std::vector<std::size_t> order(docs);
    std::iota(order.begin(), order.end(), std::size_t{0});
    for (std::size_t i = 0; i < docs / 10; ++i) std::swap(order[i], order[i + random.below(docs - i)]);
    std::vector<char> chosen(docs, 0);
    for (std::size_t i = 0; i < docs / 10; ++i) chosen[order[i]] = 1;
    Heldout h;
    Corpus left;
    left.terms = h.words.terms = c.terms;
    std::vector<std::uint64_t> remaining(c.terms, 0);
    for (std::uint32_t t : c.term) ++remaining[t];
    for (std::size_t d = 0; d < docs; ++d) {
        std::vector<std::uint64_t> index;
        for (std::uint64_t i = c.first[d]; i < c.first[d + 1]; ++i) index.push_back(i);
        std::vector<char> out(index.size(), 0);
        if (chosen[d] && index.size() > 1) {
            for (std::size_t i = 0; i < index.size() / 2; ++i) {
                std::swap(index[i], index[i + random.below(index.size() - i)]);
                const std::uint64_t at = index[i];
                if (remaining[c.term[at]] > 1) {  // every word stays in the training text somewhere
                    --remaining[c.term[at]];
                    out[at - c.first[d]] = 1;
                }
            }
        }
        bool any = false;
        for (std::uint64_t i = c.first[d]; i < c.first[d + 1]; ++i) {
            Corpus& to = out[i - c.first[d]] ? h.words : left;
            any |= out[i - c.first[d]] != 0;
            to.term.push_back(c.term[i]);
            to.count.push_back(c.count[i]);
        }
        left.first.push_back(left.term.size());
        if (any) {
            h.doc.push_back(d);
            h.words.first.push_back(h.words.term.size());
        }
    }
    c = std::move(left);
    return h;
}

double heldout_likelihood(const Heldout& h, const Model& m, const std::vector<std::uint32_t>& group) {
    double total = 0;
    for (std::size_t i = 0; i < h.doc.size(); ++i) {
        const std::size_t d = h.doc[i];
        double fit = 0, words = 0;
        for (std::uint64_t w = h.words.first[i]; w < h.words.first[i + 1]; ++w) {
            double p = 0;
            for (std::size_t j = 0; j < m.k; ++j)
                p += m.theta[d * m.k + j] * (m.content.empty() || group.empty()
                                                 ? m.beta[j * h.words.terms + h.words.term[w]]
                                                 : m.content[(group[d] * m.k + j) * h.words.terms + h.words.term[w]]);
            fit += h.words.count[w] * std::log(p);
            words += h.words.count[w];
        }
        total += fit / words;
    }
    return h.doc.empty() ? std::numeric_limits<double>::quiet_NaN() : total / h.doc.size();
}

Effects effects(const Model& m, const std::vector<std::size_t>& docs, const std::vector<double>& x, std::size_t p,
                const std::vector<std::size_t>& topics, std::size_t draws, std::uint64_t seed, const Cancel& cancel) {
    const std::size_t k = m.k, n = k - 1, N = docs.size(), T = topics.size(), all = m.mu.size() / n;
    if (N <= p) throw std::runtime_error("fewer documents than coefficients");
    // what is left of sigma after the spread of the documents: the average uncertainty about one of them
    std::vector<double> cov = m.sigma;
    for (std::size_t d = 0; d < all; ++d)
        for (std::size_t a = 0; a < n; ++a)
            for (std::size_t b = 0; b < n; ++b)
                cov[a * n + b] -= (m.eta[d * n + a] - m.mu[d * n + a]) * (m.eta[d * n + b] - m.mu[d * n + b]) / all;
    std::vector<double> u, xx(p * p, 0), r;
    if (!cholesky(cov, n, u)) throw std::runtime_error("the uncertainty of the model cannot be simulated");
    for (std::size_t i = 0; i < N; ++i)
        for (std::size_t a = 0; a < p; ++a)
            for (std::size_t b = 0; b < p; ++b) xx[a * p + b] += x[i * p + a] * x[i * p + b];
    if (!cholesky(xx, p, r)) throw std::runtime_error("the covariates are collinear");
    const std::vector<double> inverse = inverse_from(r, p);
    Random random(seed);
    const std::size_t q = T * p;
    std::vector<double> mean(q, 0), within(q * q, 0), values, theta(k), z(n), y(N * T), b(q);
    for (std::size_t s = 0; s < draws; ++s) {
        check(cancel);
        for (std::size_t i = 0; i < N; ++i) {
            const std::size_t d = docs[i];
            for (double& v : z) v = random.normal();
            double top = 0, sum = 0;
            for (std::size_t a = 0; a < n; ++a) {
                double e = m.eta[d * n + a];
                for (std::size_t l = 0; l <= a; ++l) e += u[l * n + a] * z[l];
                theta[a] = e;
                top = std::max(top, e);
            }
            theta[n] = 0;
            for (double& v : theta) sum += (v = std::exp(v - top));
            for (std::size_t t = 0; t < T; ++t) y[i * T + t] = theta[topics[t]] / sum;
        }
        std::vector<double> xy(q, 0);
        for (std::size_t i = 0; i < N; ++i)
            for (std::size_t t = 0; t < T; ++t)
                for (std::size_t a = 0; a < p; ++a) xy[t * p + a] += x[i * p + a] * y[i * T + t];
        for (std::size_t t = 0; t < T; ++t)
            for (std::size_t a = 0; a < p; ++a) {
                double c = 0;
                for (std::size_t l = 0; l < p; ++l) c += inverse[a * p + l] * xy[t * p + l];
                b[t * p + a] = c;
                mean[t * p + a] += c / draws;
            }
        values.insert(values.end(), b.begin(), b.end());
        std::vector<double> residual(T), ss(T * T, 0);
        for (std::size_t i = 0; i < N; ++i) {
            for (std::size_t t = 0; t < T; ++t) {
                double e = y[i * T + t];
                for (std::size_t a = 0; a < p; ++a) e -= x[i * p + a] * b[t * p + a];
                residual[t] = e;
            }
            for (std::size_t t = 0; t < T; ++t)
                for (std::size_t v = 0; v < T; ++v) ss[t * T + v] += residual[t] * residual[v];
        }
        for (std::size_t t = 0; t < T; ++t)
            for (std::size_t v = 0; v < T; ++v)
                for (std::size_t a = 0; a < p; ++a)
                    for (std::size_t c = 0; c < p; ++c)
                        within[(t * p + a) * q + v * p + c] += ss[t * T + v] / (N - p) * inverse[a * p + c] / draws;
    }
    Effects out;
    out.b = mean;
    out.v = within;
    if (draws > 1)
        for (std::size_t s = 0; s < draws; ++s)
            for (std::size_t a = 0; a < q; ++a)
                for (std::size_t c = 0; c < q; ++c)
                    out.v[a * q + c] += (values[s * q + a] - mean[a]) * (values[s * q + c] - mean[c]) / (draws - 1);
    return out;
}

}  // namespace stm
}  // namespace tx
