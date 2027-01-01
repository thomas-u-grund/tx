* tx reuse: shared passages are found, with changes allowed.
args repo
clear all
set more off
sysdir set PLUS "`c(pwd)'/plus"
net install tx, from("`repo'") replace

input str244 text
"Alpha beta. The committee shall report to the assembly within ninety days of the passage of this act. Gamma delta."
"One two three. The committee shall report to the assembly within sixty days of the passage of this very act. Four."
"Nothing here is the same as anything said in the other two documents at all, not one bit of it."
"Zeta. The committee shall report to the assembly within ninety days of the passage of this act. Eta theta."
end
generate id = _n
tx set text, id(id)
tx token, name(t)
tx reuse, tokens(t) frame(same)
assert r(N) == 4 & r(N_pairs) == 3 & r(N_passages) == 3
frame same {
    sort id1 id2
    assert id1[1] == "1" & id2[1] == "2" & id1[2] == "1" & id2[2] == "4"
    * 16 words: "ninety" became "sixty" (-1) and "very" was added (-1); 15 are the same
    assert matched[1] == 15 & score[1] == 2 * 15 - 1 - 1
    assert score[2] > score[1]
    assert matched[2] == 16 & score[2] == 32
    assert strpos(passage1[1], "The committee") == 1 & strpos(passage2[1], "this very act") > 0
    assert words1[1] == 16 & words2[1] == 17
}
tx reuse if id != 4, tokens(t) frame(same) replace
assert r(N_pairs) == 1
tx reuse, tokens(t) frame(same) minimum(16) replace
assert r(N_pairs) == 1
capture tx reuse, tokens(t) frame(same) gap(0) replace
assert _rc == 198

* without the text, and with the positions of the passages among the words of the documents
tx reuse, tokens(t) frame(same) replace
tempfile all
frame same: quietly save `all'
tx reuse, tokens(t) frame(same) notext positions replace
assert r(N_passages) == 3
* cf needs the same order: both are as tx reuse left them
frame same {
    quietly cf id1 id2 score matched words1 words2 using `all'
    capture confirm variable passage1
    assert _rc == 111
    assert last1 - first1 + 1 == words1 & last2 - first2 + 1 == words2
    sort id1 id2
    assert first1[1] == 3 & first2[1] == 4
}

* passages found in many documents, without pairs
tx reuse, tokens(t) frame(often) frequent(3)
assert r(N) == 4 & r(N_passages) == 1 & r(N_rows) == 3
frame often {
    assert passage == 1 & documents == 3 & words >= 8
    assert strpos(text, "report to the assembly") > 0
}
tx reuse, tokens(t) frame(often) frequent(4) replace
assert r(N_passages) == 0 & r(N_rows) == 0
capture tx reuse, tokens(t) frame(often) frequent(3) common(5) replace
assert _rc == 198
capture tx reuse, tokens(t) frame(often) frequent(1) replace
assert _rc == 198
display "PASS test_reuse"
