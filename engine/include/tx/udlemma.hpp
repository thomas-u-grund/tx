#pragma once
// Lemmas of languages other than English, learnt from a treebank: the forms it knows, and for the rest the change of
// beginning and ending that words with the same ending most often go through.
#include <string>
#include <unordered_map>
#include <vector>

namespace tx::udlemma {

struct Word {
    std::string form, upos, lemma;  // lowercased
};

struct Change {
    std::string front, back, start, end;  // take front and back off the word, put start and end on
};

struct Model {
    std::unordered_map<std::string, std::string> known;  // "upos<tab>form" -> lemma, where the rules would miss it
    std::unordered_map<std::string, Change> rules;       // "upos<tab>ending"
};

Model train(const std::vector<Word>& words);
// The lemma of a lowercase word; upos may be empty (not known).
std::string lemma(const Model& m, const std::string& word, const std::string& upos);
void save(const Model& m, const std::string& path);
Model load(const std::string& path);

// Where the model of a language is found, told by the program that uses the engine; used by tokenising and search.
void set_file(const std::string& language, const std::string& path);
// The lemma of a lowercase word of this language. Throws if its model has not been told.
std::string lemma_of(const std::string& language, const std::string& word, const std::string& upos = "");

}  // namespace tx::udlemma
