// Reads words, writes their base forms as noun|verb|adjective|adverb (for tests/reference/lemma_nltk.py).
#include <iostream>
#include <string>

#include "tx/lemma.hpp"

int main() {
    std::string word;
    while (std::getline(std::cin, word)) {
        for (int p = 0; p < 4; ++p) {
            if (p) std::cout << '|';
            for (const auto& f : tx::base_forms(word, static_cast<tx::Pos>(p))) std::cout << f << ' ';
        }
        std::cout << '\n';
    }
}
