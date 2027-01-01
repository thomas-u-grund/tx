#pragma once
// English lemmas by the rules of WordNet's morphy, without knowing the part of speech: of the base forms WordNet knows
// for a word, the one most often met in its sense-tagged texts.
#include <string>
#include <vector>

namespace tx {

enum class Pos { noun = 0, verb = 1, adj = 2, adv = 3 };

// The base forms of a lowercase word as this part of speech, as morphy finds them; empty if WordNet knows none.
std::vector<std::string> base_forms(const std::string& word, Pos pos);
// The lemma of a lowercase word; the word itself when there is nothing better.
std::string lemma(const std::string& word);
std::string lemma(const std::string& word, Pos pos);
// Whether WordNet lists the word or can derive it.
bool wordnet_listed(const std::string& word);  // as it stands
// WordNet's words, and how often each was met in its sense-tagged texts.
std::vector<std::string> wordnet_words();
unsigned wordnet_count(const std::string& word);

}  // namespace tx
