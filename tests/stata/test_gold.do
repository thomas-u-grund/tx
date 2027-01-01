* tx gold: the coding page, and reading back what it saves (the rows below are the page's own output)
args repo
clear all
set more off
sysdir set PLUS "`c(pwd)'/plus"
net install tx, from("`repo'") replace

set obs 4
generate key = "doc" + string(_n)
generate strL text = ""
replace text = "We the people, against the elite." in 1
replace text = `"Quote " backslash \ </script><b>bold</b> end"' in 2
replace text = "Second line" + char(10) + "third, with, commas" in 3
replace text = "Ünïcode café €" in 4
generate year = 2000 + _n
tx set text, id(key)

tx gold code using coding.html, categories(populist other) show(year) coder(TG) noopen replace
assert r(N) == 4
confirm file coding.html
capture noisily tx gold code using coding.html, categories(populist other) noopen
assert _rc == 602
capture noisily tx gold code using x.html, categories(one) noopen
assert _rc == 198
tx gold code using some.html if year > 2002, categories(a b c) noopen replace
assert r(N) == 2

file open h using codes.csv, write replace
file write h "id,code,category,note,coder,time,length,categories" _n
foreach row in `""doc1","1","populist","","TG","t","33","populist other""' ///
    `""doc2","1","populist","","TG","t","44","populist other""' ///
    `""doc3","2","other","odd, """"quoted"""" note","TG","t","31","populist other""' {
    file write h `"`row'"' _n
}
file close h

tx gold import using codes, generate(hand)
assert r(N) == 3
assert hand[1] == 1 & hand[2] == 1 & hand[3] == 2 & missing(hand[4])
assert "`: label (hand) 2'" == "other"
assert hand_note[3] == `"odd, "quoted" note"'
capture noisily tx gold import using codes.csv, generate(hand)
assert _rc == 110
tx gold import using codes.csv, generate(hand) replace
assert hand[3] == 2

* the codes compare with a machine's
generate auto = cond(_n <= 2, 1, 2)
tx validate auto hand
assert r(agreement) == 1

* changed text, unknown document, another file
replace text = text + " more" in 1
capture noisily tx gold import using codes.csv, generate(h2)
assert _rc == 459
capture confirm variable h2
assert _rc == 111
replace text = "We the people, against the elite." in 1
replace key = "other" in 3
capture noisily tx gold import using codes.csv, generate(h2)
assert _rc == 459
file open h using bad.csv, write replace
file write h "a,b" _n "1,2" _n
file close h
capture noisily tx gold import using bad.csv, generate(h2)
assert _rc == 459
capture noisily tx gold import using no_such_file.csv, generate(h2)
assert _rc == 601
capture noisily tx gold nothing
assert _rc == 198

tx gold sample, n(2) generate(g) seed(1)
assert r(n) == 2

* an existing variable of notes is not overwritten without replace
generate str5 h5_note = "mine"
capture noisily tx gold import using codes.csv, generate(h5)
assert _rc == 110
assert h5_note == "mine"
capture confirm variable h5, exact
assert _rc == 111


* passages: a file as the page saves it, the refusals, and agreement word by word
tx gold code using passages.html, categories(people elite) passages coder(anna) noopen replace
confirm file passages.html
clear
set obs 3
generate key = "doc" + string(_n)
generate strL text = ""
replace text = "We the people — café 😀 against the corrupt elite." + char(10) + "Second " + char(34) + "line" + char(34) + " here." in 1
replace text = "Nothing to see in this one." in 2
replace text = "Taxes must fall, said the minister." in 3
tx set text, id(key)
tempname h
file open `h' using anna.csv, write text replace
file write `h' "id,start,end,code,category,passage,note,coder,time,length,done,categories" _n
file write `h' `"doc1,8,13,1,people,people,,anna,t,69,1,people elite"' _n
file write `h' `"doc1,36,49,2,elite,corrupt elite.,,anna,t,69,1,people elite"' _n
file write `h' `"doc1,58,63,1,people,"""line""",,anna,t,69,1,people elite"' _n
file write `h' `"doc2,,,,,,,anna,t,27,1,people elite"' _n
file write `h' `"doc3,1,5,2,elite,Taxes,,anna,t,35,0,people elite"' _n
file close `h'
tempname h
file open `h' using ben.csv, write text replace
file write `h' "id,start,end,code,category,passage,note,coder,time,length,done,categories" _n
file write `h' `"doc1,4,13,1,people,the people,,ben,t,69,1,people elite"' _n
file write `h' `"doc1,44,49,2,elite,elite.,,ben,t,69,1,people elite"' _n
file write `h' `"doc2,,,,,,,ben,t,27,1,people elite"' _n
file write `h' `"doc3,,,,,,,ben,t,35,1,people elite"' _n
file close `h'
capture noisily tx gold import using anna.csv, generate(x)
assert _rc == 198
capture noisily tx gold import using anna.csv
assert _rc == 198
tx gold import using anna.csv, frame(anna)
assert r(N) == 4 & r(N_docs) == 2
frame anna {
    assert _N == 5
    assert passage[3] == char(34) + "line" + char(34) & missing(code[4])
    assert "`: label (code) 2'" == "elite"
}
capture tx gold import using ben.csv, frame(anna)
assert _rc == 110
tx gold import using ben.csv, frame(ben)
tx gold words anna ben, frame(u)
assert r(N) == 19
frame u {
    assert docid != "doc3"
    assert anna == 1 & ben == 1 if text == "people"
    assert anna == 0 & ben == 1 if docid == "doc1" & word == 2
    assert anna == 2 & ben == 2 if text == "elite."
    assert anna == 1 & ben == 0 if word == 12
    assert anna == 0 & ben == 0 if docid == "doc2"
    tx validate anna ben
    assert abs(r(agreement) - 16 / 19) < 1e-8
}
tx gold words anna, frame(u) replace
capture tx gold words anna anna, frame(u2)
assert _rc == 198
capture tx gold words anna default, frame(u2)
assert _rc == 459
* a passage that is no longer where it was
replace text = subinstr(text, "people", "persons", 1) in 1
capture noisily tx gold import using anna.csv, frame(a2)
assert _rc == 459
replace text = subinstr(text, "persons", "PEOPLE", 1) in 1
capture noisily tx gold import using anna.csv, frame(a2)
assert _rc == 459

display "PASS test_gold"
