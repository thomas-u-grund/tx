*! version 0.9.0
* Where model files live, and which file a model() option means. Returns r(folder), and r(path) and r(name)
* when a model is named. The global TX_MODELS overrides the folder.
program define _tx_model, rclass
    version 17.0
    syntax [, MODel(string)]
    local folder `"$TX_MODELS"'
    if `"`folder'"' == "" local folder `"`c(sysdir_personal)'txmodels"'
    return local folder `"`folder'"'
    if `"`model'"' == "" exit
    capture confirm file `"`model'"'
    if !_rc local path `"`model'"'
    else {
        local path `"`folder'/`model'.gguf"'
        capture confirm file `"`path'"'
        if _rc {
            display as error `"model `model' is not a file and is not installed; see {help tx setup}"'
            exit 601
        }
    }
    mata: st_local("name", pathrmsuffix(pathbasename(st_local("path"))))
    return local path `"`path'"'
    return local name `"`=subinstr(`"`name'"', " ", "_", .)'"'
end
