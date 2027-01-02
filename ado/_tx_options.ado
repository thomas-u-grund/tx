*! version 0.9.0
* Tokenising options to the name=value words the plugin reads. Returns r(words) and r(text).
program define _tx_options, rclass
    version 17.0
    syntax [, noLOWER PUNCT NUMbers(string) URLs(string) HYphens(string) STOPwords(string asis) LANGuage(string) STEM LEMMA NGrams(numlist integer >=1 <=10) ///
        SKIP(numlist integer >=0 <=20) CHARacters(integer 0) MINLength(integer 0) MAXLength(integer 0) ///
        KEEP(string asis) DROP(string asis) PHRases(string asis) SUBstitute(string asis)]

    if `characters' & ("`numbers'" == "drop" | "`urls'" == "drop") {
        display as error "numbers(drop) and urls(drop) do not go with characters()"
        exit 198
    }
    foreach o in numbers urls {
        if "``o''" == "" local `o' keep
        if !inlist("``o''", "keep", "drop") {
            display as error "`o'() takes keep or drop"
            exit 198
        }
    }
    if "`hyphens'" == "" local hyphens keep
    if !inlist("`hyphens'", "keep", "split") {
        display as error "hyphens() takes keep or split"
        exit 198
    }
    local stop : copy local stopwords
    local stop `stop'
    if `"`stop'"' == "" local stop none
    local languages english german french spanish italian portuguese dutch swedish norwegian danish finnish russian
    local lowstop = lower(`"`stop'"')
    if `: list lowstop in languages' local stop `lowstop'
    if `"`stop'"' != "none" & !`: list stop in languages' {
        confirm file `"`stop'"'
    }
    if "`language'" == "" local language english
    local language = lower("`language'")
    if !`: list language in languages' {
        display as error "language() takes one of: `languages'"
        exit 198
    }
    if "`language'" != "english" & "`lemma'" != "" {
        _tx_language `language'
        capture findfile tx_`r(code)'.txlemma
        if _rc {
            display as error "the `language' lemmas are not installed: type tx install, languages(`language')"
            exit 601
        }
    }
    if "`ngrams'" == "" local ngrams 1
    local grams : subinstr local ngrams " " ",", all

    if `characters' < 0 | `characters' > 50 | `minlength' < 0 | `maxlength' < 0 {
        display as error "characters() must be 0 to 50; minlength() and maxlength() must not be negative"
        exit 198
    }
    if `maxlength' & `minlength' > `maxlength' {
        display as error "minlength() is above maxlength()"
        exit 198
    }
    if `characters' & ("`stem'`lemma'`skip'`punct'" != "" | `"`keep'`drop'`phrases'`substitute'"' != "" | `"`stop'"' != "none" ///
        | "`ngrams'" != "1" | `minlength' | `maxlength') {
        display as error "characters() makes runs of letters; only nolower and hyphens() go with it"
        exit 198
    }
    if "`skip'" != "" & "`ngrams'" == "1" {
        display as error "skip() needs ngrams() of 2 or more"
        exit 198
    }
    if "`stem'" != "" & "`lemma'" != "" {
        display as error "stem and lemma are two ways to the same end; give one"
        exit 198
    }
    * the options not in use are left out of what is recorded
    local extra
    local shown
    if "`lemma'" != "" {
        local extra `""lemma=1""'
        local shown lemma=1
    }
    if "`language'" != "english" {
        local extra `"`extra' "language=`language'""'
        local shown `shown' language=`language'
    }
    if "`skip'" != "" {
        local list : subinstr local skip " " ",", all
        local extra `"`extra' "skip=`list'""'
        local shown `shown' skip=`list'
    }
    foreach o in characters minlength maxlength {
        if ``o'' {
            local extra `"`extra' "`o'=``o''""'
            local shown `shown' `o'=``o''
        }
    }
    foreach o in keep drop {
        local v : copy local `o'
        local v `v'
        local v : subinstr local v `"""' "", all
        if `"`v'"' != "" {
            local list : list retokenize v
            local list : subinstr local list " " ",", all
            local extra `"`extra' "`o'=`list'""'
            local shown `shown' `o'=`list'
        }
    }
    local v : copy local phrases
    local v `v'
    if `"`v'"' != "" {
        confirm file `"`v'"'
        local extra `"`extra' "phrases=`v'""'
        local shown `shown' phrases=yes
    }
    local v : copy local substitute
    local v `v'
    if `"`v'"' != "" {
        confirm file `"`v'"'
        local extra `"`extra' "substitute=`v'""'
        local shown `shown' substitute=yes
    }
    local low = "`lower'" != "nolower"
    local pun = "`punct'" != ""
    local num = "`numbers'" == "keep"
    local url = "`urls'" == "keep"
    local hyp = "`hyphens'" == "keep"
    local st = "`stem'" != ""
    * the record of the options (tx describe): every one, defaults included, and the files and lists they use
    local full lower=`low' punct=`pun' numbers=`numbers' urls=`urls' hyphens=`hyphens' stem=`st' lemma=`=("`lemma'" != "")' language=`language' ngrams=`grams'
    local full `full' skip=`=cond("`skip'" == "", "none", subinstr(trim("`skip'"), " ", ",", .))' characters=`characters' minlength=`minlength' maxlength=`maxlength'
    foreach o in keep drop {
        if strpos(`" `shown'"', " `o'=") {
            local v : copy local `o'
            local v `v'
            local v : subinstr local v `"""' "", all
            local full `full' `o'=`: subinstr local v " " ",", all'
        }
        else local full `full' `o'=none
    }
    local resources
    if "`stem'" != "" local resources Snowball stemmer for `language';
    if "`lemma'" != "" {
        if "`language'" == "english" local resources `resources' English lemmas built into tx;
        else {
            _tx_language `language'
            quietly findfile tx_`r(code)'.txlemma
            _tx_prov stamp `"`r(fn)'"'
            local resources `resources' lemmas tx_`language' (checksum `r(checksum)');
        }
    }
    if `"`stop'"' == "none" local full `full' stopwords=none
    else if `: list stop in languages' {
        local full `full' stopwords=`stop'
        local resources `resources' `stop' stop word list built into tx;
    }
    foreach o in stop phrases substitute {
        local v : copy local `=cond("`o'" == "stop", "stopwords", "`o'")'
        local v `v'
        if `"`v'"' == "" | (`"`o'"' == "stop" & (`"`stop'"' == "none" | `: list stop in languages')) {
            if "`o'" != "stop" local full `full' `o'=none
            continue
        }
        mata: st_local("base", pathbasename(st_local("v")))
        _tx_prov stamp `"`v'"'
        local full `full' `=cond("`o'" == "stop", "stopwords", "`o'")'=file:`base'
        local resources `resources' `o' file `base' (checksum `r(checksum)');
    }
    return local full `"`full'"'
    return local resources `"`resources'"'

    * each word is quoted: plugin call would otherwise split it at the equals sign
    return local words `""lower=`low'" "punct=`pun'" "numbers=`num'" "urls=`url'" "hyphens=`hyp'" "stem=`st'" "stopwords=`stop'" "ngrams=`grams'" `extra'"'
    return local text `"lower=`low' punct=`pun' numbers=`numbers' urls=`urls' hyphens=`hyphens' stem=`st' stopwords=`stop' ngrams=`grams' `shown'"'
end
