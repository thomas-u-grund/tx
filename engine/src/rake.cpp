#include "tx/rake.hpp"

#include <algorithm>
#include <map>
#include <unordered_map>
#include <unordered_set>

#include "tx/text.hpp"

namespace tx {

std::vector<Keyword> rake(const std::vector<std::string>& texts, const std::vector<std::string>& stopwords,
                          std::size_t most, std::size_t least) {
    std::unordered_set<std::string> stop;
    for (const auto& w : stopwords) stop.insert(lowercase(w));
    struct Word {
        std::size_t degree = 0, count = 0;
    };
    std::unordered_map<std::string, Word> words;
    std::map<std::string, std::pair<std::vector<std::string>, std::size_t>> phrases;  // text -> words, count
    std::vector<std::string> run;
    auto close = [&] {
        if (run.empty()) return;
        std::string text;
        for (const auto& w : run) text += (text.empty() ? "" : " ") + w;
        for (const auto& w : run) words[w].degree += run.size() - 1, ++words[w].count;
        auto& phrase = phrases[text];
        if (!phrase.second++) phrase.first = run;
        run.clear();
    };
    std::vector<Piece> pieces;
    for (const auto& text : texts) {
        pieces.clear();
        split(text, true, pieces);
        for (const auto& p : pieces) {
            if (p.kind != Kind::word) {
                close();
                continue;
            }
            std::string word = lowercase(text.substr(p.start, p.length));
            for (std::size_t at; (at = word.find("\xE2\x80\x99")) != std::string::npos;) word.replace(at, 3, "'");
            if (stop.count(word)) close();
            else run.push_back(std::move(word));
        }
        close();
    }
    std::vector<Keyword> out;
    for (const auto& phrase : phrases) {
        const std::vector<std::string>& in = phrase.second.first;
        std::vector<std::string> different(in);
        std::sort(different.begin(), different.end());
        different.erase(std::unique(different.begin(), different.end()), different.end());
        if (different.size() > most || phrase.second.second < least) continue;
        double score = 0;
        for (const auto& w : different) score += static_cast<double>(words[w].degree) / words[w].count;
        out.push_back({phrase.first, different.size(), phrase.second.second, score});
    }
    std::stable_sort(out.begin(), out.end(), [](const Keyword& a, const Keyword& b) { return a.score > b.score; });
    return out;
}

}  // namespace tx
