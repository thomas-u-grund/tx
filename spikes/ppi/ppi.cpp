// Spike: linear regression with a machine-coded outcome, corrected using a hand-coded random subset.
// PPI / PPI++: Angelopoulos, Duchi, Zrnic (arXiv 2311.01453). Design-based pseudo-outcome: Egami et al.
// (arXiv 2306.04746), here without cross-fitting. Test code, not product code.
#include <cmath>
#include <cstring>
#include <string>
#include <vector>

#include "stplugin.h"

namespace {

using Vec = std::vector<double>;

struct Mat {  // square, row major
    int d;
    Vec a;
    explicit Mat(int d_) : d(d_), a(static_cast<size_t>(d_) * d_, 0.0) {}
    double& operator()(int i, int j) { return a[static_cast<size_t>(i) * d + j]; }
    double operator()(int i, int j) const { return a[static_cast<size_t>(i) * d + j]; }
};

Mat mul(const Mat& x, const Mat& y) {
    Mat z(x.d);
    for (int i = 0; i < x.d; ++i)
        for (int k = 0; k < x.d; ++k)
            for (int j = 0; j < x.d; ++j) z(i, j) += x(i, k) * y(k, j);
    return z;
}

// Gauss-Jordan with partial pivoting; false if singular.
bool invert(Mat m, Mat& inv) {
    const int d = m.d;
    Vec scale(d);
    for (int i = 0; i < d; ++i) scale[i] = std::fabs(m(i, i)) > 0 ? std::fabs(m(i, i)) : 1.0;
    for (int i = 0; i < d; ++i)
        for (int j = 0; j < d; ++j) inv(i, j) = i == j;
    for (int c = 0; c < d; ++c) {
        int p = c;
        for (int r = c + 1; r < d; ++r)
            if (std::fabs(m(r, c)) > std::fabs(m(p, c))) p = r;
        if (std::fabs(m(p, c)) <= 1e-12 * scale[c]) return false;
        for (int j = 0; j < d; ++j) {
            std::swap(m(c, j), m(p, j));
            std::swap(inv(c, j), inv(p, j));
        }
        const double f = m(c, c);
        for (int j = 0; j < d; ++j) {
            m(c, j) /= f;
            inv(c, j) /= f;
        }
        for (int r = 0; r < d; ++r) {
            if (r == c) continue;
            const double g = m(r, c);
            for (int j = 0; j < d; ++j) {
                m(r, j) -= g * m(c, j);
                inv(r, j) -= g * inv(c, j);
            }
        }
    }
    return true;
}

struct Data {
    int d = 0;       // regressors including the constant
    Vec x, y, yhat;  // x is n * d
    size_t n() const { return yhat.size(); }
    const double* row(size_t i) const { return &x[i * d]; }
};

bool ols(const Data& s, const Vec& y, Vec& b, Mat& bread) {
    Mat xx(s.d);
    Vec xy(s.d, 0.0);
    for (size_t i = 0; i < s.n(); ++i) {
        const double* r = s.row(i);
        for (int j = 0; j < s.d; ++j) {
            xy[j] += r[j] * y[i];
            for (int k = 0; k < s.d; ++k) xx(j, k) += r[j] * r[k];
        }
    }
    if (!invert(xx, bread)) return false;
    b.assign(s.d, 0.0);
    for (int j = 0; j < s.d; ++j)
        for (int k = 0; k < s.d; ++k) b[j] += bread(j, k) * xy[k];
    return true;
}

double dot(const double* r, const Vec& b) {
    double v = 0;
    for (size_t j = 0; j < b.size(); ++j) v += r[j] * b[j];
    return v;
}

// Robust (HC0) regression of y on the sample's x.
bool robust(const Data& s, const Vec& y, Vec& b, Mat& v) {
    Mat bread(s.d), meat(s.d);
    if (!ols(s, y, b, bread)) return false;
    for (size_t i = 0; i < s.n(); ++i) {
        const double* r = s.row(i);
        const double e = y[i] - dot(r, b);
        for (int j = 0; j < s.d; ++j)
            for (int k = 0; k < s.d; ++k) meat(j, k) += e * e * r[j] * r[k];
    }
    v = mul(mul(bread, meat), bread);
    return true;
}

// Sample covariance (divides by rows - 1) of n * d values.
Mat covariance(const Vec& g, int d) {
    const size_t n = g.size() / d;
    Vec mean(d, 0.0);
    for (size_t i = 0; i < n; ++i)
        for (int j = 0; j < d; ++j) mean[j] += g[i * d + j] / n;
    Mat c(d);
    for (size_t i = 0; i < n; ++i)
        for (int j = 0; j < d; ++j)
            for (int k = 0; k < d; ++k) c(j, k) += (g[i * d + j] - mean[j]) * (g[i * d + k] - mean[k]) / (n - 1.0);
    return c;
}

struct Parts {
    Vec grad, grad_hat, grad_unl;  // per-observation score contributions
    Mat inv_hessian;
    explicit Parts(int d) : inv_hessian(d) {}
};

bool ppi_point(const Data& lab, const Data& unl, double lam, Vec& b) {
    Vec imputed, rect, target(unl.n()), diff(lab.n());
    Mat bread(lab.d);
    for (size_t i = 0; i < unl.n(); ++i) target[i] = lam * unl.yhat[i];
    for (size_t i = 0; i < lab.n(); ++i) diff[i] = lab.y[i] - lam * lab.yhat[i];
    if (!ols(unl, target, imputed, bread) || !ols(lab, diff, rect, bread)) return false;
    b.assign(lab.d, 0.0);
    for (int j = 0; j < lab.d; ++j) b[j] = imputed[j] + rect[j];
    return true;
}

bool parts_at(const Data& lab, const Data& unl, const Vec& b, Parts& p) {
    const int d = lab.d;
    const double total = static_cast<double>(lab.n() + unl.n());
    Mat h(d);
    p.grad.assign(lab.n() * d, 0.0);
    p.grad_hat.assign(lab.n() * d, 0.0);
    p.grad_unl.assign(unl.n() * d, 0.0);
    for (size_t i = 0; i < unl.n(); ++i) {
        const double* r = unl.row(i);
        const double e = dot(r, b) - unl.yhat[i];
        for (int j = 0; j < d; ++j) {
            p.grad_unl[i * d + j] = r[j] * e;
            for (int k = 0; k < d; ++k) h(j, k) += r[j] * r[k] / total;
        }
    }
    for (size_t i = 0; i < lab.n(); ++i) {
        const double* r = lab.row(i);
        const double fit = dot(r, b);
        for (int j = 0; j < d; ++j) {
            p.grad[i * d + j] = r[j] * (fit - lab.y[i]);
            p.grad_hat[i * d + j] = r[j] * (fit - lab.yhat[i]);
            for (int k = 0; k < d; ++k) h(j, k) += r[j] * r[k] / total;
        }
    }
    return invert(h, p.inv_hessian);
}

// The weight on the machine labels that minimises the total variance, clipped to [0, 1].
double best_lambda(const Parts& p, size_t n, size_t n_unl) {
    const int d = p.inv_hessian.d;
    Vec mg(d, 0.0), mh(d, 0.0);
    for (size_t i = 0; i < n; ++i)
        for (int j = 0; j < d; ++j) {
            mg[j] += p.grad[i * d + j] / n;
            mh[j] += p.grad_hat[i * d + j] / n;
        }
    Mat cross(d);
    for (size_t i = 0; i < n; ++i)
        for (int j = 0; j < d; ++j)
            for (int k = 0; k < d; ++k)
                cross(j, k) += ((p.grad[i * d + j] - mg[j]) * (p.grad_hat[i * d + k] - mh[k]) +
                                (p.grad_hat[i * d + j] - mh[j]) * (p.grad[i * d + k] - mg[k])) / n;
    Vec all = p.grad_hat;
    all.insert(all.end(), p.grad_unl.begin(), p.grad_unl.end());
    const Mat num = mul(mul(p.inv_hessian, cross), p.inv_hessian);
    const Mat den = mul(mul(p.inv_hessian, covariance(all, d)), p.inv_hessian);
    double a = 0, c = 0;
    for (int j = 0; j < d; ++j) {
        a += num(j, j);
        c += den(j, j);
    }
    const double lam = a / (2 * (1 + static_cast<double>(n) / n_unl) * c);
    return lam < 0 ? 0 : lam > 1 ? 1 : lam;
}

bool ppi_variance(const Data& lab, const Data& unl, const Parts& p, double lam, Mat& v) {
    const int d = lab.d;
    Vec u = p.grad_unl, r(p.grad.size());
    for (double& e : u) e *= lam;
    for (size_t i = 0; i < r.size(); ++i) r[i] = p.grad[i] - lam * p.grad_hat[i];
    const Mat vu = covariance(u, d), vr = covariance(r, d);
    Mat middle(d);
    const double ratio = static_cast<double>(lab.n()) / unl.n();
    for (size_t i = 0; i < middle.a.size(); ++i) middle.a[i] = ratio * vu.a[i] + vr.a[i];
    v = mul(mul(p.inv_hessian, middle), p.inv_hessian);
    for (double& e : v.a) e /= lab.n();
    return true;
}

// lambda < 0 asks for tuning (PPI++); this follows the confidence-interval path of ppi_py.
bool ppi(const Data& lab, const Data& unl, double& lam, Vec& b, Mat& v) {
    Parts p(lab.d);
    if (lam < 0) {
        Parts q(lab.d);
        Vec b0;
        if (!ppi_point(lab, unl, 1.0, b0) || !parts_at(lab, unl, b0, q)) return false;
        const double first = best_lambda(q, lab.n(), unl.n());
        if (!ppi_point(lab, unl, first, b) || !parts_at(lab, unl, b, q)) return false;
        lam = best_lambda(q, lab.n(), unl.n());
    }
    return ppi_point(lab, unl, lam, b) && parts_at(lab, unl, b, p) && ppi_variance(lab, unl, p, lam, v);
}

}  // namespace

// plugin call name y yhat x1 ... xk, <method> <b matrix> <V matrix>
// method: classical | naive | ppi | ppipp | design
STDLL stata_call(int argc, char* argv[]) {
    try {
        if (argc != 3) return 198;
        const std::string method = argv[0];
        const int k = SF_nvars() - 2;
        Data all, lab, unl;
        all.d = lab.d = unl.d = k + 1;
        std::vector<char> labelled;
        Vec row(k + 1, 1.0);
        for (ST_int j = SF_in1(); j <= SF_in2(); ++j) {
            if (!SF_ifobs(j)) continue;
            double y, yhat;
            if (SF_vdata(1, j, &y) || SF_vdata(2, j, &yhat)) return 498;
            bool complete = !SF_is_missing(yhat);
            for (int c = 0; c < k; ++c) {
                if (SF_vdata(3 + c, j, &row[c])) return 498;
                complete = complete && !SF_is_missing(row[c]);
            }
            if (!complete) continue;
            const bool has = !SF_is_missing(y);
            Data& part = has ? lab : unl;
            part.x.insert(part.x.end(), row.begin(), row.end());
            part.y.push_back(has ? y : 0);
            part.yhat.push_back(yhat);
            all.x.insert(all.x.end(), row.begin(), row.end());
            all.y.push_back(has ? y : 0);
            all.yhat.push_back(yhat);
            labelled.push_back(has);
        }
        const size_t min_n = static_cast<size_t>(k) + 2;
        if (lab.n() < min_n || unl.n() < min_n) return 2001;

        Vec b;
        Mat v(k + 1);
        double lam = -1;
        bool ok = false;
        if (method == "classical") {
            ok = robust(lab, lab.y, b, v);
        } else if (method == "naive") {
            ok = robust(all, all.yhat, b, v);
        } else if (method == "ppi" || method == "ppipp") {
            lam = method == "ppi" ? 1.0 : -1.0;
            ok = ppi(lab, unl, lam, b, v);
        } else if (method == "design") {
            // Hand-coded documents are a simple random sample with probability pi.
            const double pi = static_cast<double>(lab.n()) / all.n();
            Vec pseudo(all.n());
            for (size_t i = 0; i < all.n(); ++i)
                pseudo[i] = all.yhat[i] + (labelled[i] ? (all.y[i] - all.yhat[i]) / pi : 0.0);
            ok = robust(all, pseudo, b, v);
        } else {
            return 198;
        }
        if (!ok) {
            char m[] = "ppi: regressors are collinear\n";
            SF_error(m);
            return 498;
        }
        // Stata matrices are created by the caller. The constant is already last, as in e(b).
        for (int i = 0; i <= k; ++i) {
            if (SF_mat_store(argv[1], 1, i + 1, b[i])) return 498;
            for (int j = 0; j <= k; ++j)
                if (SF_mat_store(argv[2], i + 1, j + 1, v(i, j))) return 498;
        }
        char name[] = "_lambda";
        char value[40];
        std::snprintf(value, sizeof value, "%.17g", lam);
        SF_macro_save(name, value);
        return 0;
    } catch (...) {
        return 498;
    }
}
