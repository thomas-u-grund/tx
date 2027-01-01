*! version 0.9.0
* Discourse networks from coded statements (Leifeld 2017): who takes which position on what.
*   tx discourse [if] [in], actor(var) concept(var) frame(name) [agree(var) time(var) network(type)
*       nodes(actors|concepts) normalize(how) window(#) step(#) decay(#) replace]
program define tx_discourse, rclass
    version 17.0
    gettoken what : 0, parse(" ,")
    if inlist("`what'", "code", "import") {
        _tx_discourse_page `macval(0)'
        return add
        exit
    }
    syntax [if] [in], ACTor(varname) CONcept(varname) FRAME(name) [AGRee(varname numeric) TIME(varname numeric) ///
        NETwork(string) NODes(string) NORMalize(string) Window(real 0) STEP(real 0) DECay(real 0) REPLACE]
    if "`network'" == "" local network congruence
    if "`nodes'" == "" local nodes actors
    if "`normalize'" == "" local normalize none
    if !inlist("`network'", "affiliation", "congruence", "conflict", "subtract") {
        display as error "network() takes affiliation, congruence, conflict or subtract"
        exit 198
    }
    if !inlist("`nodes'", "actors", "concepts") {
        display as error "nodes() takes actors or concepts"
        exit 198
    }
    if !inlist("`normalize'", "none", "average", "jaccard", "cosine") {
        display as error "normalize() takes none, average, jaccard or cosine"
        exit 198
    }
    if "`nodes'" == "concepts" & "`network'" != "congruence" {
        display as error "with nodes(concepts) only network(congruence) is defined"
        exit 198
    }
    if inlist("`network'", "conflict", "subtract") & "`agree'" == "" {
        display as error "network(`network') needs agree()"
        exit 198
    }
    if "`network'" == "affiliation" & ("`normalize'" != "none" | `decay' != 0) {
        display as error "normalize() and decay() are for one-mode networks"
        exit 198
    }
    if "`normalize'" == "jaccard" & "`network'" != "congruence" {
        display as error "normalize(jaccard) is for network(congruence)"
        exit 198
    }
    if `window' < 0 | `step' < 0 | `decay' < 0 {
        display as error "window(), step() and decay() must not be negative"
        exit 198
    }
    if (`window' > 0 | `decay' > 0) & "`time'" == "" {
        display as error "window() and decay() need time()"
        exit 198
    }
    if `step' > 0 & `window' == 0 {
        display as error "step() goes with window()"
        exit 198
    }
    _tx_frame `frame', `replace'
    if "`frame'" == c(frame) {
        display as error "frame() must name another frame"
        exit 198
    }

    marksample touse, novarlist
    markout `touse' `actor' `concept', strok
    markout `touse' `agree' `time'
    if "`agree'" != "" {
        capture assert inlist(`agree', 0, 1) if `touse'
        if _rc {
            display as error "agree() must be 1 (agrees) or 0 (disagrees)"
            exit 459
        }
    }
    quietly count if `touse'
    local statements = r(N)
    if !`statements' {
        display as error "no statements"
        exit 2000
    }
    local form : format `=cond("`time'" == "", "`touse'", "`time'")'

    * the statements, with short names, in a frame of their own
    tempvar a c s t
    foreach pair in "a `actor'" "c `concept'" {
        gettoken new old : pair
        local old = strtrim("`old'")
        capture confirm string variable `old'
        if !_rc quietly generate strL ``new'' = `old' if `touse'
        else {
            local label : value label `old'
            if "`label'" != "" quietly decode `old' if `touse', generate(``new'')
            else quietly generate ``new'' = strofreal(`old', "%18.0g") if `touse'
        }
    }
    quietly generate byte `s' = `=cond("`agree'" == "", "1", "`agree'")' if `touse'
    quietly generate double `t' = `=cond("`time'" == "", "0", "`time'")' if `touse'
    tempname data result
    frame put `a' `c' `s' `t' if `touse', into(`data')

    frame `data' {
        rename (`a' `c' `s' `t') (actor concept stance time)
        quietly compress
        quietly summarize time, meanonly
        local first = r(min)
        local last = r(max)
        if `step' == 0 local step = `window'
        local periods 1
        if `window' > 0 local periods = floor((`last' - `first') / `step') + 1
        if `periods' > 1000 {
            display as error "that makes `periods' time windows; use a larger step()"
            exit 198
        }
        quietly levelsof actor, local(x)
        local actors = r(r)
        quietly levelsof concept, local(x)
        local concepts = r(r)
        tempfile all
        local made 0
        forvalues p = 1/`periods' {
            preserve
            local start = `first' + (`p' - 1) * `step'
            if `window' > 0 quietly keep if time >= `start' & time < `start' + `window'
            if _N {
                if "`network'" == "affiliation" _tx_affiliation
                else _tx_onemode, network(`network') nodes(`nodes') normalize(`normalize') decay(`decay') ///
                    signed(`="`agree'" != ""')
                if _N {
                    if `window' > 0 quietly generate double period = `start'
                    if `made' quietly append using `all'
                    quietly save `all', replace
                    local made 1
                }
            }
            restore
        }
        if !`made' {
            display as error "no ties: no two `nodes' meet the condition"
            exit 2000
        }
        quietly use `all', clear
        if `window' > 0 {
            format period `form'
            order period
            sort period from to
        }
        else sort from to
        local ties = _N
    }
    capture frame drop `frame'
    frame copy `data' `frame'
    display as text "frame " as result "`frame'" as text ": " as result `ties' as text " ties (`network' network" ///
        cond("`network'" == "affiliation", "", " of `nodes'") ") from " as result `statements' as text ///
        " statements by " as result `actors' as text " actors on " as result `concepts' as text " concepts"
    return scalar N_ties = `ties'
    return scalar N_statements = `statements'
    return scalar N_actors = `actors'
    return scalar N_concepts = `concepts'
end

* actor-concept ties: how often each actor agrees and disagrees with each concept
program define _tx_affiliation
    version 17.0
    quietly generate long agree = stance == 1
    quietly generate long disagree = stance == 0
    collapse (sum) agree disagree, by(actor concept)
    quietly generate double weight = agree - disagree
    rename (actor concept) (from to)
    order from to weight agree disagree
end

program define _tx_onemode
    version 17.0
    syntax, NETwork(string) NODes(string) NORMalize(string) DECay(real) SIGNed(integer)
    * node: what the network connects; tie: what two nodes have to share
    if "`nodes'" == "actors" {
        quietly generate node = actor
        quietly egen long item = group(concept)
    }
    else {
        quietly generate node = concept
        if `signed' quietly replace node = concept + cond(stance, " (+)", " (-)")
        quietly egen long item = group(actor)
        quietly replace stance = 1
    }
    keep node item stance time concept
    * without decay only whether a node holds a position counts, not how often it says so
    if `decay' == 0 quietly replace time = 0
    quietly duplicates drop node item stance time, force

    * activity: positions held (for jaccard and cosine), different concepts (for the average)
    tempfile positions concepts statements
    preserve
    contract node item stance, freq(times)
    contract node, freq(held)
    quietly save `positions'
    restore, preserve
    contract node item, freq(times)
    contract node, freq(different)
    quietly save `concepts'
    restore

    keep node item stance time
    quietly save `statements'
    tempfile congruence
    local parts = cond("`network'" == "subtract", "congruence conflict", "`network'")
    local n 0
    foreach part of local parts {
        quietly use `statements', clear
        if "`part'" == "conflict" quietly replace stance = 1 - stance
        rename (node time) (from time1)
        tempfile left
        quietly save `left'
        quietly use `statements', clear
        rename (node time) (to time2)
        joinby item stance using `left'
        quietly keep if from < to
        local found = _N
        if `found' {
            * one contribution per shared position: 1, or less the further apart the closest two statements are
            quietly generate double weight = exp(-`decay' * abs(time1 - time2))
            collapse (max) weight, by(from to item stance)
            collapse (sum) weight, by(from to)
        }
        else {
            clear
            quietly set obs 0
            quietly generate str1 from = ""
            quietly generate str1 to = ""
            quietly generate double weight = .
        }
        if "`network'" == "subtract" & "`part'" == "congruence" quietly save `congruence'
    }
    if "`network'" == "subtract" {
        quietly replace weight = -weight
        quietly append using `congruence'
        if _N collapse (sum) weight, by(from to)
    }
    if !_N exit
    if "`normalize'" != "none" {
        local which = cond("`normalize'" == "average", "different", "held")
        local file = cond("`normalize'" == "average", "`concepts'", "`positions'")
        foreach end in from to {
            rename `end' node
            quietly merge m:1 node using `file', keep(match) nogenerate
            rename (node `which') (`end' n_`end')
        }
        if "`normalize'" == "average" quietly replace weight = weight / ((n_from + n_to) / 2)
        else if "`normalize'" == "jaccard" quietly replace weight = weight / (n_from + n_to - weight)
        else quietly replace weight = weight / sqrt(n_from * n_to)
        drop n_from n_to
    }
    order from to weight
end
