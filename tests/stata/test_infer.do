* gold sample, validate, ppi, dsl, export.
args repo
clear all
set more off
sysdir set PLUS "`c(pwd)'/plus"
net install tx, from("`repo'") replace

set seed 5
set obs 4000
gen long id = _n
gen byte party = 1 + mod(_n, 3)
gen double year = rnormal()
gen double truey = 1 + .5 * year + .7 * (party == 2) - .4 * (party == 3) + rnormal()
gen double machine = .8 * truey + .3 * year + .5 * rnormal()
gen byte truez = truey > 1
gen byte zhat = cond(runiform() < .15 + .2 * (year > 0), 1 - truez, truez)

* sampling
tx gold sample, n(400) generate(pick) seed(42)
assert r(n) == 400 & r(N) == 4000
quietly count if pick == 1
assert r(N) == 400
assert reldif(pick_p[1], .1) < 1e-12
assert id == _n
* the same seed picks the same documents however the data are sorted
gen byte first = pick
tx set, id(id)
tx gold sample, n(400) generate(pick) seed(42) replace
gen byte sorted = pick
gsort -id
tx gold sample, n(400) generate(pick) seed(42) replace
sort id
assert pick == sorted
capture noisily tx gold sample, n(10) generate(pick)
assert _rc == 110
tx gold sample, n(150) by(party) generate(strat) seed(7)
assert r(n) == 450
assert strat_p > .1 & strat_p < .12
tx gold sample if party == 1, n(9999) generate(all1) seed(1)
assert all1 == 1 if party == 1
assert all1 == 0 if party != 1
assert missing(all1_p) if party != 1
count if party == 1
local frame = r(N)
count if all1
assert r(N) == `frame'
* the other commands leave out what was outside the if, as before the 0: same numbers as with if
gen double h1 = truey if all1 == 1
tx dsl regress machine year, gold(h1) sample(all1) nocompare
assert e(N) == `frame'
scalar d1 = _b[year]
tx dsl regress machine year, gold(h1) nocompare
assert e(N) == `frame' & _b[year] == scalar(d1)
tx dsl regress machine year if party == 1, gold(h1) sample(all1) nocompare
assert _b[year] == scalar(d1)
tx gold sample if party != 3, n(200) generate(two) seed(3)
quietly count if party != 3
local frame = r(N)
gen double h3 = truey if two == 1
tx ppi regress machine year, gold(h3) nocompare
assert e(N) == `frame' & e(N_gold) == 200
matrix b2 = e(b)
tx ppi regress machine year if party != 3, gold(h3) sample(two) nocompare
assert mreldif(b2, e(b)) == 0
gen byte z3 = truez if two
tx validate zhat z3
assert r(N) == 200
gen str8 words = "text " + string(id)
tx gold code words using two.html if two, categories(yes no) noopen replace
assert r(N) == 200
capture erase two.html

* "hand coding"
gen double human = truey if pick == 1
gen byte humanz = truez if pick == 1

* validate
tx validate zhat humanz
assert r(N) == 400 & r(agreement) > .6 & r(agreement) < .9
matrix C = r(confusion)
assert C[1,1] + C[1,2] + C[2,1] + C[2,2] == 400
tx validate machine human, continuous
assert r(N) == 400 & r(corr) > .7
gen str3 s1 = cond(zhat, "yes", "no")
gen str3 s2 = cond(humanz == 1, "yes", cond(humanz == 0, "no", ""))
tx validate s1 s2, probability(pick_p)
assert r(N) == 400
capture noisily tx validate s1 s2 if id < 1
assert _rc == 2001

* ppi with factor variables and postestimation
tx ppi regress machine i.party year, gold(human) sample(pick)
assert e(N) == 4000 & e(N_gold) == 400 & e(lambda) > 0 & e(lambda) <= 1
assert "`e(cmd)'" == "tx_ppi" & "`e(depvar)'" == "human"
assert abs(_b[year] - .5) < 4 * _se[year] & abs(_b[2.party] - .7) < 4 * _se[2.party]
assert _b[1b.party] == 0
matrix b = e(b)
local names : colfullnames b
assert "`names'" == "1b.party 2.party 3.party year _cons"
matrix bm = e(b_machine)
assert abs(bm[1,4] - _b[year]) > .05
test year = 0
assert r(p) < .001
lincom 2.party - 3.party
predict double xb
assert reldif(xb[1], _b[_cons] + _b[year] * year[1] + _b[2.party] * (party[1] == 2) + _b[3.party] * (party[1] == 3)) < 1e-12
margins party
matrix M = r(table)
assert reldif(M[1,2] - M[1,1], _b[2.party]) < 1e-8
margins, dydx(year)
matrix M = r(table)
assert reldif(M[1,1], _b[year]) < 1e-8 & reldif(M[2,1], _se[year]) < 1e-6
tx ppi

* logit
tx ppi logit zhat i.party year, gold(humanz) sample(pick)
assert _b[year] > 0
margins, dydx(year)
predict double pr
assert pr > 0 & pr < 1
tx dsl logit zhat i.party year, gold(humanz) sample(pick)
assert "`e(cmd)'" == "tx_dsl"

* unequal probabilities are picked up from tx gold sample, and ppi refuses them
gen double h2 = truey if strat == 1
tx dsl regress machine year, gold(h2) sample(strat) nocompare
assert abs(_b[year] - .5) < 4 * _se[year]
capture noisily tx ppi regress machine year, gold(h2) sample(strat)
assert _rc == 459

* a mean
tx ppi regress machine, gold(human) sample(pick)
quietly summarize truey
assert abs(_b[_cons] - r(mean)) < 4 * _se[_cons]

* errors
replace human = . in `=1'
quietly count if pick == 1 & missing(human)
if r(N) == 0 {
    quietly summarize id if pick == 1
    replace human = . if id == r(min)
}
capture noisily tx ppi regress machine year, gold(human) sample(pick)
assert _rc == 459
capture noisily tx ppi regress machine year, gold(h2) sample(party)
assert _rc == 459
capture noisily tx ppi probit machine year, gold(human)
assert _rc == 198
capture noisily tx dsl logit machine year, gold(h2) sample(strat)
assert _rc == 459
gen double none = .
capture noisily tx ppi regress machine year, gold(none)
assert _rc == 2000
capture noisily tx dsl regress machine year, gold(h2) lambda(.5)
assert _rc == 198
gen double year2 = year
tx dsl regress machine year year2, gold(h2) sample(strat) nocompare
assert (_b[year] == 0) != (_b[year2] == 0)

* export
clear
input str40 speech long id
"Taxes are high. Taxes!"   10
"Schools are good"         20
end
tx set speech, id(id)
tx token, name(t)
tx dtm, name(m) tokens(t)
tx export, dtm(m) frame(x)
assert r(N) == 6
frame x {
    assert _N == 6
    assert docid[1] == 10 & term[1] == "taxes" & count[1] == 2
}
tx export, tokens(t) frame(x) replace
assert r(N) == 7
frame x: assert position[4] == 4 & sentence[4] == 2 & token[4] == "taxes"
capture noisily tx export, tokens(t) frame(x)
assert _rc == 110
capture noisily tx export, frame(y)
assert _rc == 198

* without sample() the stored sample is found: strata drawn with 25% and 1.25% keep their own probabilities
clear
set seed 3
set obs 3000
gen long id = _n
gen byte m = id <= 300
gen byte y = runiform() < cond(m, .7, .15)
tx gold sample, n(75) by(m) generate(s)
assert reldif(s_p[1], .25) < 1e-12 & reldif(s_p[_N], 75 / 2700) < 1e-12
gen byte h = y if s == 1
tx dsl regress m, gold(h) nocompare
* the estimate by hand: the mean of the machine codes plus the weighted mean correction
gen double pseudo = m + cond(s == 1, (h - m) / s_p, 0)
quietly summarize pseudo, meanonly
assert reldif(_b[_cons], r(mean)) < 1e-10 & e(N_gold) == 150
scalar found = _b[_cons]
tx dsl regress m, gold(h) sample(s) nocompare
assert _b[_cons] == found
capture noisily tx ppi regress m, gold(h)
assert _rc == 459
* hand codes that are not those of the drawn documents: an error, not the share n/N
replace h = . if id == 1 | id == 2 | id == 3
quietly count if s == 1 & missing(h)
if !r(N) {
    quietly summarize id if s == 1
    replace h = . if id == r(min)
}
capture noisily tx dsl regress m, gold(h)
assert _rc == 459
gen byte other = y if id <= 200
capture noisily tx dsl regress m, gold(other)
assert _rc == 459
tx dsl regress m, gold(other) probability(s_p) nocompare

* machine codes of a classifier that learnt from the hand codes are refused
clear
set seed 11
set obs 600
gen long id = _n
gen byte y = runiform() < .5
gen strL text = ""
forvalues i = 1/12 {
    quietly replace text = text + " w" + string(cond(runiform() < .2, 1000 + y * 10 + runiformint(1, 10), runiformint(1, 300)))
}
tx set text, id(id)
tx dtm, name(dm)
tx gold sample, n(200) generate(s)
gen byte h = y if s == 1
tx train h, dtm(dm) name(c) cv(10) cvpredict(cvp)
tx predict auto, model(c) dtm(dm) probability(pr)
capture noisily tx dsl regress auto, gold(h) sample(s)
assert _rc == 459
capture noisily tx ppi regress auto, gold(h) sample(s)
assert _rc == 459
capture noisily tx dsl regress pr2, gold(h) sample(s)
assert _rc == 459
* a copy of the hand codes under another name is still caught
gen byte h2 = h
capture noisily tx ppi regress auto, gold(h2) sample(s)
assert _rc == 459
* predictions made without the document itself are accepted
replace auto = cvp if !missing(h)
tx ppi regress auto, gold(h) sample(s) nocompare
assert e(N) == 600 & e(N_gold) == 200
* a classifier that learnt from other documents is accepted
gen byte train = y if !s & mod(id, 3) == 0
tx train train, dtm(dm) name(other) replace
tx predict auto2, model(other) dtm(dm)
tx ppi regress auto2, gold(h) sample(s) nocompare
assert e(N_gold) == 200

* ---- cluster(): documents of one speaker are dependent
clear
set seed 21
set obs 3000
gen long id = _n
gen int speaker = ceil(_n / 20)
bysort speaker (id): gen double u = rnormal() if _n == 1
bysort speaker (id): replace u = u[1]
bysort speaker (id): gen double x = rnormal() if _n == 1
bysort speaker (id): replace x = x[1] + .5 * rnormal()
gen double y = 1 + .5 * x + u + rnormal()
gen double m = .8 * y + .2 * x + .6 * rnormal()
gen byte z = y > 1
gen byte mz = cond(runiform() < .2, 1 - z, z)
tx gold sample, n(600) generate(s) seed(4)
gen double h = y if s
gen byte hz = z if s

* the machine-only column and the design-based estimate agree with regress and logit, vce(cluster)
tx dsl regress m x, gold(h) cluster(speaker)
assert e(N_clust) == 150 & "`e(clustvar)'" == "speaker" & "`e(vce)'" == "cluster" & e(df_r) == 149
assert e(N_clust_gold) > 100
matrix b = e(b)
matrix V = e(V)
matrix Vm = e(V_machine)
matrix Vg = e(V_gold)
gen double pseudo = m + cond(s, (h - m) / s_p, 0)
quietly regress pseudo x, vce(cluster speaker)
assert mreldif(b, e(b)) < 1e-10
assert reldif(V[1,1], e(V)[1,1] * (3000 - 2) / (3000 - 1)) < 1e-10
quietly regress m x, vce(cluster speaker)
assert reldif(Vm[1,1], e(V)[1,1] * (3000 - 2) / (3000 - 1)) < 1e-10
quietly regress h x if s, vce(cluster speaker)
assert reldif(Vg[1,1], e(V)[1,1] * (600 - 2) / (600 - 1)) < 1e-10
tx dsl logit mz x, gold(hz) cluster(speaker) nocompare
matrix Vm = e(V_machine)
quietly logit mz x, vce(cluster speaker)
assert reldif(Vm[1,1], e(V)[1,1]) < 1e-6

* a string cluster variable and replay
gen str12 name = "s" + string(speaker)
tx dsl regress m x, gold(h) cluster(name) nocompare
assert e(N_clust) == 150 & reldif(_se[x], sqrt(V[1,1])) < 1e-10
tx dsl
test x
assert r(df_r) == 149
margins, dydx(x)

* every document its own cluster: the same numbers as without cluster(), up to the factor G/(G - 1)
foreach method in dsl ppi {
    foreach model in regress logit {
        local yv = cond("`model'" == "logit", "mz", "m")
        local gv = cond("`model'" == "logit", "hz", "h")
        tx `method' `model' `yv' x, gold(`gv') nocompare
        matrix b0 = e(b)
        matrix V0 = e(V)
        scalar l0 = cond("`method'" == "ppi", e(lambda), 0)
        tx `method' `model' `yv' x, gold(`gv') cluster(id) nocompare
        assert mreldif(b0, e(b)) < 1e-8 & e(N_clust) == 3000
        * the factor is G/(G - 1); for ppi G counts the clusters with hand codes
        matrix W = V0 * cond("`method'" == "ppi", 600 / 599, 3000 / 2999)
        assert mreldif(W, e(V)) < 1e-8
        if "`method'" == "ppi" assert reldif(l0, e(lambda)) < 1e-8
    }
}

* four copies of every document, clustered by document: four times the rows hold no more information
foreach method in dsl ppi {
    foreach model in regress logit {
        local yv = cond("`model'" == "logit", "mz", "m")
        local gv = cond("`model'" == "logit", "hz", "h")
        local lam = cond("`method'" == "ppi", "lambda(.7)", "")
        tx `method' `model' `yv' x, gold(`gv') sample(s) `lam' nocompare
        matrix b0 = e(b)
        matrix V0 = e(V)
        preserve
        expand 4
        tx `method' `model' `yv' x, gold(`gv') sample(s) `lam' cluster(id) nocompare
        assert mreldif(b0, e(b)) < 1e-7
        assert reldif(V0[1,1], e(V)[1,1]) < .01 & reldif(V0[2,2], e(V)[2,2]) < .01
        restore
    }
}

* whole speakers coded: ppi takes its degrees of freedom from the coded ones
gen byte part = speaker <= 15
gen double hw = y if part
tx ppi regress m x, gold(hw) sample(part) cluster(speaker) nocompare
assert e(N_clust) == 150 & e(N_clust_gold) == 15 & e(df_r) == 14
tx dsl regress m x, gold(hw) sample(part) cluster(speaker) nocompare
assert e(df_r) == 149
gen byte first = speaker == 1
gen double h1 = y if first
capture noisily tx ppi regress m x, gold(h1) sample(first) cluster(speaker)
assert _rc == 2001

* speakers matter here: the clustered standard errors are much larger
tx ppi regress m x, gold(h) nocompare
scalar plain = _se[_cons]
tx ppi regress m x, gold(h) cluster(speaker) nocompare
assert _se[_cons] > 1.5 * plain & e(lambda) >= 0 & e(lambda) <= 1

* errors, and documents without a cluster are left out
gen byte one = 1
capture noisily tx dsl regress m x, gold(h) cluster(one)
assert _rc == 2001
replace name = "" in 1/20
tx dsl regress m x, gold(h) cluster(name) nocompare
assert e(N) == 2980 & e(N_clust) == 149

* nothing stray is printed, with and without cluster()
log using quiet.log, text replace name(q)
tx dsl regress m x, gold(h) nocompare
tx ppi regress m x, gold(h) cluster(speaker) nocompare
log close q
mata: assert(!any(strpos(cat("quiet.log"), "invalid")))

display "PASS test_infer"
