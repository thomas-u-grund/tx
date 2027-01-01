* tx map: two well separated groups must stay separate, and the same seed gives the same map.
args repo
clear all
set more off
sysdir set PLUS "`c(pwd)'/plus"
net install tx, from("`repo'") replace

set seed 1
set obs 80
generate g = _n > 40
forvalues k = 1/6 {
    generate v`k' = rnormal() * .2 + cond(`k' <= 3, !g, g)
}
foreach m in umap tsne {
    tx map v1-v6, generate(`m'x `m'y) method(`m') perplexity(15)
    assert r(N) == 80
    * every point's nearest neighbour on the map is of its own group
    mata: P = st_data(., ("`m'x", "`m'y")); g = st_data(., "g"); bad = 0
    mata: for (i = 1; i <= rows(P); i++) { d = rowsum((P :- P[i, .]) :^ 2); d[i] = .; w = .; minindex(d, 1, w, z = .); bad = bad + (g[w[1]] != g[i]); }
    mata: assert(bad == 0)
    tx map v1-v6, generate(a b) method(`m') perplexity(15)
    assert a == `m'x & b == `m'y
    drop a b
}
tx map v1-v6, generate(a b) method(tsne) perplexity(15)
assert r(divergence) >= 0 & r(divergence) < 1
replace v1 = . in 1
tx map v1-v6, generate(tsnex tsney) method(tsne) maxiter(100) replace
assert r(N) == 79 & missing(tsnex[1])
capture noisily tx map v1, generate(p q)
assert _rc == 198
capture noisily tx map v1-v6, generate(v1 q) replace
assert _rc == 198

display "PASS test_map"
