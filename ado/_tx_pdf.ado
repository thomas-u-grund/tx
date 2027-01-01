*! version 0.9.0
* The text of a PDF file, written to the file target. The only file that loads the PDF plugin.
program define _tx_pdf
    version 17.0
    args source target
    capture findfile txpdf.plugin
    if _rc {
        display as error "tx: PDF reading is not installed: type tx install (it exists for macOS and Windows)"
        exit 601
    }
    local path `"`r(fn)'"'
    capture program tx_pdf_p, plugin using(`"`path'"')
    if _rc & _rc != 110 {
        local rc = _rc
        display as error `"tx: could not load `path' (error `rc'); on a Mac it needs macOS 13 or later"'
        exit 498
    }
    global TX_ARG : copy local source
    global TX_ARG2 : copy local target
    capture noisily plugin call tx_pdf_p
    local rc = _rc
    macro drop TX_ARG TX_ARG2
    if `rc' exit `rc'
end
