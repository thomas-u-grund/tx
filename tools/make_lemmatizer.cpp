// Learns the lemmatiser of a language from a Universal Dependencies treebank and measures it on the test part.
// Usage: make_lemmatizer train.conllu test.conllu out.txlemma [tagger.txtagger]
#include <cstdio>
#include <fstream>
#include <memory>
#include <sstream>
#include <string>
#include <vector>

#include "tx/tagger.hpp"
#include "tx/text.hpp"
#include "tx/udlemma.hpp"

namespace {

// Sentences of words; a range such as "zum" (zu + dem) is given to the lemma of its first part as well.
std::vector<std::vector<tx::udlemma::Word>> read(const std::string& path, std::vector<tx::udlemma::Word>& ranges) {
    std::ifstream in(path, std::ios::binary);
    if (!in) throw std::runtime_error("cannot read " + path);
    std::vector<std::vector<tx::udlemma::Word>> out(1);
    std::string line, range;
    while (std::getline(in, line)) {
        if (!line.empty() && line.back() == '\r') line.pop_back();
        if (line.empty()) {
            if (!out.back().empty()) out.emplace_back();
            continue;
        }
        if (line[0] == '#') continue;
        std::vector<std::string> f;
        std::istringstream fields(line);
        for (std::string x; std::getline(fields, x, '\t');) f.push_back(x);
        if (f.size() < 4 || f[0].find('.') != std::string::npos) continue;
        if (f[0].find('-') != std::string::npos) {
            range = tx::lowercase(f[1]);
            continue;
        }
        const tx::udlemma::Word w{tx::lowercase(f[1]), f[3], tx::lowercase(f[2])};
        if (!range.empty()) ranges.push_back({range, w.upos, w.lemma}), range.clear();
        if (w.lemma == "_" && w.form != "_") continue;
        out.back().push_back(w);
    }
    if (out.back().empty()) out.pop_back();
    if (out.empty()) throw std::runtime_error("no sentences");
    return out;
}

}  // namespace

int main(int argc, char** argv) {
    if (argc != 4 && argc != 5) {
        std::fprintf(stderr, "usage: make_lemmatizer train.conllu test.conllu out.txlemma [tagger.txtagger]\n");
        return 2;
    }
    try {
        std::vector<tx::udlemma::Word> words, ranges, unused;
        for (const auto& s : read(argv[1], ranges)) words.insert(words.end(), s.begin(), s.end());
        words.insert(words.end(), ranges.begin(), ranges.end());
        tx::udlemma::save(tx::udlemma::train(words), argv[3]);
        const auto m = tx::udlemma::load(argv[3]);
        std::unique_ptr<tx::tagger::Tagger> t;
        if (argc == 5) t = std::make_unique<tx::tagger::Tagger>(tx::tagger::load(argv[4]));
        std::size_t all = 0, same = 0, plain = 0, gold = 0, tagged = 0;
        for (const auto& s : read(argv[2], unused)) {
            std::vector<std::string> forms;
            for (const auto& w : s) forms.push_back(w.form);
            std::vector<std::uint32_t> tags;
            if (t) tags = tx::tagger::tag(*t, forms);
            for (std::size_t i = 0; i < s.size(); ++i) {
                if (s[i].upos == "PUNCT") continue;
                ++all;
                same += s[i].form == s[i].lemma;
                plain += tx::udlemma::lemma(m, s[i].form, "") == s[i].lemma;
                gold += tx::udlemma::lemma(m, s[i].form, s[i].upos) == s[i].lemma;
                if (t) tagged += tx::udlemma::lemma(m, s[i].form, t->tags[tags[i]]) == s[i].lemma;
            }
        }
        const double n = static_cast<double>(all);
        std::printf("lemmas of %zu test words: left as they are %.4f; no tags %.4f; true tags %.4f", all, same / n,
                    plain / n, gold / n);
        if (t) std::printf("; lowercase predicted tags %.4f", tagged / n);
        std::printf("\n");
    } catch (const std::exception& e) {
        std::fprintf(stderr, "%s\n", e.what());
        return 1;
    }
}
