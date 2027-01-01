#include "tx/normalize.hpp"

#include <algorithm>
#include <regex>
#include <utility>
#include <vector>

#include "tx/language.hpp"
#include "tx/text.hpp"
#include "utf8proc.h"

namespace tx {
namespace {

struct Pair {
    const char* from;
    const char* to;
};

const Pair kEmoji[] = {
#include "emoji_en.inc"
};

// Western emoticons and a few others. Matched only when they stand alone.
const Pair kEmoticons[] = {
    {":)", "smile"}, {":-)", "smile"}, {":]", "smile"}, {"=)", "smile"}, {"(:", "smile"}, {":}", "smile"},
    {"^^", "smile"}, {"^_^", "smile"}, {":D", "laugh"}, {":-D", "laugh"}, {"=D", "laugh"}, {"XD", "laugh"},
    {"xD", "laugh"}, {";)", "wink"}, {";-)", "wink"}, {";D", "wink"}, {":(", "frown"}, {":-(", "frown"},
    {":[", "frown"}, {"=(", "frown"}, {"):", "frown"}, {":'(", "crying"}, {":'-(", "crying"}, {"T_T", "crying"},
    {";_;", "crying"}, {":P", "tongue out"}, {":-P", "tongue out"}, {":p", "tongue out"}, {":-p", "tongue out"},
    {";P", "tongue out"}, {":O", "surprised"}, {":-O", "surprised"}, {":o", "surprised"}, {":-o", "surprised"},
    {":|", "neutral"}, {":-|", "neutral"}, {":/", "skeptical"}, {":-/", "skeptical"}, {":\\", "skeptical"},
    {":-\\", "skeptical"}, {":*", "kiss"}, {":-*", "kiss"}, {"<3", "love"}, {"</3", "broken heart"},
    {"-_-", "annoyed"}, {">:(", "angry"}, {">:-(", "angry"}, {":@", "angry"}, {"8)", "cool"}, {"8-)", "cool"},
    {"B)", "cool"}, {"B-)", "cool"}, {"O:)", "angel"}, {">:)", "evil grin"}, {":3", "cute smile"},
    {"o_O", "confused"}, {"O_o", "confused"}, {":S", "confused"}, {":-S", "confused"}, {"\\o/", "cheering"},
};

// Common internet and texting abbreviations. Ambiguous ones are left alone.
const Pair kSlang[] = {
    {"afaik", "as far as i know"}, {"afk", "away from keyboard"}, {"aka", "also known as"}, {"asap", "as soon as possible"},
    {"atm", "at the moment"}, {"b4", "before"}, {"bc", "because"}, {"bcz", "because"}, {"cuz", "because"},
    {"coz", "because"}, {"bf", "boyfriend"}, {"gf", "girlfriend"}, {"bff", "best friend forever"}, {"brb", "be right back"},
    {"btw", "by the way"}, {"dm", "direct message"}, {"eli5", "explain like i am five"}, {"faq", "frequently asked questions"},
    {"fb", "facebook"}, {"fomo", "fear of missing out"}, {"ftw", "for the win"}, {"fyi", "for your information"},
    {"gg", "good game"}, {"gr8", "great"}, {"gtg", "got to go"}, {"g2g", "got to go"}, {"hbu", "how about you"},
    {"hmu", "hit me up"}, {"ic", "i see"}, {"icymi", "in case you missed it"}, {"idc", "i do not care"},
    {"idk", "i do not know"}, {"ikr", "i know right"}, {"ily", "i love you"}, {"imho", "in my humble opinion"},
    {"imo", "in my opinion"}, {"irl", "in real life"}, {"jk", "just kidding"}, {"l8", "late"}, {"l8r", "later"},
    {"lmao", "laughing"}, {"lmk", "let me know"}, {"lol", "laughing out loud"}, {"luv", "love"}, {"m8", "mate"},
    {"msg", "message"}, {"nbd", "no big deal"}, {"np", "no problem"}, {"nvm", "never mind"}, {"omg", "oh my god"},
    {"omw", "on my way"}, {"ootd", "outfit of the day"}, {"pls", "please"}, {"plz", "please"}, {"ppl", "people"},
    {"rn", "right now"}, {"rofl", "rolling on the floor laughing"}, {"smh", "shaking my head"}, {"sry", "sorry"},
    {"tbh", "to be honest"}, {"tfw", "that feeling when"}, {"tgif", "thank god it is friday"}, {"thx", "thanks"},
    {"tnx", "thanks"}, {"ty", "thank you"}, {"tysm", "thank you so much"}, {"tl;dr", "too long did not read"},
    {"tldr", "too long did not read"}, {"tmi", "too much information"}, {"ttyl", "talk to you later"}, {"txt", "text"},
    {"ur", "your"}, {"w/", "with"}, {"w/o", "without"}, {"wfh", "working from home"}, {"wtf", "what the fuck"},
    {"wyd", "what are you doing"}, {"yolo", "you only live once"}, {"yw", "you are welcome"}, {"gonna", "going to"},
    {"wanna", "want to"}, {"gotta", "got to"}, {"kinda", "kind of"}, {"sorta", "sort of"}, {"outta", "out of"},
    {"lemme", "let me"}, {"gimme", "give me"}, {"dunno", "do not know"}, {"ain't", "is not"}, {"y'all", "you all"},
    {"2day", "today"}, {"2moro", "tomorrow"}, {"2nite", "tonight"}, {"4ever", "forever"}, {"u", "you"}, {"r", "are"},
};

const Pair kContractions[] = {
    {"can't", "cannot"}, {"won't", "will not"}, {"shan't", "shall not"}, {"let's", "let us"}, {"i'm", "i am"},
    {"it's", "it is"}, {"that's", "that is"}, {"what's", "what is"}, {"there's", "there is"}, {"here's", "here is"},
    {"he's", "he is"}, {"she's", "she is"}, {"who's", "who is"}, {"where's", "where is"}, {"how's", "how is"},
    {"o'clock", "o'clock"},
};

const Pair kEndings[] = {{"n't", " not"}, {"'re", " are"}, {"'ve", " have"}, {"'ll", " will"}, {"'d", " would"}, {"'m", " am"}};

using Table = std::unordered_map<std::string, std::string>;

template <std::size_t N>
Table table(const Pair (&list)[N]) {
    Table t;
    for (const auto& p : list) t.emplace(p.from, p.to);
    return t;
}

bool space(char c) { return c == ' ' || c == '\t' || c == '\n' || c == '\r'; }

// The length in bytes of the letter or digit at i, 0 if there is none.
std::size_t letter(const std::string& s, std::size_t i) {
    utf8proc_int32_t c = 0;
    const auto n = utf8proc_iterate(reinterpret_cast<const utf8proc_uint8_t*>(s.data()) + i,
                                    static_cast<utf8proc_ssize_t>(s.size() - i), &c);
    if (n <= 0) return 0;
    const auto k = utf8proc_category(c);
    const bool is = (k >= UTF8PROC_CATEGORY_LU && k <= UTF8PROC_CATEGORY_ME) ||
                    (k >= UTF8PROC_CATEGORY_ND && k <= UTF8PROC_CATEGORY_NO);
    return is ? static_cast<std::size_t>(n) : 0;
}

// An apostrophe, straight or curly, at i: its length.
std::size_t apostrophe(const std::string& s, std::size_t i) {
    if (s[i] == '\'') return 1;
    return s.compare(i, 3, "\xe2\x80\x99") == 0 ? 3 : 0;
}

// Replacements stand as words of their own.
void add_word(std::string& out, const std::string& word) {
    if (word.empty()) return;
    if (!out.empty() && !space(out.back())) out += ' ';
    out += word;
    out += '\x01';  // a space is owed if a word follows
}

void add(std::string& out, const std::string& piece) {
    if (piece.empty()) return;
    if (!out.empty() && out.back() == '\x02') {  // something was left out here: no space before punctuation
        out.pop_back();
        if (std::string(".,;:!?)]}").find(piece[0]) != std::string::npos)
            while (!out.empty() && (out.back() == ' ' || out.back() == '\x01')) out.pop_back();
    }
    if (!out.empty() && out.back() == '\x01') {
        out.pop_back();
        const bool closing = std::string(".,;:!?)]}").find(piece[0]) != std::string::npos;
        if (!space(piece[0]) && !closing) out += ' ';
    }
    out += piece;
}

std::string capitalised(const std::string& like, std::string word) {
    if (!like.empty() && like[0] >= 'A' && like[0] <= 'Z' && !word.empty() && word[0] >= 'a' && word[0] <= 'z')
        word[0] = static_cast<char>(word[0] - 32);
    return word;
}

// "sooooo" -> "so", "coooool" -> "cool": runs of three or more letters become two or one, whichever gives a listed
// word (two is tried first); two if neither does.
bool shorten(std::string& word) {
    // III is a number, not a drawn-out I: Roman numerals in capitals, and those of i, v and x in small letters
    static const std::regex roman("M{0,3}(CM|CD|D?C{0,3})(XC|XL|L?X{0,3})(IX|IV|V?I{0,3})"),
        small("x{0,3}(ix|iv|v?i{0,3})");
    if (!word.empty() && (std::regex_match(word, roman) || std::regex_match(word, small))) return false;
    std::vector<std::pair<std::size_t, std::size_t>> runs;  // start, length
    for (std::size_t i = 0; i < word.size();) {
        std::size_t j = i + 1;
        const auto low = [&](std::size_t p) { return static_cast<char>(word[p] | 0x20); };
        const bool ascii = (low(i) >= 'a' && low(i) <= 'z');
        while (ascii && j < word.size() && low(j) == low(i)) ++j;
        if (j - i >= 3) runs.push_back({i, j - i});
        i = j;
    }
    if (runs.empty()) return false;
    const std::size_t tries = runs.size() <= 6 ? std::size_t(1) << runs.size() : 1;
    std::string fallback;
    for (std::size_t mask = 0; mask < tries; ++mask) {
        std::string made;
        std::size_t at = 0;
        for (std::size_t r = 0; r < runs.size(); ++r) {
            made.append(word, at, runs[r].first - at);
            made.append(word, runs[r].first, (mask >> r & 1) ? 1 : 2);
            at = runs[r].first + runs[r].second;
        }
        made.append(word, at, std::string::npos);
        if (!mask) fallback = made;
        if (spelled(lowercase(made))) {
            word = made;
            return true;
        }
    }
    word = fallback;
    return true;
}

// "#MakeItCount2020" -> "Make It Count 2020"
std::string split_tag(const std::string& tag) {
    std::string out;
    auto upper = [](char c) { return c >= 'A' && c <= 'Z'; };
    auto lower = [](char c) { return c >= 'a' && c <= 'z'; };
    auto digit = [](char c) { return c >= '0' && c <= '9'; };
    for (std::size_t i = 0; i < tag.size(); ++i) {
        const char c = tag[i];
        if (c == '_') {
            out += ' ';
            continue;
        }
        if (i) {
            const char b = tag[i - 1];
            if ((lower(b) && upper(c)) || (digit(c) && (lower(b) || upper(b))) || (digit(b) && (lower(c) || upper(c))) ||
                (upper(b) && upper(c) && i + 1 < tag.size() && lower(tag[i + 1])))
                out += ' ';
        }
        out += c;
    }
    return out;
}

}  // namespace

std::string normalize(const std::string& text, const Normalize& o, std::array<std::size_t, Normalize::kinds>& found) {
    static const Table emoji = table(kEmoji), emoticons = table(kEmoticons), slang = table(kSlang),
                       contractions = table(kContractions);
    static const std::size_t longest = [] {
        std::size_t n = 0;
        for (const auto& p : kEmoji) n = std::max(n, std::string(p.from).size() + 12);
        return n;
    }();
    std::string out;
    bool changed = false;
    auto hit = [&](Normalize::What w) { ++found[w], changed = true; };
    const std::size_t n = text.size();
    for (std::size_t i = 0; i < n;) {
        const bool starts = !i || space(text[i - 1]);
        std::size_t end = i;
        while (end < n && !space(text[end])) ++end;
        const std::string chunk = text.substr(i, end - i);  // up to the next space
        if (o.on[Normalize::urls] && starts &&
            (chunk.compare(0, 7, "http://") == 0 || chunk.compare(0, 8, "https://") == 0 || chunk.compare(0, 4, "www.") == 0)) {
            hit(Normalize::urls);
            add(out, "\x02");
            i = end;
            continue;
        }
        // an address that is to stay keeps every letter, also the www of it
        if ((!i || !letter(text, i - 1)) && (chunk.compare(0, 7, "http://") == 0 || chunk.compare(0, 8, "https://") == 0 ||
                                             chunk.compare(0, 4, "www.") == 0)) {
            add(out, chunk);
            i = end;
            continue;
        }
        if (o.on[Normalize::mentions] && text[i] == '@' && (!i || !letter(text, i - 1))) {
            std::size_t j = i + 1;
            while (j < n && (letter(text, j) == 1 || text[j] == '_' || (text[j] == '.' && j + 1 < n && letter(text, j + 1)))) ++j;
            if (j > i + 1) {
                hit(Normalize::mentions);
                add(out, "\x02");
                i = j;
                continue;
            }
        }
        if (o.on[Normalize::hashtags] && text[i] == '#' && (!i || !letter(text, i - 1))) {
            std::size_t j = i + 1, k;
            while (j < n && ((k = letter(text, j)) || text[j] == '_')) j += text[j] == '_' ? 1 : k;
            if (j > i + 1) {
                hit(Normalize::hashtags);
                add_word(out, split_tag(text.substr(i + 1, j - i - 1)));
                i = j;
                continue;
            }
        }
        if (o.on[Normalize::dictionary] && (!i || !letter(text, i - 1))) {
            // a word of the user's list, standing alone or followed by punctuation
            std::size_t len = chunk.size();
            auto at = o.own.find(lowercase(chunk));
            while (at == o.own.end() && len > 1 && std::string(".,;:!?)\"'").find(chunk[len - 1]) != std::string::npos)
                at = o.own.find(lowercase(chunk.substr(0, --len)));
            if (at != o.own.end()) {
                hit(Normalize::dictionary);
                add_word(out, at->second);
                i += len;
                continue;
            }
        }
        if (o.on[Normalize::emoticons] && starts) {
            std::size_t len = chunk.size();
            auto at = emoticons.find(chunk);
            while (at == emoticons.end() && len > 2 && std::string(".,!?").find(chunk[len - 1]) != std::string::npos)
                at = emoticons.find(chunk.substr(0, --len));
            if (at != emoticons.end()) {
                hit(Normalize::emoticons);
                if (o.drop)
                    add(out, "\x02");
                else
                    add_word(out, at->second);
                i += len;
                continue;
            }
        }
        if (o.on[Normalize::emoji] && (static_cast<unsigned char>(text[i]) >= 0xC2 || i + 3 < n)) {
            // the longest sequence from here, skipping the variation selector
            std::string key, best;
            std::size_t j = i, best_end = i;
            while (j < n && key.size() < longest) {
                utf8proc_int32_t c = 0;
                const auto k = utf8proc_iterate(reinterpret_cast<const utf8proc_uint8_t*>(text.data()) + j,
                                                static_cast<utf8proc_ssize_t>(n - j), &c);
                if (k <= 0) break;
                if (c != 0xFE0F) key.append(text, j, static_cast<std::size_t>(k));
                j += static_cast<std::size_t>(k);
                const auto at = emoji.find(key);
                if (at != emoji.end()) best = at->second, best_end = j;
                if (c < 0x80 && (c != '#' && c != '*' && !(c >= '0' && c <= '9'))) break;
                if (j - i == 1 && c < 0x80 && (j >= n || static_cast<unsigned char>(text[j]) < 0x80)) break;
            }
            if (best_end > i) {
                hit(Normalize::emoji);
                if (o.drop)
                    add(out, "\x02");
                else
                    add_word(out, best);
                i = best_end;
                continue;
            }
        }
        std::size_t k = letter(text, i);
        if (!k) {
            add(out, std::string(1, text[i]));
            ++i;
            continue;
        }
        // a word: letters and digits, with apostrophes inside and the slash or semicolon of w/o and tl;dr
        std::size_t j = i;
        std::string word;
        for (;;) {
            if (j < n && (k = letter(text, j))) {
                word.append(text, j, k);
                j += k;
                continue;
            }
            std::size_t a = j < n ? apostrophe(text, j) : 0;
            if (a && j + a < n && letter(text, j + a)) {
                word += '\'';
                j += a;
                continue;
            }
            break;
        }
        const std::string original = text.substr(i, j - i);
        std::string low = lowercase(word);
        if (o.on[Normalize::slang]) {
            if ((low == "w" && j < n && text[j] == '/') || (low == "tl" && text.compare(j, 3, ";dr") == 0)) {
                std::size_t len = low == "tl" ? 3 : (j + 1 < n && (text[j + 1] == 'o' || text[j + 1] == 'O') &&
                                                     !(j + 2 < n && letter(text, j + 2))) ? 2 : 1;
                const std::string key = low + lowercase(text.substr(j, len));
                const auto at = slang.find(key);
                if (at != slang.end()) {
                    hit(Normalize::slang);
                    add_word(out, capitalised(word, at->second));
                    i = j + len;
                    continue;
                }
            }
        }
        if (o.on[Normalize::elongation] && shorten(word)) {
            hit(Normalize::elongation);
            low = lowercase(word);
        }
        if (o.on[Normalize::slang]) {
            // single letters only in lower case, so that "Plan R" and "U-turn" stay
            const bool single = low.size() == 1;
            const auto at = slang.find(low);
            if (at != slang.end() && (!single || (word == low && (!i || space(text[i - 1])) && (j >= n || text[j] != '-')))) {
                hit(Normalize::slang);
                add(out, capitalised(word, at->second));
                i = j;
                continue;
            }
        }
        if (o.on[Normalize::contractions] && low.find('\'') != std::string::npos) {
            std::string made;
            const auto at = contractions.find(low);
            if (at != contractions.end())
                made = at->second == low ? "" : at->second;
            else
                for (const auto& e : kEndings) {
                    const std::string end_of = e.from;
                    if (low.size() > end_of.size() && low.compare(low.size() - end_of.size(), end_of.size(), end_of) == 0) {
                        made = low.substr(0, low.size() - end_of.size()) + e.to;
                        break;
                    }
                }
            if (!made.empty()) {
                hit(Normalize::contractions);
                // the word's own capitals stay
                if (word[0] >= 'A' && word[0] <= 'Z') made[0] = word[0];
                if (made.compare(0, 2, "i ") == 0) made[0] = 'I';
                add(out, made);
                i = j;
                continue;
            }
        }
        add(out, word == original || lowercase(original) == low ? (lowercase(word) == lowercase(original) ? original : word) : word);
        i = j;
    }
    if (!changed) return text;
    std::string tidy;
    for (char c : out) {
        if (c == '\x01' || c == '\x02') continue;
        if (c == ' ' && (tidy.empty() || tidy.back() == ' ' || tidy.back() == '\n')) continue;
        tidy += c;
    }
    while (!tidy.empty() && tidy.back() == ' ') tidy.pop_back();
    return tidy;
}

}  // namespace tx
