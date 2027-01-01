* tx finetune and tx explain: a task with a known answer. Needs a small bert-type model in GGUF (all-MiniLM-L6-v2,
* not in the repository): set TX_FINETUNE_GGUF to it, else the test is skipped.
args repo
clear all
set more off
local model : env TX_FINETUNE_GGUF
if `"`model'"' == "" {
    display "note: TX_FINETUNE_GGUF is not set; skipped"
    display "PASS test_explain"
    exit
}
sysdir set PLUS "`c(pwd)'/plus"
net install tx, from("`repo'") replace
net install txnn, from("`repo'") replace

* A task that the vectors of an untrained encoder keep poorly: find out from the word order who won, then whether
* that colour is one of five. Colour pairs are the groups held out.
clear
local colours red blue green yellow black white orange purple brown grey
set obs 90
generate int pair = _n
generate str10 a = ""
generate str10 b = ""
local r 0
forvalues i = 1/10 {
    forvalues j = 1/10 {
        if `i' == `j' continue
        local ++r
        quietly replace a = word("`colours'", `i') in `r'
        quietly replace b = word("`colours'", `j') in `r'
    }
}
expand 6
bysort pair: generate int form = _n
generate byte won = mod(form, 2)
generate str200 text = ""
replace text = "The " + a + " team beat the " + b + " team on Saturday." if form == 1
replace text = "The " + a + " team lost to the " + b + " team on Saturday." if form == 2
replace text = "In the final the " + a + " side defeated the " + b + " side." if form == 3
replace text = "In the final the " + a + " side was defeated by the " + b + " side." if form == 4
replace text = "Fans cheered as " + a + " won against " + b + " in extra time." if form == 5
replace text = "Fans groaned as " + a + " fell against " + b + " in extra time." if form == 6
* the class: was the winner one of five of the colours? The words say who won, the colour says which side it is on
generate str10 winner = cond(won, a, b)
replace won = inlist(winner, "red", "green", "black", "orange", "brown")
label define won 0 "other side" 1 "home side", replace
label values won won
generate id = _n
tx set text, id(id)

* head only (the encoder untouched), then all layers
tx finetune won, model(`"`model'"') saving(head) cluster(pair) layers(0) epochs(6) lrate(1e-4) generate(s0) frame(h0)
local acc0 = r(accuracy)
local f0 = r(f1)
local loss0 = r(loss)
timer on 1
tx finetune won, model(`"`model'"') saving(full) cluster(pair) epochs(6) lrate(1e-4) generate(used) frame(h1)
timer off 1
timer list
local acc1 = r(accuracy)
local loss1 = r(loss)
local f1 = r(f1)
local nvalid = r(N_valid)
display "held out, head only: `acc0' (F1 `f0');  fine-tuned: `acc1' (F1 `f1')"
assert `acc1' > .9 & `acc1' > `acc0' + .15
assert `loss1' < .5 * `loss0'
assert r(N_train) + r(N_valid) == _N
frame h1: assert _N == 6
* whole groups are on one side
bysort pair (used): assert used[1] == used[_N]
sort id
assert used == s0

* the saved model in tx classify: the same held-out results as reported (the parity of the two computations)
quietly checksum full.gguf
tx classify text, model(full.gguf) generate(p_) cpu
assert p_class != .
generate byte right = (p_class == won + 1) if used == 2
summarize right, meanonly
assert abs(r(mean) - `acc1') < 1e-6 & r(N) == `nvalid'
generate double nll = -ln(cond(won, p_home_side, p_other_side)) if used == 2
summarize nll, meanonly
display "loss: reported `loss1', from tx classify " r(mean)
assert abs(r(mean) - `loss1') < .002
* a less certain model, where the parity is a sharper test
tx classify text, model(head.gguf) generate(h_) cpu
generate double nll0 = -ln(cond(won, h_home_side, h_other_side)) if used == 2
summarize nll0, meanonly
display "head only: reported `loss0', from tx classify " r(mean)
assert abs(r(mean) - `loss0') < .005
* the graphics processor gives the same
tx classify text, model(full.gguf) generate(g_)
assert abs(g_home_side - p_home_side) < .01
assert `"`: label (p_class) 1'"' == "other_side"

* tx ppi knows which documents the model saw
generate hand = won if used == 2
generate machine = p_class == 2
char machine[tx_model] `: char p_class[tx_model]'
generate x = runiform()
capture noisily tx ppi logit machine x, gold(hand)
assert _rc == 459
* and lets codes through when the hand codes are of documents the model never saw
tx finetune won if pair <= 30, model(`"`model'"') saving(part) epochs(1) generate(inpart)
tx classify text, model(part.gguf) generate(q_)
generate fresh = won if pair > 30
generate machine2 = q_class == 2
char machine2[tx_model] `: char q_class[tx_model]'
tx ppi logit machine2 x, gold(fresh)
capture noisily tx ppi logit machine2 x, gold(won)
assert _rc == 459

* the same seed gives the same model
tx finetune won if pair <= 30, model(`"`model'"') saving(one) epochs(1) seed(7)
local l1 = r(loss)
tx finetune won if pair <= 30, model(`"`model'"') saving(two) epochs(1) seed(7)
assert abs(r(loss) - `l1') < 1e-4
* options
capture tx finetune won, model(`"`model'"') saving(full)
assert _rc == 602
capture tx finetune won, model(`"`model'"') saving(x) validation(1)
assert _rc == 198
capture tx finetune won, model(`"`model'"') saving(x) validation(0) cluster(pair)
assert _rc == 198
tx finetune won if pair <= 10, model(`"`model'"') saving(x) validation(0) epochs(1) layers(1) balance replace

* a known answer: one word decides the class
clear
set obs 240
set seed 11
generate byte refund = mod(_n, 2)
local filler "today monday parcel shop order letter friday again office please"
generate str200 text = ""
forvalues i = 1/6 {
    quietly replace text = text + word("`filler'", 1 + int(10 * runiform())) + " "
    quietly replace text = text + cond(refund, "refund ", "thanks ") if `i' == 1 + mod(int(_n / 2), 6)
}
generate id = _n
tx set text, id(id)
tx finetune refund, model(`"`model'"') saving(word) epochs(4) lrate(1e-4)
assert r(accuracy) > .95
foreach method in occlusion lime shapley {
    tx explain in 1/6, model(word.gguf) method(`method') frame(w_`method') class(2)
    frame w_`method' {
        generate double size = abs(weight)
        * odd documents hold "refund", which carries the class; the others hold "thanks" and no word of them does
        bysort obs (size): assert word == "refund" if _n == _N & mod(obs, 2)
        assert weight > .5 if word == "refund"
        assert abs(weight) < .1 if !mod(obs, 2)
        assert id == obs
    }
}
* Shapley values add up to the probability with every word less the probability with none
frame w_shapley {
    bysort obs (position): egen double total = total(weight)
    assert abs(total - (p - baseline)) < 1e-4
}
* occlusion against tx classify itself
tx classify text in 1, model(word.gguf) generate(c_)
generate str200 without = subinstr(text, word(text, 1) + " ", "", 1)
tx classify without in 1, model(word.gguf) generate(d_)
frame w_occlusion {
    assert abs(p - _frval(default, c_1, 1)) < 1e-4 if obs == 1
    assert abs(weight - (_frval(default, c_1, 1) - _frval(default, d_1, 1))) < 1e-3 if obs == 1 & position == 1
}
* the same seed, the same weights
tx explain in 1/2, model(word.gguf) method(lime) frame(again) class(2)
frame w_lime: sort obs position
frame again: assert word == _frval(w_lime, word, _n) & abs(weight - _frval(w_lime, weight, _n)) < 1e-4
* long documents, empty ones and options
replace text = 20 * text in 1
replace text = "" in 2
tx explain in 1/2, model(word.gguf) maxlength(16)
assert r(N) == 1 & r(N_truncated) == 1 & r(N_words) <= 14
capture tx explain, model(word.gguf) method(grad)
assert _rc == 198
capture tx explain, model(word.gguf) samples(5)
assert _rc == 198
capture tx explain in 1, model(word.gguf) class(nothing)
assert _rc == 198

* categories of your own
local nli : env TX_ZEROSHOT_GGUF
if `"`nli'"' != "" {
    replace text = "I want my money back for the broken kettle" in 3
    tx explain in 3, model(`"`nli'"') categories("a refund" "the weather") class("a refund") frame(z) method(shapley) samples(10)
    frame z {
        assert class == "a refund"
        generate double size = abs(weight)
        sort size
        list word weight
        assert inlist(word, "money", "back", "kettle", "broken") in L
    }
}
display "PASS test_explain"
