* cloze, C-test and jumbled words
args repo
clear all
set more off
sysdir set PLUS "`c(pwd)'/plus"
net install tx, from("`repo'") replace

input str200 text
"Cats sleep a lot. The quick brown foxes jumped over seven lazy dogs today. Everyone laughed."
"Only one short sentence here with several words in it"
""
end
generate id = _n
tx set text, id(id)
* C-test: second half of every second word, the larger half of odd words; first and last sentence whole
tx exercise, type(ctest) generate(c) key(k)
assert c[1] == "Cats sleep a lot. The qu___ brown fo___ jumped ov__ seven la__ dogs to___ Everyone laughed." ///
    | c[1] == "Cats sleep a lot. The qu___ brown fo___ jumped ov__ seven la__ dogs to___. Everyone laughed."
assert k[1] == "1 quick; 2 foxes; 3 over; 4 lazy; 5 today"
assert c[3] == ""
* cloze: every 3rd word
tx exercise, every(3) generate(z) key(k) replace gap("___")
assert z[1] == "Cats sleep a lot. The quick ___ foxes jumped ___ seven lazy ___ today. Everyone laughed."
assert k[1] == "1 brown; 2 over; 3 dogs"
assert z[2] == "Only one ___ sentence here ___ several words ___ it"
assert r(N_gaps) == 6
* jumbled words keep their ends and letters
tx exercise in 1, type(jumble) generate(j) seed(3)
assert j[1] != text[1] & ustrlen(j[1]) == ustrlen(text[1])
assert usubstr(j[1], 1, 4) == "Cats" | substr(j[1], 1, 1) == "C"
assert j[2] == ""
local first = j[1]
tx exercise in 1, type(jumble) generate(j) seed(3) replace
assert j[1] == "`first'"
capture tx exercise, generate(text)
assert _rc != 0
capture tx exercise, type(other) generate(o)
assert _rc == 198
display "PASS test_exercise"
