#pragma once
#include <cstddef>
#include <cstdint>
#include <string>
#include <unordered_map>
#include <unordered_set>
#include <utility>
#include <vector>

namespace tx {

enum class Kind : std::uint8_t { word, number, url, punct };

struct Piece {
    std::uint32_t start, length;  // bytes in the text
    Kind kind;
    bool starts_sentence;
};

// Splits UTF-8 text into words, numbers, URLs and single punctuation or symbol characters.
// The text must be valid UTF-8.
void split(const std::string& text, bool keep_hyphens, std::vector<Piece>& out);

struct TokenOptions {
    bool lower = true;
    bool punct = false;  // keep punctuation and symbols
    bool numbers = true;
    bool urls = true;
    bool hyphens = true;  // keep hyphenated words whole
    bool stem = false;
    bool lemma = false;  // the dictionary form instead (lemma.hpp)
    std::string language = "english";  // of the stemmer (stem.hpp)
    std::unordered_set<std::string> stopwords;
    std::unordered_map<std::string, std::string> substitute;  // lowercased word -> the word to use; empty: leave out
    std::vector<int> ngrams = {1};
    std::vector<int> skip;                  // words that may be left out between the words of an n-gram; empty: none
    int characters = 0;                     // above 0: runs of this many letters and digits instead of words
    std::size_t min_length = 0, max_length = 0;  // in characters; 0: no limit
    std::vector<std::string> keep, drop;    // patterns with * and ?, matched against the lowercased word
    std::vector<std::vector<std::string>> phrases;  // lowercased words that become one token
};

std::string lowercase(const std::string& s);

enum class Unit { sentence, paragraph, chunk };
// Byte ranges (start, length) of the sentences, paragraphs (separated by blank lines) or chunks of size words of a
// text. Consecutive chunks share overlap words. A text without words has none.
std::vector<std::pair<std::uint32_t, std::uint32_t>> segments(const std::string& text, Unit unit, std::size_t size,
                                                              std::size_t overlap);
const std::vector<std::string>& english_stopwords();

}  // namespace tx
