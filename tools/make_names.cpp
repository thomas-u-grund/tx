// Trains the name recogniser of tx annotate from Universal NER (UNER_English-EWT: people, places and organisations,
// hand-labelled on the English Web Treebank), on the words as tx itself splits the raw sentences (nolower punct).
// Usage: make_names train.iob2 test.iob2 out.txtagger [iterations]
#include <cstdio>
#include <map>
#include <set>
#include <tuple>
#include <unordered_set>
#include <fstream>
#include <sstream>
#include <string>
#include <vector>

#include "tx/names.hpp"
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
            std::size_t g = 0, last = words.size();
            for (const auto& p : pieces) {
                while (g < words.size() && end[g] <= p.start) ++g;
                if (g == words.size()) {
                    ++lost;
                    continue;
                }
                std::string w = text.substr(p.start, p.length);
                if (p.kind != tx::Kind::url)
                    for (std::size_t at; (at = w.find("\xE2\x80\x99")) != std::string::npos;) w.replace(at, 3, "'");
                std::string tag = words[g].tag;  // a word split in two begins its name once
                if (g == last && tag.rfind("B-", 0) == 0) tag[0] = 'I';
                last = g;
                s.words.push_back(w);
                s.tags.push_back(tag);
            }
            if (!s.words.empty()) out.push_back(std::move(s));
        }
        words.clear();
        text.clear();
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
        if (f.size() < 3 || f[0].find_first_of(".-") != std::string::npos) continue;
        words.push_back({f[1], f[2]});
    }
    close();
    if (out.empty()) throw std::runtime_error("no sentences");
    return out;
}

typedef std::set<std::tuple<std::size_t, std::size_t, std::string>> Names;

Names names_of(const std::vector<std::string>& tags) {
    Names out;
    for (std::size_t i = 0; i < tags.size();) {
        if (tags[i].size() < 3) {
            ++i;
            continue;
        }
        const std::string kind = tags[i].substr(2);
        std::size_t j = i + 1;
        while (j < tags.size() && tags[j] == "I-" + kind) ++j;
        out.insert(std::make_tuple(i, j, kind));
        i = j;
    }
    return out;
}

}  // namespace

std::vector<tx::names::Sentence> prepare(const std::vector<tx::tagger::Sentence>& data, const tx::tagger::Tagger& pos) {
    std::vector<tx::names::Sentence> out;
    for (const auto& s : data) {
        tx::names::Sentence x{s.words, {}, s.tags};
        for (std::uint32_t g : tx::tagger::tag(pos, s.words)) x.pos.push_back(pos.tags[g]);
        out.push_back(std::move(x));
    }
    return out;
}

// "kind<tab>name" per line, the words of a name separated by single blanks
std::vector<tx::names::List> read_lists(const std::string& path) {
    std::ifstream in(path, std::ios::binary);
    if (!in) throw std::runtime_error("cannot read " + path);
    std::map<std::string, std::unordered_set<std::string>> by;
    for (std::string line; std::getline(in, line);) {
        const std::size_t tab = line.find('\t');
        if (tab != std::string::npos) by[line.substr(0, tab)].insert(line.substr(tab + 1));
    }
    std::vector<tx::names::List> out;
    for (auto& x : by) out.push_back({x.first, std::move(x.second)});
    return out;
}

int main(int argc, char** argv) {
    if (argc < 5 || argc > 7) {
        std::fprintf(stderr, "usage: make_names train.iob2 test.iob2 tagger.txtagger out.txnames [lists.tsv|-] [iterations]\n");
        return 2;
    }
    try {
        std::size_t lost = 0;
        const tx::tagger::Tagger pos = tx::tagger::load(argv[3]);
        const auto train = prepare(read(argv[1], lost), pos), test = prepare(read(argv[2], lost), pos);
        std::vector<tx::names::List> lists;
        if (argc > 5 && std::string(argv[5]) != "-") lists = read_lists(argv[5]);
        const std::size_t iterations = argc > 6 ? std::stoul(argv[6]) : 10;
        const auto t = tx::names::train(train, std::move(lists), iterations, 1, [] { return false; });
        tx::names::save(t, argv[4]);
        std::size_t right = 0, found = 0, there = 0;
        for (const auto& s : test) {
            std::vector<std::string> said;
            for (std::uint32_t g : tx::names::recognise(t, s.words, s.pos)) said.push_back(t.tags[g]);
            const Names a = names_of(said), b = names_of(s.tags);
            for (const auto& x : a) right += b.count(x);
            found += a.size(), there += b.size();
        }
        const double p = found ? static_cast<double>(right) / found : 0, r = there ? static_cast<double>(right) / there : 0;
        std::printf("trained on %zu sentences; test: %zu names, %zu found, precision %.3f recall %.3f F1 %.3f\n",
                    train.size(), there, found, p, r, p + r > 0 ? 2 * p * r / (p + r) : 0);
    } catch (const std::exception& e) {
        std::fprintf(stderr, "%s\n", e.what());
        return 1;
    }
}
