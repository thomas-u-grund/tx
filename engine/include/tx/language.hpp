#pragma once
// Which language a text is in, and English spelling.
#include <cstddef>
#include <cstdint>
#include <functional>
#include <string>
#include <vector>

namespace tx {

struct LanguageGuess {
    std::string code;   // ISO 639-1; empty when no list matches enough words
    double share = 0;   // of the words that are stop words of that language
};
// The language whose Snowball stop words make up the largest share of the words (da de en es fi fr hu it nl no pt ro
// ru sv). Ties go to the list with more distinct words met. words are lowercase.
LanguageGuess guess_language(const std::vector<std::string>& words, double least_share);

// Whether an English word is listed (SCOWL up to size 60, WordNet).
bool spelled(const std::string& word);

struct Suggestion {
    std::string word;
    int distance = 0;  // edits: a letter added, dropped, changed or two neighbours swapped
};
// The closest listed words within max_distance edits. Among equally close words, those more frequent in the texts
// (frequency of a word, 0 if absent) come first, then the commoner ones by SCOWL's size and WordNet's counts.
std::vector<Suggestion> suggest(const std::string& word, int max_distance,
                                const std::function<double(const std::string&)>& frequency, std::size_t how_many);

}  // namespace tx
