*! version 0.9.0
* The text of a picture or a PDF, read by optical character recognition, written to the file target. The only file
* that loads the OCR plugin. Returns r(pages) and r(ocr), the pages that had to be recognised.
program define _tx_ocr, rclass
    version 17.0
    args source target every
    capture findfile txocr.plugin
    if _rc {
        display as error "tx: OCR is not installed: type tx install (it exists only for Macs with Apple silicon)"
        exit 601
    }
    local path `"`r(fn)'"'
    capture findfile tx_eng.traineddata
    if _rc {
        display as error "tx: the English OCR model is not installed: type tx install"
        exit 601
    }
    local model `"`r(fn)'"'
    mata: st_local("folder", _tx_folder(st_local("model")))
    if `"`folder'"' == "" local folder .
    capture program tx_ocr_p, plugin using(`"`path'"')
    if _rc & _rc != 110 {
        local rc = _rc
        display as error `"tx: could not load `path' (error `rc'); it needs the package txpdf and macOS 13 or later"'
        exit 498
    }
    global TX_ARG : copy local source
    global TX_ARG2 : copy local target
    global TX_ARG3 : copy local folder
    local tx_pages 0
    local tx_ocr 0
    capture noisily plugin call tx_ocr_p, tx_eng 300 `=cond("`every'" == "", 0, 1)'
    local rc = _rc
    macro drop TX_ARG TX_ARG2 TX_ARG3
    if `rc' exit `rc'
    return scalar pages = `tx_pages'
    return scalar ocr = `tx_ocr'
end

version 17.0
mata:
string scalar _tx_folder(string scalar path)
{
    string scalar folder, name
    pragma unset folder
    pragma unset name
    pathsplit(path, folder, name)
    return(folder)
}
end
