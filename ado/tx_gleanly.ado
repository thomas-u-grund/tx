*! version 0.9.0
* tx gleanly: collect texts with the gleanly package and declare them as tx text.
program define tx_gleanly, rclass
    version 17.0
    capture which gleanly
    if _rc {
        display as error "tx gleanly needs the gleanly package, which is not installed"
        display as error "tx install installs it"
        exit 199
    }
    gettoken source rest : 0, parse(" ,")
    local source = lower(`"`source'"')
    capture noisily gleanly `macval(0)'
    if _rc exit _rc
    return add
    * commands that collect nothing leave the data as they were
    if inlist(`"`source'"', "keys", "version", "status", "lookup", "instance", "login", "logout", "config", "setkey") exit
    if inlist(`"`source'"', "attributes", "update") exit
    * gleanly sets r(N) when the texts are in the data
    if "`return(N)'" == "" exit
    capture confirm variable text id platform, exact
    if _rc exit
    if _N quietly tx set text, id(id)
end
