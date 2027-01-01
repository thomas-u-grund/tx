* reading PDF files (package txpdf). The test PDF (tests/data/pdf) was made with macOS's cupsfilter.
args repo
clear all
set more off
if c(os) != "Windows" & !(c(os) == "MacOSX" | strpos(c(machine_type), "Mac") == 1) {
    display "note: there is no PDF plugin for this computer; skipped"
    display "PASS test_pdf"
    exit
}
sysdir set PLUS "`c(pwd)'/plus"
net install tx, from("`repo'") replace

mkdir docs
copy "`repo'/tests/data/pdf/one.pdf" docs/one.pdf
tempname f
file open `f' using docs/two.pdf, write replace
file write `f' "this is not a pdf"
file close `f'
capture tx import "docs", pattern("*.pdf") clear
assert _rc == 601
net install txpdf, from("`repo'") replace
tx import "docs", pattern("*.pdf") clear
assert r(N) == 2 & r(N_failed) == 1
sort filename
assert strpos(text[1], "Hello from a PDF.") & strpos(text[1], "close the library.")
assert text[2] == ""
display "PASS test_pdf"
