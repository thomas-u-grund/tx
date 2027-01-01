* tx stm, tx lda and tx effect.
args repo
clear all
set more off
sysdir set PLUS "`c(pwd)'/plus"
net install tx, from("`repo'") replace

set obs 240
generate key = string(_n)
generate byte side = mod(_n, 2)
generate str100 text = cond(side, "tax budget deficit spending revenue", "hospital doctor nurse patient clinic") ///
    + " " + word("alpha beta gamma delta", 1 + mod(_n, 4)) + " " + word("tax budget deficit spending revenue", 1 + mod(_n, 5)) if side
replace text = "hospital doctor nurse patient clinic " + word("alpha beta gamma delta", 1 + mod(_n, 4)) ///
    + " " + word("hospital doctor nurse patient clinic", 1 + mod(_n, 5)) if !side
replace text = "" in 240
tx set text, id(key)
tx dtm, name(m)

tx stm, dtm(m) k(2) prevalence(i.side) name(s) frame(w) top(3)
assert r(N) == 239 & r(k) == 2 & r(converged) == 1
assert rowsof(r(share)) == 2
assert missing(topic1[240])
assert abs(topic1 + topic2 - 1) < 1e-10 in 1/239
summarize topic1 if side, meanonly
local a = r(mean)
summarize topic1 if !side, meanonly
assert abs(`a' - r(mean)) > .5
frame w: assert _N == 6 & !missing(beta) & prob != "" & frex != "" & lift != "" & score != ""
rename topic1 first1
generate double before = first1
tx stm, dtm(m) k(2) prevalence(i.side) generate(again)
assert again1 == before in 1/239

capture noisily tx stm, dtm(m) k(2) generate(again)
assert _rc == 110
capture noisily tx stm, dtm(m) k(1) generate(z)
assert _rc == 198
capture noisily tx stm, dtm(m) k(50) generate(z)
assert _rc == 198
tx dtm in 1/3, name(three)
capture noisily tx lda, dtm(three) k(4) generate(z)
assert _rc == 198
capture noisily tx stm, dtm(three) k(4) generate(z)
assert _rc == 198
tx lda, dtm(three) k(2) generate(z)
drop z*
tx stm, dtm(m) k(2) generate(z) heldout
assert r(heldout) < 0
tx stm if _n <= 100, dtm(m) k(2) generate(sub)
assert r(N) == 100 & missing(sub1[101])

tx effect i.side, model(s)
assert e(N) == 239 & "`e(cmd)'" == "tx_effect"
assert `"`e(cmdline)'"' == "tx effect i.side, model(s)"
assert e(sample) == (_n < 240)
assert abs(_b[topic1:1.side] + _b[topic2:1.side]) < 1e-10 & abs(_b[topic1:1.side]) > .5
assert _se[topic1:1.side] > 0
test [topic1]1.side = [topic2]1.side
tx effect i.side, model(s) topics(2) draws(5)
assert colsof(e(b)) == 2
capture noisily tx effect i.side, model(s) topics(3)
assert _rc == 198
capture noisily tx effect i.side, model(nothing)
assert _rc == 111
tx dir

tx lda, dtm(m) k(2) generate(l) frame(lw)
assert r(converged) == 1 & r(alpha) > 0
summarize l1 if side, meanonly
local a = r(mean)
summarize l1 if !side, meanonly
assert abs(`a' - r(mean)) > .5
capture noisily tx lda, dtm(m) k(2) generate(q) prevalence(side)
assert _rc == 198
tx lda, dtm(m) k(2) alpha(0.1) generate(f)
assert abs(r(alpha) - 0.1) < 1e-12 & r(converged) == 1
capture noisily tx lda, dtm(m) k(2) alpha(-1) generate(q)
assert _rc == 198
capture noisily tx stm, dtm(m) k(2) alpha(0.1) generate(q)
assert _rc == 198
* a tolerance in exponent form reaches the plugin whole
quietly tx lda, dtm(m) k(2) tolerance(1e-30) maxiter(5) generate(g)
assert r(iterations) > 2
tx drop s
capture noisily tx effect i.side, model(s)
assert _rc == 111

* stm's other settings; with the same data they match stm 1.3.10 (gamma.prior L1 to 0.001)
clear
set seed 3
set obs 120
generate id = _n
generate x = mod(_n, 2)
generate noise = runiform()
generate str244 text = ""
forvalues w = 1/40 {
    generate u = runiform() < cond(x, .8, .2)
    generate pick = 1 + floor(6 * runiform())
    replace text = text + " " + cond(u, word("tax budget money price cost bank", pick), word("war army peace soldier enemy navy", pick))
    drop u pick
}
tx set text, id(id)
tx dtm, name(sm) replace
foreach options in "gammaprior(l1)" "sigmaprior(.5)" "init(lda) seed(3)" "init(random) seed(3)" {
    tx stm, dtm(sm) k(2) prevalence(x noise) `options' generate(o) replace
    quietly regress o1 x
    assert abs(_b[x]) > .4
}
capture tx stm, dtm(sm) k(2) init(other) replace
assert _rc == 198
capture tx lda, dtm(sm) k(2) sigmaprior(.5) replace
assert _rc == 198
display "PASS test_stm"
