#pragma once
// Two topic models fitted by collapsed Gibbs sampling: with links between documents, and with topics in a tree.
#include <cstddef>
#include <cstdint>
#include <utility>
#include <vector>

#include "tx/topicmodel.hpp"

namespace tx {
namespace stm {

// The relational topic model (Chang and Blei 2009) with the exponential link function: two documents are linked with
// probability exp(weight . (share of d * share of e) + intercept). Only links are observed; negatives() pseudo
// pairs of unrelated documents hold the estimates down, as in the paper.
struct RelationalOptions {
    std::size_t k = 10, iterations = 1000, interval = 10;
    double alpha = 0, eta = 0.01;  // alpha 0: 0.1
    double negatives = 0;          // 0: as many as there are links
    std::uint64_t seed = 1;
};
struct Relational {
    Model model;
    std::vector<double> weight;  // by topic
    double intercept = 0;
};
Relational relational(const Corpus& c, const std::vector<std::pair<std::uint32_t, std::uint32_t>>& links,
                      const RelationalOptions& options, const Cancel& cancel);

// Hierarchical LDA (Blei, Griffiths, Jordan and Tenenbaum 2010): each document follows a path from the root of a tree
// of topics, chosen by the nested Chinese restaurant process, and each of its words comes from a topic on the path.
struct TreeOptions {
    std::size_t depth = 3, iterations = 500;
    double alpha = 10, gamma = 1, eta = 0.1;  // levels within a document, new branches, words of a topic
    std::uint64_t seed = 1;
};
struct Node {
    std::int64_t parent;  // index into nodes, -1 for the root
    std::size_t level, documents;
    std::vector<std::pair<std::uint32_t, double>> words;  // most probable first
};
struct Tree {
    std::vector<Node> nodes;          // the root first, parents before children
    std::vector<std::size_t> path;    // docs x depth, indices into nodes
    std::vector<double> share;        // docs x depth: of its words at each level
};
Tree tree(const Corpus& c, const TreeOptions& options, std::size_t top, const Cancel& cancel);

}  // namespace stm
}  // namespace tx
