#pragma once
// Informal writing turned into words: emoji, emoticons, slang, contractions, drawn-out words, hashtags, addresses.
#include <array>
#include <string>
#include <unordered_map>

namespace tx {

struct Normalize {
    enum What { emoji, emoticons, slang, contractions, elongation, hashtags, urls, mentions, dictionary, kinds };
    std::array<bool, kinds> on{};
    bool drop = false;  // leave emoji and emoticons out instead of naming them
    std::unordered_map<std::string, std::string> own;  // lowercase word -> replacement
};

// found[w] counts the replacements of each kind. Text that nothing applies to is returned as it is.
std::string normalize(const std::string& text, const Normalize& o, std::array<std::size_t, Normalize::kinds>& found);

}  // namespace tx
