#include "tx/decompose.hpp"

#include <algorithm>
#include <cmath>
#include <numeric>
#include <stdexcept>
#include <string>
#include <unordered_map>
#include <unordered_set>

#include "tx/text.hpp"

namespace tx {

bool leading_svd(std::size_t rows, std::size_t cols, const std::vector<std::uint64_t>& first,
                 const std::vector<std::uint32_t>& column, const std::vector<double>& value, std::size_t k,
                 const std::function<bool()>& cancel, Svd& out) {
    Sparse a;
    a.n = rows + cols;
    std::vector<std::uint64_t> per(cols, 0);
    for (std::uint32_t c : column) ++per[c];
    a.first.assign(a.n + 1, 0);
    for (std::size_t r = 0; r < rows; ++r) a.first[r + 1] = a.first[r] + (first[r + 1] - first[r]);
    for (std::size_t c = 0; c < cols; ++c) a.first[rows + c + 1] = a.first[rows + c] + per[c];
    a.column.resize(2 * column.size());
    a.value.resize(2 * column.size());
    std::vector<std::uint64_t> next(a.first.begin(), a.first.end() - 1);
    for (std::size_t r = 0; r < rows; ++r)
        for (std::uint64_t i = first[r]; i < first[r + 1]; ++i) {
            const std::size_t c = rows + column[i];
            a.column[next[r]] = static_cast<std::uint32_t>(c), a.value[next[r]++] = value[i];
            a.column[next[c]] = static_cast<std::uint32_t>(r), a.value[next[c]++] = value[i];
        }
    k = std::min(k, std::min(rows, cols));
    Eigen e;
    // eigenvalues come in pairs d and -d, so twice as many are wanted
    if (!leading_eigen(a, std::min(2 * k, a.n), cancel, e)) return false;
    std::vector<std::size_t> order;
    for (std::size_t j = 0; j < e.k; ++j)
        if (e.values[j] > 0) order.push_back(j);
    std::sort(order.begin(), order.end(), [&](std::size_t x, std::size_t y) { return e.values[x] > e.values[y]; });
    if (order.size() > k) order.resize(k);
    out.k = order.size();
    out.d.clear();
    out.u.assign(rows * out.k, 0);
    out.v.assign(cols * out.k, 0);
    for (std::size_t j = 0; j < out.k; ++j) {
        const std::size_t from = order[j];
        out.d.push_back(e.values[from]);
        double nu = 0, nv = 0, top = 0, sign = 1;
        for (std::size_t r = 0; r < rows; ++r) nu += e.vectors[r * e.k + from] * e.vectors[r * e.k + from];
        for (std::size_t c = 0; c < cols; ++c) {
            const double x = e.vectors[(rows + c) * e.k + from];
            nv += x * x;
            if (std::fabs(x) > top) top = std::fabs(x), sign = x > 0 ? 1 : -1;  // the sign: largest loading positive
        }
        for (std::size_t r = 0; r < rows; ++r) out.u[r * out.k + j] = sign * e.vectors[r * e.k + from] / std::sqrt(nu);
        for (std::size_t c = 0; c < cols; ++c) out.v[c * out.k + j] = sign * e.vectors[(rows + c) * e.k + from] / std::sqrt(nv);
    }
    return true;
}

std::vector<Sentence> lexrank(const std::vector<std::string>& texts, double threshold, double damping,
                              const std::function<bool()>& cancel) {
    std::vector<Sentence> out;
    std::vector<std::unordered_map<std::string, double>> bags;
    std::unordered_map<std::string, double> df;
    std::vector<std::size_t> from{0};
    std::vector<Piece> pieces;
    for (std::size_t d = 0; d < texts.size(); ++d) {
        std::uint32_t number = 0;
        for (const auto& part : segments(texts[d], Unit::sentence, 1, 0)) {
            const std::string s = texts[d].substr(part.first, part.second);
            split(s, true, pieces);
            std::unordered_map<std::string, double> bag;
            for (const Piece& p : pieces)
                if (p.kind == Kind::word || p.kind == Kind::number) ++bag[lowercase(s.substr(p.start, p.length))];
            if (bag.empty()) continue;
            for (const auto& w : bag) ++df[w.first];
            bags.push_back(std::move(bag));
            out.push_back({static_cast<std::uint32_t>(d), ++number, static_cast<std::uint32_t>(part.first),
                           static_cast<std::uint32_t>(part.second), 0, 0});
        }
        from.push_back(out.size());
        if ((d & 255) == 0 && cancel && cancel()) return {};
    }
    const double all = static_cast<double>(bags.size());
    for (std::size_t d = 0; d < texts.size(); ++d) {
        const std::size_t a = from[d], n = from[d + 1] - a;
        if (!n) continue;
        // every sentence is compared with every other one, and every pair that is alike is kept: gigabytes from there on
        if (n > 10000)
            throw std::length_error("a document has " + std::to_string(n) + " sentences; at most 10000 are ranked: split long "
                                    "documents first, with tx reshape, by(chunk)");
        if ((d & 63) == 0 && cancel && cancel()) return {};
        std::vector<double> norm(n, 0);
        for (std::size_t i = 0; i < n; ++i) {
            for (const auto& w : bags[a + i]) {
                const double x = w.second * std::log(all / df[w.first]);
                norm[i] += x * x;
            }
            norm[i] = std::sqrt(norm[i]);
        }
        std::vector<std::vector<std::size_t>> edges(n);
        for (std::size_t i = 0; i < n; ++i)
            for (std::size_t j = i + 1; j < n; ++j) {
                const auto& small = bags[a + i].size() <= bags[a + j].size() ? bags[a + i] : bags[a + j];
                const auto& large = &small == &bags[a + i] ? bags[a + j] : bags[a + i];
                double dot = 0;
                for (const auto& w : small) {
                    const auto it = large.find(w.first);
                    if (it == large.end()) continue;
                    const double idf = std::log(all / df[w.first]);
                    dot += w.second * it->second * idf * idf;
                }
                if (norm[i] > 0 && norm[j] > 0 && dot / (norm[i] * norm[j]) > threshold)
                    edges[i].push_back(j), edges[j].push_back(i);
            }
        std::vector<double> score(n, 1.0 / n), next(n);
        for (int step = 0; step < 200; ++step) {
            double loose = 0;  // sentences joined to none give their weight to all
            for (std::size_t i = 0; i < n; ++i)
                if (edges[i].empty()) loose += score[i];
            std::fill(next.begin(), next.end(), (1 - damping) / n + damping * loose / n);
            for (std::size_t i = 0; i < n; ++i)
                for (std::size_t j : edges[i]) next[j] += damping * score[i] / edges[i].size();
            double change = 0;
            for (std::size_t i = 0; i < n; ++i) change += std::fabs(next[i] - score[i]);
            score.swap(next);
            if (change < 1e-10) break;
        }
        std::vector<std::size_t> order(n);
        std::iota(order.begin(), order.end(), std::size_t(0));
        std::stable_sort(order.begin(), order.end(), [&](std::size_t i, std::size_t j) { return score[i] > score[j] + 1e-12; });
        for (std::size_t r = 0; r < n; ++r) {
            out[a + order[r]].score = score[order[r]];
            out[a + order[r]].rank = static_cast<std::uint32_t>(r + 1);
        }
    }
    return out;
}

std::vector<double> seed_polarity(const Dtm& m, const std::vector<std::vector<std::uint32_t>>& high,
                                  const std::vector<std::vector<std::uint32_t>>& low, std::size_t k,
                                  const std::function<bool()>& cancel) {
    const std::size_t rows = m.first.size() - 1, cols = m.terms.size();
    std::vector<double> value(m.count.begin(), m.count.end());
    Svd svd;
    k = std::min(k, std::min(rows, cols) - 1);
    if (!leading_svd(rows, cols, m.first, m.term, value, k, cancel, svd)) return {};
    std::vector<double> length(cols, 0);
    for (std::size_t w = 0; w < cols; ++w) {
        for (std::size_t j = 0; j < svd.k; ++j) length[w] += svd.v[w * svd.k + j] * svd.v[w * svd.k + j];
        length[w] = std::sqrt(length[w]);
    }
    // the weighted sum of the seeds' unit vectors: each end's patterns share a weight of one
    std::vector<double> pole(svd.k, 0);
    auto add = [&](const std::vector<std::vector<std::uint32_t>>& seeds, double sign) {
        for (const auto& words : seeds)
            for (std::uint32_t w : words)
                if (length[w] > 0)
                    for (std::size_t j = 0; j < svd.k; ++j)
                        pole[j] += sign / seeds.size() / words.size() * svd.v[w * svd.k + j] / length[w];
    };
    add(high, 1);
    add(low, -1);
    std::vector<double> out(cols, 0);
    for (std::size_t w = 0; w < cols; ++w)
        if (length[w] > 0)
            for (std::size_t j = 0; j < svd.k; ++j) out[w] += svd.v[w * svd.k + j] / length[w] * pole[j];
    return out;
}

}  // namespace tx
