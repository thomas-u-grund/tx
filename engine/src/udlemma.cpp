#include "tx/udlemma.hpp"

#include <algorithm>
#include <fstream>
#include <map>
#include <memory>
#include <set>
#include <stdexcept>
#include <tuple>

namespace tx::udlemma {
namespace {

constexpr std::size_t kLongest = 6;  // characters of an ending

// Where the characters of a UTF-8 string start, and its end.
std::vector<std::size_t> bounds(const std::string& s) {
    std::vector<std::size_t> at;
    for (std::size_t i = 0; i < s.size(); ++i)
        if ((static_cast<unsigned char>(s[i]) & 0xC0) != 0x80) at.push_back(i);
    at.push_back(s.size());
    return at;
}

// The longest stretch the two share stays; what is around it changes.
Change change(const std::string& form, const std::string& lemma) {
    const auto f = bounds(form), l = bounds(lemma);
    std::size_t best = 0, at_form = 0, at_lemma = 0;
    std::vector<std::size_t> row(l.size(), 0);
    for (std::size_t i = 0; i + 1 < f.size(); ++i)
        for (std::size_t j = l.size() - 1; j-- > 0;) {
            const bool same = form.compare(f[i], f[i + 1] - f[i], lemma, l[j], l[j + 1] - l[j]) == 0;
            row[j + 1] = same ? row[j] + 1 : 0;
            if (row[j + 1] > best) best = row[j + 1], at_form = i + 1 - best, at_lemma = j + 1 - best;
        }
    return {form.substr(0, f[at_form]), form.substr(f[at_form + best]), lemma.substr(0, l[at_lemma]),
            lemma.substr(l[at_lemma + best])};
}

bool fits(const std::string& word, const Change& c) {
    return word.size() > c.front.size() + c.back.size() && word.compare(0, c.front.size(), c.front) == 0 &&
           word.compare(word.size() - c.back.size(), c.back.size(), c.back) == 0;
}

std::string apply(const std::string& word, const Change& c) {
    return c.start + word.substr(c.front.size(), word.size() - c.front.size() - c.back.size()) + c.end;
}

std::string by_rule(const Model& m, const std::string& word, const std::string& upos) {
    const auto at = bounds(word);
    const std::size_t n = at.size() - 1;
    for (std::size_t length = std::min(n, kLongest) + 1; length-- > 0;) {
        const auto rule = m.rules.find(upos + '\t' + word.substr(at[n - length]));
        if (rule != m.rules.end() && fits(word, rule->second)) return apply(word, rule->second);
    }
    return word;
}

}  // namespace

Model train(const std::vector<Word>& words) {
    // for every form, with and without its part of speech, the lemma it mostly has
    std::map<std::pair<std::string, std::string>, std::map<std::string, std::size_t>> seen;
    for (const auto& w : words) {
        if (w.upos == "PUNCT" || w.upos == "SYM") continue;  // their lemma is themselves
        ++seen[{w.upos, w.form}][w.lemma];
        if (!w.upos.empty()) ++seen[{"", w.form}][w.lemma];
    }
    using Key = std::tuple<std::string, std::string, std::string, std::string>;
    std::map<std::string, std::map<Key, std::size_t>> tally;
    std::vector<std::tuple<std::string, std::string, std::string>> forms;
    for (const auto& s : seen) {
        const std::string& upos = s.first.first;
        const std::string& form = s.first.second;
        const auto best = std::max_element(s.second.begin(), s.second.end(),
                                           [](const auto& a, const auto& b) { return a.second < b.second; });
        forms.emplace_back(upos, form, best->first);
        const Change c = change(form, best->first);
        const auto at = bounds(form);
        const std::size_t n = at.size() - 1;
        for (std::size_t length = 0; length <= std::min(n, kLongest); ++length) {
            const std::string ending = form.substr(at[n - length]);
            ++tally[upos + '\t' + ending][Key(c.front, c.back, c.start, c.end)];
        }
    }
    Model m;
    for (const auto& t : tally) {  // in order, so shorter endings are not yet known: prune afterwards
        const auto best = std::max_element(t.second.begin(), t.second.end(),
                                           [](const auto& a, const auto& b) { return a.second < b.second; });
        const bool any = t.first.back() == '\t';
        if (best->second < 2 && !any) continue;
        m.rules[t.first] = {std::get<0>(best->first), std::get<1>(best->first), std::get<2>(best->first),
                            std::get<3>(best->first)};
    }
    for (const auto& f : forms)
        if (by_rule(m, std::get<1>(f), std::get<0>(f)) != std::get<2>(f))
            m.known[std::get<0>(f) + '\t' + std::get<1>(f)] = std::get<2>(f);
    return m;
}

std::string lemma(const Model& m, const std::string& word, const std::string& upos) {
    if (upos == "PUNCT" || upos == "SYM") return word;
    const auto at = m.known.find(upos + '\t' + word);
    if (at != m.known.end()) return at->second;
    // a form that only the other table lists is one the rules get right for this part of speech
    if (!upos.empty()) {
        const std::string made = by_rule(m, word, upos);
        if (made != word || m.rules.count(upos + '\t')) return made;
        return lemma(m, word, "");
    }
    return by_rule(m, word, "");
}

void save(const Model& m, const std::string& path) {
    std::ofstream out(path, std::ios::binary | std::ios::trunc);
    out << "txlemma 1\n";
    for (const auto& k : std::map<std::string, std::string>(m.known.begin(), m.known.end()))
        out << "w\t" << k.first << '\t' << k.second << '\n';
    std::map<std::string, const Change*> rules;
    for (const auto& r : m.rules) rules[r.first] = &r.second;
    for (const auto& r : rules)
        out << "r\t" << r.first << '\t' << r.second->front << '\t' << r.second->back << '\t' << r.second->start << '\t'
            << r.second->end << '\n';
    if (!out) throw std::runtime_error("cannot write " + path);
}

Model load(const std::string& path) {
    std::ifstream in(path, std::ios::binary);
    std::string line;
    if (!in || !std::getline(in, line) || line != "txlemma 1") throw std::runtime_error(path + " is not a tx lemma model");
    Model m;
    std::vector<std::string> f;
    while (std::getline(in, line)) {
        f.clear();
        for (std::size_t from = 0;;) {
            const auto to = line.find('\t', from);
            f.push_back(line.substr(from, to - from));
            if (to == std::string::npos) break;
            from = to + 1;
        }
        if (f.size() == 4 && f[0] == "w") m.known[f[1] + '\t' + f[2]] = f[3];
        else if (f.size() == 7 && f[0] == "r") m.rules[f[1] + '\t' + f[2]] = {f[3], f[4], f[5], f[6]};
        else throw std::runtime_error(path + " is damaged");
    }
    return m;
}

namespace {
std::map<std::string, std::string> files;
std::map<std::string, std::unique_ptr<Model>> loaded;
}  // namespace

void set_file(const std::string& language, const std::string& path) {
    if (files[language] == path) return;
    files[language] = path;
    loaded.erase(language);
}

std::string lemma_of(const std::string& language, const std::string& word, const std::string& upos) {
    auto& m = loaded[language];
    if (!m) {
        const auto at = files.find(language);
        if (at == files.end() || at->second.empty())
            throw std::runtime_error("the " + language + " lemma model is not installed: type tx install");
        m = std::make_unique<Model>(load(at->second));
    }
    return lemma(*m, word, upos);
}

}  // namespace tx::udlemma
