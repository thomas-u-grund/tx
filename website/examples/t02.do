*@ csv
* a small CSV file, made here so that you can follow along
file open h using answers.csv, write replace
file write h "respondent,answer" _n
file write h `""1","The bus is often late. I wait and wait.""' _n
file write h `""2","Good service, friendly drivers.""' _n
file write h `""3","Tickets are too expensive for students, and the app crashes.""' _n
file close h
import delimited using answers.csv, clear bindquotes(strict) maxquotedrows(unlimited) encoding(utf-8) varnames(1)
tx set answer, id(respondent)
list, noobs string(60)
*@ folder
* one file per document
capture mkdir post
file open h using post/anna.txt, write replace
file write h "Dear council, the crossing by the school is dangerous." _n
file close h
file open h using post/ben.txt, write replace
file write h "Please keep the library open on Saturdays." _n
file close h
tx import "post", clear
list, noobs string(60)
*@ sentences
tx webuse inaugural, clear
tx reshape, unit(sentence) frame(s)
frame s: describe, short
frame s: list in 1/3, noobs string(70)
*@ save
tx save speeches, data replace
clear
tx use speeches, clear
tx set
*@ lengths
tx webuse inaugural, clear
tx set
tx stats
scatter tx_words year, ytitle("words in the speech") xtitle("year")
graph export t02-lengths.svg, replace
