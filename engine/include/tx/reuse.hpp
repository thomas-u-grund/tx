#pragma once
// Text reuse: passages two documents share. Pairs that share a run of ngram words are aligned word by word by
// Smith and Waterman's (1981) local alignment, which allows words to be changed, left out or added.
#include <cstddef>
#include <cstdint>
#include <functional>
#include <vector>

#include "tx/corpus.hpp"

namespace tx {

struct Passage {
    std::uint32_t first, second;              // documents
    double score;
    std::uint32_t matched;                    // words the same in both
    std::uint64_t from1, to1, from2, to2;     // tokens of t, from and to inclusive
};
struct ReuseOptions {
    std::size_t ngram = 5, minimum = 8, passages = 20;
    std::size_t common = 100;  // runs of words in more documents than this do not make a pair
    double match = 2, mismatch = -1, gap = -1;
    std::size_t threads = 1;   // does not change the result
};
// use: the documents that take part. Passages of at least minimum matched words, pair by pair, best first within a
// pair; a word belongs to at most one passage of a pair. Pairs are taken by their first document, so that only the
// candidates of the documents at hand are in memory. progress: the share of the candidates done and the passages so
// far, called from the calling thread, as cancel() is. false when cancel() said so.
bool reuse(const Tokens& t, const std::vector<char>& use, const ReuseOptions& options,
           const std::function<bool()>& cancel, std::vector<Passage>& out,
           const std::function<void(double, std::size_t)>& progress = {});

struct Occurrence {
    std::uint32_t passage, documents;  // number of the passage (from 1, the most widespread first) and in how many it is
    std::uint32_t document;
    std::uint64_t from, to;            // tokens of t, from and to inclusive
};
// Passages found in at least documents_at_least documents, without comparing pairs: the runs of ngram words found
// that often are chained where one mostly follows the other, and each document's longest stretch of a chain with at
// least minimum words is one occurrence. false when cancel() said so.
bool frequent_passages(const Tokens& t, const std::vector<char>& use, const ReuseOptions& options,
                       std::size_t documents_at_least, const std::function<bool()>& cancel, std::vector<Occurrence>& out);

}  // namespace tx
