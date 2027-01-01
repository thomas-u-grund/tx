#include <cstdio>

#include "tx/utf8.hpp"
#include "tx/version.hpp"

int main() {
    int failed = 0;
    if (tx::hardware_threads() < 1) { std::puts("FAIL: no threads"); ++failed; }
    if (tx::platform().find('-') == std::string::npos) { std::puts("FAIL: platform string"); ++failed; }
    auto valid = [](const std::string& s) { return tx::valid_utf8(s.data(), s.size()); };
    for (const char* ok : {"", "plain", "caf\xC3\xA9", "\xE2\x80\x9C", "\xF0\x9F\x98\x80", "\xF4\x8F\xBF\xBF"})
        if (!valid(ok)) { std::printf("FAIL: rejected valid %s\n", ok); ++failed; }
    // lone continuation, overlong, surrogate, above U+10FFFF, truncated, Latin-1
    for (const char* no : {"\x80", "\xC0\xAF", "\xE0\x80\xAF", "\xED\xA0\x80", "\xF4\x90\x80\x80", "\xE2\x80", "caf\xE9", "\xFF"})
        if (valid(no)) { std::puts("FAIL: accepted invalid UTF-8"); ++failed; }
    if (!tx::blank(" \t\r\n", 4) || tx::blank(" a", 2)) { std::puts("FAIL: blank"); ++failed; }
    if (!failed) std::puts("PASS engine");
    return failed;
}
