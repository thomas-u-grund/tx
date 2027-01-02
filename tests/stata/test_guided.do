* Guided topics: seeded LDA and the keyword-assisted model recover planted topics.
args repo
clear all
sysdir set PLUS "`c(pwd)'/plus"
net install tx, from("`repo'") replace

* 600 documents mixing 4 planted topics of 30 words each
set seed 5
set obs 600
generate id = _n
generate strL text = ""
forvalues k = 1/4 {
    generate double g`k' = rgamma(.2, 1)
}
generate double total = g1 + g2 + g3 + g4
generate double c1 = g1 / total
generate double c2 = c1 + g2 / total
generate double c3 = c2 + g3 / total
forvalues i = 1/50 {
    generate double u = runiform()
    generate topic = 1 + (u > c1) + (u > c2) + (u > c3)
    generate word = 1 + floor(30 * runiform() ^ 2)
    replace text = text + " t" + string(topic) + "x" + string(word)
    drop u topic word
}
tx set text, id(id)
tx dtm, name(m)

file open h using seeds.csv, write replace
file write h "category,term" _n "a,t1x3" _n "a,t1x5" _n "a,t1x8" _n "b,t2x3" _n "b,t2x5" _n "b,t2x8" _n
file close h

foreach method in seeded keyword {
    tx lda, dtm(m) seedwords(seeds.csv) residual(2) method(`method') generate(s) replace
    assert r(k) == 4 & "`r(topics)'" == "a b other1 other2"
    quietly generate double share1 = g1 / total
    quietly generate double share2 = g2 / total
    quietly correlate s1 share1
    assert r(rho) > .95
    quietly correlate s2 share2
    assert r(rho) > .95
    drop share1 share2
    * the same seed gives the same result
    tx lda, dtm(m) seedwords(seeds.csv) residual(2) method(`method') generate(again) replace
    assert again1 == s1
}
assert r(keyword_share)[1, 1] > 0 & r(keyword_share)[3, 1] == 0

capture tx lda, dtm(m) seedwords(seeds.csv) k(3)
assert _rc == 198
capture tx lda, dtm(m) residual(2) k(3)
assert _rc == 198
capture tx stm, dtm(m) seedwords(seeds.csv) k(3)
assert _rc
file open h using none.csv, write replace
file write h "category,term" _n "z,nothinglikethis" _n
file close h
capture tx lda, dtm(m) seedwords(none.csv) residual(2) replace
assert _rc == 198
assert "$TX_SEEDS$TX_GUIDE" == ""
* covariates in the prior: documents whose z is high use the first topic more; the slopes differ by about 2
clear
set seed 5
set obs 600
generate id = _n
generate z = rnormal()
generate pmoney = invlogit(2 * z)
generate str244 text = ""
forvalues w = 1/30 {
    generate u = runiform() < pmoney
    generate pick = 1 + floor(5 * runiform())
    replace text = text + " " + cond(u, word("tax budget money price cost", pick), word("war army peace soldier enemy", pick))
    drop u pick
}
tx set text, id(id)
tx dtm, name(mm) replace
file open f using seeds.txt, write replace
file write f "economy" _tab "tax" _n "economy" _tab "budget" _n "conflict" _tab "war" _n "conflict" _tab "army" _n
file close f
foreach m in keyword seeded {
    tx lda, dtm(mm) seedwords(seeds.txt) method(`m') prevalence(z) generate(`m') replace seed(2)
    matrix b = r(prevalence)
    assert b[1, 2] - b[2, 2] > 1.5 & b[1, 2] - b[2, 2] < 2.5
    quietly correlate `m'1 pmoney
    assert r(rho) > .9
}
capture tx lda, dtm(mm) k(2) prevalence(z) replace
assert _rc == 198
capture tx lda, dtm(mm) seedwords(seeds.txt) prevalence(z) nooptimize replace
* 40 years; the economy is talked about a lot before 2000 and little after
clear
set seed 5
set obs 800
generate id = _n
generate year = 1980 + mod(_n, 40)
generate str244 text = ""
forvalues w = 1/30 {
    generate u = runiform() < cond(year < 2000, .8, .2)
    generate pick = 1 + floor(5 * runiform())
    replace text = text + " " + cond(u, word("tax budget money price cost", pick), word("war army peace soldier enemy", pick))
    drop u pick
}
tx set text, id(id)
tx dtm, name(dm) replace
file open f using seeds.txt, write replace
file write f "economy" _tab "tax" _n "economy" _tab "budget" _n "conflict" _tab "war" _n "conflict" _tab "army" _n
file close f
tx lda, dtm(dm) seedwords(seeds.txt) method(keyword) time(year) states(2) generate(t) seed(2)
matrix s = r(states)
matrix a = r(state_alpha)
assert s[20, 1] == 1999 & s[20, 2] == 1 & s[21, 2] == 2
assert a[1, 1] > 3 * a[1, 2] & a[2, 2] > 3 * a[2, 1]
tx lda, dtm(dm) seedwords(seeds.txt) method(keyword) time(year) states(4) generate(t) replace
capture noisily tx lda, dtm(dm) seedwords(seeds.txt) method(keyword) time(year) states(50) generate(t) replace
assert _rc == 198
capture tx lda, dtm(dm) k(2) time(year) states(2) replace
assert _rc == 198
* sequential LDA: parts of one document share their topics
generate doc = ceil(_n / 8)
tx lda, dtm(dm) k(2) sequence(doc) generate(q) seed(3) replace
assert abs(q1 + q2 - 1) < 1e-6
tx lda, dtm(dm) k(2) sequence(doc) gamma(0) generate(q) seed(3) replace
tx lda, dtm(dm) seedwords(seeds.txt) sequence(doc) generate(q) replace
capture tx lda, dtm(dm) k(2) sequence(doc) method(vem) replace
assert _rc == 198
* The words are sampled with the alpha that is re-estimated and reported. Documents drawn from the LDA model with alpha
* .1 over 5 sparse topics (Dirichlet .05 on 300 words), 60 words each: alpha and the shares must come back. When the
* sampler kept its starting alpha, the reported alpha was 0.35 and the shares were twice as far off.
clear
capture tx drop _all
set seed 8
set obs 1000
generate id = _n
forvalues j = 1/5 {
    generate double g`j' = rgamma(.1, 1) + 1e-12
}
egen double total = rowtotal(g1-g5)
forvalues j = 1/5 {
    generate double share`j' = g`j' / total
}
generate strL text = ""
mata:
    W = 300
    phi = rgamma(W, 5, .05, 1) :+ 1e-12
    phi = phi :/ colsum(phi)
    share = st_data(., tokens("share1 share2 share3 share4 share5"))
    said = J(1000, 1, "")
    for (d = 1; d <= 1000; d++) {
        z = rdiscrete(60, 1, share[d, .])
        for (i = 1; i <= 60; i++) said[d] = said[d] + " w" + strofreal(rdiscrete(1, 1, phi[., z[i]]'))
    }
    st_sstore(., "text", said)
    // the two most frequent words of each topic are its keywords
    fh = fopen("planted.csv", "rw")
    fput(fh, "category,term")
    for (j = 1; j <= 5; j++) {
        o = order(phi[., j], -1)
        for (i = 1; i <= 2; i++) fput(fh, "k" + strofreal(j) + ",w" + strofreal(o[i]))
    }
    fclose(fh)
end
tx set text, id(id)
tx dtm, name(sparse)
foreach m in gibbs keyword {
    if "`m'" == "gibbs" tx lda, dtm(sparse) k(5) method(gibbs) generate(t) replace
    else tx lda, dtm(sparse) seedwords(planted.csv) method(keyword) generate(t) replace
    matrix A = r(alphas)
    * the keyword model weighs words, which lowers its alphas: keyATM 0.5.5 finds .053 to .061 on these texts
    forvalues j = 1/5 {
        if "`m'" == "gibbs" assert inrange(A[`j', 1], .07, .16)
        else assert inrange(A[`j', 1], .035, .09)
    }
    forvalues a = 1/5 {
        local best 0
        forvalues j = 1/5 {
            quietly correlate t`a' share`j'
            if r(rho) > `best' {
                local best = r(rho)
                local which `j'
            }
        }
        generate double miss = abs(t`a' - share`which')
        quietly summarize miss
        assert r(mean) < .03
        drop miss
    }
}
* Topics that share many words: half of all words are common to the four topics. The alphas must stay small (without
* a prior on them they drifted upwards until the topics looked alike) and the shares must come back.
clear
capture tx drop _all
set seed 9
set obs 300
generate id = _n
forvalues j = 1/4 {
    generate double g`j' = rgamma(.5, 1) + 1e-12
}
egen double total = rowtotal(g1-g4)
forvalues j = 1/4 {
    generate double share`j' = g`j' / total
}
generate strL text = ""
mata:
    share = st_data(., tokens("share1 share2 share3 share4"))
    common = 1 :/ (2::101)
    common = common / sum(common)
    own = 1 :/ (3::52)
    own = own / sum(own)
    said = J(300, 1, "")
    for (d = 1; d <= 300; d++) {
        for (i = 1; i <= 120; i++) {
            if (runiform(1, 1) < .5) said[d] = said[d] + " c" + strofreal(rdiscrete(1, 1, common'))
            else said[d] = said[d] + " t" + strofreal(rdiscrete(1, 1, share[d, .])) + "x" + strofreal(rdiscrete(1, 1, own'))
        }
    }
    st_sstore(., "text", said)
end
tx set text, id(id)
tx dtm, name(shared)
file open f using shared.csv, write replace
file write f "category,term" _n
forvalues j = 1/3 {
    file write f "k`j',t`j'x1" _n "k`j',t`j'x2" _n "k`j',t`j'x3" _n
}
file close f
tx lda, dtm(shared) seedwords(shared.csv) residual(1) method(keyword) generate(t) replace
assert "`r(lost)'" == ""
matrix A = r(alphas)
forvalues j = 1/4 {
    assert A[`j', 1] < 1.2
    quietly correlate t`j' share`j'
    assert r(rho) > .9
}
* On the inaugural speeches topics do not match their seed words: the command must say so
clear
capture tx drop _all
net install txdata, from("`repo'/txdata") replace
tx webuse inaugural, clear
tx dtm, name(sp) stopwords(english) numbers(drop) mindocfreq(5)
file open f using themes.txt, write replace
file write f "economy" _tab "tax*" _n "economy" _tab "trade" _n "economy" _tab "money" _n "economy" _tab "tariff*" _n "economy" _tab "econom*" _n
file write f "war" _tab "war" _n "war" _tab "arm*" _n "war" _tab "enemy" _n "war" _tab "militar*" _n "war" _tab "peace" _n
file write f "freedom" _tab "freedom" _n "freedom" _tab "liberty" _n "freedom" _tab "free" _n
file close f
tx lda, dtm(sp) seedwords(themes.txt) residual(4) method(keyword) generate(t) replace
assert strpos("`r(lost)'", "economy")
* on their sentences the keyword model collapses into one topic
tx reshape, unit(sentence) frame(sent)
frame change sent
tx set
tx dtm, name(se) stopwords(english) numbers(drop) mindocfreq(5)
log using collapse.log, text replace name(collapse)
tx lda, dtm(se) seedwords(themes.txt) residual(4) method(keyword) generate(t) replace
log close collapse
assert strpos(fileread("collapse.log"), "warning: one topic holds")
frame change default
display "PASS test_guided"
