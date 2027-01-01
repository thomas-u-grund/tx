* tx classify, categories(): against Hugging Face transformers 5.27.1 with MoritzLaurer/roberta-base-zeroshot-v2.0-c.
* The model is 250 MB and not in the repository: set TX_ZEROSHOT_GGUF to its GGUF file, else the test is skipped.
args repo
clear all
set more off
local model : env TX_ZEROSHOT_GGUF
if `"`model'"' == "" {
    display "note: TX_ZEROSHOT_GGUF is not set; skipped"
    display "PASS test_zeroshot"
    exit
}
sysdir set PLUS "`c(pwd)'/plus"
net install tx, from("`repo'") replace
net install txnn, from("`repo'") replace

input str80 speech double(one1 one2 one3 many1 many2 many3)
"The government will cut taxes on small businesses next year." 0.91979623 0.04316285 0.03704095 0.65479088 0.00392732 0.00285409
"Our troops fought bravely and peace must now be secured abroad." 0.00468465 0.99019355 0.00512182 0.00134423 0.98857808 0.00162564
"Every child deserves a good school and a well paid teacher." 0.02105942 0.00484306 0.97409749 0.04206755 0.00240491 0.99337488
end
generate id = _n
tx set speech, id(id)
local c `""the economy" "war and peace" "education""'
foreach cpu in "" "cpu" {
    tx classify speech, model(`"`model'"') generate(p_) categories(`c') `cpu' replace
    tx classify speech, model(`"`model'"') generate(m_) categories(`c') multiple `cpu' replace
    local j 0
    foreach name in the_economy war_and_peace education {
        local ++j
        assert abs(p_`name' - one`j') < .001
        assert abs(m_`name' - many`j') < .001
    }
    assert p_class == _n
}
assert `"`: label (p_class) 2'"' == "war and peace"
* one category is enough with multiple: the same probability as among three
tx classify speech, model(`"`model'"') generate(s_) categories("the economy") multiple
assert abs(s_the_economy - many1) < .001
assert s_class == 1
capture tx classify speech, model(`"`model'"') generate(q_)
assert _rc == 198
capture tx classify speech, model(`"`model'"') generate(q_) categories("economy")
assert _rc == 198
capture tx classify speech, model(`"`model'"') generate(q_) categories("economy" "sport") template("no braces")
assert _rc == 198
* truncation(): a text too long for the model is cut with a warning, refused, or cut silently
replace speech = 5 * (speech + " ") in 1
capture noisily tx classify speech, model(`"`model'"') generate(t_) categories("the economy" "education") maxlength(32) truncation(error)
assert _rc == 498
capture confirm variable t_class
assert _rc == 111
capture noisily tx classify speech, model(`"`model'"') generate(t_) categories("the economy" "education") truncation(never)
assert _rc == 198
tx classify speech, model(`"`model'"') generate(t_) categories("the economy" "education") maxlength(32)
assert r(N_truncated) > 0
tx classify speech, model(`"`model'"') generate(t_) categories("the economy" "education") maxlength(32) truncation(allow) replace
assert r(N_truncated) > 0
tx classify speech, model(`"`model'"') generate(t_) categories("the economy" "education") truncation(error) replace
assert r(N_truncated) == 0
display "PASS test_zeroshot"
