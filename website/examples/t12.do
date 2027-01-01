*@ vectors
tx webuse inaugural, clear
tx token, name(w) stopwords(english) numbers(drop)
tx vectors, tokens(w) frame(v) map
*@ similar
tx similar freedom, vectors(v) top(8)
tx similar economy, vectors(v) top(8)
*@ network
tx webuse inaugural, clear
tx token, name(w) stopwords(english) numbers(drop) replace
tx dtm, name(m) tokens(w) mindocfreq(20)
tx network, dtm(m) frame(ties) words
frame ties: describe
frame ties: gsort -weight
frame ties: list in 1/10, noobs
*@ nwsetup
* nwcommands draws the network. To install it once:
*     net install nwcommands, from(https://nwcommands.org/net/) replace
*     nwinstall, everything
capture which nwplot
if _rc {
    foreach p in ado1 ado2 ado3 {
        quietly net install nwcommands-`p', from(https://raw.githubusercontent.com/thomas-u-grund/nwcommands/main) replace
    }
}
*@ plot
frame change ties
keep in 1/40
nwfromedge from to weight, name(words) undirected
nwplot words, lab layout(stress, lgc) labelopt(mlabsize(small)) nodefactor(0.7)
graph export t12-words.svg, replace
frame change default
*@ map
tx webuse inaugural, clear
tx token, name(w) stopwords(english) numbers(drop) replace
tx vectors, tokens(w) frame(v2) map
* labels for the most frequent words only, so that they can be read
frame v2: twoway scatter y x if count >= 120, msymbol(none) mlabel(word) mlabposition(0) mlabsize(vsmall) xtitle("") ytitle("") xlabel(none) ylabel(none)
graph export t12-map.svg, replace
