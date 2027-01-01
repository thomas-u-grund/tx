* tx import with character recognition: a picture and a scanned PDF made here (macOS: sips wraps the picture)
args repo
clear all
adopath ++ "`repo'/ado"
adopath ++ "`repo'/plugins/macos"
adopath ++ "`repo'/models"
set more off
if !(c(os) == "MacOSX" | strpos(c(machine_type), "Mac") == 1) | !strpos(c(machine_type), "Silicon") {
    display "note: there is no OCR plugin for this computer; skipped"
    capture tx import ".", pattern("*.png") ocr clear
    assert _rc == 601 | _rc == 199
    display "PASS test_ocr"
    exit
}

capture erase scans
mkdir scans
twoway scatteri 0 0, msymbol(none) ///
    text(8 5 "The committee approved the annual budget.", size(large)) ///
    text(6 5 "Schools will receive more money next year.", size(large)) ///
    text(4 5 "Residents complained about the noise.", size(large)) ///
    xscale(off range(0 10)) yscale(off range(0 10)) xlabel(0 10) ylabel(0 10, nogrid) ///
    plotregion(style(none)) graphregion(color(white)) legend(off)
graph export "scans/page.png", width(2000) replace
shell sips -s format pdf scans/page.png --out scans/scan.pdf >/dev/null

capture noisily tx import "scans", pattern("*.png") clear
assert _rc == 198
foreach kind in png pdf {
    tx import "scans", pattern("*.`kind'") ocr clear
    assert _N == 1 & r(N_ocr) == 1 & r(N_failed) == 0
    assert strpos(text, "committee approved the annual budget")
    assert strpos(text, "Schools will receive more money next year")
    assert strpos(text, "Residents complained about the noise")
}
* a scanned PDF has no text of its own
tx import "scans", pattern("*.pdf") clear
assert strtrim(text) == ""
tx import "scans", pattern("*.pdf") ocrall clear
assert strpos(text, "annual budget")

* a broken file is counted, not fatal
file open h using "scans/bad.jpg", write text replace
file write h "not a picture"
file close h
tx import "scans", pattern("*.jpg") ocr clear
assert r(N_failed) == 1 & text == ""

display "PASS test_ocr"
