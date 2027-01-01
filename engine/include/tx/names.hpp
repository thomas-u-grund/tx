#pragma once
// A recogniser of names (people, places, organisations) learnt from hand-labelled sentences: a linear chain over BIO
// tags, trained as an averaged structured perceptron (Collins 2002) and read off with the Viterbi algorithm. Besides
// the words and their part-of-speech tags it looks words up in lists of known names.
#include <cstddef>
#include <cstdint>
#include <functional>
#include <string>
#include <unordered_map>
#include <unordered_set>
#include <vector>

namespace tx::names {

struct Sentence {
    std::vector<std::string> words, pos, tags;  // tags: O, B-kind, I-kind
};

// A list of names of one kind, each entry the words of a name joined by single blanks.
struct List {
    std::string kind;
    std::unordered_set<std::string> entries;
};

struct Recogniser {
    std::vector<std::string> tags;  // the first one is "O"
    std::vector<List> lists;
    std::vector<float> between;     // tags x tags: the worth of one tag after another
    std::unordered_map<std::uint64_t, std::vector<float>> weights;  // by hashed feature, one value per tag
};

struct Stopped {};

Recogniser train(const std::vector<Sentence>& data, std::vector<List> lists, std::size_t iterations, std::uint64_t seed,
                 const std::function<bool()>& stop);
std::vector<std::uint32_t> recognise(const Recogniser& r, const std::vector<std::string>& words,
                                     const std::vector<std::string>& pos);

void save(const Recogniser& r, const std::string& path);
Recogniser load(const std::string& path);

}  // namespace tx::names
