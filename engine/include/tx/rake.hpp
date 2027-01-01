#pragma once
// Keyword phrases by RAKE (Rose and others 2010), scored as keywords_rake of the R package udpipe scores them.
#include <string>
#include <vector>

namespace tx {

struct Keyword {
    std::string text;
    std::size_t words, count;  // different words in the phrase; how often it was found
    double score;              // sum over its words of (words it stood next to) / (times it occurred)
};

// A candidate is a run of words between stop words, numbers, addresses, punctuation and the ends of documents, in lower
// case. Phrases of more than most words or found fewer than least times are left out. Highest score first.
std::vector<Keyword> rake(const std::vector<std::string>& texts, const std::vector<std::string>& stopwords,
                          std::size_t most, std::size_t least);

}  // namespace tx
