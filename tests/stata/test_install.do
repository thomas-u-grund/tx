* Install into a throwaway PLUS folder and load the plugin.
* Run from an empty scratch folder:  stata-mp -b do <repo>/tests/stata/run.do <repo> test_install
args repo
clear all
set more off
sysdir set PLUS "`c(pwd)'/plus"
net install tx, from("`repo'") replace
net install txhelp, from("`repo'") replace
which tx
findfile tx.sthlp
findfile tx_train.sthlp

which tx
tx version
return list
assert "`r(version)'" == "0.9.0"
assert r(protocol) == 17
assert r(threads) >= 1

* a second call reuses the loaded plugin
tx version

capture noisily tx nonsense
assert _rc == 199
capture noisily tx
assert _rc == 198

display "PASS test_install"