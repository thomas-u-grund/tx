*! version 0.9.0
* Dispatcher only: tx <sub> ... runs tx_<sub> ...
program define tx
    version 17.0
    gettoken sub 0 : 0, parse(" ,")
    if `"`sub'"' == "" | `"`sub'"' == "," {
        display as error "tx: subcommand required; see {help tx}"
        exit 198
    }
    capture confirm name `sub'
    if !_rc capture which tx_`sub'
    if _rc {
        if inlist("`sub'", "setup", "embed", "classify", "explain", "finetune") {
            display as error "tx `sub' is in the package txnn, which is not installed: type tx install"
            exit 199
        }
        if "`sub'" == "llm" {
            display as error "tx llm is in the package txllm, which is not installed: type tx install"
            exit 199
        }
        display as error `"tx: unknown subcommand `sub'"'
        exit 199
    }
    tx_`sub' `macval(0)'
end
