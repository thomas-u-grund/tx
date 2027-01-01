#include "tx/store.hpp"
#include "tx/classify.hpp"

#include <algorithm>
#include <cmath>
#include <cstdio>
#include <fstream>
#include <iterator>
#include <stdexcept>

// Little-endian machines only (all supported targets).
namespace tx {
namespace {

constexpr std::uint32_t kFormat = 2;

struct Writer {
    std::ofstream out;
    explicit Writer(const std::string& path) : out(path, std::ios::binary) {
        if (!out) throw std::runtime_error("cannot write " + path);
    }
    void bytes(const void* p, std::size_t n) { out.write(static_cast<const char*>(p), static_cast<std::streamsize>(n)); }
    template <class T> void number(T x) { bytes(&x, sizeof x); }
    template <class T> void array(const std::vector<T>& v) {
        number<std::uint64_t>(v.size());
        bytes(v.data(), v.size() * sizeof(T));
    }
    void strings(const std::vector<std::string>& v) {
        number<std::uint64_t>(v.size());
        for (const auto& s : v) {
            number<std::uint64_t>(s.size());
            bytes(s.data(), s.size());
        }
    }
    void finish() {
        out.flush();
        if (!out) throw std::runtime_error("could not finish writing the object");
    }
};

struct Reader {
    std::ifstream in;
    std::uint64_t left = 0;
    explicit Reader(const std::string& path) : in(path, std::ios::binary | std::ios::ate) {
        if (!in) throw std::runtime_error("cannot read " + path);
        left = static_cast<std::uint64_t>(in.tellg());
        in.seekg(0);
    }
    void bytes(void* p, std::uint64_t n) {
        if (n > left) throw std::runtime_error("damaged object file");
        in.read(static_cast<char*>(p), static_cast<std::streamsize>(n));
        if (!in) throw std::runtime_error("damaged object file");
        left -= n;
    }
    void skip(std::uint64_t n) {
        if (n > left) throw std::runtime_error("damaged object file");
        in.seekg(static_cast<std::streamoff>(n), std::ios::cur);
        left -= n;
    }
    template <class T> T number() {
        T x{};
        bytes(&x, sizeof x);
        return x;
    }
    // A length can never exceed the bytes left, so a damaged file cannot ask for huge allocations.
    std::uint64_t length(std::size_t each) {
        const auto n = number<std::uint64_t>();
        if (n > left / each) throw std::runtime_error("damaged object file");
        return n;
    }
    template <class T> void array(std::vector<T>& v) {
        v.resize(static_cast<std::size_t>(length(sizeof(T))));
        bytes(v.data(), v.size() * sizeof(T));
    }
    void strings(std::vector<std::string>& v) {
        v.resize(static_cast<std::size_t>(length(sizeof(std::uint64_t))));
        for (auto& s : v) {
            s.resize(static_cast<std::size_t>(length(1)));
            bytes(s.empty() ? nullptr : &s[0], s.size());
        }
    }
    std::string one() {
        std::vector<std::string> v;
        strings(v);
        if (v.size() != 1) throw std::runtime_error("damaged object file");
        return v[0];
    }
    void header(const char* kind) {
        char magic[4];
        bytes(magic, 4);
        if (std::string(magic, 4) != kind) throw std::runtime_error("the object is not of the expected kind");
        if (number<std::uint32_t>() != kFormat) throw std::runtime_error("object from a different version of tx");
    }
};

void check(bool ok) {
    if (!ok) throw std::runtime_error("damaged object file");
}

void check_rows(const std::vector<std::uint64_t>& first, std::size_t docs, std::size_t items) {
    check(first.size() == docs + 1 && first.front() == 0 && first.back() == items);
    for (std::size_t i = 1; i < first.size(); ++i) check(first[i] >= first[i - 1]);
}

}  // namespace

void save(const Tokens& t, const std::string& path) {
    Writer w(path);
    w.bytes("TXTK", 4);
    w.number(kFormat);
    w.strings({t.options});
    w.strings(t.docs.ids);
    w.array(t.docs.hashes);
    w.strings(t.types);
    w.array(t.first);
    w.array(t.type);
    w.array(t.start);
    w.array(t.sentence);
    w.finish();
}

std::string kind_of(const std::string& path) {
    char magic[4] = {0, 0, 0, 0};
    std::ifstream(path, std::ios::binary).read(magic, 4);
    const std::string m(magic, 4);
    return m == "TXTK" ? "tokens" : m == "TXDM" ? "dtm" : m == "TXEM" ? "emb" : m == "TXCL" ? "clf" : "";
}

std::string options_of(const std::string& path) {
    const std::string kind = kind_of(path);
    Reader r(path);
    r.header(kind == "dtm" ? "TXDM" : kind == "emb" ? "TXEM" : "TXTK");
    return r.one();
}

void save(const Embeddings& e, const std::string& path) {
    Writer w(path);
    w.bytes("TXEM", 4);
    w.number(kFormat);
    w.strings({e.options});
    w.strings(e.docs.ids);
    w.array(e.docs.hashes);
    w.number(e.dim);
    w.array(e.value);
    w.finish();
}

void load(Embeddings& e, const std::string& path) {
    Reader r(path);
    r.header("TXEM");
    e.options = r.one();
    r.strings(e.docs.ids);
    r.array(e.docs.hashes);
    e.dim = r.number<std::uint32_t>();
    r.array(e.value);
    check(e.dim > 0 && e.docs.hashes.size() == e.docs.ids.size() && e.value.size() / e.dim == e.docs.ids.size() &&
          e.value.size() % e.dim == 0);
    for (float x : e.value) check(std::isfinite(x));
}

void load(Tokens& t, const std::string& path) {
    Reader r(path);
    r.header("TXTK");
    t.options = r.one();
    r.strings(t.docs.ids);
    r.array(t.docs.hashes);
    r.strings(t.types);
    r.array(t.first);
    r.array(t.type);
    r.array(t.start);
    r.array(t.sentence);
    check(t.docs.hashes.size() == t.docs.ids.size() && t.start.size() == t.type.size() &&
          t.sentence.size() == t.type.size());
    check_rows(t.first, t.docs.ids.size(), t.type.size());
    for (std::uint32_t w : t.type) check(w == kGap || w < t.types.size());
}

void save(const Dtm& m, const std::string& path) {
    Writer w(path);
    w.bytes("TXDM", 4);
    w.number(kFormat);
    w.strings({m.options});
    w.strings(m.docs.ids);
    w.array(m.docs.hashes);
    w.strings(m.terms);
    w.array(m.first);
    w.array(m.term);
    w.array(m.count);
    w.finish();
}

void load(Dtm& m, const std::string& path) {
    Reader r(path);
    r.header("TXDM");
    m.options = r.one();
    r.strings(m.docs.ids);
    r.array(m.docs.hashes);
    r.strings(m.terms);
    r.array(m.first);
    r.array(m.term);
    r.array(m.count);
    check(m.docs.hashes.size() == m.docs.ids.size() && m.count.size() == m.term.size());
    check_rows(m.first, m.docs.ids.size(), m.term.size());
    for (std::uint32_t w : m.term) check(w < m.terms.size());
}

bool object_name(const std::string& s) {
    if (s.empty() || s.size() > 32 || (s[0] >= '0' && s[0] <= '9')) return false;
    for (unsigned char c : s)
        if (!(c == '_' || c >= 0x80 || (c >= '0' && c <= '9') || (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')))
            return false;
    return true;
}

namespace {

// Copies n bytes in pieces, so that large objects are never held in memory twice.
void copy_bytes(Reader& from, std::ostream& to, std::uint64_t n) {
    std::vector<char> buffer(1u << 20);
    while (n) {
        const std::uint64_t step = std::min<std::uint64_t>(n, buffer.size());
        from.bytes(buffer.data(), step);
        to.write(buffer.data(), static_cast<std::streamsize>(step));
        n -= step;
    }
}

std::string word(Reader& r) {
    std::string s(static_cast<std::size_t>(r.length(1)), '\0');
    r.bytes(s.empty() ? nullptr : &s[0], s.size());
    return s;
}

// the record of how an object (prov_<its kind>), or the file as a whole (prov_file), was made
bool is_record(const std::string& kind) {
    for (const char* k : {"tokens", "dtm", "emb", "clf", "stm", "file"})
        if (kind == std::string("prov_") + k) return true;
    return false;
}

// The head of one entry: kind, name and the size of the object that follows.
Entry head(Reader& r, std::uint64_t& size) {
    check(r.number<std::uint64_t>() == 3);
    Entry e;
    e.kind = word(r);
    e.name = word(r);
    // names become file names, so nothing but a plain Stata name is accepted
    check((e.kind == "tokens" || e.kind == "dtm" || e.kind == "emb" || e.kind == "clf" || e.kind == "stm" ||
           e.kind == "data" || is_record(e.kind)) && object_name(e.name));
    size = r.length(1);
    return e;
}

}  // namespace

void pack(const std::vector<Entry>& entries, const std::string& path) {
    Writer w(path);
    w.bytes("TXBN", 4);
    w.number(kFormat);
    w.number<std::uint64_t>(entries.size());
    for (const Entry& e : entries) {
        Reader in(e.path);
        w.number<std::uint64_t>(3);
        for (const std::string* s : {&e.kind, &e.name}) {
            w.number<std::uint64_t>(s->size());
            w.bytes(s->data(), s->size());
        }
        w.number<std::uint64_t>(in.left);
        copy_bytes(in, w.out, in.left);
    }
    w.finish();
}

std::vector<Entry> list(const std::string& path) {
    std::vector<Entry> out;
    Reader r(path);
    r.header("TXBN");
    const std::uint64_t n = r.length(1);
    for (std::uint64_t i = 0; i < n; ++i) {
        std::uint64_t size = 0;
        out.push_back(head(r, size));
        r.skip(size);
    }
    check(r.left == 0);
    return out;
}

void unpack(const std::string& path, const std::vector<std::string>& targets) {
    Reader r(path);
    r.header("TXBN");
    const std::uint64_t n = r.length(1);
    check(n == targets.size());
    for (std::uint64_t i = 0; i < n; ++i) {
        std::uint64_t size = 0;
        const Entry e = head(r, size);
        const std::string part = targets[i] + ".part";
        try {
            {
                std::ofstream to(part, std::ios::binary);
                copy_bytes(r, to, size);
                to.flush();
                if (!to) throw std::runtime_error("cannot write " + targets[i]);
            }
            if (e.kind == "data") {
                // a Stata dataset; Stata checks the rest when it reads it
                char start[11] = {0};
                std::ifstream(part, std::ios::binary).read(start, 11);
                check(std::string(start, 11) == "<stata_dta>");
            } else if (is_record(e.kind)) {
                // the record of how an object was made: lines of text that Stata reads
                char start[6] = {0};
                std::ifstream(part, std::ios::binary).read(start, 6);
                check(std::string(start, 6) == "TXPROV");
            } else if (e.kind == "tokens") {
                Tokens t;
                load(t, part);
            } else if (e.kind == "dtm") {
                Dtm m;
                load(m, part);
            } else if (e.kind == "stm") {
                // a topic model; the plugin checks the rest when it reads it
                char magic[4] = {0, 0, 0, 0};
                std::ifstream(part, std::ios::binary).read(magic, 4);
                check(std::string(magic, 4) == "TXSM");
            } else if (e.kind == "clf") {
                classify::load(part);
            } else {
                Embeddings x;
                load(x, part);
            }
        } catch (...) {
            std::remove(part.c_str());
            throw;
        }
        std::remove(targets[i].c_str());
        if (std::rename(part.c_str(), targets[i].c_str())) throw std::runtime_error("cannot write " + targets[i]);
    }
}

}  // namespace tx
