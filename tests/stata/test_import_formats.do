* tx import: web pages, Rich Text, OpenDocument and EPUB
args repo
clear all
set more off
sysdir set PLUS "`c(pwd)'/plus"
net install tx, from("`repo'") replace

capture mkdir docs
file open h using docs/page.html, write replace
file write h "<html><head><title>T</title><style>p {x: 1}</style></head><body><!-- no -->" _n
file write h "<h1>Head</h1><p>Fish &amp; chips,   <b>hot</b>&nbsp;and &#8220;good&#8221;.</p><script>var a = '<p>';</script>" _n
file write h "<ul><li>one</li><li>two</li></ul></body></html>"
file close h
file open h using docs/letter.rtf, write replace
file write h "{\rtf1\ansi{\fonttbl{\f0 Times;}}{\*\generator x;}\f0 Caf\'e9 \u8212?and \{braces\}\par Second line.\par}"
file close h
tx import "docs", pattern("*") clear
assert r(N) == 2 & r(N_failed) == 0
sort filename
assert text[1] == "Café —and {braces}" + char(10) + "Second line."
assert text[2] == "T" + char(10) + "Head" + char(10) + char(10) + "Fish & chips, hot and “good”." + char(10) + char(10) + "one" + char(10) + "two"

* an OpenDocument text and a book, zipped here
capture mkdir odt
capture mkdir books
local here `"`c(pwd)'"'
cd odt
file open h using content.xml, write replace
file write h `"<?xml version="1.0"?><office:document-content><office:body><office:text><text:h>Title</text:h><text:p>a<text:s text:c="2"/>b<text:tab/>c &amp; d<text:note><text:p>foot</text:p></text:note></text:p><text:p/></office:text></office:body></office:document-content>"'
file close h
quietly zipfile content.xml, saving(../books/note.zip, replace)
cd `"`here'"'
capture mkdir epub
cd epub
capture mkdir META-INF
capture mkdir OPS
file open h using META-INF/container.xml, write replace
file write h `"<?xml version="1.0"?><container><rootfiles><rootfile full-path="OPS/book.opf"/></rootfiles></container>"'
file close h
file open h using OPS/book.opf, write replace
file write h `"<?xml version="1.0"?><package><manifest><item id="b" href="two.xhtml"/><item id="a" href="one.xhtml"/></manifest><spine><itemref idref="a"/><itemref idref="b"/></spine></package>"'
file close h
file open h using OPS/one.xhtml, write replace
file write h "<html><body><p>First chapter.</p></body></html>"
file close h
file open h using OPS/two.xhtml, write replace
file write h "<html><body><p>Second chapter.</p></body></html>"
file close h
quietly zipfile META-INF OPS, saving(../books/novel.zip, replace)
cd `"`here'"'
copy books/note.zip books/note.odt, replace
copy books/novel.zip books/novel.epub, replace
tx import "books", pattern("*.odt") clear
assert text[1] == "Title" + char(10) + "a  b" + char(9) + "c & d"
tx import "books", pattern("*.epub") clear
assert text[1] == "First chapter." + char(10) + char(10) + "Second chapter."
display "PASS test_import_formats"
