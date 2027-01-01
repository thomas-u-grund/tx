#pragma once
// Distances between strings, character by character, as the R package stringdist defines them.
#include <string>

namespace tx {

enum class StringDistance { lv, osa, dl, hamming, lcs, qgram, cosine, jaccard, jw, soundex };

// a and b are code points. q: length of the q-grams (qgram, cosine, jaccard). p: Winkler's bonus for a shared start,
// 0 to 0.25 (jw). Returns a negative number where the distance is not defined (hamming on unequal lengths, q-grams of
// a string shorter than q).
double string_distance(const std::u32string& a, const std::u32string& b, StringDistance method, std::size_t q, double p);

// The largest value the distance can take for these two, for turning it into a similarity.
double string_scale(const std::u32string& a, const std::u32string& b, StringDistance method, std::size_t q);

}  // namespace tx
