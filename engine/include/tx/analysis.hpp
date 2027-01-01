#pragma once
#include <cstdint>
#include <string>
#include <unordered_set>
#include <unordered_map>
#include <vector>

#include "tx/corpus.hpp"
#include "tx/text.hpp"

namespace tx {

struct Column {
    std::string name;
    bool is_text = false;
    std::vector<std::string> text;
    std::vector<double> number;
};

// A result table, to be copied into a Stata frame.
struct Table {
    std::vector<Column> columns;
    std::size_t rows = 0;
};

// Term frequencies. group[d] is the group of document d or -1 to leave it out; with no names there is one group.
// Columns: [group] term count docfreq rank. Rows are grouped, and sorted within each group.
Table frequencies(const Dtm& m, const std::vector<int>& group, const std::vector<std::string>& names,
                  bool by_docfreq);

struct Keyness {
    Table table;  // term stat p logratio n_target n_reference, sorted by stat, largest first
    std::size_t target = 0, reference = 0, left_out = 0;  // documents
};

// side[d]: 1 target, 0 reference, -1 left out. chi2, otherwise the likelihood ratio G2; both with Yates'
// correction when an expected count is below 5.
Keyness keyness(const Dtm& m, const std::vector<int>& side, bool chi2, std::uint64_t min_count);

// Pairs of adjacent words, within sentences, seen at least min_count times, the most strongly associated first.
// Columns: term count lambda z pmi g2 phi dpforward dpbackward. lambda is the log odds ratio of the second word following the first, with
// 0.5 added to the four cells, and z is lambda over its standard error (Blaheta and Johnson 2001, as quanteda).
// phi is the correlation of the two words' presence in their places; dpforward is the share of the first word's pairs
// that have the second minus the share of other pairs that have it, dpbackward the same the other way round.
Table collocations(const Tokens& t, std::uint64_t min_count);

// The correlation across documents of the counts of every term with those of the term given (columns term,
// correlation, count; strongest first). Throws std::invalid_argument if the term is not in m.
Table word_correlations(const Dtm& m, const std::string& term);

// Words of a search pattern against the types of a tokens object, lowercased and stemmed as the tokens were.
class Matcher {
public:
    explicit Matcher(const Tokens& t);
    std::vector<std::string> words(const std::string& pattern) const;  // split at spaces and prepared
    std::vector<std::uint32_t> types(const std::string& word) const;   // matching types, in order

private:
    const Tokens& t_;
    bool lower_, stem_, lemma_;
    std::string language_ = "english";  // of the stemmer
    std::unordered_map<std::string, std::uint32_t> index_;
};

struct Kwic {
    std::size_t doc, token;  // first token of the match, index into Tokens::type
    std::uint32_t length;    // number of tokens matched
};

// pattern: one or more words separated by spaces, each possibly with * and ?; or one regular expression.
std::vector<Kwic> find(const Tokens& t, const std::string& pattern, bool regex);

// Text to the left of, in, and to the right of a match, with white space collapsed and cut to max_bytes.
// pieces holds the split text of hit.doc: pass it empty for a new document and keep it for further matches there,
// since splitting a long text for every match takes hours.
void context(const Tokens& t, const Kwic& hit, const std::string& text, int window, std::size_t max_bytes,
             std::string& left, std::string& keyword, std::string& right,
             std::vector<Piece>& pieces);

// English; at least 1. From the CMU Pronouncing Dictionary, and by a spelling rule for words not in it.
// Hyphenated words are the sum of their parts unless the dictionary has the whole.
int syllables(const std::string& word);
int syllables_by_rule(const std::string& word);

struct Stats {
    double words = 0, sentences = 0, syllables = 0, types = 0, mattr = 0;  // mattr: missing if no words
    bool has_words = false;
    bool latin = true;                       // most letters are of the Latin script
    double letters = 0;                      // letters and digits in the words
    double long_words = 0;                   // more than 6 letters and digits
    double polysyllables = 0, monosyllables = 0;  // 3 or more syllables, 1 syllable
    double hapax = 0, squares = 0, entropy = 0;  // words seen once; sum of squared word counts; bits
    double mtld = 0, hdd = 0;
    double disyllables = 0, trisyllables = 0, six = 0;  // 2 or more syllables, exactly 3, at least 6 characters
    double msttr = 0;                                    // mean type-token ratio of consecutive segments
    double unfamiliar = 0, unfamiliar_types = 0;        // words not on the familiar list: all, different ones
};

// words: the lowercased words and numbers of one document in order. window: for the moving-average ratio.
// window is also the segment of the segmental ratio. familiar: words taken as known, if given.
Stats describe(const std::vector<std::string>& words, double sentences, int window,
               const std::unordered_set<std::string>* familiar = nullptr);

// The words, numbers and number of sentences that readability statistics are computed from.
void reading_words(const std::string& text, std::vector<std::string>& words, double& sentences);

}  // namespace tx
