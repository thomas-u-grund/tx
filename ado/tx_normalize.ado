*! version 0.9.0
* Informal writing turned into words.
*   tx normalize [varname] [if] [in], generate(name) [emoji emoticons slang contractions elongation hashtags urls
*       mentions drop words(file) replace]
program define tx_normalize, rclass
    version 17.0
    syntax [varname(string default=none)] [if] [in], GENerate(name) [REPLACE EMOJI EMOTicons SLang CONTRactions ELONGation ///
        HASHtags URLs MENTions DROP WORDS(string)]
    local kinds emoji emoticons slang contractions elongation hashtags urls mentions
    local any 0
    foreach k of local kinds {
        if "``k''" != "" local any 1
    }
    if !`any' & `"`words'"' == "" {
        foreach k in emoji emoticons slang contractions elongation {
            local `k' `k'
        }
    }
    local mask
    foreach k of local kinds {
        local mask `mask'`=cond("``k''" != "", "1", "0")'
    }
    local mask `mask'0
    if `"`words'"' != "" confirm file `"`words'"'
    local text `varlist'
    if "`text'" == "" {
        local text : char _dta[tx_text]
        if "`text'" == "" {
            display as error "name the text variable, or say which it is with tx set"
            exit 459
        }
        confirm string variable `text'
    }
    if "`generate'" == "`: char _dta[tx_id]'" {
        display as error "generate() would overwrite the variable that identifies the documents"
        exit 198
    }
    if "`replace'" == "" confirm new variable `generate'
    // only the variable of exactly this name: drop would take an abbreviation, such as b for body
    else if "`generate'" != "`text'" _tx_dropvar `generate'
    marksample touse, novarlist
    tempfile made
    _tx_core `text' if `touse', request(normalize) args("`mask'" "`=cond("`drop'" != "", 1, 0)'" `"`words'"' `"`made'"')
    local changed = `r(N_changed)'
    foreach k in `kinds' words {
        local n_`k' = `r(N_`k')'
    }
    if "`generate'" != "`text'" quietly generate strL `generate' = ""
    else quietly recast strL `generate'
    mata: _tx_normalize(st_local("made"), st_local("generate"))
    display as text "texts changed: " as result `changed'
    foreach k in `kinds' words {
        if `n_`k'' display as text %16s "`k'" "  " as result `n_`k''
        return scalar N_`k' = `n_`k''
    }
    return scalar N_changed = `changed'
end

version 17.0
mata:
void _tx_normalize(string scalar path, string scalar name)
{
    real scalar file, obs, bytes, var
    string scalar line

    var = st_varindex(name)
    file = fopen(path, "r")
    while ((line = fget(file)) != J(0, 0, "")) {
        obs = strtoreal(line)
        bytes = strtoreal(fget(file))
        st_sstore(obs, var, bytes ? fread(file, bytes) : "")
    }
    fclose(file)
}
end
