# Spike: speed of text through the Stata Plugin Interface

Throwaway code. Run 2026-12-26 on an Apple M5 Pro (18 cores), on battery, with StataNow 19.5 MP and Stata 17 BE.

Data: 100,000 generated documents of 500 words each (350 MB, `strL`), ASCII, 20,000 word types, no punctuation.

| Step (one thread) | Seconds, range over both versions and 3 runs |
|---|---|
| Read `strL` into plugin memory | 0.036 to 0.057 |
| Write 100,000 `str2045` values from the plugin (204.5 MB) | 0.058 to 0.063 |
| Long text back: plugin writes a file | 0.26 to 0.28 |
| Long text back: Mata loads it into `strL` | 0.14 to 0.15 |
| Store one number per document | under 0.001 |
| Split on spaces, lowercase, count types (crude, not a tokeniser) | 1.29 to 1.33 |

The bytes read matched Stata's own count, and the text written back matched the original.

**Plugin memory** survived `clear`. It was lost after `program drop` and after `clear all`.

**Conclusions**
- Moving text is far inside the 30 second budget for tokenising and building the matrix.
- The file route for long output text is good enough.
- Plugin memory can only be a cache; the object file on disk has to be the source of truth.

**Not covered:** Windows, Linux, real text (Unicode, punctuation, larger vocabulary), the Break key, threads.

Run: build `spike.cpp` as a plugin, then `stata -b do spike.do <plugin> 100000 500` from a scratch folder.
