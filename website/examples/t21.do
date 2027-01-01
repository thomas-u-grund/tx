*@ collect
tx gleanly petitions, search(housing) limit(300) clear
save petitions_raw, replace
*@ look
describe
rename likes signatures
generate year = year(dofc(date))
summarize signatures, detail
tabulate year
*@ read
gsort -signatures
list title signatures in 1/8, noobs string(75)
*@ relevant
* the search matched more than we meant: how many petitions use a housing word?
tx set text, id(id)
tx find "housing" "rent" "rents" "renter*" "tenan*" "landlord*" "homes" "homeless*" "mortgage*", generate(onhousing)
tabulate onhousing
list title if !onhousing in 1/5, noobs string(75)
keep if onhousing
*@ dtm
tx dtm, name(m) stopwords(english) numbers(drop) mindocfreq(5) drop(government parliament petition uk people house believe think want can)
tx freq, dtm(m) top(12)
*@ cloud
tx plot cloud, dtm(m)
graph export t21-cloud.svg, replace
*@ topics
tx lda, dtm(m) k(6) method(gibbs) alpha(0.1) seed(1) generate(topic) frame(words) replace
frame words: list topic rank prob frex if rank <= 6, noobs sepby(topic)
*@ docs
gsort -topic1
list title topic1 in 1/3, noobs string(75)
*@ signatures
egen double most = rowmax(topic1-topic6)
generate maintopic = .
forvalues k = 1/6 {
    replace maintopic = `k' if topic`k' == most & missing(maintopic)
}
generate lsign = ln(signatures)
table maintopic, statistic(count signatures) statistic(median signatures) nformat(%9.0fc)
regress lsign i.maintopic, vce(robust)
*@ graph
graph box signatures, over(maintopic) yscale(log) ylabel(100 1000 10000 100000, format(%9.0fc)) ytitle("signatures (log scale)")
graph export t21-box.svg, replace
*@ again
save petitions_housing, replace
export delimited id date title signatures maintopic url using petitions_housing.csv, replace
