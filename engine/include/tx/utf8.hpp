#pragma once
#include <cstddef>

namespace tx {

// True if the bytes are well-formed UTF-8: no overlong forms, surrogates or values above U+10FFFF.
bool valid_utf8(const char* s, std::size_t n);

// True if there is nothing but ASCII white space (or nothing at all).
bool blank(const char* s, std::size_t n);

}  // namespace tx
