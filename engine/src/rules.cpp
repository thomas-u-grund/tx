#include "tx/rules.hpp"

#include <algorithm>
#include <cmath>
#include <map>

namespace tx {
namespace {

using Bits = std::vector<std::uint64_t>;

std::size_t count_bits(const Bits& b) {
    std::size_t n = 0;
    for (std::uint64_t x : b)
        for (; x; x &= x - 1) ++n;
    return n;
}

struct Item {
    std::uint32_t word;
    Bits docs;
    std::size_t count;
};

struct Search {
    std::size_t least, maxlen, limit;
    const std::function<bool()>& stop;
    std::map<std::vector<std::uint32_t>, std::size_t> found;  // word sets, sorted, and their document counts
    std::vector<std::uint32_t> set;
    std::size_t steps = 0;

    // Depth first: extend the set by each later item that keeps it frequent.
    void extend(const std::vector<Item>& items) {
        for (std::size_t i = 0; i < items.size(); ++i) {
            if ((++steps & 255) == 0 && stop && stop()) throw RulesStopped{};
            set.push_back(items[i].word);
            std::vector<std::uint32_t> key = set;
            std::sort(key.begin(), key.end());
            found.emplace(std::move(key), items[i].count);
            if (found.size() > limit) throw TooManyRules{};
            if (set.size() < maxlen) {
                std::vector<Item> next;
                for (std::size_t j = i + 1; j < items.size(); ++j) {
                    Bits both = items[i].docs;
                    for (std::size_t w = 0; w < both.size(); ++w) both[w] &= items[j].docs[w];
                    const std::size_t n = count_bits(both);
                    if (n >= least) next.push_back({items[j].word, std::move(both), n});
                }
                extend(next);
            }
            set.pop_back();
        }
    }
};

}  // namespace

std::vector<Rule> association_rules(const Dtm& m, double support, double confidence, std::size_t maxlen,
                                    std::size_t limit, const std::function<bool()>& stop) {
    const std::size_t docs = m.docs.ids.size(), words = m.terms.size();
    if (!docs || !words) return {};
    const std::size_t least = std::max<std::size_t>(1, static_cast<std::size_t>(std::ceil(support * docs - 1e-9)));
    std::vector<std::size_t> df(words, 0);
    for (std::size_t i = 0; i < m.term.size(); ++i)
        if (m.count[i]) ++df[m.term[i]];
    std::vector<Item> items;
    std::vector<std::int64_t> at(words, -1);
    for (std::size_t t = 0; t < words; ++t) {
        if (df[t] < least) continue;
        if (items.size() >= 20000) throw TooManyRules{};
        at[t] = static_cast<std::int64_t>(items.size());
        items.push_back({static_cast<std::uint32_t>(t), Bits((docs + 63) / 64, 0), df[t]});
    }
    for (std::size_t d = 0; d < docs; ++d)
        for (std::uint64_t i = m.first[d]; i < m.first[d + 1]; ++i)
            if (m.count[i] && at[m.term[i]] >= 0) items[at[m.term[i]]].docs[d / 64] |= std::uint64_t(1) << (d % 64);
    Search search{least, std::max<std::size_t>(1, maxlen), limit, stop, {}, {}};
    search.extend(items);

    std::vector<Rule> rules;
    for (const auto& entry : search.found) {
        const std::vector<std::uint32_t>& set = entry.first;
        if (set.size() < 2) continue;
        for (std::size_t i = 0; i < set.size(); ++i) {
            std::vector<std::uint32_t> from = set;
            from.erase(from.begin() + i);
            const double c = static_cast<double>(entry.second) / search.found.at(from);
            if (c < confidence - 1e-12) continue;
            const double share = static_cast<double>(df[set[i]]) / docs;
            rules.push_back({std::move(from), set[i], static_cast<double>(entry.second) / docs, c, c / share, entry.second});
        }
    }
    std::stable_sort(rules.begin(), rules.end(), [](const Rule& a, const Rule& b) {
        return a.lift != b.lift ? a.lift > b.lift : a.support > b.support;
    });
    return rules;
}

}  // namespace tx
