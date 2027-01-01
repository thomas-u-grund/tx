#include "tx/blockmodel.hpp"

#include <algorithm>
#include <cmath>
#include <random>

namespace tx {
namespace block {
namespace {

double unit(std::mt19937_64& random) { return static_cast<double>(random() >> 11) * 0x1.0p-53; }

std::size_t draw(const std::vector<double>& weight, std::mt19937_64& random) {
    double total = 0;
    for (double w : weight) total += w;
    double at = unit(random) * total;
    for (std::size_t i = 0; i + 1 < weight.size(); ++i) {
        at -= weight[i];
        if (at < 0) return i;
    }
    return weight.size() - 1;
}

}  // namespace

bool blockmodel(std::size_t nodes, const std::vector<std::pair<std::uint32_t, std::uint32_t>>& links, const Options& o,
                const std::function<bool()>& stop, Model& out) {
    const std::size_t k = o.k;
    std::vector<std::uint8_t> there(nodes * nodes, 0);
    for (const auto& l : links) {
        there[l.first * nodes + l.second] = 1;
        if (!o.directed) there[l.second * nodes + l.first] = 1;
    }
    std::mt19937_64 random(o.seed);
    bool have = false;
    // Without direction the two orders are one pair and the block matrix is symmetric.
    auto cell = [&](std::size_t a, std::size_t b) { return o.directed || a <= b ? a * k + b : b * k + a; };
    for (std::size_t start = 0; start < o.starts; ++start) {
        std::vector<std::uint8_t> zi(nodes * nodes, 0), zj(nodes * nodes, 0);
        std::vector<double> n(nodes * k, 0), yes(k * k, 0), no(k * k, 0);
        for (std::size_t i = 0; i < nodes; ++i) {
            // A start with each node mostly in one block mixes far better than one at random pair by pair.
            for (std::size_t j = o.directed ? 0 : i + 1; j < nodes; ++j) {
                if (i == j) continue;
                const std::size_t p = i * nodes + j;
                zi[p] = static_cast<std::uint8_t>(random() % k);
                zj[p] = static_cast<std::uint8_t>(random() % k);
                n[i * k + zi[p]] += 1;
                n[j * k + zj[p]] += 1;
                (there[p] ? yes : no)[cell(zi[p], zj[p])] += 1;
            }
        }
        std::vector<double> weight(k), share(nodes * k, 0), link(k * k, 0);
        const std::size_t burn = o.iterations / 2;
        std::size_t kept = 0;
        for (std::size_t it = 0; it < o.iterations; ++it) {
            if (stop && stop()) return false;
            for (std::size_t i = 0; i < nodes; ++i)
                for (std::size_t j = o.directed ? 0 : i + 1; j < nodes; ++j) {
                    if (i == j) continue;
                    const std::size_t p = i * nodes + j;
                    const bool y = there[p] != 0;
                    std::vector<double>& counts = y ? yes : no;
                    std::size_t a = zi[p];
                    const std::size_t b = zj[p];
                    counts[cell(a, b)] -= 1;
                    n[i * k + a] -= 1;
                    for (std::size_t c = 0; c < k; ++c) {
                        const std::size_t x = cell(c, b);
                        weight[c] = (n[i * k + c] + o.alpha) * ((y ? yes[x] + o.one : no[x] + o.zero) /
                                                               (yes[x] + no[x] + o.one + o.zero));
                    }
                    a = draw(weight, random);
                    n[i * k + a] += 1;
                    n[j * k + b] -= 1;
                    for (std::size_t c = 0; c < k; ++c) {
                        const std::size_t x = cell(a, c);
                        weight[c] = (n[j * k + c] + o.alpha) * ((y ? yes[x] + o.one : no[x] + o.zero) /
                                                               (yes[x] + no[x] + o.one + o.zero));
                    }
                    const std::size_t c = draw(weight, random);
                    n[j * k + c] += 1;
                    counts[cell(a, c)] += 1;
                    zi[p] = static_cast<std::uint8_t>(a);
                    zj[p] = static_cast<std::uint8_t>(c);
                }
            if (it >= burn && (it - burn) % 5 == 0) {
                ++kept;
                for (std::size_t i = 0; i < nodes; ++i) {
                    double total = 0;
                    for (std::size_t c = 0; c < k; ++c) total += n[i * k + c] + o.alpha;
                    for (std::size_t c = 0; c < k; ++c) share[i * k + c] += (n[i * k + c] + o.alpha) / total;
                }
                for (std::size_t a = 0; a < k; ++a)
                    for (std::size_t b = 0; b < k; ++b) {
                        const std::size_t x = cell(a, b);
                        link[a * k + b] += (yes[x] + o.one) / (yes[x] + no[x] + o.one + o.zero);
                    }
            }
        }
        for (double& v : share) v /= static_cast<double>(kept);
        for (double& v : link) v /= static_cast<double>(kept);
        double loglik = 0;
        for (std::size_t i = 0; i < nodes; ++i)
            for (std::size_t j = o.directed ? 0 : i + 1; j < nodes; ++j) {
                if (i == j) continue;
                double p = 0;
                for (std::size_t a = 0; a < k; ++a)
                    for (std::size_t b = 0; b < k; ++b) p += share[i * k + a] * link[a * k + b] * share[j * k + b];
                loglik += std::log(there[i * nodes + j] ? p : 1 - p);
            }
        if (!have || loglik > out.loglik) out = {share, link, loglik}, have = true;
    }
    // Largest block first.
    std::vector<double> size(k, 0);
    for (std::size_t i = 0; i < nodes; ++i)
        for (std::size_t c = 0; c < k; ++c) size[c] += out.share[i * k + c];
    std::vector<std::size_t> order(k);
    for (std::size_t c = 0; c < k; ++c) order[c] = c;
    std::stable_sort(order.begin(), order.end(), [&](std::size_t a, std::size_t b) { return size[a] > size[b]; });
    const Model was = out;
    for (std::size_t a = 0; a < k; ++a) {
        for (std::size_t i = 0; i < nodes; ++i) out.share[i * k + a] = was.share[i * k + order[a]];
        for (std::size_t b = 0; b < k; ++b) out.link[a * k + b] = was.link[order[a] * k + order[b]];
    }
    return true;
}

bool nubbi(const std::vector<std::uint64_t>& first, const std::vector<std::uint32_t>& term,
           const std::vector<double>& count, std::size_t terms, const std::vector<NubbiDoc>& docs,
           std::size_t entities, std::size_t pairs, const NubbiOptions& o, const std::function<bool()>& stop,
           Nubbi& out) {
    const std::size_t k = o.k, j = o.j;
    struct Word {
        std::uint32_t doc, term;
        std::uint16_t source, topic;  // source 0 first entity, 1 second, 2 the pair
    };
    std::vector<Word> words;
    for (std::size_t d = 0; d < docs.size(); ++d)
        for (std::uint64_t n = first[d]; n < first[d + 1]; ++n)
            for (long c = std::lround(count[n]); c > 0; --c)
                words.push_back({static_cast<std::uint32_t>(d), term[n], 0, 0});
    std::mt19937_64 random(o.seed);
    std::vector<double> ne(entities * k, 0), te(entities, 0), np(pairs * j, 0), tp(pairs, 0), from(pairs * 3, 0),
        kw(k * terms, 0), kt(k, 0), jw(j * terms, 0), jt(j, 0);
    auto count_word = [&](const Word& w, double by) {
        const NubbiDoc& d = docs[w.doc];
        if (w.source == 2) {
            np[d.pair * j + w.topic] += by, tp[d.pair] += by;
            jw[w.topic * terms + w.term] += by, jt[w.topic] += by;
        } else {
            const std::uint32_t e = w.source ? d.second : d.first;
            ne[e * k + w.topic] += by, te[e] += by;
            kw[w.topic * terms + w.term] += by, kt[w.topic] += by;
        }
        if (d.second != kNoEntity) from[d.pair * 3 + w.source] += by;
    };
    for (Word& w : words) {
        const bool both = docs[w.doc].second != kNoEntity;
        w.source = static_cast<std::uint16_t>(both ? random() % 3 : 0);
        w.topic = static_cast<std::uint16_t>(random() % (w.source == 2 ? j : k));
        count_word(w, 1);
    }
    const double v = static_cast<double>(terms);
    std::vector<double> weight;
    out = Nubbi{std::vector<double>(entities * k, 0), std::vector<double>(pairs * j, 0),
                std::vector<double>(pairs * 3, 0), std::vector<double>(k * terms, 0),
                std::vector<double>(j * terms, 0)};
    const std::size_t burn = o.iterations / 2;
    std::size_t kept = 0;
    for (std::size_t it = 0; it < o.iterations; ++it) {
        if (stop && stop()) return false;
        for (Word& w : words) {
            const NubbiDoc& d = docs[w.doc];
            const bool both = d.second != kNoEntity;
            count_word(w, -1);
            weight.assign(both ? 2 * k + j : k, 0);
            for (std::size_t s = 0; s < (both ? 2u : 1u); ++s) {
                const std::uint32_t e = s ? d.second : d.first;
                const double where = both ? (from[d.pair * 3 + s] + o.xi) : 1;
                const double total = te[e] + static_cast<double>(k) * o.alpha;
                for (std::size_t t = 0; t < k; ++t)
                    weight[s * k + t] = where * (ne[e * k + t] + o.alpha) / total * (kw[t * terms + w.term] + o.eta) /
                                        (kt[t] + v * o.eta);
            }
            if (both) {
                const double where = from[d.pair * 3 + 2] + o.xi;
                const double total = tp[d.pair] + static_cast<double>(j) * o.alpha;
                for (std::size_t t = 0; t < j; ++t)
                    weight[2 * k + t] = where * (np[d.pair * j + t] + o.alpha) / total *
                                        (jw[t * terms + w.term] + o.eta) / (jt[t] + v * o.eta);
            }
            const std::size_t at = draw(weight, random);
            w.source = static_cast<std::uint16_t>(!both || at < k ? 0 : at < 2 * k ? 1 : 2);
            w.topic = static_cast<std::uint16_t>(!both ? at : at < 2 * k ? at % k : at - 2 * k);
            count_word(w, 1);
        }
        if (it >= burn && (it - burn) % 10 == 0) {
            ++kept;
            for (std::size_t e = 0; e < entities; ++e)
                for (std::size_t t = 0; t < k; ++t)
                    out.entity[e * k + t] += (ne[e * k + t] + o.alpha) / (te[e] + static_cast<double>(k) * o.alpha);
            for (std::size_t p = 0; p < pairs; ++p) {
                for (std::size_t t = 0; t < j; ++t)
                    out.pair[p * j + t] += (np[p * j + t] + o.alpha) / (tp[p] + static_cast<double>(j) * o.alpha);
                const double total = from[p * 3] + from[p * 3 + 1] + from[p * 3 + 2] + 3 * o.xi;
                for (std::size_t s = 0; s < 3; ++s) out.source[p * 3 + s] += (from[p * 3 + s] + o.xi) / total;
            }
            for (std::size_t t = 0; t < k; ++t)
                for (std::size_t w = 0; w < terms; ++w)
                    out.topic[t * terms + w] += (kw[t * terms + w] + o.eta) / (kt[t] + v * o.eta);
            for (std::size_t t = 0; t < j; ++t)
                for (std::size_t w = 0; w < terms; ++w)
                    out.relation[t * terms + w] += (jw[t * terms + w] + o.eta) / (jt[t] + v * o.eta);
        }
    }
    for (auto* m : {&out.entity, &out.pair, &out.source, &out.topic, &out.relation})
        for (double& x : *m) x /= static_cast<double>(kept);
    return true;
}

}  // namespace block
}  // namespace tx
