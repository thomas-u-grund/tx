*! version 0.9.0
* Coordinates for place names, from a gazetteer file in the format of GeoNames.
*   tx geocode namevar [if] [in], GAZetteer(file) [generate(stub) countries(codes) replace]
program define tx_geocode, rclass
    version 17.0
    syntax varname(string) [if] [in], GAZetteer(string) [GENerate(name) COUNtries(string) REPLACE]
    if "`generate'" == "" local generate geo_
    local new `generate'lat `generate'lon `generate'name `generate'country `generate'pop `generate'n
    foreach v of local new {
        if "`replace'" == "" confirm new variable `v'
        else if "`v'" == "`varlist'" {
            display as error "generate() would overwrite the variable with the names"
            exit 198
        }
    }
    confirm file `"`gazetteer'"'
    local countries = strupper(`"`countries'"')
    marksample touse, strok

    * the names to look up, without "the" and a possessive ending
    tempvar key row
    quietly generate strL `key' = ustrlower(ustrtrim(ustrregexra(`varlist', "['’]s?$", ""))) if `touse'
    quietly replace `key' = substr(`key', 5, .) if substr(`key', 1, 4) == "the "
    quietly count if `touse' & `key' != ""
    local asked = r(N)
    if !`asked' {
        display as error "no place names in the observations selected"
        exit 2000
    }

    tempname gaz best
    frame create `gaz'
    frame `gaz' {
        quietly import delimited using `"`gazetteer'"', delimiters("\t") varnames(nonames) bindquote(nobind) ///
            encoding(utf-8) stringcols(_all) clear
        capture confirm variable v15
        if _rc {
            display as error "the gazetteer is not in the format of GeoNames: 19 columns separated by tabs"
            exit 459
        }
        if "`countries'" != "" {
            tempvar keep
            quietly generate byte `keep' = 0
            foreach c of local countries {
                quietly replace `keep' = 1 if v9 == "`c'"
            }
            quietly keep if `keep'
        }
        quietly generate double lat = real(v5)
        quietly generate double lon = real(v6)
        quietly generate double pop = real(v15)
        quietly replace pop = 0 if missing(pop)
        quietly drop if missing(lat, lon)
    }
    frame create `best' strL key long(row n)
    mata: _tx_geocode("`gaz'", "`best'", "`key'")

    foreach v of local new {
        capture confirm variable `v', exact
        if !_rc drop `v'
    }
    quietly generate double `generate'lat = .
    quietly generate double `generate'lon = .
    quietly generate strL `generate'name = ""
    quietly generate strL `generate'country = ""
    quietly generate double `generate'pop = .
    quietly generate long `generate'n = .
    mata: _tx_geocode_fill("`gaz'", "`best'", "`key'", "`generate'")
    quietly compress `generate'name `generate'country
    quietly replace `generate'n = 0 if `touse' & `key' != "" & missing(`generate'n)
    format `generate'lat `generate'lon %9.4f
    format `generate'pop %12.0fc
    label variable `generate'lat "latitude of the place matched"
    label variable `generate'lon "longitude of the place matched"
    label variable `generate'name "name of the place in the gazetteer"
    label variable `generate'country "country code of the place"
    label variable `generate'pop "population of the place"
    label variable `generate'n "number of places with this name"

    quietly count if `touse' & `key' != "" & `generate'n > 0
    local found = r(N)
    quietly count if `touse' & `key' != "" & `generate'n > 1 & !missing(`generate'n)
    local shared = r(N)
    display as text "place names: " as result `asked' as text "   found: " as result `found' ///
        as text "   not in the gazetteer: " as result `asked' - `found'
    if `shared' {
        display as error "warning: `shared' of the names found are borne by more than one place; the one with most"
        display as error "inhabitants was taken, which may be the wrong one. Look at them: list if `generate'n > 1"
    }
    return scalar N = `asked'
    return scalar N_found = `found'
    return scalar N_ambiguous = `shared'
end

version 17.0
mata:
// the parts of a list separated by commas
string colvector _tx_commas(string scalar s)
{
    transmorphic t
    string colvector parts

    if (s == "") return(J(0, 1, ""))
    t = tokeninit("", ",", J(1, 0, ""))
    tokenset(t, s)
    parts = tokengetall(t)'
    return(select(parts, parts :!= ","))
}

// For every name wanted, the place with most inhabitants among those whose name it is; only where there is none, among
// those that have it as another name. n counts the places at that level.
void _tx_geocode(string scalar gaz, string scalar best, string scalar keyvar)
{
    string colvector wanted, name, ascii, other, list
    real colvector pop
    transmorphic ask, level, row, n, seen
    string scalar here, k
    real scalar i, j, s

    wanted = st_sdata(., keyvar)
    ask = asarray_create()
    for (i = 1; i <= rows(wanted); i++) if (wanted[i] != "") asarray(ask, wanted[i], 1)
    here = st_framecurrent()
    st_framecurrent(gaz)
    name = st_sdata(., "v2")
    ascii = st_sdata(., "v3")
    other = st_sdata(., "v4")
    pop = st_data(., "pop")
    level = asarray_create()
    row = asarray_create()
    n = asarray_create()
    // level 1: the place's own name; level 2: another of its names
    for (s = 1; s <= 2; s++) {
        for (i = 1; i <= rows(name); i++) {
            if (s == 1) list = ustrlower(name[i]) \ ustrlower(ascii[i])
            else list = ustrlower(_tx_commas(other[i]))
            seen = asarray_create()
            for (j = 1; j <= rows(list); j++) {
                k = list[j]
                if (k == "" | !asarray_contains(ask, k) | asarray_contains(seen, k)) continue
                asarray(seen, k, 1)
                if (!asarray_contains(level, k)) {
                    asarray(level, k, s)
                    asarray(row, k, i)
                    asarray(n, k, 1)
                }
                else if (asarray(level, k) == s) {
                    asarray(n, k, asarray(n, k) + 1)
                    if (pop[i] > pop[asarray(row, k)]) asarray(row, k, i)
                }
            }
        }
    }
    list = asarray_keys(level)
    st_framecurrent(best)
    st_addobs(rows(list))
    for (i = 1; i <= rows(list); i++) {
        st_sstore(i, "key", list[i])
        st_store(i, "row", asarray(row, list[i]))
        st_store(i, "n", asarray(n, list[i]))
    }
    st_framecurrent(here)
}

void _tx_geocode_fill(string scalar gaz, string scalar best, string scalar keyvar, string scalar stub)
{
    string colvector wanted, keys, name, country
    real colvector row, n, lat, lon, pop
    transmorphic at
    string scalar here
    real scalar i, j, r

    wanted = st_sdata(., keyvar)
    here = st_framecurrent()
    st_framecurrent(best)
    keys = st_sdata(., "key")
    row = st_data(., "row")
    n = st_data(., "n")
    st_framecurrent(gaz)
    name = st_sdata(., "v2")
    country = st_sdata(., "v9")
    lat = st_data(., "lat")
    lon = st_data(., "lon")
    pop = st_data(., "pop")
    st_framecurrent(here)
    at = asarray_create()
    for (i = 1; i <= rows(keys); i++) asarray(at, keys[i], i)
    for (i = 1; i <= rows(wanted); i++) {
        if (wanted[i] == "" | !asarray_contains(at, wanted[i])) continue
        j = asarray(at, wanted[i])
        r = row[j]
        st_store(i, stub + "lat", lat[r])
        st_store(i, stub + "lon", lon[r])
        st_sstore(i, stub + "name", name[r])
        st_sstore(i, stub + "country", country[r])
        st_store(i, stub + "pop", pop[r])
        st_store(i, stub + "n", n[j])
    }
}
end
