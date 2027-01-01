#pragma once
// Where an English word may be broken at the end of a line: the method of Liang (1983) that TeX uses, with the American
// English patterns of hyph-en-us.
#include <string>

namespace tx {

// The word with a mark at every place it may be broken. At least two letters stay before the first break and three after
// the last. A word with anything but the letters a to z is split only at the runs of such letters in it.
std::string hyphenate(const std::string& word, char mark = '-');

}  // namespace tx
