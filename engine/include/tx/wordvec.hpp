// Word vectors from the words that appear together, as in the tidytext/widyr/irlba workflow of Bail's tutorial:
// every run of window consecutive words of a document counts each pair of different words in it once, and each word
// with itself once; a pair seen more than min_count times gets log10(p(a,b) / p(a) / p(b)); the vectors are the
// leading left singular vectors of that (symmetric) matrix.
#pragma once
#include <cstdint>
#include <functional>
#include <vector>

#include "tx/corpus.hpp"

namespace tx {

// The leading k eigenpairs, by absolute value, of a symmetric matrix in compressed rows (Lanczos with full
// reorthogonalisation). vectors: n x k, by row. Returns false when cancel() said so.
struct Sparse {
    std::size_t n = 0;
    std::vector<std::uint64_t> first;  // n + 1
    std::vector<std::uint32_t> column;
    std::vector<double> value;
};
struct Eigen {
    std::size_t k = 0;
    std::vector<double> values, vectors;
};
bool leading_eigen(const Sparse& a, std::size_t k, const std::function<bool()>& cancel, Eigen& out);

struct WordVectors {
    std::vector<std::uint32_t> word;   // index into Tokens::types, the most frequent word first
    std::vector<std::uint64_t> count;  // occurrences
    std::size_t dim = 0, pairs = 0;    // pairs: cells of the matrix
    std::vector<double> value;         // words x dim
};
struct WordOptions {
    std::size_t window = 8, min_count = 20, dim = 100;
};
bool word_vectors(const Tokens& t, const WordOptions& options, const std::function<bool()>& cancel, WordVectors& out);

// GloVe (Pennington, Socher and Manning 2014): words that occur at least min_count times; two words within window of
// each other add 1 over their distance; vectors w and w~ are fitted to the logarithms of those sums by AdaGrad, and
// their sum is returned.
struct GloveOptions {
    std::size_t window = 8, min_count = 5, dim = 50, iterations = 25;
    double x_max = 100, alpha = 0.75, rate = 0.05;
    std::uint64_t seed = 1;
};
bool glove(const Tokens& t, const GloveOptions& options, const std::function<bool()>& cancel, WordVectors& out);

// word2vec (Mikolov et al. 2013) with negative sampling, and paragraph vectors (Le and Mikolov 2014). cbow: the words
// around a word predict it; skipgram: the word predicts them; dm: as cbow with a vector of the document among the
// words around; dbow: the vector of the document predicts its words, trained along with skip-gram. A document is one
// sentence. One thread and a seeded generator, so the same call gives the same vectors.
struct NetOptions {
    bool skipgram = false, documents = false;  // documents: dm (skipgram false) or dbow (skipgram true)
    std::size_t window = 5, min_count = 5, dim = 100, iterations = 5, negative = 5;
    double rate = 0.05, sample = 0.001;
    std::uint64_t seed = 1;
};
bool word2vec(const Tokens& t, const NetOptions& options, const std::function<bool()>& cancel, WordVectors& out,
              std::vector<double>& documents);

}  // namespace tx
