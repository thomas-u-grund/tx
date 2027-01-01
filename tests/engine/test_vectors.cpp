// TF-IDF, text network ties, the eigen solver and word vectors.
#include <cmath>
#include <cstdio>
#include <string>
#include <vector>

#include "tx/network.hpp"
#include "tx/wordvec.hpp"

static int failures = 0;
#define CHECK(x) \
    if (!(x)) std::printf("line %d: %s\n", __LINE__, #x), ++failures

int main() {
    tx::TokenOptions plain;
    const tx::Tokens t = tx::tokenize({"a b c a d", "x y", "a b"}, {{"1", "2", "3"}, {0, 0, 0}}, plain, 1);
    const tx::Dtm m = tx::make_dtm(t, {0, 1, 2}, tx::Trim());
    const tx::TfIdf w = tx::tf_idf(m);
    CHECK(std::fabs(w.tf[0] - 0.4) < 1e-12);                  // a: 2 of 5 words
    CHECK(std::fabs(w.idf[m.term[0]] - std::log(1.5)) < 1e-12);  // a is in 2 of 3 documents
    bool over = false;
    const auto ties = tx::ties(m, false, 100, over);
    CHECK(!over && ties.size() == 1 && ties[0].from == 0 && ties[0].to == 2);
    CHECK(std::fabs(ties[0].weight - (0.4 * 0.5 + 0.2 * 0.5) * std::pow(std::log(1.5), 2)) < 1e-12);
    tx::ties(m, true, 2, over);
    CHECK(over);

    // eigen: a matrix with known spectrum, larger than the first Lanczos space
    const std::size_t n = 500;
    tx::Sparse a;
    a.n = n;
    a.first.push_back(0);
    for (std::size_t i = 0; i < n; ++i) {  // path graph: eigenvalues 2 cos(pi j / (n + 1)), plus a diagonal ramp
        if (i) a.column.push_back(i - 1), a.value.push_back(1);
        a.column.push_back(i), a.value.push_back(i < 5 ? 100.0 - 10 * i : -0.01 * i);
        if (i + 1 < n) a.column.push_back(i + 1), a.value.push_back(1);
        a.first.push_back(a.column.size());
    }
    tx::Eigen e;
    CHECK(tx::leading_eigen(a, 8, nullptr, e));
    for (std::size_t c = 0; c < 8; ++c) {
        double worst = 0;
        for (std::size_t r = 0; r < n; ++r) {
            double s = 0;
            for (auto i = a.first[r]; i < a.first[r + 1]; ++i) s += a.value[i] * e.vectors[a.column[i] * 8 + c];
            worst = std::max(worst, std::fabs(s - e.values[c] * e.vectors[r * 8 + c]));
        }
        CHECK(worst < 1e-6);
        if (c) CHECK(std::fabs(e.values[c]) <= std::fabs(e.values[c - 1]) + 1e-9);
    }

    // word vectors: windows of 4 words; "a b c a d" has two, the two short documents count one empty pair each
    tx::WordOptions o;
    o.window = 4;
    o.min_count = 0;
    o.dim = 10;
    tx::WordVectors v;
    CHECK(tx::word_vectors(t, o, nullptr, v));
    CHECK(v.word.size() == 4 && v.dim == 4 && t.types[v.word[0]] == "a" && v.count[0] == 3);
    CHECK(v.pairs == 16);
    // with all dimensions, U U' is the identity
    for (std::size_t i = 0; i < 4; ++i)
        for (std::size_t j = 0; j < 4; ++j) {
            double s = 0;
            for (std::size_t c = 0; c < 4; ++c) s += v.value[i * 4 + c] * v.value[j * 4 + c];
            CHECK(std::fabs(s - (i == j)) < 1e-9);
        }

    if (failures) return 1;
    std::printf("vectors: passed\n");
    return 0;
}
