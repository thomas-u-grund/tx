// tx gleanly: the wrapper around the gleanly package, on a made-up answer
// run: stata -b do tests/stata/test_gleanly.do "<repo>" (the gleanly package in <repo>/../gleanly/stata or in GLEANLY_PATH)
args repo
clear all
set more off
local gly : environment GLEANLY_PATH
if "`gly'" == "" local gly "`repo'/../gleanly/stata"
local platform = cond(c(os) == "Windows", "windows", cond(c(os) == "MacOSX" | strpos(c(machine_type), "Mac") == 1, "macos", "linux"))
adopath ++ "`repo'/ado"
adopath ++ "`repo'/plugins/`platform'"
capture which gleanly
if _rc {
    capture noisily tx gleanly federalregister, latest clear
    assert _rc == 199
}
* a lone copy of tx has no gleanly beside it: only the message above can be tested
capture confirm file "`gly'/stata.toc"
if _rc {
    display "gleanly is not beside tx: the rest is skipped"
    display "PASS test_gleanly"
    exit
}
adopath ++ "`gly'"
foreach p in macos unix windows {
    adopath ++ "`gly'/lib/plugins/`p'"
}
global GLY_CONFIG "`c(pwd)'/no_keys.txt"
global GLY_MOCK "`gly'/tests/data/federalregister"

tx gleanly federalregister, latest pause(0) clear
assert r(N) == 1 & author[1] == "EPA"
assert "`: char _dta[tx_text]'" == "text" & "`: char _dta[tx_id]'" == "id"
tx token, name(t) replace

// data in memory are not thrown away, and errors come through
gen x = 1
capture noisily tx gleanly federalregister, latest pause(0)
assert _rc == 4
capture noisily tx gleanly nosuchsource, latest clear
assert _rc == 198

display "PASS test_gleanly"
