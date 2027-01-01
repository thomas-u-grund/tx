#include "tx/network.hpp"

#include <algorithm>
#include <cmath>

namespace tx {

TfIdf tf_idf(const Dtm& m) {
    TfIdf out;
    const std::size_t docs = m.docs.ids.size();
    std::vector<std::uint64_t> in(m.terms.size(), 0);
    for (std::uint32_t t : m.term) ++in[t];
    out.tf.resize(m.term.size());
    out.idf.resize(m.terms.size());
    // documents without a counted word are not documents here, as in a table of words
    std::size_t counted = 0;
    for (std::size_t d = 0; d < docs; ++d) {
        double total = 0;
        for (std::uint64_t i = m.first[d]; i < m.first[d + 1]; ++i) total += m.count[i];
        counted += total > 0;
        for (std::uint64_t i = m.first[d]; i < m.first[d + 1]; ++i) out.tf[i] = m.count[i] / total;
    }
    for (std::size_t t = 0; t < m.terms.size(); ++t)
        out.idf[t] = in[t] ? std::log(static_cast<double>(counted) / static_cast<double>(in[t])) : 0;
    return out;
}

std::vector<Tie> ties(const Dtm& m, bool words, std::size_t limit, bool& over) {
    over = false;
    const std::size_t docs = m.docs.ids.size(), terms = m.terms.size();
    std::vector<std::vector<std::pair<std::uint32_t, double>>> by_doc(docs), by_term(terms);
    if (!words) {
        const TfIdf w = tf_idf(m);
        std::vector<std::uint32_t> in(terms, 0);
        for (std::uint32_t t : m.term) ++in[t];
        for (std::size_t d = 0; d < docs; ++d)
            for (std::uint64_t i = m.first[d]; i < m.first[d + 1]; ++i) {
                const std::uint32_t t = m.term[i];
                const double x = w.tf[i] * w.idf[t];
                if (in[t] < 2 || x == 0) continue;
                by_doc[d].push_back({t, x});
                by_term[t].push_back({static_cast<std::uint32_t>(d), x});
            }
    } else {
        std::vector<double> total(terms, 0);
        for (std::size_t i = 0; i < m.term.size(); ++i) total[m.term[i]] += m.count[i];
        std::size_t used = 0;
        for (double x : total) used += x > 0;
        for (std::size_t d = 0; d < docs; ++d) {
            const double size = static_cast<double>(m.first[d + 1] - m.first[d]);
            if (size == 0) continue;
            const double idf = std::log(static_cast<double>(used) / size);
            if (idf == 0) continue;
            for (std::uint64_t i = m.first[d]; i < m.first[d + 1]; ++i) {
                const std::uint32_t t = m.term[i];
                const double x = m.count[i] / total[t] * idf;
                by_term[t].push_back({static_cast<std::uint32_t>(d), x});
                by_doc[d].push_back({t, x});
            }
        }
    }
    // the nodes are the rows of one list, what they share the other
    const auto& node = words ? by_term : by_doc;
    const auto& shared = words ? by_doc : by_term;
    std::vector<Tie> out;
    std::vector<double> sum(node.size(), 0);
    std::vector<std::uint32_t> touched;
    for (std::size_t a = 0; a < node.size(); ++a) {
        for (const auto& s : node[a])
            for (const auto& other : shared[s.first]) {
                if (other.first <= a) continue;
                if (sum[other.first] == 0) touched.push_back(other.first);
                sum[other.first] += s.second * other.second;
            }
        std::sort(touched.begin(), touched.end());
        for (std::uint32_t b : touched) {
            if (out.size() == limit) {
                over = true;
                return out;
            }
            out.push_back({static_cast<std::uint32_t>(a), b, sum[b]});
            sum[b] = 0;
        }
        touched.clear();
    }
    return out;
}

}  // namespace tx
