#pragma once
// A dependency parser learnt from a treebank: which word each word depends on, and how. Transition based (arc-eager,
// Nivre 2003, with the root at the end of the sentence, Ballesteros and Nivre 2013), an averaged perceptron trained with
// a dynamic oracle (Goldberg and Nivre 2012), features after Zhang and Nivre (2011). It reads words and their tags.
#include <cstddef>
#include <cstdint>
#include <functional>
#include <string>
#include <unordered_map>
#include <vector>

namespace tx::parser {

struct Sentence {
    std::vector<std::string> words, tags, labels;
    std::vector<int> heads;  // index of the head in this sentence, -1 for the root
};

struct Parser {
    std::vector<std::string> labels;  // the first one is "root"
    std::unordered_map<std::uint64_t, std::vector<std::pair<std::uint32_t, float>>> weights;  // by hashed feature
};

struct Stopped {};

struct Arcs {
    std::vector<int> heads;  // -1 for the root; every sentence has exactly one
    std::vector<std::uint32_t> labels;
};

Parser train(const std::vector<Sentence>& data, std::size_t iterations, std::uint64_t seed,
             const std::function<bool()>& stop);
Arcs parse(const Parser& p, const std::vector<std::string>& words, const std::vector<std::string>& tags);

void save(const Parser& p, const std::string& path);
Parser load(const std::string& path);

}  // namespace tx::parser
