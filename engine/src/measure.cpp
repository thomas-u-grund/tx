#include "tx/measure.hpp"

#include <set>
#include <algorithm>
#include <cmath>
#include <cstdlib>
#include <fstream>
#include <limits>
#include <numeric>
#include <stdexcept>
#include <system_error>
#include <thread>
#include <unordered_map>
#include <unordered_set>

#include "tx/analysis.hpp"
#include "tx/utf8.hpp"

namespace tx {

namespace {

void read_dic(std::istream& in, Dictionary& d, std::size_t number) {
    std::unordered_map<std::string, std::uint32_t> category;
    std::string line;
    bool words = false;
    while (std::getline(in, line)) {
        ++number;
        const std::string where = "dictionary line " + std::to_string(number);
        if (!valid_utf8(line.data(), line.size())) throw std::runtime_error(where + " is not valid UTF-8");
        std::vector<std::string> parts;
        std::size_t from = 0;
        const char* between = line.find('\t') != std::string::npos ? "\t\r" : " \r";
        while ((from = line.find_first_not_of(between, from)) != std::string::npos) {
            const std::size_t to = line.find_first_of(between, from);
            parts.push_back(line.substr(from, to - from));
            from = to;
        }
        if (parts.empty()) continue;
        if (parts[0] == "%" && !words) {
            words = true;
            continue;
        }
        if (parts.size() < 2) throw std::runtime_error(where + ": expected a number and a name, or a term and numbers");
        if (!words) {
            if (!category.emplace(parts[0], static_cast<std::uint32_t>(d.categories.size())).second)
                throw std::runtime_error(where + ": the number is used twice");
            d.categories.push_back(parts[1]);
            continue;
        }
        for (std::size_t i = 1; i < parts.size(); ++i) {
            const auto it = category.find(parts[i]);
            if (it == category.end())
                throw std::runtime_error(where + ": unknown category " + parts[i] + " (conditional entries are not read)");
            d.entries.push_back({it->second, parts[0], 1.0});
        }
    }
}

}  // namespace

Dictionary read_dictionary(const std::string& path) {
    std::ifstream in(path, std::ios::binary);
    if (!in) throw std::runtime_error("cannot read " + path);
    Dictionary d;
    std::unordered_map<std::string, std::uint32_t> ids;
    std::string line;
    std::size_t number = 0;
    auto trim = [](std::string s) {
        const auto from = s.find_first_not_of(" \t\r\""), to = s.find_last_not_of(" \t\r\"");
        return from == std::string::npos ? std::string() : s.substr(from, to - from + 1);
    };
    while (std::getline(in, line)) {
        ++number;
        if (number == 1 && line.compare(0, 3, "\xEF\xBB\xBF") == 0) line.erase(0, 3);
        const std::string where = "dictionary line " + std::to_string(number);
        if (!valid_utf8(line.data(), line.size())) throw std::runtime_error(where + " is not valid UTF-8");
        if (trim(line).empty()) continue;
        // the .dic format of LIWC: "%", a line "number name" per category, "%", then "term number number ..."
        if (d.entries.empty() && d.categories.empty() && trim(line) == "%") {
            read_dic(in, d, number);
            break;
        }
        const char separator = line.find('\t') != std::string::npos ? '\t' : ',';
        const std::size_t a = line.find(separator);
        if (a == std::string::npos) throw std::runtime_error(where + ": expected category and term");
        const std::size_t b = line.find(separator, a + 1);
        const std::string category = trim(line.substr(0, a));
        const std::string term = trim(line.substr(a + 1, b == std::string::npos ? b : b - a - 1));
        if (number == 1 && lowercase(category) == "category" && lowercase(term) == "term") continue;
        if (category.empty() || term.empty()) throw std::runtime_error(where + ": empty category or term");
        double weight = 1;
        if (b != std::string::npos) {
            const std::string w = trim(line.substr(b + 1));
            if (!w.empty()) {
                char* end = nullptr;
                weight = std::strtod(w.c_str(), &end);
                if (*end || !std::isfinite(weight)) throw std::runtime_error(where + ": the weight is not a number");
            }
        }
        const auto it = ids.emplace(category, static_cast<std::uint32_t>(d.categories.size()));
        if (it.second) d.categories.push_back(category);
        d.entries.push_back({it.first->second, term, weight});
    }
    if (d.entries.empty()) throw std::runtime_error("the dictionary is empty");
    return d;
}

Dictionary nest(const Dictionary& dictionary, std::size_t levels) {
    Dictionary out;
    std::unordered_map<std::string, std::uint32_t> ids;
    std::set<std::pair<std::uint32_t, std::string>> seen;
    for (const DictEntry& e : dictionary.entries) {
        const std::string& path = dictionary.categories[e.category];
        std::string name;
        std::size_t depth = 0;
        for (std::size_t from = 0; from <= path.size() && (!levels || depth < levels);) {
            std::size_t to = path.find('/', from);
            if (to == std::string::npos) to = path.size();
            if (to > from) {
                name += (name.empty() ? "" : "_") + path.substr(from, to - from);
                ++depth;
                const auto it = ids.emplace(name, static_cast<std::uint32_t>(out.categories.size()));
                if (it.second) out.categories.push_back(name);
                if (seen.emplace(it.first->second, e.term).second) out.entries.push_back({it.first->second, e.term, e.weight});
            }
            from = to + 1;
        }
    }
    return out;
}

std::vector<std::vector<std::uint32_t>> match_terms(const Dtm& m, const Dictionary& dictionary) {
    Tokens t;
    t.options = m.options;
    t.types = m.terms;
    const Matcher matcher(t);
    std::vector<std::vector<std::uint32_t>> out(dictionary.categories.size());
    for (const DictEntry& e : dictionary.entries) {
        const auto words = matcher.words(e.term);
        if (words.size() != 1) continue;
        for (std::uint32_t w : matcher.types(words[0])) out[e.category].push_back(w);
    }
    for (auto& words : out) {
        std::sort(words.begin(), words.end());
        words.erase(std::unique(words.begin(), words.end()), words.end());
    }
    return out;
}

std::vector<Expansion> expand_dictionary(const Tokens& t, const Dictionary& seeds, std::size_t window,
                                         std::uint64_t mincount, std::uint64_t minpairs, std::size_t top) {
    const std::size_t k = seeds.categories.size(), types = t.types.size();
    std::vector<std::vector<std::uint32_t>> of(types);  // type -> categories it is a seed of
    const Matcher matcher(t);
    for (const DictEntry& e : seeds.entries) {
        const auto words = matcher.words(e.term);
        if (words.size() != 1) throw std::runtime_error("seed words must be single words: " + e.term);
        for (std::uint32_t w : matcher.types(words[0]))
            if (std::find(of[w].begin(), of[w].end(), e.category) == of[w].end()) of[w].push_back(e.category);
    }
    std::vector<std::uint64_t> center(types, 0), count(types, 0), context(k, 0), joint(types * k, 0);
    std::uint64_t total = 0;
    for (std::size_t d = 0; d < t.docs.ids.size(); ++d)
        for (std::uint64_t i = t.first[d]; i < t.first[d + 1]; ++i) {
            const std::uint32_t w = t.type[i];
            if (w == kGap) continue;
            ++count[w];
            const std::uint64_t from = i - t.first[d] > window ? i - window : t.first[d];
            const std::uint64_t to = std::min<std::uint64_t>(t.first[d + 1], i + window + 1);
            for (std::uint64_t j = from; j < to; ++j) {
                if (j == i || t.type[j] == kGap) continue;
                ++total;
                ++center[w];
                for (std::uint32_t c : of[t.type[j]]) ++context[c], ++joint[w * k + c];
            }
        }
    std::vector<std::vector<Expansion>> found(k);
    for (std::uint32_t w = 0; w < types; ++w) {
        if (!of[w].empty() || count[w] < mincount) continue;
        Expansion best{0, w, 0, 0, count[w]};
        for (std::uint32_t c = 0; c < k; ++c) {
            const std::uint64_t n = joint[w * k + c];
            if (n == 0 || n < minpairs) continue;
            const double both = static_cast<double>(n) / total;
            const double value = n == total ? 1.0
                : std::log(both / (static_cast<double>(center[w]) / total * context[c] / total)) / -std::log(both);
            if (value > best.npmi) best.category = c, best.npmi = value, best.pairs = n;
        }
        if (best.npmi > 0) found[best.category].push_back(best);
    }
    std::vector<Expansion> out;
    for (auto& list : found) {
        std::stable_sort(list.begin(), list.end(), [](const Expansion& a, const Expansion& b) {
            return a.npmi != b.npmi ? a.npmi > b.npmi : a.count > b.count;
        });
        if (list.size() > top) list.resize(top);
        out.insert(out.end(), list.begin(), list.end());
    }
    return out;
}

std::vector<double> lookup(const Tokens& t, const Dictionary& dictionary, std::vector<double>& tokens) {
    // Each word of each entry is resolved to the set of token types it matches; the search then works on type
    // numbers. Entries are filed under the types their first word matches.
    struct Entry {
        std::uint32_t category;
        double weight;
        std::vector<std::vector<std::uint32_t>> rest;  // sorted types allowed at positions 2, 3, ...
    };
    std::vector<Entry> entries;
    std::vector<std::vector<std::uint32_t>> starts(t.types.size());  // type -> entries
    std::unordered_map<std::string, std::vector<std::uint32_t>> cache;
    const Matcher matcher(t);
    for (const DictEntry& e : dictionary.entries) {
        std::vector<const std::vector<std::uint32_t>*> parts;
        for (const std::string& word : matcher.words(e.term)) {
            auto it = cache.find(word);
            if (it == cache.end()) it = cache.emplace(word, matcher.types(word)).first;
            parts.push_back(&it->second);
        }
        if (parts.empty()) continue;
        Entry x{e.category, e.weight, {}};
        for (std::size_t i = 1; i < parts.size(); ++i) x.rest.push_back(*parts[i]);
        const auto id = static_cast<std::uint32_t>(entries.size());
        for (std::uint32_t w : *parts[0]) starts[w].push_back(id);
        entries.push_back(std::move(x));
    }

    const std::size_t categories = dictionary.categories.size(), documents = t.docs.ids.size();
    std::vector<double> out(documents * categories, 0);
    tokens.assign(documents, 0);
    std::vector<std::uint64_t> covered(categories, 0), length(categories, 0);
    std::vector<double> weight(categories, 0);
    std::vector<std::uint32_t> here;
    for (std::size_t d = 0; d < documents; ++d) {
        std::fill(covered.begin(), covered.end(), 0);
        for (std::uint64_t i = t.first[d]; i < t.first[d + 1]; ++i) {
            const std::uint32_t w = t.type[i];
            if (w == kGap) continue;
            tokens[d] += 1;
            here.clear();
            for (std::uint32_t id : starts[w]) {
                const Entry& e = entries[id];
                const std::uint64_t n = e.rest.size() + 1;
                if (i + n > t.first[d + 1] || i < covered[e.category]) continue;
                bool match = true;
                for (std::uint64_t k = 1; k < n && match; ++k)
                    match = t.type[i + k] != kGap &&
                            std::binary_search(e.rest[k - 1].begin(), e.rest[k - 1].end(), t.type[i + k]);
                if (!match) continue;
                if (std::find(here.begin(), here.end(), e.category) == here.end()) {
                    here.push_back(e.category);
                    length[e.category] = n;
                    weight[e.category] = e.weight;
                } else if (n > length[e.category]) {
                    length[e.category] = n;
                    weight[e.category] = e.weight;
                }
            }
            for (std::uint32_t c : here) {
                out[d * categories + c] += weight[c];
                covered[c] = i + length[c];
            }
        }
    }
    return out;
}

namespace {

// Term weights of every cell, and what the measures need to know about every document.
struct Weighted {
    std::vector<double> value, norm, sum;  // norm: sum of squares
};

Weighted weigh(const Dtm& m, Weight weight, Measure measure) {
    const std::size_t documents = m.docs.ids.size();
    // sets of terms for jaccard and dice, shares of the document for the two distances between distributions
    if (measure == Measure::jaccard || measure == Measure::dice) weight = Weight::binary;
    if (measure == Measure::hellinger || measure == Measure::jensenshannon) weight = Weight::prop;
    std::vector<double> df(m.terms.size(), 0);
    for (std::uint32_t w : m.term) df[w] += 1;
    double average = 0;
    for (std::uint32_t c : m.count) average += c;
    average /= std::max<std::size_t>(documents, 1);
    Weighted out;
    out.value.assign(m.term.size(), 0);
    out.norm.assign(documents, 0);
    out.sum.assign(documents, 0);
    for (std::size_t d = 0; d < documents; ++d) {
        double total = 0, largest = 0;
        for (std::uint64_t i = m.first[d]; i < m.first[d + 1]; ++i) {
            total += m.count[i];
            largest = std::max<double>(largest, m.count[i]);
        }
        for (std::uint64_t i = m.first[d]; i < m.first[d + 1]; ++i) {
            double x = m.count[i];
            switch (weight) {
                case Weight::count: break;
                case Weight::prop: x /= total; break;
                case Weight::binary: x = 1; break;
                case Weight::logcount: x = 1 + std::log10(x); break;
                case Weight::augmented: x = 0.5 + 0.5 * x / largest; break;
                case Weight::tfidf: x *= std::log10(documents / df[m.term[i]]); break;
                case Weight::bm25: {
                    const double n = df[m.term[i]], idf = std::log((documents - n + 0.5) / (n + 0.5) + 1);
                    x = idf * x * 2.2 / (x + 1.2 * (0.25 + 0.75 * total / average));
                    break;
                }
            }
            out.value[i] = x;
            out.sum[d] += x;
            out.norm[d] += x * x;
        }
    }
    return out;
}

// What a term found in both documents adds to the running total of the pair.
double shared(Measure measure, double a, double b) {
    switch (measure) {
        case Measure::manhattan: return std::fabs(a - b) - a - b;  // weights are not negative
        case Measure::hellinger: return std::sqrt(a * b);
        case Measure::jensenshannon: return a * std::log(a / (a + b)) + b * std::log(b / (a + b));
        default: return a * b;
    }
}

// a difference that should be zero, within rounding
double zero(double x, double scale) { return x <= 1e-12 * scale ? 0.0 : x; }

// The similarity or distance of two documents from that total; NaN if either has no terms.
double finish(Measure measure, double total, double norm_a, double norm_b, double sum_a, double sum_b, double terms) {
    if (norm_a <= 0 || norm_b <= 0) return std::numeric_limits<double>::quiet_NaN();
    switch (measure) {
        case Measure::cosine: return std::min(1.0, total / std::sqrt(norm_a * norm_b));
        case Measure::jaccard: return total / (sum_a + sum_b - total);
        case Measure::dice: return 2 * total / (sum_a + sum_b);
        case Measure::correlation: {
            const double va = norm_a - sum_a * sum_a / terms, vb = norm_b - sum_b * sum_b / terms;
            if (va <= 1e-12 * norm_a || vb <= 1e-12 * norm_b) return std::numeric_limits<double>::quiet_NaN();
            return (total - sum_a * sum_b / terms) / std::sqrt(va * vb);
        }
        // identical documents are at distance zero, whatever rounding leaves, so that max(0) finds them
        case Measure::euclidean: return std::sqrt(zero(norm_a + norm_b - 2 * total, norm_a + norm_b));
        case Measure::manhattan: return zero(sum_a + sum_b + total, sum_a + sum_b);
        case Measure::hellinger: return std::sqrt(zero(1 - total, 1));
        case Measure::jensenshannon: return zero(std::log(2.0) + total / 2, 1);
    }
    return std::numeric_limits<double>::quiet_NaN();
}

// The top closest others of every document. totals(d, t) fills the running totals of d with all documents, and
// score(d, o, t) makes of one the number to rank by, larger meaning closer.
template <class Totals, class Score>
std::vector<Neighbour> nearest(std::size_t documents, std::size_t top, double minimum, unsigned threads, Totals totals,
                               Score score) {
    // with a minimum of 0 similarities must be above it; distances come negated, and max(0) is a minimum of -0
    const bool positive = !std::signbit(minimum);
    const std::size_t parts = std::max<std::size_t>(1, std::min<std::size_t>(threads, documents / 16 + 1));
    std::vector<std::vector<Neighbour>> found(parts);
    std::vector<char> failed(parts, 0);
    auto work = [&](std::size_t part) {
        try {
            std::vector<double> dot(documents, 0);
            std::vector<std::pair<double, std::size_t>> best;
            for (std::size_t d = documents * part / parts; d < documents * (part + 1) / parts; ++d) {
                totals(d, dot);
                best.clear();
                for (std::size_t o = 0; o < documents; ++o) {
                    if (o == d) continue;
                    const double s = score(d, o, dot[o]);
                    if (s >= minimum && (s > 0 || !positive)) best.push_back({s, o});
                }
                std::fill(dot.begin(), dot.end(), 0);
                const std::size_t k = std::min(top, best.size());
                std::partial_sort(best.begin(), best.begin() + static_cast<std::ptrdiff_t>(k), best.end(),
                                  [](const std::pair<double, std::size_t>& a, const std::pair<double, std::size_t>& b) {
                                      return a.first != b.first ? a.first > b.first : a.second < b.second;
                                  });
                for (std::size_t r = 0; r < k; ++r)
                    found[part].push_back({d, best[r].second, best[r].first, static_cast<std::uint32_t>(r + 1)});
            }
        } catch (...) {
            failed[part] = 1;
        }
    };
    std::vector<std::thread> workers;
    std::size_t started = 1;
    try {
        workers.reserve(parts);
        for (; started < parts; ++started) workers.emplace_back(work, started);
    } catch (const std::system_error&) {
    }
    work(0);
    for (std::size_t p = started; p < parts; ++p) work(p);
    for (auto& w : workers) w.join();
    std::vector<Neighbour> out;
    for (std::size_t p = 0; p < parts; ++p) {
        if (failed[p]) throw std::runtime_error("not enough memory");
        out.insert(out.end(), found[p].begin(), found[p].end());
    }
    return out;
}

}  // namespace

bool is_distance(Measure measure) {
    return measure == Measure::euclidean || measure == Measure::manhattan || measure == Measure::hellinger ||
           measure == Measure::jensenshannon;
}

double word_movers(const std::vector<double>& cost, const std::vector<std::uint32_t>& a,
                   const std::vector<std::uint32_t>& b, bool relaxed) {
    const std::size_t n = a.size(), m = b.size(), nodes = n + m;
    std::int64_t na = 0, nb = 0;
    for (std::uint32_t c : a) na += c;
    for (std::uint32_t c : b) nb += c;
    const double mass = static_cast<double>(na) * static_cast<double>(nb);
    if (relaxed) {
        double from_a = 0, from_b = 0;
        std::vector<double> nearest_to_b(m, std::numeric_limits<double>::infinity());
        for (std::size_t i = 0; i < n; ++i) {
            double best = std::numeric_limits<double>::infinity();
            for (std::size_t j = 0; j < m; ++j) {
                best = std::min(best, cost[i * m + j]);
                nearest_to_b[j] = std::min(nearest_to_b[j], cost[i * m + j]);
            }
            from_a += best * a[i] / na;
        }
        for (std::size_t j = 0; j < m; ++j) from_b += nearest_to_b[j] * b[j] / nb;
        return std::max(from_a, from_b);
    }
    // A transportation problem, solved by shortest augmenting paths. Shares are scaled to whole numbers (every count
    // of a times the length of b, and the reverse), so that no mass is lost to rounding.
    std::vector<std::int64_t> supply(n), demand(m), flow(n * m, 0);
    for (std::size_t i = 0; i < n; ++i) supply[i] = static_cast<std::int64_t>(a[i]) * nb;
    for (std::size_t j = 0; j < m; ++j) demand[j] = static_cast<std::int64_t>(b[j]) * na;
    std::vector<double> potential(nodes, 0), distance(nodes);
    std::vector<std::size_t> before(nodes);
    std::vector<char> done(nodes);
    const double far = std::numeric_limits<double>::infinity();
    std::int64_t left = na * nb;
    while (left > 0) {
        for (std::size_t v = 0; v < nodes; ++v) {
            distance[v] = v < n && supply[v] > 0 ? 0 : far;
            before[v] = nodes;
            done[v] = 0;
        }
        std::size_t sink = nodes;
        while (sink == nodes) {
            std::size_t v = nodes;
            for (std::size_t u = 0; u < nodes; ++u)
                if (!done[u] && distance[u] < far && (v == nodes || distance[u] < distance[v])) v = u;
            if (v == nodes) throw std::runtime_error("word mover's distance did not finish");
            done[v] = 1;
            if (v >= n && demand[v - n] > 0) {
                sink = v;
                break;
            }
            const std::size_t from = v < n ? n : 0, to = v < n ? nodes : n;
            for (std::size_t u = from; u < to; ++u) {
                if (done[u]) continue;
                double step;
                if (v < n) step = cost[v * m + u - n];
                else if (flow[u * m + v - n] > 0) step = -cost[u * m + v - n];
                else continue;
                const double through = distance[v] + std::max(0.0, step + potential[v] - potential[u]);
                if (through < distance[u]) distance[u] = through, before[u] = v;
            }
        }
        for (std::size_t v = 0; v < nodes; ++v) potential[v] += std::min(distance[v], distance[sink]);
        std::int64_t amount = demand[sink - n];
        std::size_t v = sink;
        for (; before[v] != nodes; v = before[v])
            if (v < n) amount = std::min(amount, flow[v * m + before[v] - n]);  // an edge taken backwards
        amount = std::min(amount, supply[v]);
        supply[v] -= amount;
        demand[sink - n] -= amount;
        left -= amount;
        for (v = sink; before[v] != nodes; v = before[v]) {
            const std::size_t u = before[v];
            if (v >= n) flow[u * m + v - n] += amount;
            else flow[v * m + u - n] -= amount;
        }
    }
    double total = 0;
    for (std::size_t i = 0; i < n; ++i)
        for (std::size_t j = 0; j < m; ++j)
            if (flow[i * m + j]) total += cost[i * m + j] * (static_cast<double>(flow[i * m + j]) / mass);
    return total;
}

std::vector<double> similarity_to(const Dtm& m, std::size_t to, Weight weight, Measure measure) {
    const Weighted w = weigh(m, weight, measure);
    const double terms = static_cast<double>(m.terms.size());
    std::vector<double> target(m.terms.size(), 0), out(m.docs.ids.size());
    for (std::uint64_t i = m.first[to]; i < m.first[to + 1]; ++i) target[m.term[i]] = w.value[i];
    for (std::size_t d = 0; d < out.size(); ++d) {
        double total = 0;
        for (std::uint64_t i = m.first[d]; i < m.first[d + 1]; ++i)
            if (w.value[i] != 0 && target[m.term[i]] != 0) total += shared(measure, w.value[i], target[m.term[i]]);
        out[d] = finish(measure, total, w.norm[d], w.norm[to], w.sum[d], w.sum[to], terms);
    }
    return out;
}

std::vector<Neighbour> neighbours(const Dtm& m, Weight weight, Measure measure, std::size_t top, double minimum,
                                  unsigned threads) {
    const std::size_t documents = m.docs.ids.size();
    const Weighted w = weigh(m, weight, measure);
    const double terms = static_cast<double>(m.terms.size());
    // the same matrix by term
    std::vector<std::uint64_t> first(m.terms.size() + 1, 0);
    for (std::uint32_t t : m.term) ++first[t + 1];
    std::partial_sum(first.begin(), first.end(), first.begin());
    std::vector<std::uint32_t> doc(m.term.size());
    std::vector<double> by_term(m.term.size());
    std::vector<std::uint64_t> next(first.begin(), first.end() - 1);
    for (std::size_t d = 0; d < documents; ++d)
        for (std::uint64_t i = m.first[d]; i < m.first[d + 1]; ++i) {
            const std::uint64_t at = next[m.term[i]]++;
            doc[at] = static_cast<std::uint32_t>(d);
            by_term[at] = w.value[i];
        }
    const bool distance = is_distance(measure);
    auto out = nearest(
        documents, top, distance ? -minimum : minimum, threads,
        [&](std::size_t d, std::vector<double>& total) {
            for (std::uint64_t i = m.first[d]; i < m.first[d + 1]; ++i) {
                const std::uint32_t t = m.term[i];
                if (w.value[i] != 0)
                    for (std::uint64_t k = first[t]; k < first[t + 1]; ++k)
                        if (by_term[k] != 0) total[doc[k]] += shared(measure, w.value[i], by_term[k]);
            }
        },
        [&](std::size_t d, std::size_t o, double total) {
            const double x = finish(measure, total, w.norm[d], w.norm[o], w.sum[d], w.sum[o], terms);
            return distance ? -x : x;
        });
    if (distance)
        for (auto& n : out) n.similarity = -n.similarity;
    return out;
}

namespace {

std::vector<double> lengths(const Embeddings& e) {
    std::vector<double> norm(e.docs.ids.size(), 0);
    for (std::size_t d = 0; d < norm.size(); ++d) {
        for (std::size_t k = 0; k < e.dim; ++k) norm[d] += static_cast<double>(e.value[d * e.dim + k]) * e.value[d * e.dim + k];
    }
    return norm;
}

double product(const Embeddings& e, std::size_t a, std::size_t b) {
    double dot = 0;
    for (std::size_t k = 0; k < e.dim; ++k) dot += static_cast<double>(e.value[a * e.dim + k]) * e.value[b * e.dim + k];
    return dot;
}

}  // namespace

std::vector<double> similarity_to(const Embeddings& e, std::size_t to) {
    const std::vector<double> norm = lengths(e);
    std::vector<double> out(norm.size());
    for (std::size_t d = 0; d < out.size(); ++d)
        out[d] = finish(Measure::cosine, product(e, d, to), norm[d], norm[to], 0, 0, 0);
    return out;
}

std::vector<Neighbour> neighbours(const Embeddings& e, std::size_t top, double minimum, unsigned threads) {
    const std::vector<double> norm = lengths(e);
    return nearest(
        norm.size(), top, minimum, threads,
        [&](std::size_t d, std::vector<double>& dot) {
            for (std::size_t o = 0; o < dot.size(); ++o) dot[o] = product(e, d, o);
        },
        [&](std::size_t d, std::size_t o, double dot) {
            return finish(Measure::cosine, dot, norm[d], norm[o], 0, 0, 0);
        });
}

namespace {

std::uint64_t mix(std::uint64_t x) {  // splitmix64
    x += 0x9E3779B97F4A7C15ULL;
    x = (x ^ (x >> 30)) * 0xBF58476D1CE4E5B9ULL;
    x = (x ^ (x >> 27)) * 0x94D049BB133111EBULL;
    return x ^ (x >> 31);
}

std::size_t root(std::vector<std::size_t>& parent, std::size_t i) {
    while (parent[i] != i) i = parent[i] = parent[parent[i]];
    return i;
}

}  // namespace

std::vector<std::uint32_t> duplicate_groups(const Tokens& t, int shingle, double threshold) {
    const std::size_t documents = t.docs.ids.size(), k = static_cast<std::size_t>(shingle);
    std::vector<std::vector<std::uint64_t>> sets(documents);
    for (std::size_t d = 0; d < documents; ++d) {
        std::vector<std::uint32_t> words;
        for (std::uint64_t i = t.first[d]; i < t.first[d + 1]; ++i)
            if (t.type[i] != kGap) words.push_back(t.type[i]);
        if (words.empty()) continue;
        const std::size_t n = std::min(k, words.size());
        for (std::size_t i = 0; i + n <= words.size(); ++i) {
            std::uint64_t h = n;
            for (std::size_t j = 0; j < n; ++j) h = mix(h ^ words[i + j]);
            sets[d].push_back(h);
        }
        std::sort(sets[d].begin(), sets[d].end());
        sets[d].erase(std::unique(sets[d].begin(), sets[d].end()), sets[d].end());
    }

    std::vector<std::size_t> parent(documents), distinct;
    std::iota(parent.begin(), parent.end(), 0);
    // identical sets first, so that many copies of one text are not compared pair by pair
    std::unordered_map<std::uint64_t, std::vector<std::size_t>> same;
    for (std::size_t d = 0; d < documents; ++d) {
        if (sets[d].empty()) continue;
        std::uint64_t h = sets[d].size();
        for (std::uint64_t x : sets[d]) h = mix(h ^ x);
        auto& list = same[h];
        bool copy = false;
        for (std::size_t o : list)
            if (sets[o] == sets[d]) {
                parent[root(parent, d)] = root(parent, o);
                copy = true;
                break;
            }
        if (!copy) {
            list.push_back(d);
            distinct.push_back(d);
        }
    }

    if (threshold < 1) {
        // MinHash with locality-sensitive hashing proposes pairs; every proposal is then checked exactly.
        constexpr std::size_t kHashes = 128;
        const std::size_t rows = threshold >= 0.7 ? 4 : 2, bands = kHashes / rows;
        std::vector<std::uint64_t> signature(distinct.size() * kHashes,
                                             std::numeric_limits<std::uint64_t>::max());
        for (std::size_t i = 0; i < distinct.size(); ++i)
            for (std::uint64_t x : sets[distinct[i]]) {
                std::uint64_t h = mix(x);
                const std::uint64_t step = mix(h) | 1;
                for (std::size_t j = 0; j < kHashes; ++j, h += step) {
                    std::uint64_t &slot = signature[i * kHashes + j];
                    slot = std::min(slot, mix(h));
                }
            }
        std::unordered_set<std::uint64_t> tried;
        std::unordered_map<std::uint64_t, std::vector<std::size_t>> buckets;
        for (std::size_t b = 0; b < bands; ++b) {
            buckets.clear();
            for (std::size_t i = 0; i < distinct.size(); ++i) {
                std::uint64_t key = b;
                for (std::size_t j = 0; j < rows; ++j) key = mix(key ^ signature[i * kHashes + b * rows + j]);
                auto& list = buckets[key];
                const std::size_t d = distinct[i];
                for (std::size_t o : list) {
                    if (root(parent, o) == root(parent, d)) continue;
                    if (!tried.insert(static_cast<std::uint64_t>(o) << 32 | d).second) continue;
                    const auto &x = sets[o], &y = sets[d];
                    std::size_t both = 0, p = 0, q = 0;
                    while (p < x.size() && q < y.size()) {
                        if (x[p] < y[q]) ++p;
                        else if (x[p] > y[q]) ++q;
                        else { ++both; ++p; ++q; }
                    }
                    if (both >= threshold * (x.size() + y.size() - both) - 1e-9)
                        parent[root(parent, d)] = root(parent, o);
                }
                list.push_back(d);
            }
        }
    }

    std::vector<std::size_t> size(documents, 0);
    for (std::size_t d = 0; d < documents; ++d)
        if (!sets[d].empty()) ++size[root(parent, d)];
    std::vector<std::uint32_t> number(documents, 0), out(documents, 0);
    std::uint32_t groups = 0;
    for (std::size_t d = 0; d < documents; ++d) {
        if (sets[d].empty()) continue;
        const std::size_t r = root(parent, d);
        if (size[r] < 2) continue;
        if (!number[r]) number[r] = ++groups;
        out[d] = number[r];
    }
    return out;
}

}  // namespace tx
