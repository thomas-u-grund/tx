* tx strdist
args repo
clear all
set more off
sysdir set PLUS "`c(pwd)'/plus"
net install tx, from("`repo'") replace

input str20 a str20 b
"kitten" "sitting"
"abcd" "abdc"
"ca" "abc"
"Müller" "Mueller"
"" "abc"
end
foreach m in lv osa dl hamming lcs jw qgram cosine jaccard soundex {
    tx strdist a b, method(`m') generate(`m')
}
assert lv[1] == 3 & lv[2] == 2 & osa[2] == 1 & osa[3] == 3 & dl[3] == 2 & lv[4] == 2 & lv[5] == 3
assert hamming[2] == 2 & hamming[1] == . & lcs[1] == 5
assert soundex[4] == 0 & cosine[5] == . & jaccard[5] == . & qgram[5] == .
* strings shorter than q have no pieces: "a" and "b" are not the same
preserve
clear
input str5 a str5 b
"a" "b"
"a" "a"
"a" "abc"
"ab" "ab"
end
foreach m in qgram cosine jaccard {
    tx strdist a b, method(`m') generate(`m') replace
    assert missing(`m'[1]) & `m'[2] == 0 & missing(`m'[3]) & `m'[4] == 0
}
restore
tx strdist a b, method(jw) generate(sim) similarity
assert reldif(sim, 1 - jw) < 1e-6
tx strdist a, to(KITTEN) method(lv) generate(k) lower
assert k[1] == 0
assert "$TX_ARG" == ""

frame create names
frame names {
    input str20 name
    "Sitting Bull"
    "Mueller"
    "kitten"
    end
}
tx strdist a, frame(names) match(name) generate(near) method(jw)
assert near_match[1] == "kitten" & near_match[4] == "Mueller" & near[1] == 0

capture tx strdist a b, to(x) generate(y)
assert _rc == 198
capture tx strdist a, generate(y)
assert _rc == 198
capture tx strdist a b, method(nope) generate(y)
assert _rc == 198
display "PASS test_strdist"
