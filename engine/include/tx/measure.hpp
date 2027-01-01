#pragma once
#include <cstdint>
#include <string>
#include <utility>
#include <vector>

#include "tx/corpus.hpp"

namespace tx {

// ---- dictionaries --------------------------------------------------------------------------------------
struct DictEntry {
    std::uint32_t category;
    std::string term;  // one word or several separated by spaces, * and ? allowed
    double weight;
};

struct Dictionary {
    std::vector<std::string> categories;  // in order of first appearance
    std::vector<DictEntry> entries;
};

// Lines of category, term and optionally weight, separated by tabs or commas. A first line "category,term" is a
// header. Throws std::runtime_error with the line number.
Dictionary read_dictionary(const std::string& path);

// Categories written parent/child form a tree: every entry also counts for each category above it, and names are
// joined by "_". levels: how many steps down to keep (0: all).
Dictionary nest(const Dictionary& dictionary, std::size_t levels);

struct Expansion {
    std::uint32_t category, type;
    double npmi;
    std::uint64_t pairs, count;  // times seen near a seed of the category; times in the text
};

// Words that keep company with the seed words of a category: normalised pointwise mutual information of a word
// and the category's seeds over all pairs of words at most window positions apart in the same document. Each word
// goes to its best category; the top words of each are returned, best first, seed words left out.
std::vector<Expansion> expand_dictionary(const Tokens& t, const Dictionary& seeds, std::size_t window,
                                         std::uint64_t mincount, std::uint64_t minpairs, std::size_t top);

// The terms of a word matrix that the one-word entries of each category match (stemmed if the matrix is).
std::vector<std::vector<std::uint32_t>> match_terms(const Dtm& m, const Dictionary& dictionary);

// Weighted number of matches of each category in each document: result[d * categories + c]. tokens[d] is the
// number of tokens of the document. A token counts once per category; of overlapping entries the longest wins.
std::vector<double> lookup(const Tokens& t, const Dictionary& dictionary, std::vector<double>& tokens);

// ---- similarity ----------------------------------------------------------------------------------------
enum class Weight { count, prop, binary, logcount, augmented, tfidf, bm25 };
// The last four are distances: smaller means closer.
enum class Measure { cosine, jaccard, dice, correlation, euclidean, manhattan, hellinger, jensenshannon };
bool is_distance(Measure measure);

// Similarity of every document to document `to`; missing (NaN) if either has no terms.
std::vector<double> similarity_to(const Dtm& m, std::size_t to, Weight weight, Measure measure);

struct Neighbour {
    std::size_t doc, other;
    double similarity;
    std::uint32_t rank;
};

// The top most similar other documents of each document, with at least `minimum` similarity.
std::vector<Neighbour> neighbours(const Dtm& m, Weight weight, Measure measure, std::size_t top, double minimum,
                                  unsigned threads);

// The same for embeddings (cosine).
std::vector<double> similarity_to(const Embeddings& e, std::size_t to);
std::vector<Neighbour> neighbours(const Embeddings& e, std::size_t top, double minimum, unsigned threads);

// ---- word mover's distance -----------------------------------------------------------------------------
// Kusner et al. (2015). Each document is its words' shares; moving share from one word to another costs the Euclidean
// distance of their vectors. a and b are word counts, cost[i * b.size() + j] the distance from word i of a to word j
// of b. The exact distance is the cheapest way to turn a into b; the relaxed one is its larger lower bound, every word
// going wholly to its nearest counterpart. Both sides need at least one word.
double word_movers(const std::vector<double>& cost, const std::vector<std::uint32_t>& a,
                   const std::vector<std::uint32_t>& b, bool relaxed);

// ---- near duplicates -----------------------------------------------------------------------------------
// Groups documents whose sets of runs of `shingle` words have a Jaccard similarity of at least threshold
// (directly or through others). Returns the group of each document, numbered from 1 in order of first
// member, or 0 for documents with no near duplicate or no words.
std::vector<std::uint32_t> duplicate_groups(const Tokens& t, int shingle, double threshold);

}  // namespace tx
