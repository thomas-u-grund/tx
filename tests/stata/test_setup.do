* tx setup, download: the list of models, a download from a local file address, continuing and failing, and
* provider(huggingface) without sending anything. Nothing goes over the network.
* The download part needs a small model: ../tx-dist/test-models/minilm.gguf or TX_TEST_MODEL; else it is skipped.
args repo
clear all
set more off
local here "`c(pwd)'"
sysdir set PLUS "`here'/plus"
mkdir "`here'/personal"
sysdir set PERSONAL "`here'/personal/"
net install tx, from("`repo'") replace
net install txnn, from("`repo'") replace
net install txllm, from("`repo'") replace
global TX_MODELS "`here'/my models"
global TX_CATALOG
global TX_HF_BASE

* the list that ships: unique names, pinned revisions, checksums, licences that allow commercial use
import delimited using "`repo'/ado/tx_models.csv", clear varnames(1) stringcols(_all) bindquotes(strict) encoding(utf-8)
assert _N >= 1
isid name
assert ustrregexm(name, "^[a-z][a-z0-9_]*$")
assert ustrregexm(revision, "^[0-9a-f]{40}$")
assert ustrregexm(sha256, "^[0-9a-f]{64}$")
assert inlist(licence, "mit", "apache-2.0")
assert inlist(task, "embedding", "zeroshot", "classify")
assert real(size) > 0 & ustrregexm(file, "\.gguf$")
local n = _N
tx setup
assert `: word count `r(available)'' == `n' & "`r(models)'" == ""

* Hugging Face for tx llm: a dry run, and no key to be found
clear
set obs 1
generate str20 text = "a good day"
file open f using codebook.txt, write replace
file write f "Say whether the text is positive." _n
file close f
tx llm code text, provider(huggingface) model(org/model) codebook(codebook.txt) categories(yes no) dryrun
assert r(N_to_send) == 1
capture noisily tx llm code text, provider(huggingface) model(org/model) codebook(codebook.txt) categories(yes no) ///
    generate(x) keyenv(TX_NO_SUCH_VARIABLE)
assert _rc == 498
confirm new variable x

local model : env TX_TEST_MODEL
if `"`model'"' == "" local model "`repo'/../tx-dist/test-models/minilm.gguf"
capture confirm file `"`model'"'
if _rc {
    display "note: no small model; downloads are not tested"
    display "PASS test_setup"
    exit
}

* a hub of our own: hub/repo/resolve/revision/file
local rev = 40 * "a"
foreach d in hub hub/org hub/org/mini hub/org/mini/resolve hub/org/mini/resolve/`rev' {
    mkdir "`d'"
}
copy `"`model'"' "hub/org/mini/resolve/`rev'/mini.gguf"
shell shasum -a 256 "hub/org/mini/resolve/`rev'/mini.gguf" > sum.txt
file open f using sum.txt, read
file read f line
file close f
local sha = substr(`"`line'"', 1, 64)
shell wc -c < "hub/org/mini/resolve/`rev'/mini.gguf" > size.txt
file open f using size.txt, read
file read f line
file close f
local size = strtrim(`"`line'"')
local bad = 64 * "0"
local longer = `size' + 10

file open f using list.csv, write replace
file write f "name,task,languages,size,licence,repo,file,revision,sha256,original,purpose,note" _n
foreach row in "mini embedding `size' mini.gguf `sha'" "wrongsum embedding `size' mini.gguf `bad'" ///
    "missing embedding `size' none.gguf `sha'" "short embedding `longer' mini.gguf `sha'" "wrongtask zeroshot `size' mini.gguf `sha'" {
    tokenize `row'
    file write f `"`1',`2',English,`3',apache-2.0,org/mini,`4',`rev',`5',org/original,"A test, with a comma","A note: ""quoted""""' _n
}
file close f
global TX_CATALOG "`here'/list.csv"
global TX_HF_BASE "file://`here'/hub"

capture tx setup nothing, download
assert _rc == 198
capture tx setup mini, download remove
assert _rc == 198

tx setup mini, download
assert r(n_embd) == 384 & "`r(model)'" == "mini"
confirm file "$TX_MODELS/mini.gguf"
capture confirm file "$TX_MODELS/mini.gguf.part"
assert _rc
tx setup
assert "`r(models)'" == "mini"
* a second time there is nothing to do; another file of that name is not overwritten without replace
tx setup mini, download
tx setup mini, download replace
assert r(n_embd) == 384
tx setup mini, remove

* an interrupted download is continued
shell head -c 1000000 "hub/org/mini/resolve/`rev'/mini.gguf" > "my models/mini.gguf.part"
tx setup mini, download
assert r(n_embd) == 384
tx setup mini, remove
* and what was there is really used: a damaged beginning is found out by the checksum
shell head -c 1000000 /dev/zero > "my models/mini.gguf.part"
capture noisily tx setup mini, download
assert _rc == 9
capture confirm file "$TX_MODELS/mini.gguf.part"
assert _rc
capture confirm file "$TX_MODELS/mini.gguf"
assert _rc

* failures leave nothing installed
capture noisily tx setup wrongsum, download
assert _rc == 9
capture noisily tx setup missing, download
assert _rc == 631
capture noisily tx setup wrongtask, download
assert _rc == 498
foreach name in wrongsum missing wrongtask {
    capture confirm file "$TX_MODELS/`name'.gguf"
    assert _rc
    capture confirm file "$TX_MODELS/`name'.gguf.part"
    assert _rc
}
* less than listed arrives: kept for the next run
capture noisily tx setup short, download
assert _rc == 631
confirm file "$TX_MODELS/short.gguf.part"
capture confirm file "$TX_MODELS/short.gguf"
assert _rc

* a file installed from disk under a listed name
copy codebook.txt "$TX_MODELS/mini.gguf"
capture noisily tx setup mini, download
assert _rc == 602
tx setup mini, download replace
assert r(n_embd) == 384

global TX_MODELS
global TX_CATALOG
global TX_HF_BASE
display "PASS test_setup"
