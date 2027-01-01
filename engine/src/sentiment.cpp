// A port of vaderSentiment.py, Copyright (c) 2016 C.J. Hutto, MIT licence (third_party/vader/LICENSE.txt).
// Follows the released vaderSentiment 3.3.2 (the GitHub head has another idiom list). Oddities of the original
// are kept on purpose: the point is to give the same numbers.
#include "tx/sentiment.hpp"

#include <algorithm>
#include <cmath>
#include <unordered_map>
#include <unordered_set>
#include <vector>

#include "tx/text.hpp"
#include "utf8proc.h"

namespace tx {
namespace {

#include "vader_en.inc"

constexpr double kBoost = 0.293, kCaps = 0.733, kNegate = -0.74;

// Our own valences on the VADER scale (-4 to 4), for emoji whose Unicode names hold no word of the lexicon or
// point the wrong way (a broken heart is not praise). The other emoji are read by their names, as vaderSentiment does.
// The same table is in the help file, tx_sentiment.sthlp.
const struct { const char* symbol; double valence; } kOwnEmoji[] = {
    {"\360\237\221\215", 2.0},  // thumbs up
    {"\360\237\221\216", -2.0},  // thumbs down
    {"\360\237\221\217", 2.0},  // clapping hands
    {"\360\237\231\214", 2.2},  // raising hands
    {"\360\237\222\252", 1.5},  // flexed biceps
    {"\360\237\231\217", 1.2},  // folded hands
    {"\360\237\244\251", 3.0},  // star-struck
    {"\360\237\244\215", 3.2},  // white heart
    {"\360\237\253\266", 2.5},  // heart hands
    {"\360\237\222\257", 2.0},  // hundred points
    {"\360\237\217\206", 2.0},  // trophy
    {"\360\237\216\212", 1.7},  // confetti ball
    {"\360\237\214\237", 1.5},  // glowing star
    {"\342\234\205", 1.0},  // check mark
    {"\360\237\230\211", 1.0},  // winking face
    {"\360\237\230\213", 1.6},  // face savoring food
    {"\360\237\230\233", 1.0},  // face with tongue
    {"\360\237\230\234", 1.2},  // winking face with tongue
    {"\360\237\222\224", -2.5},  // broken heart
    {"\360\237\231\204", -1.5},  // face with rolling eyes
    {"\360\237\230\222", -1.6},  // unamused face
    {"\360\237\230\226", -1.8},  // confounded face
    {"\360\237\230\243", -1.6},  // persevering face
    {"\360\237\230\244", -1.8},  // face with steam from nose
    {"\360\237\230\241", -2.8},  // pouting face
    {"\360\237\244\254", -3.2},  // face with symbols on mouth
    {"\360\237\244\242", -2.2},  // nauseated face
    {"\360\237\244\256", -2.8},  // face vomiting
    {"\360\237\244\222", -1.5},  // face with thermometer
    {"\360\237\244\225", -1.6},  // face with head-bandage
    {"\360\237\244\246", -1.6},  // person facepalming
    {"\360\237\222\251", -1.8},  // pile of poo
    {"\360\237\226\225", -3.0},  // middle finger
    {"\342\235\214", -1.0},  // cross mark
    {"\360\237\232\253", -1.2},  // prohibited
};
// Emoticons the VADER list lacks, in lower case.
const struct { const char* symbol; double valence; } kOwnEmoticons[] = {
    {"^^", 1.5}, {"^_^", 2.0}, {"^-^", 2.0}, {"-_-", -1.2}, {"t_t", -2.0}, {"t-t", -2.0}, {"=(", -2.0}, {"<33", 2.5}};

// An emoji with a valence of its own stands in the text as one word: this mark and the emoji.
constexpr char kOwnMark = '\x01';

const std::unordered_map<std::string, double>& lexicon() {
    static const std::unordered_map<std::string, double> m = [] {
        std::unordered_map<std::string, double> out;
        for (const auto& e : kValence) out[e.word] = e.valence;
        for (const auto& e : kOwnEmoticons) out[e.symbol] = e.valence;
        for (const auto& e : kOwnEmoji) out[kOwnMark + std::string(e.symbol)] = e.valence;
        return out;
    }();
    return m;
}

const std::unordered_map<std::string, const char*>& emojis() {
    static const std::unordered_map<std::string, const char*> m = [] {
        std::unordered_map<std::string, const char*> out;
        for (const auto& e : kEmoji) out[e.symbol] = e.meaning;
        return out;
    }();
    return m;
}

bool negation(const std::string& w) {
    static const std::unordered_set<std::string> list = {
        "aint", "arent", "cannot", "cant", "couldnt", "darent", "didnt", "doesnt", "ain't", "aren't", "can't",
        "couldn't", "daren't", "didn't", "doesn't", "dont", "hadnt", "hasnt", "havent", "isnt", "mightnt", "mustnt",
        "neither", "don't", "hadn't", "hasn't", "haven't", "isn't", "mightn't", "mustn't", "neednt", "needn't",
        "never", "none", "nope", "nor", "not", "nothing", "nowhere", "oughtnt", "shant", "shouldnt", "uhuh",
        "wasnt", "werent", "oughtn't", "shan't", "shouldn't", "uh-uh", "wasn't", "weren't", "without", "wont",
        "wouldnt", "won't", "wouldn't", "rarely", "seldom", "despite"};
    return list.count(w) || w.find("n't") != std::string::npos;
}

const std::unordered_map<std::string, double>& boosters() {
    static const std::unordered_map<std::string, double> m = [] {
        std::unordered_map<std::string, double> out;
        for (const char* w : {"absolutely", "amazingly", "awfully", "completely", "considerable", "considerably",
                              "decidedly", "deeply", "effing", "enormous", "enormously", "entirely", "especially",
                              "exceptional", "exceptionally", "extreme", "extremely", "fabulously", "flipping",
                              "flippin", "frackin", "fracking", "fricking", "frickin", "frigging", "friggin", "fully",
                              "fuckin", "fucking", "fuggin", "fugging", "greatly", "hella", "highly", "hugely",
                              "incredible", "incredibly", "intensely", "major", "majorly", "more", "most",
                              "particularly", "purely", "quite", "really", "remarkably", "so", "substantially",
                              "thoroughly", "total", "totally", "tremendous", "tremendously", "uber", "unbelievably",
                              "unusually", "utter", "utterly", "very"})
            out[w] = kBoost;
        for (const char* w : {"almost", "barely", "hardly", "just enough", "kind of", "kinda", "kindof", "kind-of",
                              "less", "little", "marginal", "marginally", "occasional", "occasionally", "partly",
                              "scarce", "scarcely", "slight", "slightly", "somewhat", "sort of", "sorta", "sortof",
                              "sort-of"})
            out[w] = -kBoost;
        return out;
    }();
    return m;
}

const std::unordered_map<std::string, double>& special() {
    static const std::unordered_map<std::string, double> m = {
        {"the shit", 3},   {"the bomb", 3},          {"bad ass", 1.5},    {"badass", 1.5},
        {"bus stop", 0.0}, {"yeah right", -2},       {"kiss of death", -1.5}, {"to die for", 3},
        {"beating heart", 3.5}};
    return m;
}

// As Python's str.isupper: some cased letter, and none in lower case.
bool all_caps(const std::string& s) {
    const auto* p = reinterpret_cast<const utf8proc_uint8_t*>(s.data());
    bool cased = false;
    for (std::size_t i = 0; i < s.size();) {
        utf8proc_int32_t c = 0;
        const auto n = utf8proc_iterate(p + i, static_cast<utf8proc_ssize_t>(s.size() - i), &c);
        if (n <= 0) break;
        i += static_cast<std::size_t>(n);
        if (utf8proc_islower(c) || utf8proc_category(c) == UTF8PROC_CATEGORY_LT) return false;
        if (utf8proc_isupper(c)) cased = true;
    }
    return cased;
}

std::size_t characters(const std::string& s) {
    std::size_t n = 0;
    for (unsigned char c : s) n += (c & 0xC0) != 0x80;
    return n;
}

bool ascii_punct(unsigned char c) {
    return (c >= 33 && c <= 47) || (c >= 58 && c <= 64) || (c >= 91 && c <= 96) || (c >= 123 && c <= 126);
}

// Emojis become their descriptions, or one word of their own when we give them a valence; curly apostrophes become
// straight ones, as everywhere in tx. What only changes the look of an emoji (the variation selector, the skin tone,
// the sign for man or woman) is left out.
std::string prepare(const std::string& text) {
    std::string out;
    bool space = true, after_emoji = false, pad = false;
    const auto* p = reinterpret_cast<const utf8proc_uint8_t*>(text.data());
    for (std::size_t i = 0; i < text.size();) {
        utf8proc_int32_t c = 0;
        auto n = utf8proc_iterate(p + i, static_cast<utf8proc_ssize_t>(text.size() - i), &c);
        if (n <= 0) break;
        const std::string piece = text.substr(i, static_cast<std::size_t>(n));
        i += static_cast<std::size_t>(n);
        if (c == 0xFE0F || (after_emoji && c >= 0x1F3FB && c <= 0x1F3FF)) continue;
        if (after_emoji && c == 0x200D) {
            utf8proc_int32_t next = 0;
            const auto m = utf8proc_iterate(p + i, static_cast<utf8proc_ssize_t>(text.size() - i), &next);
            if (m > 0 && (next == 0x2640 || next == 0x2642)) {
                i += static_cast<std::size_t>(m);
                continue;
            }
        }
        after_emoji = false;
        if (pad && c != ' ' && !(c < 128 && ascii_punct(static_cast<unsigned char>(c)))) out += ' ';
        pad = false;
        if (c == 0x2019) {
            out += '\'';
            space = false;
            continue;
        }
        if (c > 127 && lexicon().count(kOwnMark + piece)) {
            if (!space) out += ' ';
            out += kOwnMark + piece;
            space = false;
            after_emoji = pad = true;
            continue;
        }
        const auto it = c > 127 ? emojis().find(piece) : emojis().end();
        if (it != emojis().end()) {
            if (!space) out += ' ';
            out += it->second;
            space = false;
            after_emoji = true;
        } else {
            out += piece;
            space = piece == " ";
        }
    }
    return out;
}

// A word drawn out with repeated letters (baaaad, sooooo): the first shorter spelling that the lists know, with two or
// one of each letter that stands three times or more. Empty when there is none. Only asked for words they do not know.
std::string shortened(const std::string& word) {
    std::vector<std::pair<std::size_t, std::size_t>> runs;  // start and length
    for (std::size_t i = 0; i < word.size();) {
        std::size_t j = i + 1;
        while (j < word.size() && word[j] == word[i]) ++j;
        if (j - i >= 3 && word[i] >= 'a' && word[i] <= 'z') runs.push_back({i, j - i});
        i = j;
    }
    if (runs.empty() || runs.size() > 6) return "";
    for (unsigned pick = 0; pick < 1u << runs.size(); ++pick) {
        std::string s = word;
        for (std::size_t r = runs.size(); r-- > 0;)
            s.erase(runs[r].first, runs[r].second - ((pick >> r) & 1u ? 1 : 2));
        if (s.size() >= 2 && (lexicon().count(s) || boosters().count(s) || negation(s))) return s;
    }
    return "";
}

std::vector<std::string> words_of(const std::string& text) {
    std::vector<std::string> out;
    const auto* p = reinterpret_cast<const utf8proc_uint8_t*>(text.data());
    std::size_t from = 0;
    auto finish = [&](std::size_t to) {
        if (to <= from) return;
        std::size_t a = from, b = to;
        while (a < b && ascii_punct(static_cast<unsigned char>(text[a]))) ++a;
        while (b > a && ascii_punct(static_cast<unsigned char>(text[b - 1]))) --b;
        const std::string stripped = text.substr(a, b - a);
        // short remainders are taken to be emoticons, which are kept as they were
        out.push_back(characters(stripped) <= 2 ? text.substr(from, to - from) : stripped);
    };
    for (std::size_t i = 0; i < text.size();) {
        utf8proc_int32_t c = 0;
        auto n = utf8proc_iterate(p + i, static_cast<utf8proc_ssize_t>(text.size() - i), &c);
        if (n <= 0) break;
        const auto k = utf8proc_category(c);
        const bool space = c == ' ' || (c >= 9 && c <= 13) || (c >= 28 && c <= 31) || c == 0x85 ||
                           k == UTF8PROC_CATEGORY_ZS || k == UTF8PROC_CATEGORY_ZL || k == UTF8PROC_CATEGORY_ZP;
        if (space) {
            finish(i);
            from = i + static_cast<std::size_t>(n);
        }
        i += static_cast<std::size_t>(n);
    }
    finish(text.size());
    return out;
}

Sentiment score(const std::string& raw) {
    const std::string text = prepare(raw);
    const std::vector<std::string> words = words_of(text);
    Sentiment out;
    if (words.empty()) return out;
    const std::size_t n = words.size();
    std::vector<std::string> low(n);
    std::vector<char> caps(n);
    std::size_t capitals = 0;
    for (std::size_t i = 0; i < n; ++i) {
        low[i] = lowercase(words[i]);
        caps[i] = all_caps(words[i]);
        capitals += caps[i] != 0;
        if (!lexicon().count(low[i]) && !boosters().count(low[i]) && !negation(low[i])) {
            const std::string s = shortened(low[i]);
            if (!s.empty()) low[i] = s;
        }
    }
    const bool mixed = capitals > 0 && capitals < n;
    const auto& lex = lexicon();
    const auto& boost = boosters();
    std::vector<double> values;
    values.reserve(n);
    for (std::size_t i = 0; i < n; ++i) {
        if (boost.count(low[i]) || (i + 1 < n && low[i] == "kind" && low[i + 1] == "of")) {
            values.push_back(0);
            continue;
        }
        const auto found = lex.find(low[i]);
        if (found == lex.end()) {
            values.push_back(0);
            continue;
        }
        double v = found->second;
        if (low[i] == "no" && i != n - 1 && lex.count(low[i + 1])) v = 0;
        if ((i > 0 && low[i - 1] == "no") || (i > 1 && low[i - 2] == "no") ||
            (i > 2 && low[i - 3] == "no" && (low[i - 1] == "or" || low[i - 1] == "nor")))
            v = found->second * kNegate;
        if (caps[i] && mixed) v += v > 0 ? kCaps : -kCaps;
        for (std::size_t back = 0; back < 3; ++back) {
            if (i <= back) break;
            const std::size_t j = i - (back + 1);
            if (lex.count(low[j])) continue;
            double s = 0;
            const auto b = boost.find(low[j]);
            if (b != boost.end()) {
                s = v < 0 ? -b->second : b->second;
                if (caps[j] && mixed) s += v > 0 ? kCaps : -kCaps;
            }
            if (back == 1) s *= 0.95;
            if (back == 2) s *= 0.9;
            v += s;
            if (back == 0) {
                if (negation(low[i - 1])) v *= kNegate;
            } else if (back == 1) {
                if (low[i - 2] == "never" && (low[i - 1] == "so" || low[i - 1] == "this")) v *= 1.25;
                else if (low[i - 2] == "without" && low[i - 1] == "doubt") {}
                else if (negation(low[i - 2])) v *= kNegate;
            } else {
                if ((low[i - 3] == "never" && (low[i - 2] == "so" || low[i - 2] == "this")) || low[i - 1] == "so" ||
                    low[i - 1] == "this")
                    v *= 1.25;
                else if (low[i - 3] == "without" && (low[i - 2] == "doubt" || low[i - 1] == "doubt")) {}
                else if (negation(low[i - 3])) v *= kNegate;

                // idioms
                const std::string one = low[i - 1] + " " + low[i], two_one = low[i - 2] + " " + one,
                                  two = low[i - 2] + " " + low[i - 1], three_two_one = low[i - 3] + " " + two,
                                  three = low[i - 3] + " " + low[i - 2];
                for (const std::string* s2 : {&one, &two_one, &two, &three_two_one, &three}) {
                    const auto it = special().find(*s2);
                    if (it != special().end()) {
                        v = it->second;
                        break;
                    }
                }
                if (n - 1 > i) {
                    const auto it = special().find(low[i] + " " + low[i + 1]);
                    if (it != special().end()) v = it->second;
                }
                if (n - 1 > i + 1) {
                    const auto it = special().find(low[i] + " " + low[i + 1] + " " + low[i + 2]);
                    if (it != special().end()) v = it->second;
                }
                for (const std::string* s2 : {&three_two_one, &three, &two}) {
                    const auto it = boost.find(*s2);
                    if (it != boost.end()) v += it->second;
                }
            }
        }
        if (i > 1 && !lex.count(low[i - 1]) && low[i - 1] == "least") {
            if (low[i - 2] != "at" && low[i - 2] != "very") v *= kNegate;
        } else if (i > 0 && !lex.count(low[i - 1]) && low[i - 1] == "least") {
            v *= kNegate;
        }
        values.push_back(v);
    }

    const auto but = std::find(low.begin(), low.end(), "but");
    if (but != low.end()) {
        const auto at = static_cast<std::size_t>(but - low.begin());
        // The original changes the first element equal to each value in turn, not the element it is looking at.
        for (std::size_t k = 0; k < values.size(); ++k) {
            const double s = values[k];
            std::size_t i = 0;
            while (values[i] != s) ++i;
            if (i < at) values[i] = s * 0.5;
            else if (i > at) values[i] = s * 1.5;
        }
    }

    double sum = 0;
    for (double v : values) sum += v;
    const auto marks = [&](char c) { return std::count(text.begin(), text.end(), c); };
    double emphasis = static_cast<double>(std::min<std::ptrdiff_t>(marks('!'), 4)) * 0.292;
    const auto questions = marks('?');
    if (questions > 1) emphasis += questions <= 3 ? static_cast<double>(questions) * 0.18 : 0.96;
    if (sum > 0) sum += emphasis;
    else if (sum < 0) sum -= emphasis;
    out.compound = std::max(-1.0, std::min(1.0, sum / std::sqrt(sum * sum + 15)));
    double positive = 0, negative = 0, neutral = 0;
    for (double v : values) {
        if (v > 0) positive += v + 1;
        else if (v < 0) negative += v - 1;
        else neutral += 1;
    }
    if (positive > std::fabs(negative)) positive += emphasis;
    else if (positive < std::fabs(negative)) negative -= emphasis;
    const double total = positive + std::fabs(negative) + neutral;
    out.positive = std::fabs(positive / total);
    out.negative = std::fabs(negative / total);
    out.neutral = std::fabs(neutral / total);
    out.scored = true;
    return out;
}

}  // namespace

Sentiment sentiment(const std::string& text, bool whole) {
    if (whole) return score(text);
    std::vector<Piece> pieces;
    split(text, true, pieces);
    std::vector<std::size_t> starts;
    for (const Piece& p : pieces)
        if (p.starts_sentence) starts.push_back(p.start);
    Sentiment sum;
    double n = 0;
    for (std::size_t i = 0; i < starts.size(); ++i) {
        const std::size_t end = i + 1 < starts.size() ? starts[i + 1] : text.size();
        const Sentiment s = score(text.substr(starts[i], end - starts[i]));
        if (!s.scored) continue;
        sum.compound += s.compound;
        sum.positive += s.positive;
        sum.neutral += s.neutral;
        sum.negative += s.negative;
        n += 1;
    }
    if (n > 0) {
        sum.compound /= n;
        sum.positive /= n;
        sum.neutral /= n;
        sum.negative /= n;
        sum.scored = true;
    }
    return sum;
}

const std::unordered_map<std::string, int>& english_shifters() {
    static const std::unordered_map<std::string, int> list = [] {
        std::unordered_map<std::string, int> out;
        const char* groups[4] = {
            "not no never none nobody nothing neither nor cannot can't don't doesn't didn't isn't aren't wasn't weren't "
            "won't wouldn't shouldn't couldn't haven't hasn't hadn't mustn't needn't ain't without hardly",
            "very really extremely absolutely completely totally highly incredibly especially particularly deeply "
            "truly so too most more certainly definitely enormously exceedingly remarkably seriously utterly "
            "tremendously hugely massively purely quite",
            "slightly somewhat barely rarely seldom scarcely partly partially marginally mildly faintly little few "
            "almost fairly rather sort-of kind-of sortof kindof",
            "but however although though whereas yet nevertheless nonetheless"};
        for (int g = 0; g < 4; ++g) {
            std::string word;
            for (const char* c = groups[g];; ++c) {
                if (*c == ' ' || !*c) {
                    out[word] = g + 1;
                    word.clear();
                    if (!*c) break;
                } else
                    word += *c;
            }
        }
        return out;
    }();
    return list;
}

std::vector<SentenceScore> shifted_sentiment(const std::string& text, const ShiftOptions& o) {
    std::vector<Piece> pieces;
    split(text, true, pieces);
    std::vector<SentenceScore> out;
    std::vector<std::string> words;  // of one sentence; "," stands for a pause
    std::size_t begin = 0, end = 0;
    auto finish = [&] {
        const std::size_t n = words.size();
        std::size_t counted = 0;
        for (const auto& w : words) counted += w != ",";
        if (!counted) {
            words.clear();
            return;
        }
        // scored words and phrases, longest first
        std::vector<std::pair<std::size_t, std::size_t>> hits;  // first word, length
        std::vector<double> value;
        for (std::size_t i = 0; i < n;) {
            std::size_t used = 0;
            double v = 0;
            std::string phrase;
            for (std::size_t len = 1; len <= o.longest && i + len <= n && words[i + len - 1] != ","; ++len) {
                phrase += (len > 1 ? " " : "") + words[i + len - 1];
                const auto it = o.polarity.find(phrase);
                if (it != o.polarity.end()) used = len, v = it->second;
            }
            if (used) hits.push_back({i, used}), value.push_back(v);
            i += used ? used : 1;
        }
        double total = 0;
        for (std::size_t h = 0; h < hits.size(); ++h) {
            const std::size_t at = hits[h].first, last = at + hits[h].second - 1;
            // As sentimentr: a pause, where there is one, bounds the words looked at instead of before() and after()
            std::size_t low = at > o.before ? at - o.before : 0, high = std::min(n - 1, last + o.after);
            for (std::size_t k = 0; k < at; ++k)
                if (words[k] == ",") low = k + 1;
            for (std::size_t k = last + 1; k < n; ++k)
                if (words[k] == ",") {
                    high = k - 1;
                    break;
                }
            double negators = 0, amplifiers = 0, weakeners = 0, before_but = 0, after_but = 0;
            for (std::size_t k = low; k <= high; ++k) {
                if (k >= at && k <= last) continue;
                const auto it = o.shifter.find(words[k]);
                if (it == o.shifter.end()) continue;
                if (it->second == 1) ++negators;
                else if (it->second == 2) ++amplifiers;
                else if (it->second == 3) ++weakeners;
                else if (k < at) ++before_but;
                else ++after_but;
            }
            const bool flipped = static_cast<long>(negators) % 2 == 1;
            // As sentimentr computes it: an adversative in front adds 1 and its weight per occurrence; else one behind
            // takes the word away. De-amplification stops short of doing that entirely.
            const bool contrast = o.adversative > 0;
            const double up = (flipped ? 0 : o.amplifier * amplifiers) +
                              (contrast && before_but > 0 ? 1 + o.adversative * before_but : 0);
            const double down = std::max(-0.999, -o.amplifier * ((flipped ? amplifiers : 0) + weakeners) -
                                                     (contrast && !before_but && after_but > 0 ? 1 : 0));
            total += (1 + up + down) * value[h] * (flipped ? -1 : 1);
        }
        out.push_back({begin, end - begin, counted, total / std::sqrt(static_cast<double>(counted))});
        words.clear();
    };
    for (const Piece& p : pieces) {
        if (p.starts_sentence) finish();
        if (p.kind == Kind::word) {
            if (words.empty()) begin = p.start;
            std::string w = lowercase(text.substr(p.start, p.length));
            std::string plain;
            for (std::size_t i = 0; i < w.size(); ++i) {
                if (w.compare(i, 3, "\xE2\x80\x99") == 0) plain += '\'', i += 2;
                else if (w[i] != '-') plain += w[i];
            }
            words.push_back(plain);
        } else if (p.kind == Kind::punct) {
            const std::string mark = text.substr(p.start, p.length);
            if (mark == "," || mark == ";" || mark == ":") words.push_back(",");
        }
        if (!words.empty()) end = p.start + p.length;
    }
    finish();
    return out;
}

}  // namespace tx
