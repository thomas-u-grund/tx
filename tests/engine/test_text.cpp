// Tokeniser, word matrix and object files.
#include <cstdio>
#include <fstream>
#include <iterator>
#include <string>
#include <vector>

#include "tx/analysis.hpp"
#include "tx/cmudict.hpp"
#include "tx/corpus.hpp"
#include "tx/store.hpp"

static int failed = 0;

static std::string joined(const std::string& text, bool hyphens = true) {
    std::vector<tx::Piece> p;
    tx::split(text, hyphens, p);
    std::string out;
    for (const auto& x : p) {
        if (x.starts_sentence && !out.empty()) out += "// ";
        out += text.substr(x.start, x.length) + " ";
    }
    if (!out.empty()) out.pop_back();
    return out;
}

static void same(const std::string& got, const std::string& want) {
    if (got != want) {
        std::printf("FAIL: got [%s], wanted [%s]\n", got.c_str(), want.c_str());
        ++failed;
    }
}

#include "tx/lemma.hpp"

int main(int argc, char** argv) {
    for (const auto& pair : {std::pair<const char*, const char*>{"mice", "mouse"}, {"went", "go"}, {"running", "run"},
                             {"countries", "country"}, {"was", "be"}, {"his", "his"}, {"zzyzzq", "zzyzzq"}})
        if (tx::lemma(pair.first) != pair.second) {
            std::printf("FAIL: lemma of %s is %s\n", pair.first, tx::lemma(pair.first).c_str());
            ++failed;
        }
    // Every dictionary word gets the dictionary's count; if not, run tools/make_syllables again.
    const auto dictionary = tx::read_cmudict(std::string(argc > 1 ? argv[1] : ".") + "/third_party/cmudict/cmudict.dict");
    std::size_t wrong = 0;
    for (const auto& w : dictionary)
        if (w.first.find('-') == std::string::npos) wrong += tx::syllables(w.first) != w.second;
    if (dictionary.size() < 100000 || wrong) {
        std::printf("FAIL: syllables, %zu of %zu words\n", wrong, dictionary.size());
        ++failed;
    }
    if (tx::syllables("Our") == 0 || tx::syllables("well-known") != tx::syllables("well") + tx::syllables("known") ||
        tx::syllables("zzyzzq") < 1) {
        std::puts("FAIL: syllables, other words");
        ++failed;
    }
    same(joined("We can't stop, won't stop."), "We can't stop , won't stop .");
    same(joined("It cost $1,234.50 in the 1990's."), "It cost $ 1,234.50 in the 1990's .");
    same(joined("A well-known e-mail"), "A well-known e-mail");
    same(joined("A well-known fact", false), "A well - known fact");
    same(joined("See https://x.org/a?b=1. Then www.y.com, or a.b+c@d.co.uk!"),
         "See https://x.org/a?b=1 . // Then www.y.com , or a.b+c@d.co.uk !");
    same(joined("#Vote @jane_doe - now"), "#Vote @jane_doe - now");
    same(joined("Dr. J. Smith of the U.S. Senate spoke. He left."),
         "Dr . J . Smith of the U.S . Senate spoke . // He left .");
    same(joined("one\n\ntwo"), "one // two");
    same(joined("caf\xC3\xA9 \xE2\x80\x9Cquoted\xE2\x80\x9D"), "caf\xC3\xA9 \xE2\x80\x9C quoted \xE2\x80\x9D");
    same(joined("  \t "), "");
    // "no." is number only before a digit
    same(joined("He said no. Then he left."), "He said no . // Then he left .");
    same(joined("See no. 5 of them."), "See no . 5 of them .");
    // a variation selector or zero-width joiner after a symbol makes no word of its own
    same(joined("I \xE2\x9D\xA4\xEF\xB8\x8F it"), "I \xE2\x9D\xA4 it");
    same(joined("\xF0\x9F\x91\xA8\xE2\x80\x8D\xF0\x9F\x91\xA9 ok"), "\xF0\x9F\x91\xA8 \xF0\x9F\x91\xA9 ok");
    same(joined("\xE2\x9C\x94\xEF\xB8\x8Fgood cafe\xCC\x81"), "\xE2\x9C\x94 good cafe\xCC\x81");
    same(tx::lowercase("\xC3\x89T\xC3\x89 Now"), "\xC3\xA9t\xC3\xA9 now");

    std::vector<std::string> texts;
    for (int i = 0; i < 1000; ++i)
        texts.push_back("The runners were running to town " + std::to_string(i % 7) + ". They ran again!");
    tx::Docs docs;
    for (int i = 0; i < 1000; ++i) docs.ids.push_back("d" + std::to_string(i));
    tx::TokenOptions o;
    o.stem = true;
    o.ngrams = {1, 2};
    for (const auto& w : tx::english_stopwords()) o.stopwords.insert(w);
    const tx::Tokens one = tx::tokenize(texts, docs, o, 1), many = tx::tokenize(texts, docs, o, 8);
    if (one.types != many.types || one.type != many.type || one.first != many.first || one.start != many.start) {
        std::puts("FAIL: the result depends on the number of threads");
        ++failed;
    }
    std::string types;
    for (std::size_t i = 0; i < 6 && i < one.types.size(); ++i) types += one.types[i] + " ";
    same(types, "runner run town 0 ran town_0 ");  // no bigram across a removed stop word

    const std::vector<std::size_t> rows = {0, 1, 2};
    tx::Trim trim;
    const tx::Dtm all = tx::make_dtm(one, rows, trim);
    trim.min_doc = 3;
    const tx::Dtm common = tx::make_dtm(one, rows, trim);
    trim.max_terms = 2;
    const tx::Dtm top = tx::make_dtm(one, rows, trim);
    if (all.terms.size() <= common.terms.size() || top.terms.size() != 2 || top.first.size() != 4) {
        std::puts("FAIL: trimming");
        ++failed;
    }

    // Object files: round trip, then every truncation and many single-byte changes must not crash.
    const std::string path = std::string(argv[0]) + ".object";
    tx::save(all, path);
    tx::Dtm back;
    tx::load(back, path);
    if (back.terms != all.terms || back.count != all.count || back.docs.ids != all.docs.ids) {
        std::puts("FAIL: round trip");
        ++failed;
    }
    std::ifstream in(path, std::ios::binary);
    const std::string good((std::istreambuf_iterator<char>(in)), std::istreambuf_iterator<char>());
    auto attempt = [&](const std::string& bytes) {
        std::ofstream(path, std::ios::binary) << bytes;
        try {
            tx::Dtm m;
            tx::load(m, path);
            return true;
        } catch (const std::exception&) {
            return false;
        }
    };
    for (std::size_t n = 0; n < good.size(); ++n)
        if (attempt(good.substr(0, n))) {
            std::puts("FAIL: a truncated file loaded");
            ++failed;
            break;
        }
    for (std::size_t n = 0; n < good.size(); ++n) {
        std::string bad = good;
        bad[n] = static_cast<char>(bad[n] ^ 0xFF);
        attempt(bad);
    }
    // The container: round trip, and no truncated or altered file may crash or escape its folder.
    tx::save(all, path);
    const std::string box = path + ".txb", target = path + ".out";
    tx::pack({{"dtm", "m", path}}, box);
    const auto entries = tx::list(box);
    tx::unpack(box, {target});
    tx::Dtm unpacked;
    tx::load(unpacked, target);
    if (entries.size() != 1 || entries[0].name != "m" || unpacked.count != all.count) {
        std::puts("FAIL: container round trip");
        ++failed;
    }
    std::ifstream boxed(box, std::ios::binary);
    const std::string whole((std::istreambuf_iterator<char>(boxed)), std::istreambuf_iterator<char>());
    for (std::size_t n = 0; n < whole.size(); ++n)
        for (const std::string& bad : {whole.substr(0, n),
                                       whole.substr(0, n) + static_cast<char>(whole[n] ^ 0xFF) + whole.substr(n + 1)}) {
            std::ofstream(box, std::ios::binary) << bad;
            try {
                for (const auto& e : tx::list(box))
                    if (e.name.find_first_of("/\\.") != std::string::npos) {
                        std::puts("FAIL: a path got through as a name");
                        ++failed;
                    }
                tx::unpack(box, {target});
            } catch (const std::exception&) {
            }
        }
    std::remove(box.c_str());
    std::remove(target.c_str());
    std::remove(path.c_str());

    if (!failed) std::puts("PASS text");
    return failed ? 1 : 0;
}
