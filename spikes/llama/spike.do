* args: plugin, folder with models, folder with reference files, output folder
args plugin models ref out
clear all
set more off
program tx_llm, plugin using("`plugin'")

mata:
void read_lines(string scalar path)
{
    real scalar fh, n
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

* 1. correctness, CPU and GPU
foreach gpu in 0 1 {
    clear
    mata: read_lines("`ref'/texts.txt")
    plugin call tx_llm, load "`models'/minilm.gguf" `gpu' 0 6
    gen double ntok = .
    forvalues k = 1/`n_embd' {
        quietly gen double e`k' = .
    }
    plugin call tx_llm text ntok e1-e`n_embd', run 256
    quietly export delimited e1-e`n_embd' using "`out'/emb_gpu`gpu'.csv", replace
    drop e1-e`n_embd' ntok

    plugin call tx_llm, load "`models'/sst2.gguf" `gpu' 1 6
    display "RESULT n_cls `n_cls'"
    gen double ntok = .
    gen double p1 = .
    gen double p2 = .
    plugin call tx_llm text ntok p1 p2, run 512
    quietly export delimited ntok p1 p2 using "`out'/cls_gpu`gpu'.csv", replace
}

* 2. speed: 2,000 documents of 150 words
foreach gpu in 0 1 {
    foreach m in minilm sst2 {
        clear
        mata: read_lines("`ref'/bench.txt")
        local rank = "`m'" == "sst2"
        local maxlen = cond(`rank', 512, 256)
        plugin call tx_llm, load "`models'/`m'.gguf" `gpu' `rank' 6
        gen double ntok = .
        local outs
        local k = cond(`rank', 2, `n_embd')
        forvalues i = 1/`k' {
            quietly gen double e`i' = .
            local outs `outs' e`i'
        }
        plugin call tx_llm text ntok `outs', run `maxlen'
        display "RESULT speed model `m' gpu `gpu' secs `secs' tokens `tokens' docs_per_s " %6.0f 2000/`secs'
    }
}

* 3. repeated load and free, then clear all, then a model left loaded at exit
forvalues i = 1/20 {
    plugin call tx_llm, load "`models'/minilm.gguf" 1 0 6
    plugin call tx_llm, free
}
display "RESULT reload_20 ok"
plugin call tx_llm, load "`models'/minilm.gguf" 1 0 6
clear all
program tx_llm, plugin using("`plugin'")
plugin call tx_llm, load "`models'/minilm.gguf" 1 0 6
display "RESULT reload_after_clear_all ok"
display "RESULT done_leaving_model_loaded"
exit, clear STATA
