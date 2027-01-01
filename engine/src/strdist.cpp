#include "tx/strdist.hpp"

#include <algorithm>
#include <cmath>
#include <map>
#include <unordered_map>
#include <vector>

namespace tx {

namespace {

// Edit distance with insertions, deletions and, if substitute, substitutions; transpose: swaps of neighbours.
double edits(const std::u32string& a, const std::u32string& b, bool substitute, bool transpose) {
    const std::size_t m = a.size(), n = b.size();
    std::vector<std::size_t> before(n + 1), last(n + 1), now(n + 1);
    for (std::size_t j = 0; j <= n; ++j) last[j] = j;
    for (std::size_t i = 1; i <= m; ++i) {
        now[0] = i;
        for (std::size_t j = 1; j <= n; ++j) {
            std::size_t d = std::min(last[j], now[j - 1]) + 1;
            if (a[i - 1] == b[j - 1]) d = std::min(d, last[j - 1]);
            else if (substitute) d = std::min(d, last[j - 1] + 1);
            if (transpose && i > 1 && j > 1 && a[i - 1] == b[j - 2] && a[i - 2] == b[j - 1]) d = std::min(d, before[j - 2] + 1);
            now[j] = d;
        }
        before.swap(last);
        last.swap(now);
    }
    return static_cast<double>(last[n]);
}

// Damerau-Levenshtein, where swapped characters may have others between them (Lowrance and Wagner 1975)
double damerau(const std::u32string& a, const std::u32string& b) {
    const std::size_t m = a.size(), n = b.size(), width = n + 2;
    const std::size_t far = m + n;
    std::vector<std::size_t> d((m + 2) * width, far);
    auto at = [&](std::size_t i, std::size_t j) -> std::size_t& { return d[i * width + j]; };
    for (std::size_t i = 0; i <= m; ++i) at(i + 1, 1) = i;
    for (std::size_t j = 0; j <= n; ++j) at(1, j + 1) = j;
    std::unordered_map<char32_t, std::size_t> seen;  // last row of each character of a
    for (std::size_t i = 1; i <= m; ++i) {
        std::size_t column = 0;  // last column of this row where a and b agreed
        for (std::size_t j = 1; j <= n; ++j) {
            const auto it = seen.find(b[j - 1]);
            const std::size_t k = it == seen.end() ? 0 : it->second, l = column;
            std::size_t cost = 1;
            if (a[i - 1] == b[j - 1]) cost = 0, column = j;
            at(i + 1, j + 1) = std::min({at(i, j) + cost, at(i + 1, j) + 1, at(i, j + 1) + 1,
                                         at(k, l) + (i - k - 1) + 1 + (j - l - 1)});
        }
        seen[a[i - 1]] = i;
    }
    return static_cast<double>(at(m + 1, n + 1));
}

double jaro(const std::u32string& a, const std::u32string& b) {
    const std::size_t m = a.size(), n = b.size();
    if (!m && !n) return 1;
    if (!m || !n) return 0;
    const std::size_t longest = std::max(m, n), reach = longest / 2 > 0 ? longest / 2 - 1 : 0;
    std::vector<char> used(n, 0);
    std::u32string from_a;
    for (std::size_t i = 0; i < m; ++i)
        for (std::size_t j = i > reach ? i - reach : 0; j < std::min(n, i + reach + 1); ++j)
            if (!used[j] && a[i] == b[j]) {
                used[j] = 1;
                from_a += a[i];
                break;
            }
    if (from_a.empty()) return 0;
    std::size_t k = 0, swapped = 0;
    for (std::size_t j = 0; j < n; ++j)
        if (used[j]) swapped += from_a[k++] != b[j];
    const double c = static_cast<double>(from_a.size());
    return (c / m + c / n + (c - swapped / 2.0) / c) / 3;
}

std::map<std::u32string, double> grams(const std::u32string& s, std::size_t q) {
    std::map<std::u32string, double> out;
    for (std::size_t i = 0; i + q <= s.size(); ++i) ++out[s.substr(i, q)];
    return out;
}

// the four-character code of how a name sounds in English
std::u32string sound(const std::u32string& s) {
    if (s.empty()) return s;
    auto code = [](char32_t c) -> int {
        if (c >= U'A' && c <= U'Z') c += 32;
        switch (c) {
            case U'b': case U'f': case U'p': case U'v': return 1;
            case U'c': case U'g': case U'j': case U'k': case U'q': case U's': case U'x': case U'z': return 2;
            case U'd': case U't': return 3;
            case U'l': return 4;
            case U'm': case U'n': return 5;
            case U'r': return 6;
            case U'h': case U'w': return -1;  // does not separate two letters of the same code
            default: return 0;
        }
    };
    char32_t first = s[0];
    if (first >= U'a' && first <= U'z') first -= 32;
    std::u32string out(1, first);
    int last = code(s[0]);
    for (std::size_t i = 1; i < s.size() && out.size() < 4; ++i) {
        const int c = code(s[i]);
        if (c > 0 && c != last) out += static_cast<char32_t>(U'0' + c);
        if (c >= 0) last = c;
    }
    out.append(4 - out.size(), U'0');
    return out;
}

}  // namespace

double string_distance(const std::u32string& a, const std::u32string& b, StringDistance method, std::size_t q, double p) {
    switch (method) {
        case StringDistance::lv: return edits(a, b, true, false);
        case StringDistance::osa: return edits(a, b, true, true);
        case StringDistance::dl: return damerau(a, b);
        case StringDistance::lcs: return edits(a, b, false, false);
        case StringDistance::hamming: {
            if (a.size() != b.size()) return -1;
            double d = 0;
            for (std::size_t i = 0; i < a.size(); ++i) d += a[i] != b[i];
            return d;
        }
        case StringDistance::jw: {
            const double j = jaro(a, b);
            std::size_t start = 0;
            while (start < 4 && start < a.size() && start < b.size() && a[start] == b[start]) ++start;
            const double d = 1 - j;
            return d * (1 - p * start);
        }
        case StringDistance::soundex: return sound(a) == sound(b) ? 0 : 1;
        default: break;
    }
    const auto x = grams(a, q), y = grams(b, q);  // empty when the string is shorter than q
    // a string shorter than q has no pieces to compare: missing, unless the strings are the same
    if (x.empty() || y.empty()) return a == b ? 0 : -1;
    double difference = 0, product = 0, xx = 0, yy = 0, both = 0, either = static_cast<double>(y.size());
    for (const auto& g : x) {
        const auto it = y.find(g.first);
        const double other = it == y.end() ? 0 : it->second;
        difference += std::fabs(g.second - other);
        product += g.second * other;
        xx += g.second * g.second;
        if (other > 0) ++both;
        else ++either;
    }
    for (const auto& g : y) {
        yy += g.second * g.second;
        if (!x.count(g.first)) difference += g.second;
    }
    if (method == StringDistance::qgram) return difference;
    if (method == StringDistance::jaccard) return 1 - both / either;
    return std::max(0.0, 1 - product / std::sqrt(xx * yy));
}

double string_scale(const std::u32string& a, const std::u32string& b, StringDistance method, std::size_t q) {
    const double m = static_cast<double>(a.size()), n = static_cast<double>(b.size());
    switch (method) {
        case StringDistance::lv:
        case StringDistance::osa:
        case StringDistance::dl: return std::max(m, n);
        case StringDistance::hamming: return m;
        case StringDistance::lcs: return m + n;
        case StringDistance::qgram: return std::max(0.0, m - q + 1) + std::max(0.0, n - q + 1);
        default: return 1;
    }
}

}  // namespace tx
