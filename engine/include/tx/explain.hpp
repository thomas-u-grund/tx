// Which words of a document drive a classifier's probability: leave-one-out occlusion, a LIME-style local linear
// model and sampled Shapley values. The classifier is any function of the set of words kept.
#pragma once
#include <cstddef>
#include <cstdint>
#include <functional>
#include <vector>

namespace tx {

// keep[i] != 0: word i is in the text.
using Mask = std::vector<char>;
// The probability of the class explained, for each of the texts described by the masks.
using MaskScore = std::function<std::vector<double>(const std::vector<Mask>&)>;

struct Attribution {
    std::vector<double> weight;  // one per word
    double full = 0;             // probability with every word
    double none = 0;             // probability with no word (Shapley values only, else NaN)
    double r2 = 0;               // weighted R-squared of the linear model (LIME only, else NaN)
    std::size_t evaluations = 0;
};

// The masks are handed to the score function at most chunk at a time, so memory stays bounded.
// weight[i] = p(all words) - p(all words but i).
Attribution occlusion(std::size_t words, const MaskScore& score, std::size_t chunk = 128);

// LIME (Ribeiro, Singh and Guestrin 2016) as its text explainer does it: texts with a uniformly drawn number of words
// removed, weighted by sqrt(exp(-d^2 / width^2)), d = 100 * cosine distance from the full text; ridge regression of
// the probability on the presence of every word, penalty 1.
Attribution lime(std::size_t words, std::size_t samples, std::uint64_t seed, const MaskScore& score,
                 std::size_t chunk = 128, double width = 25, double ridge = 1);

// Shapley values estimated from random orders of the words (Castro, Gomez and Tejada 2009; Strumbelj and Kononenko
// 2014), taken in pairs, each order and its reverse. The weights add up to p(all words) - p(no words).
Attribution shapley(std::size_t words, std::size_t permutations, std::uint64_t seed, const MaskScore& score,
                    std::size_t chunk = 128);

}  // namespace tx
