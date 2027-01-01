#pragma once
#include <string>
#include <unordered_map>
#include <vector>

namespace tx {

struct Sentiment {
    double compound = 0, positive = 0, neutral = 0, negative = 0;
    bool scored = false;  // false if there is nothing to score
};

// VADER (Hutto and Gilbert 2014), ported from its MIT-licensed Python source so that the numbers agree.
// whole: the text is scored as one unit, as vaderSentiment does; otherwise each sentence and then averaged.
Sentiment sentiment(const std::string& text, bool whole);

// Sentence scores from the user's own word list, with words around a scored word that change it: the method of the R
// package sentimentr (Rinker; MIT licence).
struct ShiftOptions {
    std::unordered_map<std::string, double> polarity;  // words or phrases, lower case, words joined by one space
    std::unordered_map<std::string, int> shifter;      // 1 negator, 2 amplifier, 3 de-amplifier, 4 adversative
    std::size_t before = 5, after = 2, longest = 1;    // words looked at on either side; longest phrase
    double amplifier = 0.8, adversative = 0.25;
};
struct SentenceScore {
    std::size_t start = 0, length = 0;  // bytes of the text
    std::size_t words = 0;
    double score = 0;
};
std::vector<SentenceScore> shifted_sentiment(const std::string& text, const ShiftOptions& options);
// the built-in English shifters
const std::unordered_map<std::string, int>& english_shifters();

}  // namespace tx
