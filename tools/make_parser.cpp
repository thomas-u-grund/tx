// Trains the dependency parser of tx annotate from a Universal Dependencies treebank, on the words as tx itself splits
// the raw sentences (nolower punct), and on tags that a tagger gave to sentences it had not learnt from, as in use.
// A contraction UD splits in two (do + n't) takes the tag, head and relation of the part that heads it.
// Usage: make_parser train.conllu test.conllu tagger.txtagger out.txparser [iterations]
#include <cstdio>
#include <fstream>
#include <map>
#include <sstream>
#include <string>
#include <vector>

#include "tx/parser.hpp"
#include "tx/tagger.hpp"
#include "tx/text.hpp"

namespace {

struct Surface {
    std::string form, tag, label;
    long first = 0, last = 0, head = 0;  // ids in the file; head 0 is the root
};
struct Part {
    long head;
    std::string tag, label;
};

std::vector<tx::parser::Sentence> read(const std::string& path) {
    std::ifstream in(path, std::ios::binary);
    if (!in) throw std::runtime_error("cannot read " + path);
    std::vector<tx::parser::Sentence> out;
    std::vector<Surface> words;
    std::map<long, Part> parts;
    std::string line, text;
    long until = 0;
    auto close = [&] {
        if (!words.empty()) {
            for (auto& w : words)  // the part whose head is outside the word speaks for it
                for (long id = w.first; id <= w.last; ++id) {
                    const Part& x = parts[id];
                    if (x.head < w.first || x.head > w.last) {
                        w.tag = x.tag, w.head = x.head, w.label = x.label;
                        break;
                    }
                }
            std::vector<std::size_t> end;
            std::size_t from = 0;
            for (const auto& w : words) {
                const std::size_t at = text.find(w.form, from);
                end.push_back(at == std::string::npos ? from : (from = at + w.form.size()));
            }
            std::vector<tx::Piece> pieces;
            tx::split(text, true, pieces);
            tx::parser::Sentence s;
            std::vector<std::size_t> of;             // the gold word of every piece
            std::vector<int> first(words.size(), -1);  // the first piece of every gold word
            std::size_t g = 0;
            for (const auto& p : pieces) {
                while (g < words.size() && end[g] <= p.start) ++g;
                if (g == words.size()) continue;
                std::string w = text.substr(p.start, p.length);
                if (p.kind != tx::Kind::url)
                    for (std::size_t at; (at = w.find("\xE2\x80\x99")) != std::string::npos;) w.replace(at, 3, "'");
                if (first[g] < 0) first[g] = static_cast<int>(s.words.size());
                of.push_back(g);
                s.words.push_back(w);
            }
            for (std::size_t i = 0; i < s.words.size(); ++i) {
                const Surface& w = words[of[i]];
                int head = -1;
                std::string label = w.label;
                if (first[of[i]] != static_cast<int>(i)) {
                    head = first[of[i]], label = "goeswith";
                } else if (w.head != 0) {
                    for (std::size_t k = 0; k < words.size(); ++k)
                        if (w.head >= words[k].first && w.head <= words[k].last) head = first[k];
                    if (head < 0) label = "root";
                }
                s.tags.push_back(w.tag);
                s.heads.push_back(head);
                s.labels.push_back(label);
            }
            if (!s.words.empty()) out.push_back(std::move(s));
        }
        words.clear();
        parts.clear();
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
        if (f.size() < 8 || f[0].find('.') != std::string::npos) continue;
        const std::size_t dash = f[0].find('-');
        if (dash != std::string::npos) {
            until = std::stol(f[0].substr(dash + 1));
            words.push_back({f[1], "", "", std::stol(f[0].substr(0, dash)), until, 0});
            continue;
        }
        const long id = std::stol(f[0]);
        parts[id] = {std::stol(f[6]), f[3], f[7]};
        if (id > until) words.push_back({f[1], "", "", id, id, 0});
    }
    close();
    if (out.empty()) throw std::runtime_error("no sentences");
    return out;
}

std::vector<tx::tagger::Sentence> tagged(const std::vector<tx::parser::Sentence>& data) {
    std::vector<tx::tagger::Sentence> out;
    for (const auto& s : data) out.push_back({s.words, s.tags});
    return out;
}

void retag(std::vector<tx::parser::Sentence>& data, const tx::tagger::Tagger& t, std::size_t from, std::size_t step) {
    for (std::size_t i = from; i < data.size(); i += step) {
        const auto tags = tx::tagger::tag(t, data[i].words);
        for (std::size_t w = 0; w < tags.size(); ++w) data[i].tags[w] = t.tags[tags[w]];
    }
}

}  // namespace

int main(int argc, char** argv) {
    if (argc != 5 && argc != 6) {
        std::fprintf(stderr, "usage: make_parser train.conllu test.conllu tagger.txtagger out.txparser [iterations]\n");
        return 2;
    }
    try {
        auto train = read(argv[1]), test = read(argv[2]);
        const std::size_t iterations = argc == 6 ? std::stoul(argv[5]) : 15;
        const auto gold = tagged(train);
        for (std::size_t fold = 0; fold < 10; ++fold) {
            std::vector<tx::tagger::Sentence> rest;
            for (std::size_t i = 0; i < gold.size(); ++i)
                if (i % 10 != fold) rest.push_back(gold[i]);
            retag(train, tx::tagger::train(rest, 8, 1, [] { return false; }), fold, 10);
        }
        retag(test, tx::tagger::load(argv[3]), 0, 1);
        const tx::parser::Parser p = tx::parser::train(train, iterations, 1, [] { return false; });
        tx::parser::save(p, argv[4]);
        std::size_t heads = 0, both = 0, all = 0, sentences = 0;
        for (const auto& s : test) {
            const auto a = tx::parser::parse(p, s.words, s.tags);
            for (std::size_t i = 0; i < a.heads.size(); ++i, ++all) {
                if (a.heads[i] != s.heads[i]) continue;
                ++heads;
                const std::string& l = p.labels[a.labels[i]];
                both += l.substr(0, l.find(':')) == s.labels[i].substr(0, s.labels[i].find(':'));
            }
            ++sentences;
        }
        std::printf("trained on %zu sentences; test: %zu sentences, %zu words, head right %.4f, head and relation %.4f\n",
                    train.size(), sentences, all, static_cast<double>(heads) / all, static_cast<double>(both) / all);
    } catch (const std::exception& e) {
        std::fprintf(stderr, "%s\n", e.what());
        return 1;
    }
}
