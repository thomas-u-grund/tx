*! version 0.9.0
* sha256 by the program the operating system has for it
program define _tx_sha256, rclass
    version 17.0
    args path
    tempfile out
    if c(os) == "Windows" quietly shell certutil -hashfile "`path'" SHA256 > "`out'"
    else if (c(os) == "MacOSX" | strpos(c(machine_type), "Mac") == 1) quietly shell shasum -a 256 "`path'" > "`out'"
    else quietly shell sha256sum "`path'" > "`out'"
    mata: st_local("sum", _tx_sha256_of(st_local("out")))
    if "`sum'" == "" {
        display as error "could not compute the checksum of the file"
        exit 498
    }
    return local sha256 `sum'
end

version 17.0
mata:
string scalar _tx_sha256_of(string scalar path)
{
    string colvector lines
    string scalar word
    real scalar i

    if (!fileexists(path)) return("")
    lines = cat(path)
    for (i = 1; i <= rows(lines); i++) {
        word = strlower(subinstr(lines[i], " ", ""))
        if (cols(tokens(lines[i]))) if (strlen(tokens(lines[i])[1]) == 64) word = strlower(tokens(lines[i])[1])
        word = subinstr(word, char(92), "")
        if (strlen(word) == 64 & regexm(word, "^[0-9a-f]+$")) return(word)
    }
    return("")
}
end
