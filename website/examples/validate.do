*@ load
import delimited using messages.csv, clear varnames(1) encoding(utf-8)
tx set message, id(id)
list id premium months message in 1/6, noobs
*@ machine
type complaint.csv
tx dict using complaint.csv, generate(hits_)
generate byte machine = hits_complaint > 0
*@ gold
tx gold sample, n(300) generate(gold) seed(1)
list id gold gold_p in 1/8, noobs sep(0)
*@ codepage
tx gold code using coding.html if gold, categories(complaint other) coder(anna) noopen replace
*@ tocode
preserve
keep if gold
keep id message
generate hand = .
export excel using to_code.xlsx, firstrow(variables) replace
restore
*@ handsim
* HERE YOU WOULD: open to_code.xlsx, type 1 (complaint) or 0 in column "hand", save, and merge it back:
*     preserve
*     import excel using to_code.xlsx, firstrow clear
*     save coded, replace
*     restore
*     merge 1:1 id using coded, keepusing(hand) nogenerate
* The data here are simulated, so we know the right answers and fill them in for the sample only.
generate byte hand = truth if gold
*@ validate
tx validate machine hand if gold, probability(gold_p)
*@ byg
tx validate machine hand if gold & premium == 0
tx validate machine hand if gold & premium == 1
*@ naive
regress machine premium months, vce(robust)
*@ dsl
tx dsl regress machine premium months, gold(hand)
*@ ppi
tx ppi regress machine premium months, gold(hand) nocompare
*@ truth
* only possible because the data are simulated: the regression on the true codes of all 2,000 messages
regress truth premium months, vce(robust)
*@ logit
tx dsl logit machine premium months, gold(hand) nocompare
margins, dydx(premium)
