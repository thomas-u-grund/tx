#include "tx/topictree.hpp"

#include <algorithm>
#include <cmath>
#include <numeric>
#include <random>
#include <stdexcept>
#include <unordered_map>

namespace tx {
namespace stm {
namespace {

struct Tokens {
    std::vector<std::uint32_t> word;
    std::vector<std::size_t> first{0};
    explicit Tokens(const Corpus& c) {
        for (std::size_t d = 0; d < c.docs(); ++d) {
            for (std::uint64_t i = c.first[d]; i < c.first[d + 1]; ++i)
                for (std::size_t n = 0; n < static_cast<std::size_t>(c.count[i]); ++n) word.push_back(c.term[i]);
            first.push_back(word.size());
        }
    }
};

// std::lgamma writes a global; this does not (Stirling's series)
double log_gamma_of(double x) {
    double shift = 0;
    while (x < 8) shift -= std::log(x), x += 1;
    const double r = 1 / (x * x);
    return shift + (x - .5) * std::log(x) - x + .91893853320467274178 +
           (1.0 / 12 - r * (1.0 / 360 - r * (1.0 / 1260 - r / 1680))) / x;
}

}  // namespace

Relational relational(const Corpus& c, const std::vector<std::pair<std::uint32_t, std::uint32_t>>& links,
                      const RelationalOptions& o, const Cancel& cancel) {
    const std::size_t docs = c.docs(), k = o.k, V = c.terms;
    const double alpha = o.alpha > 0 ? o.alpha : 0.1;
    const double negatives = o.negatives > 0 ? o.negatives : static_cast<double>(links.size());
    std::mt19937_64 random(o.seed);
    auto uniform = [&] { return static_cast<double>(random() >> 11) * 0x1.0p-53; };
    const Tokens t(c);
    std::vector<std::vector<std::uint32_t>> linked(docs);
    for (const auto& l : links) linked[l.first].push_back(l.second), linked[l.second].push_back(l.first);

    std::vector<std::uint32_t> z(t.word.size());
    std::vector<double> wk(V * k, 0), dk(docs * k, 0), nk(k, 0), p(k), pull(k);
    for (std::size_t d = 0; d < docs; ++d)
        for (std::size_t i = t.first[d]; i < t.first[d + 1]; ++i) {
            z[i] = static_cast<std::uint32_t>(random() % k);
            ++wk[t.word[i] * k + z[i]], ++dk[d * k + z[i]], ++nk[z[i]];
        }
    Relational out;
    out.weight.assign(k, 0);
    auto length = [&](std::size_t d) { return static_cast<double>(t.first[d + 1] - t.first[d]); };
    // the closed-form estimates of the paper for the exponential link
    auto estimate = [&] {
        std::vector<double> together(k, 0);
        double sum = 0;
        for (const auto& l : links)
            for (std::size_t j = 0; j < k; ++j) {
                const double v = (dk[l.first * k + j] + alpha) / (length(l.first) + k * alpha) * (dk[l.second * k + j] + alpha) /
                                 (length(l.second) + k * alpha);
                together[j] += v;
                sum += v;
            }
        const double M = static_cast<double>(links.size()), prior = 1.0 / static_cast<double>(k);
        const double apart = std::max(M - sum, 1e-3 * M);  // when every link joins documents of one topic
        out.intercept = std::log(apart) - std::log(negatives * (1 - k * prior * prior) + apart);
        for (std::size_t j = 0; j < k; ++j)
            out.weight[j] = std::log(together[j] + 1e-10) - std::log(together[j] + negatives * prior * prior + 1e-10) - out.intercept;
    };
    for (std::size_t it = 1; it <= o.iterations; ++it) {
        if (cancel && cancel()) throw Stopped();
        for (std::size_t d = 0; d < docs; ++d) {
            // how much each topic of one more word of d would make its links likelier
            double top = -1e300;
            for (std::size_t j = 0; j < k; ++j) {
                pull[j] = 0;
                for (std::uint32_t e : linked[d]) pull[j] += out.weight[j] * dk[e * k + j] / length(e) / length(d);
                top = std::max(top, pull[j]);
            }
            for (std::size_t j = 0; j < k; ++j) pull[j] = std::exp(pull[j] - top);
            for (std::size_t i = t.first[d]; i < t.first[d + 1]; ++i) {
                const std::uint32_t w = t.word[i], old = z[i];
                --wk[w * k + old], --dk[d * k + old], --nk[old];
                double total = 0;
                for (std::size_t j = 0; j < k; ++j)
                    p[j] = total += (dk[d * k + j] + alpha) * (wk[w * k + j] + o.eta) / (nk[j] + V * o.eta) * pull[j];
                const double at = uniform() * total;
                std::size_t next = 0;
                while (next + 1 < k && p[next] < at) ++next;
                z[i] = static_cast<std::uint32_t>(next);
                ++wk[w * k + next], ++dk[d * k + next], ++nk[next];
            }
        }
        if (it >= o.iterations / 4 && it % o.interval == 0) estimate();
    }
    estimate();
    Model& m = out.model;
    m.k = k;
    m.iterations = o.iterations;
    m.converged = true;
    m.alpha = alpha;
    m.beta.assign(k * V, 0);
    for (std::size_t j = 0; j < k; ++j)
        for (std::size_t w = 0; w < V; ++w) m.beta[j * V + w] = (wk[w * k + j] + o.eta) / (nk[j] + V * o.eta);
    m.theta.assign(docs * k, 0);
    for (std::size_t d = 0; d < docs; ++d)
        for (std::size_t j = 0; j < k; ++j) m.theta[d * k + j] = (dk[d * k + j] + alpha) / (length(d) + k * alpha);
    return out;
}

Tree tree(const Corpus& c, const TreeOptions& o, std::size_t top, const Cancel& cancel) {
    const std::size_t docs = c.docs(), L = o.depth, V = c.terms;
    std::mt19937_64 random(o.seed);
    auto uniform = [&] { return static_cast<double>(random() >> 11) * 0x1.0p-53; };
    const Tokens t(c);

    struct Topic {
        std::int64_t parent = -1;
        std::size_t level = 0, documents = 0;
        std::vector<std::uint32_t> children;
        std::unordered_map<std::uint32_t, std::uint32_t> words;
        double total = 0;
        bool used = false;
    };
    std::vector<Topic> topics(1);
    std::vector<std::uint32_t> spare;
    topics[0].used = true;
    auto create = [&](std::uint32_t parent) {
        std::uint32_t at;
        if (!spare.empty()) at = spare.back(), spare.pop_back(), topics[at] = Topic();
        else at = static_cast<std::uint32_t>(topics.size()), topics.emplace_back();
        topics[at].parent = parent;
        topics[at].level = topics[parent].level + 1;
        topics[at].used = true;
        topics[parent].children.push_back(at);
        if (topics.size() > 100000) throw std::runtime_error("the tree grows without end; lower gamma()");
        return at;
    };
    std::vector<std::uint32_t> path(docs * L, 0), level(t.word.size());

    // puts the document's words into, or takes them out of, the topics of its path
    auto move = [&](std::size_t d, int by) {
        for (std::size_t i = t.first[d]; i < t.first[d + 1]; ++i) {
            Topic& topic = topics[path[d * L + level[i]]];
            topic.words[t.word[i]] += by;
            topic.total += by;
        }
        for (std::size_t l = 0; l < L; ++l) topics[path[d * L + l]].documents += by;
    };
    auto prune = [&](std::size_t d) {
        for (std::size_t l = L; l-- > 1;) {
            const std::uint32_t at = path[d * L + l];
            if (topics[at].documents) break;
            auto& siblings = topics[static_cast<std::size_t>(topics[at].parent)].children;
            siblings.erase(std::find(siblings.begin(), siblings.end(), at));
            topics[at].used = false;
            spare.push_back(at);
        }
    };

    // the log probability of the words that document d has at one level, in a topic with these counts
    std::vector<std::unordered_map<std::uint32_t, std::uint32_t>> own(L);
    std::vector<double> total(L), fresh(L);
    auto words_at = [&](const Topic* topic, std::size_t l) {
        double n = topic ? topic->total : 0;
        double f = log_gamma_of(n + V * o.eta) - log_gamma_of(n + total[l] + V * o.eta);
        for (const auto& w : own[l]) {
            double have = 0;
            if (topic) {
                const auto found = topic->words.find(w.first);
                if (found != topic->words.end()) have = found->second;
            }
            f += log_gamma_of(have + w.second + o.eta) - log_gamma_of(have + o.eta);
        }
        return f;
    };

    // draws a path for d given the levels of its words: every existing path, or a new branch anywhere along one
    auto draw_path = [&](std::size_t d) {
        for (std::size_t l = 0; l < L; ++l) own[l].clear(), total[l] = 0;
        for (std::size_t i = t.first[d]; i < t.first[d + 1]; ++i) ++own[level[i]][t.word[i]], ++total[level[i]];
        for (std::size_t l = 1; l < L; ++l) fresh[l] = words_at(nullptr, l);
        std::vector<std::pair<std::uint32_t, double>> ends;  // where the path leaves the tree, and its log weight
        std::vector<std::pair<std::uint32_t, double>> stack{{0, words_at(&topics[0], 0)}};
        while (!stack.empty()) {
            const auto here = stack.back();
            stack.pop_back();
            const Topic& node = topics[here.first];
            if (node.level + 1 == L) {
                ends.push_back(here);
                continue;
            }
            const double all = static_cast<double>(node.documents) + o.gamma;
            double branch = here.second + std::log(o.gamma / all);
            for (std::size_t l = node.level + 1; l < L; ++l) branch += fresh[l];
            ends.push_back({here.first, branch});
            for (std::uint32_t child : node.children)
                stack.push_back({child, here.second + std::log(topics[child].documents / all) +
                                            words_at(&topics[child], node.level + 1)});
        }
        double most = -1e300, sum = 0;
        for (const auto& e : ends) most = std::max(most, e.second);
        for (auto& e : ends) sum += e.second = std::exp(e.second - most);
        double at = uniform() * sum;
        std::size_t pick = 0;
        while (pick + 1 < ends.size() && at > ends[pick].second) at -= ends[pick++].second;
        std::uint32_t node = ends[pick].first;
        while (topics[node].level + 1 < L) node = create(node);
        for (std::size_t l = L; l-- > 0; node = static_cast<std::uint32_t>(std::max<std::int64_t>(topics[node].parent, 0)))
            path[d * L + l] = node;
    };

    for (std::size_t d = 0; d < docs; ++d) {
        for (std::size_t i = t.first[d]; i < t.first[d + 1]; ++i) level[i] = static_cast<std::uint32_t>(random() % L);
        draw_path(d);
        move(d, 1);
    }
    std::vector<double> at_level(L), p(L);
    for (std::size_t it = 1; it <= o.iterations; ++it) {
        if (cancel && cancel()) throw Stopped();
        for (std::size_t d = 0; d < docs; ++d) {
            move(d, -1);
            prune(d);
            draw_path(d);
            move(d, 1);
            std::fill(at_level.begin(), at_level.end(), 0);
            for (std::size_t i = t.first[d]; i < t.first[d + 1]; ++i) ++at_level[level[i]];
            for (std::size_t i = t.first[d]; i < t.first[d + 1]; ++i) {
                const std::uint32_t w = t.word[i];
                Topic& old = topics[path[d * L + level[i]]];
                --old.words[w], old.total -= 1, --at_level[level[i]];
                double sum = 0;
                for (std::size_t l = 0; l < L; ++l) {
                    const Topic& topic = topics[path[d * L + l]];
                    const auto found = topic.words.find(w);
                    const double have = found == topic.words.end() ? 0 : found->second;
                    p[l] = sum += (at_level[l] + o.alpha / L) * (have + o.eta) / (topic.total + V * o.eta);
                }
                const double at = uniform() * sum;
                std::size_t next = 0;
                while (next + 1 < L && p[next] < at) ++next;
                level[i] = static_cast<std::uint32_t>(next);
                Topic& now = topics[path[d * L + next]];
                ++now.words[w], now.total += 1, ++at_level[next];
            }
        }
    }

    Tree out;
    std::vector<std::size_t> place(topics.size(), 0);
    std::vector<std::uint32_t> queue{0};  // breadth first: larger branches first
    for (std::size_t i = 0; i < queue.size(); ++i) {
        const Topic& topic = topics[queue[i]];
        place[queue[i]] = i;
        std::vector<std::uint32_t> children = topic.children;
        std::stable_sort(children.begin(), children.end(),
                         [&](std::uint32_t a, std::uint32_t b) { return topics[a].documents > topics[b].documents; });
        queue.insert(queue.end(), children.begin(), children.end());
        Node node;
        node.parent = topic.parent < 0 ? -1 : static_cast<std::int64_t>(place[static_cast<std::size_t>(topic.parent)]);
        node.level = topic.level;
        node.documents = topic.documents;
        std::vector<std::pair<std::uint32_t, std::uint32_t>> words;
        for (const auto& w : topic.words)
            if (w.second) words.push_back(w);
        std::sort(words.begin(), words.end(), [](const auto& a, const auto& b) {
            return a.second > b.second || (a.second == b.second && a.first < b.first);
        });
        if (words.size() > top) words.resize(top);
        for (const auto& w : words) node.words.push_back({w.first, (w.second + o.eta) / (topic.total + V * o.eta)});
        out.nodes.push_back(std::move(node));
    }
    for (std::size_t d = 0; d < docs; ++d) {
        std::vector<double> count(L, 0);
        for (std::size_t i = t.first[d]; i < t.first[d + 1]; ++i) ++count[level[i]];
        const double n = static_cast<double>(t.first[d + 1] - t.first[d]);
        for (std::size_t l = 0; l < L; ++l) {
            out.path.push_back(place[path[d * L + l]]);
            out.share.push_back(n > 0 ? count[l] / n : 0);
        }
    }
    return out;
}

}  // namespace stm
}  // namespace tx
