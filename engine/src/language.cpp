#include "tx/language.hpp"

#include <algorithm>
#include <cstring>
#include <iterator>
#include <map>
#include <set>
#include <sstream>
#include <unordered_map>
#include <utility>

#include "tx/lemma.hpp"
#include "tx/text.hpp"

namespace tx {
namespace {

#include "stopwords_lang.inc"
#include "words_en.inc"

const std::unordered_map<std::string, std::uint32_t>& stop_languages() {  // word -> bit mask of languages
    static const auto table = [] {
        std::unordered_map<std::string, std::uint32_t> out;
        std::uint32_t bit = 1;
        for (const auto& l : kLanguageWords) {
            std::istringstream words(l.second);
            for (std::string w; words >> w;) out[w] |= bit;
            bit <<= 1;
        }
        return out;
    }();
    return table;
}

int listed_size(const std::string& word) {  // the SCOWL size that lists it, else 99
    const auto it = std::lower_bound(std::begin(kListed), std::end(kListed), word.c_str(),
                                     [](const std::pair<const char*, unsigned char>& a, const char* b) {
                                         return std::strcmp(a.first, b) < 0;
                                     });
    return it != std::end(kListed) && word == it->first ? it->second : 99;
}

// Every listed word once, for suggestions.
const std::vector<std::string>& listed() {
    static const std::vector<std::string> words = [] {
        std::set<std::string> all;
        for (const auto& w : kListed) all.insert(w.first);
        for (const std::string& w : wordnet_words()) all.insert(w);
        return std::vector<std::string>(all.begin(), all.end());
    }();
    return words;
}

// Edit distance with swaps of neighbours (optimal string alignment), giving up above limit.
int distance(const std::string& a, const std::string& b, int limit, std::vector<int>& rows) {
    const std::size_t n = a.size(), m = b.size();
    rows.assign(3 * (m + 1), 0);
    int* two = rows.data();
    int* one = two + m + 1;
    int* now = one + m + 1;
    for (std::size_t j = 0; j <= m; ++j) one[j] = static_cast<int>(j);
    for (std::size_t i = 1; i <= n; ++i) {
        now[0] = static_cast<int>(i);
        int least = now[0];
        for (std::size_t j = 1; j <= m; ++j) {
            int d = std::min({one[j] + 1, now[j - 1] + 1, one[j - 1] + (a[i - 1] != b[j - 1])});
            if (i > 1 && j > 1 && a[i - 1] == b[j - 2] && a[i - 2] == b[j - 1]) d = std::min(d, two[j - 2] + 1);
            now[j] = d;
            least = std::min(least, d);
        }
        if (least > limit) return limit + 1;
        int* spare = two;
        two = one;
        one = now;
        now = spare;
    }
    return one[m];
}

}  // namespace

LanguageGuess guess_language(const std::vector<std::string>& words, double least_share) {
    const std::size_t languages = std::size(kLanguageWords);
    std::vector<double> hits(languages, 0);
    std::vector<std::set<std::string>> distinct(languages);
    for (const std::string& w : words) {
        const auto it = stop_languages().find(w);
        if (it == stop_languages().end()) continue;
        for (std::size_t l = 0; l < languages; ++l)
            if (it->second & (1u << l)) ++hits[l], distinct[l].insert(w);
    }
    LanguageGuess out;
    if (words.empty()) return out;
    std::size_t best = 0;
    for (std::size_t l = 1; l < languages; ++l)
        if (hits[l] > hits[best] || (hits[l] == hits[best] && distinct[l].size() > distinct[best].size())) best = l;
    out.share = hits[best] / words.size();
    if (hits[best] > 0 && out.share >= least_share) out.code = kLanguageWords[best].first;
    return out;
}

bool spelled(const std::string& word) {
    if (listed_size(word) < 99 || wordnet_listed(word)) return true;
    // possessives
    if (word.size() > 2 && word.compare(word.size() - 2, 2, "'s") == 0) return spelled(word.substr(0, word.size() - 2));
    return false;
}

std::vector<Suggestion> suggest(const std::string& word, int max_distance,
                                const std::function<double(const std::string&)>& frequency, std::size_t how_many) {
    struct Found {
        int distance;
        double here;
        int size;
        unsigned elsewhere;
        const std::string* word;
    };
    std::vector<Found> found;
    std::vector<int> rows;
    int limit = max_distance;
    for (const std::string& candidate : listed()) {
        const long gap = static_cast<long>(candidate.size()) - static_cast<long>(word.size());
        if (gap > limit || gap < -limit) continue;
        const int d = distance(word, candidate, limit, rows);
        if (d > limit) continue;
        found.push_back({d, frequency(candidate), listed_size(candidate), wordnet_count(candidate), &candidate});
        if (how_many == 1) limit = std::min(limit, d);
    }
    std::sort(found.begin(), found.end(), [](const Found& a, const Found& b) {
        if (a.distance != b.distance) return a.distance < b.distance;
        if (a.here != b.here) return a.here > b.here;
        if (a.size != b.size) return a.size < b.size;
        if (a.elsewhere != b.elsewhere) return a.elsewhere > b.elsewhere;
        return *a.word < *b.word;
    });
    std::vector<Suggestion> out;
    for (std::size_t i = 0; i < found.size() && i < how_many; ++i) out.push_back({*found[i].word, found[i].distance});
    return out;
}

}  // namespace tx
