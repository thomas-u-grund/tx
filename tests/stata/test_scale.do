* tx scale: Wordfish and Wordscores.
args repo
clear all
set more off
sysdir set PLUS "`c(pwd)'/plus"
net install tx, from("`repo'") replace

* documents whose share of "left" words falls from the first to the last
set obs 21
generate key = string(_n)
generate strL text = ""
forvalues i = 1/21 {
    local l = 21 - `i'
    local r = `i' - 1
    local s "the and of"
    forvalues j = 1/`l' {
        local s "`s' welfare union"
    }
    forvalues j = 1/`r' {
        local s "`s' market tax"
    }
    quietly replace text = "`s'" in `i'
}
replace text = "" in 21
tx set text, id(key)
tx dtm, name(m)

tx scale, dtm(m) generate(pos) se(pse) frame(w)
assert r(N) == 20 & r(converged) == 1 & r(N_terms) == 7
assert missing(pos[21]) & pse > 0 in 1/20
assert pos[_n] > pos[_n-1] in 2/20
summarize pos
assert abs(r(mean)) < 1e-8 & abs(r(sd) - 1) < 1e-8
frame w: assert beta > 0 if term == "market"
frame w: assert beta < 0 if term == "union"
tx scale, dtm(m) generate(rev) direction(20 1)
assert abs(rev + pos) < 1e-6 in 1/20

generate score = -1 in 1
replace score = 1 in 20
tx scale, dtm(m) reference(score) generate(ws) se(wsse) rescaled(lbg) frame(w) replace
assert r(N_reference) == 2
assert ws[_n] >= ws[_n-1] in 2/20
assert ws >= -1 & ws <= 1 in 1/20
assert missing(lbg[1]) & !missing(lbg[2]) & missing(ws[21])

* references that all have the same score would give every document that score
generate same = 5 if inlist(_n, 1, 20)
capture noisily tx scale, dtm(m) reference(same) generate(a)
assert _rc == 459
drop same

capture noisily tx scale, dtm(m) generate(pos)
assert _rc == 110
capture noisily tx scale, dtm(m) generate(a) rescaled(b)
assert _rc == 198
capture noisily tx scale, dtm(m) generate(a) direction(1 21)
assert _rc == 198
capture noisily tx scale, dtm(m) reference(score) generate(a) direction(1 2)
assert _rc == 198

* class affinity
clear
input str40 text ref
"a a a b c" 0
"c c b d d" 1
"a b c d d d" .
"a a c" .
"d d d b" .
end
generate key = string(_n)
tx set text, id(key)
tx dtm, name(aff)
tx scale, dtm(aff) reference(ref) affinity generate(share) se(share_se)
assert abs(share[1] - 0.1666667) < 1e-6 & abs(share[3] - 0.7331967) < 1e-6 & abs(share_se[3] - 0.2455871) < 1e-6
assert r(N_reference) == 2
capture noisily tx scale, dtm(aff) affinity generate(x)
assert _rc == 198
replace ref = 2 in 3
capture noisily tx scale, dtm(aff) reference(ref) affinity generate(x)
assert _rc == 198

* latent semantic scaling: words used with the high seeds end up high
clear
set obs 400
set seed 3
generate id = _n
generate up = runiform() < .5
generate strL text = ""
forvalues i = 1/12 {
    generate w = 1 + floor(20 * runiform())
    replace text = text + cond(up, " u", " d") + string(w) + " c" + string(w)
    drop w
}
tx set text, id(id)
tx dtm, name(lss)
tx scale, dtm(lss) high(u1 u2*) low(d1 d2) dimensions(10) generate(pos) se(pos_se) frame(words) replace
assert r(N) == 400 & r(N_terms) == 60
quietly correlate pos up
assert r(rho) > .95
quietly summarize pos
assert abs(r(mean)) < 1e-10 & abs(r(sd) - 1) < 1e-10
assert pos_se > 0
frame words: assert substr(word[1], 1, 1) == "u" & substr(word[_N], 1, 1) == "d"
tx scale, dtm(lss) learn(lss) high(u1 u2*) low(d1 d2) dimensions(10) generate(again)
assert reldif(pos, again) < 1e-12
capture tx scale, dtm(lss) high(u1) generate(x)
assert _rc == 198
capture tx scale, dtm(lss) high(nothere) low(d1) generate(x)
assert _rc == 198
capture tx scale, dtm(lss) learn(lss) generate(x)
assert _rc == 198
assert "$TX_HIGH$TX_LOW" == ""

display "PASS test_scale"
