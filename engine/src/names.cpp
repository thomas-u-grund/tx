#include "tx/names.hpp"

#include <algorithm>
#include <cmath>
#include <cstring>
#include <fstream>
#include <map>
#include <numeric>
#include <random>
#include <stdexcept>

#include "tx/text.hpp"

namespace tx::names {
namespace {

constexpr std::size_t kLongest = 8;  // words of the longest name looked up

std::uint64_t hash_of(int kind, const std::string& a, const std::string& b = std::string()) {
    std::uint64_t h = 1469598103934665603ULL ^ static_cast<std::uint64_t>(kind);
    auto eat = [&](unsigned char c) { h = (h ^ c) * 1099511628211ULL; };
    eat(0);
    for (unsigned char c : a) eat(c);
    eat(1);
    for (unsigned char c : b) eat(c);
    return h;
}

std::string shape(const std::string& w, bool squeeze) {
    std::string s;
    for (unsigned char c : w) {
        const char k = std::isupper(c) ? 'X' : std::islower(c) ? 'x' : std::isdigit(c) ? '9' : c < 0x80 ? static_cast<char>(c) : 'u';
        if (!squeeze || s.empty() || s.back() != k) s += k;
        if (s.size() == 12) break;
    }
    return s;
}

// For every word and list: whether a listed name begins here, goes on here, or neither (longest match wins).
std::vector<std::string> looked_up(const std::vector<List>& lists, const std::vector<std::string>& words) {
    std::vector<std::string> marks(words.size());
    for (const List& list : lists) {
        std::string at(words.size(), '.');
        for (std::size_t i = 0; i < words.size();) {
            std::string joined;
            std::size_t found = 0;
            for (std::size_t j = i; j < words.size() && j < i + kLongest; ++j) {
                if (j > i) joined += ' ';
                joined += words[j];
                if (list.entries.count(joined)) found = j + 1;
            }
            if (!found) {
                ++i;
                continue;
            }
            at[i] = found == i + 1 ? 'S' : 'B';
            for (++i; i < found; ++i) at[i] = i + 1 == found ? 'E' : 'I';
        }
        for (std::size_t i = 0; i < words.size(); ++i) marks[i] += at[i];
    }
    return marks;
}

void features(const std::vector<List>& lists, const std::vector<std::string>& given, const std::vector<std::string>& pos,
              std::vector<std::vector<std::uint64_t>>& out) {
    const std::size_t n = given.size();
    // "Obama's" is looked at as "Obama": a capitalised word without its possessive ending
    std::vector<std::string> bare(given);
    for (auto& w : bare)
        for (const char* ending : {"'s", "\xE2\x80\x99s", "'S"}) {
            const std::size_t m = std::strlen(ending);
            if (w.size() > m && std::isupper(static_cast<unsigned char>(w[0])) && w.compare(w.size() - m, m, ending) == 0) {
                w.erase(w.size() - m);
                break;
            }
        }
    const std::vector<std::string>& words = bare;
    const std::vector<std::string> marks = looked_up(lists, words);
    std::vector<std::string> low, form;
    for (const auto& w : words) low.push_back(lowercase(w)), form.push_back(shape(w, true));
    static const std::string start = "<s>", end = "</s>";
    out.resize(n);
    for (std::size_t i = 0; i < n; ++i) {
        const int at = static_cast<int>(i), size = static_cast<int>(n);
        auto pick = [&](const std::vector<std::string>& v, int k) -> const std::string& {
            return at + k < 0 ? start : at + k >= size ? end : v[static_cast<std::size_t>(at + k)];
        };
        std::vector<std::uint64_t>& f = out[i];
        f.clear();
        const std::string& w = words[i];
        int kind = 0;
        auto add = [&](const std::string& a, const std::string& b = std::string()) { f.push_back(hash_of(kind++, a, b)); };
        add("");
        add(w);
        add(low[i]);
        for (std::size_t k = 1; k <= 4; ++k) add(low[i].substr(0, k)), add(low[i].size() > k ? low[i].substr(low[i].size() - k) : low[i]);
        add(form[i]);
        add(shape(w, false));
        add(form[i], i == 0 ? "first" : "later");
        add(pos[i]);
        add(given[i].size() != w.size() ? "possessive" : "");
        add(pos[i], form[i]);
        add(pick(low, -1));
        add(pick(low, -2));
        add(pick(low, 1));
        add(pick(low, 2));
        add(pick(low, -1), low[i]);
        add(low[i], pick(low, 1));
        add(pick(form, -1), form[i]);
        add(form[i], pick(form, 1));
        add(pick(pos, -1));
        add(pick(pos, 1));
        add(pick(pos, -1), pos[i]);
        add(pos[i], pick(pos, 1));
        add(pick(pos, -2), pick(pos, -1));
        add(pick(pos, 1), pick(pos, 2));
        for (std::size_t l = 0; l < lists.size(); ++l) {
            const std::string name = std::to_string(l);
            add(name + marks[i][l]);
            add(name + marks[i][l], form[i]);
            add(name + marks[i][l], pos[i]);
            add(name + (i > 0 ? marks[i - 1][l] : '<'));
            add(name + (i + 1 < n ? marks[i + 1][l] : '>'));
        }
        add(marks[i]);
        add(marks[i], form[i]);
    }
}

// The best sequence of tags: emit is words x tags, between is tags x tags; I-kind only after B-kind or I-kind.
std::vector<std::uint32_t> viterbi(const std::vector<std::string>& tags, const std::vector<double>& emit,
                                   const double* between, std::size_t n) {
    const std::size_t k = tags.size();
    auto allowed = [&](std::size_t from, std::size_t to) {
        if (tags[to].compare(0, 2, "I-") != 0) return true;
        return from < k && tags[from].size() > 2 && tags[from].compare(2, std::string::npos, tags[to], 2, std::string::npos) == 0;
    };
    std::vector<double> best(n * k, -1e300);
    std::vector<std::uint32_t> back(n * k, 0), out(n, 0);
    for (std::size_t t = 0; t < k; ++t)
        if (allowed(k, t)) best[t] = emit[t];
    for (std::size_t i = 1; i < n; ++i)
        for (std::size_t t = 0; t < k; ++t)
            for (std::size_t s = 0; s < k; ++s) {
                if (!allowed(s, t)) continue;
                const double v = best[(i - 1) * k + s] + between[s * k + t] + emit[i * k + t];
                if (v > best[i * k + t]) best[i * k + t] = v, back[i * k + t] = static_cast<std::uint32_t>(s);
            }
    if (n == 0) return out;
    out[n - 1] = static_cast<std::uint32_t>(std::max_element(best.end() - static_cast<std::ptrdiff_t>(k), best.end()) -
                                            (best.end() - static_cast<std::ptrdiff_t>(k)));
    for (std::size_t i = n - 1; i > 0; --i) out[i - 1] = back[i * k + out[i]];
    return out;
}

}  // namespace

Recogniser train(const std::vector<Sentence>& data, std::vector<List> lists, std::size_t iterations, std::uint64_t seed,
                 const std::function<bool()>& stop) {
    Recogniser r;
    r.lists = std::move(lists);
    std::map<std::string, std::uint32_t> ids;
    for (const auto& s : data)
        for (const auto& t : s.tags) ids.emplace(t, 0);
    ids.erase("O");
    if (ids.empty() || ids.size() > 40) throw std::runtime_error("the tag column must hold O and up to 20 kinds of name");
    r.tags.push_back("O");
    for (auto& x : ids) x.second = static_cast<std::uint32_t>(r.tags.size()), r.tags.push_back(x.first);
    const std::size_t k = r.tags.size();

    struct Cell {
        std::vector<double> weight, total;
        std::uint64_t since = 0;
    };
    std::unordered_map<std::uint64_t, Cell> w;
    std::vector<double> between(k * k, 0), between_total(k * k, 0);
    std::uint64_t step = 0;
    auto update = [&](std::uint64_t f, std::uint32_t tag, double by) {
        Cell& c = w[f];
        if (c.weight.empty()) c.weight.assign(k, 0), c.total.assign(k, 0), c.since = step;
        for (std::size_t t = 0; t < k; ++t) c.total[t] += static_cast<double>(step - c.since) * c.weight[t];
        c.since = step;
        c.weight[tag] += by;
    };
    std::mt19937_64 random(seed);
    std::vector<std::size_t> order(data.size());
    std::iota(order.begin(), order.end(), std::size_t(0));
    std::vector<std::vector<std::uint64_t>> f;
    std::vector<double> emit;
    std::vector<std::uint32_t> gold;
    for (std::size_t pass = 0; pass < iterations; ++pass) {
        for (std::size_t i = order.size(); i > 1; --i) std::swap(order[i - 1], order[random() % i]);
        for (std::size_t at = 0; at < order.size(); ++at) {
            if ((at & 255) == 0 && stop && stop()) throw Stopped{};
            const Sentence& s = data[order[at]];
            const std::size_t n = s.words.size();
            if (n == 0) continue;
            features(r.lists, s.words, s.pos, f);
            emit.assign(n * k, 0);
            gold.assign(n, 0);
            for (std::size_t i = 0; i < n; ++i) {
                gold[i] = s.tags[i] == "O" ? 0 : ids[s.tags[i]];
                for (std::uint64_t x : f[i]) {
                    const auto it = w.find(x);
                    if (it != w.end())
                        for (std::size_t t = 0; t < k; ++t) emit[i * k + t] += it->second.weight[t];
                }
            }
            const auto guess = viterbi(r.tags, emit, between.data(), n);
            ++step;
            for (std::size_t i = 0; i < n; ++i) {
                if (guess[i] != gold[i])
                    for (std::uint64_t x : f[i]) update(x, gold[i], 1), update(x, guess[i], -1);
                if (i > 0 && (guess[i] != gold[i] || guess[i - 1] != gold[i - 1])) {
                    const std::size_t a = gold[i - 1] * k + gold[i], b = guess[i - 1] * k + guess[i];
                    // the sum of past values, kept for the average, is corrected by the time of the change
                    between[a] += 1, between_total[a] += static_cast<double>(step);
                    between[b] -= 1, between_total[b] -= static_cast<double>(step);
                }
            }
        }
    }
    const double steps = static_cast<double>(std::max<std::uint64_t>(1, step));
    for (std::size_t i = 0; i < k * k; ++i) r.between.push_back(static_cast<float>(between[i] - between_total[i] / steps));
    for (auto& entry : w) {
        Cell& c = entry.second;
        std::vector<float> mean(k);
        bool any = false;
        for (std::size_t t = 0; t < k; ++t) {
            mean[t] = static_cast<float>((c.total[t] + static_cast<double>(step - c.since) * c.weight[t]) / steps);
            any = any || std::fabs(mean[t]) > 3.0f;
        }
        if (any) r.weights.emplace(entry.first, std::move(mean));
    }
    return r;
}

std::vector<std::uint32_t> recognise(const Recogniser& r, const std::vector<std::string>& words,
                                     const std::vector<std::string>& pos) {
    const std::size_t n = words.size(), k = r.tags.size();
    if (n == 0) return {};
    std::vector<std::vector<std::uint64_t>> f;
    features(r.lists, words, pos, f);
    std::vector<double> emit(n * k, 0), between(r.between.begin(), r.between.end());
    for (std::size_t i = 0; i < n; ++i)
        for (std::uint64_t x : f[i]) {
            const auto it = r.weights.find(x);
            if (it != r.weights.end())
                for (std::size_t t = 0; t < k; ++t) emit[i * k + t] += it->second[t];
        }
    return viterbi(r.tags, emit, between.data(), n);
}

void save(const Recogniser& r, const std::string& path) {
    std::ofstream f(path, std::ios::binary | std::ios::trunc);
    auto put = [&](const void* x, std::size_t n) { f.write(static_cast<const char*>(x), static_cast<std::streamsize>(n)); };
    auto number = [&](std::uint32_t n) { put(&n, 4); };
    auto text = [&](const std::string& s) { number(static_cast<std::uint32_t>(s.size())), put(s.data(), s.size()); };
    put("TXNR", 4);
    number(static_cast<std::uint32_t>(r.tags.size()));
    for (const auto& t : r.tags) text(t);
    number(static_cast<std::uint32_t>(r.lists.size()));
    for (const auto& list : r.lists) {
        text(list.kind);
        std::vector<std::string> entries(list.entries.begin(), list.entries.end());
        std::sort(entries.begin(), entries.end());  // a fixed order, so that training the same data gives the same file
        number(static_cast<std::uint32_t>(entries.size()));
        for (const auto& e : entries) text(e);
    }
    put(r.between.data(), r.between.size() * 4);
    std::vector<std::uint64_t> keys;
    for (const auto& w : r.weights) keys.push_back(w.first);
    std::sort(keys.begin(), keys.end());
    number(static_cast<std::uint32_t>(keys.size()));
    for (std::uint64_t key : keys) put(&key, 8), put(r.weights.at(key).data(), r.tags.size() * 4);
    if (!f) throw std::runtime_error("could not write the name recogniser");
}

Recogniser load(const std::string& path) {
    std::ifstream f(path, std::ios::binary);
    if (!f) throw std::runtime_error("cannot read " + path);
    auto get = [&](void* x, std::size_t n) {
        if (n && !f.read(static_cast<char*>(x), static_cast<std::streamsize>(n)))
            throw std::runtime_error("the name recogniser file is damaged");
    };
    auto number = [&](std::uint32_t limit) {
        std::uint32_t n = 0;
        get(&n, 4);
        if (n > limit) throw std::runtime_error("the name recogniser file is damaged");
        return n;
    };
    auto text = [&] {
        std::string s(number(1 << 12), ' ');
        if (!s.empty()) get(&s[0], s.size());
        return s;
    };
    char magic[4];
    get(magic, 4);
    if (std::memcmp(magic, "TXNR", 4) != 0) throw std::runtime_error("not a name recogniser of tx");
    Recogniser r;
    for (std::uint32_t n = number(41); n; --n) r.tags.push_back(text());
    if (r.tags.size() < 2) throw std::runtime_error("the name recogniser file is damaged");
    for (std::uint32_t n = number(64); n; --n) {
        r.lists.emplace_back();
        r.lists.back().kind = text();
        std::uint32_t count = number(1u << 24);
        r.lists.back().entries.reserve(count);
        for (; count; --count) r.lists.back().entries.insert(text());
    }
    const std::size_t k = r.tags.size();
    r.between.resize(k * k);
    get(r.between.data(), k * k * 4);
    std::uint32_t count = number(1u << 27);
    r.weights.reserve(count);
    for (; count; --count) {
        std::uint64_t key = 0;
        get(&key, 8);
        auto& v = r.weights[key];
        v.resize(k);
        get(v.data(), k * 4);
    }
    return r;
}

}  // namespace tx::names
