#include "tx/text.hpp"

#include "utf8proc.h"

namespace tx {
namespace {

struct Char {
    std::uint32_t at, length;
    std::int32_t cp;
};

bool is_space(std::int32_t c) {
    if (c == ' ' || (c >= 9 && c <= 13) || c == 0x85) return true;
    const auto k = utf8proc_category(c);
    return k == UTF8PROC_CATEGORY_ZS || k == UTF8PROC_CATEGORY_ZL || k == UTF8PROC_CATEGORY_ZP ||
           k == UTF8PROC_CATEGORY_CC;
}
bool is_letter(std::int32_t c) {
    const auto k = utf8proc_category(c);
    return k >= UTF8PROC_CATEGORY_LU && k <= UTF8PROC_CATEGORY_LO;
}
bool is_mark(std::int32_t c) {
    const auto k = utf8proc_category(c);
    return (k >= UTF8PROC_CATEGORY_MN && k <= UTF8PROC_CATEGORY_ME) || c == 0x200D || c == 0x200C;
}
bool is_digit(std::int32_t c) {
    const auto k = utf8proc_category(c);
    return k >= UTF8PROC_CATEGORY_ND && k <= UTF8PROC_CATEGORY_NO;
}
bool is_core(std::int32_t c) { return is_letter(c) || is_mark(c) || is_digit(c) || c == '_'; }
bool is_apostrophe(std::int32_t c) { return c == '\'' || c == 0x2019; }
bool is_hyphen(std::int32_t c) { return c == '-' || c == 0x2010 || c == 0x2011; }
bool is_upper(std::int32_t c) { return utf8proc_category(c) == UTF8PROC_CATEGORY_LU; }

bool ascii_prefix(const std::string& s, std::size_t at, const char* prefix) {
    for (; *prefix; ++prefix, ++at) {
        if (at >= s.size()) return false;
        const char c = s[at] >= 'A' && s[at] <= 'Z' ? static_cast<char>(s[at] + 32) : s[at];
        if (c != *prefix) return false;
    }
    return true;
}

// Index after the URL or e-mail address that starts at character i, or i if there is none.
std::size_t address_end(const std::string& s, const std::vector<Char>& c, std::size_t i) {
    const std::size_t at = c[i].at;
    const bool url = ascii_prefix(s, at, "http://") || ascii_prefix(s, at, "https://") ||
                     ascii_prefix(s, at, "ftp://") || ascii_prefix(s, at, "www.");
    std::size_t j = i;
    if (url) {
        while (j < c.size() && !is_space(c[j].cp) && c[j].cp != '"' && c[j].cp != '<' && c[j].cp != '>') ++j;
        while (j > i) {  // trailing punctuation belongs to the sentence
            const std::int32_t l = c[j - 1].cp;
            if (l == '.' || l == ',' || l == ';' || l == ':' || l == '!' || l == '?' || l == ')' || l == ']' ||
                l == '\'' || l == 0x2019 || l == 0x201D)
                --j;
            else
                break;
        }
        return j;
    }
    auto local = [](std::int32_t x) { return x < 128 && (is_core(x) || x == '.' || x == '-' || x == '+'); };
    while (j < c.size() && local(c[j].cp)) ++j;
    if (j == i || j >= c.size() || c[j].cp != '@') return i;
    std::size_t k = j + 1, dot = 0;
    while (k < c.size() && local(c[k].cp)) {
        if (c[k].cp == '.' && k + 1 < c.size() && is_letter(c[k + 1].cp)) dot = k;
        ++k;
    }
    while (k > j + 1 && !is_core(c[k - 1].cp)) --k;
    return dot > j + 1 ? k : i;
}

bool abbreviation(const std::string& word) {
    static const std::unordered_set<std::string> list = {
        "mr", "mrs", "ms", "dr", "prof", "sr", "jr", "st", "vs", "etc", "e.g", "i.e", "cf", "no", "vol", "fig",
        "gen", "gov", "sen", "rep", "rev", "hon", "col", "lt", "sgt", "capt", "u.s", "u.k", "u.n", "a.m", "p.m",
        "inc", "ltd", "co", "corp", "jan", "feb", "mar", "apr", "jun", "jul", "aug", "sep", "sept", "oct", "nov", "dec"};
    if (word.size() == 1 && word[0] >= 'a' && word[0] <= 'z' && word[0] != 'i') return true;  // an initial
    return list.count(word) > 0;
}

// Sets starts_sentence. A sentence ends at . ! ? or an ellipsis followed by space and then a capital,
// digit or opening quote, unless the full stop follows an abbreviation; a blank line also ends one.
void mark_sentences(const std::string& s, std::vector<Piece>& p) {
    if (p.empty()) return;
    p[0].starts_sentence = true;
    bool pending = false;
    std::string before;
    for (std::size_t i = 1; i < p.size(); ++i) {
        const Piece& last = p[i - 1];
        const std::size_t gap = last.start + last.length, here = p[i].start;
        const std::string mark = s.substr(last.start, last.length);
        if (mark == "." || mark == "!" || mark == "?" || mark == "\xE2\x80\xA6") {
            bool abbreviated = false;
            if (mark == "." && i >= 2 && p[i - 2].start + p[i - 2].length == last.start) {
                const std::string word = lowercase(s.substr(p[i - 2].start, p[i - 2].length));
                // "no." stands for number only before a digit; elsewhere it is the answer no
                abbreviated = abbreviation(word) && (word != "no" || (s[here] >= '0' && s[here] <= '9'));
            }
            if (!abbreviated) pending = true;
        } else if (!(mark == "\"" || mark == "'" || mark == ")" || mark == "\xE2\x80\x9D" || mark == "\xE2\x80\x99")) {
            pending = false;
        }
        int newlines = 0;
        for (std::size_t k = gap; k < here; ++k) newlines += s[k] == '\n';
        if (newlines >= 2) {
            p[i].starts_sentence = true;
            pending = false;
        } else if (pending && here > gap) {
            utf8proc_int32_t cp = 0;
            utf8proc_iterate(reinterpret_cast<const utf8proc_uint8_t*>(s.data()) + here,
                             static_cast<utf8proc_ssize_t>(s.size() - here), &cp);
            const auto k = utf8proc_category(cp);
            if (is_upper(cp) || is_digit(cp) || k == UTF8PROC_CATEGORY_PI || k == UTF8PROC_CATEGORY_PS || cp == '"') {
                p[i].starts_sentence = true;
                pending = false;
            }
        }
    }
}

}  // namespace

std::string lowercase(const std::string& s) {
    std::string out;
    out.reserve(s.size());
    const auto* p = reinterpret_cast<const utf8proc_uint8_t*>(s.data());
    std::size_t i = 0;
    while (i < s.size()) {
        if (p[i] < 0x80) {
            out.push_back(p[i] >= 'A' && p[i] <= 'Z' ? static_cast<char>(p[i] + 32) : static_cast<char>(p[i]));
            ++i;
            continue;
        }
        utf8proc_int32_t cp = 0;
        const auto n = utf8proc_iterate(p + i, static_cast<utf8proc_ssize_t>(s.size() - i), &cp);
        if (n <= 0) break;
        utf8proc_uint8_t buf[4];
        const auto m = utf8proc_encode_char(utf8proc_tolower(cp), buf);
        out.append(reinterpret_cast<const char*>(buf), static_cast<std::size_t>(m));
        i += static_cast<std::size_t>(n);
    }
    return out;
}

void split(const std::string& s, bool keep_hyphens, std::vector<Piece>& out) {
    out.clear();
    std::vector<Char> c;
    c.reserve(s.size());
    const auto* bytes = reinterpret_cast<const utf8proc_uint8_t*>(s.data());
    for (std::size_t i = 0; i < s.size();) {
        utf8proc_int32_t cp = bytes[i];
        utf8proc_ssize_t n = 1;
        if (cp >= 0x80) n = utf8proc_iterate(bytes + i, static_cast<utf8proc_ssize_t>(s.size() - i), &cp);
        if (n <= 0) break;
        c.push_back({static_cast<std::uint32_t>(i), static_cast<std::uint32_t>(n), cp});
        i += static_cast<std::size_t>(n);
    }

    auto add = [&](std::size_t i, std::size_t j, Kind kind) {
        const std::uint32_t start = c[i].at;
        out.push_back({start, c[j - 1].at + c[j - 1].length - start, kind, false});
    };
    const std::size_t n = c.size();
    for (std::size_t i = 0; i < n;) {
        const std::int32_t x = c[i].cp;
        // a combining mark, zero-width joiner or variation selector with no letter or digit before it (as after an
        // emoji) is not the start of a word: it would make one that cannot be seen
        if (is_space(x) || x == 0xFEFF || is_mark(x)) { ++i; continue; }
        const std::size_t address = address_end(s, c, i);
        if (address > i) {
            add(i, address, Kind::url);
            i = address;
            continue;
        }
        const bool tag = (x == '#' || x == '@') && i + 1 < n && (is_letter(c[i + 1].cp) || c[i + 1].cp == '_');
        if (!is_core(x) && !tag) {
            add(i, i + 1, Kind::punct);
            ++i;
            continue;
        }
        bool letters = is_letter(x) || tag, digits = is_digit(x);
        std::size_t j = i + 1;
        while (j < n) {
            const std::int32_t y = c[j].cp;
            if (is_core(y)) {
                letters = letters || is_letter(y) || y == '_';
                digits = digits || is_digit(y);
                ++j;
                continue;
            }
            if (j + 1 >= n || j == i) break;
            const std::int32_t before = c[j - 1].cp, after = c[j + 1].cp;
            const bool between_letters = (is_letter(before) || is_mark(before)) && is_letter(after);
            const bool between_digits = is_digit(before) && is_digit(after);
            const bool join = (is_apostrophe(y) && is_core(before) && is_core(after)) ||
                              ((y == '.' || y == ':' || y == 0xB7) && between_letters) ||
                              ((y == '.' || y == ',') && between_digits) ||
                              (keep_hyphens && is_hyphen(y) && is_core(before) && is_core(after));
            if (!join) break;
            ++j;
        }
        add(i, j, !letters && digits ? Kind::number : Kind::word);
        i = j;
    }
    mark_sentences(s, out);
}

std::vector<std::pair<std::uint32_t, std::uint32_t>> segments(const std::string& s, Unit unit, std::size_t size,
                                                              std::size_t overlap) {
    std::vector<Piece> p;
    split(s, true, p);
    std::vector<std::pair<std::uint32_t, std::uint32_t>> out;
    if (p.empty()) return out;
    // pieces [from, to) as a byte range
    auto add = [&](std::size_t from, std::size_t to) {
        out.push_back({p[from].start, p[to - 1].start + p[to - 1].length - p[from].start});
    };
    if (unit != Unit::chunk) {
        std::size_t from = 0;
        for (std::size_t i = 1; i <= p.size(); ++i) {
            bool ends = i == p.size();
            if (!ends && unit == Unit::sentence) ends = p[i].starts_sentence;
            if (!ends && unit == Unit::paragraph) {
                int newlines = 0;
                for (std::size_t k = p[i - 1].start + p[i - 1].length; k < p[i].start; ++k) newlines += s[k] == '\n';
                ends = newlines >= 2;
            }
            if (ends) add(from, i), from = i;
        }
        return out;
    }
    std::vector<std::size_t> words;  // pieces that are not punctuation
    for (std::size_t i = 0; i < p.size(); ++i)
        if (p[i].kind != Kind::punct) words.push_back(i);
    const std::size_t step = size > overlap ? size - overlap : 1;
    for (std::size_t w = 0; w < words.size(); w += step) {
        const bool last = w + size >= words.size();
        // a chunk runs from its first word to just before the first word after it, so no punctuation is lost
        add(w == 0 ? 0 : words[w], last ? p.size() : words[w + size]);
        if (last) break;
    }
    return out;
}

const std::vector<std::string>& english_stopwords() {
    static const std::vector<std::string> list = {
#include "stopwords_en.inc"
    };
    return list;
}

}  // namespace tx
