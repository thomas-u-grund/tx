#include "tx/embedreg.hpp"

#include <algorithm>
#include <cmath>
#include <cstring>
#include <numeric>
#include <random>
#include <stdexcept>

namespace tx {

namespace {

// Solves a * x = b for a symmetric positive definite a (n x n), b n x m, both by row; false if a is not.
bool solve(std::vector<double> a, std::vector<double>& b, std::size_t n, std::size_t m) {
    std::vector<double> scale(n);
    for (std::size_t i = 0; i < n; ++i) scale[i] = a[i * n + i];
    for (std::size_t j = 0; j < n; ++j) {
        double d = a[j * n + j];
        for (std::size_t k = 0; k < j; ++k) d -= a[j * n + k] * a[j * n + k];
        if (!(d > 1e-10 * scale[j])) return false;
        a[j * n + j] = std::sqrt(d);
        for (std::size_t i = j + 1; i < n; ++i) {
            double v = a[i * n + j];
            for (std::size_t k = 0; k < j; ++k) v -= a[i * n + k] * a[j * n + k];
            a[i * n + j] = v / a[j * n + j];
        }
    }
    for (std::size_t i = 0; i < n; ++i)
        for (std::size_t k = 0; k <= i; ++k)
            for (std::size_t c = 0; c < m; ++c) {
                if (k < i) b[i * m + c] -= a[i * n + k] * b[k * m + c];
                else b[i * m + c] /= a[i * n + i];
            }
    for (std::size_t i = n; i-- > 0;)
        for (std::size_t c = 0; c < m; ++c) {
            for (std::size_t k = i + 1; k < n; ++k) b[i * m + c] -= a[k * n + i] * b[k * m + c];
            b[i * m + c] /= a[i * n + i];
        }
    return true;
}

// Least squares of the rows of y named by rows on the rows of x named by with (the same rows unless x is permuted).
// rows of one cluster stand together. norm: each coefficient row's squared length less the sum of its cluster-robust
// (CR1) variances, which are the HC1 variances when every row is a cluster of its own.
bool fit(const std::vector<double>& y, std::size_t dim, const std::vector<double>& x, std::size_t p,
         const std::vector<std::size_t>& rows, const std::vector<std::size_t>& with,
         const std::vector<std::size_t>& cluster, std::vector<double>& b, std::vector<double>& norm) {
    const std::size_t n = rows.size();
    std::vector<double> xx(p * p, 0), inverse(p * p, 0);
    b.assign(p * dim, 0);
    for (std::size_t i = 0; i < n; ++i) {
        const double *xi = &x[with[i] * p], *yi = &y[rows[i] * dim];
        for (std::size_t j = 0; j < p; ++j) {
            if (xi[j] == 0) continue;
            for (std::size_t l = 0; l < p; ++l) xx[j * p + l] += xi[j] * xi[l];
            for (std::size_t d = 0; d < dim; ++d) b[j * dim + d] += xi[j] * yi[d];
        }
    }
    for (std::size_t j = 0; j < p; ++j) inverse[j * p + j] = 1;
    if (!solve(xx, inverse, p, p) || !solve(xx, b, p, dim)) return false;
    std::vector<double> variance(p, 0), residual(dim), score(p * dim, 0);
    std::size_t clusters = 0;
    for (std::size_t i = 0; i < n; ++i) {
        const double *xi = &x[with[i] * p], *yi = &y[rows[i] * dim];
        std::copy(yi, yi + dim, residual.begin());
        for (std::size_t j = 0; j < p; ++j)
            if (xi[j] != 0)
                for (std::size_t d = 0; d < dim; ++d) residual[d] -= xi[j] * b[j * dim + d];
        for (std::size_t j = 0; j < p; ++j) {
            double a = 0;
            for (std::size_t l = 0; l < p; ++l) a += inverse[j * p + l] * xi[l];
            for (std::size_t d = 0; d < dim; ++d) score[j * dim + d] += a * residual[d];
        }
        if (i + 1 < n && cluster[rows[i + 1]] == cluster[rows[i]]) continue;
        ++clusters;
        for (std::size_t j = 0; j < p; ++j)
            for (std::size_t d = 0; d < dim; ++d) variance[j] += score[j * dim + d] * score[j * dim + d];
        std::fill(score.begin(), score.end(), 0.0);
    }
    if (clusters < 2) return false;
    const double small = static_cast<double>(clusters) / (clusters - 1) * (n - 1) / (n - p);
    norm.assign(p, 0);
    for (std::size_t j = 0; j < p; ++j) {
        for (std::size_t d = 0; d < dim; ++d) norm[j] += b[j * dim + d] * b[j * dim + d];
        norm[j] -= variance[j] * small;
    }
    return true;
}

}  // namespace

Contexts contexts(const Tokens& t, const std::vector<double>& vectors, const std::vector<char>& has, std::size_t dim,
                  const std::vector<char>& target, const std::vector<char>& use, std::size_t window, bool transform,
                  std::size_t min_count, std::size_t& map_words, const std::function<bool()>& cancel, MapCache* cache) {
    const std::size_t documents = t.docs.ids.size(), types = t.types.size();
    Contexts out;
    out.dim = dim;
    map_words = 0;
    std::vector<double> sum(dim);
    // the sum of the vectors of the words around position i of a document from [from, to), and how many there were
    auto around = [&](std::uint64_t i, std::uint64_t from, std::uint64_t to) {
        std::fill(sum.begin(), sum.end(), 0.0);
        std::size_t n = 0;
        const std::uint64_t low = i - from > window ? i - window : from, high = std::min<std::uint64_t>(to, i + window + 1);
        for (std::uint64_t k = low; k < high; ++k) {
            const std::uint32_t w = t.type[k];
            if (k == i || w == kGap || !has[w]) continue;
            for (std::size_t d = 0; d < dim; ++d) sum[d] += vectors[w * dim + d];
            ++n;
        }
        return n;
    };
    std::vector<double> map;  // dim x dim, the transpose of A: row c gives the weights of input c
    std::uint64_t key = 1469598103934665603ULL;
    bool known = false;
    if (transform && cache) {
        // everything the map is made of
        auto mix = [&key](std::uint64_t v) {
            key = (key ^ v) * 1099511628211ULL;
            key ^= key >> 29;
        };
        mix(window), mix(min_count), mix(dim), mix(documents), mix(types);
        for (std::uint64_t v : t.first) mix(v);
        for (std::uint32_t w : t.type) mix(w);
        for (char c : has) mix(static_cast<std::uint64_t>(c));
        for (double v : vectors) {
            std::uint64_t bits;
            std::memcpy(&bits, &v, sizeof bits);
            mix(bits);
        }
        known = cache->filled && cache->key == key;
        if (known) map = cache->map, map_words = cache->words;
    }
    if (transform && !known) {
        std::vector<double> count(types, 0), seen(types, 0), mean(types * dim, 0);
        for (std::size_t doc = 0; doc < documents; ++doc) {
            if (cancel()) return {};
            for (std::uint64_t i = t.first[doc]; i < t.first[doc + 1]; ++i) {
                const std::uint32_t w = t.type[i];
                if (w == kGap || !has[w]) continue;
                ++count[w];
                const std::size_t n = around(i, t.first[doc], t.first[doc + 1]);
                seen[w] += n;
                for (std::size_t d = 0; d < dim; ++d) mean[w * dim + d] += sum[d];
            }
        }
        std::vector<double> uu(dim * dim, 0), uv(dim * dim, 0);
        std::size_t used = 0;
        for (std::size_t w = 0; w < types; ++w) {
            if (!(count[w] >= min_count && count[w] > 1 && seen[w] > 0)) continue;
            if (w % 256 == 0 && cancel()) return {};
            const double weight = std::log(count[w]);
            double* u = &mean[w * dim];
            for (std::size_t d = 0; d < dim; ++d) u[d] /= seen[w];
            for (std::size_t c = 0; c < dim; ++c) {
                const double a = weight * u[c];
                for (std::size_t d = 0; d < dim; ++d) uu[c * dim + d] += a * u[d], uv[c * dim + d] += a * vectors[w * dim + d];
            }
            ++used;
        }
        // a map with dim x dim cells needs more words than dimensions
        if (used >= 2 * dim && solve(uu, uv, dim, dim)) map = uv, map_words = used;
        if (cache) cache->filled = true, cache->key = key, cache->map = map, cache->words = map_words;
    }
    std::vector<double> mapped(dim);
    for (std::size_t doc = 0; doc < documents; ++doc) {
        if (!use[doc]) continue;
        if (cancel()) return {};
        for (std::uint64_t i = t.first[doc]; i < t.first[doc + 1]; ++i) {
            const std::uint32_t w = t.type[i];
            if (w == kGap || !target[w]) continue;
            const std::size_t n = around(i, t.first[doc], t.first[doc + 1]);
            if (!n) continue;
            for (double& v : sum) v /= n;
            if (!map.empty()) {
                std::fill(mapped.begin(), mapped.end(), 0.0);
                for (std::size_t c = 0; c < dim; ++c)
                    for (std::size_t d = 0; d < dim; ++d) mapped[d] += sum[c] * map[c * dim + d];
                out.value.insert(out.value.end(), mapped.begin(), mapped.end());
            } else
                out.value.insert(out.value.end(), sum.begin(), sum.end());
            out.document.push_back(doc);
        }
    }
    return out;
}

Regression embedding_regression(const std::vector<double>& y, std::size_t dim, const std::vector<double>& x,
                                std::size_t p, const std::vector<std::size_t>& cluster, std::size_t permutations,
                                std::uint64_t seed, const std::function<bool()>& cancel) {
    const std::size_t n = x.size() / p;
    Regression out;
    for (std::size_t c : cluster) out.clusters = std::max(out.clusters, c + 1);
    if (out.clusters < 2) throw std::runtime_error("the occurrences are all in one document or cluster");
    // the rows of each cluster together, and one of them to take its values of x from
    std::vector<std::size_t> all(n), one(out.clusters);
    std::iota(all.begin(), all.end(), std::size_t{0});
    std::stable_sort(all.begin(), all.end(), [&](std::size_t a, std::size_t b) { return cluster[a] < cluster[b]; });
    for (std::size_t i = 0; i < n; ++i) one[cluster[i]] = i;
    if (permutations)
        for (std::size_t i = 0; i < n; ++i)
            if (!std::equal(&x[i * p], &x[i * p] + p, &x[one[cluster[i]] * p]))
                throw std::runtime_error("by() varies within a cluster, so clusters cannot be permuted: "
                                         "use a finer cluster() or permutations(0)");
    std::vector<double> b, norm;
    if (!fit(y, dim, x, p, all, all, cluster, out.coefficient, out.norm))
        throw std::runtime_error("the variables of by() are collinear");
    std::mt19937_64 random(seed);
    auto shuffle = [&](std::vector<std::size_t>& v) {
        for (std::size_t i = v.size(); i > 1; --i) std::swap(v[i - 1], v[random() % i]);
    };
    // jackknife: group g holds the clusters at places g, g + groups, ... of a random order
    out.groups = std::min<std::size_t>(out.clusters, 1000);
    std::vector<std::size_t> order(out.clusters), group(out.clusters), rows;
    std::iota(order.begin(), order.end(), std::size_t{0});
    if (out.groups < out.clusters) shuffle(order);
    for (std::size_t i = 0; i < out.clusters; ++i) group[order[i]] = i % out.groups;
    std::vector<double> values;
    for (std::size_t g = 0; g < out.groups; ++g) {
        if (cancel()) return {};
        rows.clear();
        for (std::size_t i : all)
            if (group[cluster[i]] != g) rows.push_back(i);
        if (rows.size() > p && fit(y, dim, x, p, rows, rows, cluster, b, norm)) values.insert(values.end(), norm.begin(), norm.end());
    }
    const std::size_t kept = values.size() / p;
    out.error.assign(p, 0);
    for (std::size_t j = 0; j < p; ++j) {
        double mean = 0, square = 0;
        for (std::size_t g = 0; g < kept; ++g) mean += values[g * p + j] / kept;
        for (std::size_t g = 0; g < kept; ++g) square += (values[g * p + j] - mean) * (values[g * p + j] - mean);
        out.error[j] = kept > 1 ? std::sqrt(square * (kept - 1) / kept) : -1;  // -1: cannot be estimated
    }
    // permutations: each cluster takes the values of x of another one, all its occurrences together
    std::vector<double> above(p, 0);
    std::vector<std::size_t> given(out.clusters), with(n);
    std::iota(given.begin(), given.end(), std::size_t{0});
    std::size_t done = 0;
    for (std::size_t r = 0; r < permutations; ++r) {
        if (cancel()) return {};
        shuffle(given);
        for (std::size_t i = 0; i < n; ++i) with[i] = one[given[cluster[all[i]]]];
        if (!fit(y, dim, x, p, all, with, cluster, b, norm)) continue;
        ++done;
        // a tie must count although the sums were taken in another order
        for (std::size_t j = 0; j < p; ++j) above[j] += norm[j] >= out.norm[j] - 1e-12 * std::abs(out.norm[j]);
    }
    out.pvalue.assign(p, -1);
    for (std::size_t j = 0; j < p && done; ++j) out.pvalue[j] = above[j] / done;
    return out;
}

}  // namespace tx
