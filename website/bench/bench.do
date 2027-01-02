* run in an empty folder:  stata -b do bench.do <repo> <folder with topics.csv> <threads: 1 or 8>
args repo data threads
clear all
set more off
set processors `threads'
adopath ++ "`repo'/ado"
adopath ++ "`repo'/plugins/macos"
import delimited using bench.csv, clear varnames(1) encoding(utf-8) bindquotes(strict)
tx set body, id(docid)
quietly tx version
program define t
    gettoken key 0 : 0
    forvalues r = 1/3 {
        timer clear 1
        timer on 1
        quietly `0'
        timer off 1
        quietly timer list 1
        display "TIME `key' " r(t1)
    }
end
t dtm tx dtm, name(m) replace
t dtmstem tx dtm, name(s) stopwords(english) stem replace
t dict tx dict using "`data'/topics.csv", generate(d_) replace
t flesch tx stats, flesch replace
t keyness tx keyness, dtm(m) by(grp) target(1) top(10)
t sim tx sim, dtm(m) to("d1") generate(sm) replace
t token tx token, name(w) replace
t kwic tx kwic "liberty", tokens(w) top(10)
keep in 1/2000
t sentiment tx sentiment, whole replace
keep docid sent_compound
export delimited using tx_sent.csv, replace
exit, clear STATA
