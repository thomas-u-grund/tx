* word vectors put together, on vectors small enough to check by hand
args repo
clear all
set more off
sysdir set PLUS "`c(pwd)'/plus"
net install tx, from("`repo'") replace

frame create v str8 word double(v1 v2 v3)
frame post v ("king") (1) (2) (0)
frame post v ("queen") (2) (1) (0)
frame post v ("apple") (0) (1) (3)
frame post v ("pear") (0) (0) (2)
tx compose king queen, vectors(v)
matrix q = r(vector)
assert q[1, 1] == 3 & q[1, 2] == 3 & q[1, 3] == 0
assert abs(r(length) - sqrt(18)) < 1e-12
assert word("`r(neighbors)'", 1) == "apple"
tx compose king queen, vectors(v) method(multiply)
matrix q = r(vector)
assert q[1, 1] == 2 & q[1, 2] == 2 & q[1, 3] == 0
tx compose king apple, vectors(v) method(convolution) frame(f)
* p_i = sum of u_j v_(i-j) with subscripts from 1
matrix q = r(vector)
assert q[1, 1] == 5 & q[1, 2] == 6 & q[1, 3] == 1
tx compose king queen, vectors(v) asymmetric
assert abs(r(weedsprec) - 1) < 1e-12 & abs(r(clarkede) - 2/3) < 1e-12
* the second factor of invCL is how little apple is included in king: king = (1,2,0), apple = (0,1,3)
tx compose king apple, vectors(v) asymmetric
assert abs(r(clarkede) - 1/3) < 1e-12 & abs(r(invcl) - sqrt(1/3 * 3/4)) < 1e-12
tx compose apple king, vectors(v) asymmetric
assert abs(r(invcl) - sqrt(1/4 * 2/3)) < 1e-12
tx compose "king", vectors(v) choices("queen" "pear")
assert "`r(best)'" == "queen"
tx compose king queen, vectors(v) method(predication) activate(2) k(1)
assert wordcount("`r(taken)'") == 1
capture tx compose king castle, vectors(v)
assert _rc == 111
capture tx compose king, vectors(v) method(weighted)
assert _rc == 198
display "PASS test_compose"
