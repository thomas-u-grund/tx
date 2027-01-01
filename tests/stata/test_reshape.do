* tx reshape.
args repo
clear all
set more off
sysdir set PLUS "`c(pwd)'/plus"
net install tx, from("`repo'") replace

input str3 key byte group
"a" 1
"b" 2
"c" 3
end
generate strL text = ""
replace text = "Dr. Smith came at 5 p.m. today. He left!" + char(10) + char(10) + "Then: silence, café? Yes." in 1
replace text = "one two three four five six seven" in 2
tx set text, id(key)

tx reshape, unit(sentence) frame(s)
assert r(N) == 5 & r(N_docs) == 2
frame s {
    assert _N == 5
    assert text == "Dr. Smith came at 5 p.m. today." in 1
    assert text == "He left!" in 2
    assert text == "Then: silence, café?" in 3
    assert text == "Yes." in 4
    assert text == "one two three four five six seven" & group == 2 & unit == "b.1" in 5
    assert part == 4 & key == "a" in 4
    tx stats, words
    assert tx_words[2] == 2
}
tx reshape, unit(paragraph) frame(s) replace
assert r(N) == 3
frame s: assert text == "Then: silence, café? Yes." in 2
tx reshape, unit(chunk) size(3) frame(s) replace
frame s: assert text == "one two three" & text[_N] == "seven" if key == "b" & part == 1
frame s: count if key == "b"
assert r(N) == 3
tx reshape, unit(chunk) size(4) overlap(2) frame(s) replace
frame s: assert text == "three four five six" if unit == "b.2"
frame s: count if key == "b"
assert r(N) == 3
assert _N == 3 & text[2] == "one two three four five six seven"

capture noisily tx reshape, unit(word) frame(t)
assert _rc == 198
capture noisily tx reshape, unit(chunk) frame(t)
assert _rc == 198
capture noisily tx reshape, unit(sentence) frame(s)
assert _rc == 110
rename group part
capture noisily tx reshape, unit(sentence) frame(t)
assert _rc == 110

* the old forms are gone; unit() splits and by() joins, one of the two
capture noisily tx reshape, by(sentence) frame(t)
assert _rc == 111
capture noisily tx reshape, join(part) frame(t)
assert _rc == 198
capture noisily tx reshape, unit(sentence) by(part) frame(t)
assert _rc == 198

display "PASS test_reshape"
