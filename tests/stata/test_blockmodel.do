* blocks recovered from links, and relations from text, where the truth is planted
args repo
clear all
set more off
sysdir set PLUS "`c(pwd)'/plus"
net install tx, from("`repo'") replace

set seed 4
set obs 1600
generate int a = ceil(_n/40)
generate int b = mod(_n-1, 40) + 1
drop if a == b
generate byte g = a > 20
generate byte h = b > 20
generate str6 from = "n" + string(a)
generate str6 to = "n" + string(b)
keep if runiform() < cond(g == h, 0.3, 0.02)
tx blockmodel from to, k(2) frame(nodes)
matrix B = r(B)
assert r(N) == 40
assert abs(B[1,1] - 0.3) < 0.05 & abs(B[2,2] - 0.3) < 0.05 & B[1,2] < 0.06 & B[2,1] < 0.06
frame nodes {
    generate byte truth = real(substr(node, 2, .)) > 20
    egen lo = min(block), by(truth)
    egen hi = max(block), by(truth)
    assert lo == hi
    assert abs(share1 + share2 - 1) < 1e-12
}
tx blockmodel from to, k(2) frame(nodes) replace undirected
matrix B = r(B)
assert B[1,2] == B[2,1]

* entities speak of farming or music; pairs are friends or rivals
clear
local words1 "wheat farm cattle harvest soil tractor"
local words2 "song violin concert melody choir drum"
local words3 "friend trust help share loyal warm"
local words4 "rival feud attack insult sue hostile"
local n 0
set obs 400
generate str244 body = ""
generate str8 one = ""
generate str8 two = ""
generate int docid = _n
forvalues i = 1/400 {
    local e = 1 + int(runiform() * 20)
    local f = 1 + int(runiform() * 20)
    if `f' == `e' local f = mod(`e', 20) + 1
    local alone = `i' <= 200
    local kind = cond(mod(`e' + `f', 2), 4, 3)
    local text
    forvalues w = 1/20 {
        local from = cond(`alone', 1, 1 + int(runiform() * 3))
        local list = cond(`from' == 1, cond(`e' <= 10, 1, 2), cond(`from' == 2, cond(`f' <= 10, 1, 2), `kind'))
        local text `text' `: word `=1 + int(runiform() * 6)' of `words`list'''
    }
    quietly replace body = "`text'" in `i'
    quietly replace one = "e`e'" in `i'
    if !`alone' quietly replace two = "e`f'" in `i'
}
tx set body, id(docid)
tx dtm, name(m)
tx nubbi, dtm(m) entities(one two) k(2) frame(ent) pairs(pr)
assert r(N_entities) == 20
local farm = cond(strpos("`r(words_1)'", "wheat") | strpos("`r(words_1)'", "farm"), 1, 2)
local friend = cond(strpos("`r(relation_1)'", "trust") | strpos("`r(relation_1)'", "friend"), 1, 2)
frame ent {
    generate byte farmer = real(substr(entity, 2, .)) <= 10
    assert cond(farmer, topic`farm' > 0.8, topic`farm' < 0.2)
}
frame pr {
    generate byte friends = !mod(real(substr(entity, 2, .)) + real(substr(other, 2, .)), 2)
    generate byte found = cond(relation`friend' > 0.5, 1, 0)
    count if found == friends
    assert r(N) > 0.9 * _N
}
* more topics than documents, or blocks than nodes, are refused
capture noisily tx nubbi if _n <= 3, dtm(m) entities(one two) k(4)
assert _rc == 198
capture noisily tx lda if _n <= 3, dtm(m) k(4)
assert _rc
capture noisily tx stm, dtm(m) k(401)
assert _rc == 198
clear
input str2 from str2 to
"a" "b"
"b" "c"
"c" "a"
end
capture noisily tx blockmodel from to, k(4)
assert _rc == 198
display "PASS test_blockmodel"
