*! version 0.9.0
* Adds User > Text analysis to Stata's menu (written by tools/make_dialogs.py: change that file).
program define tx_menu
    version 17.0
    syntax [, PERManently REPLACE]
    if "`permanently'" != "" _tx_menu_profile
    if "$TX_MENU" != "" & "`replace'" == "" {
        display as text "the menu is there already: User > Text analysis"
        exit
    }
    capture window menu append submenu "stUser" "Text analysis"
    if _rc {
        display as text "menus are only in the windowed Stata: nothing added here"
        exit
    }
    window menu append submenu "Text analysis" "Load and prepare"
    window menu append item "Load and prepare" "Example datasets" "db tx_webuse"
    window menu append item "Load and prepare" "Import a folder of files" "db tx_import"
    window menu append item "Load and prepare" "Collect texts from the web" "db tx_gleanly"
    window menu append item "Load and prepare" "Declare the text" "db tx_set"
    window menu append item "Load and prepare" "Split or join documents" "db tx_reshape"
    window menu append item "Load and prepare" "Cut into words (tokens)" "db tx_token"
    window menu append item "Load and prepare" "Word matrix" "db tx_dtm"
    window menu append item "Load and prepare" "Export tokens or a matrix" "db tx_export"
    window menu append item "Load and prepare" "Detect the language" "db tx_language"
    window menu append item "Load and prepare" "Spelling suggestions" "db tx_spell"
    window menu append item "Load and prepare" "Clean social media text" "db tx_normalize"
    window menu append item "Load and prepare" "Language exercises" "db tx_exercise"
    window menu append submenu "Text analysis" "Describe"
    window menu append item "Describe" "Read texts in the browser" "db tx_view"
    window menu append item "Describe" "Term frequencies" "db tx_freq"
    window menu append item "Describe" "Keywords in context" "db tx_kwic"
    window menu append item "Describe" "Find patterns" "db tx_find"
    window menu append item "Describe" "Keyness: what sets a group apart" "db tx_keyness"
    window menu append item "Describe" "Collocations" "db tx_collocations"
    window menu append item "Describe" "Text statistics and readability" "db tx_stats"
    window menu append item "Describe" "Summaries and keywords" "db tx_summarize"
    window menu append item "Describe" "Topic coherence" "db tx_coherence"
    window menu append submenu "Text analysis" "Dictionaries and similarity"
    window menu append item "Dictionaries and similarity" "Apply a dictionary" "db tx_dict"
    window menu append item "Dictionaries and similarity" "Build a dictionary" "db tx_dictlearn"
    window menu append item "Dictionaries and similarity" "Sentiment" "db tx_sentiment"
    window menu append item "Dictionaries and similarity" "Similar documents" "db tx_sim"
    window menu append item "Dictionaries and similarity" "String distance" "db tx_strdist"
    window menu append item "Dictionaries and similarity" "Reused passages" "db tx_reuse"
    window menu append item "Dictionaries and similarity" "Duplicates and near-duplicates" "db tx_dup"
    window menu append item "Dictionaries and similarity" "Association rules" "db tx_assoc"
    window menu append submenu "Text analysis" "Language analysis"
    window menu append item "Language analysis" "Parts of speech, lemmas, names" "db tx_annotate"
    window menu append item "Language analysis" "Coordinates for place names" "db tx_geocode"
    window menu append item "Language analysis" "Train a tagger" "db tx_tagger_train"
    window menu append item "Language analysis" "Test a tagger" "db tx_tagger_test"
    window menu append submenu "Text analysis" "Topic models"
    window menu append item "Topic models" "Topic model (LDA)" "db tx_lda"
    window menu append item "Topic models" "Structural topic model" "db tx_stm"
    window menu append item "Topic models" "Effects on topic use" "db tx_effect"
    window menu append item "Topic models" "How many topics?" "db tx_searchk"
    window menu append item "Topic models" "Topics of new documents" "db tx_newdocs"
    window menu append item "Topic models" "Permutation test" "db tx_permtest"
    window menu append item "Topic models" "Relational topic model" "db tx_rtm"
    window menu append item "Topic models" "Topics of relations" "db tx_nubbi"
    window menu append item "Topic models" "Hierarchical topics" "db tx_hlda"
    window menu append item "Topic models" "Latent semantic analysis" "db tx_lsa"
    window menu append item "Topic models" "Correspondence analysis" "db tx_ca"
    window menu append item "Topic models" "Topics from embeddings" "db tx_topics"
    window menu append submenu "Text analysis" "Scale, classify, predict"
    window menu append item "Scale, classify, predict" "Place documents on a scale" "db tx_scale"
    window menu append item "Scale, classify, predict" "Train a classifier" "db tx_train"
    window menu append item "Scale, classify, predict" "Classify new documents" "db tx_predict"
    window menu append item "Scale, classify, predict" "Download or install a model" "db tx_setup"
    window menu append item "Scale, classify, predict" "Document vectors (embeddings)" "db tx_embed"
    window menu append item "Scale, classify, predict" "Classify with a model" "db tx_classify"
    window menu append item "Scale, classify, predict" "Which words drove a classification" "db tx_explain"
    window menu append item "Scale, classify, predict" "Fine-tune a model on hand codes" "db tx_finetune"
    window menu append submenu "Text analysis" "Word vectors"
    window menu append item "Word vectors" "Word vectors" "db tx_vectors"
    window menu append item "Word vectors" "Similar words" "db tx_similar"
    window menu append item "Word vectors" "Phrase meaning" "db tx_compose"
    window menu append item "Word vectors" "Analogies" "db tx_analogy"
    window menu append item "Word vectors" "Regression on word meaning" "db tx_embedreg"
    window menu append submenu "Text analysis" "Networks"
    window menu append item "Networks" "Text network" "db tx_network"
    window menu append item "Networks" "Blockmodel of a network" "db tx_blockmodel"
    window menu append item "Networks" "Discourse network" "db tx_discourse"
    window menu append item "Networks" "Code statements by hand" "db tx_discourse_code"
    window menu append item "Networks" "Read coded statements" "db tx_discourse_import"
    window menu append submenu "Text analysis" "Pictures"
    window menu append item "Pictures" "Word cloud" "db tx_plot_cloud"
    window menu append item "Pictures" "Word tree" "db tx_plot_wordtree"
    window menu append item "Pictures" "Keyness plot" "db tx_plot_keyness"
    window menu append item "Pictures" "Zipf plot" "db tx_plot_zipf"
    window menu append item "Pictures" "Where words occur" "db tx_plot_dispersion"
    window menu append item "Pictures" "Positions on a scale" "db tx_plot_scale"
    window menu append item "Pictures" "Topic words" "db tx_plot_topics"
    window menu append item "Pictures" "Effects on topics" "db tx_plot_effects"
    window menu append item "Pictures" "Dendrogram" "db tx_plot_dendrogram"
    window menu append item "Pictures" "Heat map of similarities" "db tx_plot_heatmap"
    window menu append item "Pictures" "Browse topics in a web page" "db tx_plot_browser"
    window menu append item "Pictures" "Plot of numbers of topics" "db tx_plot_searchk"
    window menu append item "Pictures" "Map of documents" "db tx_plot_map"
    window menu append item "Pictures" "Correspondence analysis map" "db tx_plot_ca"
    window menu append item "Pictures" "Map documents" "db tx_map"
    window menu append submenu "Text analysis" "Coding and validation"
    window menu append item "Coding and validation" "Draw a sample to code" "db tx_gold_sample"
    window menu append item "Coding and validation" "Code by hand" "db tx_gold_code"
    window menu append item "Coding and validation" "Read the codes" "db tx_gold_import"
    window menu append item "Coding and validation" "Passages, word by word" "db tx_gold_words"
    window menu append item "Coding and validation" "Code with a language model" "db tx_llm_code"
    window menu append item "Coding and validation" "Extract information with a model" "db tx_llm_extract"
    window menu append item "Coding and validation" "Compare machine and hand codes" "db tx_validate"
    window menu append item "Coding and validation" "Regression with machine codes (PPI)" "db tx_ppi"
    window menu append item "Coding and validation" "Regression with machine codes (DSL)" "db tx_dsl"
    window menu append submenu "Text analysis" "Stored objects"
    window menu append item "Stored objects" "List stored objects" "db tx_dir"
    window menu append item "Stored objects" "Describe an object" "db tx_describe"
    window menu append item "Stored objects" "Drop objects" "db tx_drop"
    window menu append item "Stored objects" "Save objects to a file" "db tx_save"
    window menu append item "Stored objects" "Use saved objects" "db tx_use"
    window menu append item "Stored objects" "Install or update tx" "db tx_install"
    window menu append separator "Text analysis"
    window menu append item "Text analysis" "Getting started" "help txstart"
    window menu append item "Text analysis" "All commands" "help txtopical"
    window menu refresh
    global TX_MENU "1"
    display as text "added: User > Text analysis"
end

* the line that adds the menu at every start of Stata. Stata runs only the first profile.do it finds, so the line goes
* into the one there is (whatever is in it stays); only without any is one made, in the PERSONAL folder.
* The global TX_PROFILE names the file instead, for tests.
program _tx_menu_profile
    local line "capture noisily tx menu"
    local file `"$TX_PROFILE"'
    if `"`file'"' == "" {
        local home : environment HOME
        if c(os) == "Windows" local home : environment USERPROFILE
        foreach dir in `"`c(sysdir_stata)'"' `"`home'/Documents/Stata/"' `"`c(sysdir_site)'"' `"`c(sysdir_personal)'"' `"`c(sysdir_plus)'"' {
            capture confirm file `"`dir'profile.do"'
            if !_rc & `"`file'"' == "" local file `"`dir'profile.do"'
        }
        if `"`file'"' == "" {
            capture mkdir `"`c(sysdir_personal)'"'
            local file `"`c(sysdir_personal)'profile.do"'
        }
    }
    local found 0
    capture confirm file `"`file'"'
    local new = _rc != 0
    if !`new' mata: st_local("found", strofreal(anyof(strtrim(cat(st_local("file"))), st_local("line"))))
    if `found' {
        display as text "the menu is already added at every start, by " as result `"`file'"'
        exit
    }
    tempname fh
    capture file open `fh' using `"`file'"', write text append
    if _rc {
        display as error `"cannot write to `file': add the line {bf:`line'} to it yourself"'
        exit
    }
    file write `fh' _n "`line'" _n
    file close `fh'
    if `new' display as text "made " as result `"`file'"' as text " with the line " as result "`line'"
    else display as text "added the line " as result "`line'" as text " at the end of " as result `"`file'"'
    display as text "so the menu is there at every start of Stata; delete the line to stop"
end
