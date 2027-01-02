*! version 0.9.0
* Pictures of texts, drawn with Stata's graph commands. Options not listed are passed to the graph.
*   tx plot cloud, dtm(name) [by(var) top(#) vertical(#) colors(list)]   tx plot keyness, frame(name) [top(#)]
*   tx plot zipf, dtm(name)                              tx plot dispersion "word" ..., tokens(name)
*   tx plot scale var [if] [in], label(var) [se(var)]    tx plot topics, frame(name) [top(#)]
*   tx plot effects [, topic(#)]                         tx plot dendrogram, dtm(name)|emb(name) [label(var)]
*   tx plot heatmap, dtm(name)|emb(name) [label(var)]    tx plot browser using file.html, frame(name) theta(stub)
*   tx plot searchk, frame(name)                         tx plot map x y [if] [in], [over(var) label(var)]
*   tx plot ca [if] [in], frame(name) [generate(stub) label(var) top(#)]
*   tx plot wordtree "word or phrase" [if] [in], tokens(name) [side(right|left|both) depth(#) branches(#) mincount(#) frame(name)]
program define tx_plot
    version 17.0
    gettoken kind 0 : 0, parse(" ,")
    local kinds cloud keyness zipf dispersion scale topics effects dendrogram heatmap browser searchk map ca wordtree
    if !`: list kind in kinds' | "`kind'" == "" {
        display as error "tx plot takes one of: `kinds'"
        exit 198
    }
    _tx_plot_`kind' `macval(0)'
end

program define _tx_plot_cloud
    version 17.0
    syntax, DTM(name) [BY(varname) COMmon TOP(integer 80) VERtical(real 0) COLors(string asis) SIZes(numlist min=2 max=2 >0 <=30) MINCount(integer 1) *]
    local small 2
    local large 11
    if "`sizes'" != "" {
        local small : word 1 of `sizes'
        local large : word 2 of `sizes'
        if `small' > `large' {
            display as error "sizes() is the smallest and then the largest"
            exit 198
        }
    }
    if "`common'" != "" & "`by'" == "" {
        display as error "common needs by()"
        exit 198
    }
    if `vertical' < 0 | `vertical' > 100 {
        display as error "vertical() is a percentage, 0 to 100"
        exit 198
    }
    if `top' < 1 | `top' > 300 {
        display as error "top() takes 1 to 300"
        exit 198
    }
    tempname words
    local parts
    local groups 0
    if "`by'" == "" {
        quietly tx_freq, dtm(`dtm') top(`top') frame(`words')
    }
    else {
        quietly tx_freq, dtm(`dtm') by(`by') top(100000000) frame(`words')
    }
    frame `words' {
        if "`by'" == "" {
            gsort -count term
        }
        else {
            * the comparison cloud: a word goes to the group whose share of it lies furthest above the average of
            * the groups, and is as large as that distance
            quietly egen long g = group(group)
            quietly summarize g, meanonly
            local groups = r(max)
            if `groups' < 2 | `groups' > 8 {
                display as error "by() needs a variable with 2 to 8 values"
                exit 198
            }
            forvalues i = 1/`groups' {
                quietly levelsof group if g == `i', local(name) clean
                local group`i' : copy local name
            }
            quietly egen double total = total(count), by(g)
            quietly generate double share = count / total
            if "`common'" != "" {
                * the commonality cloud: the words every group uses, as large as the smallest of their shares
                collapse (count) used = share (min) count = share, by(term)
                quietly keep if used == `groups'
                if !_N {
                    display as error "no word is used by every group"
                    exit 2000
                }
                local groups 0
                gsort -count term
            }
        }
        if "`by'" != "" & "`common'" == "" {
            * a group that does not use a word has a share of zero
            quietly egen double mean = total(share / `groups'), by(term)
            quietly generate double over = share - mean
            gsort term -over g
            quietly by term: keep if _n == 1
            quietly keep if over > 0
            gsort -over term
        }
        if `mincount' > 1 {
            if `groups' > 0 | "`common'" != "" {
                display as error "mincount() goes with a cloud of counts, without by()"
                exit 198
            }
            quietly keep if count >= `mincount'
            if !_N {
                display as error "no word occurs that often"
                exit 2000
            }
        }
        quietly keep if _n <= `top'
        mata: _tx_cloud()
    }
    frame drop `words'
    if `left' display as text "(`left' words did not fit and are left out; see top())"
    twoway scatteri 0 0, msymbol(none) `parts' xscale(range(0 100) off) yscale(range(0 100) off) ///
        xlabel(none, nogrid) ylabel(none, nogrid) legend(off) aspectratio(1) xsize(6) ysize(6) ///
        plotregion(margin(zero) lstyle(none)) graphregion(margin(tiny)) `options'
end

* the words that follow (or go before) a word, as a tree: a branch is as large as it is frequent
program define _tx_plot_wordtree, rclass
    version 17.0
    syntax anything(name=pattern id="word or phrase") [if] [in], TOKens(name) [SIDE(string) DEPth(integer 4) ///
        BRAnches(integer 5) MINCount(integer 2) REGex FRAME(name) REPLACE *]
    if "`side'" == "" local side right
    if !inlist("`side'", "right", "left", "both") {
        display as error "side() takes right, left or both"
        exit 198
    }
    if `depth' < 1 | `depth' > 8 | `branches' < 1 | `branches' > 20 | `mincount' < 1 {
        display as error "depth() takes 1 to 8, branches() 1 to 20 and mincount() 1 or more"
        exit 198
    }
    if "`frame'" != "" _tx_frame `frame', `replace'
    local pattern `macval(pattern)'
    tempname found nodes
    quietly tx_kwic `macval(pattern)' `if' `in', tokens(`tokens') window(`depth') top(0) frame(`found') `regex'
    local matches = r(N_matches)
    local documents = r(N_docs)
    if !`matches' {
        display as error "not found in the tokens"
        exit 2000
    }
    frame create `nodes' str5 side long(id parent level count) strL words double(x y size width)
    mata: _tx_tree("`found'", "`nodes'", "`side'", `depth', `branches', `mincount')
    frame drop `found'
    frame `nodes' {
        local n = _N
    }
    if `n' == 1 {
        frame drop `nodes'
        display as error "no continuation occurs `mincount' times or more: lower mincount()"
        exit 2000
    }
    local lines
    local texts
    frame `nodes' {
        * the lines from a word to those that follow it, then the words
        forvalues i = 2/`n' {
            local p = parent[`i']
            local way = cond(side[`i'] == "left", -1, 1)
            local from = cond(`p' == 1, `way' * width[1] / 2, x[`p'] + `way' * width[`p'])
            local lines `lines' (pci `=y[`p']' `=`from' + .4 * `way'' `=y[`i']' `=x[`i'] - .4 * `way'', lcolor(gs11) lwidth(vthin))
        }
        forvalues i = 1/`n' {
            mata: st_local("word", subinstr(st_sdata(`i', "words"), char(96), "'"))
            local place = cond(`i' == 1, "c", cond(side[`i'] == "left", "w", "e"))
            local texts `texts' text(`=y[`i']' `=x[`i']' `"`macval(word)'"', placement(`place') size(`=size[`i']'))
        }
        quietly summarize x, meanonly
        quietly generate double edge = x + cond(side == "left", -width, cond(side == "right", width, 0))
        quietly summarize edge, meanonly
        local low = min(r(min), -width[1] / 2) - 1
        local high = max(r(max), width[1] / 2) + 1
        quietly drop edge width
    }
    local ratio = max(1, min(3, (`high' - `low') / 100))
    twoway (scatteri 0 0, msymbol(none)) `lines', `macval(texts)' ///
        xscale(range(`low' `high') off) yscale(range(0 100) off) xlabel(none, nogrid) ylabel(none, nogrid) ///
        legend(off) xsize(`=6 * `ratio'') ysize(6) plotregion(margin(zero) lstyle(none)) graphregion(margin(tiny)) `options'
    display as result `matches' as text " matches in " as result `documents' as text " documents; " ///
        as result `=`n' - 1' as text " branches drawn"
    return scalar N_matches = `matches'
    return scalar N_docs = `documents'
    return scalar N_branches = `n' - 1
    if "`frame'" != "" {
        frame `nodes': quietly drop size
        capture frame drop `frame'
        frame rename `nodes' `frame'
    }
    else frame drop `nodes'
end

program define _tx_plot_keyness
    version 17.0
    syntax, FRAME(name) [TOP(integer 15) *]
    confirm frame `frame'
    tempname f
    frame `frame' {
        foreach v in term stat {
            capture confirm variable `v', exact
            if _rc {
                display as error "frame `frame' does not hold the results of tx keyness"
                exit 459
            }
        }
        frame put term stat if !missing(stat), into(`f')
    }
    frame `f' {
        gsort -stat term
        quietly keep if (_n <= `top' & stat > 0) | (_n > _N - `top' & stat < 0)
        if !_N {
            display as error "nothing to plot"
            exit 2000
        }
        sort stat term
        quietly generate long order = _n
        local labels
        forvalues i = 1/`=_N' {
            local w = subinstr(subinstr(subinstr(subinstr(term[`i'], char(34), "", .), char(96), "", .), char(36), "", .), char(39), uchar(8217), .)
            local labels `"`labels' `i' "`w'""'
        }
        twoway (bar stat order if stat > 0, horizontal barwidth(.7)) (bar stat order if stat < 0, horizontal barwidth(.7)), ///
            ylabel(`labels', angle(0) labsize(vsmall) nogrid) ytitle("") xtitle("keyness") xlabel(, format(%9.0f)) ///
            legend(order(1 "target" 2 "reference") rows(1) position(6)) `options'
    }
end

program define _tx_plot_zipf
    version 17.0
    syntax, DTM(name) [*]
    tempname f
    quietly tx_freq, dtm(`dtm') top(100000000) frame(`f')
    frame `f' {
        gsort -count
        quietly generate long position = _n
        twoway line count position, xscale(log) yscale(log) xlabel(1 10 100 1000 10000) ylabel(1 10 100 1000 10000, angle(0)) ///
            xtitle("rank of the word") ytitle("occurrences") `options'
    }
end

program define _tx_plot_dispersion
    version 17.0
    syntax anything(name=patterns id="words") [if] [in], TOKens(name) [TOP(integer 30) *]
    tempname all hits lengths
    quietly tx_export, tokens(`tokens') frame(`all')
    frame `all' {
        * the documents in the order of the tokens, not of their names
        quietly generate long row = _n
        collapse (max) length = position (min) row, by(docid)
    }
    local k 0
    tempfile found
    foreach p of local patterns {
        local ++k
        capture frame drop `hits'
        quietly tx_kwic `"`macval(p)'"' `if' `in', tokens(`tokens') frame(`hits')
        frame `hits' {
            keep docid position
            quietly generate word = `k'
            if `k' > 1 quietly append using `found'
            quietly save `found', replace
        }
        local shown = subinstr(subinstr(subinstr(subinstr(`"`macval(p)'"', char(34), "", .), char(96), "", .), char(36), "", .), char(39), uchar(8217), .)
        local names `"`names' `=2 * `k' - 1' "`shown'""'
        local order `order' `k'
    }
    frame `hits' {
        use `found', clear
        if !_N {
            display as error "none of the words occurs"
            exit 2000
        }
        capture confirm string variable docid
        if _rc quietly tostring docid, replace format(%18.0g)
    }
    frame `all' {
        capture confirm string variable docid
        if _rc quietly tostring docid, replace format(%18.0g)
    }
    frame `hits' {
        quietly frlink m:1 docid, frame(`all')
        quietly frget length row, from(`all')
        quietly generate double where = position / length
        quietly egen long doc = group(row)
        quietly summarize doc, meanonly
        if r(max) > `top' {
            display as text "(the first `top' documents with a match; see top())"
            quietly keep if doc <= `top'
        }
        local labels
        quietly summarize doc, meanonly
        forvalues i = 1/`=r(max)' {
            quietly levelsof docid if doc == `i', local(d) clean
            local d = subinstr(subinstr(subinstr(subinstr(`"`macval(d)'"', char(34), "", .), char(96), "", .), char(36), "", .), char(39), uchar(8217), .)
            local labels `"`labels' `i' "`d'""'
        }
        local plots
        local legend
        local k 0
        foreach p of local patterns {
            local ++k
            local plots `plots' (scatter doc where if word == `k', msymbol(pipe) msize(medium))
            local p = subinstr(subinstr(subinstr(subinstr(`"`macval(p)'"', char(34), "", .), char(96), "", .), char(36), "", .), char(39), uchar(8217), .)
            local legend `"`legend' `k' "`p'""'
        }
        twoway `plots', ylabel(`labels', angle(0) labsize(vsmall) nogrid) yscale(reverse) ytitle("") ///
            xtitle("position in the document") xscale(range(0 1)) xlabel(0(.25)1) ///
            legend(order(`legend') rows(1) position(6)) `options'
    }
end

program define _tx_plot_scale
    version 17.0
    syntax varname(numeric) [if] [in], LABel(varname) [SE(varname numeric) Level(cilevel) *]
    marksample touse
    tempname f
    frame put `varlist' `label' `se' if `touse', into(`f')
    frame `f' {
        if !_N {
            display as error "nothing to plot"
            exit 2000
        }
        if _N > 200 {
            display as error "more than 200 rows; select with if"
            exit 198
        }
        sort `varlist'
        quietly generate long order = _n
        local labels
        capture confirm string variable `label'
        local text = !_rc
        forvalues i = 1/`=_N' {
            if `text' local w = subinstr(subinstr(subinstr(subinstr(`label'[`i'], char(34), "", .), char(96), "", .), char(36), "", .), char(39), uchar(8217), .)
            else {
                local w : label (`label') `=`label'[`i']'
                local w = subinstr(subinstr(subinstr(subinstr(`"`macval(w)'"', char(34), "", .), char(96), "", .), char(36), "", .), char(39), uchar(8217), .)
            }
            local labels `"`labels' `i' "`w'""'
        }
        local whiskers
        if "`se'" != "" {
            local z = invnormal(.5 + `level' / 200)
            quietly generate double low = `varlist' - `z' * `se'
            quietly generate double high = `varlist' + `z' * `se'
            local whiskers (rcap low high order, horizontal)
        }
        twoway `whiskers' (scatter order `varlist', msymbol(O) msize(small)), ///
            ylabel(`labels', angle(0) labsize(tiny) nogrid) ytitle("") legend(off) `options'
    }
end

program define _tx_plot_topics
    version 17.0
    syntax, FRAME(name) [TOP(integer 8) NAME(string) *]
    confirm frame `frame'
    tempname f
    frame `frame' {
        local word prob
        local value beta
        capture confirm variable prob beta, exact
        if _rc {
            local word term
            local value score
        }
        capture confirm variable topic rank `word' `value', exact
        if _rc {
            display as error "frame `frame' does not hold the words of topics"
            exit 459
        }
        frame put topic rank `word' `value' if rank <= `top', into(`f')
    }
    frame `f' {
        quietly levelsof topic, local(topics)
        if `: word count `topics'' > 30 {
            display as error "more than 30 topics"
            exit 198
        }
        local graphs
        foreach t of local topics {
            tempname g
            graph hbar (asis) `value' if topic == `t', over(`word', sort(rank) label(labsize(small))) ///
                title("Topic `t'", size(medium)) ytitle("") ylabel(none, nogrid) name(`g', replace) nodraw
            local graphs `graphs' `g'
        }
        if `"`name'"' == "" local name Graph, replace
        graph combine `graphs', name(`name') `options'
        graph drop `graphs'
    }
end

program define _tx_plot_effects
    version 17.0
    syntax [, TOPic(numlist integer >0) Level(cilevel) *]
    if "`e(cmd)'" != "tx_effect" {
        display as error "tx plot effects needs the results of tx effect"
        exit 301
    }
    tempname b V f
    matrix `b' = e(b)
    matrix `V' = e(V)
    local z = invttail(e(df_r), (1 - `level' / 100) / 2)
    if missing(`z') local z = invnormal(.5 + `level' / 200)
    local equations : coleq `b'
    local names : colnames `b'
    frame create `f' str40 topic str80 term double(estimate low high)
    forvalues j = 1/`=colsof(`b')' {
        local eq : word `j' of `equations'
        local x : word `j' of `names'
        local t = substr("`eq'", 6, .)
        if "`x'" == "_cons" | strpos("`x'", "b.") continue
        if "`topic'" != "" & !`: list t in topic' continue
        local se = sqrt(`V'[`j', `j'])
        frame post `f' ("`eq'") ("`x'") (`b'[1, `j']) (`b'[1, `j'] - `z' * `se') (`b'[1, `j'] + `z' * `se')
    }
    frame `f' {
        if !_N {
            display as error "no coefficients to plot"
            exit 2000
        }
        quietly generate long order = _n
        local labels
        forvalues i = 1/`=_N' {
            local labels `"`labels' `i' "`=topic[`i']': `=term[`i']'""'
        }
        twoway (rcap low high order, horizontal) (scatter order estimate), yscale(reverse) ///
            ylabel(`labels', angle(0) labsize(vsmall) nogrid) ytitle("") xline(0, lpattern(dash)) ///
            xtitle("change in the topic's share") legend(off) `options'
    }
end

program define _tx_plot_searchk
    version 17.0
    syntax, FRAME(name) [NAME(string) *]
    confirm frame `frame'
    tempname f
    frame `frame' {
        foreach v in k heldout coherence exclusivity {
            capture confirm variable `v', exact
            if _rc {
                display as error "frame `frame' does not hold the results of tx searchk"
                exit 459
            }
        }
        frame put k heldout coherence exclusivity, into(`f')
    }
    frame `f' {
        sort k
        quietly levelsof k, local(ks)
        local graphs
        local i 0
        foreach v in heldout coherence exclusivity {
            local ++i
            local title : word `i' of "Held-out likelihood" "Coherence" "Exclusivity"
            tempname g
            twoway connected `v' k, title("`title'", size(medium)) ytitle("") xtitle("topics") ///
                xlabel(`ks') ylabel(, angle(0)) name(`g', replace) nodraw
            local graphs `graphs' `g'
        }
        if `"`name'"' == "" local name Graph, replace
        graph combine `graphs', rows(1) xsize(10) ysize(3.5) name(`name') `options'
        graph drop `graphs'
    }
end

program define _tx_plot_map
    version 17.0
    syntax varlist(min=2 max=2 numeric) [if] [in], [OVER(varname) LABel(varname) *]
    marksample touse
    gettoken x y : varlist
    local y = strtrim("`y'")
    quietly count if `touse'
    if !r(N) {
        display as error "nothing to plot"
        exit 2000
    }
    local mlabel
    if "`label'" != "" local mlabel mlabel(`label') mlabsize(vsmall)
    if "`over'" == "" {
        twoway scatter `y' `x' if `touse', `mlabel' xtitle("") ytitle("") xlabel(none) ylabel(none) `options'
        exit
    }
    * the groups by number: their values may hold quotes, backticks or dollar signs
    tempvar group
    quietly egen long `group' = group(`over') if `touse'
    quietly summarize `group', meanonly
    local groups = cond(r(N), r(max), 0)
    if `groups' > 15 {
        display as error "over() has more than 15 groups"
        exit 198
    }
    capture confirm string variable `over'
    local text = !_rc
    local plots
    local legend
    forvalues k = 1/`groups' {
        mata: st_local("first", strofreal(selectindex(st_data(., st_local("group")) :== `k')[1]))
        local plots `plots' (scatter `y' `x' if `touse' & `group' == `k', `mlabel')
        if `text' local shown = subinstr(subinstr(subinstr(subinstr(`over'[`first'], char(34), "", .), char(96), "", .), char(36), "", .), char(39), uchar(8217), .)
        else {
            local shown : label (`over') `=`over'[`first']'
            local shown = subinstr(subinstr(subinstr(subinstr(`"`macval(shown)'"', char(34), "", .), char(96), "", .), char(36), "", .), char(39), uchar(8217), .)
        }
        local legend `"`legend' `k' "`shown'""'
    }
    twoway `plots', legend(order(`legend') position(6) rows(1)) xtitle("") ytitle("") xlabel(none) ylabel(none) `options'
end

program define _tx_plot_ca
    version 17.0
    syntax [if] [in], FRAME(name) [GENerate(name) LABel(varname) TOP(integer 30) *]
    marksample touse
    if "`generate'" == "" local generate dim
    foreach v in `generate'1 `generate'2 {
        capture confirm numeric variable `v', exact
        if _rc {
            display as error "variable `v' not found; tx ca, dim(2) makes it, and generate() here names its stub"
            exit 111
        }
    }
    confirm frame `frame'
    tempname words docs
    frame `frame' {
        foreach v in word count dim1 dim2 {
            capture confirm variable `v', exact
            if _rc {
                display as error "frame `frame' does not hold the words of tx ca with two dimensions"
                exit 459
            }
        }
        frame put word count dim1 dim2, into(`words')
    }
    frame put `generate'1 `generate'2 `label' if `touse' & !missing(`generate'1, `generate'2), into(`docs')
    frame `words' {
        gsort -count word
        quietly keep if _n <= `top'
        rename (dim1 dim2) (word1 word2)
        tempfile chosen
        quietly save `chosen'
    }
    frame `docs' {
        quietly append using `chosen'
        local mlabel
        if "`label'" != "" local mlabel mlabel(`label') mlabsize(vsmall)
        twoway (scatter `generate'2 `generate'1, `mlabel') ///
            (scatter word2 word1, msymbol(none) mlabel(word) mlabposition(0) mlabsize(vsmall)), ///
            legend(off) plotregion(margin(r+10)) xtitle("dimension 1") ytitle("dimension 2") ///
            xline(0, lpattern(dash)) yline(0, lpattern(dash)) ylabel(, angle(0)) `options'
    }
end

* the matrix of distances between documents, and their names, for the two plots below
program define _tx_distances
    version 17.0
    syntax, MATrix(name) NAMes(name) MOST(integer) [DTM(name) EMB(name) MEASure(string) WEIGHTing(string)]
    * a Stata matrix holds the distances: small editions of Stata hold less
    if c(max_matdim) < `most' local most = c(max_matdim)
    if ("`dtm'" != "") == ("`emb'" != "") {
        display as error "give either dtm() or emb()"
        exit 198
    }
    if "`measure'" == "" local measure cosine
    local distance = inlist("`measure'", "euclidean", "manhattan", "hellinger", "jensenshannon")
    if "`dtm'" != "" _tx_object `dtm', kind(dtm)
    else _tx_object `emb', kind(emb)
    tempname pairs
    local which = cond("`dtm'" != "", "dtm(`dtm') measure(`measure') weighting(`weighting')", "emb(`emb')")
    local limit = cond(`distance', "", "min(-2)")
    quietly tx_sim, `which' frame(`pairs') top(100000) `limit'
    frame `pairs' {
        capture confirm string variable docid
        if _rc quietly tostring docid other, replace format(%18.0g)
    }
    local n 0
    frame `pairs' {
        quietly levelsof docid, local(all)
        local n : word count `all'
    }
    if `n' < 2 {
        display as error "fewer than 2 documents with words to compare"
        exit 2000
    }
    if `n' > `most' {
        display as error "`n' documents; at most `most' here: make the object from fewer"
        exit 198
    }
    mata: _tx_square("`pairs'", "`matrix'", "`names'", "`=cond(`distance', "distance", "similarity")'", `distance')
end

program define _tx_plot_dendrogram
    version 17.0
    syntax [, DTM(name) EMB(name) MEASure(string) WEIGHTing(string) LABel(varname) LINKage(string) *]
    if "`linkage'" == "" local linkage average
    tempname D f
    _tx_distances, matrix(`D') names(TX_NAMES) most(2000) dtm(`dtm') emb(`emb') measure(`measure') weighting(`weighting')
    mata: _tx_relabel("`label'", "`dtm'`emb'", "`=cond("`dtm'" != "", "dtm", "emb")'")
    local shown `"$TX_NAMES"'
    macro drop TX_NAMES
    * a large tree shows its upper branches, with the number of documents in each
    local leaves labels(document)
    if rowsof(`D') > 100 & !strpos(`" `options'"', " cutn") & !strpos(`" `options'"', " cutv") {
        local leaves cutnumber(40) showcount
        display as text "(" rowsof(`D') " documents: the upper branches are shown; change with cutnumber())"
    }
    else if strpos(`" `options'"', " cutn") | strpos(`" `options'"', " cutv") local leaves
    frame create `f'
    frame `f' {
        quietly set obs `=rowsof(`D')'
        quietly generate str80 document = ""
        forvalues i = 1/`=_N' {
            quietly replace document = `"`: word `i' of `shown''"' in `i'
        }
        tempname tree
        clustermat `linkage'linkage `D', name(`tree') add
        local look `"xlabel(, angle(90) labsize(tiny)) ylabel(, angle(0)) title("") ytitle("distance")"'
        * with tied distances a tree cannot be cut at every number: take the next one down
        if strpos("`leaves'", "cutnumber") {
            forvalues k = 40(-1)2 {
                capture cluster dendrogram `tree', cutnumber(`k') showcount `look' `options'
                if _rc != 198 continue, break
            }
            if !_rc exit
            local leaves labels(document)
        }
        cluster dendrogram `tree', `leaves' `look' `options'
    }
end

program define _tx_plot_heatmap
    version 17.0
    syntax [, DTM(name) EMB(name) MEASure(string) WEIGHTing(string) LABel(varname) *]
    tempname D f
    _tx_distances, matrix(`D') names(TX_NAMES) most(200) dtm(`dtm') emb(`emb') measure(`measure') weighting(`weighting')
    mata: _tx_relabel("`label'", "`dtm'`emb'", "`=cond("`dtm'" != "", "dtm", "emb")'")
    local shown `"$TX_NAMES"'
    macro drop TX_NAMES
    local n = rowsof(`D')
    local distance = inlist("`measure'", "euclidean", "manhattan", "hellinger", "jensenshannon")
    frame create `f'
    frame `f' {
        quietly set obs `=`n' * `n''
        quietly generate long x = mod(_n - 1, `n') + 1
        quietly generate long y = floor((_n - 1) / `n') + 1
        quietly generate double z = .
        mata: _tx_fill("`D'", !`distance')
        quietly replace z = . if x == y
        local labels
        if `n' <= 60 {
            forvalues i = 1/`n' {
                local labels `"`labels' `i' "`: word `i' of `shown''""'
            }
        }
        else local labels none
        local title = cond(`distance', "distance", "similarity")
        * one hue, dark for close pairs
        local from = cond(`distance', "navy", "white")
        local to = cond(`distance', "white", "navy")
        twoway contour z y x, heatmap interp(none) levels(12) crule(linear) scolor(`from') ecolor(`to') yscale(reverse) ///
            ylabel(`labels', angle(0) labsize(tiny) nogrid) xlabel(`labels', angle(90) labsize(tiny) nogrid) ///
            xtitle("") ytitle("") ztitle("`title'") zlabel(, format(%4.2f)) `options'
    }
end

program define _tx_plot_browser
    version 17.0
    syntax using/, FRAME(name) THeta(string) [LABel(varname) DOCuments(integer 5) REPLACE]
    confirm frame `frame'
    if "`replace'" == "" confirm new file `"`using'"'
    local text : char _dta[tx_text]
    confirm string variable `text'
    unab thetas : `theta'*
    mata: _tx_browser()
    display as text "written to " as result `"`using'"'
end

version 17.0
mata:
// Words along a fine spiral from the middle, the most frequent first, each at the free place nearest the middle.
void _tx_cloud()
{
    string colvector word
    real colvector count
    real matrix box
    string scalar parts, w, turn, look, at, name
    real colvector group
    real scalar groups, g, angle, low, high, small, large
    string colvector colors, looks
    transmorphic texts
    real scalar i, t, x, y, r, size, width, height, across, up, share, upright, tries, k, n, placed, ok, left

    word = st_sdata(., "term")
    groups = strtoreal(st_local("groups"))
    if (groups) {
        count = st_data(., "over")
        group = st_data(., "g")
    }
    else count = st_data(., "count")
    share = strtoreal(st_local("vertical")) / 100
    colors = ("navy", "maroon", "forest_green", "dkorange", "teal")'
    // colors(): any Stata colour styles; an RGB triple is given in quotes
    if (st_local("colors") != "") colors = tokens(st_local("colors"))'
    groups = strtoreal(st_local("groups"))
    small = strtoreal(st_local("small"))
    large = strtoreal(st_local("large"))
    for (i = 1; i <= rows(colors); i++) {
        colors[i] = subinstr(subinstr(subinstr(colors[i], char(96), ""), char(39), ""), char(34), "")
        if (strpos(colors[i], " ")) colors[i] = char(34) + colors[i] + char(34)
    }
    box = J(0, 4, .)
    parts = ""
    texts = asarray_create()
    looks = J(0, 1, "")
    left = 0
    n = rows(word)
    // the name of each group at the rim of its part of the circle; words keep clear of it
    for (g = 1; g <= groups; g++) {
        name = subinstr(subinstr(st_local("group" + strofreal(g)), char(34), ""), char(96), "")
        name = usubstr(name, 1, 30)
        angle = 2 * pi() * (g - .5) / groups
        across = .52 * 4 * ustrlen(name) + 1
        x = max((across / 2, min((100 - across / 2, 50 + 46 * cos(angle)))))
        y = max((3, min((97, 50 + 46 * sin(angle)))))
        box = box \ (x - across / 2, x + across / 2, y - 2.5, y + 2.5)
        parts = parts + " text(" + strofreal(y) + " " + strofreal(x) + " " + char(34) + name + char(34) +
            ", placement(c) size(4) color(" + colors[mod(g - 1, rows(colors)) + 1] + ") box bcolor(white) lcolor(" +
            colors[mod(g - 1, rows(colors)) + 1] + "))"
    }
    for (i = 1; i <= n; i++) {
        w = subinstr(subinstr(word[i], char(34), ""), char(96), "")
        // from 2 to 11 percent of the picture, so that frequent words stand out
        size = max(count) > min(count) ? small + (large - small) * ((count[i] - min(count)) / (max(count) - min(count)))^.75 : (small + large) / 2
        // sizes asked for are taken as they are; the usual ones shrink when there are many words
        size = min((size * (st_local("sizes") == "" ? min((1, sqrt(90 / n))) : 1), 96 / (.52 * ustrlen(w))))
        // half steps, so that words can share a text() option; twoway takes only so many
        size = max((floor(2 * size) / 2, 1))
        upright = floor(i * share + 1e-9) > floor((i - 1) * share + 1e-9)
        // in a mixed cloud a word that fits nowhere one way is tried the other way
        tries = share > 0 & share < 1 ? 2 : 1
        placed = 0
        for (k = 1; k <= tries & !placed; k++) {
            if (k == 2) upright = !upright
            across = .52 * size * ustrlen(w) + (groups ? 1.8 : .8)
            up = .95 * size + .2
            width = upright ? up : across
            height = upright ? across : up
            t = 0
            r = 0
            while (r < 70 & !placed) {
                r = .16 * t
                x = 50 + r * cos(t)
                y = 50 + r * sin(t)
                t = t + .9 / max((r, .9))
                if (x - width / 2 < 0 | x + width / 2 > 100 | y - height / 2 < 0 | y + height / 2 > 100) continue
                if (groups) {
                    // the words of a group stay in its slice of the circle
                    angle = atan2(x - 50, y - 50)
                    if (angle < 0) angle = angle + 2 * pi()
                    low = 2 * pi() * (group[i] - 1) / groups
                    high = 2 * pi() * group[i] / groups
                    if (angle < low | angle >= high) continue
                }
                ok = 1
                if (rows(box)) ok = !any((box[, 1] :< x + width / 2) :& (box[, 2] :> x - width / 2) :&
                                         (box[, 3] :< y + height / 2) :& (box[, 4] :> y - height / 2))
                if (ok) {
                    box = box \ (x - width / 2, x + width / 2, y - height / 2, y + height / 2)
                    turn = upright ? " orientation(vertical)" : ""
                    look = ", placement(c) size(" + strofreal(size) + ")" + turn + " color(" + colors[mod((groups ? group[i] : i) - 1, rows(colors)) + 1] + "))"
                    at = strofreal(y) + " " + strofreal(x) + " " + char(34) + w + char(34) + " "
                    if (!asarray_contains(texts, look)) {
                        looks = looks \ look
                        asarray(texts, look, at)
                    }
                    else asarray(texts, look, asarray(texts, look) + at)
                    placed = 1
                }
            }
        }
        left = left + !placed
    }
    for (i = 1; i <= rows(looks); i++) parts = parts + " text(" + asarray(texts, looks[i]) + looks[i]
    st_local("parts", parts)
    st_local("left", strofreal(left))
}

// The pairs in the frame as a square matrix of distances; names go to the global given.
void _tx_square(string scalar frame, string scalar matrix_, string scalar names, string scalar value, real scalar distance)
{
    string scalar here, list
    string colvector a, b, id
    real colvector v
    real matrix D
    transmorphic where
    real scalar i, n

    here = st_framecurrent()
    st_framecurrent(frame)
    a = st_sdata(., "docid")
    b = st_sdata(., "other")
    v = st_data(., value)
    st_framecurrent(here)
    // in the order of the documents, not of their names
    where = asarray_create()
    id = J(0, 1, "")
    for (i = 1; i <= rows(a); i++)
        if (!asarray_contains(where, a[i])) {
            id = id \ a[i]
            asarray(where, a[i], rows(id))
        }
    n = rows(id)
    D = J(n, n, distance ? max(v) : 1)
    for (i = 1; i <= rows(a); i++) {
        if (!asarray_contains(where, b[i])) continue
        D[asarray(where, a[i]), asarray(where, b[i])] = distance ? v[i] : 1 - v[i]
    }
    D = (D + D') / 2
    for (i = 1; i <= n; i++) D[i, i] = 0
    st_matrix(matrix_, D)
    list = ""
    for (i = 1; i <= n; i++) list = list + " " + char(96) + char(34) + subinstr(id[i], char(34), "") + char(34) + char(39)
    st_global(names, list)
}

// With label(), the document identifiers in TX_NAMES are replaced by the values of that variable.
void _tx_relabel(string scalar label, string scalar object, string scalar kind)
{
    string rowvector id
    string colvector key, value
    string scalar idname, list, v, vl
    real colvector x
    transmorphic where
    real scalar i

    if (label == "") return
    idname = st_global("_dta[tx_id]")
    if (st_isstrvar(idname)) key = st_sdata(., idname)
    else key = strofreal(st_data(., idname), "%18.0g")
    if (st_isstrvar(label)) value = st_sdata(., label)
    else {
        x = st_data(., label)
        vl = st_varvaluelabel(label)
        if (vl != "" & st_vlexists(vl)) value = st_vlmap(vl, x)
        else value = strofreal(x, "%18.0g")
    }
    where = asarray_create()
    for (i = 1; i <= rows(key); i++) asarray(where, key[i], value[i])
    id = tokens(st_global("TX_NAMES"))
    list = ""
    for (i = 1; i <= cols(id); i++) {
        v = subinstr(subinstr(id[i], char(96) + char(34), ""), char(34) + char(39), "")
        v = subinstr(v, char(34), "")
        if (asarray_contains(where, v)) v = asarray(where, v)
        // quotes, backticks and dollar signs would be read as Stata macros in the labels of the graph
        v = subinstr(subinstr(subinstr(subinstr(usubstr(v, 1, 60), char(34), ""), char(96), ""), char(36), ""), char(39), uchar(8217))
        list = list + " " + char(96) + char(34) + v + char(34) + char(39)
    }
    st_global("TX_NAMES", list)
}

void _tx_fill(string scalar matrix_, real scalar flip)
{
    real matrix D
    real colvector x, y, z
    real scalar i
    D = st_matrix(matrix_)
    x = st_data(., "x")
    y = st_data(., "y")
    z = J(rows(x), 1, .)
    for (i = 1; i <= rows(x); i++) z[i] = flip ? 1 - D[y[i], x[i]] : D[y[i], x[i]]
    st_store(., "z", z)
}

string scalar _tx_escape(string scalar s)
{
    return(subinstr(subinstr(subinstr(subinstr(s, "&", "&amp;"), "<", "&lt;"), ">", "&gt;"), char(34), "&quot;"))
}

// A page per topic: its share, its words and the documents that are most about it.
void _tx_browser()
{
    string rowvector theta
    string colvector word, text, name
    real colvector topic, rank, beta, share, order, use
    real matrix T
    string scalar here, frame, textvar, label, file
    real scalar h, k, t, i, j, d, documents, width

    textvar = st_local("text")
    label = st_local("label")
    documents = strtoreal(st_local("documents"))
    theta = tokens(st_local("thetas"))
    text = st_sdata(., textvar)
    T = st_data(., theta)
    if (label != "") name = st_isstrvar(label) ? st_sdata(., label) : strofreal(st_data(., label), "%18.0g")
    else name = strofreal((1::rows(text)))
    here = st_framecurrent()
    frame = st_local("frame")
    st_framecurrent(frame)
    if (_st_varindex("prob") >= . | _st_varindex("beta") >= .) {
        st_framecurrent(here)
        errprintf("frame %s does not hold the words of tx lda or tx stm\n", frame)
        exit(459)
    }
    topic = st_data(., "topic")
    rank = st_data(., "rank")
    word = st_sdata(., "prob")
    beta = st_data(., "beta")
    st_framecurrent(here)
    k = cols(theta)
    file = st_local("using")
    if (fileexists(file)) unlink(file)
    h = fopen(file, "w")
    fput(h, "<!doctype html><html lang='en'><head><meta charset='utf-8'><title>Topics</title><style>")
    fput(h, "body{font-family:sans-serif;max-width:60em;margin:2em auto;padding:0 1em;line-height:1.45}")
    fput(h, "summary{font-size:1.1em;cursor:pointer;margin:.6em 0}.bar{display:inline-block;height:.7em;background:#2a5a8a}")
    fput(h, "td{padding:0 .6em 0 0}blockquote{margin:.4em 0 .8em;color:#333}</style></head><body><h1>Topics</h1>")
    share = J(k, 1, 0)
    for (t = 1; t <= k; t++) share[t] = mean(select(T[, t], T[, t] :< .))
    for (t = 1; t <= k; t++) {
        use = selectindex(topic :== t)
        fwrite(h, "<details><summary><b>Topic " + strofreal(t) + "</b> (" + strofreal(100 * share[t], "%4.1f") + "%) ")
        for (i = 1; i <= min((6, length(use))); i++) fwrite(h, _tx_escape(word[use[i]]) + " ")
        fput(h, "</summary><table>")
        width = length(use) ? max(beta[use]) : 1
        for (i = 1; i <= length(use); i++) {
            fput(h, "<tr><td>" + _tx_escape(word[use[i]]) + "</td><td><span class='bar' style='width:" +
                strofreal(20 * beta[use[i]] / width, "%9.2f") + "em'></span></td></tr>")
        }
        fput(h, "</table><h3>Documents most about it</h3>")
        order = order((-editmissing(T[, t], -1), (1::rows(T))), (1, 2))
        for (j = 1; j <= min((documents, rows(T))); j++) {
            d = order[j]
            if (T[d, t] >= .) continue
            fput(h, "<blockquote><b>" + _tx_escape(name[d]) + "</b> (" + strofreal(T[d, t], "%5.2f") + ") " +
                _tx_escape(usubstr(text[d], 1, 400)) + (ustrlen(text[d]) > 400 ? " &hellip;" : "") + "</blockquote>")
        }
        fput(h, "</details>")
    }
    fput(h, "</body></html>")
    fclose(h)
}
end

version 17.0
mata:
// The tree of the words after (and before) each match, pruned to the most frequent branches, with its layout: the
// height of the picture is 100, widths are in the same units.
void _tx_tree(string scalar found, string scalar nodes, string scalar side, real scalar depth, real scalar branches,
              real scalar mincount)
{
    string colvector left, right, keys, word, way
    string rowvector w
    real colvector parent, level, count, x, y, size, width, kept, order
    transmorphic ids, t
    real scalar matches, i, s, k, n, at, key_n, leaves, most, big, scale, low, high
    string scalar key, here

    here = st_framecurrent()
    st_framecurrent(found)
    left = st_sdata(., "left")
    right = st_sdata(., "right")
    matches = rows(left)
    key_n = st_nobs()
    word = st_sdata(1, "keyword")
    st_framecurrent(here)

    parent = 0
    level = 0
    count = matches
    way = "start"
    ids = asarray_create()
    t = tokeninit(" ", "", J(1, 0, ""))
    for (s = 1; s <= 2; s++) {
        if ((s == 1 & side == "left") | (s == 2 & side == "right")) continue
        for (i = 1; i <= matches; i++) {
            tokenset(t, s == 1 ? right[i] : left[i])
            w = tokengetall(t)
            if (s == 2 & cols(w)) w = w[cols(w)..1]
            at = 1
            for (k = 1; k <= min((depth, cols(w))); k++) {
                key = (s == 1 ? "r" : "l") + strofreal(at, "%12.0f") + " " + w[k]
                if (asarray_contains(ids, key)) {
                    at = asarray(ids, key)
                    count[at] = count[at] + 1
                }
                else {
                    parent = parent \ at
                    level = level \ k
                    count = count \ 1
                    word = word \ w[k]
                    way = way \ (s == 1 ? "right" : "left")
                    asarray(ids, key, rows(parent))
                    at = rows(parent)
                }
            }
        }
    }
    _tx_tree_draw(nodes, side, branches, mincount, parent, level, count, word, way)
}

// the children of a node on one side that are kept: the most frequent, ties in alphabetical order
real colvector _tx_tree_kids(real scalar node, string scalar which, real scalar branches, real scalar mincount,
                             real colvector parent, real colvector count, string colvector word, string colvector way,
                             transmorphic all)
{
    real colvector kids, p

    if (!asarray_contains(all, (node, which == "right"))) return(J(0, 1, .))
    kids = asarray(all, (node, which == "right"))
    kids = select(kids, count[kids] :>= mincount)
    if (!rows(kids)) return(J(0, 1, .))
    p = order((word[kids], strofreal(1e12 :- count[kids], "%15.0f")), (2, 1))
    kids = kids[p]
    return(kids[|1 \ min((branches, rows(kids)))|])
}

void _tx_tree_draw(string scalar nodes, string scalar side, real scalar branches, real scalar mincount,
                   real colvector parent, real colvector level, real colvector count, string colvector word,
                   string colvector way)
{
    transmorphic all, shown
    real colvector kids, only, queue, out, up, lev, num, y, x, size, width
    string colvector label, dir, sides
    real scalar i, s, k, n, node, at, leaves, big, pass, d, start, rootsize, shrink, limit
    string scalar here

    all = asarray_create("real", 2)
    for (i = 2; i <= rows(parent); i++) {
        if (asarray_contains(all, (parent[i], way[i] == "right")))
            asarray(all, (parent[i], way[i] == "right"), asarray(all, (parent[i], way[i] == "right")) \ i)
        else asarray(all, (parent[i], way[i] == "right"), i)
    }
    sides = side == "both" ? ("right" \ "left") : side
    // the nodes to draw, parents before children; a run of words that always go together is one node
    out = 1
    up = 0
    lev = 0
    num = count[1]
    label = word[1]
    dir = "start"
    for (s = 1; s <= rows(sides); s++) {
        queue = 1
        for (i = 1; i <= rows(queue); i++) {
            at = queue[i]
            node = out[at]
            kids = _tx_tree_kids(node, sides[s], branches, mincount, parent, count, word, way, all)
            for (k = 1; k <= rows(kids); k++) {
                node = kids[k]
                out = out \ node
                up = up \ at
                lev = lev \ lev[at] + 1
                num = num \ count[node]
                label = label \ word[node]
                dir = dir \ sides[s]
                n = rows(out)
                while (1) {
                    d = 0
                    only = _tx_tree_kids(node, sides[s], branches, mincount, parent, count, word, way, all)
                    if (rows(only) == 1) {
                        d = only[1]
                        if (count[d] != num[n]) d = 0
                    }
                    if (!d) break
                    node = d
                    out[n] = d
                    label[n] = sides[s] == "right" ? label[n] + " " + word[d] : word[d] + " " + label[n]
                }
                queue = queue \ n
            }
        }
    }
    n = rows(out)
    // heights: the branches without further branches share the height evenly, the others sit between theirs
    y = J(n, 1, .)
    big = 1
    for (s = 1; s <= rows(sides); s++) {
        leaves = 0
        for (i = 2; i <= n; i++) if (dir[i] == sides[s]) leaves = leaves + !anyof(up, i)
        if (leaves > 150) _error(3300, "too many branches to draw: lower depth() or branches(), or raise mincount()")
        big = max((big, leaves))
        if (!leaves) continue
        k = 0
        (void) _tx_tree_heights(1, sides[s], up, dir, y, k, leaves)
    }
    y[1] = 50
    // sizes of the letters, by frequency, small enough that neighbouring lines do not touch
    limit = min((5, 92 / big))
    size = limit * (.55 :+ .45 * sqrt(num :/ (n > 1 ? max(num[|2 \ n|]) : 1)))
    if (n) size[1] = min((6, max((3.5, 1.4 * limit))))
    shrink = 1
    for (pass = 1; pass <= 3; pass++) {
        size = size * shrink
        width = .55 * ustrlen(label) :* size
        x = J(n, 1, 0)
        for (s = 1; s <= rows(sides); s++) {
            start = width[1] / 2 + 5
            for (d = 1; d <= max(lev); d++) {
                k = 0
                for (i = 2; i <= n; i++) {
                    if (dir[i] != sides[s] | lev[i] != d) continue
                    x[i] = sides[s] == "right" ? start : -start
                    k = max((k, width[i]))
                }
                start = start + k + 5
            }
        }
        shrink = min((1, 260 / (max(x + width) - min(x - width))))
        if (shrink > .97) break
    }

    here = st_framecurrent()
    st_framecurrent(nodes)
    st_addobs(n)
    st_sstore(., "side", dir)
    st_store(., "id", (1::n))
    st_store(., "parent", up)
    st_store(., "level", lev)
    st_store(., "count", num)
    st_sstore(., "words", label)
    st_store(., ("x", "y", "size", "width"), (x, y, size, width))
    st_framecurrent(here)
}

real scalar _tx_tree_heights(real scalar node, string scalar which, real colvector up, string colvector dir,
                             real colvector y, real scalar used, real scalar leaves)
{
    real colvector kids
    real scalar i, first, last, h

    kids = selectindex((up :== node) :& (dir :== which))
    if (!rows(kids) | !cols(kids)) {
        used = used + 1
        h = 100 - (used - .5) * 100 / leaves
        y[node] = h
        return(h)
    }
    for (i = 1; i <= rows(kids); i++) {
        h = _tx_tree_heights(kids[i], which, up, dir, y, used, leaves)
        if (i == 1) first = h
        last = h
    }
    y[node] = (first + last) / 2
    return(y[node])
}
end
