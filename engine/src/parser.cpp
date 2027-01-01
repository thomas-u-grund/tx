#include "tx/parser.hpp"

#include <algorithm>
#include <cmath>
#include <cstring>
#include <fstream>
#include <map>
#include <numeric>
#include <random>
#include <stdexcept>

#include "tx/text.hpp"

namespace tx::parser {
namespace {

// Classes: shift, reduce, then left and right arcs for every label.
constexpr std::uint32_t kShift = 0, kReduce = 1;
std::uint32_t left_of(std::uint32_t label) { return 2 + 2 * label; }
std::uint32_t right_of(std::uint32_t label) { return 3 + 2 * label; }

std::uint64_t mix(std::uint64_t h, std::uint64_t v) {
    h ^= v + 0x9e3779b97f4a7c15ULL + (h << 6) + (h >> 2);
    h *= 0xbf58476d1ce4e5b9ULL;
    return h ^ (h >> 31);
}
std::uint64_t id_of(const std::string& s) {
    std::uint64_t h = 1469598103934665603ULL;
    for (unsigned char c : s) h = (h ^ c) * 1099511628211ULL;
    return h;
}

// The words of a sentence and what has been decided about them so far. Node n is the root, after the last word.
struct State {
    std::size_t n;
    std::vector<int> stack, head, label, left, right, lefts, rights, left2, right2;
    std::size_t next = 0;
    std::vector<std::uint64_t> word, tag;

    State(const std::vector<std::string>& words, const std::vector<std::string>& tags)
        : n(words.size()), head(n + 1, -1), label(n + 1, -1), left(n + 1, -1), right(n + 1, -1), lefts(n + 1, 0),
          rights(n + 1, 0), left2(n + 1, -1), right2(n + 1, -1) {
        for (const auto& w : words) word.push_back(id_of(lowercase(w)));
        for (const auto& t : tags) tag.push_back(id_of(t));
        word.push_back(id_of("<root>"));
        tag.push_back(id_of("<root>"));
    }
    bool done() const { return next == n && stack.empty(); }
    void attach(int child, int to, std::uint32_t with) {
        head[child] = to;
        label[child] = static_cast<int>(with);
        if (child < to) {
            ++lefts[to];
            if (left[to] < 0 || child < left[to]) left2[to] = left[to], left[to] = child;
            else if (left2[to] < 0 || child < left2[to]) left2[to] = child;
        } else {
            ++rights[to];
            right2[to] = right[to];
            right[to] = child;  // right arcs are made from left to right
        }
    }
    bool can(std::uint32_t a) const {
        const bool words_left = next < n;
        if (a == kShift) return words_left;
        if (stack.empty()) return false;
        const int s = stack.back();
        if (a == kReduce) return head[s] >= 0;
        const std::uint32_t l = (a - 2) / 2;
        if ((a & 1) == 0) return head[s] < 0 && (l == 0) == !words_left;  // left arc; only the root gives "root"
        return words_left && l != 0;
    }
    void apply(std::uint32_t a) {
        if (a == kShift) {
            stack.push_back(static_cast<int>(next++));
        } else if (a == kReduce) {
            stack.pop_back();
        } else if ((a & 1) == 0) {
            attach(stack.back(), static_cast<int>(next), (a - 2) / 2);
            stack.pop_back();
        } else {
            attach(static_cast<int>(next), stack.back(), (a - 3) / 2);
            stack.push_back(static_cast<int>(next++));
        }
    }
};

void features(const State& s, std::vector<std::uint64_t>& out) {
    static const std::uint64_t none = id_of("<none>");
    const int n = static_cast<int>(s.n);
    auto w = [&](int i) { return i < 0 || i > n ? none : s.word[i]; };
    auto p = [&](int i) { return i < 0 || i > n ? none : s.tag[i]; };
    auto lab = [&](int i) { return static_cast<std::uint64_t>(i < 0 ? 999 : s.label[i] + 1); };
    const int s0 = s.stack.empty() ? -1 : s.stack.back();
    const int s1 = s.stack.size() < 2 ? -1 : s.stack[s.stack.size() - 2];
    const int b0 = static_cast<int>(s.next);
    const int b1 = b0 + 1 <= n ? b0 + 1 : -1, b2 = b0 + 2 <= n ? b0 + 2 : -1;
    const int h = s0 < 0 ? -1 : s.head[s0], h2 = h < 0 ? -1 : s.head[h];
    const int l = s0 < 0 ? -1 : s.left[s0], r = s0 < 0 ? -1 : s.right[s0], bl = s.left[b0];
    const int ll = s0 < 0 ? -1 : s.left2[s0], rr = s0 < 0 ? -1 : s.right2[s0], bl2 = s.left2[b0];
    const std::uint64_t d = s0 < 0 ? 0 : static_cast<std::uint64_t>(std::min(b0 - s0, 6));
    const std::uint64_t vl = s0 < 0 ? 0 : std::min(s.lefts[s0], 4), vr = s0 < 0 ? 0 : std::min(s.rights[s0], 4);
    const std::uint64_t bv = std::min(s.lefts[b0], 4);
    out.clear();
    std::uint64_t kind = 0;
    auto add = [&](std::initializer_list<std::uint64_t> parts) {
        std::uint64_t x = ++kind;
        for (std::uint64_t v : parts) x = mix(x, v);
        out.push_back(x);
    };
    add({});
    add({w(s0), p(s0)});
    add({w(s0)});
    add({p(s0)});
    add({w(b0), p(b0)});
    add({w(b0)});
    add({p(b0)});
    add({w(b1), p(b1)});
    add({w(b1)});
    add({p(b1)});
    add({w(b2)});
    add({p(b2)});
    add({w(s0), p(s0), w(b0), p(b0)});
    add({w(s0), p(s0), w(b0)});
    add({w(s0), w(b0), p(b0)});
    add({w(s0), p(s0), p(b0)});
    add({p(s0), w(b0), p(b0)});
    add({w(s0), w(b0)});
    add({p(s0), p(b0)});
    add({p(b0), p(b1)});
    add({p(b0), p(b1), p(b2)});
    add({p(s0), p(b0), p(b1)});
    add({p(h), p(s0), p(b0)});
    add({p(s0), p(l), p(b0)});
    add({p(s0), p(r), p(b0)});
    add({p(s0), p(b0), p(bl)});
    add({w(s0), d});
    add({p(s0), d});
    add({w(b0), d});
    add({p(b0), d});
    add({w(s0), w(b0), d});
    add({p(s0), p(b0), d});
    add({w(s0), vr});
    add({p(s0), vr});
    add({w(s0), vl});
    add({p(s0), vl});
    add({w(b0), bv});
    add({p(b0), bv});
    add({w(h)});
    add({p(h)});
    add({lab(s0)});
    add({w(l)});
    add({p(l)});
    add({lab(l)});
    add({w(r)});
    add({p(r)});
    add({lab(r)});
    add({w(bl)});
    add({p(bl)});
    add({lab(bl)});
    add({w(h2)});
    add({p(h2)});
    add({lab(h)});
    add({p(ll)});
    add({lab(ll)});
    add({p(rr)});
    add({lab(rr)});
    add({p(bl2)});
    add({lab(bl2)});
    add({p(s0), p(l), p(ll)});
    add({p(s0), p(r), p(rr)});
    add({p(s0), p(h), p(h2)});
    add({p(b0), p(bl), p(bl2)});
    add({p(s1)});
    add({p(s1), p(s0), p(b0)});
    add({p(s1), p(s0), static_cast<std::uint64_t>(s0 >= 0 && s.head[s0] >= 0)});
}

// How many arcs of the gold tree can no longer be built after taking class a (Goldberg and Nivre 2012).
int cost(const State& s, std::uint32_t a, const std::vector<int>& gold, const std::vector<std::uint32_t>& label) {
    const int n = static_cast<int>(s.n), b = static_cast<int>(s.next);
    const int s0 = s.stack.empty() ? -1 : s.stack.back();
    auto waiting = [&](int h) { return std::find(s.stack.begin(), s.stack.end(), h) != s.stack.end(); };
    int c = 0;
    if (a == kShift) {
        c += b < n && waiting(gold[b]);
        for (int k : s.stack) c += s.head[k] < 0 && gold[k] == b;
    } else if (a == kReduce) {
        for (int d = b; d < n; ++d) c += gold[d] == s0;
    } else if ((a & 1) == 0) {
        for (int d = b; d < n; ++d) c += gold[d] == s0;
        c += gold[s0] > b;
        c += gold[s0] == b && label[s0] != (a - 2) / 2;
    } else {
        c += gold[b] != s0 && (gold[b] > b || waiting(gold[b]));
        for (int k : s.stack) c += s.head[k] < 0 && gold[k] == b;
        c += gold[b] == s0 && label[b] != (a - 3) / 2;
    }
    return c;
}

}  // namespace

Parser train(const std::vector<Sentence>& data, std::size_t iterations, std::uint64_t seed,
             const std::function<bool()>& stop) {
    Parser p;
    std::map<std::string, std::uint32_t> ids;
    for (const auto& s : data)
        for (std::size_t i = 0; i < s.words.size(); ++i)
            if (s.heads[i] >= 0) ids.emplace(s.labels[i] == "root" ? "dep" : s.labels[i], 0);
    ids.erase("root");
    if (ids.empty() || ids.size() > 500) throw std::runtime_error("the relation column must take 1 to 500 different values");
    p.labels.push_back("root");
    for (auto& x : ids) x.second = static_cast<std::uint32_t>(p.labels.size()), p.labels.push_back(x.first);
    const std::uint32_t classes = static_cast<std::uint32_t>(2 + 2 * p.labels.size());

    struct Cell {
        std::uint32_t tag;
        float weight;
        double total;
        std::uint64_t since;
    };
    std::unordered_map<std::uint64_t, std::vector<Cell>> w;
    std::unordered_map<std::uint64_t, std::uint32_t> seen;  // updates of each feature
    std::uint64_t step = 0;
    auto update = [&](std::uint64_t f, std::uint32_t a, float by) {
        auto& cells = w[f];
        ++seen[f];
        for (Cell& c : cells)
            if (c.tag == a) {
                c.total += static_cast<double>(step - c.since) * c.weight;
                c.since = step;
                c.weight += by;
                return;
            }
        cells.push_back({a, by, 0, step});
    };
    std::mt19937_64 random(seed);
    std::vector<std::size_t> order(data.size());
    std::iota(order.begin(), order.end(), std::size_t(0));
    std::vector<std::uint64_t> f;
    std::vector<double> score(classes);
    std::vector<int> gold, costs(classes);
    std::vector<std::uint32_t> label;
    for (std::size_t pass = 0; pass < iterations; ++pass) {
        for (std::size_t i = order.size(); i > 1; --i) std::swap(order[i - 1], order[random() % i]);
        for (std::size_t at = 0; at < order.size(); ++at) {
            if ((at & 255) == 0 && stop && stop()) throw Stopped{};
            const Sentence& sentence = data[order[at]];
            const int n = static_cast<int>(sentence.words.size());
            if (n == 0) continue;
            gold.assign(n, n);
            label.assign(n, 0);
            for (int i = 0; i < n; ++i)
                if (sentence.heads[i] >= 0) {
                    gold[i] = sentence.heads[i];
                    label[i] = ids[sentence.labels[i] == "root" ? "dep" : sentence.labels[i]];
                }
            State s(sentence.words, sentence.tags);
            while (!s.done()) {
                features(s, f);
                std::fill(score.begin(), score.end(), 0.0);
                for (std::uint64_t x : f) {
                    const auto it = w.find(x);
                    if (it != w.end())
                        for (const Cell& c : it->second) score[c.tag] += c.weight;
                }
                int least = 1 << 30;
                std::uint32_t guess = classes, best = classes;
                for (std::uint32_t a = 0; a < classes; ++a) {
                    if (!s.can(a)) continue;
                    if (guess == classes || score[a] > score[guess]) guess = a;
                    costs[a] = cost(s, a, gold, label);
                    if (costs[a] < least || (costs[a] == least && score[a] > score[best])) least = costs[a], best = a;
                }
                ++step;
                if (costs[guess] > least)
                    for (std::uint64_t x : f) update(x, best, 1), update(x, guess, -1);
                // after the first pass, mostly follow the parser's own choice, so that it learns from its mistakes
                s.apply(pass > 0 && random() % 10 != 0 ? guess : best);
            }
        }
    }
    for (const auto& entry : w) {
        if (seen[entry.first] < 12) continue;  // features hardly ever needed add size and nothing else
        std::vector<std::pair<std::uint32_t, float>> kept;
        for (const Cell& c : entry.second) {
            const double total = c.total + static_cast<double>(step - c.since) * c.weight;
            const float average = static_cast<float>(total / std::max<std::uint64_t>(1, step));
            if (std::fabs(average) > 0.05f) kept.push_back({c.tag, average});
        }
        if (!kept.empty()) p.weights.emplace(entry.first, std::move(kept));
    }
    return p;
}

Arcs parse(const Parser& p, const std::vector<std::string>& words, const std::vector<std::string>& tags) {
    Arcs out;
    const std::size_t n = words.size();
    if (n == 0) return out;
    const std::uint32_t classes = static_cast<std::uint32_t>(2 + 2 * p.labels.size());
    State s(words, tags);
    std::vector<std::uint64_t> f;
    std::vector<double> score(classes);
    while (!s.done()) {
        features(s, f);
        std::fill(score.begin(), score.end(), 0.0);
        for (std::uint64_t x : f) {
            const auto it = p.weights.find(x);
            if (it != p.weights.end())
                for (const auto& c : it->second) score[c.first] += c.second;
        }
        std::uint32_t guess = classes;
        for (std::uint32_t a = 0; a < classes; ++a)
            if (s.can(a) && (guess == classes || score[a] > score[guess])) guess = a;
        s.apply(guess);
    }
    // One root per sentence: the headless word with most dependents keeps it, any other hangs from that one.
    std::size_t root = n;
    int most = -1;
    for (std::size_t i = 0; i < n; ++i)
        if (s.head[i] == static_cast<int>(n) && s.lefts[i] + s.rights[i] > most) root = i, most = s.lefts[i] + s.rights[i];
    std::uint32_t other = 0;
    for (std::uint32_t l = 1; l < p.labels.size(); ++l)
        if (p.labels[l] == "parataxis" || (other == 0 && p.labels[l] == "dep")) other = l;
    for (std::size_t i = 0; i < n; ++i) {
        const bool top = s.head[i] == static_cast<int>(n);
        out.heads.push_back(!top ? s.head[i] : i == root ? -1 : static_cast<int>(root));
        out.labels.push_back(!top || i == root ? static_cast<std::uint32_t>(s.label[i]) : other);
    }
    return out;
}

void save(const Parser& p, const std::string& path) {
    std::ofstream f(path, std::ios::binary | std::ios::trunc);
    auto put = [&](const void* x, std::size_t n) { f.write(static_cast<const char*>(x), static_cast<std::streamsize>(n)); };
    auto number = [&](std::uint32_t n) { put(&n, 4); };
    put("TXDP", 4);
    number(static_cast<std::uint32_t>(p.labels.size()));
    for (const auto& l : p.labels) number(static_cast<std::uint32_t>(l.size())), put(l.data(), l.size());
    number(static_cast<std::uint32_t>(p.weights.size()));
    std::vector<std::uint64_t> keys;  // in a fixed order, so that training the same data gives the same file
    for (const auto& w : p.weights) keys.push_back(w.first);
    std::sort(keys.begin(), keys.end());
    for (std::uint64_t key : keys) {
        const auto& cells = p.weights.at(key);
        put(&key, 8);
        const std::uint16_t count = static_cast<std::uint16_t>(cells.size());
        put(&count, 2);
        for (const auto& c : cells) {
            const std::uint16_t a = static_cast<std::uint16_t>(c.first);
            put(&a, 2), put(&c.second, 4);
        }
    }
    if (!f) throw std::runtime_error("could not write the parser");
}

Parser load(const std::string& path) {
    std::ifstream f(path, std::ios::binary);
    if (!f) throw std::runtime_error("cannot read " + path);
    auto get = [&](void* x, std::size_t n) {
        if (n && !f.read(static_cast<char*>(x), static_cast<std::streamsize>(n)))
            throw std::runtime_error("the parser file is damaged");
    };
    auto number = [&](std::uint32_t limit) {
        std::uint32_t n = 0;
        get(&n, 4);
        if (n > limit) throw std::runtime_error("the parser file is damaged");
        return n;
    };
    char magic[4];
    get(magic, 4);
    if (std::memcmp(magic, "TXDP", 4) != 0) throw std::runtime_error("not a dependency parser of tx");
    Parser p;
    for (std::uint32_t n = number(501); n; --n) {
        std::string l(number(1 << 10), ' ');
        if (!l.empty()) get(&l[0], l.size());
        p.labels.push_back(l);
    }
    if (p.labels.size() < 2) throw std::runtime_error("the parser file is damaged");
    const std::size_t classes = 2 + 2 * p.labels.size();
    std::uint32_t count = number(1u << 28);
    p.weights.reserve(count);
    for (; count; --count) {
        std::uint64_t key = 0;
        std::uint16_t cells = 0;
        get(&key, 8);
        get(&cells, 2);
        if (cells > classes) throw std::runtime_error("the parser file is damaged");
        auto& out = p.weights[key];
        out.resize(cells);
        for (auto& c : out) {
            std::uint16_t a = 0;
            get(&a, 2), get(&c.second, 4);
            if (a >= classes) throw std::runtime_error("the parser file is damaged");
            c.first = a;
        }
    }
    return p;
}

}  // namespace tx::parser
