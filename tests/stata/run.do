* Run one test and always quit: Stata 17 BE in batch mode on macOS can otherwise stay open.
* From an empty scratch folder:  stata-mp -b do <repo>/tests/stata/run.do <repo> <test name>
args repo name
capture noisily do "`repo'/tests/stata/`name'.do" "`repo'"
if _rc display "FAIL `name' r(" _rc ")"
exit, clear STATA
