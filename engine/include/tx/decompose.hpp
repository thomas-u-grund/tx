#pragma once
// Latent semantic analysis and correspondence analysis of a document-term matrix, and key sentences.
#include <cstddef>
#include <cstdint>
#include <functional>
#include <string>
#include <vector>

#include "tx/corpus.hpp"
#include "tx/wordvec.hpp"

namespace tx {

// The leading singular values and vectors of a sparse matrix, rows x cols, by Lanczos on the symmetric matrix that
// holds it and its transpose. u: rows x k, v: cols x k, by row. Returns false when cancel() said so.
struct Svd {
    std::size_t k = 0;
    std::vector<double> d, u, v;
};
bool leading_svd(std::size_t rows, std::size_t cols, const std::vector<std::uint64_t>& first,
                 const std::vector<std::uint32_t>& column, const std::vector<double>& value, std::size_t k,
                 const std::function<bool()>& cancel, Svd& out);

// Latent semantic scaling (Watanabe 2021): how close each word of the matrix lies to seed words for the two ends of a
// scale. Words are the right singular vectors of the counts, k of them; a word's score is the mean cosine with the
// high seeds minus that with the low ones. Each element of high and low is one seed pattern's matching words.
// Empty when cancel() said so.
std::vector<double> seed_polarity(const Dtm& m, const std::vector<std::vector<std::uint32_t>>& high,
                                  const std::vector<std::vector<std::uint32_t>>& low, std::size_t k,
                                  const std::function<bool()>& cancel);

struct Sentence {
    std::uint32_t document, number;  // number from 1 within the document
    std::uint32_t start, length;     // bytes of the text
    double score;                    // LexRank, summing to 1 within the document
    std::uint32_t rank;              // 1 is the most central of its document
};
// LexRank (Erkan and Radev 2004): sentences joined when their idf-modified cosine is above threshold, ranked by
// PageRank on that graph. idf is over all sentences of the texts.
std::vector<Sentence> lexrank(const std::vector<std::string>& texts, double threshold, double damping,
                              const std::function<bool()>& cancel);

}  // namespace tx
