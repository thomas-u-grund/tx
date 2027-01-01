* tx discourse, against networks worked out by hand.
args repo
clear all
set more off
sysdir set PLUS "`c(pwd)'/plus"
net install tx, from("`repo'") replace

input str1 actor str4 concept agree day
"a" "tax"  1 0
"a" "tax"  1 1
"a" "coal" 0 0
"b" "tax"  1 10
"b" "coal" 0 0
"b" "wind" 1 0
"c" "tax"  0 0
"c" "coal" 1 0
"c" "wind" 1 0
end
tx discourse, actor(actor) concept(concept) agree(agree) frame(x)
assert r(N_statements) == 9 & r(N_actors) == 3 & r(N_concepts) == 3
* a and b share tax+ and coal-; b and c share wind+
frame x: assert _N == 2 & weight[1] == 2 & from[1] == "a" & to[1] == "b" & weight[2] == 1 & from[2] == "b"
tx discourse, actor(actor) concept(concept) agree(agree) network(conflict) frame(x) replace
frame x: assert _N == 2 & weight[1] == 2 & to[1] == "c" & from[1] == "a" & weight[2] == 2 & from[2] == "b"
tx discourse, actor(actor) concept(concept) agree(agree) network(subtract) frame(x) replace
frame x: assert _N == 3 & weight[1] == 2 & weight[2] == -2 & weight[3] == -1
tx discourse, actor(actor) concept(concept) agree(agree) normalize(average) frame(x) replace
frame x: assert abs(weight[1] - 2 / 2.5) < 1e-12 & abs(weight[2] - 1 / 3) < 1e-12
tx discourse, actor(actor) concept(concept) agree(agree) normalize(jaccard) frame(x) replace
frame x: assert abs(weight[1] - 2 / 3) < 1e-12 & abs(weight[2] - 1 / 5) < 1e-12
tx discourse, actor(actor) concept(concept) agree(agree) normalize(cosine) frame(x) replace
frame x: assert abs(weight[1] - 2 / sqrt(6)) < 1e-12 & abs(weight[2] - 1 / 3) < 1e-12
tx discourse, actor(actor) concept(concept) agree(agree) network(affiliation) frame(x) replace
frame x: assert _N == 8 & agree == 2 & weight == 2 if from == "a" & to == "tax"
tx discourse, actor(actor) concept(concept) agree(agree) nodes(concepts) frame(x) replace
* b holds tax+, coal-, wind+; a tax+ and coal-
frame x: assert weight == 2 if from == "coal (-)" & to == "tax (+)"
* a's tax statements (day 0, 1) and b's (day 10): closest pair 9 days apart
tx discourse, actor(actor) concept(concept) agree(agree) time(day) decay(.1) frame(x) replace
frame x: assert abs(weight[1] - (exp(-.9) + 1)) < 1e-12
tx discourse, actor(actor) concept(concept) agree(agree) time(day) window(5) frame(x) replace
frame x: assert period == 0 & weight[1] == 1
* without stance every mention counts as agreement
tx discourse, actor(actor) concept(concept) frame(x) replace
frame x: assert _N == 3 & weight[1] == 2
assert _N == 9
capture noisily tx discourse, actor(actor) concept(concept) network(conflict) frame(x) replace
assert _rc == 198
replace agree = 2 in 1
capture noisily tx discourse, actor(actor) concept(concept) agree(agree) frame(x) replace
assert _rc == 459

display "PASS test_discourse"
