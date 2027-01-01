#include "tx/reuse.hpp"

#include <algorithm>
#include <atomic>
#include <system_error>
#include <thread>
#include <unordered_map>

namespace tx {

namespace {

// Passages within words [a0, a1) of one document and [b0, b1) of another; used words are left out.
void align(const std::vector<std::uint32_t>& a, const std::vector<std::uint32_t>& b, std::size_t a0, std::size_t a1,
           std::size_t b0, std::size_t b1, const ReuseOptions& o, std::vector<char>& used_a, std::vector<char>& used_b,
           std::vector<Passage>& found) {
    const std::size_t m = a1 - a0, n = b1 - b0;
    std::vector<float> last(n + 1), now(n + 1);
    std::vector<std::uint8_t> from((m + 1) * (n + 1));  // 0 start, 1 both, 2 a alone, 3 b alone
    for (std::size_t round = 0; round < o.passages; ++round) {
        std::fill(last.begin(), last.end(), 0.0f);
        std::fill(from.begin(), from.end(), std::uint8_t{0});
        float best = 0;
        std::size_t bi = 0, bj = 0;
        for (std::size_t i = 1; i <= m; ++i) {
            now[0] = 0;
            const bool gone = used_a[a0 + i - 1];
            for (std::size_t j = 1; j <= n; ++j) {
                float v = 0;
                std::uint8_t way = 0;
                if (!gone && !used_b[b0 + j - 1]) {
                    const float both = last[j - 1] + static_cast<float>(a[a0 + i - 1] == b[b0 + j - 1] ? o.match : o.mismatch);
                    const float up = last[j] + static_cast<float>(o.gap), left = now[j - 1] + static_cast<float>(o.gap);
                    if (both > v) v = both, way = 1;
                    if (up > v) v = up, way = 2;
                    if (left > v) v = left, way = 3;
                }
                now[j] = v;
                from[i * (n + 1) + j] = way;
                if (v > best) best = v, bi = i, bj = j;
            }
            last.swap(now);
        }
        if (!(best > 0)) return;
        std::size_t i = bi, j = bj;
        std::uint32_t matched = 0;
        while (i && j && from[i * (n + 1) + j]) {
            const std::uint8_t way = from[i * (n + 1) + j];
            if (way == 1) {
                matched += a[a0 + i - 1] == b[b0 + j - 1];
                --i, --j;
            } else if (way == 2)
                --i;
            else
                --j;
        }
        for (std::size_t k = i; k < bi; ++k) used_a[a0 + k] = 1;
        for (std::size_t k = j; k < bj; ++k) used_b[b0 + k] = 1;
        if (matched < o.minimum) return;
        found.push_back({0, 0, best, matched, a0 + i, a0 + bi - 1, b0 + j, b0 + bj - 1});
    }
}

// The words of each document without gaps (where: at which token each was), and every run of ngram words.
struct Gram {
    std::uint64_t hash;
    std::uint32_t document, position;
};
// An entry of a run that is kept: a document and a position in it, and where the entries of its run end.
struct Entry {
    std::uint32_t document, position;
    std::uint64_t end;
};
struct Seed {
    std::uint32_t other, position, other_position;
};

struct Words {
    std::vector<std::vector<std::uint32_t>> word;
    std::vector<std::vector<std::uint64_t>> where;
};

Words words_of(const Tokens& t, const std::vector<char>& use) {
    Words w;
    const std::size_t documents = t.docs.ids.size();
    w.word.resize(documents);
    w.where.resize(documents);
    for (std::size_t d = 0; d < documents; ++d) {
        if (!use[d]) continue;
        for (std::uint64_t i = t.first[d]; i < t.first[d + 1]; ++i)
            if (t.type[i] != kGap) w.word[d].push_back(t.type[i]), w.where[d].push_back(i);
    }
    return w;
}

// All runs of ngram words, sorted so that equal runs stand together, in the order of documents and positions.
bool grams_of(const Words& w, std::size_t ngram, const std::function<bool()>& cancel, std::vector<Gram>& grams) {
    std::size_t total = 0;
    for (const auto& d : w.word)
        if (d.size() >= ngram) total += d.size() - ngram + 1;
    grams.reserve(total);
    for (std::size_t d = 0; d < w.word.size(); ++d) {
        if (cancel()) return false;
        for (std::size_t i = 0; i + ngram <= w.word[d].size(); ++i) {
            std::uint64_t h = 1469598103934665603ULL;
            for (std::size_t k = 0; k < ngram; ++k) h = (h ^ w.word[d][i + k]) * 1099511628211ULL;
            grams.push_back({h, static_cast<std::uint32_t>(d), static_cast<std::uint32_t>(i)});
        }
    }
    std::sort(grams.begin(), grams.end(), [](const Gram& a, const Gram& b) {
        if (a.hash != b.hash) return a.hash < b.hash;
        return a.document != b.document ? a.document < b.document : a.position < b.position;
    });
    return true;
}

// The passages of documents d and e, which share the runs that begin at seeds[from, to).
bool compare(const Words& w, const ReuseOptions& o, std::uint32_t d, std::uint32_t e, const std::vector<Seed>& seeds,
             std::size_t from, std::size_t to, const std::atomic<bool>& stop, std::vector<Passage>& out) {
    const std::vector<std::uint32_t>&a = w.word[d], &b = w.word[e];
    std::vector<char> used_a(a.size(), 0), used_b(b.size(), 0);
    std::vector<Passage> found;
    if (a.size() * b.size() <= 4000000)
        align(a, b, 0, a.size(), 0, b.size(), o, used_a, used_b, found);
    else {
        // long documents: only around the shared runs, joined where they lie close together
        struct Box { std::size_t a0, a1, b0, b1; };
        std::vector<Box> boxes;
        const std::size_t margin = 100;
        for (std::size_t k = from; k < to; ++k) {
            const std::size_t i = seeds[k].position, j = seeds[k].other_position;
            Box x{i > margin ? i - margin : 0, std::min(a.size(), i + o.ngram + margin),
                  j > margin ? j - margin : 0, std::min(b.size(), j + o.ngram + margin)};
            bool joined = false;
            for (Box& y : boxes) {
                if (x.a0 > y.a1 || y.a0 > x.a1 || x.b0 > y.b1 || y.b0 > x.b1) continue;
                const Box z{std::min(x.a0, y.a0), std::max(x.a1, y.a1), std::min(x.b0, y.b0), std::max(x.b1, y.b1)};
                if ((z.a1 - z.a0) * (z.b1 - z.b0) > 16000000) continue;
                y = z;
                joined = true;
                break;
            }
            if (!joined) boxes.push_back(x);
        }
        for (const Box& x : boxes) {
            if (stop) return false;
            align(a, b, x.a0, x.a1, x.b0, x.b1, o, used_a, used_b, found);
        }
    }
    std::stable_sort(found.begin(), found.end(), [](const Passage& x, const Passage& y) { return x.score > y.score; });
    if (found.size() > o.passages) found.resize(o.passages);
    for (Passage& p : found) {
        p.first = d, p.second = e;
        p.from1 = w.where[d][p.from1], p.to1 = w.where[d][p.to1];
        p.from2 = w.where[e][p.from2], p.to2 = w.where[e][p.to2];
        out.push_back(p);
    }
    return true;
}

}  // namespace

bool reuse(const Tokens& t, const std::vector<char>& use, const ReuseOptions& o, const std::function<bool()>& cancel,
           std::vector<Passage>& out, const std::function<void(double, std::size_t)>& progress) {
    const std::size_t documents = t.docs.ids.size();
    const Words w = words_of(t, use);
    // the runs found in at least 2 and at most common documents; all else is dropped here
    std::vector<Entry> entries;
    std::vector<std::uint64_t> first(documents + 1, 0), mine, work(documents, 0);
    {
        std::vector<Gram> grams;
        if (!grams_of(w, o.ngram, cancel, grams)) return false;
        for (std::size_t from = 0, to = 0; from < grams.size(); from = to) {
            std::size_t in = 0;
            for (to = from; to < grams.size() && grams[to].hash == grams[from].hash; ++to)
                in += to == from || grams[to].document != grams[to - 1].document;
            if (in < 2 || in > o.common) continue;
            const std::uint64_t end = entries.size() + (to - from);
            for (std::size_t k = from; k < to; ++k) entries.push_back({grams[k].document, grams[k].position, end});
        }
    }
    // the entries of each document
    for (const Entry& e : entries) ++first[e.document + 1];
    for (std::size_t d = 0; d < documents; ++d) first[d + 1] += first[d];
    mine.resize(entries.size());
    {
        std::vector<std::uint64_t> at(first.begin(), first.end() - 1);
        for (std::size_t k = 0; k < entries.size(); ++k) mine[at[entries[k].document]++] = k;
    }
    std::uint64_t total = 0, done = 0;
    for (std::size_t k = 0; k < entries.size(); ++k) work[entries[k].document] += entries[k].end - k - 1;
    for (std::uint64_t x : work) total += x;

    // Pair by pair: all pairs whose first document is d are built, aligned and dropped before the next one, so
    // that only the pairs at hand are in memory. Several first documents are worked on at once; the results are
    // taken in the order of the documents, so they do not depend on the number of threads.
    std::atomic<bool> stop{false};
    std::vector<std::vector<Passage>> results;
    auto one = [&](std::size_t d, std::vector<Seed>& seeds, std::vector<Passage>& found) {
        seeds.clear();
        for (std::uint64_t m = first[d]; m < first[d + 1]; ++m) {
            const std::uint64_t k = mine[m];
            for (std::uint64_t j = k + 1; j < entries[k].end; ++j)
                if (entries[j].document != d) seeds.push_back({entries[j].document, entries[k].position, entries[j].position});
        }
        std::sort(seeds.begin(), seeds.end(), [](const Seed& a, const Seed& b) {
            if (a.other != b.other) return a.other < b.other;
            return a.position != b.position ? a.position < b.position : a.other_position < b.other_position;
        });
        for (std::size_t from = 0, to = 0; from < seeds.size() && !stop; from = to) {
            for (to = from; to < seeds.size() && seeds[to].other == seeds[from].other; ++to) {}
            compare(w, o, static_cast<std::uint32_t>(d), seeds[from].other, seeds, from, to, stop, found);
        }
    };
    const std::size_t threads = std::max<std::size_t>(1, std::min<std::size_t>(o.threads, 64));
    for (std::size_t begin = 0; begin < documents;) {
        if (cancel()) return false;
        std::size_t end = begin;
        std::uint64_t block = 0;
        while (end < documents && end - begin < 8192 && block < 100000 * threads) block += work[end++];
        results.assign(end - begin, {});
        std::atomic<std::size_t> next{begin};
        std::atomic<bool> failed{false};
        auto worker = [&]() {
            try {
                std::vector<Seed> seeds;
                for (std::size_t d = next++; d < end && !stop; d = next++)
                    if (work[d]) one(d, seeds, results[d - begin]);
            } catch (...) {
                failed = true;
                stop = true;
            }
        };
        std::vector<std::thread> workers;
        if (threads > 1 && block > 2000) {
            try {
                for (std::size_t i = 1; i < std::min(threads, end - begin); ++i) workers.emplace_back(worker);
            } catch (const std::system_error&) {
            }
        }
        worker();
        for (auto& x : workers) x.join();
        if (failed) throw std::bad_alloc();
        for (auto& found : results) out.insert(out.end(), found.begin(), found.end());
        done += block;
        begin = end;
        if (progress && total) progress(static_cast<double>(done) / total, out.size());
    }
    return true;
}

bool frequent_passages(const Tokens& t, const std::vector<char>& use, const ReuseOptions& o, std::size_t documents_at_least,
                       const std::function<bool()>& cancel, std::vector<Occurrence>& out) {
    const std::uint32_t none = 0xFFFFFFFF;
    const Words w = words_of(t, use);
    const std::size_t documents = t.docs.ids.size();
    // the runs found in at least that many documents, and which one begins where
    std::vector<std::vector<std::uint32_t>> node(documents);
    std::vector<std::uint64_t> occurs;
    {
        std::vector<Gram> grams;
        if (!grams_of(w, o.ngram, cancel, grams)) return false;
        for (std::size_t d = 0; d < documents; ++d)
            node[d].assign(w.word[d].size() >= o.ngram ? w.word[d].size() - o.ngram + 1 : 0, none);
        for (std::size_t from = 0, to = 0; from < grams.size(); from = to) {
            std::size_t in = 0;
            for (to = from; to < grams.size() && grams[to].hash == grams[from].hash; ++to)
                in += to == from || grams[to].document != grams[to - 1].document;
            if (in < documents_at_least) continue;
            for (std::size_t k = from; k < to; ++k)
                node[grams[k].document][grams[k].position] = static_cast<std::uint32_t>(occurs.size());
            occurs.push_back(to - from);
        }
    }
    // A run is continued by another when more than half of the times the first occurs the second follows it, and
    // more than half of the times the second occurs the first is before it. The chains so made are the passages.
    std::vector<std::uint32_t> next(occurs.size(), none), chain(occurs.size(), none);
    std::vector<char> continued(occurs.size(), 0);
    {
        std::vector<std::uint64_t> links;
        for (const auto& d : node)
            for (std::size_t i = 0; i + 1 < d.size(); ++i)
                if (d[i] != none && d[i + 1] != none) links.push_back((static_cast<std::uint64_t>(d[i]) << 32) | d[i + 1]);
        std::sort(links.begin(), links.end());
        for (std::size_t from = 0, to = 0; from < links.size(); from = to) {
            for (to = from; to < links.size() && links[to] == links[from]; ++to) {}
            const std::uint32_t u = static_cast<std::uint32_t>(links[from] >> 32), v = static_cast<std::uint32_t>(links[from]);
            const std::uint64_t n = to - from;
            if (u != v && 2 * n > occurs[u] && 2 * n > occurs[v]) next[u] = v, continued[v] = 1;
        }
    }
    std::uint32_t chains = 0;
    for (int cycles = 0; cycles < 2; ++cycles)
        for (std::uint32_t u = 0; u < occurs.size(); ++u) {
            if (chain[u] != none || (!cycles && continued[u])) continue;
            for (std::uint32_t v = u; v != none && chain[v] == none; v = next[v]) chain[v] = chains;
            ++chains;
        }
    // per document and passage, the longest stretch of words covered by the runs of the passage
    struct Hit { std::uint32_t chain, document, from, to; };
    std::vector<Hit> hits, here;
    for (std::size_t d = 0; d < documents; ++d) {
        if (cancel()) return false;
        here.clear();
        for (std::size_t i = 0; i < node[d].size(); ++i) {
            if (node[d][i] == none) continue;
            const std::uint32_t c = chain[node[d][i]];
            here.push_back({c, static_cast<std::uint32_t>(d), static_cast<std::uint32_t>(i),
                            static_cast<std::uint32_t>(i + o.ngram - 1)});
        }
        std::stable_sort(here.begin(), here.end(), [](const Hit& a, const Hit& b) { return a.chain < b.chain; });
        for (std::size_t from = 0, to = 0; from < here.size(); from = to) {
            Hit best = here[from], run = here[from];
            for (to = from + 1; to < here.size() && here[to].chain == here[from].chain; ++to) {
                if (here[to].from <= run.to + 1) run.to = here[to].to;
                else run = here[to];
                if (run.to - run.from > best.to - best.from) best = run;
            }
            if (run.to - run.from > best.to - best.from) best = run;
            if (best.to - best.from + 1 >= o.minimum) hits.push_back(best);
        }
    }
    // the passages in enough documents, those in most documents first
    std::vector<std::uint32_t> in(chains, 0), longest(chains, 0), number(chains, 0), order;
    for (const Hit& h : hits) ++in[h.chain], longest[h.chain] = std::max(longest[h.chain], h.to - h.from + 1);
    for (std::uint32_t c = 0; c < chains; ++c)
        if (in[c] >= documents_at_least) order.push_back(c);
    std::stable_sort(order.begin(), order.end(), [&](std::uint32_t a, std::uint32_t b) {
        return in[a] != in[b] ? in[a] > in[b] : longest[a] > longest[b];
    });
    for (std::size_t i = 0; i < order.size(); ++i) number[order[i]] = static_cast<std::uint32_t>(i + 1);
    for (const Hit& h : hits)
        if (number[h.chain])
            out.push_back({number[h.chain], in[h.chain], h.document, w.where[h.document][h.from], w.where[h.document][h.to]});
    std::stable_sort(out.begin(), out.end(), [](const Occurrence& a, const Occurrence& b) { return a.passage < b.passage; });
    return true;
}

}  // namespace tx
