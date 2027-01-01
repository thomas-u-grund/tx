* tx view: the page is written, the data stay as they are, and codes saved by it are read back
args repo
clear all
set more off
sysdir set PLUS "`c(pwd)'/plus"
net install tx, from("`repo'") replace

set obs 3
generate key = "doc" + string(_n)
generate strL text = ""
replace text = "We’re the people. A good day, not a bad one." in 1
replace text = `"Quote " backslash \ </script><b>bold</b> end"' in 2
replace text = "Ünïcode café €. Taxes and trade." in 3
generate party = cond(_n < 3, "a", "b")
tx set text, id(key)
datasignature set

file open h using words.csv, write replace
file write h "economy,tax*" _n "economy,trade" _n
file close h

tx view text using page.html, show(party) highlight(people) dictionary(words.csv) sentiment keyness(party) noopen replace
assert r(N) == 3
confirm file page.html
datasignature confirm
assert c(frame) == "default"
capture noisily tx view text using page.html, noopen
assert _rc == 602
capture noisily tx view text using x.html, categories("a<b") noopen
assert _rc == 198
capture noisily tx view text using x.html, topics(nosuchframe) noopen
assert _rc
tx view text if party == "a", noopen
assert r(N) == 2

* a row as the page saves it
file open h using codes.csv, write replace
file write h "id,start,end,code,category,passage,note,coder,time,length,done,categories" _n
file write h "doc3,17,21,1,flag,Taxes,,TG,t,32,1,flag" _n
file close h
tx gold import using codes, frame(coded)
assert r(N) == 1
tx view text using again.html, codes(coded) noopen replace

display "PASS test_view"
