* tx install: one command for everything
args repo
clear all
set more off
sysdir set PLUS "`c(pwd)'/plus"
net install tx, from("`repo'") replace
// never the profile.do of whoever runs the test
global TX_PROFILE "`c(pwd)'/profile.do"

* without from() the source of tx is used
tx install
local expected tx txhelp txmenu txnn txllm txen txpdf txocr txdata gleanly
local without
local mac = (c(os) == "MacOSX" | strpos(c(machine_type), "Mac") == 1)
if !`mac' local without txpdf txocr
if c(os) == "Windows" local without txocr
if `mac' & !strpos(c(machine_type), "Silicon") local without txnn txocr
* a lone copy of tx has no gleanly beside it, and it is then left out
capture confirm file "`repo'/../gleanly/stata/stata.toc"
local alone = _rc != 0
if `alone' local without `without' gleanly
local expected : list expected - without
assert "`r(installed)'" == "`expected'"
assert "`r(failed)'" == ""
local left `r(unavailable)'
local g gleanly
if `alone' local without : list without - g
assert `: list left === without'
if `alone' local without `without' gleanly
// gleanly comes from the repository beside that of tx, on disk or on GitHub
findfile tx_install.ado
local installed_ado "`r(fn)'"
program drop tx_install
run "`installed_ado'"
_tx_gleanly_place "`repo'"
assert "`r(place)'" == "`repo'/../gleanly/stata"
_tx_gleanly_place "https://txcommands.org/net/"
assert "`r(place)'" == "https://raw.githubusercontent.com/thomas-u-grund/gleanly/main/stata"
_tx_gleanly_place "https://raw.githubusercontent.com/thomas-u-grund/tx/develop/"
assert "`r(place)'" == "https://raw.githubusercontent.com/thomas-u-grund/gleanly/develop/stata"
_tx_gleanly_place "https://github.com/thomas-u-grund/tx/raw/main"
assert "`r(place)'" == "https://github.com/thomas-u-grund/gleanly/raw/main/stata"
tx webuse inaugural, clear
assert _N == 60
// an older tx_dir held in memory is replaced without discard, and estimation results stay
tx version
file open f using "`c(pwd)'/plus/t/tx_dir.ado", write text replace
file write f "program define tx_dir, rclass" _n "    return local stale yes" _n "end" _n
file close f
tx dir
assert "`r(stale)'" == "yes"
quietly regress year year
tx install, from("`repo'")
assert "`r(failed)'" == ""
assert e(cmd) == "regress"
tx dir
assert "`r(stale)'" == ""

// the menu line is in the profile once, also after installing twice; nomenu leaves it alone
file open f using "`c(pwd)'/profile.do", read text
local n 0
file read f line
while r(eof) == 0 {
    if strtrim(`"`macval(line)'"') == "capture noisily tx menu" local ++n
    file read f line
}
file close f
assert `n' == 1
global TX_PROFILE "`c(pwd)'/other.do"
tx install, from("`repo'") nomenu
capture confirm file other.do
assert _rc == 601
if !strpos(" `without' ", " txllm ") which tx_llm
if !strpos(" `without' ", " gleanly ") which gleanly
capture noisily tx install, from("`repo'/nowhere")
assert _rc == 601
display "PASS test_tx_install"
