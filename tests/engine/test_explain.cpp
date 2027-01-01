// Word attributions on classifiers whose answer is known, and the splits and measures used in fine-tuning.
#include <algorithm>
#include <cmath>
#include <cstdio>
#include <vector>

#include "tx/explain.hpp"
#include "tx/learn.hpp"

static int failed = 0;
static void expect(bool ok, const char* what) {
    if (!ok) {
        std::printf("FAIL: %s\n", what);
        ++failed;
    }
}
static bool close(double a, double b, double tolerance = 1e-9) { return std::fabs(a - b) <= tolerance; }

int main() {
    std::size_t largest = 0;
    // each word adds its own amount: every method should find it
    const std::vector<double> part = {.5, 0, .2, -.1, 0, 0};
    const tx::MaskScore additive = [&](const std::vector<tx::Mask>& masks) {
        largest = std::max(largest, masks.size());
        std::vector<double> p;
        for (const auto& m : masks) {
            double v = .2;
            for (std::size_t i = 0; i < m.size(); ++i) v += m[i] ? part[i] : 0;
            p.push_back(v);
        }
        return p;
    };
    const auto o = tx::occlusion(6, additive, 4);
    const auto s = tx::shapley(6, 10, 1, additive, 4);
    const auto l = tx::lime(6, 3000, 1, additive, 4);
    expect(largest <= 4, "no more texts at once than asked");
    for (std::size_t i = 0; i < part.size(); ++i) {
        expect(close(o.weight[i], part[i]), "occlusion, additive");
        expect(close(s.weight[i], part[i]), "Shapley, additive");
        expect(close(l.weight[i], part[i], .01), "LIME, additive");
    }
    expect(close(o.full, .8) && close(s.none, .2) && l.r2 > .99, "full, empty and fit");
    expect(o.evaluations == 7 && l.evaluations == 3000 && s.evaluations == 2 + 10 * 5, "texts scored");
    const auto again = tx::lime(6, 200, 7, additive), same = tx::lime(6, 200, 7, additive);
    expect(again.weight == same.weight, "the same seed gives the same answer");

    // both of two words are needed: Shapley halves the credit, occlusion gives all of it to each
    const tx::MaskScore both = [](const std::vector<tx::Mask>& masks) {
        std::vector<double> p;
        for (const auto& m : masks) p.push_back(m[0] && m[1] ? 1 : 0);
        return p;
    };
    const auto s2 = tx::shapley(3, 20, 3, both);
    expect(close(s2.weight[0] + s2.weight[1] + s2.weight[2], 1) && close(s2.weight[2], 0), "Shapley adds up");
    expect(close(s2.weight[0], .5, .2) && close(s2.weight[1], .5, .2), "Shapley, two words needed together");
    const auto two = tx::shapley(2, 2, 3, both);
    expect(close(two.weight[0], .5) && close(two.weight[1], .5), "Shapley, an order and its reverse");
    const auto o2 = tx::occlusion(3, both);
    expect(o2.weight[0] == 1 && o2.weight[1] == 1 && o2.weight[2] == 0, "occlusion, two words needed together");

    const tx::MaskScore flat = [](const std::vector<tx::Mask>& masks) { return std::vector<double>(masks.size(), .5); };
    expect(tx::occlusion(0, flat).weight.empty() && tx::lime(0, 10, 1, flat).weight.empty() &&
               tx::shapley(0, 4, 1, flat).weight.empty(),
           "no words");

    // held out: the share within each class; whole groups stay together
    std::vector<int> label;
    std::vector<long long> group;
    for (int i = 0; i < 100; ++i) label.push_back(i < 80 ? 0 : 1), group.push_back(i / 5);
    const auto h = tx::hold_out(label, {}, 2, .2, 5);
    int zero = 0, one = 0;
    for (int i = 0; i < 100; ++i) (i < 80 ? zero : one) += h[static_cast<std::size_t>(i)];
    expect(zero == 16 && one == 4, "stratified");
    expect(h == tx::hold_out(label, {}, 2, .2, 5) && h != tx::hold_out(label, {}, 2, .2, 6), "seeded");
    const auto g = tx::hold_out(label, group, 2, .2, 5);
    int held = 0;
    bool whole = true;
    for (std::size_t i = 0; i < 100; ++i) held += g[i], whole = whole && g[i] == g[i / 5 * 5];
    expect(held == 20 && whole, "groups");
    const auto w = tx::class_weights(label, 2, true);
    expect(close(w[0], .625) && close(w[1], 2.5), "balanced weights");
    expect(close(tx::macro_f1({0, 0, 1, 1}, {0, 1, 1, 1}, 2), (2.0 / 3 + .8) / 2), "macro F1");

    if (!failed) std::printf("all explain tests passed\n");
    return failed ? 1 : 0;
}
