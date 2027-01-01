#include "tx/corpus.hpp"

#include <algorithm>
#include <cctype>
#include <deque>
#include <exception>
#include <functional>
#include <string_view>
#include <system_error>
#include <thread>
#include <unordered_map>

#include "tx/lemma.hpp"
#include "tx/udlemma.hpp"
#include "tx/stem.hpp"

namespace tx {
namespace {

// Each word is stored once; the index points into the store.
struct Vocabulary {
    std::deque<std::string> words;  // a deque never moves its elements
    std::unordered_map<std::string_view, std::uint32_t> index;
    std::uint32_t operator()(const std::string& w) {
        const auto it = index.find(w);
        if (it != index.end()) return it->second;
        const auto id = static_cast<std::uint32_t>(words.size());
        words.push_back(w);
        index.emplace(words.back(), id);
        return id;
    }
    std::vector<std::string> take() {
        index.clear();
        std::vector<std::string> out(std::make_move_iterator(words.begin()), std::make_move_iterator(words.end()));
        words.clear();
        return out;
    }
};

std::size_t utf8_length(const std::string& s) {
    std::size_t n = 0;
    for (unsigned char c : s) n += (c & 0xC0) != 0x80;
    return n;
}

// * stands for any run of characters, ? for one character.
bool matches(const std::string& pattern, const std::string& s) {
    std::size_t p = 0, i = 0, star = std::string::npos, back = 0;
    auto step = [&](std::size_t at) {
        do ++at;
        while (at < s.size() && (static_cast<unsigned char>(s[at]) & 0xC0) == 0x80);
        return at;
    };
    while (i < s.size()) {
        if (p < pattern.size() && pattern[p] == '*') {
            star = p++, back = i;
        } else if (p < pattern.size() && pattern[p] == '?') {
            ++p, i = step(i);
        } else if (p < pattern.size() && pattern[p] == s[i]) {
            ++p, ++i;
        } else if (star != std::string::npos) {
            p = star + 1, i = back = step(back);
        } else {
            return false;
        }
    }
    while (p < pattern.size() && pattern[p] == '*') ++p;
    return p == pattern.size();
}

// Whether the options say to leave this word out.
bool dropped(const std::string& low, const TokenOptions& o) {
    if (!o.stopwords.empty() && o.stopwords.count(low)) return true;
    if (o.min_length || o.max_length) {
        const std::size_t n = utf8_length(low);
        if (n < o.min_length || (o.max_length && n > o.max_length)) return true;
    }
    auto any = [&](const std::vector<std::string>& patterns) {
        for (const auto& p : patterns)
            if (matches(p, low)) return true;
        return false;
    };
    return (!o.keep.empty() && !any(o.keep)) || any(o.drop);
}

// A run of consecutive documents tokenised by one thread with its own vocabulary.
struct Chunk {
    std::vector<std::uint64_t> length, hash;
    std::vector<std::uint32_t> type, start, sentence, count;  // count only when tokens are not kept
    Vocabulary vocabulary;
    std::exception_ptr failure;
};

void run(const std::vector<std::string>& texts, std::size_t from, std::size_t to, const TokenOptions& o,
         bool keep_tokens, Chunk& out) {
    try {
        Stemmer stem(o.language);
        std::vector<Piece> pieces;
        std::unordered_map<std::string, std::string> stems, lemmas;
        struct Item { std::string word; std::uint32_t start, sentence; bool gap, word_kind; };
        std::vector<Item> items;
        std::vector<std::uint32_t> seen, touched;
        for (std::size_t d = from; d < to; ++d) {
            const std::string& text = texts[d];
            split(text, o.hyphens, pieces);
            items.clear();
            std::uint32_t sentence = 0;
            bool first = true;
            for (const Piece& p : pieces) {
                if (p.starts_sentence && !first) ++sentence;
                first = false;
                if ((p.kind == Kind::punct && !o.punct) || (p.kind == Kind::number && !o.numbers) ||
                    (p.kind == Kind::url && !o.urls))
                    continue;
                std::string w = text.substr(p.start, p.length);
                if (p.kind != Kind::url) {
                    for (std::size_t at; (at = w.find("\xE2\x80\x99")) != std::string::npos;) w.replace(at, 3, "'");
                }
                if (o.lower) w = lowercase(w);
                if (!o.substitute.empty()) {
                    const auto it = o.substitute.find(lowercase(w));
                    if (it != o.substitute.end()) w = o.lower ? lowercase(it->second) : it->second;
                }
                items.push_back({std::move(w), p.start, sentence, false, p.kind == Kind::word});
            }

            // runs of words that make up a phrase become one token, the longest phrase first
            if (!o.phrases.empty()) {
                std::size_t out_at = 0;
                for (std::size_t i = 0; i < items.size();) {
                    std::size_t taken = 1;
                    for (const auto& phrase : o.phrases) {
                        if (phrase.size() <= taken || i + phrase.size() > items.size()) continue;
                        std::size_t k = 0;
                        while (k < phrase.size() && lowercase(items[i + k].word) == phrase[k]) ++k;
                        if (k == phrase.size()) taken = k;
                    }
                    Item joined = std::move(items[i]);
                    for (std::size_t k = 1; k < taken; ++k) joined.word += "_" + items[i + k].word;
                    if (taken > 1) joined.word_kind = false;  // a phrase is not stemmed
                    items[out_at++] = std::move(joined);
                    i += taken;
                }
                items.resize(out_at);
            }
            for (Item& item : items) {
                if (item.word.empty() || dropped(lowercase(item.word), o)) {
                    item.word.clear();
                    item.gap = true;
                } else if (o.stem && item.word_kind) {
                    auto it = stems.find(item.word);
                    if (it == stems.end()) it = stems.emplace(item.word, stem(item.word)).first;
                    item.word = it->second;
                } else if (o.lemma && item.word_kind && item.word == lowercase(item.word)) {
                    auto it = lemmas.find(item.word);
                    if (it == lemmas.end()) it = lemmas.emplace(item.word, o.language == "english" ? lemma(item.word)
                                                                              : udlemma::lemma_of(o.language, item.word)).first;
                    item.word = it->second;
                }
            }

            const std::size_t before = out.type.size();
            const bool unigrams_only = o.ngrams.size() == 1 && o.ngrams[0] == 1;
            auto emit = [&](const std::string& gram, std::uint32_t start, std::uint32_t in_sentence) {
                out.type.push_back(out.vocabulary(gram));
                out.start.push_back(start);
                out.sentence.push_back(in_sentence);
            };
            if (o.characters) {
                // letters and digits only, in their order: where each begins, and its sentence
                struct Letter { std::uint32_t start, sentence; std::string bytes; };
                std::vector<Letter> letters;
                std::uint32_t in_sentence = 0;
                bool begun = false;
                for (const Piece& p : pieces) {
                    if (p.starts_sentence && begun) ++in_sentence;
                    begun = true;
                    if (p.kind == Kind::punct) continue;
                    for (std::uint32_t at = 0; at < p.length;) {
                        std::uint32_t next = at + 1;
                        while (next < p.length && (static_cast<unsigned char>(text[p.start + next]) & 0xC0) == 0x80) ++next;
                        const unsigned char c = static_cast<unsigned char>(text[p.start + at]);
                        if (c >= 0x80 || std::isalnum(c)) {
                            std::string bytes = text.substr(p.start + at, next - at);
                            letters.push_back({p.start + at, in_sentence, o.lower ? lowercase(bytes) : bytes});
                        }
                        at = next;
                    }
                }
                const std::size_t n = static_cast<std::size_t>(o.characters);
                for (std::size_t i = 0; i + n <= letters.size(); ++i) {
                    std::string gram;
                    for (std::size_t k = 0; k < n; ++k) gram += letters[i + k].bytes;
                    emit(gram, letters[i].start, letters[i].sentence);
                }
            }
            for (int n : o.ngrams) {
                if (o.characters) break;
                if (!o.skip.empty() && n > 1) {
                    // every way of choosing the gaps between the n words from the allowed numbers of words left out
                    std::vector<std::size_t> choice(n - 1, 0);
                    for (std::size_t i = 0; i < items.size(); ++i) {
                        if (items[i].gap) continue;
                        std::fill(choice.begin(), choice.end(), 0);
                        for (bool more = true; more;) {
                            std::size_t at = i;
                            std::string gram = items[i].word;
                            bool whole = true;
                            for (int k = 0; k < n - 1 && whole; ++k) {
                                at += 1 + static_cast<std::size_t>(o.skip[choice[k]]);
                                whole = at < items.size() && !items[at].gap;
                                if (whole) gram += "_" + items[at].word;
                            }
                            if (whole) emit(gram, items[i].start, items[i].sentence);
                            more = false;
                            for (std::size_t k = choice.size(); k-- > 0;) {
                                if (++choice[k] < o.skip.size()) {
                                    more = true;
                                    break;
                                }
                                choice[k] = 0;
                            }
                        }
                    }
                    continue;
                }
                for (std::size_t i = 0; i + n <= items.size(); ++i) {
                    bool whole = true;
                    for (int k = 0; k < n; ++k) whole = whole && !items[i + k].gap;
                    if (!whole) {
                        // Unigrams keep the gaps, so that positions stay meaningful.
                        if (unigrams_only) {
                            out.type.push_back(kGap);
                            out.start.push_back(items[i].start);
                            out.sentence.push_back(items[i].sentence);
                        }
                        continue;
                    }
                    std::string gram = items[i].word;
                    for (int k = 1; k < n; ++k) gram += "_" + items[i + k].word;
                    out.type.push_back(out.vocabulary(gram));
                    out.start.push_back(items[i].start);
                    out.sentence.push_back(items[i].sentence);
                }
            }
            out.hash.push_back(tx::hash(text));
            if (keep_tokens) {
                out.length.push_back(out.type.size() - before);
                continue;
            }
            // Replace this document's tokens by (type, count) pairs.
            seen.resize(out.vocabulary.words.size(), 0);
            touched.clear();
            for (std::size_t i = before; i < out.type.size(); ++i)
                if (out.type[i] != kGap && !seen[out.type[i]]++) touched.push_back(out.type[i]);
            out.type.resize(before);
            out.start.clear();
            out.sentence.clear();
            for (std::uint32_t w : touched) {
                out.type.push_back(w);
                out.count.push_back(seen[w]);
                seen[w] = 0;
            }
            out.length.push_back(touched.size());
        }
    } catch (...) {
        out.failure = std::current_exception();
    }
}

}  // namespace

std::uint64_t hash(const std::string& s) {  // FNV-1a
    std::uint64_t h = 1469598103934665603ULL;
    for (unsigned char c : s) h = (h ^ c) * 1099511628211ULL;
    return h;
}

struct Builder::State {
    TokenOptions options;
    unsigned threads = 1;
    bool keep = true;
    std::uint64_t expected = 0, seen = 0;
    Vocabulary vocabulary;
    Docs docs;
    std::vector<std::uint64_t> first{0};
    std::vector<std::uint32_t> type, start, sentence, count;
};

Builder::Builder(TokenOptions options, unsigned threads, bool keep_tokens) : s_(new State) {
    s_->options = std::move(options);
    s_->threads = threads;
    s_->keep = keep_tokens;
}

Builder::~Builder() = default;

void Builder::expect(std::uint64_t total_bytes) { s_->expected = total_bytes; }

void Builder::add(const std::vector<std::string>& texts, std::vector<std::string>& ids) {
    State& s = *s_;
    const std::size_t n = texts.size();
    if (!n) return;
    const std::size_t parts = std::max<std::size_t>(1, std::min<std::size_t>(s.threads, n / 64 + 1));
    std::vector<Chunk> chunks(parts);
    std::vector<std::thread> workers;
    std::size_t started = 1;
    try {
        workers.reserve(parts);
        for (; started < parts; ++started)
            workers.emplace_back(run, std::cref(texts), n * started / parts, n * (started + 1) / parts,
                                 std::cref(s.options), s.keep, std::ref(chunks[started]));
    } catch (const std::system_error&) {  // no more threads to be had: the rest is done here
    }
    run(texts, 0, n / parts, s.options, s.keep, chunks[0]);
    for (std::size_t k = started; k < parts; ++k)
        run(texts, n * k / parts, n * (k + 1) / parts, s.options, s.keep, chunks[k]);
    for (auto& w : workers) w.join();  // no thread outlives the call

    // Reserve once from what the first batch suggests: growing a large array needs twice its size for a moment.
    std::uint64_t bytes = 0, items = 0;
    for (const auto& t : texts) bytes += t.size();
    for (const auto& c : chunks) items += c.type.size();
    if (!s.seen && bytes && s.expected > bytes) {
        const auto room = static_cast<std::size_t>(1.05 * s.expected / bytes * items);
        s.type.reserve(room);
        if (s.keep) {
            s.start.reserve(room);
            s.sentence.reserve(room);
        } else {
            s.count.reserve(room);
        }
    }
    s.seen += bytes;

    for (auto& c : chunks) {  // merging in document order gives the same numbering for any thread count
        if (c.failure) std::rethrow_exception(c.failure);
        std::vector<std::uint32_t> map;
        map.reserve(c.vocabulary.words.size());
        for (const auto& w : c.vocabulary.words) map.push_back(s.vocabulary(w));
        for (std::uint32_t id : c.type) s.type.push_back(id == kGap ? kGap : map[id]);
        s.start.insert(s.start.end(), c.start.begin(), c.start.end());
        s.sentence.insert(s.sentence.end(), c.sentence.begin(), c.sentence.end());
        s.count.insert(s.count.end(), c.count.begin(), c.count.end());
        for (std::uint64_t len : c.length) s.first.push_back(s.first.back() + len);
        s.docs.hashes.insert(s.docs.hashes.end(), c.hash.begin(), c.hash.end());
        c = Chunk();  // release as we go
    }
    s.docs.ids.insert(s.docs.ids.end(), std::make_move_iterator(ids.begin()), std::make_move_iterator(ids.end()));
    ids.clear();
}

Tokens Builder::tokens() {
    Tokens t;
    t.docs = std::move(s_->docs);
    t.types = s_->vocabulary.take();
    t.first = std::move(s_->first);
    t.type = std::move(s_->type);
    t.start = std::move(s_->start);
    t.sentence = std::move(s_->sentence);
    return t;
}

Dtm Builder::counts() {
    Dtm m;
    m.docs = std::move(s_->docs);
    m.terms = s_->vocabulary.take();
    m.first = std::move(s_->first);
    m.term = std::move(s_->type);
    m.count = std::move(s_->count);
    return m;
}

Tokens tokenize(const std::vector<std::string>& texts, Docs docs, const TokenOptions& options, unsigned threads) {
    Builder b(options, threads, true);
    b.add(texts, docs.ids);
    return b.tokens();
}

Dtm make_dtm(const Tokens& t, const std::vector<std::size_t>& rows, const Trim& limits) {
    const std::size_t v = t.types.size();
    Dtm m;
    m.options = t.options;
    m.first.push_back(0);
    std::vector<std::uint32_t> seen(v, 0), touched;
    std::vector<std::uint32_t> column(v, kGap), order;  // types in order of first appearance among these documents
    for (std::size_t d : rows) {
        m.docs.ids.push_back(t.docs.ids[d]);
        m.docs.hashes.push_back(t.docs.hashes[d]);
        touched.clear();
        for (std::uint64_t i = t.first[d]; i < t.first[d + 1]; ++i) {
            const std::uint32_t w = t.type[i];
            if (w == kGap) continue;
            if (!seen[w]++) touched.push_back(w);
        }
        for (std::uint32_t w : touched) {
            if (column[w] == kGap) {
                column[w] = static_cast<std::uint32_t>(order.size());
                order.push_back(w);
            }
            m.term.push_back(column[w]);
            m.count.push_back(seen[w]);
            seen[w] = 0;
        }
        m.first.push_back(m.term.size());
    }
    m.terms.reserve(order.size());
    for (std::uint32_t w : order) m.terms.push_back(t.types[w]);
    trim(m, limits);
    return m;
}

void trim(Dtm& m, const Trim& limits) {
    const std::size_t v = m.terms.size(), rows = m.docs.ids.size();
    std::vector<std::uint64_t> total(v, 0), df(v, 0);
    for (std::size_t i = 0; i < m.term.size(); ++i) {
        total[m.term[i]] += m.count[i];
        ++df[m.term[i]];
    }
    const double documents = static_cast<double>(rows);
    std::vector<std::uint32_t> kept;
    for (std::uint32_t w = 0; w < v; ++w)
        if (total[w] >= limits.min_term && df[w] >= limits.min_doc &&
            df[w] <= limits.max_doc_share * documents + 1e-9)
            kept.push_back(w);
    if (limits.max_terms && kept.size() > limits.max_terms) {  // the most frequent, ties by first appearance
        std::vector<std::uint32_t> ranked = kept;
        std::stable_sort(ranked.begin(), ranked.end(),
                         [&](std::uint32_t a, std::uint32_t b) { return total[a] > total[b]; });
        ranked.resize(static_cast<std::size_t>(limits.max_terms));
        std::sort(ranked.begin(), ranked.end());
        kept.swap(ranked);
    }
    if (kept.size() == v) return;

    std::vector<std::uint32_t> column(v, kGap);
    for (std::size_t k = 0; k < kept.size(); ++k) {
        column[kept[k]] = static_cast<std::uint32_t>(k);
        if (kept[k] != k) m.terms[k] = std::move(m.terms[kept[k]]);
    }
    m.terms.resize(kept.size());
    std::uint64_t out = 0, from = 0;
    for (std::size_t d = 0; d < rows; ++d) {
        const std::uint64_t to = m.first[d + 1];
        for (std::uint64_t i = from; i < to; ++i) {
            if (column[m.term[i]] == kGap) continue;
            m.term[out] = column[m.term[i]];
            m.count[out] = m.count[i];
            ++out;
        }
        from = to;
        m.first[d + 1] = out;
    }
    m.term.resize(out);
    m.count.resize(out);
}

void hash_terms(Dtm& m, std::uint32_t buckets) {
    std::vector<std::uint32_t> bucket(m.terms.size()), column(buckets, kGap);
    for (std::size_t w = 0; w < m.terms.size(); ++w) {
        bucket[w] = static_cast<std::uint32_t>(hash(m.terms[w]) % buckets);
        column[bucket[w]] = 0;
    }
    std::vector<std::string> names;
    for (std::uint32_t b = 0; b < buckets; ++b)
        if (column[b] != kGap) {
            column[b] = static_cast<std::uint32_t>(names.size());
            names.push_back("h" + std::to_string(b + 1));
        }
    std::vector<std::uint32_t> term, count;
    std::vector<std::pair<std::uint32_t, std::uint32_t>> cells;
    std::uint64_t from = 0;
    for (std::size_t d = 0; d < m.docs.ids.size(); ++d) {
        cells.clear();
        for (std::uint64_t i = from; i < m.first[d + 1]; ++i) cells.push_back({column[bucket[m.term[i]]], m.count[i]});
        std::sort(cells.begin(), cells.end());
        const std::size_t start = term.size();
        for (const auto& c : cells) {
            if (term.size() > start && term.back() == c.first) count.back() += c.second;
            else term.push_back(c.first), count.push_back(c.second);
        }
        from = m.first[d + 1];
        m.first[d + 1] = term.size();
    }
    m.terms = std::move(names);
    m.term = std::move(term);
    m.count = std::move(count);
}

}  // namespace tx
