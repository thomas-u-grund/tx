#include "tx/wordvec.hpp"

#include <algorithm>
#include <cmath>
#include <numeric>
#include <random>
#include <unordered_map>

namespace tx {
namespace {

// sqrt(a a + b b) without overflow. Not std::hypot: on Linux it needs a newer glibc than the plugin may.
double length(double a, double b) {
    a = std::fabs(a), b = std::fabs(b);
    if (a < b) std::swap(a, b);
    return a == 0 ? 0 : a * std::sqrt(1 + (b / a) * (b / a));
}

// Eigenvalues (d) and eigenvectors (columns of z, m x m by row) of a tridiagonal matrix, by implicit QL. e[i] is the
// element between i and i+1.
void tridiagonal(std::vector<double>& d, std::vector<double> e, std::vector<double>& z) {
    const std::size_t m = d.size();
    z.assign(m * m, 0);
    for (std::size_t i = 0; i < m; ++i) z[i * m + i] = 1;
    e.resize(m, 0);
    if (m) e[m - 1] = 0;
    for (std::size_t l = 0; l < m; ++l) {
        for (int iter = 0; iter < 60; ++iter) {
            std::size_t n = l;
            for (; n + 1 < m; ++n)
                if (std::fabs(e[n]) <= 1e-16 * (std::fabs(d[n]) + std::fabs(d[n + 1]))) break;
            if (n == l) break;
            double g = (d[l + 1] - d[l]) / (2 * e[l]);
            double r = length(g, 1.0);
            g = d[n] - d[l] + e[l] / (g + (g >= 0 ? r : -r));
            double s = 1, c = 1, p = 0;
            std::size_t i = n;
            while (i-- > l) {
                double f = s * e[i], b = c * e[i];
                r = length(f, g);
                e[i + 1] = r;
                if (r == 0) {
                    d[i + 1] -= p;
                    e[n] = 0;
                    break;
                }
                s = f / r;
                c = g / r;
                g = d[i + 1] - p;
                r = (d[i] - g) * s + 2 * c * b;
                p = s * r;
                d[i + 1] = g + p;
                g = c * r - b;
                for (std::size_t k = 0; k < m; ++k) {
                    double* row = &z[k * m];
                    const double next = row[i + 1];
                    row[i + 1] = s * row[i] + c * next;
                    row[i] = c * row[i] - s * next;
                }
            }
            if (r == 0 && i + 1 > l) continue;
            d[l] -= p;
            e[l] = g;
            e[n] = 0;
        }
    }
}

struct Random {
    std::uint64_t state = 0x9E3779B97F4A7C15ull;
    double operator()() {
        state ^= state << 13;
        state ^= state >> 7;
        state ^= state << 17;
        return static_cast<double>(state >> 11) * 0x1.0p-53 - 0.5;
    }
};

double dot(const std::vector<double>& a, const std::vector<double>& b) {
    return std::inner_product(a.begin(), a.end(), b.begin(), 0.0);
}

// Removes from w its parts along the basis (twice, for accuracy) and returns what is left of its length.
double orthogonalise(std::vector<double>& w, const std::vector<std::vector<double>>& basis) {
    for (int pass = 0; pass < 2; ++pass)
        for (const auto& q : basis) {
            const double x = dot(w, q);
            for (std::size_t i = 0; i < w.size(); ++i) w[i] -= x * q[i];
        }
    return std::sqrt(dot(w, w));
}

}  // namespace

bool leading_eigen(const Sparse& a, std::size_t k, const std::function<bool()>& cancel, Eigen& out) {
    const std::size_t n = a.n;
    k = std::min(k, n);
    out = Eigen();
    out.k = k;
    if (k == 0) return true;
    Random random;
    std::vector<std::vector<double>> basis;
    std::vector<double> alpha, beta, w(n), q(n);
    for (auto& x : q) x = random();
    const double length = std::sqrt(dot(q, q));
    for (auto& x : q) x /= length;
    std::size_t target = std::min(n, 2 * k + 40);
    double scale = 0;
    std::vector<double> d, z;
    std::vector<std::size_t> order;
    for (;;) {
        while (basis.size() < target) {
            if (cancel && basis.size() % 16 == 0 && cancel()) return false;
            basis.push_back(q);
            for (std::size_t r = 0; r < n; ++r) {
                double s = 0;
                for (std::uint64_t i = a.first[r]; i < a.first[r + 1]; ++i) s += a.value[i] * q[a.column[i]];
                w[r] = s;
            }
            alpha.push_back(dot(w, q));
            double b = orthogonalise(w, basis);
            scale = std::max(scale, std::fabs(alpha.back()) + b);
            if (basis.size() == n) {
                beta.push_back(0);
                break;
            }
            if (b <= 1e-12 * std::max(scale, 1.0)) {  // the space so far is closed: go on from a new direction
                for (auto& x : w) x = random();
                const double left = orthogonalise(w, basis);
                for (auto& x : w) x /= left;
                beta.push_back(0);
            } else {
                for (auto& x : w) x /= b;
                beta.push_back(b);
            }
            q = w;
        }
        const std::size_t m = basis.size();
        d = alpha;
        tridiagonal(d, beta, z);
        order.resize(m);
        std::iota(order.begin(), order.end(), std::size_t{0});
        std::stable_sort(order.begin(), order.end(),
                         [&](std::size_t i, std::size_t j) { return std::fabs(d[i]) > std::fabs(d[j]); });
        bool done = m == n;
        if (!done) {
            done = true;
            for (std::size_t i = 0; i < k && done; ++i)
                done = std::fabs(beta.back() * z[(m - 1) * m + order[i]]) <= 1e-10 * std::max(scale, 1e-300);
        }
        if (done) break;
        target = std::min(n, m + k / 2 + 40);
    }
    const std::size_t m = basis.size();
    out.values.resize(k);
    out.vectors.assign(n * k, 0);
    for (std::size_t c = 0; c < k; ++c) {
        out.values[c] = d[order[c]];
        for (std::size_t j = 0; j < m; ++j) {
            const double x = z[j * m + order[c]];
            for (std::size_t r = 0; r < n; ++r) out.vectors[r * k + c] += x * basis[j][r];
        }
    }
    return true;
}

bool word_vectors(const Tokens& t, const WordOptions& options, const std::function<bool()>& cancel, WordVectors& out) {
    out = WordVectors();
    const std::size_t window = std::max<std::size_t>(options.window, 1);
    std::vector<std::uint64_t> occurs(t.types.size(), 0);
    std::unordered_map<std::uint64_t, std::uint64_t> together;  // (smaller, larger) word
    std::uint64_t words = 0, short_docs = 0;
    std::vector<std::uint32_t> text, seen;
    for (std::size_t d = 0; d < t.docs.ids.size(); ++d) {
        if (cancel && d % 1024 == 0 && cancel()) return false;
        text.clear();
        for (std::uint64_t i = t.first[d]; i < t.first[d + 1]; ++i)
            if (t.type[i] != kGap) text.push_back(t.type[i]);
        for (std::uint32_t w : text) ++occurs[w];
        words += text.size();
        if (text.size() < window) {
            ++short_docs;  // R counts such a document as one empty pair
            continue;
        }
        for (std::size_t s = 0; s + window <= text.size(); ++s) {
            seen.assign(text.begin() + s, text.begin() + s + window);
            std::sort(seen.begin(), seen.end());
            seen.erase(std::unique(seen.begin(), seen.end()), seen.end());
            for (std::size_t i = 0; i < seen.size(); ++i)
                for (std::size_t j = i; j < seen.size(); ++j)
                    ++together[(static_cast<std::uint64_t>(seen[i]) << 32) | seen[j]];
        }
    }
    // the total counts both orders of a pair of different words
    double total = static_cast<double>(short_docs);
    for (const auto& pair : together)
        total += static_cast<double>(pair.second) * ((pair.first >> 32) == (pair.first & 0xFFFFFFFFu) ? 1 : 2);

    std::vector<std::pair<std::uint64_t, std::uint64_t>> kept;
    for (const auto& pair : together)
        if (pair.second > options.min_count) kept.push_back(pair);
    std::sort(kept.begin(), kept.end());
    std::vector<char> used(t.types.size(), 0);
    for (const auto& pair : kept) used[pair.first >> 32] = used[pair.first & 0xFFFFFFFFu] = 1;
    for (std::uint32_t w = 0; w < t.types.size(); ++w)
        if (used[w]) out.word.push_back(w);
    std::stable_sort(out.word.begin(), out.word.end(),
                     [&](std::uint32_t a, std::uint32_t b) { return occurs[a] > occurs[b]; });
    std::vector<std::uint32_t> row(t.types.size(), 0);
    for (std::size_t i = 0; i < out.word.size(); ++i) {
        row[out.word[i]] = static_cast<std::uint32_t>(i);
        out.count.push_back(occurs[out.word[i]]);
    }

    Sparse a;
    a.n = out.word.size();
    a.first.assign(a.n + 1, 0);
    for (const auto& pair : kept) {
        const std::uint32_t x = row[pair.first >> 32], y = row[pair.first & 0xFFFFFFFFu];
        ++a.first[x + 1];
        if (x != y) ++a.first[y + 1];
    }
    for (std::size_t i = 0; i < a.n; ++i) a.first[i + 1] += a.first[i];
    a.column.resize(a.first[a.n]);
    a.value.resize(a.first[a.n]);
    std::vector<std::uint64_t> at(a.first.begin(), a.first.end() - 1);
    const double all = static_cast<double>(words);
    for (const auto& pair : kept) {
        const std::uint32_t u = pair.first >> 32, v = pair.first & 0xFFFFFFFFu;
        const double pmi = std::log10(pair.second / total / (occurs[u] / all) / (occurs[v] / all));
        const std::uint32_t x = row[u], y = row[v];
        a.column[at[x]] = y;
        a.value[at[x]++] = pmi;
        if (x != y) {
            a.column[at[y]] = x;
            a.value[at[y]++] = pmi;
        }
    }
    out.pairs = a.value.size();
    Eigen e;
    if (!leading_eigen(a, options.dim, cancel, e)) return false;
    out.dim = e.k;
    out.value = std::move(e.vectors);
    return true;
}

bool glove(const Tokens& t, const GloveOptions& o, const std::function<bool()>& cancel, WordVectors& out) {
    out = WordVectors();
    const std::size_t window = std::max<std::size_t>(o.window, 1), dim = o.dim;
    std::vector<std::uint64_t> occurs(t.types.size(), 0);
    for (std::uint32_t w : t.type)
        if (w != kGap) ++occurs[w];
    for (std::uint32_t w = 0; w < t.types.size(); ++w)
        if (occurs[w] >= std::max<std::size_t>(o.min_count, 1)) out.word.push_back(w);
    std::stable_sort(out.word.begin(), out.word.end(),
                     [&](std::uint32_t a, std::uint32_t b) { return occurs[a] > occurs[b]; });
    const std::size_t n = out.word.size();
    std::vector<std::uint32_t> row(t.types.size(), kGap);
    for (std::size_t i = 0; i < n; ++i) row[out.word[i]] = static_cast<std::uint32_t>(i), out.count.push_back(occurs[out.word[i]]);

    std::unordered_map<std::uint64_t, double> together;
    std::vector<std::uint32_t> text;
    for (std::size_t d = 0; d < t.docs.ids.size(); ++d) {
        if (cancel && d % 1024 == 0 && cancel()) return false;
        text.clear();
        // words left out keep no place, as in the GloVe code
        for (std::uint64_t i = t.first[d]; i < t.first[d + 1]; ++i)
            if (t.type[i] != kGap && row[t.type[i]] != kGap) text.push_back(row[t.type[i]]);
        for (std::size_t i = 0; i < text.size(); ++i)
            for (std::size_t j = i >= window ? i - window : 0; j < i; ++j) {
                const std::uint32_t a = std::min(text[i], text[j]), b = std::max(text[i], text[j]);
                together[(static_cast<std::uint64_t>(a) << 32) | b] += 1.0 / (i - j);
            }
    }
    struct Cell {
        std::uint32_t a, b;
        double x;
    };
    std::vector<std::pair<std::uint64_t, double>> sorted(together.begin(), together.end());
    std::sort(sorted.begin(), sorted.end());
    std::vector<Cell> cells;
    for (const auto& s : sorted) {
        const std::uint32_t a = static_cast<std::uint32_t>(s.first >> 32), b = static_cast<std::uint32_t>(s.first);
        cells.push_back({a, b, a == b ? 2 * s.second : s.second});  // both orders
        if (a != b) cells.push_back({b, a, s.second});
    }
    out.pairs = cells.size();
    out.dim = dim;
    std::mt19937_64 random(o.seed);
    auto uniform = [&] { return static_cast<double>(random() >> 11) * 0x1.0p-53; };
    // main and context vectors, each with a bias in the last place
    const std::size_t m = dim + 1;
    std::vector<double> main(n * m), context(n * m), gm(n * m, 1), gc(n * m, 1);
    for (double& v : main) v = (uniform() - .5) / m;
    for (double& v : context) v = (uniform() - .5) / m;
    for (std::size_t it = 0; it < o.iterations; ++it) {
        if (cancel && cancel()) return false;
        for (std::size_t i = cells.size(); i > 1; --i) std::swap(cells[i - 1], cells[random() % i]);
        for (const Cell& c : cells) {
            double *u = &main[c.a * m], *v = &context[c.b * m], *su = &gm[c.a * m], *sv = &gc[c.b * m];
            double diff = u[dim] + v[dim] - std::log(c.x);
            for (std::size_t j = 0; j < dim; ++j) diff += u[j] * v[j];
            const double weighted = (c.x < o.x_max ? std::pow(c.x / o.x_max, o.alpha) : 1) * diff;
            for (std::size_t j = 0; j < dim; ++j) {
                const double du = weighted * v[j], dv = weighted * u[j];
                u[j] -= o.rate * du / std::sqrt(su[j]);
                v[j] -= o.rate * dv / std::sqrt(sv[j]);
                su[j] += du * du;
                sv[j] += dv * dv;
            }
            u[dim] -= o.rate * weighted / std::sqrt(su[dim]);
            v[dim] -= o.rate * weighted / std::sqrt(sv[dim]);
            su[dim] += weighted * weighted;
            sv[dim] += weighted * weighted;
        }
    }
    out.value.resize(n * dim);
    for (std::size_t i = 0; i < n; ++i)
        for (std::size_t j = 0; j < dim; ++j) out.value[i * dim + j] = main[i * m + j] + context[i * m + j];
    return true;
}

bool word2vec(const Tokens& t, const NetOptions& o, const std::function<bool()>& cancel, WordVectors& out,
              std::vector<double>& documents) {
    out = WordVectors();
    documents.clear();
    const std::size_t dim = o.dim, window = std::max<std::size_t>(o.window, 1), docs = t.docs.ids.size();
    std::vector<std::uint64_t> occurs(t.types.size(), 0);
    for (std::uint32_t w : t.type)
        if (w != kGap) ++occurs[w];
    for (std::uint32_t w = 0; w < t.types.size(); ++w)
        if (occurs[w] >= std::max<std::size_t>(o.min_count, 1)) out.word.push_back(w);
    std::stable_sort(out.word.begin(), out.word.end(),
                     [&](std::uint32_t a, std::uint32_t b) { return occurs[a] > occurs[b]; });
    const std::size_t n = out.word.size();
    out.dim = dim;
    if (n < 2) return true;
    std::vector<std::uint32_t> row(t.types.size(), kGap);
    double total = 0;
    for (std::size_t i = 0; i < n; ++i) {
        row[out.word[i]] = static_cast<std::uint32_t>(i);
        out.count.push_back(occurs[out.word[i]]);
        total += static_cast<double>(occurs[out.word[i]]);
    }
    // words to draw as wrong answers: in proportion to count^0.75
    std::vector<double> upto(n);
    double sum = 0;
    for (std::size_t i = 0; i < n; ++i) upto[i] = sum += std::pow(static_cast<double>(out.count[i]), 0.75);

    std::mt19937_64 random(o.seed);
    auto uniform = [&] { return static_cast<double>(random() >> 11) * 0x1.0p-53; };
    std::vector<float> in(n * dim), outer(n * dim, 0), doc(o.documents ? docs * dim : 0), hidden(dim), change(dim);
    for (float& v : in) v = static_cast<float>((uniform() - 0.5) / dim);
    for (float& v : doc) v = static_cast<float>((uniform() - 0.5) / dim);

    std::uint64_t done = 0;
    const double whole = total * static_cast<double>(std::max<std::size_t>(o.iterations, 1)) + 1;
    float alpha = static_cast<float>(o.rate);
    // one example: the vector from predicts the word; change collects what from should move by
    auto learn = [&](const float* from, std::uint32_t word) {
        for (std::size_t k = 0; k <= o.negative; ++k) {
            std::uint32_t target = word;
            if (k) {
                target = static_cast<std::uint32_t>(std::upper_bound(upto.begin(), upto.end(), uniform() * sum) - upto.begin());
                if (target >= n) target = static_cast<std::uint32_t>(n - 1);
                if (target == word) continue;
            }
            float* to = outer.data() + target * dim;
            float f = 0;
            for (std::size_t c = 0; c < dim; ++c) f += from[c] * to[c];
            const float said = f > 6 ? 1.0f : f < -6 ? 0.0f : 1.0f / (1.0f + std::exp(-f));
            const float g = ((k ? 0.0f : 1.0f) - said) * alpha;
            for (std::size_t c = 0; c < dim; ++c) change[c] += g * to[c];
            for (std::size_t c = 0; c < dim; ++c) to[c] += g * from[c];
        }
    };
    auto move = [&](float* v) {
        for (std::size_t c = 0; c < dim; ++c) v[c] += change[c];
    };
    std::vector<std::uint32_t> text;
    for (std::size_t pass = 0; pass < o.iterations; ++pass)
        for (std::size_t d = 0; d < docs; ++d) {
            if (cancel && d % 256 == 0 && cancel()) return false;
            alpha = static_cast<float>(o.rate * std::max(1e-4, 1 - static_cast<double>(done) / whole));
            text.clear();
            for (std::uint64_t i = t.first[d]; i < t.first[d + 1]; ++i) {
                if (t.type[i] == kGap || row[t.type[i]] == kGap) continue;
                const std::uint32_t w = row[t.type[i]];
                ++done;
                if (o.sample > 0) {  // frequent words are often passed over
                    const double share = o.sample * total / static_cast<double>(out.count[w]);
                    if ((std::sqrt(1 / share) + 1) * share < uniform()) continue;
                }
                text.push_back(w);
            }
            float* mine = o.documents ? doc.data() + d * dim : nullptr;
            for (std::size_t i = 0; i < text.size(); ++i) {
                const std::size_t reach = window - static_cast<std::size_t>(random() % window);
                const std::size_t low = i >= reach ? i - reach : 0, high = std::min(text.size(), i + reach + 1);
                if (o.skipgram) {
                    for (std::size_t j = low; j < high; ++j) {
                        if (j == i) continue;
                        std::fill(change.begin(), change.end(), 0.0f);
                        learn(in.data() + text[j] * dim, text[i]);
                        move(in.data() + text[j] * dim);
                    }
                    if (mine) {
                        std::fill(change.begin(), change.end(), 0.0f);
                        learn(mine, text[i]);
                        move(mine);
                    }
                } else {
                    std::fill(hidden.begin(), hidden.end(), 0.0f);
                    std::size_t around = 0;
                    for (std::size_t j = low; j < high; ++j) {
                        if (j == i) continue;
                        for (std::size_t c = 0; c < dim; ++c) hidden[c] += in[text[j] * dim + c];
                        ++around;
                    }
                    if (mine) {
                        for (std::size_t c = 0; c < dim; ++c) hidden[c] += mine[c];
                        ++around;
                    }
                    if (!around) continue;
                    for (float& v : hidden) v /= static_cast<float>(around);
                    std::fill(change.begin(), change.end(), 0.0f);
                    learn(hidden.data(), text[i]);
                    for (std::size_t j = low; j < high; ++j)
                        if (j != i) move(in.data() + text[j] * dim);
                    if (mine) move(mine);
                }
            }
        }
    out.value.assign(in.begin(), in.end());
    documents.assign(doc.begin(), doc.end());
    return true;
}

}  // namespace tx
