#include "tx/stem.hpp"

#include <map>
#include <new>
#include <stdexcept>

#include "runtime/api.h"
#include "src_c/stem_UTF_8_english.h"
#include "src_c/stem_UTF_8_german.h"
#include "src_c/stem_UTF_8_french.h"
#include "src_c/stem_UTF_8_spanish.h"
#include "src_c/stem_UTF_8_italian.h"
#include "src_c/stem_UTF_8_portuguese.h"
#include "src_c/stem_UTF_8_dutch.h"
#include "src_c/stem_UTF_8_swedish.h"
#include "src_c/stem_UTF_8_norwegian.h"
#include "src_c/stem_UTF_8_danish.h"
#include "src_c/stem_UTF_8_finnish.h"
#include "src_c/stem_UTF_8_russian.h"
#include "tx/text.hpp"

namespace tx {
namespace {

struct Language {
    const char* name;
    SN_env* (*create)();
    void (*close)(SN_env*);
    int (*stem)(SN_env*);
};
const Language kLanguages[] = {
    {"english", english_UTF_8_create_env, english_UTF_8_close_env, english_UTF_8_stem},
    {"german", german_UTF_8_create_env, german_UTF_8_close_env, german_UTF_8_stem},
    {"french", french_UTF_8_create_env, french_UTF_8_close_env, french_UTF_8_stem},
    {"spanish", spanish_UTF_8_create_env, spanish_UTF_8_close_env, spanish_UTF_8_stem},
    {"italian", italian_UTF_8_create_env, italian_UTF_8_close_env, italian_UTF_8_stem},
    {"portuguese", portuguese_UTF_8_create_env, portuguese_UTF_8_close_env, portuguese_UTF_8_stem},
    {"dutch", dutch_UTF_8_create_env, dutch_UTF_8_close_env, dutch_UTF_8_stem},
    {"swedish", swedish_UTF_8_create_env, swedish_UTF_8_close_env, swedish_UTF_8_stem},
    {"norwegian", norwegian_UTF_8_create_env, norwegian_UTF_8_close_env, norwegian_UTF_8_stem},
    {"danish", danish_UTF_8_create_env, danish_UTF_8_close_env, danish_UTF_8_stem},
    {"finnish", finnish_UTF_8_create_env, finnish_UTF_8_close_env, finnish_UTF_8_stem},
    {"russian", russian_UTF_8_create_env, russian_UTF_8_close_env, russian_UTF_8_stem},
};

const Language* find(const std::string& name) {
    for (const Language& l : kLanguages)
        if (name == l.name) return &l;
    return nullptr;
}

}  // namespace

struct Stemmer::State {
    const Language* language;
    SN_env* env;
};

bool stems(const std::string& language) { return find(language) != nullptr; }

Stemmer::Stemmer(const std::string& language) {
    const Language* l = find(language);
    if (!l) throw std::invalid_argument("there is no stemmer for " + language);
    state_.reset(new State{l, l->create()});
    if (!state_->env) throw std::bad_alloc();
}

Stemmer::~Stemmer() { state_->language->close(state_->env); }

std::string Stemmer::operator()(const std::string& word) {
    SN_env* env = state_->env;
    if (SN_set_current(env, static_cast<int>(word.size()), reinterpret_cast<const symbol*>(word.data())) ||
        state_->language->stem(env) < 0)
        throw std::bad_alloc();
    return std::string(reinterpret_cast<const char*>(env->p), static_cast<std::size_t>(env->l));
}

const std::vector<std::string>* stopwords_of(const std::string& language) {
    static const std::map<std::string, std::vector<std::string>> lists = {
#include "stopwords_other.inc"
    };
    if (language == "english") return &english_stopwords();
    const auto it = lists.find(language);
    return it == lists.end() ? nullptr : &it->second;
}

}  // namespace tx
