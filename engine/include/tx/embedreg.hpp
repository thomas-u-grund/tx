#pragma once
// Embedding regression (Rodriguez, Spirling and Stewart 2023). Every occurrence of a word gets a vector: the mean
// vector of the words around it, taken through a linear map (a la carte, Khodak and others 2018). Those vectors are
// regressed on what is known about the documents.
#include <cstddef>
#include <cstdint>
#include <functional>
#include <vector>

#include "tx/corpus.hpp"

namespace tx {

struct Contexts {
    std::size_t dim = 0;
    std::vector<std::size_t> document;  // of each occurrence
    std::vector<double> value;          // occurrences x dim
};

// The map of the last call, which depends only on the tokens, the vectors, window and min_count.
struct MapCache {
    bool filled = false;
    std::uint64_t key = 0;
    std::size_t words = 0;
    std::vector<double> map;  // empty: too few words for one
};

// vectors: types x dim by row, has: whether the type has one. Occurrences of the target types in the documents for
// which use is true; the context is the window words on either side. With transform the map is estimated from all
// words of the tokens that occur at least min_count times, weighted by the logarithm of their counts; map_words says
// how many those were, 0 if they were too few and no map was applied. Empty when cancel() said so.
Contexts contexts(const Tokens& t, const std::vector<double>& vectors, const std::vector<char>& has, std::size_t dim,
                  const std::vector<char>& target, const std::vector<char>& use, std::size_t window, bool transform,
                  std::size_t min_count, std::size_t& map_words, const std::function<bool()>& cancel,
                  MapCache* cache = nullptr);

struct Regression {
    std::vector<double> coefficient;                 // p x dim
    std::vector<double> norm, error, pvalue;         // per column of x: squared norm less its sampling variance
    std::size_t groups = 0;                          // of the jackknife
    std::size_t clusters = 0;
};
// y: n x dim, x: n x p, both by row; the first column of x is the constant. cluster: of each row, numbered from 0;
// rows of one cluster are permuted and left out together. Standard errors by leaving out each cluster (or each of 1000
// random groups of clusters) in turn; p-values from permutations of x over the clusters, which needs x to be the same
// within a cluster. Throws std::runtime_error when it is not, when there are fewer than 2 clusters or when the columns
// of x are collinear. Empty coefficient when cancel() said so.
Regression embedding_regression(const std::vector<double>& y, std::size_t dim, const std::vector<double>& x,
                                std::size_t p, const std::vector<std::size_t>& cluster, std::size_t permutations,
                                std::uint64_t seed, const std::function<bool()>& cancel);

}  // namespace tx
