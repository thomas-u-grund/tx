#include "tx/lemma.hpp"

#include <algorithm>
#include <cstring>
#include <iterator>

namespace tx {
namespace {

struct WordnetWord {
    const char* word;
    unsigned char mask;
    unsigned short count[4];
};
struct WordnetException {
    const char* form;
    const char* base;
    unsigned char pos;
};
#include "wordnet_en.inc"

const WordnetWord* find(const std::string& word) {
    const auto it = std::lower_bound(std::begin(kWords), std::end(kWords), word.c_str(),
                                     [](const WordnetWord& a, const char* b) { return std::strcmp(a.word, b) < 0; });
    return it != std::end(kWords) && word == it->word ? it : nullptr;
}
bool is(const std::string& word, Pos pos) {
    const WordnetWord* w = find(word);
    return w && (w->mask & (1 << static_cast<int>(pos)));
}

struct Rule {
    Pos pos;
    const char* end;
    const char* with;
};
// The detachment rules of morphy (WordNet documentation, morphy(7WN)).
const Rule kRules[] = {
    {Pos::noun, "s", ""},     {Pos::noun, "ses", "s"},   {Pos::noun, "ves", "f"},  {Pos::noun, "xes", "x"},
    {Pos::noun, "zes", "z"},  {Pos::noun, "ches", "ch"}, {Pos::noun, "shes", "sh"}, {Pos::noun, "men", "man"},
    {Pos::noun, "ies", "y"},  {Pos::verb, "s", ""},      {Pos::verb, "ies", "y"},  {Pos::verb, "es", "e"},
    {Pos::verb, "es", ""},    {Pos::verb, "ed", "e"},    {Pos::verb, "ed", ""},    {Pos::verb, "ing", "e"},
    {Pos::verb, "ing", ""},   {Pos::adj, "er", ""},      {Pos::adj, "est", ""},    {Pos::adj, "er", "e"},
    {Pos::adj, "est", "e"},
};

// Words that only look inflected.
const char* const kKept[] = {"always", "anything", "as",     "besides", "during", "evening",  "everything", "hers",
                             "his",    "its",      "morning", "news",    "nothing", "ours",    "perhaps",    "plus",
                             "something", "sometimes", "theirs", "this", "thus",   "towards",  "us",         "versus",
                             "whereas", "whose",   "yes",     "yours"};

}  // namespace

std::vector<std::string> base_forms(const std::string& word, Pos pos) {
    std::vector<std::string> out;
    auto add = [&](const std::string& form) {
        if (is(form, pos) && std::find(out.begin(), out.end(), form) == out.end()) out.push_back(form);
    };
    const auto range = std::equal_range(std::begin(kExceptions), std::end(kExceptions),
                                        WordnetException{word.c_str(), "", 0},
                                        [](const WordnetException& a, const WordnetException& b) {
                                            return std::strcmp(a.form, b.form) < 0;
                                        });
    bool excepted = false;
    for (auto it = range.first; it != range.second; ++it)
        if (it->pos == static_cast<int>(pos)) excepted = true, add(it->base);
    add(word);
    if (excepted) return out;
    for (const Rule& r : kRules) {
        const std::size_t n = std::strlen(r.end);
        if (r.pos == pos && word.size() > n && word.compare(word.size() - n, n, r.end) == 0)
            add(word.substr(0, word.size() - n) + r.with);
    }
    return out;
}

std::string lemma(const std::string& word, Pos pos) {
    if (std::find_if(std::begin(kKept), std::end(kKept), [&](const char* k) { return word == k; }) != std::end(kKept))
        return word;
    const std::vector<std::string> forms = base_forms(word, pos);
    const std::string* best = nullptr;
    long best_count = -1;
    for (const std::string& f : forms) {
        if (f.size() < 2) continue;
        const long n = find(f)->count[static_cast<int>(pos)];
        if (n > best_count || (n == best_count && f != word && *best == word)) best = &f, best_count = n;
    }
    return best ? *best : word;
}

std::string lemma(const std::string& word) {
    if (word.size() < 3 ||
        std::find_if(std::begin(kKept), std::end(kKept), [&](const char* k) { return word == k; }) != std::end(kKept))
        return word;
    std::string best = word;
    long best_count = -1;
    bool inflected = false;
    for (int p = 0; p < 4; ++p)
        for (const std::string& f : base_forms(word, static_cast<Pos>(p))) {
            if (f.size() < 2) continue;
            const long n = find(f)->count[p];
            const bool changed = f != word;
            // more often met wins; at equal counts a base form wins over the word itself
            if (n > best_count || (n == best_count && changed && !inflected)) best = f, best_count = n, inflected = changed;
        }
    return best;
}

std::vector<std::string> wordnet_words() {
    std::vector<std::string> out;
    out.reserve(std::size(kWords));
    for (const WordnetWord& w : kWords) out.push_back(w.word);
    return out;
}

unsigned wordnet_count(const std::string& word) {
    const WordnetWord* w = find(word);
    return w ? static_cast<unsigned>(w->count[0]) + w->count[1] + w->count[2] + w->count[3] : 0;
}

bool wordnet_listed(const std::string& word) { return find(word) != nullptr; }

}  // namespace tx
