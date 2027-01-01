// tx validate weights documents drawn by tx gold sample without being told
args repo
clear all
set more off
sysdir set PLUS "`c(pwd)'/plus"
net install tx, from("`repo'") replace
set seed 3
set obs 1000
generate str20 text = "doc " + string(_n)
generate long docid = _n
tx set text, id(docid)
generate m = _n <= 100
tx gold sample, n(50) by(m) generate(s)
generate truth = runiform() < cond(m, .8, .2)
generate auto = cond(m, truth, 0)
tx validate auto truth if s, probability(s_p)
local want = r(agreement)
tx validate auto truth if s
assert abs(r(agreement) - `want') < 1e-12
tx validate auto truth
local all = r(agreement)
quietly count if auto == truth
assert abs(`all' - r(N)/_N) < 1e-12
display "PASS test_validate_prob"
