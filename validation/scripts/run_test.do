* one test of tests/stata, with the example data taken from the repository (nothing is fetched)
args repo name
global TX_WEBUSE "`repo'/txdata"
capture noisily do "`repo'/tests/stata/`name'.do" "`repo'"
if _rc display "VALIDATION-FAIL `name' r(" _rc ")"
else display "VALIDATION-PASS `name'"
exit, clear STATA
