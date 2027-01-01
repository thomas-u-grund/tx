#include "tx/learn.hpp"

#include <cmath>
#include <map>
#include <random>
#include <utility>

namespace tx {
namespace {

// Fisher-Yates, written out so that every compiler draws the same.
template <class T>
void shuffle(std::vector<T>& v, std::mt19937_64& rng) {
    for (std::size_t i = v.size(); i > 1; --i) std::swap(v[i - 1], v[static_cast<std::size_t>(rng() % i)]);
}

}  // namespace

std::vector<char> hold_out(const std::vector<int>& label, const std::vector<long long>& group, int classes, double share,
                           std::uint64_t seed) {
    const std::size_t n = label.size();
    std::vector<char> out(n, 0);
    if (!(share > 0)) return out;
    std::mt19937_64 rng(seed);
    if (group.empty()) {
        for (int k = 0; k < classes; ++k) {
            std::vector<std::size_t> rows;
            for (std::size_t i = 0; i < n; ++i)
                if (label[i] == k) rows.push_back(i);
            shuffle(rows, rng);
            std::size_t take = static_cast<std::size_t>(std::llround(share * static_cast<double>(rows.size())));
            if (take >= rows.size() && !rows.empty()) take = rows.size() - 1;
            for (std::size_t i = 0; i < take; ++i) out[rows[i]] = 1;
        }
        return out;
    }
    std::map<long long, std::vector<std::size_t>> members;
    for (std::size_t i = 0; i < n; ++i) members[group[i]].push_back(i);
    std::vector<long long> names;
    for (const auto& m : members) names.push_back(m.first);
    shuffle(names, rng);
    const double wanted = share * static_cast<double>(n);
    std::size_t taken = 0;
    for (std::size_t g = 0; g + 1 < names.size() && static_cast<double>(taken) < wanted - 1e-9; ++g) {
        for (std::size_t i : members[names[g]]) out[i] = 1;
        taken += members[names[g]].size();
    }
    return out;
}

std::vector<double> class_weights(const std::vector<int>& label, int classes, bool balanced) {
    std::vector<double> count(static_cast<std::size_t>(classes), 0), out(static_cast<std::size_t>(classes), 1);
    if (!balanced) return out;
    for (int y : label) count[static_cast<std::size_t>(y)] += 1;
    for (std::size_t k = 0; k < out.size(); ++k)
        out[k] = count[k] > 0 ? static_cast<double>(label.size()) / (classes * count[k]) : 0;
    return out;
}

double macro_f1(const std::vector<int>& truth, const std::vector<int>& predicted, int classes) {
    double sum = 0;
    int counted = 0;
    for (int k = 0; k < classes; ++k) {
        double both = 0, observed = 0, said = 0;
        for (std::size_t i = 0; i < truth.size(); ++i) {
            observed += truth[i] == k;
            said += predicted[i] == k;
            both += truth[i] == k && predicted[i] == k;
        }
        if (observed + said == 0) continue;
        sum += 2 * both / (observed + said);
        ++counted;
    }
    return counted ? sum / counted : 0;
}

}  // namespace tx
