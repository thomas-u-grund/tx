// The word-count topic models on a corpus with two clear topics.
#include <cmath>
#include <cstdio>

#include "tx/topicmodel.hpp"

static int failures = 0;
#define CHECK(x) \
    if (!(x)) std::printf("line %d: %s\n", __LINE__, #x), ++failures

int main() {
    // words 0-4 belong to one topic, 5-9 to the other; the covariate marks which
    tx::stm::Corpus c;
    c.terms = 10;
    std::vector<double> x;
    for (std::uint32_t d = 0; d < 200; ++d) {
        const std::uint32_t side = d % 2;
        for (std::uint32_t w = 0; w < 5; ++w)
            if ((d / 2 + w) % 5) c.term.push_back(side * 5 + w), c.count.push_back(1 + (d + w) % 3);
        c.first.push_back(c.term.size());
        x.push_back(side);
    }
    tx::stm::Options o;
    o.k = 2;
    o.threads = 1;
    for (int lda = 0; lda < 2; ++lda) {
        o.lda = lda;
        const auto one = tx::stm::fit(c, lda ? std::vector<double>() : x, lda ? 0 : 1, o, nullptr);
        o.threads = 7;
        const auto many = tx::stm::fit(c, lda ? std::vector<double>() : x, lda ? 0 : 1, o, nullptr);
        o.threads = 1;
        CHECK(one.converged);
        CHECK(one.theta == many.theta && one.beta == many.beta && one.iterations == many.iterations);
        for (std::size_t d = 0; d < 200; ++d) {
            CHECK(std::fabs(one.theta[d * 2] + one.theta[d * 2 + 1] - 1) < 1e-9);
            CHECK(std::fabs(one.theta[d * 2] - one.theta[(d % 2) * 2]) < .2);
        }
        CHECK(std::fabs(one.theta[0] - one.theta[2]) > .6);
        const auto words = tx::stm::describe(c, one, 5);
        CHECK(words.prob.size() == 2 && words.prob[0].size() == 5);
        CHECK((words.prob[0][0] < 5) != (words.prob[1][0] < 5));
        if (!lda) {
            std::vector<std::size_t> docs(200);
            std::vector<double> design;
            for (std::size_t d = 0; d < 200; ++d) docs[d] = d, design.push_back(x[d]), design.push_back(1);
            const auto e = tx::stm::effects(one, docs, design, 2, {0, 1}, 10, 1, nullptr);
            CHECK(std::fabs(e.b[0] + e.b[2]) < 1e-9);  // two proportions sum to one
            CHECK(std::fabs(e.b[0]) > .6 && e.v[0] > 0);
        }
    }
    tx::stm::Corpus left = c;
    const auto held = tx::stm::hold_out(left, 1);
    CHECK(!held.doc.empty() && left.term.size() + held.words.term.size() == c.term.size());

    if (failures) return 1;
    std::printf("topicmodel: passed\n");
    return 0;
}
