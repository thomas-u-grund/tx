* tx sentiment with one's own word list: values as the R package sentimentr gives them.
args repo
clear all
set more off
sysdir set PLUS "`c(pwd)'/plus"
net install tx, from("`repo'") replace

input str60 text
"Good."
"Not very good."
"But good."
"Good but."
"Very good, not."
"It is a bad day. It is a very good day."
""
end
file open h using pol.csv, write replace
file write h "word,value" _n "good,1" _n "bad,-1" _n
file close h
tx sentiment text, lexicon(pol.csv) frame(s)
assert abs(sent_score[1] - 1) < 1e-6
assert abs(sent_score[2] + .2 / sqrt(3)) < 1e-6
assert abs(sent_score[3] - 2.25 / sqrt(2)) < 1e-6
assert abs(sent_score[4] - .001 / sqrt(2)) < 1e-6
assert abs(sent_score[5] - 1.8 / sqrt(3)) < 1e-6
assert abs(sent_score[6] - (-1 / sqrt(5) + 1.8 / sqrt(6)) / 2) < 1e-6
assert sent_score[7] == . & r(N_sentences) == 7
frame s: assert _N == 7 & sentence[_N] == 2 & text[_N] == "It is a very good day."

* own shifters replace the built-in ones
file open h using sh.csv, write replace
file write h "jolly,amplifier" _n
file close h
replace text = "Jolly good, not." in 1
tx sentiment text, lexicon(pol.csv) shifters(sh.csv) replace
assert abs(sent_score[1] - 1.8 / sqrt(3)) < 1e-6

capture tx sentiment text, shifters(sh.csv) replace
assert _rc == 198
capture tx sentiment text, lexicon(sh.csv) replace
assert _rc == 198
* emoji, emoticons and drawn-out words (VADER)
clear
input str40 text
"good"
"this is bad"
"👍"
"👎🏽"
"💔"
"🤮"
"🙄"
"I love this ❤️"
"I love this ❤"
"this is baaaad"
"goooood"
"NOOOOO"
"no"
"^_^"
"T_T"
"a www zzzz table"
end
tx sentiment text, whole
local c sent_compound
assert `c'[3] > .3 & `c'[4] < -.3 & `c'[5] < -.3 & `c'[6] < -.3 & `c'[7] < -.2
assert `c'[8] == `c'[9]
assert `c'[10] == `c'[2] & `c'[11] == `c'[1]
assert `c'[12] == `c'[13] & `c'[13] < 0
assert `c'[14] > .3 & `c'[15] < -.3
assert `c'[16] == 0
* by sentences, the usual call
tx sentiment text, replace
assert `c'[3] > .3 & `c'[10] == `c'[2]
display "PASS test_sentiment"
