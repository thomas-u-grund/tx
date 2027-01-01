args plugin N words
clear all
set more off
set seed 1
program tx_spike, plugin using("`plugin'")

mata:
void make_text(real scalar words)
{
    real scalar j, V
    string colvector vocab
    V = 20000
    vocab = J(V, 1, "")
    for (j = 1; j <= V; j++) vocab[j] = "w" + strofreal(j, "%05.0f")
    for (j = 1; j <= st_nobs(); j++) {
        st_sstore(j, "text", invtokens(vocab[ceil(runiform(words, 1) :* V)]'))
    }
}
void load_back(string scalar path)
{
    real scalar fh, j, n
    fh = fopen(path, "r")
    for (j = 1; j <= st_nobs(); j++) {
        n = strtoreal(fread(fh, 10))
        st_sstore(j, "back", fread(fh, n))
    }
    fclose(fh)
}
end

set obs `N'
gen strL text = ""
mata: make_text(`words')
gen long len = strlen(text)
quietly summarize len
local expected = r(sum)

forvalues rep = 1/3 {
    plugin call tx_spike text, read
    assert `bytes' == `expected'
    display "RESULT read_strL rep`rep' secs `secs' bytes `bytes'"

    capture drop ntok
    gen double ntok = .
    plugin call tx_spike ntok, tokens
    display "RESULT split_in_plugin rep`rep' secs `split' tokens `tokens' types `types'"
    display "RESULT store_numeric rep`rep' secs `numstore'"

    capture drop short
    gen str2045 short = ""
    plugin call tx_spike short, write
    assert short == substr(text, 1, 2045)
    display "RESULT write_str2045 rep`rep' secs `secs'"

    capture drop back
    gen strL back = ""
    tempfile dump
    plugin call tx_spike, dump "`dump'"
    display "RESULT dump_file rep`rep' secs `secs'"
    timer clear 1
    timer on 1
    mata: load_back(st_local("dump"))
    timer off 1
    quietly timer list 1
    display "RESULT mata_load_strL rep`rep' secs " r(t1)
    assert back == text
}

* reading str# values of 2045 bytes
plugin call tx_spike short, read
display "RESULT read_str2045 secs `secs' bytes `bytes'"

* baseline: Mata taking a copy of the same column
timer clear 2
timer on 2
mata: x = st_sdata(., "text")
timer off 2
quietly timer list 2
display "RESULT mata_st_sdata secs " r(t2)
mata: mata drop x

* does plugin memory survive?
plugin call tx_spike text, read
clear
plugin call tx_spike, held
display "RESULT held_after_clear `held'"
program drop tx_spike
program tx_spike, plugin using("`plugin'")
plugin call tx_spike, held
display "RESULT held_after_program_drop `held'"
set obs 10
gen str5 s = "a"
plugin call tx_spike s, read
clear all
program tx_spike, plugin using("`plugin'")
plugin call tx_spike, held
display "RESULT held_after_clear_all `held'"
display "RESULT done"
exit, clear STATA
