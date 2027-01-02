{smcl}
{* *! version 0.9.0  31dec2026}{...}

{title:tx {hline 2} text analysis for Stata}

{pstd}
{cmd:tx} analyses English text held in string variables: speeches, reviews, survey answers, news, court decisions.
You can read the texts, count them, score them with dictionaries, find topics, place documents on a scale, code them by
hand or with an AI model, and use the result in a regression that allows for the errors of the codes. Results are
ordinary variables, frames and graphs. It is free software (GPL-3 or later).

{pstd}Website: {browse "https://txcommands.org/":txcommands.org} {hline 1}
{browse "https://txcommands.org/tutorials.html":tutorials} {hline 1}
{browse "https://txcommands.org/tx-view-demo.html":try the text viewer} {hline 1}
{browse "https://github.com/thomas-u-grund/tx/discussions":questions and discussion}{p_end}

{col 14}Section{col 25}Description
{col 14}{hline 52}
{help txintro:{col 14}{bf:[TX-1]}{col 25}{bf:Introduction: what text analysis is and how tx works}}
{help txtopical:{col 14}{bf:[TX-2]}{col 25}{bf:Commands by topic}}
{help txalphabetical:{col 14}{bf:[TX-3]}{col 25}{bf:Commands in alphabetical order}}
{help txstart:{col 14}{bf:[TX-4]}{col 25}{bf:Getting started}}
{help txinstall:{col 14}{bf:[TX-5]}{col 25}{bf:Installation, requirements}}

{title:Try it}

{pstd}Click the commands in turn.{p_end}

{p 8 12 2}{stata "tx webuse inaugural, clear":. tx webuse inaugural, clear}{p_end}
{p 8 12 2}{stata "tx view speech, show(year president) sentiment names":. tx view speech, show(year president) sentiment names}{p_end}
{p 8 12 2}{stata "tx token, name(words) stopwords(english) replace":. tx token, name(words) stopwords(english) replace}{p_end}
{p 8 12 2}{stata "tx dtm, name(m) tokens(words) replace":. tx dtm, name(m) tokens(words) replace}{p_end}
{p 8 12 2}{stata "tx freq, dtm(m) by(party) top(5)":. tx freq, dtm(m) by(party) top(5)}{p_end}
{p 8 12 2}{stata "tx plot cloud, dtm(m) top(80) vertical(30)":. tx plot cloud, dtm(m) top(80) vertical(30)}{p_end}

{title:What can I do with tx?}

{p2colset 5 45 47 2}{...}
{p2col:Read whole texts, mark and code them}{helpb tx_view:tx view}{p_end}
{p2col:Load files, spreadsheets, PDFs, scans}{helpb tx_import:tx import}{p_end}
{p2col:Collect texts from the web}{helpb tx_gleanly:tx gleanly}{p_end}
{p2col:Count, search and compare words}{helpb tx_freq:tx freq}, {helpb tx_kwic:tx kwic}, {helpb tx_keyness:tx keyness}{p_end}
{p2col:Use a word list, or measure sentiment}{helpb tx_dict:tx dict}, {helpb tx_sentiment:tx sentiment}{p_end}
{p2col:Find topics}{helpb tx_lda:tx lda}, {helpb tx_stm:tx stm}{p_end}
{p2col:Place documents on a scale}{helpb tx_scale:tx scale}{p_end}
{p2col:Code by hand, then train a classifier}{helpb tx_gold:tx gold}, {helpb tx_train:tx train}{p_end}
{p2col:Let an AI model code the texts}{helpb tx_llm:tx llm}{p_end}
{p2col:AI models on your own computer}{helpb tx_setup:tx setup}, {helpb tx_embed:tx embed}, {helpb tx_classify:tx classify}{p_end}
{p2col:Correct regressions for coding errors}{helpb tx_ppi:tx ppi}, {helpb tx_dsl:tx dsl}{p_end}
{p2col:Lemmas, parts of speech, names}{helpb tx_annotate:tx annotate} (English and 11 other languages){p_end}
{p2col:Find similar and copied texts}{helpb tx_dup:tx dup}, {helpb tx_reuse:tx reuse}, {helpb tx_map:tx map}{p_end}
{p2col:Text and discourse networks}{helpb tx_network:tx network}, {helpb tx_discourse:tx discourse}{p_end}
{p2colreset}{...}

{pstd}Nearly every command has a dialog box, under {bf:User > Text analysis} (see {helpb tx_menu:tx menu}).{p_end}

{title:What does tx work with?}

{pstd}
A {it:document} is one observation: its text sits in a string variable and one variable identifies it. {helpb tx_set:tx set}
says which variables those are, once. Two things are built from the texts and kept outside the dataset, under a name
you choose: a table of {it:tokens} (the words of each document in order, {helpb tx_token:tx token}) and a
{it:document-term matrix} (how often each word occurs in each document, {helpb tx_dtm:tx dtm}). Commands take them in
{opt tokens()} and {opt dtm()}. {helpb tx_dir:tx dir} lists them and {helpb tx_save:tx save} keeps them.

{title:Where do my texts go?}

{pstd}
They stay on your computer, except when you ask {helpb tx_llm:tx llm} to use an online AI service, which then receives
them. With {cmd:provider(ollama)} the AI model runs on your own computer. {cmd:dryrun} shows what would be sent.

{title:Where to go}

{p2colset 5 38 40 2}{...}
{p2col:New to text analysis}{helpb txintro:[TX-1] Introduction}{p_end}
{p2col:New to tx}{helpb txstart:[TX-4] Getting started}{p_end}
{p2col:You know what you want to do}{helpb txtopical:[TX-2] Commands by topic}{p_end}
{p2col:You know the command}{helpb txalphabetical:[TX-3] Alphabetical list}{p_end}
{p2colreset}{...}

{title:Citing tx}

{pstd}
Grund, T. U. (2027). {it:tx: Text analysis in Stata} (version 0.9.0) [Computer software]. Zenodo.
{browse "https://doi.org/10.5281/zenodo.25881316":https://doi.org/10.5281/zenodo.25881316}.
When you use a method, cite its authors too; the help file of the command names them.

{title:Third-party software}

{pstd}
The licences of the software included are in {cmd:tx_thirdparty.txt}, installed with the package.

{pstd}This is a beta: syntax and results may still change. Check results before you rely on them.{p_end}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
