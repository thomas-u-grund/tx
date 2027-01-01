#pragma once
// Placing documents on one dimension from their words.
// Wordfish (Slapin and Proksch 2008): count_dw ~ Poisson(exp(alpha_d + psi_w + beta_w theta_d)), with theta of mean 0
// and standard deviation 1 and normal priors on beta (precision 3) and theta (precision 1). Wordscores (Laver, Benoit
// and Garry 2003): words take the scores of the reference documents that use them.
#include <cstddef>
#include <functional>
#include <vector>

#include "tx/topicmodel.hpp"

namespace tx::scale {

using Corpus = tx::stm::Corpus;
using Cancel = std::function<bool()>;
struct Stopped {};

struct Wordfish {
    std::vector<double> theta, se, alpha;  // one per document
    std::vector<double> beta, psi;         // one per word
    std::size_t iterations = 0;
    bool converged = false;
    double loglik = 0;  // without the priors
};
// theta[low] < theta[high] fixes the direction.
Wordfish wordfish(const Corpus& c, std::size_t low, std::size_t high, std::size_t max_iterations, double tolerance,
                  unsigned threads, const Cancel& cancel);

struct Wordscores {
    std::vector<double> word;                 // one per word; NaN if no reference document uses it
    std::vector<double> score, se, rescaled;  // one per document; NaN without a scored word
    std::size_t references = 0;
};
// reference[d] is the known score of document d, or NaN.
Wordscores wordscores(const Corpus& c, const std::vector<double>& reference, double smooth);

// Class affinity (Perry and Benoit 2017): every document mixes the word shares of two reference groups, and theta is
// the share of the second, by maximum likelihood with 0.5 added to both shares (a Jeffreys prior). The word shares come
// from the pooled counts of the reference documents, with 0.5 added per word; words no reference uses are left out.
struct Affinity {
    std::vector<double> first, second;  // share of each word; NaN if no reference document uses it
    std::vector<double> theta, se;      // one per document; NaN without such a word
    std::size_t references = 0;
};
// group[d]: 0 or 1 for a reference document, -1 otherwise.
Affinity affinity(const Corpus& c, const std::vector<int>& group);

}  // namespace tx::scale
