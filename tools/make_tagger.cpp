// Trains a part-of-speech tagger from a Universal Dependencies treebank, on the words as tx itself splits the raw
// sentences (nolower punct), so that training matches use. Contractions UD splits in two (do + n't) take the first
// part's tag. Usage: make_tagger train.conllu test.conllu out.txtagger
// The English tagger is trained on the treebank followed by tools/tagger_extra_en.conllu (cat the two files).
#include <cstdio>
#include <fstream>
#include <sstream>
#include <string>
#include <vector>

#include "tx/tagger.hpp"
#include "tx/text.hpp"

namespace {

struct Surface {
    std::string form, tag;
};

std::vector<tx::tagger::Sentence> read(const std::string& path, std::size_t& lost) {
    std::ifstream in(path, std::ios::binary);
    if (!in) throw std::runtime_error("cannot read " + path);
    std::vector<tx::tagger::Sentence> out;
    std::vector<Surface> words;
    std::string line, text;
    long until = 0;  // last id of the range being passed over
    auto close = [&] {
        if (!words.empty()) {
            std::vector<std::size_t> begin, end;
            std::size_t from = 0;
            for (const auto& w : words) {
                const std::size_t at = text.find(w.form, from);
                if (at == std::string::npos) begin.push_back(from), end.push_back(from);
                else begin.push_back(at), end.push_back(from = at + w.form.size());
            }
            std::vector<tx::Piece> pieces;
            tx::split(text, true, pieces);
            tx::tagger::Sentence s;
            std::size_t g = 0;
            for (const auto& p : pieces) {
                while (g < words.size() && end[g] <= p.start) ++g;
                if (g == words.size()) {
                    ++lost;
                    continue;
                }
                std::string w = text.substr(p.start, p.length);
                if (p.kind != tx::Kind::url)
                    for (std::size_t at; (at = w.find("\xE2\x80\x99")) != std::string::npos;) w.replace(at, 3, "'");
                s.words.push_back(w);
                s.tags.push_back(words[g].tag);
            }
            if (!s.words.empty()) out.push_back(std::move(s));
        }
        words.clear();
        text.clear();
        until = 0;
    };
    while (std::getline(in, line)) {
        if (!line.empty() && line.back() == '\r') line.pop_back();
        if (line.empty()) {
            close();
            continue;
        }
        if (line[0] == '#') {
            if (line.rfind("# text = ", 0) == 0) text = line.substr(9);
            continue;
        }
        std::vector<std::string> f;
        std::istringstream fields(line);
        for (std::string x; std::getline(fields, x, '\t');) f.push_back(x);
        if (f.size() < 4 || f[0].find('.') != std::string::npos) continue;  // empty words
        const std::size_t dash = f[0].find('-');
        if (dash != std::string::npos) {
            until = std::stol(f[0].substr(dash + 1));
            words.push_back({f[1], ""});  // takes its tag from its first part
            continue;
        }
        if (std::stol(f[0]) <= until) {
            if (words.back().tag.empty()) words.back().tag = f[3];
            continue;
        }
        words.push_back({f[1], f[3]});
    }
    close();
    if (out.empty()) throw std::runtime_error("no sentences");
    return out;
}

}  // namespace

int main(int argc, char** argv) {
    if (argc != 4) {
        std::fprintf(stderr, "usage: make_tagger train.conllu test.conllu out.txtagger\n");
        return 2;
    }
    try {
        std::size_t lost = 0;
        const auto train = read(argv[1], lost), test = read(argv[2], lost);
        const tx::tagger::Tagger t = tx::tagger::train(train, 8, 1, [] { return false; });
        tx::tagger::save(t, argv[3]);
        std::size_t right = 0, all = 0;
        for (const auto& s : test) {
            const auto tags = tx::tagger::tag(t, s.words);
            for (std::size_t i = 0; i < tags.size(); ++i) right += t.tags[tags[i]] == s.tags[i], ++all;
        }
        std::printf("trained on %zu sentences; test: %zu words, %.4f right; %zu pieces without a gold word\n", train.size(),
                    all, static_cast<double>(right) / all, lost);
    } catch (const std::exception& e) {
        std::fprintf(stderr, "%s\n", e.what());
        return 1;
    }
}
