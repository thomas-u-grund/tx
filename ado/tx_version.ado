*! version 0.9.0
program define tx_version, rclass
    version 17.0
    syntax
    _tx_core, request(version)
    display as text "tx " as result "`r(version)'" as text " (`r(platform)', `r(threads)' threads)"
    return scalar threads = real("`r(threads)'")
    return scalar protocol = real("`r(protocol)'")
    return local platform "`r(platform)'"
    return local version "`r(version)'"
end
