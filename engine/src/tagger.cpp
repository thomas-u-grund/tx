#include "tx/tagger.hpp"

#include <algorithm>
#include <cmath>
#include <cstring>
#include <fstream>
#include <map>
#include <numeric>
#include <random>
#include <stdexcept>

#include "tx/text.hpp"
#include "tx/utf8.hpp"

namespace tx::tagger {
namespace {

std::uint64_t hash_of(int kind, const std::string& a, const std::string& b = std::string()) {
    std::uint64_t h = 1469598103934665603ULL ^ static_cast<std::uint64_t>(kind);
    auto eat = [&](unsigned char c) { h = (h ^ c) * 1099511628211ULL; };
    eat(0);
    for (unsigned char c : a) eat(c);
    eat(1);
    for (unsigned char c : b) eat(c);
    return h;
}

// What the features see of a word: lowercase, with numbers made alike.
std::string plain(const std::string& w) {
    if (!w.empty() && std::all_of(w.begin(), w.end(), [](unsigned char c) { return std::isdigit(c); }))
        return w.size() == 4 ? "!YEAR" : "!NUMBER";
    if (!w.empty() && std::isdigit(static_cast<unsigned char>(w[0]))) return "!DIGIT";
    return lowercase(w);
}
std::string shape(const std::string& w) {
    std::string s;
    for (unsigned char c : w) {
        const char k = std::isupper(c) ? 'X' : std::islower(c) ? 'x' : std::isdigit(c) ? '9' : c < 0x80 ? static_cast<char>(c) : 'u';
        if (s.empty() || s.back() != k) s += k;
    }
    return s;
}
std::string tail(const std::string& w, std::size_t n) { return w.size() > n ? w.substr(w.size() - n) : w; }

void features(const std::vector<std::string>& words, const std::vector<std::string>& context, std::size_t i,
              const std::string& before, const std::string& before2, std::vector<std::uint64_t>& out) {
    const std::string& w = words[i];
    const std::string& c = context[i + 2];
    const std::string &p1 = context[i + 1], &p2 = context[i], &n1 = context[i + 3], &n2 = context[i + 4];
    out.clear();
    out.push_back(hash_of(0, ""));
    out.push_back(hash_of(1, c));
    out.push_back(hash_of(2, tail(c, 3)));
    out.push_back(hash_of(3, w.substr(0, 1)));
    out.push_back(hash_of(4, before));
    out.push_back(hash_of(5, before2));
    out.push_back(hash_of(6, before, before2));
    out.push_back(hash_of(7, before, c));
    out.push_back(hash_of(8, p1));
    out.push_back(hash_of(9, tail(p1, 3)));
    out.push_back(hash_of(10, p2));
    out.push_back(hash_of(11, n1));
    out.push_back(hash_of(12, tail(n1, 3)));
    out.push_back(hash_of(13, n2));
    out.push_back(hash_of(14, shape(w)));
    out.push_back(hash_of(15, shape(w), i == 0 ? "first" : "later"));
    out.push_back(hash_of(16, tail(c, 2)));
    out.push_back(hash_of(17, tail(c, 4)));
    out.push_back(hash_of(18, p1, c));
    out.push_back(hash_of(19, c, n1));
}

std::vector<std::string> context_of(const std::vector<std::string>& words) {
    std::vector<std::string> out{"-START2-", "-START-"};
    for (const auto& w : words) out.push_back(plain(w));
    out.push_back("-END-");
    out.push_back("-END2-");
    return out;
}

}  // namespace

std::vector<Sentence> read_conll(const std::string& path, std::size_t word_column, std::size_t tag_column) {
    std::ifstream in(path, std::ios::binary);
    if (!in) throw std::runtime_error("cannot read " + path);
    std::vector<Sentence> out;
    Sentence s;
    std::string line;
    std::size_t number = 0;
    auto close = [&] {
        if (!s.words.empty()) out.push_back(std::move(s));
        s = Sentence();
    };
    const std::size_t need = std::max(word_column, tag_column);
    while (std::getline(in, line)) {
        ++number;
        if (!line.empty() && line.back() == '\r') line.pop_back();
        if (line.empty()) {
            close();
            continue;
        }
        if (line[0] == '#' && line.find('\t') == std::string::npos) continue;
        if (!valid_utf8(line.data(), line.size()))
            throw std::runtime_error("line " + std::to_string(number) + " is not valid UTF-8");
        const char* between = line.find('\t') != std::string::npos ? "\t" : " ";
        std::vector<std::string> fields;
        for (std::size_t from = 0; (from = line.find_first_not_of(between, from)) != std::string::npos;) {
            const std::size_t to = line.find_first_of(between, from);
            fields.push_back(line.substr(from, to - from));
            from = to;
        }
        if (fields.empty()) {
            close();
            continue;
        }
        if (fields.size() == 10 && fields[0].find_first_of("-.") != std::string::npos) continue;  // CoNLL-U ranges
        if (fields[0] == "-DOCSTART-") continue;
        if (fields.size() < need)
            throw std::runtime_error("line " + std::to_string(number) + " has fewer than " + std::to_string(need) + " fields");
        s.words.push_back(fields[word_column - 1]);
        s.tags.push_back(fields[tag_column - 1]);
    }
    close();
    if (out.empty()) throw std::runtime_error("the file holds no sentences");
    return out;
}

Tagger train(const std::vector<Sentence>& data, std::size_t iterations, std::uint64_t seed,
             const std::function<bool()>& stop) {
    Tagger t;
    std::map<std::string, std::uint32_t> ids;
    for (const auto& s : data)
        for (const auto& g : s.tags) ids.emplace(g, 0);
    if (ids.size() < 2 || ids.size() > 500) throw std::runtime_error("the tag column must take 2 to 500 different values");
    for (auto& p : ids) p.second = static_cast<std::uint32_t>(t.tags.size()), t.tags.push_back(p.first);
    const std::size_t k = t.tags.size();

    std::unordered_map<std::string, std::unordered_map<std::uint32_t, std::size_t>> seen;
    for (const auto& s : data)
        for (std::size_t i = 0; i < s.words.size(); ++i) ++seen[s.words[i]][ids[s.tags[i]]];
    for (const auto& w : seen) {
        std::size_t total = 0, top = 0;
        std::uint32_t best = 0;
        for (const auto& c : w.second) {
            total += c.second;
            if (c.second > top) top = c.second, best = c.first;
        }
        if (total >= 20 && top >= 0.97 * total) t.certain.emplace(w.first, best);
    }

    struct Cell {
        std::uint32_t tag;
        float weight;
        double total;
        std::uint64_t since;
    };
    std::unordered_map<std::uint64_t, std::vector<Cell>> w;
    std::uint64_t step = 0;
    auto update = [&](std::uint64_t f, std::uint32_t tag, float by) {
        auto& cells = w[f];
        for (Cell& c : cells)
            if (c.tag == tag) {
                c.total += static_cast<double>(step - c.since) * c.weight;
                c.since = step;
                c.weight += by;
                return;
            }
        cells.push_back({tag, by, 0, step});
    };
    std::mt19937_64 random(seed);
    std::vector<std::size_t> order(data.size());
    std::iota(order.begin(), order.end(), std::size_t(0));
    std::vector<std::uint64_t> f;
    std::vector<double> score(k);
    for (std::size_t pass = 0; pass < iterations; ++pass) {
        for (std::size_t i = order.size(); i > 1; --i) std::swap(order[i - 1], order[random() % i]);
        for (std::size_t n = 0; n < order.size(); ++n) {
            if ((n & 255) == 0 && stop && stop()) throw Stopped{};
            const Sentence& s = data[order[n]];
            const std::vector<std::string> context = context_of(s.words);
            std::string before = "-START-", before2 = "-START2-";
            for (std::size_t i = 0; i < s.words.size(); ++i) {
                std::uint32_t guess;
                const auto sure = t.certain.find(s.words[i]);
                if (sure != t.certain.end()) {
                    guess = sure->second;
                } else {
                    features(s.words, context, i, before, before2, f);
                    std::fill(score.begin(), score.end(), 0.0);
                    for (std::uint64_t x : f) {
                        const auto it = w.find(x);
                        if (it != w.end())
                            for (const Cell& c : it->second) score[c.tag] += c.weight;
                    }
                    guess = static_cast<std::uint32_t>(std::max_element(score.begin(), score.end()) - score.begin());
                    const std::uint32_t truth = ids[s.tags[i]];
                    ++step;
                    if (guess != truth)
                        for (std::uint64_t x : f) update(x, truth, 1), update(x, guess, -1);
                }
                before2 = std::move(before);
                before = t.tags[guess];
            }
        }
    }
    for (const auto& entry : w) {
        std::vector<std::pair<std::uint32_t, float>> kept;
        for (const Cell& c : entry.second) {
            const double total = c.total + static_cast<double>(step - c.since) * c.weight;
            const float average = static_cast<float>(total / std::max<std::uint64_t>(1, step));
            if (std::fabs(average) > 1e-3f) kept.push_back({c.tag, average});
        }
        if (!kept.empty()) t.weights.emplace(entry.first, std::move(kept));
    }
    return t;
}

std::vector<std::uint32_t> tag(const Tagger& t, const std::vector<std::string>& words) {
    const std::vector<std::string> context = context_of(words);
    std::vector<std::uint32_t> out(words.size(), 0);
    std::vector<std::uint64_t> f;
    std::vector<double> score(t.tags.size());
    std::string before = "-START-", before2 = "-START2-";
    for (std::size_t i = 0; i < words.size(); ++i) {
        const auto sure = t.certain.find(words[i]);
        if (sure != t.certain.end()) {
            out[i] = sure->second;
        } else {
            features(words, context, i, before, before2, f);
            std::fill(score.begin(), score.end(), 0.0);
            for (std::uint64_t x : f) {
                const auto it = t.weights.find(x);
                if (it != t.weights.end())
                    for (const auto& c : it->second) score[c.first] += c.second;
            }
            out[i] = static_cast<std::uint32_t>(std::max_element(score.begin(), score.end()) - score.begin());
        }
        before2 = std::move(before);
        before = t.tags[out[i]];
    }
    return out;
}

void save(const Tagger& t, const std::string& path) {
    std::ofstream f(path, std::ios::binary | std::ios::trunc);
    auto put = [&](const void* p, std::size_t n) { f.write(static_cast<const char*>(p), static_cast<std::streamsize>(n)); };
    auto number = [&](std::uint64_t n) { put(&n, 8); };
    auto text = [&](const std::string& s) { number(s.size()), put(s.data(), s.size()); };
    put("TXTG", 4);
    number(t.tags.size());
    for (const auto& s : t.tags) text(s);
    number(t.certain.size());
    for (const auto& c : t.certain) text(c.first), number(c.second);
    number(t.weights.size());
    for (const auto& w : t.weights) {
        number(w.first);
        number(w.second.size());
        for (const auto& c : w.second) put(&c.first, 4), put(&c.second, 4);
    }
    if (!f) throw std::runtime_error("could not write the tagger");
}

Tagger load(const std::string& path) {
    std::ifstream f(path, std::ios::binary);
    if (!f) throw std::runtime_error("cannot read " + path);
    auto get = [&](void* p, std::size_t n) {
        if (n && !f.read(static_cast<char*>(p), static_cast<std::streamsize>(n)))
            throw std::runtime_error("the tagger file is damaged");
    };
    auto number = [&](std::uint64_t limit) {
        std::uint64_t n = 0;
        get(&n, 8);
        if (n > limit) throw std::runtime_error("the tagger file is damaged");
        return n;
    };
    auto text = [&] {
        std::string s(number(1 << 20), ' ');
        if (!s.empty()) get(&s[0], s.size());
        return s;
    };
    char magic[4];
    get(magic, 4);
    if (std::memcmp(magic, "TXTG", 4) != 0) throw std::runtime_error("not a tagger made by tx tagger");
    Tagger t;
    for (std::uint64_t n = number(500); n; --n) t.tags.push_back(text());
    if (t.tags.size() < 2) throw std::runtime_error("the tagger file is damaged");
    for (std::uint64_t n = number(1u << 26); n; --n) {
        std::string w = text();
        t.certain.emplace(std::move(w), static_cast<std::uint32_t>(number(t.tags.size() - 1)));
    }
    for (std::uint64_t n = number(1u << 28); n; --n) {
        std::uint64_t key = 0;
        get(&key, 8);
        auto& cells = t.weights[key];
        cells.resize(number(t.tags.size()));
        for (auto& c : cells) {
            get(&c.first, 4), get(&c.second, 4);
            if (c.first >= t.tags.size()) throw std::runtime_error("the tagger file is damaged");
        }
    }
    return t;
}

}  // namespace tx::tagger
