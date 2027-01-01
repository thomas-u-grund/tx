#pragma once
// The Snowball stemmers and stop word lists, by the name of the language.
#include <memory>
#include <string>
#include <vector>

namespace tx {

bool stems(const std::string& language);  // is there a stemmer for it?

// One stemmer; not to be shared between threads.
class Stemmer {
public:
    explicit Stemmer(const std::string& language = "english");
    ~Stemmer();
    Stemmer(const Stemmer&) = delete;
    Stemmer& operator=(const Stemmer&) = delete;
    std::string operator()(const std::string& word);

private:
    struct State;
    std::unique_ptr<State> state_;
};

// The stop words of a language, or a null pointer for a language without a list.
const std::vector<std::string>* stopwords_of(const std::string& language);

}  // namespace tx
