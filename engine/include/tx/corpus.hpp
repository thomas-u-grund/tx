#pragma once
#include <cstdint>
#include <memory>
#include <string>
#include <vector>

#include "tx/text.hpp"

namespace tx {

constexpr std::uint32_t kGap = 0xFFFFFFFFu;  // where a stop word stood: n-grams do not cross it

struct Docs {
    std::vector<std::string> ids;
    std::vector<std::uint64_t> hashes;  // of each document's text
};

// One vector per document, from a model. Vectors have unit length (or are zero).
struct Embeddings {
    std::string options;
    Docs docs;
    std::uint32_t dim = 0;
    std::vector<float> value;  // docs x dim, by document
};

struct Tokens {
    Docs docs;
    std::string options;                // how the text was split, as name=value words
    std::vector<std::string> types;     // in order of first appearance
    std::vector<std::uint64_t> first;   // tokens of document d are [first[d], first[d+1])
    std::vector<std::uint32_t> type;    // index into types, or kGap
    std::vector<std::uint32_t> start;   // byte position in the text
    std::vector<std::uint32_t> sentence;  // from 0 within each document
};

// Compressed sparse rows: documents by terms. Within a row, terms are in order of first appearance.
struct Dtm {
    Docs docs;
    std::string options;
    std::vector<std::string> terms;
    std::vector<std::uint64_t> first;
    std::vector<std::uint32_t> term, count;
};

struct Trim {
    std::uint64_t min_term = 1, min_doc = 1, max_terms = 0;  // 0: no limit
    double max_doc_share = 1.0;
};

std::uint64_t hash(const std::string& s);

// Feature hashing: every term goes to the column given by its hash, named h1 to h<buckets>. Only columns in use stay.
void hash_terms(Dtm& m, std::uint32_t buckets);

// Tokenises documents handed over in batches, so the texts need not all be in memory at once.
// With keep_tokens the result is Tokens, otherwise counts, which take much less room.
// The result depends neither on the number of threads nor on how the documents are batched.
class Builder {
public:
    Builder(TokenOptions options, unsigned threads, bool keep_tokens);
    ~Builder();
    Builder(const Builder&) = delete;
    Builder& operator=(const Builder&) = delete;
    void expect(std::uint64_t total_bytes);  // optional: size of all the text, to reserve room once
    void add(const std::vector<std::string>& texts, std::vector<std::string>& ids);  // takes the ids
    Tokens tokens();  // call one of these, once
    Dtm counts();     // untrimmed

private:
    struct State;
    std::unique_ptr<State> s_;
};

Tokens tokenize(const std::vector<std::string>& texts, Docs docs, const TokenOptions& options, unsigned threads);

// The documents of t listed in rows, in that order.
Dtm make_dtm(const Tokens& t, const std::vector<std::size_t>& rows, const Trim& trim);

// Removes terms in place.
void trim(Dtm& m, const Trim& limits);

}  // namespace tx
