// Translation between the Stata Plugin Interface and the engine. No computation here.
#include <chrono>
#include <algorithm>
#include <cmath>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <exception>
#include <fstream>
#include <sstream>
#include <unordered_map>
#include <map>
#include <numeric>
#include <set>
#include <string>
#include <thread>
#include <vector>

#include "stplugin.h"
#define TX_PLUGIN_NAME "txcore"
#include "../common/spi_util.hpp"
#include "tx/blockmodel.hpp"
#include "tx/normalize.hpp"
#include "tx/decompose.hpp"
#include "tx/embedreg.hpp"
#include "tx/strdist.hpp"
#include "tx/reuse.hpp"
#include "tx/topictree.hpp"
#include "tx/analysis.hpp"
#include "tx/corpus.hpp"
#include "tx/measure.hpp"
#include "tx/network.hpp"
#include "tx/wordvec.hpp"
#include "tx/topicmodel.hpp"
#include "tx/convert.hpp"
#include "tx/scale.hpp"
#include "tx/tsne.hpp"
#include "tx/classify.hpp"
#include "tx/rules.hpp"
#include "tx/language.hpp"
#include "tx/lemma.hpp"
#include "tx/udlemma.hpp"
#include "tx/hyphen.hpp"
#include "tx/names.hpp"
#include "tx/rake.hpp"
#include "tx/parser.hpp"
#include "tx/stem.hpp"
#include "tx/tagger.hpp"
#include "tx/sentiment.hpp"
#include "tx/store.hpp"
#include "tx/topics.hpp"
#include "tx/utf8.hpp"
#include "tx/version.hpp"

namespace {

// Counts documents, blank ones and ones that are not valid UTF-8 in the single string variable passed.
ST_retcode check_request() {
    long long n = 0, empty = 0, bad = 0;
    std::string text;
    for (ST_int j = SF_in1(); j <= SF_in2(); ++j) {
        if (!SF_ifobs(j)) continue;
        if (ST_retcode rc = read_value(1, j, text)) return rc;
        ++n;
        if (tx::blank(text.data(), text.size())) ++empty;
        if (!tx::valid_utf8(text.data(), text.size())) ++bad;
    }
    ST_retcode rc = set_local("tx_keys", "N N_empty N_badutf8");
    if (!rc) rc = set_local("tx_N", std::to_string(n));
    if (!rc) rc = set_local("tx_N_empty", std::to_string(empty));
    if (!rc) rc = set_local("tx_N_badutf8", std::to_string(bad));
    return rc;
}

// Options as name=value words; unknown names are an error.
bool parse(int argc, char* argv[], int from, tx::TokenOptions& o) {
    for (int i = from; i < argc; ++i) {
        const std::string a = argv[i];
        const std::size_t eq = a.find('=');
        if (eq == std::string::npos) return false;
        const std::string key = a.substr(0, eq), value = a.substr(eq + 1);
        const bool on = value == "1";
        if (key == "lower") o.lower = on;
        else if (key == "punct") o.punct = on;
        else if (key == "numbers") o.numbers = on;
        else if (key == "urls") o.urls = on;
        else if (key == "hyphens") o.hyphens = on;
        else if (key == "stem") o.stem = on;
        else if (key == "lemma") o.lemma = on;
        else if (key == "language") {
            if (!tx::stems(value)) return false;
            o.language = value;
        }
        else if (key == "stopwords") {
            if (const std::vector<std::string>* list = tx::stopwords_of(value)) {
                for (const auto& w : *list) o.stopwords.insert(tx::lowercase(w));
            } else if (value != "none") {
                std::ifstream in(value, std::ios::binary);
                if (!in) return false;
                std::string word;
                while (in >> word) o.stopwords.insert(tx::lowercase(word));
            }
        } else if (key == "ngrams") {
            o.ngrams.clear();
            for (std::size_t p = 0; p < value.size();) {
                std::size_t q = value.find(',', p);
                if (q == std::string::npos) q = value.size();
                const int n = std::atoi(value.substr(p, q - p).c_str());
                if (n < 1 || n > 10) return false;
                o.ngrams.push_back(n);
                p = q + 1;
            }
            if (o.ngrams.empty()) return false;
        } else if (key == "minlength") {
            o.min_length = std::strtoull(value.c_str(), nullptr, 10);
        } else if (key == "maxlength") {
            o.max_length = std::strtoull(value.c_str(), nullptr, 10);
        } else if (key == "characters") {
            o.characters = std::atoi(value.c_str());
        } else if (key == "skip" || key == "keep" || key == "drop") {
            for (std::size_t p = 0; p < value.size();) {
                std::size_t q = value.find(',', p);
                if (q == std::string::npos) q = value.size();
                const std::string part = value.substr(p, q - p);
                if (key == "skip") o.skip.push_back(std::atoi(part.c_str()));
                else if (!part.empty()) (key == "keep" ? o.keep : o.drop).push_back(tx::lowercase(part));
                p = q + 1;
            }
        } else if (key == "substitute") {
            std::ifstream in(value, std::ios::binary);
            if (!in) return false;
            auto trimmed = [](const std::string& s) {
                const std::size_t a = s.find_first_not_of(" \t\r"), b = s.find_last_not_of(" \t\r");
                return a == std::string::npos ? std::string() : s.substr(a, b - a + 1);
            };
            for (std::string line; std::getline(in, line);) {
                std::size_t cut = line.find('\t');
                if (cut == std::string::npos) cut = line.find(',');
                if (cut == std::string::npos) continue;
                const std::string from = trimmed(line.substr(0, cut));
                if (!from.empty()) o.substitute[tx::lowercase(from)] = trimmed(line.substr(cut + 1));
            }
        } else if (key == "phrases") {
            std::ifstream in(value, std::ios::binary);
            if (!in) return false;
            for (std::string line; std::getline(in, line);) {
                std::istringstream words(line);
                std::vector<std::string> phrase;
                for (std::string w; words >> w;) phrase.push_back(tx::lowercase(w));
                if (phrase.size() > 1) o.phrases.push_back(std::move(phrase));
            }
        } else if (key != "textvar") {  // recorded with the object, of no use to the tokeniser
            return false;
        }
    }
    return true;
}

std::string joined(int argc, char* argv[], int from) {
    std::string out;
    for (int i = from; i < argc; ++i) out += (out.empty() ? "" : " ") + std::string(argv[i]);
    return out;
}

unsigned threads_from(const char* word) { return static_cast<unsigned>(std::max(1, std::atoi(word))); }

// Reads the selected documents (variables: text, id) in batches and hands each to take().
template <class Take>
ST_retcode read_batches(Take take) {
    constexpr std::size_t kBatch = 32u << 20;
    std::vector<std::string> texts, ids;
    std::size_t bytes = 0;
    std::string text, id;
    for (ST_int j = SF_in1(); j <= SF_in2(); ++j) {
        if (!SF_ifobs(j)) continue;
        ST_retcode rc = read_text(1, j, text);
        if (!rc) rc = read_value(2, j, id);
        if (rc) return rc;
        bytes += text.size();
        texts.push_back(text);
        ids.push_back(id);
        if (bytes >= kBatch) {
            take(texts, ids);
            texts.clear();
            ids.clear();
            bytes = 0;
        }
    }
    take(texts, ids);
    return 0;
}

ST_retcode build(tx::Builder& builder) {
    if (SF_var_is_strl(1)) {
        std::uint64_t total = 0;
        for (ST_int j = SF_in1(); j <= SF_in2(); ++j)
            if (SF_ifobs(j)) total += static_cast<std::uint64_t>(std::max<ST_int>(0, SF_sdatalen(1, j)));
        builder.expect(total);
    }
    return read_batches([&](const std::vector<std::string>& texts, std::vector<std::string>& ids) {
        builder.add(texts, ids);
    });
}

// token <threads> <file> <options...>
ST_retcode token_request(int argc, char* argv[]) {
    tx::TokenOptions o;
    if (argc < 3 || !parse(argc, argv, 3, o)) {
        error("bad tokenising options");
        return 198;
    }
    tx::Builder builder(std::move(o), threads_from(argv[1]), true);
    if (ST_retcode rc = build(builder)) return rc;
    tx::Tokens t = builder.tokens();
    t.options = joined(argc, argv, 3);
    tx::save(t, argv[2]);
    std::size_t tokens = 0;
    for (std::uint32_t w : t.type) tokens += w != tx::kGap;
    return report({{"N_docs", std::to_string(t.docs.ids.size())},
                   {"N_tokens", std::to_string(tokens)},
                   {"N_types", std::to_string(t.types.size())}});
}

// dtm <threads> <file> <tokens file or -> <min term> <min doc> <max doc share> <max terms> <options...>
ST_retcode dtm_request(int argc, char* argv[]) {
    tx::TokenOptions o;
    if (argc < 9 || !parse(argc, argv, 9, o)) {
        error("bad options");
        return 198;
    }
    const auto buckets = static_cast<std::uint32_t>(std::strtoul(argv[8], nullptr, 10));
    tx::Trim limits;
    limits.min_term = std::strtoull(argv[4], nullptr, 10);
    limits.min_doc = std::strtoull(argv[5], nullptr, 10);
    limits.max_doc_share = std::atof(argv[6]);
    limits.max_terms = std::strtoull(argv[7], nullptr, 10);

    tx::Dtm m;
    if (std::strcmp(argv[3], "-") == 0) {
        tx::Builder builder(std::move(o), threads_from(argv[1]), false);
        if (ST_retcode rc = build(builder)) return rc;
        m = builder.counts();
        m.options = joined(argc, argv, 9);
        tx::trim(m, limits);
    } else {
        // Match the selected observations to the stored tokens by identifier, and check the text is unchanged.
        tx::Tokens t;
        tx::load(t, argv[3]);
        std::unordered_map<std::string, std::size_t> where;
        for (std::size_t d = 0; d < t.docs.ids.size(); ++d) where.emplace(t.docs.ids[d], d);
        std::vector<std::size_t> rows;
        std::string text, id;
        for (ST_int j = SF_in1(); j <= SF_in2(); ++j) {
            if (!SF_ifobs(j)) continue;
            ST_retcode rc = read_text(1, j, text);
            if (!rc) rc = read_value(2, j, id);
            if (rc) return rc;
            const auto it = where.find(id);
            if (it == where.end() || t.docs.hashes[it->second] != tx::hash(text)) {
                error("document " + id + " is new or its text has changed since the tokens were made");
                return 459;
            }
            rows.push_back(it->second);
        }
        m = tx::make_dtm(t, rows, limits);
    }
    if (buckets) tx::hash_terms(m, buckets);
    tx::save(m, argv[2]);
    return report({{"N_docs", std::to_string(m.docs.ids.size())},
                   {"N_terms", std::to_string(m.terms.size())},
                   {"N_nonzero", std::to_string(m.term.size())}});
}

// ---- result tables -------------------------------------------------------------------------------------
// A request leaves its table here and reports the column names and widths; the ado file creates a frame of
// that shape and calls "fill".

tx::Table pending;

tx::Column make_column(const char* name, bool is_text) {
    tx::Column c;
    c.name = name;
    c.is_text = is_text;
    return c;
}

std::size_t clipped(const std::string& s, std::size_t limit) {
    if (s.size() <= limit) return s.size();
    std::size_t n = limit;
    while (n > 0 && (static_cast<unsigned char>(s[n]) & 0xC0) == 0x80) --n;
    return n;
}

// A word as it goes into the lists of top words, which reach Stata as macros: a "word" of a megabyte, from text
// without spaces, would make a line longer than Stata allows.
std::string brief(const std::string& word) {
    return word.size() <= 80 ? word : word.substr(0, clipped(word, 80)) + "...";
}

ST_retcode offer(tx::Table table, std::vector<std::pair<std::string, std::string>> results) {
    pending = std::move(table);
    std::string names, widths;
    for (const auto& c : pending.columns) {
        std::size_t width = 0;
        if (c.is_text) {
            width = 1;
            for (const auto& s : c.text) width = std::max(width, clipped(s, 2045));
        }
        names += (names.empty() ? "" : " ") + c.name;
        widths += (widths.empty() ? "" : " ") + std::to_string(width);
    }
    results.push_back({"columns", names});
    results.push_back({"widths", widths});
    results.push_back({"rows", std::to_string(pending.rows)});
    return report(results);
}

// Variables: one per column of the pending table, in order, in a frame with that many observations.
// fill <column> <file>: that column alone, into the one variable given; the table is freed with the last column.
// The variable is a str244 in every row. A longer value is cut there and written whole to the file, as a line
// "observation bytes" followed by the value, for the ado file to put in once the column is a strL. Making the
// variable as wide as the longest value instead takes gigabytes when one word is very long.
constexpr std::size_t kShort = 244;
ST_retcode fill_request(int argc, char* argv[]) {
    const std::size_t only = argc > 1 ? std::strtoull(argv[1], nullptr, 10) : 0;
    std::ofstream longer;
    if (only && argc > 2) {
        longer.open(argv[2], std::ios::binary);
        if (!longer) return 603;
    }
    for (std::size_t c = 0; c < pending.columns.size(); ++c) {
        if (only && c + 1 != only) continue;
        const tx::Column& column = pending.columns[c];
        const ST_int var = static_cast<ST_int>(only ? 1 : c + 1);
        for (std::size_t i = 0; i < pending.rows; ++i) {
            const ST_int obs = static_cast<ST_int>(i + 1);
            if (column.is_text) {
                std::string s = column.text[i].substr(0, clipped(column.text[i], 2045));
                if (longer.is_open() && s.size() > kShort) {
                    longer << obs << ' ' << s.size() << '\n' << s;
                    s.resize(clipped(s, kShort));
                }
                auto b = buffer(s);
                if (SF_sstore(var, obs, b.data())) return 498;
            } else {
                const double x = column.number[i];
                if (SF_vstore(var, obs, std::isfinite(x) ? x : SV_missval)) return 498;
            }
        }
        // the column is in Stata now: large tables are filled one column at a time and need not be held twice
        std::vector<std::string>().swap(pending.columns[c].text);
        std::vector<double>().swap(pending.columns[c].number);
    }
    if (longer.is_open() && !longer.flush()) return 693;
    if (!only || only == pending.columns.size()) pending = tx::Table();
    return 0;
}

// Text typed by the user arrives in a global macro, which spares it all quoting.
std::string global_text(const char* name) {
    std::vector<char> buf(1u << 16, 0);
    auto n = buffer(name);
    SF_macro_use(n.data(), buf.data(), static_cast<ST_int>(buf.size() - 1));
    return buf.data();
}

// Where each document of a stored object is in the data (variables: id, text), checked against its fingerprint.
ST_retcode locate(const tx::Docs& docs, std::vector<ST_int>& obs) {
    std::unordered_map<std::string, ST_int> where;
    std::string id, text;
    for (ST_int j = SF_in1(); j <= SF_in2(); ++j) {
        if (ST_retcode rc = read_value(1, j, id)) return rc;
        where.emplace(id, j);
    }
    for (std::size_t d = 0; d < docs.ids.size(); ++d) {
        const auto it = where.find(docs.ids[d]);
        if (it != where.end())
            if (ST_retcode rc = read_value(2, it->second, text)) return rc;
        if (it == where.end() || tx::hash(text) != docs.hashes[d]) {
            error("document " + docs.ids[d] + " is not in the data or its text has changed");
            return 459;
        }
        obs.push_back(it->second);
    }
    return 0;
}

// freq <dtm> <count|docfreq> <by 0|1>; with by: variables id, text, group number, group label.
ST_retcode freq_request(int argc, char* argv[]) {
    if (argc != 4) return 198;
    tx::Dtm m;
    tx::load(m, argv[1]);
    std::vector<int> group;
    std::vector<std::string> names;
    if (std::strcmp(argv[3], "1") == 0) {
        std::vector<ST_int> obs;
        if (ST_retcode rc = locate(m.docs, obs)) return rc;
        for (ST_int j : obs) {
            double g = 0;
            if (SF_vdata(3, j, &g)) return 498;
            if (SF_is_missing(g) || g < 1) {
                group.push_back(-1);
                continue;
            }
            const auto k = static_cast<std::size_t>(g) - 1;
            if (k >= names.size()) names.resize(k + 1);
            if (names[k].empty())
                if (ST_retcode rc = read_value(4, j, names[k])) return rc;
            group.push_back(static_cast<int>(k));
        }
        if (names.empty()) names.push_back("");
    }
    tx::Table t = tx::frequencies(m, group, names, std::strcmp(argv[2], "docfreq") == 0);
    std::size_t left_out = 0;
    for (int g : group) left_out += g < 0;
    return offer(std::move(t), {{"N_terms", std::to_string(m.terms.size())}, {"N_missing", std::to_string(left_out)}});
}

// keyness <dtm> <chi2|lr> <min count>; variables id, text, side (1 target, 0 reference, missing).
ST_retcode keyness_request(int argc, char* argv[]) {
    if (argc != 4) return 198;
    tx::Dtm m;
    tx::load(m, argv[1]);
    std::vector<ST_int> obs;
    if (ST_retcode rc = locate(m.docs, obs)) return rc;
    std::vector<int> side;
    for (ST_int j : obs) {
        double s = 0;
        if (SF_vdata(3, j, &s)) return 498;
        side.push_back(SF_is_missing(s) ? -1 : s != 0);
    }
    tx::Keyness k = tx::keyness(m, side, std::strcmp(argv[2], "chi2") == 0, std::strtoull(argv[3], nullptr, 10));
    if (!k.target || !k.reference) {
        error("no documents in the target or in the reference group");
        return 2000;
    }
    return offer(std::move(k.table), {{"N_target", std::to_string(k.target)},
                                      {"N_reference", std::to_string(k.reference)},
                                      {"N_missing", std::to_string(k.left_out)}});
}

// kwic <tokens> <window> <regex 0|1> <restricted 0|1>; variables text, id; pattern in global TX_ARG.
ST_retcode kwic_request(int argc, char* argv[]) {
    if (argc != 5) return 198;
    tx::Tokens t;
    tx::load(t, argv[1]);
    const int window = std::max(0, std::atoi(argv[2]));
    const bool restricted = std::strcmp(argv[4], "1") == 0;
    std::vector<tx::Kwic> hits;
    try {
        hits = tx::find(t, global_text("TX_ARG"), std::strcmp(argv[3], "1") == 0);
    } catch (const std::invalid_argument& e) {
        error(e.what());
        return 198;
    }
    std::unordered_map<std::string, ST_int> where;
    std::string id, text;
    for (ST_int j = SF_in1(); j <= SF_in2(); ++j) {
        if (!SF_ifobs(j)) continue;
        if (ST_retcode rc = read_value(2, j, id)) return rc;
        where.emplace(id, j);
    }
    tx::Table table;
    const char* names[] = {"docid", "position", "left", "keyword", "right"};
    for (const char* name : names) {
        tx::Column c;
        c.name = name;
        c.is_text = std::strcmp(name, "position") != 0;
        table.columns.push_back(c);
    }
    std::size_t current = static_cast<std::size_t>(-1), documents = 0;
    std::string left, keyword, right;
    std::vector<tx::Piece> pieces;  // of the current document
    for (const tx::Kwic& hit : hits) {
        const auto it = where.find(t.docs.ids[hit.doc]);
        if (it == where.end()) {
            if (restricted) continue;
            error("document " + t.docs.ids[hit.doc] + " is not in the data");
            return 459;
        }
        if (hit.doc != current) {
            current = hit.doc;
            pieces.clear();
            ++documents;
            if (ST_retcode rc = read_value(1, it->second, text)) return rc;
            if (tx::hash(text) != t.docs.hashes[hit.doc]) {
                error("the text of document " + it->first + " has changed since the tokens were made");
                return 459;
            }
        }
        tx::context(t, hit, text, window, 2045, left, keyword, right, pieces);
        table.columns[0].text.push_back(it->first);
        table.columns[1].number.push_back(static_cast<double>(hit.token - t.first[hit.doc] + 1));
        table.columns[2].text.push_back(left);
        table.columns[3].text.push_back(keyword);
        table.columns[4].text.push_back(right);
        ++table.rows;
    }
    const std::string matches = std::to_string(table.rows);
    return offer(std::move(table), {{"N_matches", matches}, {"N_docs", std::to_string(documents)}});
}

double statistic(const std::string& name, const tx::Stats& s) {
    const bool readable = s.words > 0 && s.sentences > 0;
    if (name == "words") return s.words;
    if (name == "sentences") return s.sentences;
    // syllables are counted by English spelling: there is nothing to count in another script
    if (name == "syllables") return s.latin ? s.syllables : NAN;
    if (!s.has_words) return NAN;
    if (name == "ttr") return s.types / s.words;
    if (name == "mattr") return s.mattr;
    if (name == "cttr") return s.types / std::sqrt(2 * s.words);
    if (name == "guiraud") return s.types / std::sqrt(s.words);
    if (name == "herdan") return s.words > 1 ? std::log(s.types) / std::log(s.words) : NAN;
    if (name == "maas")
        return s.words > 1 ? std::sqrt(std::log10(s.words) - std::log10(s.types)) / std::log10(s.words) : NAN;
    if (name == "yulek") return 1e4 * (s.squares - s.words) / (s.words * s.words);
    if (name == "simpson") return s.words > 1 ? (s.squares - s.words) / (s.words * (s.words - 1)) : NAN;
    if (name == "hapax") return s.hapax;
    if (name == "entropy") return s.entropy;
    if (name == "mtld") return s.mtld;
    if (name == "hdd") return s.hdd;
    if (name == "msttr") return s.msttr;
    const double logn = std::log10(s.words), logv = std::log10(s.types);
    if (name == "uber") return s.words > s.types ? logn * logn / (logn - logv) : NAN;
    if (name == "summer") return s.words > 10 && s.types > 10 ? std::log10(logv) / std::log10(logn) : NAN;
    if (name == "yulei") return s.squares > s.types ? s.types * s.types / (s.squares - s.types) : NAN;
    if (name == "vm") {
        const double v = s.squares / (s.words * s.words) - 1 / s.types;
        return std::sqrt(std::max(0.0, v));
    }
    // the readability formulas are for English; for text not in Latin letters they give nonsense
    if (!readable || !s.latin) return NAN;
    const double per_sentence = s.words / s.sentences, per_word = s.letters / s.words;
    const double mono = s.monosyllables / s.words, di = s.disyllables / s.words, poly = s.polysyllables / s.words,
                 six = s.six / s.words, hard = s.unfamiliar / s.words;
    if (name == "sentencelength") return per_sentence;
    if (name == "wordlength") return per_word;
    if (name == "wordsyllables") return s.syllables / s.words;
    if (name == "coleman1") return 1.29 * 100 * mono - 38.45;
    if (name == "coleman2") return 1.16 * 100 * mono + 1.48 * 100 / per_sentence - 37.95;
    if (name == "clecp") return 141.8401 - 0.214590 * 100 * per_word + 1.079812 * 100 / per_sentence;
    if (name == "clgrade") return -27.4004 * statistic("clecp", s) / 100 + 23.06395;
    // characters per blank and per sentence; the blanks are those between words
    const double blanks = std::max(1.0, s.words - 1);
    if (name == "dbryan1") return 1.0364 * s.letters / blanks + 0.0194 * s.letters / s.sentences - 0.6059;
    if (name == "dbryan2") return 131.059 - 10.364 * s.letters / blanks + 0.0194 * s.letters / s.sentences;
    if (name == "dickes") return 235.95993 - 73.021 * per_word - 12.56438 * per_sentence - 50.03293 * s.types / s.words;
    if (name == "elf") return s.disyllables / s.sentences;
    if (name == "farr") return -31.517 - 1.015 * per_sentence + 1.599 * 100 * mono;
    if (name == "fleschpsk") return 0.0778 * per_sentence + 4.55 * s.syllables / s.words - 2.2029;
    if (name == "fogpsk") return 3.0680 + 0.0877 * per_sentence + 0.0984 * 100 * poly;
    if (name == "fognri") return (((s.words - s.polysyllables) + 3 * s.polysyllables) / s.sentences - 3) / 2;
    if (name == "forcastrgl") return 20.43 - 0.11 * s.monosyllables * 150 / s.words;
    if (name == "fucks") return per_word * per_sentence;
    if (name == "linsear") {  // easy words count 1, hard ones 3, per sentence; then to a grade
        const double r = ((s.words - s.polysyllables) + 3 * s.polysyllables) / s.sentences;
        return r > 20 ? r / 2 : (r - 2) / 2;
    }
    if (name == "nws") return 19.35 * poly + 0.1672 * per_sentence + 12.97 * six - 3.27 * mono - 0.875;
    if (name == "nws2") return 20.07 * poly + 0.1682 * per_sentence + 13.73 * six - 2.779;
    if (name == "nws3") return 29.63 * poly + 0.1905 * per_sentence - 1.1144;
    if (name == "nws4") return 27.44 * poly + 0.2656 * per_sentence - 1.693;
    if (name == "smogc") return 0.9986 * std::sqrt(s.polysyllables * 30 / s.sentences + 5) + 2.8795;
    if (name == "smogsimple") return std::sqrt(s.polysyllables * 30 / s.sentences) + 3;
    if (name == "smogde") return std::sqrt(s.polysyllables * 30 / s.sentences) - 2;
    if (name == "strain") return s.syllables / (s.sentences / 3) / 10;
    if (name == "wheeler") return per_sentence * 10 * di;
    if (name == "dalechall") return 64 - 0.95 * 100 * hard - 0.69 * per_sentence;
    if (name == "dalechallold") return 0.1579 * 100 * hard + 0.0496 * per_sentence + (hard > 0.05 ? 3.6365 : 0);
    if (name == "dalechallpsk") return 0.1155 * 100 * hard + 0.0596 * per_sentence + 3.2672;
    if (name == "spache") return 0.121 * per_sentence + 0.082 * 100 * s.unfamiliar_types / s.words + 0.659;
    if (name == "spacheold") return 0.141 * per_sentence + 0.086 * 100 * s.unfamiliar_types / s.words + 0.839;
    if (name == "fog") return 0.4 * (per_sentence + 100 * s.polysyllables / s.words);
    if (name == "smog") return 1.043 * std::sqrt(s.polysyllables * 30 / s.sentences) + 3.1291;
    if (name == "ari") return 4.71 * s.letters / s.words + 0.5 * per_sentence - 21.43;
    if (name == "coleman") return 5.88 * s.letters / s.words - 29.6 * s.sentences / s.words - 15.8;
    if (name == "lix") return per_sentence + 100 * s.long_words / s.words;
    if (name == "rix") return s.long_words / s.sentences;
    if (name == "forcast") return 20 - s.monosyllables * 150 / s.words / 10;
    if (name == "flesch") return 206.835 - 1.015 * s.words / s.sentences - 84.6 * s.syllables / s.words;
    return 0.39 * s.words / s.sentences + 11.8 * s.syllables / s.words - 15.59;  // fk
}

// stats <threads> <window> <tokens file or -> <names...>; variables text, id, then one per name.
ST_retcode stats_request(int argc, char* argv[]) {
    if (argc < 5) return 198;
    const unsigned threads = threads_from(argv[1]);
    const int window = std::max(1, std::atoi(argv[2]));
    // the names come as one word with commas: plugin call takes only so many words
    std::vector<std::string> names;
    for (int i = 4; i < argc; ++i) {
        std::istringstream list(argv[i]);
        for (std::string one; std::getline(list, one, ',');) names.push_back(one);
    }
    std::unordered_set<std::string> familiar;
    {
        const std::string path = global_text("TX_FAMILIAR");
        if (!path.empty()) {
            std::ifstream in(path, std::ios::binary);
            std::string line;
            while (std::getline(in, line)) {
                std::istringstream words(line);
                for (std::string w; words >> w;) familiar.insert(tx::lowercase(w));
            }
            if (familiar.empty()) {
                error("no words in the familiar() file");
                return 198;
            }
        }
    }
    tx::Tokens t;
    std::unordered_map<std::string, std::size_t> where;
    const bool stored = std::strcmp(argv[3], "-") != 0;
    if (stored) {
        tx::load(t, argv[3]);
        for (std::size_t d = 0; d < t.docs.ids.size(); ++d) where.emplace(t.docs.ids[d], d);
    }

    std::vector<std::string> texts;
    std::vector<ST_int> obs;
    std::vector<std::size_t> docs;
    std::vector<double> sum(names.size(), 0), n(names.size(), 0);
    std::size_t bytes = 0, total = 0, nonlatin = 0;

    auto flush = [&]() -> ST_retcode {
        std::vector<tx::Stats> stats(texts.size());
        std::vector<char> failed(std::max(1u, threads), 0);
        auto work = [&](std::size_t part, std::size_t parts) {
            try {
                std::vector<std::string> words;
                for (std::size_t i = texts.size() * part / parts; i < texts.size() * (part + 1) / parts; ++i) {
                    double sentences = 0;
                    if (stored) {
                        const std::size_t d = docs[i];
                        words.clear();
                        long long last = -1;
                        for (std::uint64_t k = t.first[d]; k < t.first[d + 1]; ++k) {
                            if (t.type[k] == tx::kGap) continue;
                            words.push_back(tx::lowercase(t.types[t.type[k]]));
                            if (t.sentence[k] != last) ++sentences;
                            last = t.sentence[k];
                        }
                    } else {
                        tx::reading_words(texts[i], words, sentences);
                    }
                    stats[i] = tx::describe(words, sentences, window, familiar.empty() ? nullptr : &familiar);
                }
            } catch (...) {
                failed[part] = 1;
            }
        };
        const std::size_t parts = std::max<std::size_t>(1, std::min<std::size_t>(threads, texts.size() / 64 + 1));
        std::vector<std::thread> workers;
        std::size_t started = 1;
        try {
            workers.reserve(parts);
            for (; started < parts; ++started) workers.emplace_back(work, started, parts);
        } catch (const std::system_error&) {
        }
        work(0, parts);
        for (std::size_t p = started; p < parts; ++p) work(p, parts);
        for (auto& w : workers) w.join();
        for (char f : failed)
            if (f) return 498;
        for (std::size_t i = 0; i < texts.size(); ++i)
            for (std::size_t c = 0; c < names.size(); ++c) {
                const double x = statistic(names[c], stats[i]);
                if (std::isfinite(x)) {
                    sum[c] += x;
                    n[c] += 1;
                }
                if (SF_vstore(static_cast<ST_int>(c + 3), obs[i], std::isfinite(x) ? x : SV_missval)) return 498;
            }
        total += texts.size();
        for (const tx::Stats& x : stats) nonlatin += !x.latin;
        texts.clear();
        obs.clear();
        docs.clear();
        bytes = 0;
        return 0;
    };

    std::string text, id;
    for (ST_int j = SF_in1(); j <= SF_in2(); ++j) {
        if (!SF_ifobs(j)) continue;
        if (ST_retcode rc = read_text(1, j, text)) return rc;
        if (stored) {
            if (ST_retcode rc = read_value(2, j, id)) return rc;
            const auto it = where.find(id);
            if (it == where.end() || t.docs.hashes[it->second] != tx::hash(text)) {
                error("document " + id + " is new or its text has changed since the tokens were made");
                return 459;
            }
            docs.push_back(it->second);
        }
        bytes += text.size();
        texts.push_back(stored ? std::string() : text);
        obs.push_back(j);
        if (bytes >= (32u << 20))
            if (ST_retcode rc = flush()) return rc;
    }
    if (ST_retcode rc = flush()) return rc;

    std::vector<std::pair<std::string, std::string>> results = {{"N", std::to_string(total)},
                                                                {"N_nonlatin", std::to_string(nonlatin)}};
    for (std::size_t c = 0; c < names.size(); ++c) {
        char mean[40] = ".";
        if (n[c] > 0) std::snprintf(mean, sizeof mean, "%.17g", sum[c] / n[c]);
        results.push_back({"mean_" + names[c], mean});
    }
    return report(results);
}


// Where each selected observation (variables: text, id) is in the tokens or matrix; the text must be unchanged.
ST_retcode match_docs(const tx::Docs& docs, std::vector<ST_int>& obs, std::vector<std::size_t>& at,
                      bool skip_unknown = false) {
    std::unordered_map<std::string, std::size_t> where;
    for (std::size_t d = 0; d < docs.ids.size(); ++d) where.emplace(docs.ids[d], d);
    std::string text, id;
    for (ST_int j = SF_in1(); j <= SF_in2(); ++j) {
        if (!SF_ifobs(j)) continue;
        ST_retcode rc = read_text(1, j, text);
        if (!rc) rc = read_value(2, j, id);
        if (rc) return rc;
        const auto it = where.find(id);
        if (it == where.end() && skip_unknown) continue;
        if (it == where.end() || docs.hashes[it->second] != tx::hash(text)) {
            error("document " + id + " is new or its text has changed since the object was made");
            return 459;
        }
        obs.push_back(j);
        at.push_back(it->second);
    }
    return 0;
}

// categories <dictionary>
ST_retcode categories_request(int argc, char* argv[]) {
    if (argc != 2 && argc != 3) return 198;
    tx::Dictionary d = tx::read_dictionary(argv[1]);
    if (argc == 3) d = tx::nest(d, std::strtoul(argv[2], nullptr, 10));
    std::string names;
    for (const auto& c : d.categories) {
        if (c.find(' ') != std::string::npos) {
            error("category names cannot contain spaces: " + c);
            return 198;
        }
        names += (names.empty() ? "" : " ") + c;
    }
    return report({{"categories", names}});
}

// indtm <dtm or tokens>; variables text, id, mark: 1 for the documents of the object, an error where their text has
// changed.
ST_retcode indtm_request(int argc, char* argv[]) {
    if (argc != 2) return 198;
    std::vector<ST_int> obs;
    std::vector<std::size_t> at;
    if (tx::kind_of(argv[1]) == "dtm") {
        tx::Dtm m;
        tx::load(m, argv[1]);
        if (ST_retcode rc = match_docs(m.docs, obs, at, true)) return rc;
    } else {
        tx::Tokens t;
        tx::load(t, argv[1]);
        if (ST_retcode rc = match_docs(t.docs, obs, at, true)) return rc;
    }
    for (ST_int j : obs)
        if (SF_vstore(3, j, 1)) return 498;
    return report({{"N", std::to_string(obs.size())}});
}

// subset <dtm or tokens> <file>; variables text, id of the selected observations: a copy of the object that holds
// their documents only, in the order of the object. Words that no document of the copy has are left out.
ST_retcode subset_request(int argc, char* argv[]) {
    if (argc != 3) return 198;
    std::vector<ST_int> obs;
    std::vector<std::size_t> at;
    std::string keep;
    auto chosen = [&](const tx::Docs& docs) -> ST_retcode {
        if (ST_retcode rc = match_docs(docs, obs, at, true)) return rc;
        keep.assign(docs.ids.size(), 0);
        for (std::size_t d : at) keep[d] = 1;
        if (obs.empty()) {
            error("none of the selected observations is a document of the object");
            return 2000;
        }
        return 0;
    };
    // the new number of each word, given the first time a kept document uses it
    constexpr std::uint32_t unused = 0xFFFFFFFEu;
    std::vector<std::uint32_t> as;
    auto renumber = [&](std::uint32_t w, const std::vector<std::string>& from, std::vector<std::string>& to) {
        if (as[w] == unused) {
            as[w] = static_cast<std::uint32_t>(to.size());
            to.push_back(from[w]);
        }
        return as[w];
    };
    if (tx::kind_of(argv[1]) == "dtm") {
        tx::Dtm m, out;
        tx::load(m, argv[1]);
        if (ST_retcode rc = chosen(m.docs)) return rc;
        out.options = m.options;
        out.first.push_back(0);
        // words are numbered in order of first appearance, as in a matrix made of these documents alone
        as.assign(m.terms.size(), unused);
        for (std::size_t d = 0; d < m.docs.ids.size(); ++d) {
            if (!keep[d]) continue;
            out.docs.ids.push_back(m.docs.ids[d]);
            out.docs.hashes.push_back(m.docs.hashes[d]);
            for (std::uint64_t i = m.first[d]; i < m.first[d + 1]; ++i) {
                out.term.push_back(renumber(m.term[i], m.terms, out.terms));
                out.count.push_back(m.count[i]);
            }
            out.first.push_back(out.term.size());
        }
        tx::save(out, argv[2]);
    } else {
        tx::Tokens t, out;
        tx::load(t, argv[1]);
        if (ST_retcode rc = chosen(t.docs)) return rc;
        out.options = t.options;
        out.first.push_back(0);
        as.assign(t.types.size(), unused);
        for (std::size_t d = 0; d < t.docs.ids.size(); ++d) {
            if (!keep[d]) continue;
            out.docs.ids.push_back(t.docs.ids[d]);
            out.docs.hashes.push_back(t.docs.hashes[d]);
            for (std::uint64_t i = t.first[d]; i < t.first[d + 1]; ++i) {
                out.type.push_back(t.type[i] == tx::kGap ? tx::kGap : renumber(t.type[i], t.types, out.types));
                out.start.push_back(t.start[i]);
                out.sentence.push_back(t.sentence[i]);
            }
            out.first.push_back(out.type.size());
        }
        tx::save(out, argv[2]);
    }
    return report({{"N_selected", std::to_string(obs.size())}});
}

// expand <tokens> <seeds> <window> <mincount> <minpairs> <top> <file>; variables text, id of the documents used.
// Writes the seeds and the words found as a dictionary, and offers the words as a table.
ST_retcode expand_request(int argc, char* argv[]) {
    if (argc != 8) return 198;
    tx::Tokens t;
    tx::load(t, argv[1]);
    const tx::Dictionary seeds = tx::read_dictionary(argv[2]);
    std::vector<ST_int> obs;
    std::vector<std::size_t> at;
    if (ST_retcode rc = match_docs(t.docs, obs, at, true)) return rc;
    std::vector<char> use(t.docs.ids.size(), 0);
    for (std::size_t d : at) use[d] = 1;
    for (std::size_t d = 0; d < use.size(); ++d)
        if (!use[d])
            std::fill(t.type.begin() + t.first[d], t.type.begin() + t.first[d + 1], tx::kGap);
    const auto found = tx::expand_dictionary(t, seeds, std::strtoul(argv[3], nullptr, 10),
                                             std::strtoull(argv[4], nullptr, 10), std::strtoull(argv[5], nullptr, 10),
                                             std::strtoul(argv[6], nullptr, 10));
    std::ofstream out(argv[7], std::ios::binary | std::ios::trunc);
    if (!out) return 603;
    out << "category,term\n";
    auto line = [&](const std::string& category, const std::string& term) {
        out << category << '\t' << term << '\n';
    };
    for (const auto& e : seeds.entries) line(seeds.categories[e.category], e.term);
    tx::Table table;
    tx::Column category = make_column("category", true), term = make_column("term", true),
               npmi = make_column("npmi", false), pairs = make_column("pairs", false), count = make_column("count", false);
    for (const auto& x : found) {
        line(seeds.categories[x.category], t.types[x.type]);
        category.text.push_back(seeds.categories[x.category]);
        term.text.push_back(t.types[x.type]);
        npmi.number.push_back(x.npmi);
        pairs.number.push_back(static_cast<double>(x.pairs));
        count.number.push_back(static_cast<double>(x.count));
    }
    table.rows = found.size();
    table.columns = {std::move(category), std::move(term), std::move(npmi), std::move(pairs), std::move(count)};
    const std::string n = std::to_string(at.size()), words = std::to_string(found.size());
    return offer(std::move(table), {{"N", n}, {"N_words", words}});
}

// dict <tokens> <dictionary> <proportion 0|1>; variables text, id, one per category.
ST_retcode dict_request(int argc, char* argv[]) {
    if (argc != 4 && argc != 5) return 198;
    tx::Tokens t;
    tx::load(t, argv[1]);
    tx::Dictionary d = tx::read_dictionary(argv[2]);
    if (argc == 5) d = tx::nest(d, std::strtoul(argv[4], nullptr, 10));
    const bool proportion = std::strcmp(argv[3], "1") == 0;
    std::vector<ST_int> obs;
    std::vector<std::size_t> at;
    if (ST_retcode rc = match_docs(t.docs, obs, at)) return rc;
    std::vector<double> tokens;
    const std::vector<double> counts = tx::lookup(t, d, tokens);
    const std::size_t k = d.categories.size();
    for (std::size_t i = 0; i < obs.size(); ++i)
        for (std::size_t c = 0; c < k; ++c) {
            double x = counts[at[i] * k + c];
            if (proportion) x = tokens[at[i]] > 0 ? x / tokens[at[i]] : SV_missval;
            if (SF_vstore(static_cast<ST_int>(c + 3), obs[i], x)) return 498;
        }
    // words the tokeniser left out as stop words leave gaps, so an entry that has one, such as "cost of living", cannot match
    tx::TokenOptions removed;
    const std::size_t from = t.options.find("stopwords=");
    if (from != std::string::npos) {
        std::string word = t.options.substr(from, t.options.find(' ', from) - from);
        char* one = word.data();
        if (!parse(1, &one, 0, removed)) removed.stopwords.clear();
    }
    std::size_t never = 0;
    std::string named;
    for (const tx::DictEntry& e : d.entries) {
        std::istringstream words(tx::lowercase(e.term));
        std::string w;
        while (words >> w)
            if (removed.stopwords.count(w)) {
                if (++never <= 5) named += (named.empty() ? "" : ", ") + ("\"" + e.term + "\"");
                break;
            }
    }
    if (never)
        SF_display(buffer("note: " + std::to_string(never) + " dictionary entries contain stop words, which were removed " +
                          "from the text, and can never match: " + named + (never > 5 ? ", ..." : "") + "\n").data());
    return report({{"N", std::to_string(obs.size())}, {"N_nomatch", std::to_string(never)}});
}

bool weights(const char* word, tx::Weight& w) {
    if (std::strcmp(word, "count") == 0) w = tx::Weight::count;
    else if (std::strcmp(word, "prop") == 0) w = tx::Weight::prop;
    else if (std::strcmp(word, "tfidf") == 0) w = tx::Weight::tfidf;
    else if (std::strcmp(word, "binary") == 0) w = tx::Weight::binary;
    else if (std::strcmp(word, "log") == 0) w = tx::Weight::logcount;
    else if (std::strcmp(word, "augmented") == 0) w = tx::Weight::augmented;
    else if (std::strcmp(word, "bm25") == 0) w = tx::Weight::bm25;
    else return false;
    return true;
}

bool measures(const char* word, tx::Measure& m) {
    const char* names[] = {"cosine",    "jaccard",   "dice",      "correlation",
                           "euclidean", "manhattan", "hellinger", "jensenshannon"};
    for (int i = 0; i < 8; ++i)
        if (std::strcmp(word, names[i]) == 0) {
            m = static_cast<tx::Measure>(i);
            return true;
        }
    return false;
}

// simto <dtm> <weight> <measure>; variables id, text, result [if]; the reference id in global TX_ARG.
ST_retcode simto_request(int argc, char* argv[]) {
    tx::Weight w;
    tx::Measure measure;
    if (argc != 4 || !weights(argv[2], w) || !measures(argv[3], measure)) return 198;
    tx::Dtm m;
    tx::Embeddings x;
    const bool dense = tx::kind_of(argv[1]) == "emb";
    if (dense) tx::load(x, argv[1]);
    else tx::load(m, argv[1]);
    const tx::Docs& docs = dense ? x.docs : m.docs;
    const std::string wanted = global_text("TX_ARG");
    std::size_t to = docs.ids.size();
    for (std::size_t d = 0; d < docs.ids.size(); ++d)
        if (docs.ids[d] == wanted) to = d;
    if (to == docs.ids.size()) {
        error("no document in the object has identifier " + wanted);
        return 111;
    }
    std::unordered_map<std::string, std::size_t> where;
    for (std::size_t d = 0; d < docs.ids.size(); ++d) where.emplace(docs.ids[d], d);
    const std::vector<double> s =
        dense ? tx::similarity_to(x, to) : tx::similarity_to(m, to, w, measure);
    std::string id, text;
    std::size_t n = 0;
    for (ST_int j = SF_in1(); j <= SF_in2(); ++j) {
        if (!SF_ifobs(j)) continue;
        ST_retcode rc = read_value(1, j, id);
        if (!rc) rc = read_value(2, j, text);
        if (rc) return rc;
        const auto it = where.find(id);
        if (it == where.end()) continue;  // not in the object: stays missing
        if (tx::hash(text) != docs.hashes[it->second]) {
            error("the text of document " + id + " has changed since the object was made");
            return 459;
        }
        if (SF_vstore(3, j, std::isfinite(s[it->second]) ? s[it->second] : SV_missval)) return 498;
        ++n;
    }
    return report({{"N", std::to_string(n)}});
}

// neighbours <dtm> <weight> <cosine|jaccard> <top> <minimum> <threads> <force 0|1>
ST_retcode neighbours_request(int argc, char* argv[]) {
    tx::Weight w;
    tx::Measure measure;
    if (argc != 8 || !weights(argv[2], w) || !measures(argv[3], measure)) return 198;
    tx::Dtm m;
    tx::Embeddings x;
    const bool dense = tx::kind_of(argv[1]) == "emb";
    if (dense) tx::load(x, argv[1]);
    else tx::load(m, argv[1]);
    const tx::Docs& docs = dense ? x.docs : m.docs;
    if (docs.ids.size() > 20000 && std::strcmp(argv[7], "1") != 0) {
        error("comparing every pair of " + std::to_string(docs.ids.size()) + " documents takes long; add force");
        return 198;
    }
    const std::size_t top = std::strtoull(argv[4], nullptr, 10);
    const double minimum = std::atof(argv[5]);
    const auto found = dense ? tx::neighbours(x, top, minimum, threads_from(argv[6]))
                             : tx::neighbours(m, w, measure, top, minimum,
                                              threads_from(argv[6]));
    tx::Table table;
    table.columns = {make_column("docid", true), make_column("other", true),
                     make_column(tx::is_distance(measure) ? "distance" : "similarity", false),
                     make_column("rank", false)};
    for (const auto& n : found) {
        table.columns[0].text.push_back(docs.ids[n.doc]);
        table.columns[1].text.push_back(docs.ids[n.other]);
        table.columns[2].number.push_back(n.similarity);
        table.columns[3].number.push_back(n.rank);
    }
    table.rows = found.size();
    const std::string rows = std::to_string(found.size());
    return offer(std::move(table), {{"N_pairs", rows}});
}

// embvars <embeddings>; variables text, id, one per dimension.
ST_retcode embvars_request(int argc, char* argv[]) {
    if (argc != 2) return 198;
    tx::Embeddings x;
    tx::load(x, argv[1]);
    std::vector<ST_int> obs;
    std::vector<std::size_t> at;
    if (ST_retcode rc = match_docs(x.docs, obs, at)) return rc;
    for (std::size_t i = 0; i < obs.size(); ++i)
        for (std::size_t k = 0; k < x.dim; ++k)
            if (SF_vstore(static_cast<ST_int>(k + 3), obs[i], x.value[at[i] * x.dim + k])) return 498;
    return report({{"N", std::to_string(obs.size())}});
}

// dup <threads> <shingle> <threshold>; variables text, id, result.
ST_retcode dup_request(int argc, char* argv[]) {
    if (argc != 4) return 198;
    tx::TokenOptions o;
    tx::Builder builder(o, threads_from(argv[1]), true);
    std::vector<ST_int> obs;
    for (ST_int j = SF_in1(); j <= SF_in2(); ++j)
        if (SF_ifobs(j)) obs.push_back(j);
    if (ST_retcode rc = build(builder)) return rc;
    const tx::Tokens t = builder.tokens();
    const auto group = tx::duplicate_groups(t, std::max(1, std::atoi(argv[2])), std::atof(argv[3]));
    std::uint32_t groups = 0;
    std::size_t members = 0;
    for (std::size_t i = 0; i < obs.size(); ++i) {
        if (SF_vstore(3, obs[i], group[i] ? static_cast<double>(group[i]) : SV_missval)) return 498;
        groups = std::max(groups, group[i]);
        members += group[i] != 0;
    }
    return report({{"N", std::to_string(obs.size())},
                   {"N_groups", std::to_string(groups)},
                   {"N_duplicated", std::to_string(members)}});
}

// topics <embeddings> <threads> <k> <minsize> <neighbors> <components> <seed> <repeats> <top> <force 0|1>
// <token options...>; variables text, id, topic, strength.
ST_retcode topics_request(int argc, char* argv[]) {
    tx::TokenOptions o;
    if (argc < 11 || !parse(argc, argv, 11, o)) {
        error("bad options");
        return 198;
    }
    tx::Embeddings e;
    tx::load(e, argv[1]);
    auto number = [&](int i) { return static_cast<std::size_t>(std::strtoull(argv[i], nullptr, 10)); };
    tx::topics::Options options;
    options.threads = threads_from(argv[2]);
    options.k = number(3);
    options.min_size = number(4);
    options.neighbors = number(5);
    options.components = number(6);
    options.seed = number(7);
    const std::size_t repeats = number(8), top = number(9);

    std::vector<ST_int> obs;
    std::vector<std::size_t> at;
    if (ST_retcode rc = match_docs(e.docs, obs, at)) return rc;
    tx::topics::Points x;
    x.dim = e.dim;
    std::vector<ST_int> used;  // documents without words have no vector and get no topic
    for (std::size_t i = 0; i < obs.size(); ++i) {
        const float* v = &e.value[at[i] * e.dim];
        if (std::all_of(v, v + e.dim, [](float f) { return f == 0; })) continue;
        x.value.insert(x.value.end(), v, v + e.dim);
        used.push_back(obs[i]);
    }
    x.n = used.size();
    if (x.n < 2) {
        error("fewer than 2 documents");
        return 2001;
    }
    if (options.k > x.n) {
        error("there are more topics (" + std::to_string(options.k) + ") than documents (" + std::to_string(x.n) + ")");
        return 198;
    }
    if (x.n > 100000 && std::strcmp(argv[10], "1") != 0) {
        error("topics for " + std::to_string(x.n) + " documents take long; add force");
        return 198;
    }
    const auto cancel = []() {
        SF_poll();
        return SW_stopflag != 0;
    };
    tx::topics::Result found;
    try {
        found = tx::topics::fit(x, options, repeats, cancel);
    } catch (const tx::topics::Stopped&) {
        return 1;
    }

    tx::Builder builder(std::move(o), options.threads, false);
    {
        std::vector<std::string> texts, ids;
        std::string text;
        for (std::size_t i = 0; i < used.size(); ++i) {
            if (ST_retcode rc = read_text(1, used[i], text)) return rc;
            texts.push_back(text);
            ids.push_back(std::to_string(i));
            if (texts.size() == 10000 || i + 1 == used.size()) {
                builder.add(texts, ids);
                texts.clear();
                ids.clear();
            }
        }
    }
    const tx::Dtm m = builder.counts();
    const auto words = tx::topics::keywords(m, found.topic, found.size.size(), top);

    std::size_t none = 0;
    for (std::size_t i = 0; i < used.size(); ++i) {
        const int t = found.topic[i];
        none += t < 0;
        if (SF_vstore(3, used[i], t < 0 ? SV_missval : t + 1.0)) return 498;
        if (SF_vstore(4, used[i], t < 0 || !std::isfinite(found.strength[i]) ? SV_missval : found.strength[i])) return 498;
    }
    tx::Table table;
    table.columns = {make_column("topic", false), make_column("n", false), make_column("rank", false),
                     make_column("term", true), make_column("score", false)};
    std::vector<std::pair<std::string, std::string>> results = {
        {"N", std::to_string(used.size())},
        {"N_topics", std::to_string(found.size.size())},
        {"N_none", std::to_string(none)},
        {"stability", repeats ? std::to_string(found.stability) : "."}};
    for (std::size_t t = 0; t < words.size(); ++t) {
        std::string label;
        for (std::size_t r = 0; r < words[t].size(); ++r) {
            table.columns[0].number.push_back(t + 1.0);
            table.columns[1].number.push_back(static_cast<double>(found.size[t]));
            table.columns[2].number.push_back(r + 1.0);
            table.columns[3].text.push_back(words[t][r].term);
            table.columns[4].number.push_back(words[t][r].score);
            if (r < 5) label += (label.empty() ? "" : " ") + brief(words[t][r].term);
        }
        results.push_back({"size_" + std::to_string(t + 1), std::to_string(found.size[t])});
        results.push_back({"words_" + std::to_string(t + 1), label});
    }
    table.rows = table.columns[0].number.size();
    return offer(std::move(table), std::move(results));
}

// sentiment <threads> <whole 0|1>; variables text, compound, positive, neutral, negative.
ST_retcode sentiment_request(int argc, char* argv[]) {
    if (argc != 3) return 198;
    const unsigned threads = threads_from(argv[1]);
    const bool whole = std::strcmp(argv[2], "1") == 0;
    std::vector<std::string> texts;
    std::vector<ST_int> obs;
    std::size_t bytes = 0, total = 0;
    auto flush = [&]() -> ST_retcode {
        std::vector<tx::Sentiment> result(texts.size());
        const std::size_t parts = std::max<std::size_t>(1, std::min<std::size_t>(threads, texts.size() / 64 + 1));
        std::vector<char> failed(parts, 0);
        auto work = [&](std::size_t part) {
            try {
                for (std::size_t i = texts.size() * part / parts; i < texts.size() * (part + 1) / parts; ++i)
                    result[i] = tx::sentiment(texts[i], whole);
            } catch (...) {
                failed[part] = 1;
            }
        };
        std::vector<std::thread> workers;
        std::size_t started = 1;
        try {
            workers.reserve(parts);
            for (; started < parts; ++started) workers.emplace_back(work, started);
        } catch (const std::system_error&) {
        }
        work(0);
        for (std::size_t p = started; p < parts; ++p) work(p);
        for (auto& w : workers) w.join();
        for (char f : failed)
            if (f) return 498;
        for (std::size_t i = 0; i < texts.size(); ++i) {
            const tx::Sentiment& s = result[i];
            const double values[4] = {s.compound, s.positive, s.neutral, s.negative};
            for (int c = 0; c < 4; ++c)
                if (SF_vstore(c + 2, obs[i], s.scored ? values[c] : SV_missval)) return 498;
        }
        total += texts.size();
        texts.clear();
        obs.clear();
        bytes = 0;
        return 0;
    };
    std::string text;
    for (ST_int j = SF_in1(); j <= SF_in2(); ++j) {
        if (!SF_ifobs(j)) continue;
        if (ST_retcode rc = read_text(1, j, text)) return rc;
        bytes += text.size();
        texts.push_back(text);
        obs.push_back(j);
        if (bytes >= (32u << 20))
            if (ST_retcode rc = flush()) return rc;
    }
    if (ST_retcode rc = flush()) return rc;
    return report({{"N", std::to_string(total)}});
}

// source <file>: which variable the object was made from
ST_retcode source_request(int argc, char* argv[]) {
    if (argc != 2) return 198;
    const std::string options = " " + tx::options_of(argv[1]);
    const std::size_t at = options.find(" textvar=");
    std::string name;
    if (at != std::string::npos) name = options.substr(at + 9, options.find(' ', at + 1) - at - 9);
    return report({{"textvar", name}});
}

// describe <file>
ST_retcode describe_request(int argc, char* argv[]) {
    if (argc != 2) return 198;
    if (tx::kind_of(argv[1]) == "emb") {
        tx::Embeddings x;
        tx::load(x, argv[1]);
        return report({{"N_docs", std::to_string(x.docs.ids.size())},
                       {"N_dim", std::to_string(x.dim)},
                       {"options", x.options}});
    }
    if (tx::kind_of(argv[1]) == "dtm") {
        tx::Dtm m;
        tx::load(m, argv[1]);
        return report({{"N_docs", std::to_string(m.docs.ids.size())},
                       {"N_terms", std::to_string(m.terms.size())},
                       {"N_nonzero", std::to_string(m.term.size())},
                       {"options", m.options}});
    }
    tx::Tokens t;
    tx::load(t, argv[1]);
    std::size_t tokens = 0;
    for (std::uint32_t w : t.type) tokens += w != tx::kGap;
    return report({{"N_docs", std::to_string(t.docs.ids.size())},
                   {"N_tokens", std::to_string(tokens)},
                   {"N_types", std::to_string(t.types.size())},
                   {"options", t.options}});
}

// Stata passes only so many arguments to a plugin: a long list comes as @file, one entry on a line.
std::vector<std::string> lines_of(const char* path) {
    std::ifstream in(path, std::ios::binary);
    std::vector<std::string> out;
    for (std::string line; std::getline(in, line);) {
        if (!line.empty() && line.back() == '\r') line.pop_back();
        if (!line.empty()) out.push_back(line);
    }
    return out;
}

// pack <out> {<kind> <name> <file>}... or pack <out> @<list of kind, name and file, separated by tabs>
ST_retcode pack_request(int argc, char* argv[]) {
    std::vector<tx::Entry> entries;
    if (argc == 3 && argv[2][0] == '@') {
        for (const std::string& line : lines_of(argv[2] + 1)) {
            const auto a = line.find('\t'), b = line.find('\t', a + 1);
            if (a == std::string::npos || b == std::string::npos) return 198;
            entries.push_back({line.substr(0, a), line.substr(a + 1, b - a - 1), line.substr(b + 1)});
        }
    } else {
        if (argc < 5 || (argc - 2) % 3) return 198;
        for (int i = 2; i < argc; i += 3) entries.push_back({argv[i], argv[i + 1], argv[i + 2]});
    }
    tx::pack(entries, argv[1]);
    return 0;
}

// list <file>: reports kind:name words
ST_retcode list_request(int argc, char* argv[]) {
    if (argc != 2) return 198;
    std::string words;
    for (const tx::Entry& e : tx::list(argv[1])) words += (words.empty() ? "" : " ") + e.kind + ":" + e.name;
    return report({{"entries", words}});
}

// unpack <file> <target>... or unpack <file> @<list of targets>
ST_retcode unpack_request(int argc, char* argv[]) {
    if (argc < 3) return 198;
    tx::unpack(argv[1], argc == 3 && argv[2][0] == '@' ? lines_of(argv[2] + 1)
                                                        : std::vector<std::string>(argv + 2, argv + argc));
    return 0;
}

// export <file>: a matrix as docid term count, tokens as docid position sentence token
ST_retcode export_request(int argc, char* argv[]) {
    if (argc != 2 && argc != 3) return 198;
    const bool weights = argc == 3 && std::strcmp(argv[2], "tfidf") == 0;
    tx::Table table;
    char magic[4] = {0, 0, 0, 0};
    std::ifstream(argv[1], std::ios::binary).read(magic, 4);
    if (std::memcmp(magic, "TXDM", 4) == 0) {
        tx::Dtm m;
        tx::load(m, argv[1]);
        if (argc == 3 && std::strcmp(argv[2], "docs") == 0) {
            tx::Column doc = make_column("docid", true);
            doc.text = m.docs.ids;
            table.rows = doc.text.size();
            table.columns = {std::move(doc)};
            const std::string n = std::to_string(table.rows);
            return offer(std::move(table), {{"N", n}});
        }
        tx::Column doc = make_column("docid", true), term = make_column("term", true), count = make_column("count", false);
        for (std::size_t d = 0; d < m.docs.ids.size(); ++d)
            for (std::uint64_t i = m.first[d]; i < m.first[d + 1]; ++i) {
                doc.text.push_back(m.docs.ids[d]);
                term.text.push_back(m.terms[m.term[i]]);
                count.number.push_back(m.count[i]);
            }
        table.rows = doc.text.size();
        table.columns = {std::move(doc), std::move(term), std::move(count)};
        if (weights) {
            const tx::TfIdf w = tx::tf_idf(m);
            tx::Column tf = make_column("tf", false), idf = make_column("idf", false), both = make_column("tfidf", false);
            tf.number = w.tf;
            for (std::size_t i = 0; i < m.term.size(); ++i) {
                idf.number.push_back(w.idf[m.term[i]]);
                both.number.push_back(w.tf[i] * w.idf[m.term[i]]);
            }
            table.columns.push_back(std::move(tf));
            table.columns.push_back(std::move(idf));
            table.columns.push_back(std::move(both));
        }
    } else {
        tx::Tokens t;
        tx::load(t, argv[1]);
        tx::Column doc = make_column("docid", true), position = make_column("position", false),
                   sentence = make_column("sentence", false), token = make_column("token", true);
        for (std::size_t d = 0; d < t.docs.ids.size(); ++d)
            for (std::uint64_t i = t.first[d]; i < t.first[d + 1]; ++i) {
                if (t.type[i] == tx::kGap) continue;
                doc.text.push_back(t.docs.ids[d]);
                position.number.push_back(static_cast<double>(i - t.first[d] + 1));
                sentence.number.push_back(t.sentence[i] + 1.0);
                token.text.push_back(t.types[t.type[i]]);
            }
        table.rows = doc.text.size();
        table.columns = {std::move(doc), std::move(position), std::move(sentence), std::move(token)};
    }
    const std::string rows = std::to_string(table.rows);
    return offer(std::move(table), {{"N", rows}});
}

// network <dtm> <words 0|1> <force 0|1>: the ties of a text network as a table.
ST_retcode network_request(int argc, char* argv[]) {
    if (argc != 4) return 198;
    tx::Dtm m;
    tx::load(m, argv[1]);
    const bool words = std::strcmp(argv[2], "1") == 0, force = std::strcmp(argv[3], "1") == 0;
    bool over = false;
    const auto found = tx::ties(m, words, force ? 20000000 : 1000000, over);
    if (over) {
        error(std::string("more than ") + (force ? "20,000,000" : "1,000,000") + " ties; trim the dtm" +
              (force ? "" : " or add force"));
        return 198;
    }
    const auto& name = words ? m.terms : m.docs.ids;
    tx::Table table;
    tx::Column from = make_column("from", true), to = make_column("to", true), weight = make_column("weight", false);
    for (const auto& t : found) {
        from.text.push_back(name[t.from]);
        to.text.push_back(name[t.to]);
        weight.number.push_back(t.weight);
    }
    table.rows = found.size();
    table.columns = {std::move(from), std::move(to), std::move(weight)};
    const std::string rows = std::to_string(table.rows);
    return offer(std::move(table), {{"N", rows}});
}

// wordvec <tokens> <window> <mincount> <dim> <map 0|1> <seed> <threads>: word vectors as a table.
ST_retcode wordvec_request(int argc, char* argv[]) {
    if (argc != 13) return 198;
    tx::Tokens t;
    tx::load(t, argv[1]);
    auto number = [&](int i) { return static_cast<std::size_t>(std::strtoull(argv[i], nullptr, 10)); };
    tx::WordOptions o;
    o.window = number(2);
    o.min_count = number(3);
    o.dim = number(4);
    const auto cancel = []() {
        SF_poll();
        return SW_stopflag != 0;
    };
    tx::WordVectors v;
    const std::string method = argv[8];
    if (method == "cbow" || method == "skipgram" || method == "dm" || method == "dbow") {
        tx::NetOptions w;
        w.skipgram = method == "skipgram" || method == "dbow";
        w.documents = method == "dm" || method == "dbow";
        w.window = o.window;
        w.min_count = o.min_count;
        w.dim = o.dim;
        w.seed = number(6);
        w.iterations = number(9);
        w.negative = number(10);
        w.rate = std::strtod(argv[11], nullptr);
        w.sample = std::strtod(argv[12], nullptr);
        // with docvectors(): variables text, id and one for each dimension
        std::vector<ST_int> obs;
        std::vector<std::size_t> at;
        const bool store = w.documents && SF_nvars() >= static_cast<ST_int>(2 + w.dim);
        if (store)
            if (ST_retcode rc = match_docs(t.docs, obs, at, true)) return rc;
        std::vector<double> documents;
        if (!tx::word2vec(t, w, cancel, v, documents)) return 1;
        if (store && v.word.size() >= 2)
            for (std::size_t i = 0; i < obs.size(); ++i) {
                if (t.first[at[i]] == t.first[at[i] + 1]) continue;
                for (std::size_t c = 0; c < w.dim; ++c)
                    if (SF_vstore(static_cast<ST_int>(3 + c), obs[i], documents[at[i] * w.dim + c])) return 498;
            }
    } else if (method == "glove") {
        tx::GloveOptions g;
        g.window = o.window;
        g.min_count = o.min_count;
        g.dim = o.dim;
        g.iterations = number(9);
        g.seed = number(6);
        if (!tx::glove(t, g, cancel, v)) return 1;
    } else if (!tx::word_vectors(t, o, cancel, v)) return 1;
    const std::size_t n = v.word.size();
    if (n < 2) {
        error("no pair of words appears together often enough; lower mincount()");
        return 2001;
    }
    tx::Table table;
    tx::Column word = make_column("word", true), count = make_column("count", false);
    for (std::size_t i = 0; i < n; ++i) {
        word.text.push_back(t.types[v.word[i]]);
        count.number.push_back(static_cast<double>(v.count[i]));
    }
    table.columns = {std::move(word), std::move(count)};
    for (std::size_t c = 0; c < v.dim; ++c) {
        tx::Column x = make_column("", false);
        x.name = "v" + std::to_string(c + 1);
        for (std::size_t i = 0; i < n; ++i) x.number.push_back(v.value[i * v.dim + c]);
        table.columns.push_back(std::move(x));
    }
    if (std::strcmp(argv[5], "1") == 0) {  // a two-dimensional picture of the vectors, by UMAP
        tx::topics::Options options;
        options.components = 2;
        options.seed = number(6);
        options.threads = threads_from(argv[7]);
        if (n <= options.neighbors) {
            error("map needs more than " + std::to_string(options.neighbors) + " words");
            return 2001;
        }
        tx::topics::Points p;
        p.n = n;
        p.dim = v.dim;
        for (std::size_t i = 0; i < n; ++i) {
            double length = 0;
            for (std::size_t c = 0; c < v.dim; ++c) length += v.value[i * v.dim + c] * v.value[i * v.dim + c];
            length = length > 0 ? std::sqrt(length) : 1;
            for (std::size_t c = 0; c < v.dim; ++c) p.value.push_back(static_cast<float>(v.value[i * v.dim + c] / length));
        }
        try {
            const auto graph = tx::topics::umap_neighbours(p, options, options.seed, cancel);
            const auto map = tx::topics::umap(p, graph, options, cancel);
            for (std::size_t c = 0; c < 2; ++c) {
                tx::Column x = make_column(c ? "y" : "x", false);
                for (std::size_t i = 0; i < n; ++i) x.number.push_back(map.value[i * 2 + c]);
                table.columns.push_back(std::move(x));
            }
        } catch (const tx::topics::Stopped&) {
            return 1;
        }
    }
    table.rows = n;
    const std::string words = std::to_string(n), pairs = std::to_string(v.pairs), dim = std::to_string(v.dim);
    return offer(std::move(table), {{"N_words", words}, {"N_pairs", pairs}, {"dim", dim}});
}

// ---- word-count topic models --------------------------------------------------------------------------------

// The saved part of a structural topic model: what tx effect needs.
struct SavedModel {
    tx::Docs docs;
    tx::stm::Model model;
    // what new documents need
    bool lda = false, content = false, biterm = false;
    std::vector<std::string> terms;  // of model.beta
    std::vector<double> prior;       // alpha by topic; biterm model: the topics' shares in the corpus
};

void write_model(const SavedModel& s, const std::string& path) {
    std::ofstream f(path, std::ios::binary | std::ios::trunc);
    auto put = [&](const void* p, std::size_t n) { f.write(static_cast<const char*>(p), static_cast<std::streamsize>(n)); };
    const std::uint64_t k = s.model.k, n = s.docs.ids.size();
    put("TXSM", 4);
    put(&k, 8);
    put(&n, 8);
    for (std::size_t d = 0; d < n; ++d) {
        const std::uint32_t size = static_cast<std::uint32_t>(s.docs.ids[d].size());
        put(&size, 4);
        put(s.docs.ids[d].data(), size);
        put(&s.docs.hashes[d], 8);
    }
    put(s.model.eta.data(), 8 * s.model.eta.size());
    put(s.model.mu.data(), 8 * s.model.mu.size());
    put(s.model.sigma.data(), 8 * s.model.sigma.size());
    const std::uint64_t v = s.terms.size();
    const std::uint8_t lda = s.content ? 2 : s.biterm ? 3 : s.lda;
    put("BETA", 4);
    put(&lda, 1);
    put(&v, 8);
    for (const auto& term : s.terms) {
        const auto size = static_cast<std::uint32_t>(term.size());
        put(&size, 4);
        put(term.data(), term.size());
    }
    put(s.prior.data(), 8 * k);
    put(s.model.beta.data(), 8 * s.model.beta.size());
    if (!f) throw std::runtime_error("could not write the model");
}

SavedModel read_model(const std::string& path) {
    std::ifstream f(path, std::ios::binary);
    auto get = [&](void* p, std::size_t n) {
        if (!f.read(static_cast<char*>(p), static_cast<std::streamsize>(n)))
            throw std::runtime_error("the model file is damaged");
    };
    SavedModel s;
    char magic[4];
    std::uint64_t k = 0, n = 0;
    get(magic, 4);
    get(&k, 8);
    get(&n, 8);
    if (std::memcmp(magic, "TXSM", 4) != 0 || k < 2 || k > 1000 || n > 100000000) throw std::runtime_error("not a topic model");
    s.model.k = k;
    for (std::size_t d = 0; d < n; ++d) {
        std::uint32_t size = 0;
        get(&size, 4);
        if (size > (1u << 30)) throw std::runtime_error("the model file is damaged");  // text without spaces makes very long terms
        std::string id(size, ' ');
        if (size) get(&id[0], size);
        std::uint64_t hash = 0;
        get(&hash, 8);
        s.docs.ids.push_back(std::move(id));
        s.docs.hashes.push_back(hash);
    }
    s.model.eta.resize(n * (k - 1));
    s.model.mu.resize(n * (k - 1));
    s.model.sigma.resize((k - 1) * (k - 1));
    get(s.model.eta.data(), 8 * s.model.eta.size());
    get(s.model.mu.data(), 8 * s.model.mu.size());
    get(s.model.sigma.data(), 8 * s.model.sigma.size());
    if (f.peek() == std::char_traits<char>::eof()) return s;  // a model of an earlier release
    char more[4];
    std::uint8_t lda = 0;
    std::uint64_t v = 0;
    get(more, 4);
    get(&lda, 1);
    get(&v, 8);
    if (std::memcmp(more, "BETA", 4) != 0 || v > 10000000) throw std::runtime_error("the model file is damaged");
    s.lda = lda == 1 || lda == 3;
    s.content = lda == 2;
    s.biterm = lda == 3;
    for (std::uint64_t t = 0; t < v; ++t) {
        std::uint32_t size = 0;
        get(&size, 4);
        if (size > (1u << 30)) throw std::runtime_error("the model file is damaged");  // text without spaces makes very long terms
        std::string term(size, ' ');
        if (size) get(&term[0], size);
        s.terms.push_back(std::move(term));
    }
    s.prior.resize(k);
    get(s.prior.data(), 8 * k);
    s.model.beta.resize(k * v);
    get(s.model.beta.data(), 8 * s.model.beta.size());
    return s;
}

// stm <dtm> <model file> <threads> <k> <maxit> <tolerance> <lda 0|1> <p> <heldout 0|1> <seed> <top> <alpha>
// variables: text, id, p covariates, k proportions.
ST_retcode stm_request(int argc, char* argv[]) {
    if (argc != 25) return 198;
    tx::Dtm m;
    tx::load(m, argv[1]);
    auto number = [&](int i) { return static_cast<std::size_t>(std::strtoull(argv[i], nullptr, 10)); };
    tx::stm::Options options;
    options.alpha = std::strtod(argv[12], nullptr);
    options.threads = threads_from(argv[3]);
    options.k = number(4);
    options.jeffreys = std::strcmp(argv[19], "1") == 0;
    options.gamma_l1 = std::strcmp(argv[20], "1") == 0;
    options.sigma_prior = std::strtod(argv[21], nullptr);
    options.init = std::atoi(argv[22]);
    options.seed = std::strtoull(argv[10], nullptr, 10);
    options.max_iterations = number(5);
    options.tolerance = std::strtod(argv[6], nullptr);
    options.lda = number(7) == 1;
    const std::size_t p = number(8), seed = number(10), top = number(11), k = options.k;

    std::vector<ST_int> obs;
    std::vector<std::size_t> at;
    if (ST_retcode rc = match_docs(m.docs, obs, at, true)) return rc;
    std::vector<std::pair<std::size_t, ST_int>> used;  // (document of the dtm, observation), in the dtm's order
    for (std::size_t i = 0; i < obs.size(); ++i)
        if (m.first[at[i] + 1] > m.first[at[i]]) used.push_back({at[i], obs[i]});
    std::sort(used.begin(), used.end());
    if (used.size() < 2) {
        error("fewer than 2 documents with words");
        return 2001;
    }
    std::vector<std::int64_t> term(m.terms.size(), -1);
    for (const auto& u : used)
        for (std::uint64_t i = m.first[u.first]; i < m.first[u.first + 1]; ++i) term[m.term[i]] = 0;
    tx::stm::Corpus c;
    std::vector<std::uint32_t> original;
    for (std::size_t t = 0; t < term.size(); ++t)
        if (term[t] == 0) term[t] = static_cast<std::int64_t>(original.size()), original.push_back(static_cast<std::uint32_t>(t));
    c.terms = original.size();
    if (k >= c.terms) {
        error("there must be fewer topics than words");
        return 198;
    }
    if (k > used.size()) {
        error("there are more topics (" + std::to_string(k) + ") than documents with words (" + std::to_string(used.size()) + ")");
        return 198;
    }
    SavedModel saved;
    std::vector<double> x, response;
    const bool sampled = std::strcmp(argv[13], "1") == 0, supervised = std::strcmp(argv[17], "1") == 0,
               grouped = std::strcmp(argv[17], "2") == 0,  // the variable after the covariates: response, content group,
               sequential = std::strcmp(argv[17], "3") == 0, timed = std::strcmp(argv[17], "4") == 0;  // parent or period
    std::vector<std::uint32_t> marks;  // of the parent or period of each document
    const std::size_t runs = number(16);
    for (const auto& u : used) {
        std::vector<std::pair<std::uint32_t, double>> words;  // in the order of the terms, as R's matrices have them
        for (std::uint64_t i = m.first[u.first]; i < m.first[u.first + 1]; ++i)
            words.push_back({static_cast<std::uint32_t>(term[m.term[i]]), static_cast<double>(m.count[i])});
        std::sort(words.begin(), words.end());
        for (const auto& w : words) {
            c.term.push_back(w.first);
            c.count.push_back(w.second);
        }
        c.first.push_back(c.term.size());
        saved.docs.ids.push_back(m.docs.ids[u.first]);
        saved.docs.hashes.push_back(m.docs.hashes[u.first]);
        for (std::size_t a = 0; a < p; ++a) {
            double v = 0;
            if (SF_vdata(static_cast<ST_int>(3 + a), u.second, &v)) return 498;
            x.push_back(v);
        }
        if (supervised) {
            double v = 0;
            if (SF_vdata(static_cast<ST_int>(3 + p), u.second, &v)) return 498;
            response.push_back(v);
        }
        if (sequential || timed) {
            double v = 0;
            if (SF_vdata(static_cast<ST_int>(3 + p), u.second, &v)) return 498;
            marks.push_back(static_cast<std::uint32_t>(v) - 1);
        }
        if (grouped) {
            double v = 0;
            if (SF_vdata(static_cast<ST_int>(3 + p), u.second, &v)) return 498;
            options.group.push_back(static_cast<std::uint32_t>(v) - 1);
        }
    }
    if (grouped && std::all_of(options.group.begin(), options.group.end(),
                               [&](std::uint32_t g) { return g == options.group.front(); })) {
        error("the documents with words all have the same value of content()");
        return 459;
    }
    const auto cancel = []() {
        SF_poll();
        return SW_stopflag != 0;
    };
    tx::stm::Heldout held;
    if (number(9) == 1) held = tx::stm::hold_out(c, seed);
    tx::stm::Words words;
    tx::stm::Gibbs g;
    std::vector<double> stability;
    std::vector<std::vector<std::uint32_t>> guided;  // the seed words of each guided topic
    try {
        if (sampled) {
            tx::stm::GibbsOptions go;
            go.k = k;
            go.iterations = options.max_iterations ? options.max_iterations : 1000;
            go.burnin = number(14);
            go.optimise = number(15) == 1;
            go.alpha = options.alpha;
            go.eta = std::strtod(argv[18], nullptr);
            go.seed = seed;
            const std::string seed_file = global_text("TX_SEEDS");
            if (!seed_file.empty()) {
                const tx::Dictionary d = tx::read_dictionary(seed_file);
                const auto matched = tx::match_terms(m, d);
                for (std::size_t j = 0; j < matched.size(); ++j) {
                    std::vector<std::uint32_t> words;
                    for (std::uint32_t t : matched[j])
                        if (term[t] >= 0) words.push_back(static_cast<std::uint32_t>(term[t]));
                    if (words.empty()) {
                        error("none of the seed words of " + d.categories[j] + " is in the word matrix");
                        return 198;
                    }
                    go.seeds.push_back(words);
                }
                go.keyword = global_text("TX_GUIDE") == "keyword";
                const std::string weight = global_text("TX_WEIGHT");
                if (!weight.empty()) go.weight = std::strtod(weight.c_str(), nullptr);
            }
            if (p && !go.seeds.empty()) go.x = x, go.p = p;
            if (sequential) {
                go.follows.assign(marks.size(), 0);
                for (std::size_t d = 1; d < marks.size(); ++d) go.follows[d] = marks[d] == marks[d - 1];
                go.gamma = std::strtod(argv[23], nullptr);
            }
            if (timed) {
                // periods without a document with words are passed over
                std::vector<std::uint32_t> periods(marks);
                std::sort(periods.begin(), periods.end());
                periods.erase(std::unique(periods.begin(), periods.end()), periods.end());
                go.states = number(24);
                if (go.states < 2 || go.states > periods.size()) {
                    error("states() must be 2 or more and at most the number of periods, " + std::to_string(periods.size()));
                    return 198;
                }
                for (std::uint32_t mark : marks)
                    go.time.push_back(static_cast<std::uint32_t>(std::lower_bound(periods.begin(), periods.end(), mark) - periods.begin()));
            }
            guided = go.seeds;
            const bool pairs = global_text("TX_GUIDE") == "biterm";
            g = pairs ? tx::stm::biterm(c, go, cancel) : tx::stm::gibbs(c, response, go, cancel);
            saved.model = g.model;
            // the same model from other random starts: how close each topic's nearest counterpart is
            if (runs > 1) stability.assign(k, 0);
            for (std::size_t run = 1; run < runs; ++run) {
                go.seed = seed + run;
                const tx::stm::Model other =
                    (pairs ? tx::stm::biterm(c, go, cancel) : tx::stm::gibbs(c, response, go, cancel)).model;
                std::vector<std::pair<double, std::pair<std::size_t, std::size_t>>> close;
                for (std::size_t a = 0; a < k; ++a)
                    for (std::size_t b = 0; b < k; ++b) {
                        double ab = 0, aa = 0, bb = 0;
                        for (std::size_t w = 0; w < c.terms; ++w) {
                            const double va = saved.model.beta[a * c.terms + w], vb = other.beta[b * c.terms + w];
                            ab += va * vb, aa += va * va, bb += vb * vb;
                        }
                        close.push_back({ab / std::sqrt(aa * bb), {a, b}});
                    }
                std::sort(close.rbegin(), close.rend());
                std::vector<char> taken_a(k, 0), taken_b(k, 0);
                for (const auto& pair : close) {
                    const std::size_t a = pair.second.first, b = pair.second.second;
                    if (taken_a[a] || taken_b[b]) continue;
                    taken_a[a] = taken_b[b] = 1;
                    stability[a] += pair.first / static_cast<double>(runs - 1);
                }
            }
        } else
            saved.model = tx::stm::fit(c, x, p, options, cancel);
        words = tx::stm::describe(c, saved.model, top);
    } catch (const tx::stm::Stopped&) {
        return 1;
    }
    const tx::stm::Model& model = saved.model;
    std::vector<double> share(k, 0);
    for (std::size_t d = 0; d < used.size(); ++d)
        for (std::size_t j = 0; j < k; ++j) {
            share[j] += model.theta[d * k + j] / used.size();
            if (SF_vstore(static_cast<ST_int>(3 + p + supervised + grouped + sequential + timed + j), used[d].second, model.theta[d * k + j])) return 498;
        }
    if (supervised)
        for (std::size_t d = 0; d < used.size(); ++d)
            if (SF_vstore(static_cast<ST_int>(3 + p + 1 + k), used[d].second, g.fitted[d])) return 498;
    saved.lda = options.lda;
    saved.content = grouped;
    for (std::size_t t = 0; t < c.terms; ++t) saved.terms.push_back(m.terms[original[t]]);
    saved.biterm = !g.share.empty();
    saved.prior = saved.biterm ? g.share : sampled ? g.alpha : std::vector<double>(k, options.lda ? model.alpha : 0);
    if (saved.model.eta.empty()) {
        saved.model.eta.assign(used.size() * (k - 1), 0);
        saved.model.mu.assign(used.size() * (k - 1), 0);
        saved.model.sigma.assign((k - 1) * (k - 1), 0);
    }
    write_model(saved, argv[2]);
    double tokens = 0;
    for (double n : c.count) tokens += n;

    tx::Table table;
    table.columns = {make_column("topic", false), make_column("rank", false), make_column("prob", true),
                     make_column("beta", false), make_column("frex", true), make_column("lift", true),
                     make_column("score", true)};
    auto number_text = [](double v) {
        char b[40];
        std::snprintf(b, sizeof b, "%.17g", v);
        return std::string(b);
    };
    std::vector<std::pair<std::string, std::string>> results = {
        {"N", std::to_string(used.size())},
        {"N_terms", std::to_string(c.terms)},
        {"iterations", std::to_string(model.iterations)},
        {"converged", model.converged ? "1" : "0"},
        {"bound", number_text(model.bound)},
        {"alpha", options.lda ? number_text(model.alpha) : "."},
        {"heldout", held.doc.empty() ? "." : number_text(tx::stm::heldout_likelihood(held, model, options.group))},
        {"perplexity", options.lda ? number_text(std::exp(-model.bound / tokens)) : "."},
        {"eta", sampled ? number_text(g.eta) : "."},
        {"residual", supervised ? number_text(g.residual) : "."}};
    if (!g.state.empty()) {
        std::vector<std::uint32_t> periods(marks);
        std::sort(periods.begin(), periods.end());
        periods.erase(std::unique(periods.begin(), periods.end()), periods.end());
        results.push_back({"periods", std::to_string(periods.size())});
        for (std::size_t t = 0; t < g.state.size(); ++t)
            results.push_back({"state_" + std::to_string(t + 1), std::to_string(periods[t] + 1) + " " + std::to_string(g.state[t] + 1)});
        for (std::size_t i = 0; i < g.state_alpha.size(); ++i)
            results.push_back({"salpha_" + std::to_string(i / k + 1) + "_" + std::to_string(i % k + 1), number_text(g.state_alpha[i])});
    }
    for (std::size_t i = 0; i < g.prevalence.size(); ++i)
        results.push_back({"prevalence_" + std::to_string(i / (p + 1) + 1) + "_" + std::to_string(i % (p + 1)), number_text(g.prevalence[i])});
    if (sampled)
        for (std::size_t j = 0; j < k; ++j) {
            results.push_back({"alpha_" + std::to_string(j + 1), number_text(g.alpha[j])});
            if (supervised) results.push_back({"coefficient_" + std::to_string(j + 1), number_text(g.coefficient[j])});
            if (!g.keyword_share.empty()) results.push_back({"keyword_share_" + std::to_string(j + 1), number_text(g.keyword_share[j])});
            if (!stability.empty()) results.push_back({"stability_" + std::to_string(j + 1), number_text(stability[j])});
        }
    // guided topics that did not come out as named: not one seed word among the ten most probable words
    std::string lost;
    for (std::size_t j = 0; j < guided.size() && j < k; ++j) {
        bool found = guided[j].empty();
        for (std::uint32_t w : guided[j]) {
            std::size_t higher = 0;
            for (std::size_t v = 0; v < c.terms && higher < 10; ++v) higher += model.beta[j * c.terms + v] > model.beta[j * c.terms + w];
            found = found || higher < 10;
        }
        if (!found) lost += (lost.empty() ? "" : " ") + std::to_string(j + 1);
    }
    results.push_back({"lost", lost});
    for (std::size_t j = 0; j < k; ++j) {
        std::string label;
        for (std::size_t r = 0; r < words.prob[j].size(); ++r) {
            const std::uint32_t w = words.prob[j][r];
            table.columns[0].number.push_back(j + 1.0);
            table.columns[1].number.push_back(r + 1.0);
            table.columns[2].text.push_back(m.terms[original[w]]);
            table.columns[3].number.push_back(model.beta[j * c.terms + w]);
            table.columns[4].text.push_back(m.terms[original[words.frex[j][r]]]);
            table.columns[5].text.push_back(m.terms[original[words.lift[j][r]]]);
            table.columns[6].text.push_back(m.terms[original[words.score[j][r]]]);
            if (r < 6) label += (label.empty() ? "" : " ") + brief(m.terms[original[w]]);
        }
        const std::string n = std::to_string(j + 1);
        results.push_back({"words_" + n, label});
        results.push_back({"share_" + n, number_text(share[j])});
        results.push_back({"coherence_" + n, number_text(words.coherence[j])});
        results.push_back({"exclusivity_" + n, number_text(words.exclusivity[j])});
    }
    if (grouped && !model.content.empty()) {  // after the words overall (group 0), each group's own
        tx::Column group = make_column("group", false);
        group.number.assign(table.columns[0].number.size(), 0);
        const std::size_t groups = model.content.size() / (k * c.terms);
        for (std::size_t g = 0; g < groups; ++g)
            for (std::size_t j = 0; j < k; ++j) {
                const double* row = &model.content[(g * k + j) * c.terms];
                std::vector<std::uint32_t> order(c.terms);
                for (std::size_t w = 0; w < c.terms; ++w) order[w] = static_cast<std::uint32_t>(w);
                const std::size_t shown = std::min(top, c.terms);
                std::partial_sort(order.begin(), order.begin() + shown, order.end(), [&](std::uint32_t a, std::uint32_t b) {
                    return row[a] > row[b] || (row[a] == row[b] && a < b);
                });
                for (std::size_t r = 0; r < shown; ++r) {
                    table.columns[0].number.push_back(j + 1.0);
                    table.columns[1].number.push_back(r + 1.0);
                    table.columns[2].text.push_back(m.terms[original[order[r]]]);
                    table.columns[3].number.push_back(row[order[r]]);
                    for (std::size_t col = 4; col < 7; ++col) table.columns[col].text.push_back("");
                    group.number.push_back(g + 1.0);
                }
            }
        table.columns.push_back(std::move(group));
    }
    table.rows = table.columns[0].number.size();
    return offer(std::move(table), std::move(results));
}

// keeplinks <file>; variables from, to: identifiers of linked documents.
ST_retcode keeplinks_request(int argc, char* argv[]) {
    if (argc != 2 || SF_nvars() != 2) return 198;
    std::ofstream out(argv[1], std::ios::binary);
    std::string from, to;
    for (ST_int j = SF_in1(); j <= SF_in2(); ++j) {
        ST_retcode rc = read_value(1, j, from);
        if (!rc) rc = read_value(2, j, to);
        if (rc) return rc;
        out << from << '\n' << to << '\n';
    }
    return out.flush() ? 0 : 603;
}

// The documents of a dtm that are in the data, as a corpus over the words they use; variables 1 text, 2 id.
ST_retcode chosen_documents(const tx::Dtm& m, tx::stm::Corpus& c, std::vector<ST_int>& used,
                            std::vector<std::uint32_t>& original, std::vector<std::string>& ids) {
    std::vector<ST_int> obs;
    std::vector<std::size_t> at;
    if (ST_retcode rc = match_docs(m.docs, obs, at, true)) return rc;
    std::vector<std::int64_t> term(m.terms.size(), -1);
    for (std::size_t i = 0; i < obs.size(); ++i) {
        if (m.first[at[i] + 1] == m.first[at[i]]) continue;
        for (std::uint64_t n = m.first[at[i]]; n < m.first[at[i] + 1]; ++n) {
            std::int64_t& t = term[m.term[n]];
            if (t < 0) t = static_cast<std::int64_t>(original.size()), original.push_back(m.term[n]);
            c.term.push_back(static_cast<std::uint32_t>(t));
            c.count.push_back(static_cast<double>(m.count[n]));
        }
        c.first.push_back(c.term.size());
        used.push_back(obs[i]);
        ids.push_back(m.docs.ids[at[i]]);
    }
    c.terms = original.size();
    if (used.size() < 2 || c.terms < 2) {
        error("fewer than 2 documents with words");
        return 2001;
    }
    return 0;
}

// normalize <kinds, a string of 0 and 1> <drop> <word list or empty> <file>; variable text. Writes for each observation
// its number, the length of the new text in bytes and the text.
ST_retcode normalize_request(int argc, char* argv[]) {
    if (argc != 5) return 198;
    tx::Normalize o;
    for (std::size_t i = 0; i < tx::Normalize::kinds && argv[1][i]; ++i) o.on[i] = argv[1][i] == '1';
    o.drop = argv[2][0] == '1';
    if (argv[3][0]) {
        std::ifstream in(argv[3], std::ios::binary);
        if (!in) {
            error(std::string("cannot read ") + argv[3]);
            return 601;
        }
        std::string line;
        while (std::getline(in, line)) {
            if (!line.empty() && line.back() == '\r') line.pop_back();
            const auto tab = line.find('\t');
            if (line.empty()) continue;
            if (tab == std::string::npos || !tab) {
                error("words() file: each line is a word, a tab and what to put instead");
                return 198;
            }
            o.own.emplace(tx::lowercase(line.substr(0, tab)), line.substr(tab + 1));
        }
        o.on[tx::Normalize::dictionary] = !o.own.empty();
    }
    std::ofstream out(argv[4], std::ios::binary | std::ios::trunc);
    std::array<std::size_t, tx::Normalize::kinds> found{};
    std::string text;
    std::size_t changed = 0;
    for (ST_int j = SF_in1(); j <= SF_in2(); ++j) {
        if (!SF_ifobs(j)) continue;
        if (ST_retcode rc = read_text(1, j, text)) return rc;
        const std::string made = tx::normalize(text, o, found);
        changed += made != text;
        out << j << '\n' << made.size() << '\n' << made;
    }
    const char* names[] = {"emoji", "emoticons", "slang", "contractions", "elongation", "hashtags", "urls", "mentions", "words"};
    std::vector<std::pair<std::string, std::string>> results = {{"N_changed", std::to_string(changed)}};
    for (std::size_t i = 0; i < tx::Normalize::kinds; ++i)
        results.push_back({std::string("N_") + names[i], std::to_string(found[i])});
    return report(results);
}

std::string full(double v) {
    char b[40];
    std::snprintf(b, sizeof b, "%.17g", v);
    return std::string(b);
}

tx::Table nubbi_pairs;

// blockmodel <k> <iterations> <alpha> <one> <zero> <directed> <starts> <seed>; variables from, to. Offers the nodes
// with their shares; returns the block matrix.
ST_retcode blockmodel_request(int argc, char* argv[]) {
    if (argc != 9) return 198;
    auto number = [&](int i) { return std::strtod(argv[i], nullptr); };
    tx::block::Options o;
    o.k = static_cast<std::size_t>(number(1));
    o.iterations = static_cast<std::size_t>(number(2));
    o.alpha = number(3), o.one = number(4), o.zero = number(5);
    o.directed = number(6) != 0;
    o.starts = static_cast<std::size_t>(number(7));
    o.seed = static_cast<std::uint64_t>(number(8));
    std::unordered_map<std::string, std::uint32_t> where;
    std::vector<std::string> names;
    std::set<std::pair<std::uint32_t, std::uint32_t>> pairs;
    std::string value;
    for (ST_int obs = SF_in1(); obs <= SF_in2(); ++obs) {
        if (!SF_ifobs(obs)) continue;
        std::uint32_t end[2] = {tx::block::kNoEntity, tx::block::kNoEntity};
        for (int side = 0; side < 2; ++side) {
            if (ST_retcode rc = read_value(side + 1, obs, value)) return rc;
            if (value.empty() || value == ".") continue;
            const auto at = where.emplace(value, static_cast<std::uint32_t>(names.size()));
            if (at.second) names.push_back(value);
            end[side] = at.first->second;
        }
        if (end[0] == tx::block::kNoEntity || end[1] == tx::block::kNoEntity || end[0] == end[1]) continue;
        if (!o.directed && end[0] > end[1]) std::swap(end[0], end[1]);
        pairs.insert({end[0], end[1]});
    }
    const std::size_t nodes = names.size(), k = o.k;
    if (nodes < 3 || pairs.empty()) {
        error("fewer than 3 nodes joined by links");
        return 2001;
    }
    if (nodes > 5000) {
        error("the model looks at every pair of nodes: use at most 5000 of them");
        return 198;
    }
    if (k > nodes) {
        error("there are more blocks (" + std::to_string(k) + ") than nodes (" + std::to_string(nodes) + ")");
        return 198;
    }
    const std::vector<std::pair<std::uint32_t, std::uint32_t>> links(pairs.begin(), pairs.end());
    tx::block::Model m;
    if (!tx::block::blockmodel(nodes, links, o, []() {
            SF_poll();
            return SW_stopflag != 0;
        }, m))
        return 1;
    tx::Table table;
    table.columns = {make_column("node", true), make_column("block", false), make_column("outdegree", false),
                     make_column("indegree", false)};
    for (std::size_t c = 0; c < k; ++c) table.columns.push_back(make_column(("share" + std::to_string(c + 1)).c_str(), false));
    std::vector<double> out(nodes, 0), in(nodes, 0);
    for (const auto& l : links) {
        out[l.first] += 1, in[l.second] += 1;
        if (!o.directed) out[l.second] += 1, in[l.first] += 1;
    }
    for (std::size_t i = 0; i < nodes; ++i) {
        const double* share = &m.share[i * k];
        table.columns[0].text.push_back(names[i]);
        table.columns[1].number.push_back(static_cast<double>(std::max_element(share, share + k) - share + 1));
        table.columns[2].number.push_back(out[i]);
        table.columns[3].number.push_back(in[i]);
        for (std::size_t c = 0; c < k; ++c) table.columns[4 + c].number.push_back(share[c]);
    }
    table.rows = nodes;
    std::vector<std::pair<std::string, std::string>> results = {{"N", std::to_string(nodes)},
        {"N_links", std::to_string(links.size())}, {"loglik", full(m.loglik)}};
    for (std::size_t a = 0; a < k * k; ++a) results.push_back({"b_" + std::to_string(a + 1), full(m.link[a])});
    return offer(std::move(table), std::move(results));
}

// nubbi <dtm> <k> <j> <iterations> <alpha> <eta> <xi> <seed>; variables text, id, entity, other.
// Offers the entities with their shares; request nubbipairs then offers the pairs.
ST_retcode nubbi_request(int argc, char* argv[]) {
    if (argc != 9) return 198;
    tx::Dtm m;
    tx::load(m, argv[1]);
    auto number = [&](int i) { return std::strtod(argv[i], nullptr); };
    tx::block::NubbiOptions o;
    o.k = static_cast<std::size_t>(number(2));
    o.j = static_cast<std::size_t>(number(3));
    o.iterations = static_cast<std::size_t>(number(4));
    o.alpha = number(5), o.eta = number(6), o.xi = number(7);
    o.seed = static_cast<std::uint64_t>(number(8));
    tx::stm::Corpus c;
    std::vector<ST_int> used;
    std::vector<std::uint32_t> original;
    std::vector<std::string> ids;
    if (ST_retcode rc = chosen_documents(m, c, used, original, ids)) return rc;
    std::unordered_map<std::string, std::uint32_t> where;
    std::vector<std::string> names;
    std::map<std::pair<std::uint32_t, std::uint32_t>, std::uint32_t> pairs;
    std::vector<std::pair<std::uint32_t, std::uint32_t>> ends;
    std::vector<tx::block::NubbiDoc> docs(used.size());
    std::vector<std::size_t> alone, together;
    std::string value;
    for (std::size_t d = 0; d < used.size(); ++d) {
        std::uint32_t end[2] = {tx::block::kNoEntity, tx::block::kNoEntity};
        for (int side = 0; side < 2; ++side) {
            if (ST_retcode rc = read_value(side + 3, used[d], value)) return rc;
            if (value.empty() || value == ".") continue;
            const auto at = where.emplace(value, static_cast<std::uint32_t>(names.size()));
            if (at.second) names.push_back(value), alone.push_back(0), together.push_back(0);
            end[side] = at.first->second;
        }
        if (end[0] == tx::block::kNoEntity) std::swap(end[0], end[1]);
        if (end[0] == tx::block::kNoEntity) {
            error("every document needs an entity: " + ids[d] + " has none");
            return 459;
        }
        if (end[1] == end[0]) end[1] = tx::block::kNoEntity;
        docs[d].first = end[0];
        if (end[1] == tx::block::kNoEntity) {
            ++alone[end[0]];
            continue;
        }
        if (end[0] > end[1]) std::swap(end[0], end[1]);
        const auto at = pairs.emplace(std::make_pair(end[0], end[1]), static_cast<std::uint32_t>(ends.size()));
        if (at.second) ends.push_back({end[0], end[1]});
        docs[d] = {end[0], end[1], at.first->second};
        ++together[end[0]], ++together[end[1]];
    }
    if (ends.empty()) {
        error("no document is about two entities");
        return 2000;
    }
    const std::size_t entities = names.size(), k = o.k, j = o.j;
    if (k > docs.size() || j > docs.size()) {
        error("there are more topics than documents (" + std::to_string(docs.size()) + ")");
        return 198;
    }
    tx::block::Nubbi r;
    if (!tx::block::nubbi(c.first, c.term, c.count, c.terms, docs, entities, ends.size(), o, []() {
            SF_poll();
            return SW_stopflag != 0;
        }, r))
        return 1;
    auto label = [&](const std::vector<double>& words, std::size_t t) {
        std::vector<std::uint32_t> order(c.terms);
        for (std::size_t w = 0; w < c.terms; ++w) order[w] = static_cast<std::uint32_t>(w);
        const std::size_t shown = std::min<std::size_t>(6, c.terms);
        const double* row = &words[t * c.terms];
        std::partial_sort(order.begin(), order.begin() + shown, order.end(),
                          [&](std::uint32_t a, std::uint32_t b) { return row[a] > row[b] || (row[a] == row[b] && a < b); });
        std::string out;
        for (std::size_t w = 0; w < shown; ++w) out += (w ? " " : "") + brief(m.terms[original[order[w]]]);
        return out;
    };
    nubbi_pairs = tx::Table();
    nubbi_pairs.columns = {make_column("entity", true), make_column("other", true), make_column("from_entity", false),
                           make_column("from_other", false), make_column("from_pair", false)};
    for (std::size_t t = 0; t < j; ++t)
        nubbi_pairs.columns.push_back(make_column(("relation" + std::to_string(t + 1)).c_str(), false));
    for (std::size_t p = 0; p < ends.size(); ++p) {
        nubbi_pairs.columns[0].text.push_back(names[ends[p].first]);
        nubbi_pairs.columns[1].text.push_back(names[ends[p].second]);
        for (std::size_t s = 0; s < 3; ++s) nubbi_pairs.columns[2 + s].number.push_back(r.source[p * 3 + s]);
        for (std::size_t t = 0; t < j; ++t) nubbi_pairs.columns[5 + t].number.push_back(r.pair[p * j + t]);
    }
    nubbi_pairs.rows = ends.size();
    tx::Table table;
    table.columns = {make_column("entity", true), make_column("alone", false), make_column("together", false)};
    for (std::size_t t = 0; t < k; ++t) table.columns.push_back(make_column(("topic" + std::to_string(t + 1)).c_str(), false));
    for (std::size_t e = 0; e < entities; ++e) {
        table.columns[0].text.push_back(names[e]);
        table.columns[1].number.push_back(static_cast<double>(alone[e]));
        table.columns[2].number.push_back(static_cast<double>(together[e]));
        for (std::size_t t = 0; t < k; ++t) table.columns[3 + t].number.push_back(r.entity[e * k + t]);
    }
    table.rows = entities;
    std::vector<std::pair<std::string, std::string>> results = {{"N", std::to_string(used.size())},
        {"N_terms", std::to_string(c.terms)}, {"N_entities", std::to_string(entities)},
        {"N_pairs", std::to_string(ends.size())}};
    for (std::size_t t = 0; t < k; ++t) results.push_back({"words_" + std::to_string(t + 1), label(r.topic, t)});
    for (std::size_t t = 0; t < j; ++t) results.push_back({"relation_" + std::to_string(t + 1), label(r.relation, t)});
    return offer(std::move(table), std::move(results));
}

// rtm <dtm> <links file> <k> <iterations> <alpha> <eta> <negatives> <seed> <top> <suggest>; variables text, id, k shares.
ST_retcode rtm_request(int argc, char* argv[]) {
    if (argc != 11) return 198;
    tx::Dtm m;
    tx::load(m, argv[1]);
    auto number = [&](int i) { return static_cast<std::size_t>(std::strtoull(argv[i], nullptr, 10)); };
    tx::stm::Corpus c;
    std::vector<ST_int> used;
    std::vector<std::uint32_t> original;
    std::vector<std::string> ids;
    if (ST_retcode rc = chosen_documents(m, c, used, original, ids)) return rc;
    if (number(3) > used.size()) {
        error("there are more topics (" + std::to_string(number(3)) + ") than documents with words (" + std::to_string(used.size()) + ")");
        return 198;
    }
    std::unordered_map<std::string, std::uint32_t> where;
    for (std::size_t d = 0; d < ids.size(); ++d) where.emplace(ids[d], static_cast<std::uint32_t>(d));
    std::set<std::pair<std::uint32_t, std::uint32_t>> pairs;
    std::ifstream in(argv[2], std::ios::binary);
    std::string from, to;
    std::size_t outside = 0;
    while (std::getline(in, from) && std::getline(in, to)) {
        if (!from.empty() && from.back() == '\r') from.pop_back();
        if (!to.empty() && to.back() == '\r') to.pop_back();
        const auto a = where.find(from), b = where.find(to);
        if (a == where.end() || b == where.end() || a->second == b->second) ++outside;
        else pairs.insert({std::min(a->second, b->second), std::max(a->second, b->second)});
    }
    if (pairs.empty()) {
        error("no link joins two of the documents");
        return 2000;
    }
    tx::stm::RelationalOptions o;
    o.k = number(3);
    o.iterations = number(4);
    o.alpha = std::strtod(argv[5], nullptr);
    o.eta = std::strtod(argv[6], nullptr);
    o.negatives = std::strtod(argv[7], nullptr);
    o.seed = number(8);
    const std::size_t top = number(9), suggest = number(10), k = o.k;
    const std::vector<std::pair<std::uint32_t, std::uint32_t>> links(pairs.begin(), pairs.end());
    tx::stm::Relational r;
    try {
        r = tx::stm::relational(c, links, o, []() {
            SF_poll();
            return SW_stopflag != 0;
        });
    } catch (const tx::stm::Stopped&) {
        return 1;
    }
    const std::vector<double>& theta = r.model.theta;
    for (std::size_t d = 0; d < used.size(); ++d)
        for (std::size_t j = 0; j < k; ++j)
            if (SF_vstore(static_cast<ST_int>(3 + j), used[d], theta[d * k + j])) return 498;
    auto exact = [](double v) {
        char b[40];
        std::snprintf(b, sizeof b, "%.17g", v);
        return std::string(b);
    };
    std::vector<std::pair<std::string, std::string>> results = {{"N", std::to_string(used.size())},
        {"N_terms", std::to_string(c.terms)}, {"N_links", std::to_string(links.size())},
        {"N_dropped", std::to_string(outside)}, {"intercept", exact(r.intercept)}};
    for (std::size_t j = 0; j < k; ++j) {
        results.push_back({"weight_" + std::to_string(j + 1), exact(r.weight[j])});
        std::vector<std::uint32_t> order(c.terms);
        for (std::size_t w = 0; w < c.terms; ++w) order[w] = static_cast<std::uint32_t>(w);
        const std::size_t shown = std::min<std::size_t>(6, c.terms);
        const double* row = &r.model.beta[j * c.terms];
        std::partial_sort(order.begin(), order.begin() + shown, order.end(),
                          [&](std::uint32_t a, std::uint32_t b) { return row[a] > row[b] || (row[a] == row[b] && a < b); });
        std::string label;
        for (std::size_t w = 0; w < shown; ++w) label += (w ? " " : "") + brief(m.terms[original[order[w]]]);
        results.push_back({"words_" + std::to_string(j + 1), label});
    }
    tx::Table table;
    if (suggest) {  // for each document the unlinked ones it is likeliest to be linked with
        if (used.size() > 20000) {
            error("suggest() compares every pair of documents: use at most 20000");
            return 198;
        }
        table.columns = {make_column("docid", true), make_column("other", true), make_column("rank", false),
                         make_column("probability", false)};
        for (std::size_t d = 0; d < used.size(); ++d) {
            SF_poll();
            if (SW_stopflag) return 1;
            std::vector<std::pair<double, std::size_t>> best;
            for (std::size_t e = 0; e < used.size(); ++e) {
                if (e == d || pairs.count({static_cast<std::uint32_t>(std::min(d, e)), static_cast<std::uint32_t>(std::max(d, e))}))
                    continue;
                double s = r.intercept;
                for (std::size_t j = 0; j < k; ++j) s += r.weight[j] * theta[d * k + j] * theta[e * k + j];
                best.push_back({-std::exp(std::min(s, 0.0)), e});
            }
            const std::size_t shown = std::min(top, best.size());
            std::partial_sort(best.begin(), best.begin() + shown, best.end());
            for (std::size_t i = 0; i < shown; ++i) {
                table.columns[0].text.push_back(ids[d]);
                table.columns[1].text.push_back(ids[best[i].second]);
                table.columns[2].number.push_back(i + 1.0);
                table.columns[3].number.push_back(-best[i].first);
            }
        }
        table.rows = table.columns[2].number.size();
    }
    return offer(std::move(table), std::move(results));
}

// hlda <dtm> <depth> <iterations> <alpha> <gamma> <eta> <seed> <top>; variables text, id, depth nodes, depth shares.
ST_retcode hlda_request(int argc, char* argv[]) {
    if (argc != 9) return 198;
    tx::Dtm m;
    tx::load(m, argv[1]);
    auto number = [&](int i) { return static_cast<std::size_t>(std::strtoull(argv[i], nullptr, 10)); };
    tx::stm::Corpus c;
    std::vector<ST_int> used;
    std::vector<std::uint32_t> original;
    std::vector<std::string> ids;
    if (ST_retcode rc = chosen_documents(m, c, used, original, ids)) return rc;
    tx::stm::TreeOptions o;
    o.depth = number(2);
    o.iterations = number(3);
    o.alpha = std::strtod(argv[4], nullptr);
    o.gamma = std::strtod(argv[5], nullptr);
    o.eta = std::strtod(argv[6], nullptr);
    o.seed = number(7);
    tx::stm::Tree t;
    try {
        t = tx::stm::tree(c, o, number(8), []() {
            SF_poll();
            return SW_stopflag != 0;
        });
    } catch (const tx::stm::Stopped&) {
        return 1;
    }
    for (std::size_t d = 0; d < used.size(); ++d)
        for (std::size_t l = 0; l < o.depth; ++l) {
            if (SF_vstore(static_cast<ST_int>(3 + l), used[d], t.path[d * o.depth + l] + 1.0)) return 498;
            if (SF_vstore(static_cast<ST_int>(3 + o.depth + l), used[d], t.share[d * o.depth + l])) return 498;
        }
    tx::Table table;
    table.columns = {make_column("node", false), make_column("parent", false), make_column("level", false),
                     make_column("documents", false), make_column("words", true)};
    for (std::size_t i = 0; i < t.nodes.size(); ++i) {
        const auto& node = t.nodes[i];
        std::string words;
        for (const auto& w : node.words) words += (words.empty() ? "" : " ") + brief(m.terms[original[w.first]]);
        table.columns[0].number.push_back(i + 1.0);
        table.columns[1].number.push_back(node.parent < 0 ? 0 : node.parent + 1.0);
        table.columns[2].number.push_back(node.level + 1.0);
        table.columns[3].number.push_back(static_cast<double>(node.documents));
        table.columns[4].text.push_back(words.substr(0, clipped(words, 2045)));
    }
    table.rows = t.nodes.size();
    const std::string n = std::to_string(used.size()), nodes = std::to_string(t.nodes.size()), terms = std::to_string(c.terms);
    return offer(std::move(table), {{"N", n}, {"N_nodes", nodes}, {"N_terms", terms}});
}

// infer <model file> <dtm> <threads>; variables text, id, k proportions.
ST_retcode infer_request(int argc, char* argv[]) {
    if (argc != 4) return 198;
    const SavedModel s = read_model(argv[1]);
    if (s.terms.empty()) {
        error("this model was saved by an earlier release; fit it again");
        return 459;
    }
    // with a content covariate, beta is the groups' words weighted by their documents: stm's contentPrior "Average"
    tx::Dtm m;
    tx::load(m, argv[2]);
    const std::size_t k = s.model.k;
    std::vector<ST_int> obs;
    std::vector<std::size_t> at;
    if (ST_retcode rc = match_docs(m.docs, obs, at, true)) return rc;
    std::unordered_map<std::string, std::uint32_t> known;
    for (std::size_t t = 0; t < s.terms.size(); ++t) known.emplace(s.terms[t], static_cast<std::uint32_t>(t));
    tx::stm::Corpus c;
    c.terms = s.terms.size();
    std::vector<ST_int> used;
    double all = 0, seen = 0;
    for (std::size_t i = 0; i < obs.size(); ++i) {
        std::vector<std::pair<std::uint32_t, double>> words;
        for (std::uint64_t n = m.first[at[i]]; n < m.first[at[i] + 1]; ++n) {
            all += m.count[n];
            const auto it = known.find(m.terms[m.term[n]]);
            if (it != known.end()) words.push_back({it->second, static_cast<double>(m.count[n])}), seen += m.count[n];
        }
        if (words.empty()) continue;
        std::sort(words.begin(), words.end());
        for (const auto& w : words) c.term.push_back(w.first), c.count.push_back(w.second);
        c.first.push_back(c.term.size());
        used.push_back(obs[i]);
    }
    if (used.empty()) {
        error("no document has a word the model knows");
        return 2000;
    }
    std::vector<double> prior;
    if (!s.lda) {
        const std::size_t n = s.docs.ids.size();
        prior.assign(k - 1, 0);
        for (std::size_t d = 0; d < n; ++d)
            for (std::size_t j = 0; j + 1 < k; ++j) prior[j] += s.model.mu[d * (k - 1) + j] / static_cast<double>(n);
    }
    tx::stm::Model model = s.model;
    if (!s.lda) {
        // as stm's fitNewDocuments: the average prior also carries how far the covariates moved the documents' means
        const std::size_t n = s.docs.ids.size(), q = k - 1;
        for (std::size_t d = 0; d < n; ++d)
            for (std::size_t a = 0; a < q; ++a)
                for (std::size_t b = 0; b < q; ++b) {
                    const double ea = s.model.eta[d * q + a], eb = s.model.eta[d * q + b];
                    model.sigma[a * q + b] += ((ea - prior[a]) * (eb - prior[b]) -
                                               (ea - s.model.mu[d * q + a]) * (eb - s.model.mu[d * q + b])) /
                                              static_cast<double>(n);
                }
    }
    model.prior = s.lda ? s.prior : std::vector<double>();
    model.alpha = 0;
    for (double a : model.prior) model.alpha += a / static_cast<double>(k);
    std::vector<double> theta;
    try {
        theta = s.biterm ? tx::stm::biterm_proportions(c, s.model.beta, s.prior)
                         : tx::stm::infer(c, model, prior, threads_from(argv[3]), []() {
                               SF_poll();
                               return SW_stopflag != 0;
                           });
    } catch (const tx::stm::Stopped&) {
        return 1;
    }
    double loglik = 0;
    for (std::size_t d = 0; d < used.size(); ++d) {
        for (std::size_t j = 0; j < k; ++j)
            if (SF_vstore(static_cast<ST_int>(3 + j), used[d], theta[d * k + j])) return 498;
        for (std::uint64_t i = c.first[d]; i < c.first[d + 1]; ++i) {
            double p = 0;
            for (std::size_t j = 0; j < k; ++j) p += theta[d * k + j] * model.beta[j * c.terms + c.term[i]];
            loglik += c.count[i] * std::log(p);
        }
    }
    return report({{"N", std::to_string(used.size())},
                   {"known", std::to_string(seen / all)},
                   {"perplexity", std::to_string(std::exp(-loglik / seen))}});
}

// decompose <dtm> <lsa|ca> <k> <count|tfidf|logentropy> <principal 0|1>; variables text, id, k coordinates.
ST_retcode decompose_request(int argc, char* argv[]) {
    if (argc != 6) return 198;
    tx::Dtm m;
    tx::load(m, argv[1]);
    const bool ca = std::strcmp(argv[2], "ca") == 0, principal = std::strcmp(argv[5], "1") == 0;
    const std::string weight = argv[4];
    const std::size_t wanted = static_cast<std::size_t>(std::strtoull(argv[3], nullptr, 10));
    std::vector<ST_int> obs;
    std::vector<std::size_t> at;
    if (ST_retcode rc = match_docs(m.docs, obs, at, true)) return rc;
    std::vector<std::int64_t> column(m.terms.size(), -1);
    std::vector<std::uint32_t> original;
    std::vector<ST_int> used;
    std::vector<std::uint64_t> first{0};
    std::vector<std::uint32_t> term;
    std::vector<double> value;
    for (std::size_t i = 0; i < obs.size(); ++i) {
        if (m.first[at[i] + 1] == m.first[at[i]]) continue;
        for (std::uint64_t n = m.first[at[i]]; n < m.first[at[i] + 1]; ++n) {
            std::int64_t& c = column[m.term[n]];
            if (c < 0) c = static_cast<std::int64_t>(original.size()), original.push_back(m.term[n]);
            term.push_back(static_cast<std::uint32_t>(c));
            value.push_back(static_cast<double>(m.count[n]));
        }
        first.push_back(term.size());
        used.push_back(obs[i]);
    }
    const std::size_t rows = used.size(), cols = original.size();
    if (rows < 3 || cols < 3) {
        error("at least 3 documents with words and 3 words are needed");
        return 2001;
    }
    std::vector<double> row(rows, 0), col(cols, 0), docs_with(cols, 0), entropy(cols, 0);
    double total = 0, inertia = 0;
    for (std::size_t r = 0; r < rows; ++r)
        for (std::uint64_t i = first[r]; i < first[r + 1]; ++i)
            row[r] += value[i], col[term[i]] += value[i], ++docs_with[term[i]], total += value[i];
    for (std::size_t i = 0; i < term.size(); ++i) {
        const double p = value[i] / col[term[i]];
        entropy[term[i]] += p * std::log(p);
    }
    for (std::size_t r = 0; r < rows; ++r)
        for (std::uint64_t i = first[r]; i < first[r + 1]; ++i) {
            const std::size_t c = term[i];
            if (ca)
                value[i] /= std::sqrt(row[r] * col[c]), inertia += value[i] * value[i];
            else if (weight == "tfidf")
                value[i] *= std::log(rows / docs_with[c]);
            else if (weight == "logentropy")
                value[i] = std::log(value[i] + 1) * (1 + entropy[c] / std::log(static_cast<double>(rows)));
        }
    tx::Svd svd;
    const std::size_t skip = ca ? 1 : 0;  // correspondence analysis: the first dimension is the margins themselves
    if (!tx::leading_svd(rows, cols, first, term, value, wanted + skip, []() {
            SF_poll();
            return SW_stopflag != 0;
        }, svd))
        return 1;
    const std::size_t k = svd.k > skip ? svd.k - skip : 0;
    if (!k) {
        error("the matrix has no dimension to show");
        return 2001;
    }
    // loadings by dimension: rows and columns
    auto row_value = [&](std::size_t r, std::size_t j) {
        const double d = svd.d[j + skip], u = svd.u[r * svd.k + j + skip];
        if (!ca) return u * d;
        return u / std::sqrt(row[r] / total) * (principal ? d : 1);
    };
    auto column_value = [&](std::size_t c, std::size_t j) {
        const double d = svd.d[j + skip], v = svd.v[c * svd.k + j + skip];
        if (!ca) return v * d;
        return v / std::sqrt(col[c] / total) * (principal ? d : 1);
    };
    for (std::size_t r = 0; r < rows; ++r)
        for (std::size_t j = 0; j < wanted; ++j)
            if (SF_vstore(static_cast<ST_int>(3 + j), used[r], j < k ? row_value(r, j) : SV_missval)) return 498;
    tx::Table table;
    tx::Column word = make_column("word", true), count = make_column("count", false);
    for (std::size_t c = 0; c < cols; ++c) word.text.push_back(m.terms[original[c]]), count.number.push_back(col[c]);
    table.columns = {std::move(word), std::move(count)};
    for (std::size_t j = 0; j < k; ++j) {
        tx::Column x = make_column("", false);
        x.name = "dim" + std::to_string(j + 1);
        for (std::size_t c = 0; c < cols; ++c) x.number.push_back(column_value(c, j));
        table.columns.push_back(std::move(x));
    }
    table.rows = cols;
    std::vector<std::pair<std::string, std::string>> results = {
        {"N", std::to_string(rows)}, {"N_terms", std::to_string(cols)}, {"k", std::to_string(k)}};
    auto exact = [](double v) {
        char b[40];
        std::snprintf(b, sizeof b, "%.17g", v);
        return std::string(b);
    };
    for (std::size_t j = 0; j < k; ++j) results.push_back({"d_" + std::to_string(j + 1), exact(svd.d[j + skip])});
    if (ca) results.push_back({"inertia", exact(inertia - 1)});
    return offer(std::move(table), std::move(results));
}

// summarize <threshold> <damping> <sentences>; variables text, id[, summary].
// keywords <language> <most words> <least count>: keyword phrases of all texts together.
ST_retcode keywords_request(int argc, char* argv[]) {
    if (argc != 4) return 198;
    const std::vector<std::string>* stop = tx::stopwords_of(argv[1]);
    if (!stop) return 198;
    std::vector<std::string> texts;
    std::string text;
    for (ST_int j = SF_in1(); j <= SF_in2(); ++j) {
        if (!SF_ifobs(j)) continue;
        const ST_retcode rc = read_text(1, j, text);
        if (rc) return rc;
        texts.push_back(text);
    }
    const auto found = tx::rake(texts, *stop, std::strtoull(argv[2], nullptr, 10), std::strtoull(argv[3], nullptr, 10));
    tx::Table table;
    table.columns = {make_column("keyword", true), make_column("words", false), make_column("count", false),
                     make_column("score", false)};
    for (const auto& k : found) {
        table.columns[0].text.push_back(k.text.substr(0, clipped(k.text, 2045)));
        table.columns[1].number.push_back(static_cast<double>(k.words));
        table.columns[2].number.push_back(static_cast<double>(k.count));
        table.columns[3].number.push_back(k.score);
    }
    table.rows = found.size();
    const std::string n = std::to_string(texts.size()), kept = std::to_string(found.size());
    return offer(std::move(table), {{"N", n}, {"N_keywords", kept}});
}

ST_retcode summarize_request(int argc, char* argv[]) {
    if (argc != 4) return 198;
    const std::size_t wanted = static_cast<std::size_t>(std::strtoull(argv[3], nullptr, 10));
    std::vector<ST_int> obs;
    std::vector<std::string> texts, ids;
    std::string text, id;
    for (ST_int j = SF_in1(); j <= SF_in2(); ++j) {
        if (!SF_ifobs(j)) continue;
        ST_retcode rc = read_text(1, j, text);
        if (!rc) rc = read_value(2, j, id);
        if (rc) return rc;
        texts.push_back(text);
        ids.push_back(id);
        obs.push_back(j);
    }
    const auto sentences = tx::lexrank(texts, std::strtod(argv[1], nullptr), std::strtod(argv[2], nullptr), []() {
        SF_poll();
        return SW_stopflag != 0;
    });
    if (SW_stopflag) return 1;
    tx::Table table;
    table.columns = {make_column("docid", true), make_column("sentence", false), make_column("rank", false),
                     make_column("score", false), make_column("text", true)};
    std::vector<std::string> summary(texts.size());  // the kept sentences of each document, in their order
    for (const auto& s : sentences) {
        if (s.rank > wanted) continue;
        std::string& joined = summary[s.document];
        joined += (joined.empty() ? "" : " ") + texts[s.document].substr(s.start, s.length);
        table.columns[0].text.push_back(ids[s.document]);
        table.columns[1].number.push_back(s.number);
        table.columns[2].number.push_back(s.rank);
        table.columns[3].number.push_back(s.score);
        const std::string piece = texts[s.document].substr(s.start, s.length);
        table.columns[4].text.push_back(piece.substr(0, clipped(piece, 2045)));
    }
    table.rows = table.columns[1].number.size();
    if (SF_nvars() > 2)
        for (std::size_t d = 0; d < obs.size(); ++d) {
            std::string s = summary[d].substr(0, clipped(summary[d], 2045));
            if (SF_sstore(3, obs[d], &s[0])) return 498;
        }
    const std::string n = std::to_string(sentences.size()), documents = std::to_string(texts.size()),
                      kept = std::to_string(table.rows);
    return offer(std::move(table), {{"N_sentences", n}, {"N", documents}, {"N_kept", kept}});
}

// coherence <vectors file>; variables text, id, result: the mean cosine between each sentence and the next.
ST_retcode coherence_request(int argc, char* argv[]) {
    if (argc != 2) return 198;
    std::ifstream in(argv[1], std::ios::binary);
    std::size_t dim = 0;
    in >> dim;
    in.ignore();
    if (!dim || dim > 100000) return 198;
    std::unordered_map<std::string, std::vector<float>> vectors;
    std::string word;
    while (std::getline(in, word)) {
        std::vector<float> v(dim);
        if (!in.read(reinterpret_cast<char*>(v.data()), static_cast<std::streamsize>(dim * sizeof(float)))) break;
        vectors.emplace(word, std::move(v));
    }
    std::string text;
    std::vector<tx::Piece> pieces;
    std::size_t done = 0;
    for (ST_int j = SF_in1(); j <= SF_in2(); ++j) {
        if (!SF_ifobs(j)) continue;
        if (ST_retcode rc = read_text(1, j, text)) return rc;
        std::vector<double> before, now(dim);
        double sum = 0;
        std::size_t pairs = 0;
        for (const auto& part : tx::segments(text, tx::Unit::sentence, 1, 0)) {
            const std::string s = text.substr(part.first, part.second);
            tx::split(s, true, pieces);
            now.assign(dim, 0);
            bool any = false;
            for (const auto& p : pieces) {
                if (p.kind != tx::Kind::word) continue;
                const auto it = vectors.find(tx::lowercase(s.substr(p.start, p.length)));
                if (it == vectors.end()) continue;
                any = true;
                for (std::size_t c = 0; c < dim; ++c) now[c] += it->second[c];
            }
            if (!any) continue;
            if (!before.empty()) {
                double ab = 0, aa = 0, bb = 0;
                for (std::size_t c = 0; c < dim; ++c) ab += now[c] * before[c], aa += now[c] * now[c], bb += before[c] * before[c];
                if (aa > 0 && bb > 0) sum += ab / std::sqrt(aa * bb), ++pairs;
            }
            before = now;
        }
        if (SF_vstore(3, j, pairs ? sum / static_cast<double>(pairs) : SV_missval)) return 498;
        done += pairs > 0;
    }
    return report({{"N", std::to_string(done)}});
}

// effect <model file> <p> <draws> <seed> <b matrix> <V matrix> <topics...>; variables: text, id, p covariates.
// The constant is added after the covariates. The matrices are topic by topic.
// train <dtm> <model> <method> <weight> <unit> <prior> <bernoulli> <values to try> <trees> <leaf> <depth> <bootstrap>
//       <seed> <threads> <folds>; variables text, id, class[, cross-validated class]. TX_ARG: value labels.
// seedtrain <dtm> <model> <seed words> <smooth>; variables text, id
ST_retcode seedtrain_request(int argc, char* argv[]) {
    namespace cl = tx::classify;
    if (argc != 5) return 198;
    tx::Dtm m;
    tx::load(m, argv[1]);
    const tx::Dictionary d = tx::read_dictionary(argv[3]);
    std::vector<ST_int> obs;
    std::vector<std::size_t> at;
    if (ST_retcode rc = match_docs(m.docs, obs, at, true)) return rc;
    // phrases are found when the matrix has them as terms (made with ngrams())
    tx::Dictionary joined = d;
    for (auto& e : joined.entries) std::replace(e.term.begin(), e.term.end(), ' ', '_');
    const auto words = tx::match_terms(m, joined);
    std::vector<std::vector<std::size_t>> classes_of(m.terms.size());
    for (std::size_t a = 0; a < words.size(); ++a)
        for (std::uint32_t t : words[a]) classes_of[t].push_back(a);
    cl::Corpus c;
    c.terms = m.terms.size();
    const std::size_t all = d.categories.size();
    std::vector<char> has;
    std::vector<std::size_t> found(all, 0);
    std::size_t labelled = 0;
    for (std::size_t i = 0; i < obs.size(); ++i) {
        std::vector<char> mine(all, 0);
        bool any = false;
        for (std::uint64_t j = m.first[at[i]]; j < m.first[at[i] + 1]; ++j) {
            c.term.push_back(m.term[j]);
            c.count.push_back(static_cast<double>(m.count[j]));
            if (m.count[j])
                for (std::size_t a : classes_of[m.term[j]]) mine[a] = 1, any = true;
        }
        c.first.push_back(c.term.size());
        for (std::size_t a = 0; a < all; ++a) found[a] += mine[a];
        labelled += any;
        has.insert(has.end(), mine.begin(), mine.end());
    }
    // categories without any document are left out
    std::vector<std::size_t> kept;
    for (std::size_t a = 0; a < all; ++a)
        if (found[a]) kept.push_back(a);
    if (kept.size() < 2) {
        error("fewer than 2 categories have a document with one of their seed words");
        return 2001;
    }
    std::sort(kept.begin(), kept.end(), [&](std::size_t a, std::size_t b) { return d.categories[a] < d.categories[b]; });
    std::vector<char> marks(obs.size() * kept.size(), 0);
    for (std::size_t i = 0; i < obs.size(); ++i)
        for (std::size_t a = 0; a < kept.size(); ++a) marks[i * kept.size() + a] = has[i * all + kept[a]];
    cl::Saved saved;
    saved.numeric = false;
    saved.options = m.options;
    saved.words = m.terms;
    for (std::size_t a : kept) saved.classes.push_back(d.categories[a]), saved.labels.push_back("");
    saved.model = cl::train_seeded(c, marks, kept.size(), std::strtod(argv[4], nullptr));
    cl::save(saved, argv[2]);
    tx::Table table;
    table.columns = {make_column("term", true), make_column("class", true), make_column("weight", false)};
    for (std::size_t a = 0; a < kept.size(); ++a)
        for (std::size_t j = 0; j < c.terms; ++j) {
            table.columns[0].text.push_back(m.terms[j]);
            table.columns[1].text.push_back(saved.classes[a]);
            table.columns[2].number.push_back(saved.model.weight[a * c.terms + j]);
            ++table.rows;
        }
    return offer(std::move(table), {{"N", std::to_string(obs.size())}, {"N_seeded", std::to_string(labelled)},
                                    {"N_classes", std::to_string(kept.size())}, {"N_terms", std::to_string(c.terms)}});
}

ST_retcode train_request(int argc, char* argv[]) {
    namespace cl = tx::classify;
    if (argc != 22) return 198;
    tx::Dtm m;
    tx::load(m, argv[1]);
    cl::Options o;
    o.alpha = std::strtod(argv[16], nullptr);
    o.euclidean = std::strcmp(argv[17], "euclidean") == 0;
    o.near = std::strcmp(argv[18], "1") == 0;
    o.eta = std::strtod(argv[19], nullptr);
    o.minweight = std::strtod(argv[20], nullptr);
    o.shrink = std::strtod(argv[21], nullptr);
    const std::string method = argv[3], weight = argv[4], prior = argv[6];
    o.method = method == "nb" ? cl::Method::nb : method == "logit" ? cl::Method::logit
               : method == "svm" ? cl::Method::svm : method == "knn" ? cl::Method::knn
               : method == "boost" ? cl::Method::boost : cl::Method::forest;
    o.weight = weight == "prop" ? cl::Weight::prop : weight == "binary" ? cl::Weight::binary
               : weight == "log" ? cl::Weight::logcount : weight == "tfidf" ? cl::Weight::tfidf
               : weight == "bns" ? cl::Weight::bns : cl::Weight::count;
    o.unit = std::strcmp(argv[5], "1") == 0;
    o.prior = prior == "docfreq" ? cl::Prior::docfreq : prior == "termfreq" ? cl::Prior::termfreq : cl::Prior::uniform;
    o.bernoulli = std::strcmp(argv[7], "1") == 0;
    std::vector<double> grid;
    {
        const char* p = argv[8];
        char* end = nullptr;
        for (double v = std::strtod(p, &end); end != p; p = end, v = std::strtod(p, &end)) grid.push_back(v);
    }
    if (grid.empty()) return 198;
    o.trees = std::strtoull(argv[9], nullptr, 10);
    o.leaf = std::strtoull(argv[10], nullptr, 10);
    o.depth = std::strtoull(argv[11], nullptr, 10);
    o.bootstrap = std::strcmp(argv[12], "1") == 0;
    o.seed = std::strtoull(argv[13], nullptr, 10);
    o.threads = static_cast<unsigned>(std::strtoul(argv[14], nullptr, 10));
    const std::size_t k_folds = std::strtoull(argv[15], nullptr, 10);
    const bool text_class = SF_var_is_string(3) != 0, store_folds = SF_nvars() > 3;

    std::vector<ST_int> obs;
    std::vector<std::size_t> at;
    if (ST_retcode rc = match_docs(m.docs, obs, at, true)) return rc;
    std::vector<std::string> values(obs.size());
    std::vector<double> numbers(obs.size(), 0);
    for (std::size_t i = 0; i < obs.size(); ++i) {
        if (text_class) {
            if (ST_retcode rc = read_value(3, obs[i], values[i])) return rc;
        } else {
            if (SF_vdata(3, obs[i], &numbers[i])) return 498;
            char b[40];
            std::snprintf(b, sizeof b, "%.17g", numbers[i]);
            values[i] = b;
        }
    }
    cl::Saved saved;
    saved.numeric = !text_class;
    saved.options = m.options;
    saved.words = m.terms;
    {
        std::vector<std::size_t> order(obs.size());
        for (std::size_t i = 0; i < order.size(); ++i) order[i] = i;
        std::sort(order.begin(), order.end(), [&](std::size_t a, std::size_t b) {
            return text_class ? values[a] < values[b] : numbers[a] < numbers[b];
        });
        for (std::size_t i : order)
            if (saved.classes.empty() || saved.classes.back() != values[i]) saved.classes.push_back(values[i]);
    }
    const std::size_t classes = saved.classes.size();
    if (classes < 2 || classes > 200) {
        error("the class variable must take 2 to 200 different values among the documents used");
        return 198;
    }
    {  // value labels: "value<US>text<RS>..."
        const std::string given = global_text("TX_ARG");
        saved.labels.assign(classes, "");
        for (std::size_t from = 0; from < given.size();) {
            std::size_t to = given.find('\x1e', from);
            if (to == std::string::npos) to = given.size();
            const std::string entry = given.substr(from, to - from);
            const std::size_t cut = entry.find('\x1f');
            if (cut != std::string::npos) {
                const double v = std::strtod(entry.c_str(), nullptr);
                for (std::size_t c = 0; c < classes; ++c)
                    if (std::strtod(saved.classes[c].c_str(), nullptr) == v) saved.labels[c] = entry.substr(cut + 1);
            }
            from = to + 1;
        }
    }
    std::unordered_map<std::string, std::uint32_t> number_of;
    for (std::size_t c = 0; c < classes; ++c) number_of.emplace(saved.classes[c], static_cast<std::uint32_t>(c));
    cl::Corpus c;
    c.terms = m.terms.size();
    std::vector<std::uint32_t> y;
    for (std::size_t i = 0; i < obs.size(); ++i) {
        for (std::uint64_t j = m.first[at[i]]; j < m.first[at[i] + 1]; ++j) {
            c.term.push_back(m.term[j]);
            c.count.push_back(static_cast<double>(m.count[j]));
        }
        c.first.push_back(c.term.size());
        y.push_back(number_of[values[i]]);
    }
    if (c.terms < 1) {
        error("the dtm has no words");
        return 2001;
    }
    auto cancel = [] { SF_poll(); return SW_stopflag != 0; };
    auto text_of = [](double v) {
        char b[40];
        std::snprintf(b, sizeof b, "%.17g", v);
        return std::string(b);
    };
    std::vector<std::pair<std::string, std::string>> results = {
        {"N", std::to_string(obs.size())}, {"N_classes", std::to_string(classes)}, {"N_terms", std::to_string(c.terms)}};
    std::size_t best = 0;
    try {
        if (k_folds) {
            if (k_folds < 2 || k_folds > obs.size()) {
                error("cv() takes 2 to the number of documents");
                return 198;
            }
            const std::vector<std::uint32_t> fold = cl::folds(y, classes, k_folds, o.seed);
            std::vector<std::uint32_t> guess;
            cl::Quality top;
            std::string tried;
            for (std::size_t g = 0; g < grid.size(); ++g) {
                o.tune = grid[g];
                const std::vector<std::uint32_t> said = cl::cross_validate(c, y, classes, fold, o, cancel);
                const cl::Quality q = cl::quality(y, said, classes);
                tried += (g ? " " : "") + text_of(q.accuracy);
                if (g == 0 || q.accuracy > top.accuracy + 1e-12) top = q, best = g, guess = said;
            }
            results.push_back({"accuracy", text_of(top.accuracy)});
            results.push_back({"f1", text_of(top.macro_f1)});
            results.push_back({"tried", tried});
            std::vector<double> confusion(classes * classes, 0);
            for (std::size_t d = 0; d < y.size(); ++d) ++confusion[y[d] * classes + guess[d]];
            std::string cells;
            for (double v : confusion) cells += (cells.empty() ? "" : " ") + text_of(v);
            results.push_back({"confusion", cells});
            if (store_folds)
                for (std::size_t i = 0; i < obs.size(); ++i) {
                    const std::string& v = saved.classes[guess[i]];
                    if (text_class ? SF_sstore(4, obs[i], const_cast<char*>(v.c_str()))
                                   : SF_vstore(4, obs[i], std::strtod(v.c_str(), nullptr)))
                        return 498;
                }
        }
        o.tune = grid[best];
        saved.model = cl::train(c, y, classes, o, cancel);
    } catch (const cl::Stopped&) {
        return 1;
    }
    cl::save(saved, argv[2]);
    const cl::Quality fit = cl::quality(y, cl::predict(saved.model, c).label, classes);
    results.push_back({"chosen", text_of(grid[best])});
    results.push_back({"fit", text_of(fit.accuracy)});
    results.push_back({"oob", std::isfinite(saved.model.oob) ? text_of(saved.model.oob) : "."});
    std::string names;
    for (std::size_t a = 0; a < classes; ++a)
        names += std::string(a ? "\x1e" : "") + (saved.labels[a].empty() ? saved.classes[a] : saved.labels[a]);
    results.push_back({"classes", names});

    tx::Table table;
    table.columns = {make_column("term", true), make_column("class", true), make_column("weight", false)};
    const cl::Model& model = saved.model;
    auto add = [&](std::size_t word, const std::string& label, double v) {
        table.columns[0].text.push_back(saved.words[word]);
        table.columns[1].text.push_back(label);
        table.columns[2].number.push_back(v);
        ++table.rows;
    };
    if (o.method == cl::Method::forest || o.method == cl::Method::boost) {
        for (std::size_t j = 0; j < c.terms; ++j) add(j, "", model.importance[j]);
    } else {
        const std::size_t rows = model.offset.size();
        for (std::size_t a = 0; a < rows; ++a) {
            const std::size_t who = rows == 1 ? 1 : a;
            const std::string label = saved.labels[who].empty() ? saved.classes[who] : saved.labels[who];
            for (std::size_t j = 0; j < c.terms; ++j) add(j, label, model.weight[a * c.terms + j]);
        }
    }
    return offer(std::move(table), std::move(results));
}

// assoc <dtm> <support> <confidence> <words in a rule>: association rules as a table.
ST_retcode assoc_request(int argc, char* argv[]) {
    if (argc != 5) return 198;
    tx::Dtm m;
    tx::load(m, argv[1]);
    std::vector<tx::Rule> rules;
    try {
        rules = tx::association_rules(m, std::strtod(argv[2], nullptr), std::strtod(argv[3], nullptr),
                                      std::strtoull(argv[4], nullptr, 10), 2000000,
                                      [] { SF_poll(); return SW_stopflag != 0; });
    } catch (const tx::TooManyRules&) {
        error("too many frequent word sets; raise support() or lower maxlength(), or trim the dtm");
        return 498;
    } catch (const tx::RulesStopped&) {
        return 1;
    }
    tx::Table table;
    table.columns = {make_column("lhs", true), make_column("rhs", true), make_column("support", false),
                     make_column("confidence", false), make_column("lift", false), make_column("count", false)};
    for (const tx::Rule& r : rules) {
        std::string from;
        for (std::uint32_t w : r.from) from += (from.empty() ? "" : " ") + m.terms[w];
        table.columns[0].text.push_back(from);
        table.columns[1].text.push_back(m.terms[r.to]);
        table.columns[2].number.push_back(r.support);
        table.columns[3].number.push_back(r.confidence);
        table.columns[4].number.push_back(r.lift);
        table.columns[5].number.push_back(static_cast<double>(r.count));
    }
    table.rows = rules.size();
    const std::string n = std::to_string(rules.size());
    return offer(std::move(table), {{"N_rules", n}, {"N_docs", std::to_string(m.docs.ids.size())}});
}

// spell <tokens> <largest count> <edits> <suggestions>: the words no English list knows, and close ones.
ST_retcode spell_request(int argc, char* argv[]) {
    if (argc != 5) return 198;
    tx::Tokens t;
    tx::load(t, argv[1]);
    const double most = std::strtod(argv[2], nullptr);
    const int edits = std::atoi(argv[3]);
    const std::size_t how_many = std::strtoull(argv[4], nullptr, 10);
    std::unordered_map<std::string, double> count;
    std::vector<double> by_type(t.types.size(), 0);
    for (std::uint32_t w : t.type)
        if (w != tx::kGap) ++by_type[w];
    for (std::size_t i = 0; i < t.types.size(); ++i) count[tx::lowercase(t.types[i])] += by_type[i];
    auto wordlike = [](const std::string& w) {  // English letters, apostrophes and inner hyphens
        if (w.empty() || w.front() == '-' || w.back() == '-') return false;
        bool letter = false;
        for (char c : w) {
            if (c >= 'a' && c <= 'z') letter = true;
            else if (c != '\'' && c != '-') return false;
        }
        return letter;
    };
    std::vector<std::pair<std::string, double>> unknown;
    for (const auto& w : count) {
        if (!wordlike(w.first) || (most > 0 && w.second > most)) continue;
        bool fine = tx::spelled(w.first);
        if (!fine && w.first.find('-') != std::string::npos) {
            fine = true;
            for (std::size_t from = 0, to; from < w.first.size(); from = to + 1) {
                to = std::min(w.first.find('-', from), w.first.size());
                fine = fine && tx::spelled(w.first.substr(from, to - from));
            }
        }
        if (!fine) unknown.push_back(w);
    }
    std::sort(unknown.begin(), unknown.end(), [](const std::pair<std::string, double>& a, const std::pair<std::string, double>& b) {
        return a.second != b.second ? a.second > b.second : a.first < b.first;
    });
    // a correct word of the texts counts for more as a suggestion the more often it occurs
    auto frequency = [&](const std::string& w) {
        const auto it = count.find(w);
        return it == count.end() ? 0.0 : it->second;
    };
    tx::Table table;
    table.columns = {make_column("word", true), make_column("count", false), make_column("rank", false),
                     make_column("suggestion", true), make_column("distance", false)};
    for (const auto& u : unknown) {
        SF_poll();
        if (SW_stopflag) return 1;
        std::vector<tx::Suggestion> s = tx::suggest(u.first, edits, frequency, how_many);
        if (s.empty()) s.push_back({"", 0});
        for (std::size_t i = 0; i < s.size(); ++i) {
            table.columns[0].text.push_back(u.first);
            table.columns[1].number.push_back(u.second);
            table.columns[2].number.push_back(static_cast<double>(i + 1));
            table.columns[3].text.push_back(s[i].word);
            table.columns[4].number.push_back(s[i].word.empty() ? SV_missval : s[i].distance);
            ++table.rows;
        }
    }
    const std::string n = std::to_string(unknown.size()), types = std::to_string(count.size());
    return offer(std::move(table), {{"N_unknown", n}, {"N_types", types}});
}

// language <least share>; variables text, code (filled), share (filled).
ST_retcode language_request(int argc, char* argv[]) {
    if (argc != 2) return 198;
    const double least = std::strtod(argv[1], nullptr);
    std::string text;
    std::vector<tx::Piece> pieces;
    std::vector<std::string> words;
    std::size_t n = 0, named = 0;
    for (ST_int j = SF_in1(); j <= SF_in2(); ++j) {
        if (!SF_ifobs(j)) continue;
        if (ST_retcode rc = read_text(1, j, text)) return rc;
        if ((++n & 1023) == 0) {
            SF_poll();
            if (SW_stopflag) return 1;
        }
        tx::split(text, false, pieces);
        words.clear();
        for (const tx::Piece& p : pieces) {
            if (p.kind != tx::Kind::word) continue;
            std::string w = tx::lowercase(text.substr(p.start, p.length));
            for (std::size_t at; (at = w.find("\xE2\x80\x99")) != std::string::npos;) w.replace(at, 3, "'");
            words.push_back(std::move(w));
        }
        const tx::LanguageGuess g = tx::guess_language(words, least);
        named += !g.code.empty();
        if (SF_sstore(2, j, const_cast<char*>(g.code.c_str()))) return 498;
        if (SF_vstore(3, j, words.empty() ? SV_missval : g.share)) return 498;
    }
    return report({{"N", std::to_string(n)}, {"N_named", std::to_string(named)}});
}

bool universal_pos(const std::string& tag, tx::Pos& pos) {
    if (tag == "NOUN") pos = tx::Pos::noun;
    else if (tag == "VERB" || tag == "AUX") pos = tx::Pos::verb;
    else if (tag == "ADJ") pos = tx::Pos::adj;
    else if (tag == "ADV") pos = tx::Pos::adv;
    else return false;
    return true;
}

// tagger <train|test> <data> <tagger> <word column> <tag column> <iterations> <seed>
ST_retcode tagger_request(int argc, char* argv[]) {
    namespace tg = tx::tagger;
    if (argc != 8) return 198;
    const bool training = std::strcmp(argv[1], "train") == 0;
    const std::vector<tg::Sentence> data =
        tg::read_conll(argv[2], std::strtoull(argv[4], nullptr, 10), std::strtoull(argv[5], nullptr, 10));
    tg::Tagger t;
    if (training) {
        try {
            t = tg::train(data, std::strtoull(argv[6], nullptr, 10), std::strtoull(argv[7], nullptr, 10),
                          [] { SF_poll(); return SW_stopflag != 0; });
        } catch (const tg::Stopped&) {
            return 1;
        }
        tg::save(t, argv[3]);
    } else {
        t = tg::load(argv[3]);
    }
    std::size_t words = 0, right = 0;
    for (const auto& s : data) {
        const std::vector<std::uint32_t> said = tg::tag(t, s.words);
        for (std::size_t i = 0; i < s.words.size(); ++i) ++words, right += t.tags[said[i]] == s.tags[i];
    }
    char share[40];
    std::snprintf(share, sizeof share, "%.17g", words ? static_cast<double>(right) / words : 0.0);
    return report({{"N_sentences", std::to_string(data.size())}, {"N_words", std::to_string(words)},
                   {"N_tags", std::to_string(t.tags.size())}, {"accuracy", share}});
}

// annotate <tokens> <tagger or ->: one row per token with its tag and lemma.
ST_retcode annotate_request(int argc, char* argv[]) {
    namespace tg = tx::tagger;
    if (argc != 6) return 198;
    const bool breaking = std::strcmp(argv[5], "1") == 0;
    tx::Tokens t;
    tx::load(t, argv[1]);
    const bool tagging = std::strcmp(argv[2], "-") != 0;
    tg::Tagger model;
    if (tagging) model = tg::load(argv[2]);
    std::string language = global_text("TX_ANNOTATE_LANGUAGE");  // of the tagger, else that of the tokens
    if (language.empty()) {
        const std::size_t at = t.options.find("language=");
        if (at != std::string::npos) language = t.options.substr(at + 9, t.options.find(' ', at) - at - 9);
    }
    const bool english = language.empty() || language == "english";
    const bool parsing = tagging && std::strcmp(argv[3], "-") != 0;
    tx::parser::Parser arcs;
    if (parsing) arcs = tx::parser::load(argv[3]);
    const bool naming = tagging && std::strcmp(argv[4], "-") != 0;
    tx::names::Recogniser recogniser;
    if (naming) recogniser = tx::names::load(argv[4]);
    tx::Table table;
    table.columns = {make_column("docid", true), make_column("position", false), make_column("sentence", false),
                     make_column("token", true), make_column("tag", true), make_column("lemma", true)};
    if (parsing) table.columns.push_back(make_column("head", false)), table.columns.push_back(make_column("relation", true));
    if (naming) table.columns.push_back(make_column("entity", true));
    if (breaking) table.columns.push_back(make_column("hyphenated", true));
    std::vector<std::string> words;
    std::vector<std::size_t> places;
    for (std::size_t d = 0; d < t.docs.ids.size(); ++d) {
        if ((d & 255) == 0) {
            SF_poll();
            if (SW_stopflag) return 1;
        }
        std::size_t position = 0;
        for (std::uint64_t i = t.first[d]; i < t.first[d + 1];) {
            words.clear();
            places.clear();
            const std::uint32_t sentence = t.sentence[i];
            for (; i < t.first[d + 1] && t.sentence[i] == sentence; ++i) {
                ++position;
                if (t.type[i] == tx::kGap) continue;
                words.push_back(t.types[t.type[i]]);
                places.push_back(position);
            }
            std::vector<std::uint32_t> tags;
            if (tagging) tags = tg::tag(model, words);
            tx::parser::Arcs tree;
            std::vector<std::uint32_t> entities;
            if (parsing || naming) {
                std::vector<std::string> pos_tags;
                for (std::uint32_t g : tags) pos_tags.push_back(model.tags[g]);
                if (parsing) tree = tx::parser::parse(arcs, words, pos_tags);
                if (naming) entities = tx::names::recognise(recogniser, words, pos_tags);
            }
            for (std::size_t w = 0; w < words.size(); ++w) {
                const std::string tag = tagging ? model.tags[tags[w]] : "";
                const std::string low = tx::lowercase(words[w]);
                tx::Pos pos;
                std::string lemma = !english ? tx::udlemma::lemma_of(language, low, tag)
                                    : !tagging ? tx::lemma(low)
                                    : universal_pos(tag, pos) ? tx::lemma(low, pos) : low;
                if (tag == "PROPN") lemma = words[w];
                table.columns[0].text.push_back(t.docs.ids[d]);
                table.columns[1].number.push_back(static_cast<double>(places[w]));
                table.columns[2].number.push_back(sentence + 1.0);
                table.columns[3].text.push_back(words[w]);
                table.columns[4].text.push_back(tag);
                table.columns[5].text.push_back(lemma);
                if (parsing) {  // the position of the word depended on; 0 for the root of the sentence
                    const int head = tree.heads[w];
                    table.columns[6].number.push_back(head < 0 ? 0.0 : static_cast<double>(places[static_cast<std::size_t>(head)]));
                    table.columns[7].text.push_back(arcs.labels[tree.labels[w]]);
                }
                if (naming) table.columns[table.columns.size() - (breaking ? 2 : 1)].text.push_back(recogniser.tags[entities[w]]);
                if (breaking) table.columns.back().text.push_back(tx::hyphenate(words[w]));
                ++table.rows;
            }
        }
    }
    const std::string n = std::to_string(table.rows);
    return offer(std::move(table), {{"N", n}});
}

// classes <model>: what tx predict needs to make its variables.
ST_retcode classes_request(int argc, char* argv[]) {
    if (argc != 2) return 198;
    const tx::classify::Saved s = tx::classify::load(argv[1]);
    static const char* methods[] = {"nb", "logit", "svm", "forest", "knn", "boost", "seeded"};
    std::string values, labels;
    std::size_t width = 1;
    for (std::size_t c = 0; c < s.classes.size(); ++c) {
        values += (c ? "\x1e" : "") + s.classes[c];
        labels += (c ? "\x1e" : "") + s.labels[c];
        width = std::max(width, s.classes[c].size());
    }
    return report({{"method", methods[static_cast<int>(s.model.options.method)]},
                   {"numeric", s.numeric ? "1" : "0"},
                   {"N_classes", std::to_string(s.classes.size())},
                   {"N_terms", std::to_string(s.words.size())},
                   {"width", std::to_string(width)},
                   {"values", values},
                   {"labels", labels},
                   {"options", s.options}});
}

// predict <model> <dtm>; variables text, id, class, one per class for the scores.
ST_retcode predict_request(int argc, char* argv[]) {
    namespace cl = tx::classify;
    if (argc != 3) return 198;
    const cl::Saved s = cl::load(argv[1]);
    tx::Dtm m;
    tx::load(m, argv[2]);
    std::vector<ST_int> obs;
    std::vector<std::size_t> at;
    if (ST_retcode rc = match_docs(m.docs, obs, at, true)) return rc;
    std::unordered_map<std::string, std::uint32_t> where;
    for (std::size_t t = 0; t < s.words.size(); ++t) where.emplace(s.words[t], static_cast<std::uint32_t>(t));
    std::vector<std::int64_t> as(m.terms.size(), -1);
    for (std::size_t t = 0; t < m.terms.size(); ++t) {
        const auto it = where.find(m.terms[t]);
        if (it != where.end()) as[t] = it->second;
    }
    cl::Corpus c;
    c.terms = s.words.size();
    double known = 0, all = 0;
    for (std::size_t i = 0; i < obs.size(); ++i) {
        for (std::uint64_t j = m.first[at[i]]; j < m.first[at[i] + 1]; ++j) {
            all += m.count[j];
            if (as[m.term[j]] < 0) continue;
            known += m.count[j];
            c.term.push_back(static_cast<std::uint32_t>(as[m.term[j]]));
            c.count.push_back(static_cast<double>(m.count[j]));
        }
        c.first.push_back(c.term.size());
    }
    const cl::Prediction p = cl::predict(s.model, c);
    const std::size_t k = s.classes.size();
    const bool text_class = SF_var_is_string(3) != 0, scores = SF_nvars() >= static_cast<ST_int>(3 + k);
    for (std::size_t i = 0; i < obs.size(); ++i) {
        if (s.model.options.method == cl::Method::seeded && c.first[i] == c.first[i + 1]) continue;  // nothing to go by
        const std::string& v = s.classes[p.label[i]];
        if (text_class ? SF_sstore(3, obs[i], const_cast<char*>(v.c_str()))
                       : SF_vstore(3, obs[i], std::strtod(v.c_str(), nullptr)))
            return 498;
        if (scores)
            for (std::size_t a = 0; a < k; ++a)
                if (SF_vstore(static_cast<ST_int>(4 + a), obs[i], p.score[i * k + a])) return 498;
    }
    char share[40];
    std::snprintf(share, sizeof share, "%.17g", all > 0 ? known / all : 0.0);
    return report({{"N", std::to_string(obs.size())}, {"known", share}});
}

// scale <dtm> <threads> <maxit> <tolerance> <method 0 wordfish|1 wordscores> <low> <high> <smooth>
// variables: text, id, reference score, then score, standard error, rescaled score.
// lss <learning dtm> <dtm> <dimensions>; the seed words in globals TX_HIGH and TX_LOW; variables text, id, position, error.
ST_retcode lss_request(int argc, char* argv[]) {
    if (argc != 4) return 198;
    tx::Dtm learn, m;
    tx::load(learn, argv[1]);
    tx::load(m, argv[2]);
    const std::size_t wanted = static_cast<std::size_t>(std::strtoull(argv[3], nullptr, 10));
    std::vector<ST_int> obs;
    std::vector<std::size_t> at;
    if (ST_retcode rc = match_docs(m.docs, obs, at, true)) return rc;
    if (learn.terms.size() < 3 || learn.first.size() < 4) {
        error("the matrix to learn from needs at least 3 documents and 3 words");
        return 2001;
    }
    std::vector<std::vector<std::uint32_t>> ends[2];
    for (int side = 0; side < 2; ++side) {
        std::istringstream words(global_text(side ? "TX_LOW" : "TX_HIGH"));
        tx::Dictionary d;
        for (std::string word; words >> word;) {
            d.entries.push_back({static_cast<std::uint32_t>(d.categories.size()), word, 1});
            d.categories.push_back(word);
        }
        const auto matched = tx::match_terms(learn, d);
        for (std::size_t i = 0; i < matched.size(); ++i)
            if (!matched[i].empty())
                ends[side].push_back(matched[i]);
            else
                SF_display(buffer("note: " + d.categories[i] + " is not in the word matrix\n").data());
        if (ends[side].empty()) {
            error(std::string("none of the words of ") + (side ? "low()" : "high()") + " is in the word matrix");
            return 198;
        }
    }
    const std::vector<double> score = tx::seed_polarity(learn, ends[0], ends[1], wanted, []() {
        SF_poll();
        return SW_stopflag != 0;
    });
    if (score.empty()) return 1;
    std::unordered_map<std::string, std::size_t> known;
    for (std::size_t w = 0; w < learn.terms.size(); ++w) known.emplace(learn.terms[w], w);
    std::vector<std::int64_t> column(m.terms.size(), -1);
    for (std::size_t t = 0; t < m.terms.size(); ++t) {
        const auto it = known.find(m.terms[t]);
        if (it != known.end()) column[t] = static_cast<std::int64_t>(it->second);
    }
    std::vector<double> position(obs.size(), 0), error_of(obs.size(), 0), words_of(obs.size(), 0);
    double sum = 0, square = 0, n = 0;
    for (std::size_t i = 0; i < obs.size(); ++i) {
        for (std::uint64_t e = m.first[at[i]]; e < m.first[at[i] + 1]; ++e)
            if (column[m.term[e]] >= 0)
                position[i] += m.count[e] * score[column[m.term[e]]], words_of[i] += m.count[e];
        if (!(words_of[i] > 0)) continue;
        position[i] /= words_of[i];
        for (std::uint64_t e = m.first[at[i]]; e < m.first[at[i] + 1]; ++e)
            if (column[m.term[e]] >= 0) {
                const double gap = score[column[m.term[e]]] - position[i];
                error_of[i] += m.count[e] * gap * gap;
            }
        error_of[i] = std::sqrt(error_of[i]) / words_of[i];
        sum += position[i], square += position[i] * position[i], ++n;
    }
    if (n < 2) {
        error("fewer than 2 documents share words with the matrix learned from");
        return 2001;
    }
    const double mean = sum / n, sd = std::sqrt(std::max(0.0, (square - n * mean * mean) / (n - 1)));
    if (!(sd > 0)) {
        error("the documents do not differ on this scale");
        return 2001;
    }
    for (std::size_t i = 0; i < obs.size(); ++i) {
        const bool scored = words_of[i] > 0;
        if (SF_vstore(3, obs[i], scored ? (position[i] - mean) / sd : SV_missval) ||
            SF_vstore(4, obs[i], scored ? error_of[i] / sd : SV_missval))
            return 498;
    }
    std::vector<std::size_t> order(learn.terms.size());
    for (std::size_t w = 0; w < order.size(); ++w) order[w] = w;
    std::stable_sort(order.begin(), order.end(), [&](std::size_t a, std::size_t b) { return score[a] > score[b]; });
    std::vector<double> count(learn.terms.size(), 0);
    for (std::size_t e = 0; e < learn.term.size(); ++e) count[learn.term[e]] += learn.count[e];
    tx::Table table;
    tx::Column word = make_column("word", true), times = make_column("count", false), value = make_column("score", false);
    for (std::size_t w : order) word.text.push_back(learn.terms[w]), times.number.push_back(count[w]), value.number.push_back(score[w]);
    table.columns = {std::move(word), std::move(times), std::move(value)};
    table.rows = order.size();
    return offer(std::move(table), {{"N", std::to_string(static_cast<std::size_t>(n))}, {"N_terms", std::to_string(learn.terms.size())}});
}

// The word vectors as tx's ado wrote them (keepvectors), and those of the words of the tokens.
struct TokenVectors {
    std::size_t dim = 0;
    std::vector<std::string> words;  // all words with a vector, and their vectors by row
    std::vector<double> table;
    std::vector<double> vectors;     // types x dim
    std::vector<char> has;           // whether the type has one
};
ST_retcode load_vectors(const char* path, const tx::Tokens& t, TokenVectors& v) {
    std::ifstream in(path, std::ios::binary);
    std::size_t dim = 0;
    in >> dim;
    in.ignore(1);
    std::vector<float> one(dim);
    std::string word;
    while (dim && std::getline(in, word) && in.read(reinterpret_cast<char*>(one.data()), dim * sizeof(float))) {
        if (std::all_of(one.begin(), one.end(), [](float x) { return x == 0; })) continue;
        v.words.push_back(word);
        v.table.insert(v.table.end(), one.begin(), one.end());
    }
    std::unordered_map<std::string, std::size_t> row;
    for (std::size_t w = 0; w < v.words.size(); ++w) row.emplace(v.words[w], w);
    v.dim = dim;
    v.vectors.assign(t.types.size() * dim, 0);
    v.has.assign(t.types.size(), 0);
    for (std::size_t w = 0; w < t.types.size(); ++w) {
        const auto it = row.find(t.types[w]);
        if (it == row.end()) continue;
        v.has[w] = 1;
        std::copy_n(&v.table[it->second * dim], dim, &v.vectors[w * dim]);
    }
    if (std::count(v.has.begin(), v.has.end(), 1) == 0) {
        error("none of the words of the texts has a vector");
        return 459;
    }
    return 0;
}

// The types that the words in global TX_ARG stand for.
ST_retcode target_types(const tx::Tokens& t, std::vector<char>& target) {
    tx::Dtm types;
    types.options = t.options;
    types.terms = t.types;
    tx::Dictionary d;
    d.categories = {"target"};
    std::istringstream asked(global_text("TX_ARG"));
    for (std::string w; asked >> w;) d.entries.push_back({0, w, 1});
    const auto matched = tx::match_terms(types, d);
    target.assign(t.types.size(), 0);
    for (std::uint32_t w : matched[0]) target[w] = 1;
    if (matched[0].empty()) {
        error("the word is not in the texts");
        return 459;
    }
    return 0;
}

// embedcount <tokens> <vectors> <window>; the target words in global TX_ARG; variables text, id, and one that gets
// the number of occurrences of the words that have a context, those embedreg takes.
ST_retcode embedcount_request(int argc, char* argv[]) {
    if (argc != 4) return 198;
    tx::Tokens t;
    tx::load(t, argv[1]);
    const std::size_t window = static_cast<std::size_t>(std::strtoull(argv[3], nullptr, 10));
    std::vector<ST_int> obs;
    std::vector<std::size_t> at;
    if (ST_retcode rc = match_docs(t.docs, obs, at, true)) return rc;
    TokenVectors v;
    if (ST_retcode rc = load_vectors(argv[2], t, v)) return rc;
    std::vector<char> target;
    if (ST_retcode rc = target_types(t, target)) return rc;
    for (std::size_t k = 0; k < obs.size(); ++k) {
        const std::uint64_t from = t.first[at[k]], to = t.first[at[k] + 1];
        double n = 0;
        for (std::uint64_t i = from; i < to; ++i) {
            if (t.type[i] == tx::kGap || !target[t.type[i]]) continue;
            const std::uint64_t low = i - from > window ? i - window : from, high = std::min<std::uint64_t>(to, i + window + 1);
            for (std::uint64_t j = low; j < high; ++j)
                if (j != i && t.type[j] != tx::kGap && v.has[t.type[j]]) {
                    ++n;
                    break;
                }
        }
        if (SF_vstore(3, obs[k], n)) return 498;
    }
    return 0;
}

// embedreg <tokens> <vectors> <window> <transform 0|1> <mincount> <permutations> <seed> <nearest> <p> <unit>
// <nearmin> <matrix for the coefficients or ->; the target words in global TX_ARG, in TX_NEAR the numbers of the
// covariates whose neighbours are listed (0 is the constant), in TX_COMPARE words to list instead of the nearest;
// variables text, id, the p covariates and, with unit 2, the number of the cluster.
// unit: what is permuted and left out together, 0 occurrences, 1 documents, 2 clusters.
ST_retcode embedreg_request(int argc, char* argv[]) {
    if (argc != 13) return 198;
    auto number = [&](int i) { return static_cast<std::size_t>(std::strtoull(argv[i], nullptr, 10)); };
    tx::Tokens t;
    tx::load(t, argv[1]);
    const std::size_t window = number(3), min_count = number(5), permutations = number(6), seed = number(7), nearest = number(8),
                      p = number(9) + 1, unit = number(10);
    std::vector<ST_int> obs;
    std::vector<std::size_t> at;
    if (ST_retcode rc = match_docs(t.docs, obs, at, true)) return rc;

    TokenVectors loaded;
    if (ST_retcode rc = load_vectors(argv[2], t, loaded)) return rc;
    const std::size_t dim = loaded.dim;
    const std::vector<std::string>& words = loaded.words;
    const std::vector<double>&table = loaded.table, &vectors = loaded.vectors;
    const std::vector<char>& has = loaded.has;
    std::vector<char> target, use(t.docs.ids.size(), 0);
    if (ST_retcode rc = target_types(t, target)) return rc;
    std::vector<ST_int> where(t.docs.ids.size(), 0);
    for (std::size_t i = 0; i < obs.size(); ++i) use[at[i]] = 1, where[at[i]] = obs[i];
    const auto cancel = []() {
        SF_poll();
        return SW_stopflag != 0;
    };
    std::size_t map_words = 0;
    // the map depends only on the tokens, the vectors, window() and mincount(): kept for the next call
    static tx::MapCache kept;
    const tx::Contexts c = tx::contexts(t, vectors, has, dim, target, use, window, std::strcmp(argv[4], "1") == 0,
                                        min_count, map_words, cancel, &kept);
    if (!c.dim) return 1;
    const std::size_t n = c.document.size();
    if (n < p + 2) {
        error("too few occurrences of the word with other words around it: " + std::to_string(n));
        return 2001;
    }
    std::vector<double> x(n * p, 1), mean(p, 0), square(p, 0);
    std::vector<char> binary(p, 1);
    for (std::size_t i = 0; i < n; ++i)
        for (std::size_t j = 0; j < p; ++j) {
            double& v = x[i * p + j];
            if (j && SF_vdata(static_cast<ST_int>(2 + j), where[c.document[i]], &v)) return 498;
            mean[j] += v / n, square[j] += v * v / n;
            if (v != 0 && v != 1) binary[j] = 0;
        }
    std::vector<std::size_t> cluster(n, 0);
    if (p > 1) {
        std::map<double, std::size_t> seen;
        for (std::size_t i = 0; i < n; ++i) {
            double key = static_cast<double>(unit == 1 ? c.document[i] : i);
            if (unit == 2 && SF_vdata(static_cast<ST_int>(2 + p), where[c.document[i]], &key)) return 498;
            cluster[i] = seen.emplace(key, seen.size()).first->second;
        }
        const std::size_t first = cluster[0];
        if (std::all_of(cluster.begin(), cluster.end(), [&](std::size_t g) { return g == first; })) {
            error("the word occurs in only one document or cluster");
            return 459;
        }
    }
    tx::Regression r;
    if (p > 1) r = tx::embedding_regression(c.value, dim, x, p, cluster, permutations, seed, cancel);
    else {
        // no by(): only the coefficients of the constant, the mean, are used
        std::vector<std::size_t> each(n);
        std::iota(each.begin(), each.end(), std::size_t{0});
        if (n > 1) r = tx::embedding_regression(c.value, dim, x, p, each, 0, seed, cancel);
        else r.coefficient = c.value;
    }
    if (r.coefficient.empty()) return 1;

    // nearest words, overall; or, for each variable at a low and a high value with the others at their means, the
    // words near that point that are much nearer to it than to the other
    tx::Table out;
    tx::Column term = make_column("term", false), level = make_column("at", false), rank = make_column("rank", false),
               near = make_column("word", true), cosine = make_column("cosine", false),
               difference = make_column("difference", false);
    std::vector<double> length(words.size(), 0);
    for (std::size_t w = 0; w < words.size(); ++w) {
        for (std::size_t k = 0; k < dim; ++k) length[w] += table[w * dim + k] * table[w * dim + k];
        length[w] = std::sqrt(length[w]);
    }
    std::unordered_set<std::string> targets;
    for (std::size_t w = 0; w < t.types.size(); ++w)
        if (target[w]) targets.insert(t.types[w]);
    // nearmin: words that occur less often in the tokens are not listed
    const std::size_t near_min = number(11);
    std::vector<char> listed(words.size(), 1);
    if (near_min) {
        std::unordered_map<std::string, std::size_t> count;
        for (std::uint32_t w : t.type)
            if (w != tx::kGap) ++count[t.types[w]];
        for (std::size_t w = 0; w < words.size(); ++w) {
            const auto it = count.find(words[w]);
            listed[w] = it != count.end() && it->second >= near_min;
        }
    }
    // compare: these words, in this order, instead of the nearest ones
    std::vector<std::size_t> compared;
    {
        std::unordered_map<std::string, std::size_t> row;
        for (std::size_t w = 0; w < words.size(); ++w) row.emplace(words[w], w);
        std::istringstream given(global_text("TX_COMPARE"));
        std::string missing;
        for (std::string w; given >> w;) {
            auto it = row.find(w);
            if (it == row.end()) it = row.find(tx::lowercase(w));
            if (it != row.end()) compared.push_back(it->second);
            else missing += " " + w;
        }
        if (!missing.empty()) SF_display(buffer("note: not among the words with vectors:" + missing + "\n").data());
    }
    std::vector<char> wanted(p, 0);
    {
        std::istringstream given(global_text("TX_NEAR"));
        for (std::size_t j; given >> j;)
            if (j < p) wanted[j] = 1;
    }
    auto cosines = [&](std::size_t j, int high) {
        std::vector<double> point(mean), v(dim, 0), result(words.size(), -2);
        if (j) {
            const double sd = std::sqrt(std::max(0.0, square[j] - mean[j] * mean[j]));
            point[j] = binary[j] ? high : mean[j] + (high ? sd : -sd);
        }
        for (std::size_t i = 0; i < p; ++i)
            for (std::size_t k = 0; k < dim; ++k) v[k] += point[i] * r.coefficient[i * dim + k];
        double norm = 0;
        for (double a : v) norm += a * a;
        for (std::size_t w = 0; w < words.size(); ++w) {
            if (targets.count(words[w]) || !(length[w] > 0) || !(norm > 0)) continue;
            double dot = 0;
            for (std::size_t k = 0; k < dim; ++k) dot += v[k] * table[w * dim + k];
            result[w] = dot / length[w] / std::sqrt(norm);
        }
        return result;
    };
    auto top = [&](const std::vector<double>& by, std::size_t count) {
        std::vector<std::pair<double, std::size_t>> best;
        for (std::size_t w = 0; w < by.size(); ++w)
            if (by[w] > -2 && listed[w]) best.push_back({-by[w], w});
        const std::size_t shown = std::min(count, best.size());
        std::partial_sort(best.begin(), best.begin() + shown, best.end());
        std::vector<std::size_t> found;
        for (std::size_t i = 0; i < shown; ++i) found.push_back(best[i].second);
        return found;
    };
    auto add = [&](std::size_t j, int high, std::size_t i, std::size_t w, double c, double d) {
        term.number.push_back(j), level.number.push_back(high), rank.number.push_back(i + 1.0);
        near.text.push_back(words[w]), cosine.number.push_back(c), difference.number.push_back(d);
    };
    const auto value = [](double c) { return c > -2 ? c : SV_missval; };
    if (p == 1 && wanted[0]) {
        const std::vector<double> c = cosines(0, 0);
        const std::vector<std::size_t> found = compared.empty() ? top(c, nearest) : compared;
        for (std::size_t i = 0; i < found.size(); ++i) add(0, 0, i, found[i], value(c[found[i]]), SV_missval);
    }
    for (std::size_t j = 1; j < p; ++j) {
        if (!wanted[j]) continue;
        const std::vector<double> at_low = cosines(j, 0), at_high = cosines(j, 1);
        for (int high = 0; high < 2; ++high) {
            const std::vector<double>&own = high ? at_high : at_low, &other = high ? at_low : at_high;
            if (!compared.empty()) {
                for (std::size_t i = 0; i < compared.size(); ++i) {
                    const std::size_t w = compared[i];
                    add(j, high, i, w, value(own[w]), own[w] > -2 && other[w] > -2 ? own[w] - other[w] : SV_missval);
                }
                continue;
            }
            // of the 100 words nearest to this point, those that gain most over the other one
            std::vector<double> gain(words.size(), -2);
            for (std::size_t w : top(own, std::max<std::size_t>(100, 2 * nearest))) gain[w] = own[w] - other[w];
            const std::vector<std::size_t> found = top(gain, nearest);
            for (std::size_t i = 0; i < found.size(); ++i) add(j, high, i, found[i], own[found[i]], gain[found[i]]);
        }
    }
    // the coefficient vectors: a row for each covariate, the constant last
    if (p > 1 && std::strcmp(argv[12], "-") != 0)
        for (std::size_t j = 0; j < p; ++j)
            for (std::size_t k = 0; k < dim; ++k)
                if (SF_mat_store(argv[12], static_cast<ST_int>(j ? j : p), static_cast<ST_int>(k + 1),
                                 r.coefficient[j * dim + k]))
                    return 498;
    out.columns = {std::move(term), std::move(level), std::move(rank), std::move(near), std::move(cosine), std::move(difference)};
    out.rows = out.columns[0].number.size();

    auto exact = [](double v) {
        char b[40];
        std::snprintf(b, sizeof b, "%.17g", v);
        return std::string(b);
    };
    std::unordered_set<std::size_t> documents(c.document.begin(), c.document.end());
    std::vector<std::pair<std::string, std::string>> results = {{"N", std::to_string(n)},
        {"N_docs", std::to_string(documents.size())}, {"dim", std::to_string(dim)}, {"N_map", std::to_string(map_words)},
        {"groups", std::to_string(r.groups)}, {"N_clust", std::to_string(r.clusters)}};
    for (std::size_t j = 1; j < p; ++j) {
        const std::string k = std::to_string(j);
        results.push_back({"norm_" + k, exact(r.norm[j])});
        results.push_back({"se_" + k, r.error[j] < 0 ? "." : exact(r.error[j])});
        results.push_back({"p_" + k, r.pvalue[j] < 0 ? "." : exact(r.pvalue[j])});
    }
    return offer(std::move(out), std::move(results));
}

// strdist <method> <q> <p> <similarity 0|1> <list file or ->; variables: string a, then string b (unless a list or
// global TX_ARG holds the other side), distance, and with a list the number of the nearest entry.
ST_retcode strdist_request(int argc, char* argv[]) {
    if (argc != 7) return 198;
    const char* names[] = {"lv", "osa", "dl", "hamming", "lcs", "qgram", "cosine", "jaccard", "jw", "soundex"};
    int which = -1;
    for (int i = 0; i < 10; ++i)
        if (std::strcmp(argv[1], names[i]) == 0) which = i;
    if (which < 0) return 198;
    const auto method = static_cast<tx::StringDistance>(which);
    const std::size_t q = static_cast<std::size_t>(std::strtoull(argv[2], nullptr, 10));
    const double p = std::strtod(argv[3], nullptr);
    const bool similarity = std::strcmp(argv[4], "1") == 0, listed = std::strcmp(argv[5], "-") != 0,
               fixed = std::strcmp(argv[6], "1") == 0;
    auto points = [](const std::string& s) {
        std::u32string out;
        for (std::size_t i = 0; i < s.size();) {
            const unsigned char c = s[i];
            const int extra = c < 0x80 ? 0 : c < 0xE0 ? 1 : c < 0xF0 ? 2 : 3;
            char32_t v = extra == 0 ? c : c & (0x3F >> extra);
            for (int k = 1; k <= extra && i + k < s.size(); ++k) v = (v << 6) | (static_cast<unsigned char>(s[i + k]) & 0x3F);
            out += v;
            i += 1 + extra;
        }
        return out;
    };
    std::vector<std::u32string> others;
    if (listed) {
        std::ifstream in(argv[5], std::ios::binary);
        std::string line;
        while (std::getline(in, line)) {
            if (!line.empty() && line.back() == '\r') line.pop_back();
            others.push_back(points(line));
        }
    } else if (fixed)
        others.push_back(points(global_text("TX_ARG")));
    const bool paired = !listed && !fixed;
    const ST_int result = paired ? 3 : 2;
    std::string text;
    double n = 0, sum = 0;
    for (ST_int j = SF_in1(); j <= SF_in2(); ++j) {
        if (!SF_ifobs(j)) continue;
        if (n && static_cast<std::size_t>(n) % 256 == 0) {
            SF_poll();
            if (SW_stopflag) return 1;
        }
        if (ST_retcode rc = read_value(1, j, text)) return rc;
        const std::u32string a = points(text);
        if (paired) {
            if (ST_retcode rc = read_value(2, j, text)) return rc;
            others.assign(1, points(text));
        }
        double best = SV_missval;
        std::size_t at = 0;
        for (std::size_t i = 0; i < others.size(); ++i) {
            // these compare every character with every other one; dl keeps them all in memory, 8 bytes each
            if (which < 3 || which == 4 || which == 8) {
                const double cells = static_cast<double>(a.size()) * static_cast<double>(others[i].size());
                if (cells > (which == 2 ? 2.5e7 : 1e9)) {
                    error("texts of " + std::to_string(a.size()) + " and " + std::to_string(others[i].size()) +
                          " characters are too long to compare with method(" + argv[1] +
                          "); use method(cosine), jaccard or qgram, or tx sim");
                    return 198;
                }
            }
            double d = tx::string_distance(a, others[i], method, q, p);
            if (d < 0) continue;
            if (similarity) {
                const double scale = tx::string_scale(a, others[i], method, q);
                d = scale > 0 ? 1 - d / scale : 1;
            }
            if (!at || (similarity ? d > best : d < best)) best = d, at = i + 1;
        }
        if (SF_vstore(result, j, at ? best : SV_missval)) return 498;
        if (listed && SF_vstore(result + 1, j, at ? static_cast<double>(at) : SV_missval)) return 498;
        if (at) sum += best, ++n;
    }
    return report({{"N", std::to_string(static_cast<std::size_t>(n))}, {"mean", n ? std::to_string(sum / n) : "."}});
}

// reuse <tokens> <ngram> <minimum> <passages> <common> <match> <mismatch> <gap> <threads> <frequent> <text 0|1>
// <positions 0|1>; variables text, id. frequent above 0: passages in that many documents, without pairs.
ST_retcode reuse_request(int argc, char* argv[]) {
    if (argc != 13) return 198;
    tx::Tokens t;
    tx::load(t, argv[1]);
    auto number = [&](int i) { return static_cast<std::size_t>(std::strtoull(argv[i], nullptr, 10)); };
    tx::ReuseOptions o;
    o.ngram = number(2), o.minimum = number(3), o.passages = number(4), o.common = number(5);
    o.match = std::strtod(argv[6], nullptr), o.mismatch = std::strtod(argv[7], nullptr), o.gap = std::strtod(argv[8], nullptr);
    o.threads = number(9);
    const std::size_t frequent = number(10);
    const bool with_text = number(11) != 0, positions = number(12) != 0;
    std::vector<ST_int> obs;
    std::vector<std::size_t> at;
    if (ST_retcode rc = match_docs(t.docs, obs, at, true)) return rc;
    std::vector<char> use(t.docs.ids.size(), 0);
    std::vector<ST_int> where(t.docs.ids.size(), 0);
    for (std::size_t i = 0; i < obs.size(); ++i) use[at[i]] = 1, where[at[i]] = obs[i];
    const auto cancel = []() {
        SF_poll();
        return SW_stopflag != 0;
    };
    std::string text;
    ST_retcode failed = 0;
    auto passage = [&](std::uint32_t d, std::uint64_t from, std::uint64_t to) {
        if ((failed = read_text(1, where[d], text))) return std::string();
        const std::size_t begin = std::min<std::size_t>(t.start[from], text.size());
        std::size_t end = std::min(text.size(), static_cast<std::size_t>(t.start[to]) + t.types[t.type[to]].size());
        end = std::min(end, begin + 2045);
        while (end > begin && end < text.size() && (static_cast<unsigned char>(text[end]) & 0xC0) == 0x80) --end;
        std::string out = text.substr(begin, end - begin);
        for (char& c : out)
            if (c == '\n' || c == '\r' || c == '\t') c = ' ';
        return out;
    };
    auto length = [&](std::uint64_t from, std::uint64_t to) {
        double n = 0;
        for (std::uint64_t i = from; i <= to; ++i) n += t.type[i] != tx::kGap;
        return n;
    };
    tx::Table table;
    if (frequent) {
        std::vector<tx::Occurrence> found;
        if (!tx::frequent_passages(t, use, o, frequent, cancel, found)) return 1;
        tx::Column which = make_column("passage", false), in = make_column("documents", false), id = make_column("id", true),
                   size = make_column("words", false), first = make_column("first", false), last = make_column("last", false),
                   said = make_column("text", true);
        std::size_t passages = 0;
        for (const tx::Occurrence& p : found) {
            which.number.push_back(p.passage), in.number.push_back(p.documents), id.text.push_back(t.docs.ids[p.document]);
            size.number.push_back(length(p.from, p.to));
            if (positions) {
                first.number.push_back(length(t.first[p.document], p.from));
                last.number.push_back(length(t.first[p.document], p.to));
            }
            if (with_text) said.text.push_back(passage(p.document, p.from, p.to));
            if (failed) return failed;
            passages = std::max<std::size_t>(passages, p.passage);
            ++table.rows;
        }
        table.columns = {std::move(which), std::move(in), std::move(id), std::move(size)};
        if (positions) table.columns.push_back(std::move(first)), table.columns.push_back(std::move(last));
        if (with_text) table.columns.push_back(std::move(said));
        return offer(std::move(table), {{"N", std::to_string(obs.size())}, {"N_passages", std::to_string(passages)},
                                        {"N_rows", std::to_string(found.size())}});
    }
    std::vector<tx::Passage> found;
    // after a while, how far it is; and early enough, a warning when the result will be very large
    const auto started = std::chrono::steady_clock::now();
    int shown = 0;
    bool warned = false;
    const auto progress = [&](double share, std::size_t so_far) {
        const double expected = so_far / share;
        const double bytes = expected * (with_text ? 2000.0 : 400.0);  // roughly, for short documents
        if (!warned && share >= 0.02 && share < 0.9 && bytes > 4e9) {
            warned = true;
            SF_display(buffer("note: about " + std::to_string(static_cast<long long>(expected / 1e5) / 10) +
                              " million passages are to be expected, which may take " +
                              std::to_string(static_cast<long long>(bytes / 1e9)) +
                              " GB of memory; press Break to stop, and use notext, frequent(), or a lower common()\n")
                           .data());
        }
        const int tenth = static_cast<int>(share * 10);
        if (tenth > shown && tenth < 10 && std::chrono::steady_clock::now() - started > std::chrono::seconds(10)) {
            shown = tenth;
            SF_display(buffer("  compared " + std::to_string(10 * tenth) + "% of the candidates, " +
                              std::to_string(so_far) + " passages so far\n")
                           .data());
        }
    };
    if (!tx::reuse(t, use, o, cancel, found, progress)) return 1;
    std::stable_sort(found.begin(), found.end(), [](const tx::Passage& a, const tx::Passage& b) { return a.score > b.score; });

    tx::Column id1 = make_column("id1", true), id2 = make_column("id2", true), score = make_column("score", false),
               matched = make_column("matched", false), words1 = make_column("words1", false),
               words2 = make_column("words2", false), first1 = make_column("first1", false), last1 = make_column("last1", false),
               first2 = make_column("first2", false), last2 = make_column("last2", false),
               passage1 = make_column("passage1", true), passage2 = make_column("passage2", true);
    std::unordered_set<std::uint64_t> pairs;
    for (const tx::Passage& p : found) {
        id1.text.push_back(t.docs.ids[p.first]);
        id2.text.push_back(t.docs.ids[p.second]);
        score.number.push_back(p.score);
        matched.number.push_back(p.matched);
        words1.number.push_back(length(p.from1, p.to1));
        words2.number.push_back(length(p.from2, p.to2));
        if (positions) {
            first1.number.push_back(length(t.first[p.first], p.from1));
            last1.number.push_back(length(t.first[p.first], p.to1));
            first2.number.push_back(length(t.first[p.second], p.from2));
            last2.number.push_back(length(t.first[p.second], p.to2));
        }
        if (with_text) {
            passage1.text.push_back(passage(p.first, p.from1, p.to1));
            passage2.text.push_back(passage(p.second, p.from2, p.to2));
        }
        if (failed) return failed;
        pairs.insert((static_cast<std::uint64_t>(p.first) << 32) | p.second);
        ++table.rows;
    }
    std::vector<tx::Passage>().swap(found);
    table.columns = {std::move(id1), std::move(id2), std::move(score), std::move(matched), std::move(words1), std::move(words2)};
    if (positions)
        for (tx::Column* c : {&first1, &last1, &first2, &last2}) table.columns.push_back(std::move(*c));
    if (with_text) table.columns.push_back(std::move(passage1)), table.columns.push_back(std::move(passage2));
    const std::string rows = std::to_string(table.rows);
    return offer(std::move(table), {{"N", std::to_string(obs.size())}, {"N_passages", rows}, {"N_pairs", std::to_string(pairs.size())}});
}

// shifted <word list> <shifters or -> <before> <after> <amplifier> <adversative>; variables text, score. The table
// holds the sentences.
ST_retcode shifted_request(int argc, char* argv[]) {
    if (argc != 7) return 198;
    tx::ShiftOptions o;
    o.before = static_cast<std::size_t>(std::strtoull(argv[3], nullptr, 10));
    o.after = static_cast<std::size_t>(std::strtoull(argv[4], nullptr, 10));
    o.amplifier = std::strtod(argv[5], nullptr);
    o.adversative = std::strtod(argv[6], nullptr);
    // lines of word and value, separated by a tab or the last comma
    auto read = [&](const char* path, const auto& take) -> ST_retcode {
        std::ifstream in(path, std::ios::binary);
        if (!in) {
            error(std::string("cannot read ") + path);
            return 601;
        }
        std::string line;
        std::size_t number = 0;
        auto trim = [](std::string s) {
            const auto from = s.find_first_not_of(" \t\r\""), to = s.find_last_not_of(" \t\r\"");
            return from == std::string::npos ? std::string() : s.substr(from, to - from + 1);
        };
        while (std::getline(in, line)) {
            ++number;
            if (number == 1 && line.compare(0, 3, "\xEF\xBB\xBF") == 0) line.erase(0, 3);
            if (trim(line).empty()) continue;
            std::size_t cut = line.find('\t');
            if (cut == std::string::npos) cut = line.rfind(',');
            const std::string word = cut == std::string::npos ? "" : tx::lowercase(trim(line.substr(0, cut)));
            const std::string value = cut == std::string::npos ? "" : tx::lowercase(trim(line.substr(cut + 1)));
            if (number == 1 && word == "word") continue;
            if (word.empty() || !take(word, value)) {
                error(std::string(path) + " line " + std::to_string(number) + " is not understood");
                return 198;
            }
        }
        return 0;
    };
    if (ST_retcode rc = read(argv[1], [&](const std::string& word, const std::string& value) {
            char* end = nullptr;
            const double v = std::strtod(value.c_str(), &end);
            if (value.empty() || *end || !std::isfinite(v)) return false;
            o.polarity[word] = v;
            o.longest = std::max<std::size_t>(o.longest, 1 + std::count(word.begin(), word.end(), ' '));
            return true;
        }))
        return rc;
    if (std::strcmp(argv[2], "-") == 0) o.shifter = tx::english_shifters();
    else if (ST_retcode rc = read(argv[2], [&](const std::string& word, const std::string& value) {
                 const char* names[] = {"negator", "amplifier", "deamplifier", "adversative"};
                 for (int i = 0; i < 4; ++i)
                     if (value == names[i] || value == std::to_string(i + 1)) return o.shifter[word] = i + 1, true;
                 return false;
             }))
        return rc;
    if (o.polarity.empty()) {
        error("the word list is empty");
        return 198;
    }
    tx::Table table;
    table.columns = {make_column("obs", false), make_column("sentence", false), make_column("words", false),
                     make_column("score", false), make_column("text", true)};
    std::string text;
    std::size_t n = 0;
    for (ST_int j = SF_in1(); j <= SF_in2(); ++j) {
        if (!SF_ifobs(j)) continue;
        if (n % 256 == 0) {
            SF_poll();
            if (SW_stopflag) return 1;
        }
        if (ST_retcode rc = read_text(1, j, text)) return rc;
        const std::vector<tx::SentenceScore> sentences = tx::shifted_sentiment(text, o);
        double sum = 0;
        for (std::size_t s = 0; s < sentences.size(); ++s) {
            sum += sentences[s].score;
            table.columns[0].number.push_back(j);
            table.columns[1].number.push_back(s + 1.0);
            table.columns[2].number.push_back(static_cast<double>(sentences[s].words));
            table.columns[3].number.push_back(sentences[s].score);
            std::size_t length = std::min<std::size_t>(sentences[s].length, 2045);
            while (length && sentences[s].start + length < text.size() &&
                   (static_cast<unsigned char>(text[sentences[s].start + length]) & 0xC0) == 0x80)
                --length;
            std::string piece = text.substr(sentences[s].start, length);
            for (char& c : piece)
                if (c == '\n' || c == '\r' || c == '\t') c = ' ';
            table.columns[4].text.push_back(piece);
            ++table.rows;
        }
        if (SF_vstore(2, j, sentences.empty() ? SV_missval : sum / sentences.size())) return 498;
        ++n;
    }
    const std::string rows = std::to_string(table.rows);
    return offer(std::move(table), {{"N", std::to_string(n)}, {"N_sentences", rows}});
}

ST_retcode scale_request(int argc, char* argv[]) {
    if (argc != 9) return 198;
    tx::Dtm m;
    tx::load(m, argv[1]);
    const bool scores = std::strcmp(argv[5], "1") == 0, shares = std::strcmp(argv[5], "2") == 0;
    std::vector<ST_int> obs;
    std::vector<std::size_t> at;
    if (ST_retcode rc = match_docs(m.docs, obs, at, true)) return rc;
    std::vector<std::pair<std::size_t, ST_int>> used;  // in the dtm's order
    for (std::size_t i = 0; i < obs.size(); ++i)
        if (m.first[at[i] + 1] > m.first[at[i]]) used.push_back({at[i], obs[i]});
    std::sort(used.begin(), used.end());
    std::vector<std::int64_t> term(m.terms.size(), -1);
    for (const auto& u : used)
        for (std::uint64_t i = m.first[u.first]; i < m.first[u.first + 1]; ++i) term[m.term[i]] = 0;
    tx::scale::Corpus c;
    std::vector<std::uint32_t> original;
    for (std::size_t t = 0; t < term.size(); ++t)
        if (term[t] == 0) term[t] = static_cast<std::int64_t>(original.size()), original.push_back(static_cast<std::uint32_t>(t));
    c.terms = original.size();
    if (used.size() < 3 || c.terms < 2) {
        error("too few documents or words to place on a dimension");
        return 2001;
    }
    std::vector<double> reference;
    for (const auto& u : used) {
        for (std::uint64_t i = m.first[u.first]; i < m.first[u.first + 1]; ++i) {
            c.term.push_back(static_cast<std::uint32_t>(term[m.term[i]]));
            c.count.push_back(static_cast<double>(m.count[i]));
        }
        c.first.push_back(c.term.size());
        double v = 0;
        if (SF_vdata(3, u.second, &v)) return 498;
        reference.push_back(SF_is_missing(v) ? std::nan("") : v);
    }
    auto store = [&](int var, std::size_t d, double v) {
        return SF_vstore(var, used[d].second, std::isfinite(v) ? v : SV_missval);
    };
    tx::Table table;
    std::vector<std::pair<std::string, std::string>> results = {{"N", std::to_string(used.size())},
                                                              {"N_terms", std::to_string(c.terms)}};
    char number[40];
    if (shares) {
        std::vector<double> values;
        for (double v : reference)
            if (!std::isnan(v)) values.push_back(v);
        std::sort(values.begin(), values.end());
        values.erase(std::unique(values.begin(), values.end()), values.end());
        if (values.size() != 2) {
            error("affinity needs reference() to take exactly two values among the documents used");
            return 198;
        }
        std::vector<int> group;
        for (double v : reference) group.push_back(std::isnan(v) ? -1 : v == values[1]);
        const tx::scale::Affinity a = tx::scale::affinity(c, group);
        for (std::size_t d = 0; d < used.size(); ++d)
            if (store(4, d, a.theta[d]) || store(5, d, a.se[d])) return 498;
        table.columns = {make_column("term", true), make_column("p_low", false), make_column("p_high", false)};
        for (std::size_t t = 0; t < c.terms; ++t)
            if (std::isfinite(a.first[t])) {
                table.columns[0].text.push_back(m.terms[original[t]]);
                table.columns[1].number.push_back(a.first[t]);
                table.columns[2].number.push_back(a.second[t]);
            }
        results.push_back({"N_reference", std::to_string(a.references)});
    } else if (scores) {
        const tx::scale::Wordscores w = tx::scale::wordscores(c, reference, std::strtod(argv[8], nullptr));
        if (w.references < 2) {
            error("fewer than 2 reference documents with words");
            return 2001;
        }
        // with one score for every reference every word, and so every document, gets that score
        double low = std::numeric_limits<double>::infinity(), high = -low;
        for (std::size_t d = 0; d < used.size(); ++d)
            if (!std::isnan(reference[d]) && c.first[d + 1] > c.first[d]) {
                low = std::min(low, reference[d]);
                high = std::max(high, reference[d]);
            }
        if (!(high > low)) {
            error("all reference documents have the same score: reference() needs at least two different ones");
            return 459;
        }
        for (std::size_t d = 0; d < used.size(); ++d)
            if (store(4, d, w.score[d]) || store(5, d, w.se[d]) || store(6, d, w.rescaled[d])) return 498;
        table.columns = {make_column("term", true), make_column("score", false)};
        for (std::size_t t = 0; t < c.terms; ++t)
            if (std::isfinite(w.word[t])) {
                table.columns[0].text.push_back(m.terms[original[t]]);
                table.columns[1].number.push_back(w.word[t]);
            }
        results.push_back({"N_reference", std::to_string(w.references)});
    } else {
        const auto low = static_cast<ST_int>(std::strtol(argv[6], nullptr, 10));
        const auto high = static_cast<ST_int>(std::strtol(argv[7], nullptr, 10));
        std::size_t at_low = used.size(), at_high = used.size();
        for (std::size_t d = 0; d < used.size(); ++d) {
            if (used[d].second == low) at_low = d;
            if (used[d].second == high) at_high = d;
        }
        if (low == 0 && high == 0) at_low = 0, at_high = 1;
        if (at_low == used.size() || at_high == used.size() || at_low == at_high) {
            error("direction() needs the numbers of two different observations that are used");
            return 198;
        }
        tx::scale::Wordfish w;
        try {
            w = tx::scale::wordfish(c, at_low, at_high, std::strtoull(argv[3], nullptr, 10), std::strtod(argv[4], nullptr),
                                    threads_from(argv[2]), [] {
                                        SF_poll();
                                        return SW_stopflag != 0;
                                    });
        } catch (const tx::scale::Stopped&) {
            return 1;
        }
        for (std::size_t d = 0; d < used.size(); ++d)
            if (store(4, d, w.theta[d]) || store(5, d, w.se[d])) return 498;
        table.columns = {make_column("term", true), make_column("beta", false), make_column("psi", false)};
        for (std::size_t t = 0; t < c.terms; ++t) {
            table.columns[0].text.push_back(m.terms[original[t]]);
            table.columns[1].number.push_back(w.beta[t]);
            table.columns[2].number.push_back(w.psi[t]);
        }
        std::snprintf(number, sizeof number, "%.17g", w.loglik);
        results.push_back({"ll", number});
        results.push_back({"iterations", std::to_string(w.iterations)});
        results.push_back({"converged", w.converged ? "1" : "0"});
    }
    table.rows = table.columns[0].text.size();
    return offer(std::move(table), std::move(results));
}

// split <unit 0|1|2> <size> <overlap>; variables: text, and the number of parts, which is filled.
// The table holds the byte range of every part, in the order of the observations.
ST_retcode split_request(int argc, char* argv[]) {
    if (argc != 4) return 198;
    const auto unit = static_cast<tx::Unit>(std::strtoul(argv[1], nullptr, 10));
    const std::size_t size = std::strtoull(argv[2], nullptr, 10), overlap = std::strtoull(argv[3], nullptr, 10);
    tx::Table table;
    table.columns = {make_column("start", false), make_column("length", false)};
    std::string text;
    for (ST_int j = SF_in1(); j <= SF_in2(); ++j) {
        if (!SF_ifobs(j)) continue;
        if (ST_retcode rc = read_text(1, j, text)) return rc;
        const auto parts = tx::segments(text, unit, size, overlap);
        if (SF_vstore(2, j, static_cast<double>(parts.size()))) return 498;
        for (const auto& part : parts) {
            table.columns[0].number.push_back(part.first + 1.0);
            table.columns[1].number.push_back(part.second);
        }
    }
    table.rows = table.columns[0].number.size();
    const std::size_t rows = table.rows;
    return offer(std::move(table), {{"N_parts", std::to_string(rows)}});
}

// collocations <tokens> <min count>
ST_retcode collocations_request(int argc, char* argv[]) {
    if (argc != 3) return 198;
    tx::Tokens t;
    tx::load(t, argv[1]);
    if (t.options.find("ngrams=1 ") == std::string::npos && (t.options + " ").find("ngrams=1 ") == std::string::npos) {
        error("collocations needs tokens made without ngrams()");
        return 198;
    }
    tx::Table table = tx::collocations(t, std::strtoull(argv[2], nullptr, 10));
    const std::size_t rows = table.rows;
    return offer(std::move(table), {{"N_collocations", std::to_string(rows)}});
}

// correlate <dtm>; the term in global TX_ARG.
ST_retcode correlate_request(int argc, char* argv[]) {
    if (argc != 2) return 198;
    tx::Dtm m;
    tx::load(m, argv[1]);
    tx::Table table;
    try {
        table = tx::word_correlations(m, global_text("TX_ARG"));
    } catch (const std::invalid_argument& e) {
        error(e.what());
        return 111;
    }
    const std::size_t rows = table.rows;
    return offer(std::move(table), {{"N_terms", std::to_string(rows)}});
}


// convert <json|docx|xml>; (xml: record name in TX_ARG3) the input and output paths in globals TX_ARG and TX_ARG2.
ST_retcode convert_request(int argc, char* argv[]) {
    if (argc != 2) return 198;
    try {
        const std::string in = global_text("TX_ARG"), out = global_text("TX_ARG2");
        if (std::strcmp(argv[1], "json") == 0) return report({{"N", std::to_string(tx::json_to_csv(in, out))}});
        if (std::strcmp(argv[1], "xml") == 0)
            return report({{"N", std::to_string(tx::xml_to_csv(in, out, global_text("TX_ARG3")))}});
        if (std::strcmp(argv[1], "mail") == 0) {  // in names a file listing the message files, path tab name
            std::ifstream list(in, std::ios::binary);
            std::vector<std::pair<std::string, std::string>> files;
            for (std::string line; std::getline(list, line);) {
                if (!line.empty() && line.back() == '\r') line.pop_back();
                const std::size_t tab = line.find('\t');
                if (tab != std::string::npos) files.emplace_back(line.substr(0, tab), line.substr(tab + 1));
            }
            const tx::MailCounts n = tx::mail_to_csv(files, out, global_text("TX_ARG3") == "1");
            return report({{"N", std::to_string(n.messages)}, {"N_charsets", std::to_string(n.charsets)}});
        }
        if (std::strcmp(argv[1], "html") == 0) tx::html_to_text(in, out);
        else if (std::strcmp(argv[1], "rtf") == 0) tx::rtf_to_text(in, out);
        else if (std::strcmp(argv[1], "odt") == 0) tx::odt_to_text(in, out);
        else if (std::strcmp(argv[1], "epub") == 0) tx::epub_to_text(in, out);
        else tx::docx_to_text(in, out);
        return report({{"N", "1"}});
    } catch (const std::runtime_error& e) {
        error(e.what());
        return 610;
    }
}

// keepvectors <file>; variables word v1 ... vN of a frame of word vectors.
ST_retcode keepvectors_request(int argc, char* argv[]) {
    if (argc != 2 || SF_nvars() < 2) return 198;
    std::ofstream out(argv[1], std::ios::binary);
    const int dim = SF_nvars() - 1;
    out << dim << '\n';
    std::string word;
    for (ST_int j = SF_in1(); j <= SF_in2(); ++j) {
        if (ST_retcode rc = read_value(1, j, word)) return rc;
        out << word << '\n';
        for (int k = 0; k < dim; ++k) {
            double v = 0;
            if (SF_vdata(k + 2, j, &v)) return 498;
            const float f = SF_is_missing(v) ? 0.0f : static_cast<float>(v);
            out.write(reinterpret_cast<const char*>(&f), sizeof f);
        }
    }
    return out.flush() ? 0 : 603;
}

// wmd <dtm> <vectors file> <relaxed> <threads>; variables id text result [if]; the reference id in global TX_ARG.
ST_retcode wmd_request(int argc, char* argv[]) {
    if (argc != 5) return 198;
    tx::Dtm m;
    tx::load(m, argv[1]);
    const bool relaxed = std::strcmp(argv[3], "1") == 0;
    std::ifstream in(argv[2], std::ios::binary);
    std::size_t dim = 0;
    in >> dim;
    in.ignore();
    std::unordered_map<std::string, std::uint32_t> column;
    for (std::size_t t = 0; t < m.terms.size(); ++t) column.emplace(m.terms[t], static_cast<std::uint32_t>(t));
    std::vector<std::vector<float>> vector(m.terms.size());
    std::vector<float> v(dim);
    std::string word;
    while (dim && std::getline(in, word) && in.read(reinterpret_cast<char*>(v.data()), static_cast<std::streamsize>(dim * sizeof(float)))) {
        const auto it = column.find(word);
        if (it != column.end()) vector[it->second] = v;
    }
    std::size_t known = 0;
    for (const auto& x : vector) known += !x.empty();
    if (!known) {
        error("no term of the matrix has a word vector");
        return 459;
    }
    const std::string wanted = global_text("TX_ARG");
    std::size_t to = m.docs.ids.size();
    std::unordered_map<std::string, std::size_t> where;
    for (std::size_t d = 0; d < m.docs.ids.size(); ++d) {
        where.emplace(m.docs.ids[d], d);
        if (m.docs.ids[d] == wanted) to = d;
    }
    if (to == m.docs.ids.size()) {
        error("no document in the object has identifier " + wanted);
        return 111;
    }
    auto words = [&](std::size_t d, std::vector<std::uint32_t>& term, std::vector<std::uint32_t>& count) {
        term.clear(), count.clear();
        for (std::uint64_t i = m.first[d]; i < m.first[d + 1]; ++i)
            if (!vector[m.term[i]].empty()) term.push_back(m.term[i]), count.push_back(m.count[i]);
    };
    std::vector<std::uint32_t> target, target_count;
    words(to, target, target_count);
    if (target.empty()) {
        error("no word of document " + wanted + " has a vector");
        return 459;
    }

    std::vector<std::pair<std::size_t, ST_int>> rows;
    std::string text, id;
    for (ST_int j = SF_in1(); j <= SF_in2(); ++j) {
        if (!SF_ifobs(j)) continue;
        ST_retcode rc = read_value(1, j, id);
        if (!rc) rc = read_value(2, j, text);
        if (rc) return rc;
        const auto it = where.find(id);
        if (it == where.end()) continue;
        if (tx::hash(text) != m.docs.hashes[it->second]) {
            error("the text of document " + id + " has changed since the object was made");
            return 459;
        }
        rows.push_back({it->second, j});
    }
    const unsigned threads = std::max(1u, threads_from(argv[4]));
    std::vector<double> result(rows.size(), std::nan(""));
    std::vector<char> failed(threads, 0);
    for (std::size_t block = 0; block < rows.size(); block += threads) {
        SF_poll();
        if (SW_stopflag) return 1;
        const std::size_t end = std::min(rows.size(), block + threads);
        auto one = [&](std::size_t r) {
            try {
                std::vector<std::uint32_t> term, count;
                words(rows[r].first, term, count);
                if (term.empty()) return;
                if (static_cast<double>(term.size()) * target.size() > 4e6) throw std::length_error("");
                std::vector<double> cost(term.size() * target.size());
                for (std::size_t i = 0; i < term.size(); ++i)
                    for (std::size_t j = 0; j < target.size(); ++j) {
                        double s = 0;
                        for (std::size_t k = 0; k < dim; ++k) {
                            const double d = static_cast<double>(vector[term[i]][k]) - vector[target[j]][k];
                            s += d * d;
                        }
                        cost[i * target.size() + j] = std::sqrt(s);
                    }
                result[r] = tx::word_movers(cost, count, target_count, relaxed);
            } catch (...) {
                failed[r - block] = 1;
            }
        };
        std::vector<std::thread> workers;
        std::size_t started = block + 1;
        try {
            for (; started < end; ++started) workers.emplace_back(one, started);
        } catch (const std::system_error&) {
        }
        one(block);
        for (std::size_t r = started; r < end; ++r) one(r);
        for (auto& w : workers) w.join();
        for (char f : failed)
            if (f) {
                error("documents too long for word mover's distance; shorten them (tx reshape) or trim the matrix");
                return 920;
            }
    }
    std::size_t n = 0;
    for (std::size_t r = 0; r < rows.size(); ++r) {
        if (SF_vstore(3, rows[r].second, std::isfinite(result[r]) ? result[r] : SV_missval)) return 498;
        n += std::isfinite(result[r]);
    }
    return report({{"N", std::to_string(n)}, {"N_vectors", std::to_string(known)}, {"N_terms", std::to_string(m.terms.size())}});
}

// map <embeddings or -> <umap|tsne> <neighbours> <perplexity> <iterations> <seed> <threads>
// With embeddings the variables are text id x y [if]; otherwise the numbers to be mapped, then x y [if].
ST_retcode map_request(int argc, char* argv[]) {
    if (argc != 8) return 198;
    const bool stored = std::strcmp(argv[1], "-") != 0, neighbours = std::strcmp(argv[2], "umap") == 0;
    std::vector<ST_int> used;
    std::vector<double> x;
    std::size_t dim = 0;
    ST_int out = 0;
    if (stored) {
        tx::Embeddings e;
        tx::load(e, argv[1]);
        std::vector<ST_int> obs;
        std::vector<std::size_t> at;
        if (ST_retcode rc = match_docs(e.docs, obs, at, true)) return rc;
        dim = e.dim;
        out = 3;
        for (std::size_t i = 0; i < obs.size(); ++i) {
            const float* v = &e.value[at[i] * e.dim];
            if (std::all_of(v, v + e.dim, [](float f) { return f == 0; })) continue;
            x.insert(x.end(), v, v + e.dim);
            used.push_back(obs[i]);
        }
    } else {
        if (SF_nvars() < 4) return 198;
        dim = static_cast<std::size_t>(SF_nvars() - 2);
        out = static_cast<ST_int>(dim + 1);
        std::vector<double> row(dim);
        for (ST_int j = SF_in1(); j <= SF_in2(); ++j) {
            if (!SF_ifobs(j)) continue;
            bool complete = true, any = false;
            for (std::size_t k = 0; k < dim; ++k) {
                if (SF_vdata(static_cast<ST_int>(k + 1), j, &row[k])) return 498;
                complete = complete && !SF_is_missing(row[k]);
                any = any || row[k] != 0;
            }
            if (!complete || !any) continue;
            x.insert(x.end(), row.begin(), row.end());
            used.push_back(j);
        }
    }
    const std::size_t n = used.size();
    if (n < 5) {
        error("fewer than 5 rows to map");
        return 2001;
    }
    if (n > (neighbours ? 500000u : 20000u)) {
        error("too many rows for this method");
        return 198;
    }
    // unit length, so that both methods see cosine distances
    for (std::size_t i = 0; i < n; ++i) {
        double s = 0;
        for (std::size_t k = 0; k < dim; ++k) s += x[i * dim + k] * x[i * dim + k];
        for (std::size_t k = 0; k < dim; ++k) x[i * dim + k] /= std::sqrt(s);
    }
    const auto cancel = [] {
        SF_poll();
        return SW_stopflag != 0;
    };
    const auto seed = std::strtoull(argv[6], nullptr, 10);
    std::vector<double> y;
    std::vector<std::pair<std::string, std::string>> results = {{"N", std::to_string(n)}};
    if (neighbours) {
        tx::topics::Points p;
        p.n = n, p.dim = dim;
        p.value.assign(x.begin(), x.end());
        tx::topics::Options o;
        o.neighbors = std::min<std::size_t>(std::strtoull(argv[3], nullptr, 10), n - 1);
        o.components = 2;
        o.seed = seed;
        o.threads = threads_from(argv[7]);
        try {
            const auto graph = tx::topics::umap_neighbours(p, o, seed, cancel);
            const auto placed = tx::topics::umap(p, graph, o, cancel);
            y.assign(placed.value.begin(), placed.value.end());
        } catch (const tx::topics::Stopped&) {
            return 1;
        }
    } else {
        tx::TsneOptions o;
        o.perplexity = std::strtod(argv[4], nullptr);
        o.iterations = std::strtoull(argv[5], nullptr, 10);
        o.seed = seed;
        o.threads = threads_from(argv[7]);
        auto r = tx::tsne(x, n, dim, o, cancel);
        if (r.y.empty()) return 1;
        y = std::move(r.y);
        char number[40];
        std::snprintf(number, sizeof number, "%.17g", r.divergence);
        results.push_back({"divergence", number});
    }
    for (std::size_t i = 0; i < n; ++i)
        if (SF_vstore(out, used[i], y[2 * i]) || SF_vstore(out + 1, used[i], y[2 * i + 1])) return 498;
    return report(results);
}

ST_retcode effect_request(int argc, char* argv[]) {
    if (argc < 8) return 198;
    const SavedModel s = read_model(argv[1]);
    auto number = [&](int i) { return static_cast<std::size_t>(std::strtoull(argv[i], nullptr, 10)); };
    const std::size_t p = number(2), k = s.model.k;
    if (s.lda) {
        error("tx effect needs a structural topic model, from tx stm");
        return 459;
    }
    std::vector<std::size_t> topics;
    for (int i = 7; i < argc; ++i) {
        const std::size_t t = number(i);
        if (t < 1 || t > k) {
            error("topics() must be from 1 to " + std::to_string(k));
            return 198;
        }
        topics.push_back(t - 1);
    }
    std::vector<ST_int> obs;
    std::vector<std::size_t> at;
    if (ST_retcode rc = match_docs(s.docs, obs, at, true)) return rc;
    std::vector<double> x;
    for (ST_int j : obs) {
        for (std::size_t a = 0; a < p; ++a) {
            double v = 0;
            if (SF_vdata(static_cast<ST_int>(3 + a), j, &v)) return 498;
            x.push_back(v);
        }
        x.push_back(1);
        if (SF_vstore(static_cast<ST_int>(3 + p), j, 1)) return 498;  // in the regression
    }
    const auto cancel = []() {
        SF_poll();
        return SW_stopflag != 0;
    };
    tx::stm::Effects e;
    try {
        e = tx::stm::effects(s.model, at, x, p + 1, topics, number(3), number(4), cancel);
    } catch (const tx::stm::Stopped&) {
        return 1;
    }
    const std::size_t q = topics.size() * (p + 1);
    for (std::size_t a = 0; a < q; ++a) {
        if (SF_mat_store(argv[5], 1, static_cast<ST_int>(a + 1), e.b[a])) return 498;
        for (std::size_t b = 0; b < q; ++b)
            if (SF_mat_store(argv[6], static_cast<ST_int>(a + 1), static_cast<ST_int>(b + 1),
                             .5 * (e.v[a * q + b] + e.v[b * q + a])))
                return 498;
    }
    return report({{"N", std::to_string(obs.size())}});
}

// model <model file>: its number of topics.
ST_retcode model_request(int argc, char* argv[]) {
    if (argc != 2) return 198;
    const SavedModel s = read_model(argv[1]);
    return report({{"k", std::to_string(s.model.k)}, {"N_docs", std::to_string(s.docs.ids.size())}});
}

ST_retcode version_request() {
    ST_retcode rc = set_local("tx_keys", "version protocol platform threads");
    if (!rc) rc = set_local("tx_version", tx::kVersion);
    if (!rc) rc = set_local("tx_protocol", std::to_string(tx::kProtocol));
    if (!rc) rc = set_local("tx_platform", tx::platform());
    if (!rc) rc = set_local("tx_threads", std::to_string(tx::hardware_threads()));
    return rc;
}

}  // namespace

STDLL stata_call(int argc, char* argv[]) {
    // No C++ exception may reach Stata.
    try {
        if (argc == 1 && std::strcmp(argv[0], "version") == 0) return version_request();
        const std::string request = argc ? argv[0] : "";
        for (const char* language : {"german", "french", "spanish", "italian", "portuguese", "dutch", "swedish", "norwegian",
                                     "danish", "finnish", "russian"})
            tx::udlemma::set_file(language, global_text((std::string("TX_LEMMA_") + language).c_str()));
        if (request == "check" && argc == 1) return check_request();
        if (request == "token") return token_request(argc, argv);
        if (request == "dtm") return dtm_request(argc, argv);
        if (request == "subset") return subset_request(argc, argv);
        if (request == "export") return export_request(argc, argv);
        if (request == "indtm") return indtm_request(argc, argv);
        if (request == "network") return network_request(argc, argv);
        if (request == "stm") return stm_request(argc, argv);
        if (request == "effect") return effect_request(argc, argv);
        if (request == "keeplinks") return keeplinks_request(argc, argv);
        if (request == "rtm") return rtm_request(argc, argv);
        if (request == "blockmodel") return blockmodel_request(argc, argv);
        if (request == "nubbi") return nubbi_request(argc, argv);
        if (request == "nubbipairs") return offer(std::move(nubbi_pairs), {});
        if (request == "normalize") return normalize_request(argc, argv);
        if (request == "hlda") return hlda_request(argc, argv);
        if (request == "infer") return infer_request(argc, argv);
        if (request == "decompose") return decompose_request(argc, argv);
        if (request == "summarize") return summarize_request(argc, argv);
        if (request == "keywords") return keywords_request(argc, argv);
        if (request == "coherence") return coherence_request(argc, argv);
        if (request == "embedreg") return embedreg_request(argc, argv);
        if (request == "embedcount") return embedcount_request(argc, argv);
        if (request == "strdist") return strdist_request(argc, argv);
        if (request == "reuse") return reuse_request(argc, argv);
        if (request == "lss") return lss_request(argc, argv);
        if (request == "scale") return scale_request(argc, argv);
        if (request == "train") return train_request(argc, argv);
        if (request == "seedtrain") return seedtrain_request(argc, argv);
        if (request == "classes") return classes_request(argc, argv);
        if (request == "predict") return predict_request(argc, argv);
        if (request == "assoc") return assoc_request(argc, argv);
        if (request == "spell") return spell_request(argc, argv);
        if (request == "language") return language_request(argc, argv);
        if (request == "tagger") return tagger_request(argc, argv);
        if (request == "annotate") return annotate_request(argc, argv);
        if (request == "map") return map_request(argc, argv);
        if (request == "keepvectors") return keepvectors_request(argc, argv);
        if (request == "wmd") return wmd_request(argc, argv);
        if (request == "convert") return convert_request(argc, argv);
        if (request == "collocations") return collocations_request(argc, argv);
        if (request == "correlate") return correlate_request(argc, argv);
        if (request == "split") return split_request(argc, argv);
        if (request == "model") return model_request(argc, argv);
        if (request == "wordvec") return wordvec_request(argc, argv);
        if (request == "freq") return freq_request(argc, argv);
        if (request == "keyness") return keyness_request(argc, argv);
        if (request == "kwic") return kwic_request(argc, argv);
        if (request == "stats") return stats_request(argc, argv);
        if (request == "fill") return fill_request(argc, argv);
        if (request == "categories") return categories_request(argc, argv);
        if (request == "dict") return dict_request(argc, argv);
        if (request == "expand") return expand_request(argc, argv);
        if (request == "simto") return simto_request(argc, argv);
        if (request == "neighbours") return neighbours_request(argc, argv);
        if (request == "dup") return dup_request(argc, argv);
        if (request == "topics") return topics_request(argc, argv);
        if (request == "sentiment") return sentiment_request(argc, argv);
        if (request == "shifted") return shifted_request(argc, argv);
        if (request == "embvars") return embvars_request(argc, argv);
        if (request == "source") return source_request(argc, argv);
        if (request == "describe") return describe_request(argc, argv);
        if (request == "pack") return pack_request(argc, argv);
        if (request == "list") return list_request(argc, argv);
        if (request == "unpack") return unpack_request(argc, argv);
        error("unknown request");
        return 198;
    } catch (const std::exception& e) {
        error(e.what());
        return 498;
    } catch (...) {
        error("unknown error");
        return 498;
    }
}
