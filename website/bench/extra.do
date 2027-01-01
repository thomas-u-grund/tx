* run in an empty folder:  stata -b do extra.do <repo> <folder with inaugural.csv and topics.csv>
args repo data
clear all
adopath ++ "`repo'/ado"
adopath ++ "`repo'/plugins/macos"
import delimited using bench.csv, clear varnames(1) encoding(utf-8) bindquotes(strict)
tx set body, id(docid)
tx dtm, name(m)
import delimited using "`data'/inaugural.csv", clear bindquotes(strict) maxquotedrows(unlimited) encoding(utf-8) stripquotes(yes)
tx set speech, id(docid)
tx stats, flesch
keep docid tx_flesch
export delimited using tx_flesch.csv, replace
exit, clear STATA
