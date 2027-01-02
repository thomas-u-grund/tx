* The two large-label graphs of the website's landing page (website/output/land-map.svg, land-scale.svg).
*   from an empty scratch folder:  stata-mp -b do <repo>/tools/make_landing_graphs.do <repo>
args repo
clear all
set more off
set linesize 120
sysdir set PLUS "`c(pwd)'/plus"
quietly net install tx, from("`repo'")
quietly net install txdata, from("`repo'/txdata")
local green "11 93 30"
local grey "128 128 138"
local plot graphregion(color(white)) plotregion(color(white)) xsize(6) ysize(5)

* map of the speeches since 1900, coloured by period: the method is not told the years, yet periods stay together
tx webuse inaugural, clear
tx dtm, name(m) stopwords(english) numbers(drop) stem
tx lsa, dtm(m) dim(10) generate(d)
tx map d1-d10, generate(x y) method(tsne) perplexity(10)
keep if year >= 1900
gen period = cond(year <= 1932, 1, cond(year <= 1980, 2, 3))
tabstat x y, by(period) stat(mean min max)
twoway (scatter y x if period == 1, msymbol(O) msize(3.4) mcolor("170 170 180"))  ///
       (scatter y x if period == 2, msymbol(O) msize(3.4) mcolor("120 190 60"))   ///
       (scatter y x if period == 3, msymbol(O) msize(3.4) mcolor("`green'")),     ///
    legend(order(1 "1901–1932" 2 "1933–1980" 3 "1981–2025") size(4.8) rows(1) position(6) region(lstyle(none))) ///
    xlabel(, labsize(3.8) nogrid) ylabel(, labsize(3.8) angle(0) nogrid) ///
    xtitle("Map dimension 1", size(4.8) margin(medsmall)) ytitle("Map dimension 2", size(4.8) margin(medsmall)) `plot'
graph export "`repo'/website/output/land-map.svg", replace

* positions of the speeches since 1945: eight of them, and at each end words that pull speeches there
* (Wordfish gives the positions no name; the words are read off frame words, large beta*exp(psi) on either side)
tx webuse inaugural, clear
keep if year >= 1945
tx dtm, name(m2) stopwords(english) numbers(drop) mindocfreq(3)
tx scale, dtm(m2) generate(position) se(se) frame(words)
keep if inlist(year, 1949, 1953, 1961, 1969, 1981, 1993, 2009, 2025)
gsort -position
gen row = _n
local lab
forvalues i = 1/`=_N' {
    local t = president[`i'] + " " + string(year[`i'])
    local lab `lab' `i' "`t'"
}
twoway (scatter row position, msymbol(O) msize(3.6) mcolor("`green'")), ///
    yscale(reverse noline range(.6 10.8)) ylabel(`lab', angle(0) labsize(4.8) grid glcolor(gs14) noticks) ///
    xscale(off range(-1.45 2.35)) xlabel(, nogrid) ytitle("") xtitle("") legend(off) ///
    text(9.4 -1.45 "← more: America, government", placement(e) justification(left) size(4.4) color("`green'")) ///
    text(10.5 2.35 "more: world, peace, free →", placement(w) justification(right) size(4.4) color("`green'")) `plot'
graph export "`repo'/website/output/land-scale.svg", replace

exit, clear STATA
