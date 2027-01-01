#pragma once
// Two models of who is connected to whom, fitted by collapsed Gibbs sampling: the mixed-membership stochastic
// blockmodel, and Nubbi, which reads the relations between entities from the text about them.
#include <cstddef>
#include <cstdint>
#include <functional>
#include <utility>
#include <vector>

namespace tx {
namespace block {

// Airoldi, Blei, Fienberg and Xing (2008). Every node has shares over k blocks; for every pair of nodes each side
// takes one block for that pair, and the link is there with the probability of the two blocks.
struct Options {
    std::size_t k = 2, iterations = 500, starts = 5;
    double alpha = 0.1;           // prior of a node's shares
    double one = 1, zero = 1;     // Beta prior of a link probability
    bool directed = true;
    std::uint64_t seed = 1;
};

struct Model {
    std::vector<double> share;     // nodes by k
    std::vector<double> link;      // k by k: from block (row) to block (column)
    double loglik = 0;             // of the links and non-links, at the estimates
};

// links: pairs of node numbers below nodes, no node with itself. False if stopped.
bool blockmodel(std::size_t nodes, const std::vector<std::pair<std::uint32_t, std::uint32_t>>& links, const Options& o,
                const std::function<bool()>& stop, Model& out);

// Chang, Boyd-Graber and Blei (2009). A document about one entity draws its words from that entity's mix of k topics.
// A document about two draws each word from the first entity's mix, the second's, or a mix of j topics of the pair.
struct NubbiOptions {
    std::size_t k = 10, j = 10, iterations = 1000;
    double alpha = 0.1, eta = 0.01, xi = 1;  // prior of the mixes, of the topic words, and of where a word comes from
    std::uint64_t seed = 1;
};

constexpr std::uint32_t kNoEntity = UINT32_MAX;

struct NubbiDoc {
    std::uint32_t first = 0, second = kNoEntity, pair = 0;  // entities; pair number if second is set
};

struct Nubbi {
    std::vector<double> entity;        // entities by k
    std::vector<double> pair;          // pairs by j
    std::vector<double> source;        // pairs by 3: share of words from the first, the second, the pair itself
    std::vector<double> topic;         // k by terms: words of the entity topics
    std::vector<double> relation;      // j by terms: words of the relationship topics
};

// Document d has the terms term[first[d] .. first[d+1]) with their counts. False if stopped.
bool nubbi(const std::vector<std::uint64_t>& first, const std::vector<std::uint32_t>& term,
           const std::vector<double>& count, std::size_t terms, const std::vector<NubbiDoc>& docs,
           std::size_t entities, std::size_t pairs, const NubbiOptions& o, const std::function<bool()>& stop,
           Nubbi& out);

}  // namespace block
}  // namespace tx
