*! version 0.9.0
* A structural topic model (Roberts, Stewart and Tingley), as R's stm fits it.
program define tx_stm, rclass
    version 17.0
    mata: st_local("cmdline", "tx stm" + (substr(st_local("0"), 1, 1) == "," ? "" : " ") + st_local("0"))
    mata: st_global("TX_P_TYPED", st_local("cmdline"))
    _tx_stm stm `macval(0)'
    return add
end
