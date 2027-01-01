// Throwaway: how fast does text cross the Stata Plugin Interface? Not product code.
#include <chrono>
#include <cstdint>
#include <cstdio>
#include <cstring>
#include <string>
#include <unordered_map>
#include <vector>

#include "stplugin.h"

static std::vector<std::string> docs;  // static on purpose: does it survive between calls?

static double now() {
    return std::chrono::duration<double>(std::chrono::steady_clock::now().time_since_epoch()).count();
}
static void put(const char* name, double value) {
    char n[64], v[64];
    std::snprintf(n, sizeof n, "_%s", name);
    std::snprintf(v, sizeof v, "%.6f", value);
    SF_macro_save(n, v);
}

STDLL stata_call(int argc, char* argv[]) {
    if (argc < 1) return 198;
    const std::string what = argv[0];
    const double t0 = now();

    if (what == "read") {  // variable 1: str# or strL
        docs.clear();
        const bool strl = SF_var_is_strl(1);
        double bytes = 0;
        std::vector<char> buf(2046);
        for (ST_int j = SF_in1(); j <= SF_in2(); ++j) {
            if (strl) {
                const ST_int len = SF_sdatalen(1, j);
                if (len < 0) return 498;
                if (buf.size() < static_cast<size_t>(len) + 1) buf.resize(static_cast<size_t>(len) + 1);
                if (SF_strldata(1, j, buf.data(), len + 1) < 0) return 498;
                docs.emplace_back(buf.data(), static_cast<size_t>(len));
            } else {
                if (SF_sdata(1, j, buf.data())) return 498;
                docs.emplace_back(buf.data());
            }
            bytes += static_cast<double>(docs.back().size());
        }
        put("bytes", bytes);
    } else if (what == "tokens") {
        // Crude floor, one thread: split on spaces, lowercase ASCII, intern. Counts go to variable 1.
        std::unordered_map<std::string, int> types;
        std::string word;
        double total = 0, tstore = 0;
        std::vector<double> n(docs.size());
        for (size_t d = 0; d < docs.size(); ++d) {
            word.clear();
            const std::string& s = docs[d];
            for (size_t k = 0; k <= s.size(); ++k) {
                const char c = k < s.size() ? s[k] : ' ';
                if (c == ' ') {
                    if (!word.empty()) {
                        types.emplace(word, static_cast<int>(types.size()));
                        ++n[d];
                        word.clear();
                    }
                } else {
                    word.push_back(c >= 'A' && c <= 'Z' ? static_cast<char>(c + 32) : c);
                }
            }
            total += n[d];
        }
        put("split", now() - t0);
        tstore = now();
        for (size_t d = 0; d < docs.size(); ++d)
            if (SF_vstore(1, static_cast<ST_int>(d) + 1, n[d])) return 498;
        put("numstore", now() - tstore);
        put("tokens", total);
        put("types", static_cast<double>(types.size()));
    } else if (what == "write") {  // variable 1: str2045
        std::vector<char> buf(2046);
        for (size_t d = 0; d < docs.size(); ++d) {
            const size_t len = docs[d].size() < 2045 ? docs[d].size() : 2045;
            std::memcpy(buf.data(), docs[d].data(), len);
            buf[len] = 0;
            if (SF_sstore(1, static_cast<ST_int>(d) + 1, buf.data())) return 498;
        }
    } else if (what == "dump") {  // for the strL route back: 10-digit length, then the bytes
        if (argc < 2) return 198;
        std::FILE* f = std::fopen(argv[1], "wb");
        if (!f) return 603;
        for (const std::string& s : docs) {
            std::fprintf(f, "%010zu", s.size());
            std::fwrite(s.data(), 1, s.size(), f);
        }
        if (std::fclose(f)) return 693;
    } else if (what == "held") {
        put("held", static_cast<double>(docs.size()));
    } else {
        return 198;
    }
    put("secs", now() - t0);
    return 0;
}
