// Word vectors, decompositions, summaries, the taggers' helpers and every topic model on small data, for the
// sanitizers as much as for the results.
#include <cmath>
#include <cstdio>
#include <string>
#include <vector>

#include "tx/decompose.hpp"
#include "tx/language.hpp"
#include "tx/tagger.hpp"
#include "tx/topicmodel.hpp"
#include "tx/topictree.hpp"
#include "tx/wordvec.hpp"

static int failed = 0;
static void expect(bool ok, const char* what) {
    if (!ok) {
        std::printf("FAIL: %s\n", what);
        ++failed;
    }
}

int main() {
    const auto never = []() { return false; };
    // 60 documents of two subjects: words 0-4 and 5-9, word 10 in all
    tx::stm::Corpus c;
    c.terms = 11;
    std::vector<double> y;
    std::vector<std::uint32_t> group;
    for (std::size_t d = 0; d < 60; ++d) {
        const std::uint32_t base = d % 2 ? 0 : 5;
        for (std::uint32_t w = 0; w < 3; ++w) c.term.push_back(base + (d / 2 + w) % 5), c.count.push_back(2);
        c.term.push_back(10), c.count.push_back(1);
        c.first.push_back(c.term.size());
        y.push_back(d % 2);
        group.push_back(d / 2 % 2);
    }
    auto apart = [](const std::vector<double>& theta, std::size_t k) { return std::fabs(theta[0] - theta[k]) > .5; };

    tx::stm::Options options;
    options.k = 2;
    const tx::stm::Model stm = tx::stm::fit(c, {}, 0, options, never);
    expect(apart(stm.theta, 2), "stm separates the two subjects");
    options.group = group;
    const tx::stm::Model content = tx::stm::fit(c, {}, 0, options, never);
    expect(content.content.size() == 2 * 2 * 11 && apart(content.theta, 2), "stm with a content covariate");

    const std::vector<double> prior(1, 0.0);
    const std::vector<double> fresh = tx::stm::infer(c, stm, prior, 2, never);
    expect(fresh.size() == 120 && apart(fresh, 2), "new documents under the structural model");
    tx::stm::Model lda = stm;
    lda.alpha = .1;
    expect(apart(tx::stm::infer(c, lda, {}, 2, never), 2), "new documents under lda");

    tx::stm::GibbsOptions g;
    g.k = 2;
    g.iterations = 200;
    g.burnin = 50;
    const tx::stm::Gibbs sampled = tx::stm::gibbs(c, {}, g, never);
    expect(apart(sampled.model.theta, 2), "gibbs separates the two subjects");
    const tx::stm::Gibbs supervised = tx::stm::gibbs(c, y, g, never);
    expect(supervised.fitted.size() == 60 && std::fabs(supervised.fitted[1] - supervised.fitted[0]) > .7, "supervised topics");

    tx::stm::RelationalOptions ro;
    ro.k = 2;
    ro.iterations = 200;
    std::vector<std::pair<std::uint32_t, std::uint32_t>> links;
    for (std::uint32_t d = 0; d + 2 < 60; ++d) links.push_back({d, d + 2});
    const tx::stm::Relational r = tx::stm::relational(c, links, ro, never);
    expect(apart(r.model.theta, 2) && r.weight[0] > 0 && r.weight[1] > 0, "relational model");

    tx::stm::TreeOptions to;
    to.depth = 3;
    to.iterations = 100;
    const tx::stm::Tree tree = tx::stm::tree(c, to, 5, never);
    expect(tree.nodes.size() >= 3 && tree.nodes[0].parent == -1 && tree.nodes[0].documents == 60 && tree.path.size() == 180,
           "topic tree");
    for (std::size_t i = 1; i < tree.nodes.size(); ++i)
        expect(tree.nodes[i].parent >= 0 && static_cast<std::size_t>(tree.nodes[i].parent) < i, "parents come first");

    // a 4 x 3 matrix with singular values known from its construction: diag 3, 2 and an empty row
    tx::Svd svd;
    expect(tx::leading_svd(4, 3, {0, 1, 2, 2, 2}, {0, 1}, {3, 2}, 2, never, svd), "svd runs");
    expect(svd.k == 2 && std::fabs(svd.d[0] - 3) < 1e-8 && std::fabs(svd.d[1] - 2) < 1e-8, "singular values");

    const std::vector<std::string> texts = {"The cat sat. The cat ran. Rain fell.", "", "One."};
    const auto sentences = tx::lexrank(texts, .1, .85, never);
    expect(sentences.size() == 4 && sentences[2].rank == 3 && sentences[3].document == 2, "lexrank");

    tx::Tokens t;
    t.types = {"a", "b", "c"};
    t.first = {0};
    for (std::size_t d = 0; d < 20; ++d) {
        for (std::uint32_t w : {0u, 1u, 0u, 2u}) t.type.push_back(w);
        t.first.push_back(t.type.size());
        t.docs.ids.push_back(std::to_string(d));
    }
    tx::GloveOptions go;
    go.dim = 4;
    tx::WordVectors v;
    expect(tx::glove(t, go, never, v) && v.word.size() == 3 && v.value.size() == 12, "glove");

    if (failed) std::printf("%d failed\n", failed);
    return failed != 0;
}
