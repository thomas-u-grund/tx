#include "tx/analysis.hpp"

#include <algorithm>
#include <cctype>
#include <cmath>
#include <limits>
#include <numeric>
#include <regex>
#include <stdexcept>
#include <unordered_map>

#include "tx/lemma.hpp"
#include "tx/udlemma.hpp"
#include "tx/stem.hpp"
#include "utf8proc.h"

namespace tx {
namespace {

Column text_column(const char* name) {
    Column c;
    c.name = name;
    c.is_text = true;
    return c;
}

Column number_column(const char* name) {
    Column c;
    c.name = name;
    return c;
}

bool has_option(const std::string& options, const char* word) {
    return (" " + options + " ").find(std::string(" ") + word + " ") != std::string::npos;
}

bool wildcard(const std::string& pattern, const std::string& word) {
    std::size_t p = 0, w = 0, star = std::string::npos, mark = 0;
    while (w < word.size()) {
        if (p < pattern.size() && pattern[p] == '*') {
            star = p++;
            mark = w;
        } else if (p < pattern.size() && (pattern[p] == '?' || pattern[p] == word[w])) {
            // ? stands for one character, which may be several bytes
            if (pattern[p] == '?')
                while (w + 1 < word.size() && (static_cast<unsigned char>(word[w + 1]) & 0xC0) == 0x80) ++w;
            ++p;
            ++w;
        } else if (star != std::string::npos) {
            p = star + 1;
            w = ++mark;
        } else {
            return false;
        }
    }
    while (p < pattern.size() && pattern[p] == '*') ++p;
    return p == pattern.size();
}

// White space runs become one space.
std::string squeeze(const std::string& s) {
    std::string out;
    bool space = false;
    for (unsigned char c : s) {
        if (c == ' ' || (c >= 9 && c <= 13) || c == 0) {
            space = true;
            continue;
        }
        if (space && !out.empty()) out += ' ';
        space = false;
        out += static_cast<char>(c);
    }
    return out;
}

bool continuation(char c) { return (static_cast<unsigned char>(c) & 0xC0) == 0x80; }

}  // namespace

Table frequencies(const Dtm& m, const std::vector<int>& group, const std::vector<std::string>& names,
                  bool by_docfreq) {
    const std::size_t groups = names.empty() ? 1 : names.size(), v = m.terms.size();
    std::vector<std::vector<std::size_t>> members(groups);
    for (std::size_t d = 0; d < m.docs.ids.size(); ++d) {
        const int g = names.empty() ? 0 : group[d];
        if (g >= 0) members[g].push_back(d);
    }
    Table t;
    Column by = text_column("group"), term = text_column("term"), count = number_column("count"),
           docfreq = number_column("docfreq"), rank = number_column("rank");
    std::vector<double> total(v, 0), df(v, 0);
    std::vector<std::uint32_t> present;
    for (std::size_t g = 0; g < groups; ++g) {
        present.clear();
        for (std::size_t d : members[g])
            for (std::uint64_t i = m.first[d]; i < m.first[d + 1]; ++i) {
                const std::uint32_t w = m.term[i];
                if (!df[w]) present.push_back(w);
                total[w] += m.count[i];
                df[w] += 1;
            }
        const auto& main = by_docfreq ? df : total;
        const auto& other = by_docfreq ? total : df;
        std::sort(present.begin(), present.end(), [&](std::uint32_t a, std::uint32_t b) {
            if (main[a] != main[b]) return main[a] > main[b];
            if (other[a] != other[b]) return other[a] > other[b];
            return m.terms[a] < m.terms[b];
        });
        double position = 0;
        for (std::size_t i = 0; i < present.size(); ++i) {
            const std::uint32_t w = present[i];
            // equal values share the rank
            if (!i || main[w] != main[present[i - 1]]) position = static_cast<double>(i + 1);
            if (!names.empty()) by.text.push_back(names[g]);
            term.text.push_back(m.terms[w]);
            count.number.push_back(total[w]);
            docfreq.number.push_back(df[w]);
            rank.number.push_back(position);
        }
        for (std::uint32_t w : present) total[w] = df[w] = 0;
    }
    t.rows = term.text.size();
    if (!names.empty()) t.columns.push_back(std::move(by));
    for (Column* c : {&term, &count, &docfreq, &rank}) t.columns.push_back(std::move(*c));
    return t;
}

Keyness keyness(const Dtm& m, const std::vector<int>& side, bool chi2, std::uint64_t min_count) {
    const std::size_t v = m.terms.size();
    std::vector<double> in(v, 0), out(v, 0);
    double total_in = 0, total_out = 0;
    Keyness k;
    for (std::size_t d = 0; d < m.docs.ids.size(); ++d) {
        if (side[d] < 0) {
            ++k.left_out;
            continue;
        }
        ++(side[d] ? k.target : k.reference);
        for (std::uint64_t i = m.first[d]; i < m.first[d + 1]; ++i) {
            (side[d] ? in : out)[m.term[i]] += m.count[i];
            (side[d] ? total_in : total_out) += m.count[i];
        }
    }
    const double n = total_in + total_out, missing = std::numeric_limits<double>::quiet_NaN();
    std::vector<double> stat(v, missing);
    std::vector<std::uint32_t> order;
    for (std::uint32_t w = 0; w < v; ++w) {
        const double a = in[w], b = out[w];
        if (a + b < static_cast<double>(std::max<std::uint64_t>(min_count, 1))) continue;
        order.push_back(w);
        const double c = total_in - a, d = total_out - b;
        const double margins = (a + b) * (c + d) * (a + c) * (b + d);
        if (margins <= 0) continue;
        const double sign = a * d - b * c >= 0 ? 1.0 : -1.0;
        double observed[4] = {a, b, c, d};
        const double expected[4] = {(a + b) * (a + c) / n, (a + b) * (b + d) / n, (c + d) * (a + c) / n,
                                    (c + d) * (b + d) / n};
        // Yates' continuity correction, for small expected counts only (as quanteda does)
        if (*std::min_element(expected, expected + 4) < 5)
            for (int i = 0; i < 4; ++i) {
                const double gap = expected[i] - observed[i];
                observed[i] += std::max(-0.5, std::min(0.5, gap));
            }
        double sum = 0;
        for (int i = 0; i < 4; ++i)
            if (chi2)
                sum += (observed[i] - expected[i]) * (observed[i] - expected[i]) / expected[i];
            else if (observed[i] > 0)
                sum += 2 * observed[i] * std::log(observed[i] / expected[i]);
        stat[w] = sign * sum;
    }
    std::stable_sort(order.begin(), order.end(), [&](std::uint32_t x, std::uint32_t y) {
        const bool mx = std::isnan(stat[x]), my = std::isnan(stat[y]);
        if (mx || my) return !mx && my;
        return stat[x] > stat[y];
    });
    Column term = text_column("term"), s = number_column("stat"), p = number_column("p"),
           ratio = number_column("logratio"), nt = number_column("n_target"), nr = number_column("n_reference");
    for (std::uint32_t w : order) {
        term.text.push_back(m.terms[w]);
        s.number.push_back(stat[w]);
        p.number.push_back(std::isnan(stat[w]) ? missing : std::erfc(std::sqrt(std::fabs(stat[w]) / 2)));
        // log2 of the ratio of relative frequencies, a zero count taken as a half
        ratio.number.push_back(total_in > 0 && total_out > 0
                                   ? std::log2((std::max(in[w], 0.5) / total_in) / (std::max(out[w], 0.5) / total_out))
                                   : missing);
        nt.number.push_back(in[w]);
        nr.number.push_back(out[w]);
    }
    k.table.rows = order.size();
    for (Column* c : {&term, &s, &p, &ratio, &nt, &nr}) k.table.columns.push_back(std::move(*c));
    return k;
}

Table collocations(const Tokens& t, std::uint64_t min_count) {
    std::unordered_map<std::uint64_t, double> pairs;
    std::vector<double> first(t.types.size(), 0), second(t.types.size(), 0);
    double total = 0;
    for (std::size_t d = 0; d + 1 < t.first.size(); ++d)
        for (std::uint64_t i = t.first[d]; i + 1 < t.first[d + 1]; ++i) {
            const std::uint32_t a = t.type[i], b = t.type[i + 1];
            if (a == kGap || b == kGap || t.sentence[i] != t.sentence[i + 1]) continue;
            ++pairs[(static_cast<std::uint64_t>(a) << 32) | b];
            ++first[a], ++second[b], ++total;
        }
    struct Row {
        std::uint32_t a, b;
        double count, lambda, z, pmi, g2, phi, forward, backward;
    };
    std::vector<Row> rows;
    for (const auto& pair : pairs) {
        if (pair.second < static_cast<double>(min_count)) continue;
        const auto a = static_cast<std::uint32_t>(pair.first >> 32), b = static_cast<std::uint32_t>(pair.first);
        const double n11 = pair.second, n10 = first[a] - n11, n01 = second[b] - n11, n00 = total - n11 - n10 - n01;
        const double lambda = std::log((n11 + .5) * (n00 + .5) / ((n10 + .5) * (n01 + .5)));
        const double se = std::sqrt(1 / (n11 + .5) + 1 / (n10 + .5) + 1 / (n01 + .5) + 1 / (n00 + .5));
        double g2 = 0;
        const double seen[4] = {n11, n10, n01, n00};
        const double expected[4] = {first[a] * second[b] / total, first[a] * (total - second[b]) / total,
                                    (total - first[a]) * second[b] / total, (total - first[a]) * (total - second[b]) / total};
        for (int i = 0; i < 4; ++i)
            if (seen[i] > 0) g2 += 2 * seen[i] * std::log(seen[i] / expected[i]);
        // phi is the correlation of "the first word is a" with "the second word is b"; delta P (Ellis 2006, Gries
        // 2013) is how much one word raises the probability of the other. A margin of zero leaves them undefined.
        const double none = std::numeric_limits<double>::quiet_NaN();
        const double row1 = n11 + n10, row0 = n01 + n00, col1 = n11 + n01, col0 = n10 + n00;
        const double margins = std::sqrt(row1 * row0) * std::sqrt(col1 * col0);
        const double phi = margins > 0 ? (n11 * n00 - n10 * n01) / margins : none;
        const double forward = row1 > 0 && row0 > 0 ? n11 / row1 - n01 / row0 : none;
        const double backward = col1 > 0 && col0 > 0 ? n11 / col1 - n10 / col0 : none;
        rows.push_back({a, b, n11, lambda, lambda / se, std::log2(n11 / expected[0]), g2, phi, forward, backward});
    }
    std::sort(rows.begin(), rows.end(), [&](const Row& x, const Row& y) {
        if (x.z != y.z) return x.z > y.z;
        if (t.types[x.a] != t.types[y.a]) return t.types[x.a] < t.types[y.a];
        return t.types[x.b] < t.types[y.b];
    });
    Column term = text_column("term"), count = number_column("count"), lambda = number_column("lambda"),
           z = number_column("z"), pmi = number_column("pmi"), g2 = number_column("g2"), phi = number_column("phi"),
           forward = number_column("dpforward"), backward = number_column("dpbackward");
    for (const Row& r : rows) {
        term.text.push_back(t.types[r.a] + " " + t.types[r.b]);
        count.number.push_back(r.count);
        lambda.number.push_back(r.lambda);
        z.number.push_back(r.z);
        pmi.number.push_back(r.pmi);
        g2.number.push_back(r.g2);
        phi.number.push_back(r.phi);
        forward.number.push_back(r.forward);
        backward.number.push_back(r.backward);
    }
    Table out;
    out.rows = rows.size();
    for (Column* c : {&term, &count, &lambda, &z, &pmi, &g2, &phi, &forward, &backward}) out.columns.push_back(std::move(*c));
    return out;
}

Table word_correlations(const Dtm& m, const std::string& term) {
    const auto at = std::find(m.terms.begin(), m.terms.end(), term);
    if (at == m.terms.end()) throw std::invalid_argument("\"" + term + "\" is not a term of the matrix");
    const auto wanted = static_cast<std::uint32_t>(at - m.terms.begin());
    const std::size_t docs = m.docs.ids.size(), v = m.terms.size();
    std::vector<double> x(docs, 0), sum(v, 0), squares(v, 0), cross(v, 0);
    for (std::size_t d = 0; d < docs; ++d)
        for (std::uint64_t i = m.first[d]; i < m.first[d + 1]; ++i)
            if (m.term[i] == wanted) x[d] = m.count[i];
    for (std::size_t d = 0; d < docs; ++d)
        for (std::uint64_t i = m.first[d]; i < m.first[d + 1]; ++i) {
            const double c = m.count[i];
            sum[m.term[i]] += c, squares[m.term[i]] += c * c, cross[m.term[i]] += c * x[d];
        }
    const double n = static_cast<double>(docs);
    std::vector<double> r(v, std::numeric_limits<double>::quiet_NaN());
    std::vector<std::uint32_t> order;
    for (std::uint32_t w = 0; w < v; ++w) {
        const double mine = squares[w] - sum[w] * sum[w] / n, theirs = squares[wanted] - sum[wanted] * sum[wanted] / n;
        if (w == wanted || !(mine > 0 && theirs > 0)) continue;
        r[w] = (cross[w] - sum[w] * sum[wanted] / n) / std::sqrt(mine * theirs);
        order.push_back(w);
    }
    std::stable_sort(order.begin(), order.end(), [&](std::uint32_t a, std::uint32_t b) { return r[a] > r[b]; });
    Column word = text_column("term"), value = number_column("correlation"), count = number_column("count");
    for (std::uint32_t w : order) {
        word.text.push_back(m.terms[w]);
        value.number.push_back(r[w]);
        count.number.push_back(sum[w]);
    }
    Table out;
    out.rows = order.size();
    for (Column* c : {&word, &value, &count}) out.columns.push_back(std::move(*c));
    return out;
}

Matcher::Matcher(const Tokens& t)
    : t_(t), lower_(has_option(t.options, "lower=1")), stem_(has_option(t.options, "stem=1")), lemma_(has_option(t.options, "lemma=1")) {
    const std::size_t at = t.options.find("language=");
    if (at != std::string::npos) language_ = t.options.substr(at + 9, t.options.find(' ', at) - at - 9);
    if (!has_option(t.options, "ngrams=1"))
        throw std::invalid_argument("this needs tokens made without ngrams()");
    for (std::uint32_t w = 0; w < t.types.size(); ++w) index_.emplace(t.types[w], w);
}

std::vector<std::string> Matcher::words(const std::string& pattern) const {
    std::vector<std::string> out;
    for (std::size_t i = 0; i < pattern.size();) {
        std::size_t j = pattern.find(' ', i);
        if (j == std::string::npos) j = pattern.size();
        if (j > i) {
            std::string word = pattern.substr(i, j - i);
            for (std::size_t at; (at = word.find("\xE2\x80\x99")) != std::string::npos;) word.replace(at, 3, "'");
            if (lower_) word = lowercase(word);
            if (stem_ && word.find_first_of("*?") == std::string::npos) word = Stemmer(language_)(word);
            if (lemma_ && word.find_first_of("*?") == std::string::npos)
                word = language_.empty() || language_ == "english" ? lemma(word) : udlemma::lemma_of(language_, word);
            out.push_back(word);
        }
        i = j + 1;
    }
    return out;
}

std::vector<std::uint32_t> Matcher::types(const std::string& word) const {
    std::vector<std::uint32_t> out;
    if (word.find_first_of("*?") == std::string::npos) {
        const auto it = index_.find(word);
        if (it != index_.end()) out.push_back(it->second);
        return out;
    }
    // only types that begin with the literal part can match
    const std::string head = word.substr(0, word.find_first_of("*?"));
    for (std::uint32_t w = 0; w < t_.types.size(); ++w)
        if (t_.types[w].compare(0, head.size(), head) == 0 && wildcard(word, t_.types[w])) out.push_back(w);
    return out;
}

std::vector<Kwic> find(const Tokens& t, const std::string& pattern, bool regex) {
    const Matcher matcher(t);
    const bool lower = has_option(t.options, "lower=1");
    std::vector<std::vector<char>> wanted;  // for each word of the pattern, which types match it
    if (regex) {
        std::regex re;
        try {
            re.assign(pattern, lower ? std::regex::ECMAScript | std::regex::icase : std::regex::ECMAScript);
        } catch (const std::regex_error&) {
            throw std::invalid_argument("not a valid regular expression");
        }
        wanted.emplace_back(t.types.size(), 0);
        for (std::size_t w = 0; w < t.types.size(); ++w)
            // very long tokens could exhaust the matcher's stack
            wanted[0][w] = t.types[w].size() <= 1000 && std::regex_match(t.types[w], re);
    } else {
        for (const std::string& word : matcher.words(pattern)) {
            wanted.emplace_back(t.types.size(), 0);
            for (std::uint32_t w : matcher.types(word)) wanted.back()[w] = 1;
        }
    }
    if (wanted.empty()) throw std::invalid_argument("the pattern is empty");
    std::vector<Kwic> hits;
    const std::size_t m = wanted.size();
    for (std::size_t d = 0; d < t.docs.ids.size(); ++d)
        for (std::uint64_t i = t.first[d]; i + m <= t.first[d + 1]; ++i) {
            std::size_t k = 0;
            while (k < m && t.type[i + k] != kGap && wanted[k][t.type[i + k]]) ++k;
            if (k == m) hits.push_back({d, static_cast<std::size_t>(i), static_cast<std::uint32_t>(m)});
        }
    return hits;
}

void context(const Tokens& t, const Kwic& hit, const std::string& text, int window, std::size_t max_bytes,
             std::string& left, std::string& keyword, std::string& right, std::vector<Piece>& pieces) {
    if (pieces.empty()) split(text, !has_option(t.options, "hyphens=0"), pieces);
    auto end_of = [&](std::size_t i) -> std::size_t {  // byte after the token
        const auto it = std::lower_bound(pieces.begin(), pieces.end(), t.start[i],
                                         [](const Piece& p, std::uint32_t at) { return p.start < at; });
        if (it == pieces.end() || it->start != t.start[i]) throw std::runtime_error("tokens do not fit the text");
        return it->start + it->length;
    };
    const std::size_t lo = static_cast<std::size_t>(t.first[hit.doc]);
    const std::size_t hi = static_cast<std::size_t>(t.first[hit.doc + 1]) - 1;
    const std::size_t last = hit.token + hit.length - 1, w = static_cast<std::size_t>(window);
    const std::size_t from = hit.token - std::min(w, hit.token - lo), to = last + std::min(w, hi - last);
    const std::size_t begin = t.start[hit.token], end = end_of(last);
    left = squeeze(text.substr(t.start[from], begin - t.start[from]));
    keyword = squeeze(text.substr(begin, end - begin));
    right = to > last ? squeeze(text.substr(end, end_of(to) - end)) : std::string();
    if (left.size() > max_bytes) {
        std::size_t cut = left.size() - max_bytes;
        while (cut < left.size() && continuation(left[cut])) ++cut;
        left.erase(0, cut);
    }
    for (std::string* s : {&keyword, &right})
        if (s->size() > max_bytes) {
            std::size_t cut = max_bytes;
            while (cut > 0 && continuation((*s)[cut])) --cut;
            s->resize(cut);
        }
}

// Vowel groups, less the usual silent endings.
int syllables_by_rule(const std::string& word) {
    std::string w;
    for (char c : word)
        if (c >= 'a' && c <= 'z') w += c;
        else if (c >= 'A' && c <= 'Z') w += static_cast<char>(c + 32);
    if (w.size() <= 3) return 1;
    auto vowel = [&](std::size_t i) {
        const char c = w[i];
        if (c == 'y') return i > 0;
        return c == 'a' || c == 'e' || c == 'i' || c == 'o' || c == 'u';
    };
    int n = 0;
    for (std::size_t i = 0; i < w.size(); ++i)
        if (vowel(i) && (!i || !vowel(i - 1))) ++n;
    auto ends = [&](const char* s) {
        const std::string e = s;
        return w.size() >= e.size() && w.compare(w.size() - e.size(), e.size(), e) == 0;
    };
    const std::size_t L = w.size();
    if (ends("e") && !vowel(L - 2) && !(ends("le") && !vowel(L - 3))) --n;           // make, but table
    else if (ends("ed") && !vowel(L - 3) && w[L - 3] != 't' && w[L - 3] != 'd') --n;  // jumped, but wanted
    else if (ends("es") && !vowel(L - 3) && w[L - 3] != 's' && w[L - 3] != 'x' && w[L - 3] != 'z' &&
             w[L - 3] != 'c' && w[L - 3] != 'g' && !ends("ches") && !ends("shes") && !ends("les"))
        --n;                                                                        // makes, but boxes
    // two vowels that are usually said apart
    for (const char* two : {"ia", "uo", "eo"})
        for (std::size_t at = w.find(two); at != std::string::npos; at = w.find(two, at + 2)) {
            const bool soft = at > 0 && (w[at - 1] == 't' || w[at - 1] == 'c' || w[at - 1] == 's');
            if (!soft) ++n;
        }
    return std::max(n, 1);
}

namespace {

struct Exception {
    const char* word;
    int syllables;
};
const Exception kExceptions[] = {
#include "syllables_en.inc"
};

// -1 if the rule is right for this word as far as the dictionary knows.
int listed(const std::string& word) {
    const auto* end = std::end(kExceptions);
    const auto* it = std::lower_bound(std::begin(kExceptions), end, word,
                                      [](const Exception& e, const std::string& w) { return w.compare(e.word) > 0; });
    return it != end && word == it->word ? it->syllables : -1;
}

}  // namespace

int syllables(const std::string& word) {
    std::string w = lowercase(word);
    for (std::size_t at; (at = w.find("\xE2\x80\x99")) != std::string::npos;) w.replace(at, 3, "'");
    const int known = listed(w);
    if (known > 0) return known;
    if (w.find('-') == std::string::npos) return syllables_by_rule(w);
    int sum = 0;
    for (std::size_t i = 0; i < w.size();) {
        std::size_t j = w.find('-', i);
        if (j == std::string::npos) j = w.size();
        if (j > i) sum += syllables(w.substr(i, j - i));
        i = j + 1;
    }
    return std::max(sum, 1);
}

namespace {

// McCarthy and Jarvis (2010). A factor is a run of words whose share of different words has just fallen to 0.72;
// what is left at the end counts in proportion to how far it has fallen. Returns words per factor.
double one_way_mtld(const std::vector<std::uint32_t>& id, std::size_t types, bool backwards) {
    constexpr double kThreshold = .72;
    std::vector<std::size_t> seen(types, 0);
    std::size_t factor = 1, count = 0, different = 0;
    double factors = 0;
    for (std::size_t i = 0; i < id.size(); ++i) {
        const std::uint32_t w = id[backwards ? id.size() - 1 - i : i];
        ++count;
        if (seen[w] != factor) seen[w] = factor, ++different;
        if (static_cast<double>(different) / count < kThreshold) ++factors, ++factor, count = 0, different = 0;
    }
    if (count) factors += (1 - static_cast<double>(different) / count) / (1 - kThreshold);
    return factors > 0 ? id.size() / factors : std::numeric_limits<double>::quiet_NaN();
}

}  // namespace

void reading_words(const std::string& text, std::vector<std::string>& words, double& sentences) {
    std::vector<Piece> pieces;
    split(text, true, pieces);
    words.clear();
    sentences = 0;
    bool open = false;  // the current sentence has a word
    for (const Piece& p : pieces) {
        if (p.starts_sentence) open = false;
        if (p.kind != Kind::word && p.kind != Kind::number) continue;
        if (!open) ++sentences;
        open = true;
        words.push_back(lowercase(text.substr(p.start, p.length)));
    }
}

Stats describe(const std::vector<std::string>& words, double sentences, int window,
               const std::unordered_set<std::string>* familiar) {
    Stats s;
    s.words = static_cast<double>(words.size());
    s.sentences = sentences;
    s.has_words = !words.empty();
    std::unordered_map<std::string, std::uint32_t> ids;
    std::vector<std::uint32_t> id;
    id.reserve(words.size());
    for (const auto& w : words) {
        id.push_back(ids.emplace(w, static_cast<std::uint32_t>(ids.size())).first->second);
        const bool number = !w.empty() && w[0] >= '0' && w[0] <= '9';
        s.syllables += number ? 1 : syllables(w);
    }
    s.types = static_cast<double>(ids.size());
    if (words.empty()) return s;
    std::size_t latin = 0, other = 0;
    for (const auto& w : words) {
        const auto* p = reinterpret_cast<const utf8proc_uint8_t*>(w.data());
        for (std::size_t i = 0; i < w.size();) {
            utf8proc_int32_t cp = 0;
            const auto n = utf8proc_iterate(p + i, static_cast<utf8proc_ssize_t>(w.size() - i), &cp);
            if (n <= 0) break;
            i += static_cast<std::size_t>(n);
            const auto kind = utf8proc_category(cp);
            if (kind < UTF8PROC_CATEGORY_LU || kind > UTF8PROC_CATEGORY_LO) continue;
            ++(cp < 0x250 || (cp >= 0x1E00 && cp < 0x1F00) || (cp >= 0xFF21 && cp < 0xFF5B) ? latin : other);
        }
    }
    s.latin = other <= latin;
    const std::size_t n = id.size(), size = std::min(n, static_cast<std::size_t>(window));
    std::vector<std::uint32_t> in(ids.size(), 0);
    std::size_t distinct = 0;
    double sum = 0;
    for (std::size_t i = 0; i < n; ++i) {
        if (!in[id[i]]++) ++distinct;
        if (i >= size && !--in[id[i - size]]) --distinct;
        if (i + 1 >= size) sum += static_cast<double>(distinct) / size;
    }
    s.mattr = sum / (n - size + 1);

    std::vector<double> count(ids.size(), 0);
    for (std::uint32_t w : id) ++count[w];
    const double total = static_cast<double>(n);
    for (double f : count) {
        s.hapax += f == 1;
        s.squares += f * f;
        s.entropy -= f / total * std::log2(f / total);
    }
    for (const auto& w : words) {
        std::size_t letters = 0;
        for (unsigned char c : w)
            letters += c >= 0x80 ? (c & 0xC0) != 0x80 && c != 0xE2 : std::isalnum(c) != 0;
        s.letters += letters;
        s.long_words += letters > 6;
        const bool number = w[0] >= '0' && w[0] <= '9';
        const int k = number ? 1 : syllables(w);
        s.polysyllables += k >= 3;
        s.monosyllables += k == 1;
        s.disyllables += k >= 2;
        s.trisyllables += k == 3;
        s.six += letters >= 6;
    }
    // segments of window words; a shorter rest is left out, and a shorter text is one segment
    {
        const std::size_t segment = std::min(n, static_cast<std::size_t>(window)), segments = n / segment;
        std::vector<std::size_t> seen(ids.size(), 0);
        for (std::size_t g = 0; g < segments; ++g) {
            std::size_t different = 0;
            for (std::size_t i = g * segment; i < (g + 1) * segment; ++i)
                if (seen[id[i]] != g + 1) seen[id[i]] = g + 1, ++different;
            s.msttr += static_cast<double>(different) / segment / segments;
        }
    }
    if (familiar) {
        std::vector<char> counted(ids.size(), 0);
        for (std::size_t i = 0; i < n; ++i) {
            if (familiar->count(words[i])) continue;
            ++s.unfamiliar;
            if (!counted[id[i]]) counted[id[i]] = 1, ++s.unfamiliar_types;
        }
    }
    s.mtld = (one_way_mtld(id, ids.size(), false) + one_way_mtld(id, ids.size(), true)) / 2;
    // HD-D (McCarthy and Jarvis 2007): the expected share of different words in a random draw of 42 words
    constexpr double kDraw = 42;
    if (total >= kDraw) {
        for (double f : count) {
            double absent = 1;  // probability that the word is not drawn at all
            for (int k = 0; k < kDraw && absent > 0; ++k) absent *= std::max(0.0, total - f - k) / (total - k);
            s.hdd += (1 - absent) / kDraw;
        }
    } else {
        s.hdd = std::numeric_limits<double>::quiet_NaN();
    }
    return s;
}

}  // namespace tx
