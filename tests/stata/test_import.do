* tx import: JSON and Word.
args repo
clear all
set more off
sysdir set PLUS "`c(pwd)'/plus"
net install tx, from("`repo'") replace

tempname f
file open `f' using data.jsonl, write replace text
file write `f' `"{"id": 1, "text": "She said \"no\",\nthen left.", "stars": 4.5, "tags": ["a","b"], "ok": true}"' _n
file write `f' _n
file write `f' `"{"id": 2, "text": "café, done", "stars": null}"' _n
file close `f'
tx import data.jsonl, clear
assert r(N) == 2 & _N == 2
assert id == _n
assert text == "She said " + char(34) + "no" + char(34) + "," + char(10) + "then left." in 1
assert text == "café, done" in 2
assert stars == 4.5 in 1
assert missing(stars[2]) & ok == 1 in 1
assert tags == "[" + char(34) + "a" + char(34) + "," + char(34) + "b" + char(34) + "]" in 1

* long identifiers and leading zeros survive; numbers that a double holds as written are numbers
file open `f' using ids.jsonl, write replace text
file write `f' `"{"id": 1234567890123456789, "zip": "007", "n": 9007199254740992, "m": 9007199254740993, "x": 0.5, "y": -3}"' _n
file write `f' `"{"id": 1234567890123456788, "zip": "010", "n": 12, "m": 1, "x": 1.25e2, "y": null}"' _n
file close `f'
tx import ids.jsonl, clear
assert id == "1234567890123456789" in 1
assert id == "1234567890123456788" in 2
assert zip == cond(_n == 1, "007", "010")
assert n == cond(_n == 1, 9007199254740992, 12)
assert m == "9007199254740993" in 1
assert x == cond(_n == 1, .5, 125)
assert y[1] == -3 & missing(y[2])
file open `f' using ids.xml, write replace text
file write `f' "<c><d><id>000123456789012345678</id><v>4</v></d><d><id>2</id><v>5</v></d></c>" _n
file close `f'
tx import ids.xml, clear
assert id == cond(_n == 1, "000123456789012345678", "2")
assert v[1] == 4

file open `f' using bad.jsonl, write replace text
file write `f' `"{"a": 1}"' _n "not json" _n
file close `f'
capture noisily tx import bad.jsonl, clear
assert _rc == 610

mkdir word
mkdir docs
file open `f' using word/document.xml, write replace text
file write `f' `"<?xml version="1.0"?><w:document><w:body><w:p><w:pPr><w:tabs><w:tab w:val="left" w:pos="1"/></w:tabs></w:pPr>"'
file write `f' `"<w:r><w:t>Fish &amp; chips</w:t></w:r><w:r><w:tab/><w:t xml:space="preserve"> cost &#163;5.</w:t></w:r></w:p>"'
file write `f' `"<w:p><w:del><w:r><w:delText>gone</w:delText></w:r></w:del><w:r><w:t>Second</w:t><w:br/><w:t>line</w:t></w:r></w:p></w:body></w:document>"'
file close `f'
zipfile word, saving(docs/one.zip, replace)
copy docs/one.zip docs/one.docx
erase docs/one.zip
file open `f' using docs/two.txt, write replace text
file write `f' "plain text"
file close `f'
file open `f' using docs/broken.docx, write replace text
file write `f' "not a zip file"
file close `f'
tx import docs, pattern("*") clear
assert _N == 3 & r(N_failed) == 1
sort filename
assert filename == "one.docx" & text == "Fish & chips" + char(9) + " cost £5." + char(10) + "Second" + char(10) + "line" in 2
assert text == "" in 1
assert text == "plain text" in 3

file open `f' using a.xml, write replace text
file write `f' `"<?xml version="1.0"?><!-- a comment --><corpus><meta>x</meta>"' _n
file write `f' `"<doc id="1"><author><name>Ann</name></author><text>Fish &amp; chips say "hi" &lt;now&gt;</text><tag>a</tag><tag>b</tag></doc>"' _n
file write `f' `"<doc id="2" lang='en'><text><![CDATA[1 < 2]]></text><empty/></doc></corpus>"' _n
file close `f'
tx import a.xml, clear
assert r(N) == 2 & id == _n
assert text == "Fish & chips say " + char(34) + "hi" + char(34) + " <now>" in 1
assert text == "1 < 2" in 2
assert authorname == "Ann" & tag == "a; b" in 1
assert lang == "en" in 2
tx import a.xml, record(tag) clear
assert _N == 2 & text == "a" in 1
capture noisily tx import a.xml, record(nothing) clear
assert _rc == 610

display "PASS test_import"
