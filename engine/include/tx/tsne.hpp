#pragma once
// t-SNE (van der Maaten and Hinton 2008), exact: all pairs, in two dimensions.
#include <cstddef>
#include <cstdint>
#include <functional>
#include <vector>

namespace tx {

struct TsneOptions {
    double perplexity = 30;
    std::size_t iterations = 1000;
    std::uint64_t seed = 1;
    unsigned threads = 1;
};
struct TsneResult {
    std::vector<double> y;  // n x 2
    double divergence = 0;  // Kullback-Leibler, natural logarithm
};
// x: n rows of dim numbers; distances are Euclidean. cancel is asked now and then; true stops with an empty result.
TsneResult tsne(const std::vector<double>& x, std::size_t n, std::size_t dim, const TsneOptions& options,
                const std::function<bool()>& cancel);

}  // namespace tx
