#pragma once
// A tagger learnt from hand-tagged sentences: parts of speech, or entities as BIO tags. An averaged perceptron reads
// each sentence from left to right (Collins 2002; features after Honnibal 2013). No model is shipped.
#include <cstddef>
#include <cstdint>
#include <functional>
#include <string>
#include <unordered_map>
#include <vector>

namespace tx::tagger {

struct Sentence {
    std::vector<std::string> words, tags;
};

struct Tagger {
    std::vector<std::string> tags;
    std::unordered_map<std::string, std::uint32_t> certain;  // words that almost always have one tag
    std::unordered_map<std::uint64_t, std::vector<std::pair<std::uint32_t, float>>> weights;  // by hashed feature
};

struct Stopped {};

// Columns of a file with one word per line and a blank line between sentences (CoNLL); columns count from 1, fields are
// separated by tabs, else blanks. Comment lines (#) and, in CoNLL-U, ranges and empty words are passed over.
std::vector<Sentence> read_conll(const std::string& path, std::size_t word_column, std::size_t tag_column);

Tagger train(const std::vector<Sentence>& data, std::size_t iterations, std::uint64_t seed,
             const std::function<bool()>& stop);
std::vector<std::uint32_t> tag(const Tagger& t, const std::vector<std::string>& words);

void save(const Tagger& t, const std::string& path);
Tagger load(const std::string& path);

}  // namespace tx::tagger
