args plugin models ref
clear all
set more off
program tx_llm, plugin using("`plugin'")
mata:
void read_lines(string scalar path)
{
    real scalar fh
    string matrix line
    string colvector all
    fh = fopen(path, "r")
    all = J(0, 1, "")
    while ((line = fget(fh)) != J(0, 0, "")) all = all \ line
    fclose(fh)
    st_addobs(rows(all))
    (void) st_addvar("strL", "text")
    st_sstore(., "text", all)
}
end
foreach m in minilm sst2 {
    clear
    mata: read_lines("`ref'/bench.txt")
    gen double ntok = .
    local rank = "`m'" == "sst2"
    local k = cond(`rank', 2, 384)
    local outs
    forvalues i = 1/`k' {
        quietly gen double e`i' = .
        local outs `outs' e`i'
    }
    foreach gpu in 0 1 {
        foreach threads in 6 12 {
            foreach batch in 256 512 1024 4096 {
                if `gpu' & `threads' == 12 continue
                plugin call tx_llm, load "`models'/`m'.gguf" `gpu' `rank' `threads' `batch'
                plugin call tx_llm text ntok `outs', run 512
                local rate = strofreal(2000/`secs', "%6.0f")
                display "R `m' gpu`gpu' t`threads' b`batch' `=trim("`rate'")'"
            }
        }
    }
}
exit, clear STATA
