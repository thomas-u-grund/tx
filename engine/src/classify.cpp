#include "tx/classify.hpp"

#include <algorithm>
#include <atomic>
#include <cmath>
#include <cstring>
#include <fstream>
#include <limits>
#include <numeric>
#include <random>
#include <stdexcept>
#include <thread>

namespace tx::classify {
namespace {

// The features of the documents, by rows.
struct Matrix {
    std::size_t rows = 0, cols = 0;
    std::vector<std::uint64_t> first{0};
    std::vector<std::uint32_t> col;
    std::vector<double> value;
};

double normal_quantile(double p) {  // Acklam's approximation, refined by one Halley step
    static const double a[] = {-3.969683028665376e+01, 2.209460984245205e+02, -2.759285104469687e+02,
                               1.383577518672690e+02, -3.066479806614716e+01, 2.506628277459239e+00};
    static const double b[] = {-5.447609879822406e+01, 1.615858368580409e+02, -1.556989798598866e+02,
                               6.680131188771972e+01, -1.328068155288572e+01};
    static const double c[] = {-7.784894002430293e-03, -3.223964580411365e-01, -2.400758277161838e+00,
                               -2.549732539343734e+00, 4.374664141464968e+00, 2.938163982698783e+00};
    static const double d[] = {7.784695709041462e-03, 3.224671290700398e-01, 2.445134137142996e+00,
                               3.754408661907416e+00};
    double x;
    if (p < 0.02425 || p > 1 - 0.02425) {
        const double q = std::sqrt(-2 * std::log(p < 0.5 ? p : 1 - p));
        x = (((((c[0] * q + c[1]) * q + c[2]) * q + c[3]) * q + c[4]) * q + c[5]) /
            ((((d[0] * q + d[1]) * q + d[2]) * q + d[3]) * q + 1);
        if (p > 0.5) x = -x;
    } else {
        const double q = p - 0.5, r = q * q;
        x = (((((a[0] * r + a[1]) * r + a[2]) * r + a[3]) * r + a[4]) * r + a[5]) * q /
            (((((b[0] * r + b[1]) * r + b[2]) * r + b[3]) * r + b[4]) * r + 1);
    }
    const double e = 0.5 * std::erfc(-x / std::sqrt(2.0)) - p, u = e * std::sqrt(2 * 3.141592653589793) * std::exp(x * x / 2);
    return x - u / (1 + x * u / 2);
}

std::vector<double> word_scale(const Corpus& c, const std::vector<std::uint32_t>& y, std::size_t classes, Weight w) {
    std::vector<double> scale(c.terms, 1);
    if (w == Weight::tfidf) {
        std::vector<double> df(c.terms, 0);
        for (std::size_t i = 0; i < c.term.size(); ++i)
            if (c.count[i] > 0) ++df[c.term[i]];
        for (std::size_t t = 0; t < c.terms; ++t) scale[t] = df[t] > 0 ? std::log10(c.docs() / df[t]) : 0;
    } else if (w == Weight::bns) {
        std::vector<double> size(classes, 0), in(classes * c.terms, 0), all(c.terms, 0);
        for (std::size_t d = 0; d < c.docs(); ++d) {
            ++size[y[d]];
            for (std::uint64_t i = c.first[d]; i < c.first[d + 1]; ++i)
                if (c.count[i] > 0) ++in[y[d] * c.terms + c.term[i]], ++all[c.term[i]];
        }
        auto clip = [](double p) { return std::min(std::max(p, 0.0005), 0.9995); };
        for (std::size_t t = 0; t < c.terms; ++t) {
            double best = 0;
            for (std::size_t k = 0; k < classes; ++k) {
                const double others = c.docs() - size[k];
                if (size[k] == 0 || others == 0) continue;
                const double tpr = clip(in[k * c.terms + t] / size[k]), fpr = clip((all[t] - in[k * c.terms + t]) / others);
                best = std::max(best, std::fabs(normal_quantile(tpr) - normal_quantile(fpr)));
            }
            scale[t] = best;
        }
    }
    return scale;
}

Matrix features(const Corpus& c, const Options& o, const std::vector<double>& scale) {
    Matrix x;
    x.rows = c.docs();
    x.cols = c.terms;
    for (std::size_t d = 0; d < c.docs(); ++d) {
        double total = 0;
        for (std::uint64_t i = c.first[d]; i < c.first[d + 1]; ++i) total += c.count[i];
        const std::size_t begin = x.value.size();
        for (std::uint64_t i = c.first[d]; i < c.first[d + 1]; ++i) {
            const double n = c.count[i];
            if (n <= 0) continue;
            double v = n;
            switch (o.weight) {
                case Weight::count: break;
                case Weight::prop: v = n / total; break;
                case Weight::binary: v = 1; break;
                case Weight::logcount: v = 1 + std::log10(n); break;
                case Weight::tfidf: v = n * scale[c.term[i]]; break;
                case Weight::bns: v = scale[c.term[i]]; break;
            }
            if (v != 0) x.col.push_back(c.term[i]), x.value.push_back(v);
        }
        if (o.unit) {
            double s = 0;
            for (std::size_t i = begin; i < x.value.size(); ++i) s += x.value[i] * x.value[i];
            if (s > 0)
                for (std::size_t i = begin; i < x.value.size(); ++i) x.value[i] /= std::sqrt(s);
        }
        x.first.push_back(x.col.size());
    }
    return x;
}

// --- linear models by Newton's method with conjugate gradients ---------------------------------------------------

double dot(const std::vector<double>& a, const std::vector<double>& b) {
    return std::inner_product(a.begin(), a.end(), b.begin(), 0.0);
}

// Objective: value and gradient at p; hessian(v) multiplies by the (generalised) Hessian at the last point evaluated.
struct Objective {
    virtual double value(const std::vector<double>& p, std::vector<double>& gradient) = 0;
    virtual void hessian(const std::vector<double>& v, std::vector<double>& out) const = 0;
    virtual ~Objective() = default;
};

void minimise(Objective& f, std::vector<double>& p, const Cancel& cancel) {
    const std::size_t n = p.size();
    std::vector<double> g(n), s(n), r(n), d(n), hd(n), q(n), gq(n);
    double value = f.value(p, g);
    const double start = std::sqrt(dot(g, g));
    for (int iteration = 0; iteration < 200; ++iteration) {
        const double norm = std::sqrt(dot(g, g));
        if (norm <= 1e-10 * std::max(1.0, start)) return;
        if (cancel && cancel()) throw Stopped{};
        std::fill(s.begin(), s.end(), 0.0);
        for (std::size_t i = 0; i < n; ++i) r[i] = d[i] = -g[i];
        double rr = dot(r, r);
        const double enough = std::min(0.1, std::sqrt(norm)) * norm;
        for (int k = 0; k < 500 && std::sqrt(rr) > enough; ++k) {
            f.hessian(d, hd);
            const double curvature = dot(d, hd);
            if (curvature <= 0) break;
            const double a = rr / curvature;
            for (std::size_t i = 0; i < n; ++i) s[i] += a * d[i], r[i] -= a * hd[i];
            const double next = dot(r, r);
            for (std::size_t i = 0; i < n; ++i) d[i] = r[i] + next / rr * d[i];
            rr = next;
        }
        double slope = dot(g, s);
        if (slope >= 0) {
            for (std::size_t i = 0; i < n; ++i) s[i] = -g[i];
            slope = -norm * norm;
        }
        double step = 1;
        bool moved = false;
        for (int halving = 0; halving < 60 && !moved; ++halving, step /= 2) {
            for (std::size_t i = 0; i < n; ++i) q[i] = p[i] + step * s[i];
            const double trial = f.value(q, gq);
            // near the minimum the fall is lost in rounding; then the gradient decides
            if (trial <= value + 1e-4 * step * slope ||
                (trial <= value + 1e-12 * std::fabs(value) && std::sqrt(dot(gq, gq)) < norm)) {
                p = q, g = gq, value = trial, moved = true;
            }
        }
        if (!moved) {
            f.value(p, g);
            return;
        }
    }
}

void times(const Matrix& x, const double* w, double b, std::vector<double>& out) {
    for (std::size_t d = 0; d < x.rows; ++d) {
        double s = b;
        for (std::uint64_t i = x.first[d]; i < x.first[d + 1]; ++i) s += w[x.col[i]] * x.value[i];
        out[d] = s;
    }
}
void add_row(const Matrix& x, std::size_t d, double a, double* w) {
    for (std::uint64_t i = x.first[d]; i < x.first[d + 1]; ++i) w[x.col[i]] += a * x.value[i];
}

// Parameters: cols weights and the intercept, per row of weights (one for two classes, else one per class).
struct Logistic : Objective {
    const Matrix& x;
    const std::vector<std::uint32_t>& y;
    std::size_t rows;
    double lambda;
    std::vector<double> prob;
    Logistic(const Matrix& x_, const std::vector<std::uint32_t>& y_, std::size_t classes, double lambda_)
        : x(x_), y(y_), rows(classes == 2 ? 1 : classes), lambda(lambda_), prob(rows * x_.rows) {}
    double value(const std::vector<double>& p, std::vector<double>& g) override {
        const std::size_t n = x.cols + 1;
        double total = 0;
        std::fill(g.begin(), g.end(), 0.0);
        std::vector<std::vector<double>> f(rows, std::vector<double>(x.rows));
        for (std::size_t k = 0; k < rows; ++k) {
            times(x, p.data() + k * n, p[k * n + x.cols], f[k]);
            for (std::size_t j = 0; j < x.cols; ++j) {
                total += 0.5 * lambda * p[k * n + j] * p[k * n + j];
                g[k * n + j] = lambda * p[k * n + j];
            }
        }
        for (std::size_t d = 0; d < x.rows; ++d) {
            if (rows == 1) {
                const double z = f[0][d], t = y[d] == 1 ? 1 : 0;
                const double pr = z >= 0 ? 1 / (1 + std::exp(-z)) : std::exp(z) / (1 + std::exp(z));
                total += std::max(z, 0.0) - t * z + std::log1p(std::exp(-std::fabs(z)));
                prob[d] = pr;
                add_row(x, d, pr - t, g.data());
                g[x.cols] += pr - t;
                continue;
            }
            double top = f[0][d], sum = 0;
            for (std::size_t k = 1; k < rows; ++k) top = std::max(top, f[k][d]);
            for (std::size_t k = 0; k < rows; ++k) sum += std::exp(f[k][d] - top);
            total += top + std::log(sum) - f[y[d]][d];
            for (std::size_t k = 0; k < rows; ++k) {
                const double pr = std::exp(f[k][d] - top) / sum, e = pr - (y[d] == k ? 1 : 0);
                prob[k * x.rows + d] = pr;
                add_row(x, d, e, g.data() + k * n);
                g[k * n + x.cols] += e;
            }
        }
        // Adding a constant to every intercept changes nothing; hold their sum at zero.
        if (rows > 1) {
            double s = 0;
            for (std::size_t k = 0; k < rows; ++k) s += p[k * n + x.cols];
            total += 0.5 * s * s;
            for (std::size_t k = 0; k < rows; ++k) g[k * n + x.cols] += s;
        }
        return total;
    }
    void hessian(const std::vector<double>& v, std::vector<double>& out) const override {
        const std::size_t n = x.cols + 1;
        std::vector<std::vector<double>> z(rows, std::vector<double>(x.rows));
        std::fill(out.begin(), out.end(), 0.0);
        for (std::size_t k = 0; k < rows; ++k) {
            times(x, v.data() + k * n, v[k * n + x.cols], z[k]);
            for (std::size_t j = 0; j < x.cols; ++j) out[k * n + j] = lambda * v[k * n + j];
        }
        for (std::size_t d = 0; d < x.rows; ++d) {
            double mean = 0;
            if (rows > 1)
                for (std::size_t k = 0; k < rows; ++k) mean += prob[k * x.rows + d] * z[k][d];
            for (std::size_t k = 0; k < rows; ++k) {
                const double pr = prob[k * x.rows + d];
                const double e = rows == 1 ? pr * (1 - pr) * z[0][d] : pr * (z[k][d] - mean);
                add_row(x, d, e, out.data() + k * n);
                out[k * n + x.cols] += e;
            }
        }
        if (rows > 1) {
            double s = 0;
            for (std::size_t k = 0; k < rows; ++k) s += v[k * n + x.cols];
            for (std::size_t k = 0; k < rows; ++k) out[k * n + x.cols] += s;
        }
    }
};

struct Hinge : Objective {
    const Matrix& x;
    std::vector<double> sign, f, z;
    std::vector<char> active;
    double cost;
    Hinge(const Matrix& x_, const std::vector<std::uint32_t>& y, std::uint32_t positive, double cost_)
        : x(x_), sign(x_.rows), f(x_.rows), z(x_.rows), active(x_.rows), cost(cost_) {
        for (std::size_t d = 0; d < x.rows; ++d) sign[d] = y[d] == positive ? 1 : -1;
    }
    double value(const std::vector<double>& p, std::vector<double>& g) override {
        times(x, p.data(), p[x.cols], f);
        double total = 0.5 * dot(p, p);
        g = p;
        for (std::size_t d = 0; d < x.rows; ++d) {
            const double miss = 1 - sign[d] * f[d];
            active[d] = miss > 0;
            if (miss <= 0) continue;
            total += cost * miss * miss;
            const double e = -2 * cost * miss * sign[d];
            add_row(x, d, e, g.data());
            g[x.cols] += e;
        }
        return total;
    }
    void hessian(const std::vector<double>& v, std::vector<double>& out) const override {
        out = v;
        for (std::size_t d = 0; d < x.rows; ++d) {
            if (!active[d]) continue;
            double s = v[x.cols];
            for (std::uint64_t i = x.first[d]; i < x.first[d + 1]; ++i) s += v[x.col[i]] * x.value[i];
            add_row(x, d, 2 * cost * s, out.data());
            out[x.cols] += 2 * cost * s;
        }
    }
};

// --- elastic net ---------------------------------------------------------------------------------------------------
// Summed log loss + lambda * (alpha |w|_1 + (1 - alpha)/2 |w|^2), intercepts free: cyclic coordinate descent on a
// quadratic approximation, one class at a time, with a line search.
void elastic_net(const Matrix& x, const std::vector<std::uint32_t>& y, std::size_t classes, double lambda, double alpha,
                 std::vector<double>& weight, std::vector<double>& offset, const Cancel& cancel) {
    const std::size_t n = x.rows, p = x.cols, rows = classes == 2 ? 1 : classes;
    std::vector<std::vector<std::pair<std::uint32_t, double>>> by(p);
    for (std::size_t d = 0; d < n; ++d)
        for (std::uint64_t i = x.first[d]; i < x.first[d + 1]; ++i)
            by[x.col[i]].push_back({static_cast<std::uint32_t>(d), x.value[i]});
    weight.assign(rows * p, 0);
    offset.assign(rows, 0);
    std::vector<double> f(rows * n, 0);
    const double l1 = lambda * alpha, l2 = lambda * (1 - alpha);
    auto loss = [&] {
        double total = 0;
        for (std::size_t d = 0; d < n; ++d) {
            if (rows == 1) {
                const double z = f[d];
                total += std::max(z, 0.0) - (y[d] == 1 ? z : 0) + std::log1p(std::exp(-std::fabs(z)));
            } else {
                double top = f[d], sum = 0;
                for (std::size_t k = 1; k < rows; ++k) top = std::max(top, f[k * n + d]);
                for (std::size_t k = 0; k < rows; ++k) sum += std::exp(f[k * n + d] - top);
                total += top + std::log(sum) - f[y[d] * n + d];
            }
        }
        for (double w : weight) total += l1 * std::fabs(w) + 0.5 * l2 * w * w;
        return total;
    };
    std::vector<double> h(n), r(n), step(n), trial(p), saved(n);
    double value = loss();
    for (int outer = 0; outer < 500; ++outer) {
        const double before = value;
        for (std::size_t k = 0; k < rows; ++k) {
            if (cancel && cancel()) throw Stopped{};
            double* fk = f.data() + k * n;
            for (std::size_t d = 0; d < n; ++d) {
                double pr;
                if (rows == 1) {
                    pr = 1 / (1 + std::exp(-fk[d]));
                } else {
                    double top = f[d], sum = 0;
                    for (std::size_t a = 1; a < rows; ++a) top = std::max(top, f[a * n + d]);
                    for (std::size_t a = 0; a < rows; ++a) sum += std::exp(f[a * n + d] - top);
                    pr = std::exp(fk[d] - top) / sum;
                }
                h[d] = std::max(pr * (1 - pr), 1e-5);
                r[d] = ((y[d] == (rows == 1 ? 1 : k) ? 1 : 0) - pr) / h[d];
                step[d] = 0;
            }
            double* w = weight.data() + k * p;
            trial.assign(w, w + p);
            double b = offset[k];
            for (int pass = 0; pass < 1000; ++pass) {
                double moved = 0;
                double g = 0, total = 0;
                for (std::size_t d = 0; d < n; ++d) g += h[d] * r[d], total += h[d];
                const double db = g / total;
                b += db;
                for (std::size_t d = 0; d < n; ++d) r[d] -= db, step[d] += db;
                moved = total * db * db;
                for (std::size_t j = 0; j < p; ++j) {
                    double gj = 0, hj = 0;
                    for (const auto& e : by[j]) gj += h[e.first] * r[e.first] * e.second, hj += h[e.first] * e.second * e.second;
                    if (hj + l2 <= 0) continue;
                    const double u = gj + hj * trial[j];
                    const double next = (u > l1 ? u - l1 : u < -l1 ? u + l1 : 0) / (hj + l2);
                    const double delta = next - trial[j];
                    if (delta == 0) continue;
                    trial[j] = next;
                    for (const auto& e : by[j]) r[e.first] -= delta * e.second, step[e.first] += delta * e.second;
                    moved = std::max(moved, (hj + l2) * delta * delta);
                }
                if (moved < 1e-14) break;
            }
            saved.assign(fk, fk + n);
            const std::vector<double> old(w, w + p);
            const double old_b = offset[k];
            double size = 1;
            for (int halving = 0; halving < 40; ++halving, size /= 2) {
                for (std::size_t j = 0; j < p; ++j) w[j] = old[j] + size * (trial[j] - old[j]);
                offset[k] = old_b + size * (b - old_b);
                for (std::size_t d = 0; d < n; ++d) fk[d] = saved[d] + size * step[d];
                const double now = loss();
                if (now <= value + 1e-12 * std::fabs(value)) {
                    value = now;
                    break;
                }
                if (halving == 39) {
                    std::copy(old.begin(), old.end(), w);
                    offset[k] = old_b;
                    std::copy(saved.begin(), saved.end(), fk);
                }
            }
        }
        if (rows > 1) {
            // The same number added to a word's weights in every class leaves the fit; take the one with least penalty.
            std::vector<double> v(rows);
            for (std::size_t j = 0; j < p; ++j) {
                for (std::size_t k = 0; k < rows; ++k) v[k] = weight[k * p + j];
                std::sort(v.begin(), v.end());
                double low = v.front(), high = v.back();
                for (int i = 0; i < 80 && high > low; ++i) {
                    const double c = 0.5 * (low + high);
                    double slope = 0;  // of the penalty in the number taken away
                    for (double b : v) slope += -l1 * (b > c ? 1 : b < c ? -1 : 0) - l2 * (b - c);
                    (slope > 0 ? high : low) = c;
                }
                double c = 0.5 * (low + high);
                for (double b : v)
                    if (std::fabs(b - c) < 1e-9) c = b;  // exactly zero stays exactly zero
                for (std::size_t k = 0; k < rows; ++k) weight[k * p + j] -= c;
                for (const auto& e : by[j])
                    for (std::size_t k = 0; k < rows; ++k) f[k * n + e.first] -= c * e.second;
            }
            value = loss();
        }
        if (before - value <= 1e-13 * std::fabs(value)) break;
    }
    if (rows > 1) {
        const double mean = std::accumulate(offset.begin(), offset.end(), 0.0) / rows;
        for (double& b : offset) b -= mean;
    }
}

// --- boosted trees ---------------------------------------------------------------------------------------------------
// Gradient boosting with second derivatives and exact splits, as XGBoost (Chen and Guestrin 2016) on a dense matrix:
// a word not in a document counts as 0.
struct Booster {
    const Matrix& x;
    const Options& o;
    const std::vector<double>&g, &h;
    std::vector<std::vector<std::pair<double, std::uint32_t>>> seen;  // nonzero values and documents by word
    std::vector<std::uint32_t> present;
    std::vector<double>& importance;
    std::vector<Node> nodes;
    std::vector<double>& margin;  // gets the leaf values of the documents

    std::int32_t grow(std::vector<std::uint32_t>& docs, std::size_t level) {
        const std::int32_t at = static_cast<std::int32_t>(nodes.size());
        nodes.push_back({});
        double G = 0, H = 0;
        for (std::uint32_t d : docs) G += g[d], H += h[d];
        auto leaf = [&] {
            // step and leaf in single precision, as XGBoost stores them
            nodes[at].threshold = static_cast<float>(o.eta) * static_cast<float>(-G / (H + o.shrink));
            for (std::uint32_t d : docs) margin[d] += nodes[at].threshold;
            return at;
        };
        if (level >= (o.depth ? o.depth : 6) || docs.size() < 2) return leaf();
        present.clear();
        for (std::uint32_t d : docs)
            for (std::uint64_t i = x.first[d]; i < x.first[d + 1]; ++i) {
                if (seen[x.col[i]].empty()) present.push_back(x.col[i]);
                seen[x.col[i]].push_back({x.value[i], d});
            }
        std::sort(present.begin(), present.end());
        const double whole = G * G / (H + o.shrink);
        // gains are compared in single precision, as XGBoost does, so that equal splits are settled the same way
        float best = 1e-6f;
        double threshold = 0;
        std::int64_t word = -1;
        for (std::uint32_t j : present) {
            auto& v = seen[j];
            std::sort(v.begin(), v.end());
            double gz = G, hz = H;
            for (const auto& e : v) gz -= g[e.second], hz -= h[e.second];
            bool zero_in = v.size() == docs.size();
            double gl = 0, hl = 0, previous = 0;
            std::size_t next = 0, taken = 0;
            auto consider = [&](double value) {
                if (taken && value > previous && hl >= o.minweight && H - hl >= o.minweight) {
                    const float gain = static_cast<float>(gl * gl / (hl + o.shrink) + (G - gl) * (G - gl) / (H - hl + o.shrink)) -
                                       static_cast<float>(whole);
                    if (gain > best) best = gain, word = j, threshold = previous + (value - previous) / 2;
                }
            };
            while (next < v.size() || !zero_in) {
                if (!zero_in && (next == v.size() || v[next].first > 0)) {
                    consider(0);
                    gl += gz, hl += hz, previous = 0, zero_in = true, ++taken;
                    continue;
                }
                const double value = v[next].first;
                consider(value);
                gl += g[v[next].second], hl += h[v[next].second], ++next, ++taken, previous = value;
            }
            v.clear();
        }
        if (word < 0) return leaf();
        std::vector<std::uint32_t> low, high;
        for (std::uint32_t d : docs) {
            double value = 0;
            for (std::uint64_t i = x.first[d]; i < x.first[d + 1]; ++i)
                if (x.col[i] == word) value = x.value[i];
            (value < threshold ? low : high).push_back(d);
        }
        importance[word] += best;
        docs.clear();
        docs.shrink_to_fit();
        const std::int32_t l = grow(low, level + 1);
        const std::int32_t r = grow(high, level + 1);
        nodes[at].word = static_cast<std::int32_t>(word);
        nodes[at].threshold = threshold;
        nodes[at].left = l;
        nodes[at].right = r;
        return at;
    }
};

void boost(const Matrix& x, const std::vector<std::uint32_t>& y, Model& m, const Cancel& cancel) {
    const Options& o = m.options;
    const std::size_t n = x.rows, rows = m.classes == 2 ? 1 : m.classes, rounds = static_cast<std::size_t>(o.tune);
    std::vector<double> margin(rows * n, 0), g(n), h(n), now(n);
    m.importance.assign(x.cols, 0);
    std::vector<std::vector<std::pair<double, std::uint32_t>>> seen(x.cols);
    for (std::size_t round = 0; round < rounds; ++round) {
        if (cancel && cancel()) throw Stopped{};
        const std::vector<double> before = margin;
        for (std::size_t k = 0; k < rows; ++k) {
            for (std::size_t d = 0; d < n; ++d) {
                if (rows == 1) {
                    const float q = 1.0f / (1.0f + std::exp(-static_cast<float>(before[d])));
                    g[d] = q - (y[d] == 1 ? 1.0f : 0.0f), h[d] = std::max(q * (1.0f - q), 1e-16f);
                } else {
                    float top = static_cast<float>(before[d]);
                    for (std::size_t a = 1; a < rows; ++a) top = std::max(top, static_cast<float>(before[a * n + d]));
                    double sum = 0;
                    for (std::size_t a = 0; a < rows; ++a) sum += std::exp(static_cast<float>(before[a * n + d]) - top);
                    const float q = std::exp(static_cast<float>(before[k * n + d]) - top) / static_cast<float>(sum);
                    g[d] = q - (y[d] == k ? 1.0f : 0.0f), h[d] = std::max(2.0f * q * (1.0f - q), 1e-16f);
                }
            }
            std::fill(now.begin(), now.end(), 0.0);
            Booster b{x, o, g, h, std::move(seen), {}, m.importance, {}, now};
            std::vector<std::uint32_t> docs(n);
            std::iota(docs.begin(), docs.end(), 0u);
            b.grow(docs, 0);
            seen = std::move(b.seen);
            m.forest.push_back(std::move(b.nodes));
            for (std::size_t d = 0; d < n; ++d)
                margin[k * n + d] = static_cast<float>(static_cast<float>(margin[k * n + d]) + static_cast<float>(now[d]));
        }
    }
}

// --- forest -------------------------------------------------------------------------------------------------------

struct Grower {
    const Matrix& x;
    const std::vector<std::uint32_t>& y;
    std::size_t classes, mtry, leaf, depth;
    std::mt19937_64 random;
    std::vector<std::int32_t> slot;                                   // word -> place among those tried, or -1
    std::vector<std::uint32_t> words;                                 // for drawing
    std::vector<std::vector<std::pair<double, std::uint32_t>>> seen;  // nonzero values and classes by tried word
    std::vector<double> importance;
    std::vector<Node> nodes;

    std::size_t below(std::size_t n) {  // the same on every platform, unlike uniform_int_distribution
        const std::uint64_t limit = std::numeric_limits<std::uint64_t>::max() - std::numeric_limits<std::uint64_t>::max() % n;
        std::uint64_t r = random();
        while (r >= limit) r = random();
        return static_cast<std::size_t>(r % n);
    }

    std::int32_t grow(std::vector<std::uint32_t>& docs, std::size_t level) {
        const std::int32_t at = static_cast<std::int32_t>(nodes.size());
        nodes.push_back({});
        std::vector<double> total(classes, 0);
        for (std::uint32_t d : docs) ++total[y[d]];
        nodes[at].label = static_cast<std::int32_t>(std::max_element(total.begin(), total.end()) - total.begin());
        const double n = static_cast<double>(docs.size());
        double squares = 0;
        for (double t : total) squares += t * t;
        const double impurity = n - squares / n;  // n times the gini index
        if (impurity <= 1e-12 || docs.size() < 2 * leaf || (depth && level >= depth)) return at;

        std::vector<std::uint32_t> tried(mtry);
        for (std::size_t i = 0; i < mtry; ++i) {
            std::swap(words[i], words[i + (mtry < words.size() ? below(words.size() - i) : 0)]);
            tried[i] = words[i];
            slot[words[i]] = static_cast<std::int32_t>(i);
        }
        if (seen.size() < mtry) seen.resize(mtry);
        for (std::size_t i = 0; i < mtry; ++i) seen[i].clear();
        for (std::uint32_t d : docs)
            for (std::uint64_t i = x.first[d]; i < x.first[d + 1]; ++i)
                if (slot[x.col[i]] >= 0) seen[slot[x.col[i]]].push_back({x.value[i], y[d]});

        double best = impurity - 1e-12, threshold = 0;
        std::int64_t word = -1;
        std::vector<double> left(classes), zero(classes);
        for (std::size_t i = 0; i < mtry; ++i) {
            auto& v = seen[i];
            if (v.empty()) continue;
            std::sort(v.begin(), v.end());
            zero = total;
            for (const auto& e : v) --zero[e.second];
            const double zeros = n - static_cast<double>(v.size());
            std::fill(left.begin(), left.end(), 0.0);
            double nl = 0, previous = 0;
            bool zero_in = zeros == 0;
            std::size_t next = 0;
            auto consider = [&](double value) {
                if (nl >= leaf && n - nl >= leaf && value > previous) {
                    double a = 0, b = 0;
                    for (std::size_t k = 0; k < classes; ++k)
                        a += left[k] * left[k], b += (total[k] - left[k]) * (total[k] - left[k]);
                    const double score = nl - a / nl + (n - nl) - b / (n - nl);
                    if (score < best) best = score, word = tried[i], threshold = previous + (value - previous) / 2;
                }
            };
            while (next < v.size() || !zero_in) {
                if (!zero_in && (next == v.size() || v[next].first > 0)) {
                    consider(0);
                    for (std::size_t k = 0; k < classes; ++k) left[k] += zero[k];
                    nl += zeros, previous = 0, zero_in = true;
                    continue;
                }
                const double value = v[next].first;
                consider(value);
                ++left[v[next].second];
                ++nl, ++next, previous = value;
            }
        }
        for (std::uint32_t w : tried) slot[w] = -1;
        if (word < 0) return at;

        std::vector<std::uint32_t> low, high;
        for (std::uint32_t d : docs) {
            double v = 0;
            for (std::uint64_t i = x.first[d]; i < x.first[d + 1]; ++i)
                if (x.col[i] == word) v = x.value[i];
            (v <= threshold ? low : high).push_back(d);
        }
        importance[word] += impurity - best;
        docs.clear();
        docs.shrink_to_fit();
        const std::int32_t l = grow(low, level + 1);
        const std::int32_t r = grow(high, level + 1);
        nodes[at].word = static_cast<std::int32_t>(word);
        nodes[at].threshold = threshold;
        nodes[at].left = l;
        nodes[at].right = r;
        return at;
    }
};

std::uint32_t follow(const std::vector<Node>& tree, const std::vector<double>& row) {
    std::size_t at = 0;
    while (tree[at].word >= 0) at = row[tree[at].word] <= tree[at].threshold ? tree[at].left : tree[at].right;
    return static_cast<std::uint32_t>(tree[at].label);
}

void grow_forest(const Matrix& x, const std::vector<std::uint32_t>& y, Model& m, const Cancel& cancel) {
    const Options& o = m.options;
    std::size_t mtry = o.tune > 0 ? static_cast<std::size_t>(o.tune) : static_cast<std::size_t>(std::sqrt(double(x.cols)));
    mtry = std::max<std::size_t>(1, std::min(mtry, x.cols));
    m.forest.assign(o.trees, {});
    std::vector<std::vector<double>> importance(o.trees);
    std::vector<std::vector<std::pair<std::uint32_t, std::uint32_t>>> outside(o.trees);  // document, vote
    std::atomic<std::size_t> next{0};
    std::atomic<bool> stop{false};
    auto work = [&](bool watch) {
        std::vector<double> row(x.cols, 0);
        for (std::size_t t = next++; t < o.trees && !stop; t = next++) {
            if (watch && cancel && cancel()) {
                stop = true;
                break;
            }
            Grower g{x, y, m.classes, mtry, std::max<std::size_t>(1, o.leaf), o.depth,
                     std::mt19937_64(o.seed * 0x9E3779B97F4A7C15ULL + t), std::vector<std::int32_t>(x.cols, -1),
                     std::vector<std::uint32_t>(x.cols), {}, std::vector<double>(x.cols, 0), {}};
            std::iota(g.words.begin(), g.words.end(), 0u);
            std::vector<std::uint32_t> docs;
            std::vector<char> in(x.rows, 0);
            for (std::size_t i = 0; i < x.rows; ++i) {
                const std::size_t d = o.bootstrap ? g.below(x.rows) : i;
                docs.push_back(static_cast<std::uint32_t>(d));
                in[d] = 1;
            }
            g.grow(docs, 0);
            for (std::size_t d = 0; d < x.rows; ++d) {
                if (in[d]) continue;
                for (std::uint64_t i = x.first[d]; i < x.first[d + 1]; ++i) row[x.col[i]] = x.value[i];
                outside[t].push_back({static_cast<std::uint32_t>(d), follow(g.nodes, row)});
                for (std::uint64_t i = x.first[d]; i < x.first[d + 1]; ++i) row[x.col[i]] = 0;
            }
            m.forest[t] = std::move(g.nodes);
            importance[t] = std::move(g.importance);
        }
    };
    std::vector<std::thread> threads;
    for (unsigned i = 1; i < std::max(1u, o.threads); ++i) threads.emplace_back(work, false);
    work(true);
    for (auto& t : threads) t.join();
    if (stop) throw Stopped{};

    m.importance.assign(x.cols, 0);
    std::vector<double> votes(x.rows * m.classes, 0);
    for (std::size_t t = 0; t < o.trees; ++t) {
        for (std::size_t j = 0; j < x.cols; ++j) m.importance[j] += importance[t][j] / o.trees;
        for (const auto& v : outside[t]) ++votes[v.first * m.classes + v.second];
    }
    double right = 0, judged = 0;
    for (std::size_t d = 0; d < x.rows; ++d) {
        const double* v = votes.data() + d * m.classes;
        const std::size_t best = std::max_element(v, v + m.classes) - v;
        if (v[best] > 0) ++judged, right += best == y[d];
    }
    m.oob = judged > 0 ? right / judged : std::numeric_limits<double>::quiet_NaN();
}

}  // namespace

Model train(const Corpus& c, const std::vector<std::uint32_t>& y, std::size_t classes, const Options& options,
            const Cancel& cancel) {
    if (classes < 2 || y.size() != c.docs() || c.docs() < 2 || c.terms < 1)
        throw std::runtime_error("learning needs at least two classes, two documents and one word");
    Model m;
    m.options = options;
    m.classes = classes;
    m.terms = c.terms;
    m.scale = word_scale(c, y, classes, options.weight);
    const Matrix x = features(c, options, m.scale);
    const std::size_t p = c.terms;
    m.oob = std::numeric_limits<double>::quiet_NaN();
    if (options.method == Method::nb) {
        std::vector<double> size(classes, 0), mass(classes, 0);
        m.weight.assign(classes * p, 0);
        for (std::size_t d = 0; d < x.rows; ++d) {
            ++size[y[d]];
            for (std::uint64_t i = x.first[d]; i < x.first[d + 1]; ++i) {
                const double v = options.bernoulli ? 1 : x.value[i];
                m.weight[y[d] * p + x.col[i]] += v;
                mass[y[d]] += v;
            }
        }
        const double a = options.tune;
        if (options.bernoulli) m.absent.assign(classes * p, 0);
        for (std::size_t k = 0; k < classes; ++k)
            for (std::size_t j = 0; j < p; ++j) {
                double& w = m.weight[k * p + j];
                if (options.bernoulli) {
                    const double q = (w + a) / (size[k] + 2 * a);
                    w = std::log(q);
                    m.absent[k * p + j] = std::log1p(-q);
                } else {
                    w = std::log((w + a) / (mass[k] + a * p));
                }
            }
        m.offset.assign(classes, 0);
        const double words = std::accumulate(mass.begin(), mass.end(), 0.0);
        for (std::size_t k = 0; k < classes; ++k) {
            const double pr = options.prior == Prior::uniform ? 1.0 / classes
                              : options.prior == Prior::docfreq ? size[k] / x.rows
                                                                : mass[k] / words;
            m.offset[k] = std::log(pr);
        }
    } else if (options.method == Method::logit) {
      if (options.alpha > 0) {
        elastic_net(x, y, classes, options.tune, options.alpha, m.weight, m.offset, cancel);
      } else {
        Logistic f(x, y, classes, options.tune);
        std::vector<double> par(f.rows * (p + 1), 0);
        minimise(f, par, cancel);
        for (std::size_t k = 0; k < f.rows; ++k) {
            m.weight.insert(m.weight.end(), par.begin() + k * (p + 1), par.begin() + k * (p + 1) + p);
            m.offset.push_back(par[k * (p + 1) + p]);
        }
      }
    } else if (options.method == Method::svm) {
        for (std::size_t k = classes == 2 ? 1 : 0; k < classes; ++k) {
            Hinge f(x, y, static_cast<std::uint32_t>(k), options.tune);
            std::vector<double> par(p + 1, 0);
            minimise(f, par, cancel);
            m.weight.insert(m.weight.end(), par.begin(), par.begin() + p);
            m.offset.push_back(par[p]);
        }
    } else if (options.method == Method::knn) {
        m.first = x.first;
        m.col = x.col;
        m.value = x.value;
        m.label = y;
    } else if (options.method == Method::boost) {
        boost(x, y, m, cancel);
    } else {
        grow_forest(x, y, m, cancel);
    }
    return m;
}

Model train_seeded(const Corpus& c, const std::vector<char>& has, std::size_t classes, double smooth) {
    Model m;
    m.options.method = Method::seeded;
    m.classes = classes;
    m.terms = c.terms;
    m.scale.assign(c.terms, 1);
    m.oob = std::numeric_limits<double>::quiet_NaN();
    m.offset.assign(classes, 0);
    m.weight.assign(classes * c.terms, 0);
    std::vector<double> all(c.terms, 0);
    for (std::size_t i = 0; i < c.term.size(); ++i) all[c.term[i]] += c.count[i];
    const double total = std::accumulate(all.begin(), all.end(), 0.0);
    for (std::size_t a = 0; a < classes; ++a) {
        std::vector<double> in(c.terms, 0);
        for (std::size_t d = 0; d < c.docs(); ++d)
            if (has[d * classes + a])
                for (std::uint64_t i = c.first[d]; i < c.first[d + 1]; ++i) in[c.term[i]] += c.count[i];
        const double inside = std::accumulate(in.begin(), in.end(), 0.0);
        const double one = inside + smooth * c.terms, other = total - inside + smooth * c.terms;
        for (std::size_t j = 0; j < c.terms; ++j)
            m.weight[a * c.terms + j] = std::log((in[j] + smooth) / one) - std::log((all[j] - in[j] + smooth) / other);
    }
    return m;
}

Prediction predict(const Model& m, const Corpus& c) {
    const Matrix x = features(c, m.options, m.scale);
    const std::size_t k = m.classes, p = m.terms;
    Prediction out;
    out.label.assign(x.rows, 0);
    out.score.assign(x.rows * k, 0);
    std::vector<double> row(p, 0), base(k, 0);
    // knn: squared lengths of the documents learnt from
    std::vector<double> length(m.label.size(), 0), dot_with, distance;
    for (std::size_t i = 0; i < m.label.size(); ++i)
        for (std::uint64_t j = m.first[i]; j < m.first[i + 1]; ++j) length[i] += m.value[j] * m.value[j];
    if (m.options.method == Method::nb && m.options.bernoulli)
        for (std::size_t a = 0; a < k; ++a)
            for (std::size_t j = 0; j < p; ++j) base[a] += m.absent[a * p + j];
    for (std::size_t d = 0; d < x.rows; ++d) {
        double* s = out.score.data() + d * k;
        const std::uint64_t from = x.first[d], to = x.first[d + 1];
        if (m.options.method == Method::nb) {
            for (std::size_t a = 0; a < k; ++a) {
                s[a] = m.offset[a] + base[a];
                for (std::uint64_t i = from; i < to; ++i)
                    s[a] += m.options.bernoulli ? m.weight[a * p + x.col[i]] - m.absent[a * p + x.col[i]]
                                                : x.value[i] * m.weight[a * p + x.col[i]];
            }
        } else if (m.options.method == Method::seeded) {
            double total = 0;
            for (std::uint64_t i = from; i < to; ++i) total += x.value[i];
            for (std::size_t a = 0; a < k; ++a) {
                for (std::uint64_t i = from; i < to; ++i) s[a] += x.value[i] * m.weight[a * p + x.col[i]];
                if (total > 0) s[a] /= total;
            }
        } else if (m.options.method == Method::knn) {
            double mine = 0;
            for (std::uint64_t i = from; i < to; ++i) row[x.col[i]] = x.value[i], mine += x.value[i] * x.value[i];
            const std::size_t known = m.label.size();
            distance.assign(known, 0);
            for (std::size_t a = 0; a < known; ++a) {
                double together = 0;
                for (std::uint64_t j = m.first[a]; j < m.first[a + 1]; ++j) together += row[m.col[j]] * m.value[j];
                distance[a] = m.options.euclidean ? std::sqrt(std::max(0.0, mine + length[a] - 2 * together))
                              : mine > 0 && length[a] > 0 ? 1 - together / std::sqrt(mine * length[a])
                                                          : 1;
            }
            for (std::uint64_t i = from; i < to; ++i) row[x.col[i]] = 0;
            dot_with = distance;
            const std::size_t want = std::min(known, std::max<std::size_t>(1, static_cast<std::size_t>(m.options.tune)));
            std::nth_element(dot_with.begin(), dot_with.begin() + (want - 1), dot_with.end());
            const double reach = dot_with[want - 1] + 1e-12;  // ties at the last place all vote
            std::vector<double> closest(k, std::numeric_limits<double>::infinity());
            double sum = 0;
            for (std::size_t a = 0; a < known; ++a) {
                if (distance[a] > reach) continue;
                const double vote = m.options.near ? 1 / (distance[a] + 1e-9) : 1;
                s[m.label[a]] += vote, sum += vote;
                closest[m.label[a]] = std::min(closest[m.label[a]], distance[a]);
            }
            std::size_t best = 0;  // equal votes: the class with the nearest document
            for (std::size_t a = 1; a < k; ++a)
                if (s[a] > s[best] + 1e-9 || (s[a] >= s[best] - 1e-9 && closest[a] < closest[best])) best = a;
            out.label[d] = static_cast<std::uint32_t>(best);
            for (std::size_t a = 0; a < k; ++a) s[a] /= sum;
            continue;
        } else if (m.options.method == Method::boost) {
            for (std::uint64_t i = from; i < to; ++i) row[x.col[i]] = x.value[i];
            const std::size_t rows = k == 2 ? 1 : k;
            for (std::size_t t = 0; t < m.forest.size(); ++t) {
                const auto& tree = m.forest[t];
                std::size_t at = 0;
                while (tree[at].word >= 0) at = row[tree[at].word] < tree[at].threshold ? tree[at].left : tree[at].right;  // as XGBoost
                s[rows == 1 ? 1 : t % rows] += tree[at].threshold;
            }
            for (std::uint64_t i = from; i < to; ++i) row[x.col[i]] = 0;
        } else if (m.options.method == Method::forest) {
            for (std::uint64_t i = from; i < to; ++i) row[x.col[i]] = x.value[i];
            for (const auto& tree : m.forest) s[follow(tree, row)] += 1.0 / m.forest.size();
            for (std::uint64_t i = from; i < to; ++i) row[x.col[i]] = 0;
        } else {
            const std::size_t rows = m.offset.size();
            for (std::size_t a = 0; a < rows; ++a) {
                double f = m.offset[a];
                for (std::uint64_t i = from; i < to; ++i) f += m.weight[a * p + x.col[i]] * x.value[i];
                s[rows == 1 ? 1 : a] = f;
            }
            if (rows == 1) s[0] = -s[1];
        }
        out.label[d] = static_cast<std::uint32_t>(std::max_element(s, s + k) - s);
        const bool softmax = m.options.method == Method::nb || m.options.method == Method::logit ||
                             m.options.method == Method::boost;
        if (softmax) {
            if (m.options.method == Method::logit && m.offset.size() == 1) s[0] = 0;  // the reference class
            if (m.options.method == Method::boost && k == 2) s[0] = 0;
            const double top = *std::max_element(s, s + k);
            double sum = 0;
            for (std::size_t a = 0; a < k; ++a) sum += std::exp(s[a] - top);
            for (std::size_t a = 0; a < k; ++a) s[a] = std::exp(s[a] - top) / sum;
        }
    }
    return out;
}

std::vector<std::uint32_t> folds(const std::vector<std::uint32_t>& y, std::size_t classes, std::size_t k,
                                 std::uint64_t seed) {
    std::mt19937_64 random(seed);
    std::vector<std::uint32_t> fold(y.size(), 0);
    std::size_t dealt = 0;
    for (std::size_t a = 0; a < classes; ++a) {
        std::vector<std::size_t> in;
        for (std::size_t d = 0; d < y.size(); ++d)
            if (y[d] == a) in.push_back(d);
        for (std::size_t i = in.size(); i > 1; --i) std::swap(in[i - 1], in[random() % i]);
        for (std::size_t d : in) fold[d] = static_cast<std::uint32_t>(dealt++ % k);
    }
    return fold;
}

std::vector<std::uint32_t> cross_validate(const Corpus& c, const std::vector<std::uint32_t>& y, std::size_t classes,
                                          const std::vector<std::uint32_t>& fold, const Options& options,
                                          const Cancel& cancel) {
    std::vector<std::uint32_t> guess(y.size(), 0);
    const std::uint32_t k = *std::max_element(fold.begin(), fold.end()) + 1;
    for (std::uint32_t f = 0; f < k; ++f) {
        Corpus in, out;
        in.terms = out.terms = c.terms;
        std::vector<std::uint32_t> labels;
        std::vector<std::size_t> held;
        for (std::size_t d = 0; d < c.docs(); ++d) {
            Corpus& to = fold[d] == f ? out : in;
            to.term.insert(to.term.end(), c.term.begin() + c.first[d], c.term.begin() + c.first[d + 1]);
            to.count.insert(to.count.end(), c.count.begin() + c.first[d], c.count.begin() + c.first[d + 1]);
            to.first.push_back(to.term.size());
            if (fold[d] == f)
                held.push_back(d);
            else
                labels.push_back(y[d]);
        }
        if (held.empty()) continue;
        const Model m = train(in, labels, classes, options, cancel);
        const Prediction p = predict(m, out);
        for (std::size_t i = 0; i < held.size(); ++i) guess[held[i]] = p.label[i];
    }
    return guess;
}

Quality quality(const std::vector<std::uint32_t>& truth, const std::vector<std::uint32_t>& guess, std::size_t classes) {
    std::vector<double> right(classes, 0), real(classes, 0), said(classes, 0);
    Quality q;
    for (std::size_t d = 0; d < truth.size(); ++d) {
        ++real[truth[d]], ++said[guess[d]];
        if (truth[d] == guess[d]) ++right[truth[d]], ++q.accuracy;
    }
    q.accuracy /= std::max<std::size_t>(1, truth.size());
    std::size_t present = 0;
    for (std::size_t a = 0; a < classes; ++a) {
        if (real[a] == 0) continue;
        ++present;
        q.macro_f1 += 2 * right[a] / (real[a] + said[a]);
    }
    q.macro_f1 /= std::max<std::size_t>(1, present);
    return q;
}

namespace {

struct Out {
    std::ofstream f;
    void bytes(const void* p, std::size_t n) { f.write(static_cast<const char*>(p), static_cast<std::streamsize>(n)); }
    void number(std::uint64_t n) { bytes(&n, 8); }
    void text(const std::string& s) { number(s.size()), bytes(s.data(), s.size()); }
    void texts(const std::vector<std::string>& v) {
        number(v.size());
        for (const auto& s : v) text(s);
    }
    template <class T>
    void array(const std::vector<T>& v) {
        number(v.size());
        bytes(v.data(), v.size() * sizeof(T));
    }
};

struct In {
    std::ifstream f;
    void bytes(void* p, std::size_t n) {
        if (n && !f.read(static_cast<char*>(p), static_cast<std::streamsize>(n)))
            throw std::runtime_error("the model file is damaged");
    }
    std::uint64_t number(std::uint64_t limit = std::uint64_t(1) << 28) {
        std::uint64_t n = 0;
        bytes(&n, 8);
        if (n > limit) throw std::runtime_error("the model file is damaged");
        return n;
    }
    std::string text() {
        std::string s(number(), ' ');
        if (!s.empty()) bytes(&s[0], s.size());
        return s;
    }
    std::vector<std::string> texts() {
        std::vector<std::string> v;
        for (std::uint64_t n = number(); n; --n) v.push_back(text());
        return v;
    }
    template <class T>
    std::vector<T> array() {
        std::vector<T> v(number());
        bytes(v.data(), v.size() * sizeof(T));
        return v;
    }
};

}  // namespace

void save(const Saved& s, const std::string& path) {
    Out o{std::ofstream(path, std::ios::binary | std::ios::trunc)};
    const Model& m = s.model;
    o.bytes("TXCL", 4);
    o.number(static_cast<std::uint64_t>(m.options.method));
    o.number(static_cast<std::uint64_t>(m.options.weight));
    o.number(m.options.unit);
    o.number(m.options.bernoulli);
    o.number(m.classes);
    o.number(m.terms);
    o.number(s.numeric);
    o.text(s.options);
    o.texts(s.words);
    o.texts(s.classes);
    o.texts(s.labels);
    o.array(m.scale);
    o.array(m.weight);
    o.array(m.offset);
    o.array(m.absent);
    o.number(m.forest.size());
    for (const auto& tree : m.forest) {
        o.number(tree.size());
        for (const Node& n : tree) {
            o.bytes(&n.word, 4), o.bytes(&n.threshold, 8), o.bytes(&n.left, 4), o.bytes(&n.right, 4), o.bytes(&n.label, 4);
        }
    }
    if (m.options.method == Method::knn) {
        o.number(m.options.euclidean), o.number(m.options.near);
        o.bytes(&m.options.tune, 8);
        o.array(m.first), o.array(m.col), o.array(m.value), o.array(m.label);
    }
    if (!o.f) throw std::runtime_error("could not write the model");
}

Saved load(const std::string& path) {
    In in{std::ifstream(path, std::ios::binary)};
    char magic[4];
    in.bytes(magic, 4);
    if (std::memcmp(magic, "TXCL", 4) != 0) throw std::runtime_error("not a model made by tx train");
    Saved s;
    Model& m = s.model;
    m.options.method = static_cast<Method>(in.number(6));
    m.options.weight = static_cast<Weight>(in.number(5));
    m.options.unit = in.number(1);
    m.options.bernoulli = in.number(1);
    m.classes = in.number();
    m.terms = in.number();
    s.numeric = in.number(1);
    s.options = in.text();
    s.words = in.texts();
    s.classes = in.texts();
    s.labels = in.texts();
    m.scale = in.array<double>();
    m.weight = in.array<double>();
    m.offset = in.array<double>();
    m.absent = in.array<double>();
    m.forest.resize(in.number(1000000));
    for (auto& tree : m.forest) {
        tree.resize(in.number());
        for (std::size_t i = 0; i < tree.size(); ++i) {
            Node& n = tree[i];
            in.bytes(&n.word, 4), in.bytes(&n.threshold, 8), in.bytes(&n.left, 4), in.bytes(&n.right, 4), in.bytes(&n.label, 4);
            // children come after their parent, so following them ends
            const std::int64_t here = static_cast<std::int64_t>(i), size = static_cast<std::int64_t>(tree.size());
            if (n.label < 0 || static_cast<std::size_t>(n.label) >= m.classes || n.word >= static_cast<std::int64_t>(m.terms) ||
                (n.word >= 0 && (n.left <= here || n.left >= size || n.right <= here || n.right >= size)))
                throw std::runtime_error("the model file is damaged");
        }
        if (tree.empty()) throw std::runtime_error("the model file is damaged");
    }
    const bool trees = m.options.method == Method::forest || m.options.method == Method::boost;
    bool sound = true;
    if (m.options.method == Method::knn) {
        m.options.euclidean = in.number(1);
        m.options.near = in.number(1);
        in.bytes(&m.options.tune, 8);
        m.first = in.array<std::uint64_t>();
        m.col = in.array<std::uint32_t>();
        m.value = in.array<double>();
        m.label = in.array<std::uint32_t>();
        sound = !m.label.empty() && m.first.size() == m.label.size() + 1 && m.first.front() == 0 &&
                m.first.back() == m.col.size() && m.col.size() == m.value.size() &&
                std::is_sorted(m.first.begin(), m.first.end());
        for (std::uint32_t c : m.col) sound = sound && c < m.terms;
        for (std::uint32_t c : m.label) sound = sound && c < m.classes;
    }
    const std::size_t rows = trees || m.options.method == Method::knn ? 0
                             : m.options.method != Method::nb && m.options.method != Method::seeded && m.classes == 2 ? 1
                                                                                : m.classes;
    if (m.classes < 2 || s.words.size() != m.terms || s.classes.size() != m.classes || m.scale.size() != m.terms ||
        m.offset.size() != rows || m.weight.size() != rows * m.terms ||
        m.absent.size() != (m.options.bernoulli && rows ? rows * m.terms : 0) ||
        trees == m.forest.empty() || !sound)
        throw std::runtime_error("the model file is damaged");
    return s;
}

}  // namespace tx::classify
