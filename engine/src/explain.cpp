#include "tx/explain.hpp"

#include <algorithm>
#include <cmath>
#include <limits>
#include <numeric>
#include <random>
#include <stdexcept>

namespace tx {
namespace {

const double kNone = std::numeric_limits<double>::quiet_NaN();

// Collects masks and scores them a chunk at a time.
struct Queue {
    const MaskScore& score;
    std::size_t chunk;
    std::function<void(const Mask&, double)> take;
    std::vector<Mask> waiting{};
    std::size_t done = 0;

    void add(Mask m) {
        waiting.push_back(std::move(m));
        if (waiting.size() >= chunk) flush();
    }
    void flush() {
        if (waiting.empty()) return;
        const std::vector<double> p = score(waiting);
        if (p.size() != waiting.size()) throw std::runtime_error("the classifier answered for the wrong number of texts");
        for (std::size_t i = 0; i < p.size(); ++i) take(waiting[i], p[i]);
        done += waiting.size();
        waiting.clear();
    }
};

// A whole number below n. Written out, as std::uniform_int_distribution differs between compilers.
std::size_t below(std::mt19937_64& rng, std::size_t n) {
    const std::uint64_t limit = std::numeric_limits<std::uint64_t>::max() - std::numeric_limits<std::uint64_t>::max() % n;
    std::uint64_t x = rng();
    while (x >= limit) x = rng();
    return static_cast<std::size_t>(x % n);
}

void shuffle(std::vector<std::size_t>& v, std::mt19937_64& rng) {
    for (std::size_t i = v.size(); i > 1; --i) std::swap(v[i - 1], v[below(rng, i)]);
}

// Solves a x = b for a symmetric positive definite a (n by n, by rows), in place.
void solve(std::vector<double>& a, std::vector<double>& b) {
    const std::size_t n = b.size();
    for (std::size_t j = 0; j < n; ++j) {
        double d = a[j * n + j];
        for (std::size_t k = 0; k < j; ++k) d -= a[j * n + k] * a[j * n + k];
        if (!(d > 0)) throw std::runtime_error("the linear model cannot be fitted");
        a[j * n + j] = std::sqrt(d);
        for (std::size_t i = j + 1; i < n; ++i) {
            double s = a[i * n + j];
            for (std::size_t k = 0; k < j; ++k) s -= a[i * n + k] * a[j * n + k];
            a[i * n + j] = s / a[j * n + j];
        }
    }
    for (std::size_t i = 0; i < n; ++i) {
        for (std::size_t k = 0; k < i; ++k) b[i] -= a[i * n + k] * b[k];
        b[i] /= a[i * n + i];
    }
    for (std::size_t i = n; i-- > 0;) {
        for (std::size_t k = i + 1; k < n; ++k) b[i] -= a[k * n + i] * b[k];
        b[i] /= a[i * n + i];
    }
}

}  // namespace

Attribution occlusion(std::size_t words, const MaskScore& score, std::size_t chunk) {
    Attribution out;
    out.none = out.r2 = kNone;
    out.weight.assign(words, 0);
    std::vector<double> p;
    Queue q{score, chunk, [&](const Mask&, double v) { p.push_back(v); }};
    q.add(Mask(words, 1));
    for (std::size_t i = 0; i < words; ++i) {
        Mask m(words, 1);
        m[i] = 0;
        q.add(std::move(m));
    }
    q.flush();
    out.full = p[0];
    for (std::size_t i = 0; i < words; ++i) out.weight[i] = p[0] - p[i + 1];
    out.evaluations = q.done;
    return out;
}

Attribution lime(std::size_t words, std::size_t samples, std::uint64_t seed, const MaskScore& score, std::size_t chunk,
                 double width, double ridge) {
    Attribution out;
    out.none = out.r2 = kNone;
    out.weight.assign(words, 0);
    std::vector<Mask> drawn;
    std::vector<double> y, w;
    Queue q{score, chunk, [&](const Mask& m, double v) {
                std::size_t kept = 0;
                for (char c : m) kept += c != 0;
                const double d = words ? 100 * (1 - std::sqrt(static_cast<double>(kept) / static_cast<double>(words))) : 0;
                drawn.push_back(m);
                y.push_back(v);
                w.push_back(std::sqrt(std::exp(-d * d / (width * width))));
            }};
    q.add(Mask(words, 1));
    std::mt19937_64 rng(seed);
    std::vector<std::size_t> order(words);
    std::iota(order.begin(), order.end(), std::size_t{0});
    for (std::size_t s = 1; words && s < samples; ++s) {
        const std::size_t removed = 1 + below(rng, words);
        Mask m(words, 1);
        for (std::size_t i = 0; i < removed; ++i) {
            std::swap(order[i], order[i + below(rng, words - i)]);
            m[order[i]] = 0;
        }
        q.add(std::move(m));
    }
    q.flush();
    out.full = y[0];
    out.evaluations = q.done;
    if (!words) return out;
    // ridge regression with an unpenalised intercept: centre by the weighted means
    double total = 0, mean = 0;
    std::vector<double> centre(words, 0);
    for (std::size_t s = 0; s < y.size(); ++s) {
        total += w[s];
        mean += w[s] * y[s];
        for (std::size_t i = 0; i < words; ++i) centre[i] += w[s] * drawn[s][i];
    }
    mean /= total;
    for (double& c : centre) c /= total;
    std::vector<double> a(words * words, 0), b(words, 0), x(words);
    for (std::size_t s = 0; s < y.size(); ++s) {
        for (std::size_t i = 0; i < words; ++i) x[i] = drawn[s][i] - centre[i];
        for (std::size_t i = 0; i < words; ++i) {
            const double wx = w[s] * x[i];
            b[i] += wx * (y[s] - mean);
            for (std::size_t j = 0; j <= i; ++j) a[i * words + j] += wx * x[j];
        }
    }
    for (std::size_t i = 0; i < words; ++i) a[i * words + i] += ridge;
    solve(a, b);
    out.weight = b;
    double residual = 0, spread = 0;
    for (std::size_t s = 0; s < y.size(); ++s) {
        double fit = mean;
        for (std::size_t i = 0; i < words; ++i) fit += b[i] * (drawn[s][i] - centre[i]);
        residual += w[s] * (y[s] - fit) * (y[s] - fit);
        spread += w[s] * (y[s] - mean) * (y[s] - mean);
    }
    if (spread > 1e-20) out.r2 = 1 - residual / spread;
    return out;
}

Attribution shapley(std::size_t words, std::size_t permutations, std::uint64_t seed, const MaskScore& score,
                    std::size_t chunk) {
    Attribution out;
    out.r2 = kNone;
    out.weight.assign(words, 0);
    std::vector<double> ends;
    Queue first{score, chunk, [&](const Mask&, double v) { ends.push_back(v); }};
    first.add(Mask(words, 1));
    first.add(Mask(words, 0));
    first.flush();
    out.full = ends[0];
    out.none = ends[1];
    out.evaluations = first.done;
    if (!words || !permutations) return out;
    std::mt19937_64 rng(seed);
    std::vector<std::size_t> order(words);
    for (std::size_t r = 0; r < permutations; ++r) {
        if (r % 2 == 0) {
            std::iota(order.begin(), order.end(), std::size_t{0});
            shuffle(order, rng);
        } else {
            std::reverse(order.begin(), order.end());
        }
        // the words come in one at a time; each is credited with the change it brings
        double before = out.none;
        std::size_t at = 0;
        Queue q{score, chunk, [&](const Mask&, double v) {
                    out.weight[order[at++]] += v - before;
                    before = v;
                }};
        Mask m(words, 0);
        for (std::size_t i = 0; i + 1 < words; ++i) {
            m[order[i]] = 1;
            q.add(m);
        }
        q.flush();
        out.weight[order[words - 1]] += out.full - before;
        out.evaluations += q.done;
    }
    for (double& v : out.weight) v /= static_cast<double>(permutations);
    return out;
}

}  // namespace tx
