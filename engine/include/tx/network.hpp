// TF-IDF weights as tidytext defines them, and text networks as in Bail's textnets: two documents (or two words) are
// tied by the sum, over what they share, of the products of their weights.
#pragma once
#include <cstdint>
#include <vector>

#include "tx/corpus.hpp"

namespace tx {

struct TfIdf {
    std::vector<double> tf, idf;  // by cell of the matrix, and by term
};
// tf: share of the document's counted words; idf: natural log of documents over documents with the term.
TfIdf tf_idf(const Dtm& m);

struct Tie {
    std::uint32_t from, to;  // documents, or terms with words
    double weight;
};
// Ties between documents: terms found in one document only are left out. With words, ties between terms; there, as
// textnets does it, the roles are swapped: tf is the share of a term's occurrences that fall in the document, and idf
// is the log of the number of terms over the number of terms in the document. Stops after limit ties and says so.
std::vector<Tie> ties(const Dtm& m, bool words, std::size_t limit, bool& over);

}  // namespace tx
