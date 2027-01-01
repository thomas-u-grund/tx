#pragma once
#include <string>
#include <vector>

#include "tx/corpus.hpp"

namespace tx {

// Object files. Reading treats the file as untrusted: a damaged one is an exception, never a crash.
void save(const Tokens& t, const std::string& path);
void save(const Dtm& m, const std::string& path);
void load(Tokens& t, const std::string& path);
void load(Dtm& m, const std::string& path);
void save(const Embeddings& e, const std::string& path);
void load(Embeddings& e, const std::string& path);
std::string kind_of(const std::string& path);     // "tokens", "dtm", "emb" or "" by the first bytes
std::string options_of(const std::string& path);  // of any object, without loading it

// Several objects in one file (.txdta).
struct Entry {
    std::string kind, name, path;  // kind: tokens, dtm, emb, clf or data (a .dta file)
};
void pack(const std::vector<Entry>& entries, const std::string& path);
std::vector<Entry> list(const std::string& path);  // kind and name of each, checked
// Writes entry i to targets[i]; each is loaded once to make sure it is sound.
void unpack(const std::string& path, const std::vector<std::string>& targets);

}  // namespace tx
