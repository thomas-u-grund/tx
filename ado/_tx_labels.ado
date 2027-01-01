*! version 0.9.0
* A document variable as text, the way it is shown: value labels for numbers that have them.
program define _tx_labels
    version 17.0
    syntax varname, GENerate(name)
    capture confirm numeric variable `varlist'
    if _rc {
        quietly generate strL `generate' = `varlist'
    }
    else if "`: value label `varlist''" != "" {
        quietly decode `varlist', generate(`generate')
        quietly replace `generate' = strofreal(`varlist', "%20.0g") if `generate' == "" & !missing(`varlist')
    }
    else {
        quietly generate str32 `generate' = cond(missing(`varlist'), "", strtrim(strofreal(`varlist', "%20.0g")))
    }
    quietly compress `generate'
end
