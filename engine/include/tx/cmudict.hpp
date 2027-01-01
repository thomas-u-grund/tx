#pragma once
#include <fstream>
#include <map>
#include <sstream>
#include <string>

namespace tx {

// Syllables of each word's first pronunciation in cmudict.dict (a vowel phone carries a stress digit).
// Used by the generator and the tests, not by the plugin.
inline std::map<std::string, int> read_cmudict(const std::string& path) {
    std::map<std::string, int> out;
    std::ifstream in(path);
    std::string line;
    while (std::getline(in, line)) {
        std::istringstream words(line.substr(0, line.find('#')));
        std::string word, phone;
        if (!(words >> word) || word.find('(') != std::string::npos) continue;  // other pronunciations
        int n = 0;
        while (words >> phone) n += phone.back() >= '0' && phone.back() <= '9';
        if (n) out.emplace(word, n);
    }
    return out;
}

}  // namespace tx
