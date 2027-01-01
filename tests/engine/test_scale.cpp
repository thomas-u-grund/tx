// Scaling, word mover's distance, collocations, hashing and the file conversions, including damaged files.
#include <cmath>
#include <cstdio>
#include <fstream>
#include <iterator>
#include <string>
#include <vector>

#include "tx/analysis.hpp"
#include "tx/convert.hpp"
#include "tx/corpus.hpp"
#include "tx/measure.hpp"
#include "tx/scale.hpp"

static int failed = 0;
static void expect(bool ok, const char* what) {
    if (!ok) {
        std::printf("FAIL: %s\n", what);
        ++failed;
    }
}
static bool close(double a, double b, double tolerance = 1e-6) { return std::fabs(a - b) <= tolerance; }

static void write_file(const std::string& path, const std::string& content) {
    std::ofstream(path, std::ios::binary) << content;
}
static std::string read_file(const std::string& path) {
    std::ifstream in(path, std::ios::binary);
    return std::string((std::istreambuf_iterator<char>(in)), std::istreambuf_iterator<char>());
}
template <class F>
static bool throws(F f) {
    try {
        f();
    } catch (const std::exception&) {
        return true;
    }
    return false;
}

int main() {
    // counts of the words a b c d in five documents
    const int counts[5][4] = {{3, 1, 1, 0}, {0, 1, 2, 2}, {1, 1, 1, 3}, {2, 0, 1, 0}, {0, 1, 0, 3}};
    tx::scale::Corpus c;
    c.terms = 4;
    for (const auto& doc : counts) {
        for (std::uint32_t w = 0; w < 4; ++w)
            if (doc[w]) c.term.push_back(w), c.count.push_back(doc[w]);
        c.first.push_back(c.term.size());
    }
    const auto a = tx::scale::affinity(c, {0, 1, -1, -1, -1});
    expect(close(a.theta[0], 1.0 / 6) && close(a.theta[2], 0.7331967) && close(a.se[2], 0.2455871), "class affinity");
    expect(close(a.first[0], 0.5) && close(a.second[0], 1.0 / 14), "class affinity word shares");

    const double none = std::nan("");
    const auto s = tx::scale::wordscores(c, {-1, 1, none, none, none}, 0);
    expect(close(s.word[0], -1) && close(s.word[3], 1) && s.references == 2, "wordscores");

    const auto w = tx::scale::wordfish(c, 0, 4, 500, 1e-10, 2, [] { return false; });
    double mean = 0, squares = 0;
    for (double t : w.theta) mean += t / 5, squares += t * t / 4;
    expect(w.converged && w.theta[0] < w.theta[4] && close(mean, 0) && close(squares, 1), "wordfish");

    // words on a line at 0, 1 and 3
    expect(close(tx::word_movers({1, 3, 0, 2}, {1, 1}, {1, 1}, false), 1.5), "word mover's distance");
    expect(close(tx::word_movers({0, 3}, {1}, {1, 1}, false), 1.5), "one word against two");
    expect(close(tx::word_movers({0, 3}, {1}, {1, 1}, true), 1.5), "relaxed distance");

    tx::TokenOptions o;
    tx::Builder builder(o, 2, true);
    std::vector<std::string> ids = {"1", "2"};
    builder.add({"new york is big. new york is old.", "we like new york."}, ids);
    const tx::Tokens t = builder.tokens();
    const auto found = tx::collocations(t, 3);
    expect(found.rows >= 1 && found.columns[0].text[0] == "new york" && found.columns[1].number[0] == 3, "collocations");
    expect(tx::collocations(t, 100).rows == 0, "no collocations");
    {
        // a b a b a c d b d b has 9 pairs; "a b": 2 pairs, 1 more begins with a, 2 more end with b, 4 have neither
        tx::Builder pairs(o, 1, true);
        std::vector<std::string> one = {"1"};
        pairs.add({"a b a b a c d b d b"}, one);
        const tx::Table found2 = tx::collocations(pairs.tokens(), 2);
        std::size_t r = 0;
        while (r < found2.rows && found2.columns[0].text[r] != "a b") ++r;
        expect(r < found2.rows && found2.columns.size() == 9, "phi and delta P columns");
        if (r < found2.rows) {
            expect(close(found2.columns[6].number[r], 6 / std::sqrt(360.0)), "phi");
            expect(close(found2.columns[7].number[r], 2.0 / 3 - 2.0 / 6), "delta P forward");
            expect(close(found2.columns[8].number[r], 2.0 / 4 - 1.0 / 5), "delta P backward");
        }
    }

    tx::Dtm m = tx::make_dtm(t, {0, 1}, {});
    const double total = [&] { double n = 0; for (auto x : m.count) n += x; return n; }();
    tx::hash_terms(m, 3);
    double after = 0;
    for (auto x : m.count) after += x;
    expect(m.terms.size() <= 3 && after == total && m.first.back() == m.term.size(), "feature hashing keeps the counts");

    write_file("tx_a.jsonl", "{\"a\":\"x\\ny\",\"b\":2}\n{\"c\":true}\n");
    expect(tx::json_to_csv("tx_a.jsonl", "tx_a.csv") == 2, "json lines");
    expect(read_file("tx_a.csv") == "\"a\",\"b\",\"c\"\n\"x\ny\",2,\n,,1\n", "json to csv");
    for (const char* bad : {"", "[1,2]", "{", "nonsense"}) {
        write_file("tx_bad.json", bad);
        expect(throws([] { tx::json_to_csv("tx_bad.json", "tx_a.csv"); }), "damaged json is refused");
    }
    write_file("tx_a.xml", "<r><d n=\"1\"><t>a &amp; b</t></d><d><t>&#233;</t></d></r>");
    expect(tx::xml_to_csv("tx_a.xml", "tx_a.csv", "") == 2, "xml");
    expect(read_file("tx_a.csv") == "\"@n\",\"t\"\n\"1\",\"a & b\"\n,\"\xC3\xA9\"\n", "xml to csv");
    for (const char* bad : {"", "<r>", "<r></s>", "<!-- ", "<r a=\"1></r>", "text"}) {
        write_file("tx_bad.xml", bad);
        expect(throws([] { tx::xml_to_csv("tx_bad.xml", "tx_a.csv", ""); }), "damaged xml is refused");
    }
    write_file("tx_deep.xml", std::string(3000, 'x').insert(0, [] { std::string s; for (int i = 0; i < 100000; ++i) s += "<a>"; return s; }()));
    expect(throws([] { tx::xml_to_csv("tx_deep.xml", "tx_a.csv", ""); }), "deeply nested xml is refused");
    write_file("tx_w.xml", "<w:p><w:r><w:t>one</w:t><w:tab/><w:t>two &lt;3</w:t></w:r></w:p><w:p/><w:t>&#x41;& &bad</w:t><w:t");
    tx::docx_to_text("tx_w.xml", "tx_w.txt");
    expect(read_file("tx_w.txt") == "one\ttwo <3\n\nA& &bad", "word text");
    for (const char* file : {"tx_a.jsonl", "tx_a.csv", "tx_bad.json", "tx_a.xml", "tx_bad.xml", "tx_deep.xml", "tx_w.xml", "tx_w.txt"})
        std::remove(file);

    if (!failed) std::printf("all scale tests passed\n");
    return failed ? 1 : 0;
}
