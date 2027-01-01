#include "tx/hyphen.hpp"

#include <algorithm>
#include <unordered_map>
#include <vector>

namespace tx {
namespace {

#include "hyphen_en.inc"

struct Tables {
    std::unordered_map<std::string, std::string> patterns;    // letters -> the value before, between and after them
    std::unordered_map<std::string, std::string> exceptions;  // word -> 1 where it may be broken, by position
    std::size_t longest = 0;
    Tables() {
        for (const char* p : kPatterns) {
            std::string letters, values(1, '0');
            for (; *p; ++p)
                if (*p >= '0' && *p <= '9') values.back() = *p;
                else letters += *p, values += '0';
            longest = std::max(longest, letters.size());
            patterns.emplace(std::move(letters), std::move(values));
        }
        for (const char* p : kExceptions) {
            std::string letters, breaks(1, '0');
            for (; *p; ++p)
                if (*p == '-') breaks.back() = '1';
                else letters += *p, breaks += '0';
            exceptions.emplace(std::move(letters), std::move(breaks));
        }
    }
};

// odd values mark the places where a run of lowercase letters may be broken; value[i] is before letter i
std::string places(const std::string& word) {
    static const Tables t;
    const auto known = t.exceptions.find(word);
    if (known != t.exceptions.end()) return known->second;
    const std::string dotted = "." + word + ".";
    std::vector<char> value(dotted.size() + 1, '0');
    for (std::size_t i = 0; i < dotted.size(); ++i)
        for (std::size_t n = 1; n <= std::min(t.longest, dotted.size() - i); ++n) {
            const auto it = t.patterns.find(dotted.substr(i, n));
            if (it == t.patterns.end()) continue;
            for (std::size_t k = 0; k < it->second.size(); ++k) value[i + k] = std::max(value[i + k], it->second[k]);
        }
    std::string out(word.size() + 1, '0');
    for (std::size_t i = 0; i <= word.size(); ++i) out[i] = (value[i + 1] - '0') % 2 ? '1' : '0';
    return out;
}

}  // namespace

std::string hyphenate(const std::string& word, char mark) {
    std::string out;
    for (std::size_t i = 0; i < word.size();) {
        auto letter = [&](std::size_t at) {
            return (word[at] >= 'a' && word[at] <= 'z') || (word[at] >= 'A' && word[at] <= 'Z');
        };
        if (!letter(i)) {
            out += word[i++];
            continue;
        }
        std::size_t j = i;
        std::string low;
        while (j < word.size() && letter(j)) low += static_cast<char>(word[j] | 0x20), ++j;
        const std::string at = low.size() >= 5 ? places(low) : std::string(low.size() + 1, '0');
        for (std::size_t k = 0; k < low.size(); ++k) {
            if (k >= 2 && k + 3 <= low.size() && at[k] == '1') out += mark;
            out += word[i + k];
        }
        i = j;
    }
    return out;
}

}  // namespace tx
