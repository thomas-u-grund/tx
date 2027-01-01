#pragma once
// Association rules between the words of documents (Agrawal and Srikant 1994): "documents with these words also have
// that one". Every frequent set of words is found, and each of its words in turn is the consequence of the others.
#include <cstddef>
#include <cstdint>
#include <functional>
#include <vector>

#include "tx/corpus.hpp"

namespace tx {

struct Rule {
    std::vector<std::uint32_t> from;  // word numbers
    std::uint32_t to = 0;
    double support = 0, confidence = 0, lift = 0;
    std::size_t count = 0;  // documents with all the words
};

struct TooManyRules {};

// support and confidence are shares; maxlen counts the words of a rule, both sides. Throws TooManyRules above limit
// frequent sets. stop() ends the search early, with Stopped thrown.
struct RulesStopped {};
std::vector<Rule> association_rules(const Dtm& m, double support, double confidence, std::size_t maxlen,
                                    std::size_t limit, const std::function<bool()>& stop);

}  // namespace tx
