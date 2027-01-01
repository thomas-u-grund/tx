// Topic finding on made-up vectors with a known grouping, and the pieces on cases worked out by hand.
#include <algorithm>
#include <cmath>
#include <cstdio>
#include <set>

#include "tx/topics.hpp"

namespace {
int failed = 0;
void expect(bool ok, const char* what) {
    if (!ok) {
        std::printf("FAIL: %s\n", what);
        failed = 1;
    }
}

// groups of unit vectors around separate directions, then some scattered ones
tx::topics::Points blobs(std::size_t groups, std::size_t each, std::size_t noise) {
    tx::topics::Points x;
    x.dim = 32;
    x.n = groups * each + noise;
    unsigned state = 12345;
    auto uniform = [&]() { return ((state = state * 1103515245u + 12345u) >> 8 & 0xFFFF) / 65536.0 - 0.5; };
    for (std::size_t i = 0; i < x.n; ++i) {
        std::vector<double> v(x.dim);
        double norm = 0;
        for (std::size_t d = 0; d < x.dim; ++d) {
            v[d] = i < groups * each ? 0.25 * uniform() + (d == i / each ? 1.0 : 0.0) : 2 * uniform();
            norm += v[d] * v[d];
        }
        for (double a : v) x.value.push_back(static_cast<float>(a / std::sqrt(norm)));
    }
    return x;
}
}  // namespace

int main() {
    using namespace tx::topics;
    expect(adjusted_rand({0, 0, 1, 1}, {5, 5, 2, 2}) == 1.0, "same grouping, other names");
    // by hand: pairs together in both 2, in each 3 and 3 of 10... cells (2,1),(1,0),(0,2): both=2, a=4, b=4, total=10
    expect(std::fabs(adjusted_rand({0, 0, 0, 1, 1}, {0, 0, 1, 1, 1}) - (2 - 1.6) / (4 - 1.6)) < 1e-12, "adjusted Rand");

    const Points x = blobs(3, 60, 0);
    std::vector<int> truth;
    for (std::size_t i = 0; i < x.n; ++i) truth.push_back(static_cast<int>(i / 60));
    Options o;
    o.threads = 4;
    for (std::size_t k : {std::size_t{0}, std::size_t{3}}) {
        o.k = k;
        const Result r = fit(x, o, 2, {});
        expect(r.size.size() == 3, "three groups");
        expect(adjusted_rand(r.topic, truth) == 1.0, "the groups are the right ones");
        expect(r.stability == 1.0, "stable");
        o.threads = 1;
        expect(fit(x, o, 0, {}).topic == r.topic, "same result with one thread");
        o.threads = 4;
    }
    o.k = 0;
    const Result noisy = fit(blobs(2, 80, 12), o, 0, {});
    expect(noisy.size.size() >= 2, "groups found among noise");
    expect(noisy.size.size() < 2 || (noisy.size[0] >= 70 && noisy.size[1] >= 70), "their size");
    // degenerate input must not crash
    for (std::size_t n : {0u, 1u, 2u, 5u, 25u}) {
        Points same;
        same.n = n;
        same.dim = 3;
        for (std::size_t i = 0; i < n; ++i) same.value.insert(same.value.end(), {1.0f, 0.0f, 0.0f});
        for (std::size_t k : {std::size_t{0}, std::size_t{4}}) {
            o.k = k;
            expect(fit(same, o, 1, {}).topic.size() == n, "identical points");
        }
    }
    bool stopped = false;
    try {
        o.k = 0;
        fit(x, o, 0, [] { return true; });
    } catch (const Stopped&) {
        stopped = true;
    }
    expect(stopped, "stops when asked");

    // approximate neighbours: nearly all of the exact ones, the same with any number of threads
    const Points many = blobs(20, 250, 0);
    const Neighbours exact = nearest_neighbours(many, 14, 4, {});
    const Neighbours close = approximate_neighbours(many, 14, 1, 4, {});
    std::size_t found = 0;
    for (std::size_t i = 0; i < many.n; ++i) {
        const std::set<std::uint32_t> truly(&exact.index[i * 14], &exact.index[i * 14] + 14);
        for (std::size_t r = 0; r < 14; ++r) found += truly.count(close.index[i * 14 + r]);
        expect(std::set<std::uint32_t>(&close.index[i * 14], &close.index[i * 14] + 14).size() == 14 &&
                   std::count(&close.index[i * 14], &close.index[i * 14] + 14, static_cast<std::uint32_t>(i)) == 0,
               "14 different neighbours, not itself");
    }
    expect(static_cast<double>(found) > 0.9 * static_cast<double>(many.n * 14), "approximate neighbours found");
    expect(approximate_neighbours(many, 14, 1, 1, {}).index == close.index, "approximate: threads do not matter");

    // class-based TF-IDF by hand: two documents, one per topic, three terms
    tx::Dtm m;
    m.terms = {"a", "b", "c"};
    m.first = {0, 2, 4};
    m.term = {0, 2, 1, 2};
    m.count = {3, 1, 2, 2};
    const auto words = keywords(m, {0, 1}, 2, 2);
    expect(words[0][0].term == "a" && std::fabs(words[0][0].score - 0.75 * std::log(1 + 4.0 / 3.0)) < 1e-12, "keywords");
    expect(words[1][0].term == "b" && words[1][1].term == "c", "keyword order");

    if (!failed) std::puts("PASS topics");
    return failed;
}
