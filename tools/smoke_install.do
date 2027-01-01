* A fresh install of every package into an empty PLUS folder, and a few commands.
*   from an empty scratch folder:  stata-mp -b do <repo>/tools/smoke_install.do <tx folder or URL> <txdata folder or URL>
args from data
clear all
set more off
sysdir set PLUS "`c(pwd)'/plus"
foreach package in tx txhelp txnn txllm txen txpdf {
    * txpdf has no plugin for Linux (batch Stata on a Mac reports c(os) as Unix, so the machine type is read too)
    if "`package'" == "txpdf" & c(os) != "Windows" & !(c(os) == "MacOSX" | strpos(c(machine_type), "Mac") == 1) continue
    net install `package', from("`from'") replace
}
net install txdata, from("`data'") replace
tx version
tx webuse reviews, clear
tx token, name(w)
tx dtm, name(m) tokens(w)
tx sentiment
tx annotate, tokens(w) tagger(english) frame(a)
display "PASS smoke_install"
exit, clear STATA
