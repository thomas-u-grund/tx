{smcl}
{* *! version 0.9.0  31dec2026}{...}

{title:tx {hline 2} text analysis for Stata}

{pstd}
{cmd:tx} is for studying texts in Stata: speeches, reviews, open survey answers, news, court decisions. It is free
software (GPL-3 or later). It works on text held in string variables and is made for English; lemmas, parts of speech
and names also work in eleven other languages.

{pstd}This is a beta: syntax and results may still change. Check results before you rely on them.{p_end}

{title:The idea}

{pstd}
Reading is the best way to understand a text, but nobody can read ten thousand of them with the same care. Text analysis
turns texts into things that can be counted and compared: how often a word is used, which words occur together, how
alike two documents are, which category a document belongs to. These numbers then go into graphs, tables and
regressions like any other variable.

{pstd}
The numbers are a measurement of the texts, not the texts themselves, and a measurement can be wrong. A good study
therefore goes back and forth: it reads some documents, measures all of them, and then checks the measure against
what a person finds on reading. {cmd:tx} is built for that round trip. {helpb txintro:[TX-1] Introduction} explains the
ideas without assuming that you know them.

{title:How a study runs}

{pstd}{bf:1. Bring in the texts.} Each text is one observation, held in a string variable. Load a Stata dataset or a
spreadsheet as usual, read files and PDFs with {helpb tx_import:tx import}, or collect posts, reviews and speeches from
the web with {helpb tx_gleanly:tx gleanly}. Then tell {cmd:tx} once which variable holds the text and which identifies
the document: {helpb tx_set:tx set}.

{pstd}{bf:2. Read some of them.} {helpb tx_view:tx view} opens the whole texts in your browser, where the Data Editor
would show only their beginnings. {helpb tx_kwic:tx kwic} shows a word with the words around it.

{pstd}{bf:3. Prepare the words.} {helpb tx_token:tx token} splits the texts into words, and {helpb tx_dtm:tx dtm} counts
how often each word occurs in each document. What you leave out or treat as the same word here changes the results
later, so decide on purpose and report it.

{pstd}{bf:4. Measure.} Which method fits depends on the question. To see what is typical, count
({helpb tx_freq:tx freq}) and compare groups ({helpb tx_keyness:tx keyness}). If you know what you are looking for, use a
word list ({helpb tx_dict:tx dict}, {helpb tx_sentiment:tx sentiment}). If you do not, let a topic model suggest themes
({helpb tx_lda:tx lda}, {helpb tx_stm:tx stm}). To place authors or documents on a line, say from left to right, use
{helpb tx_scale:tx scale}.

{pstd}{bf:5. Code.} For categories of your own, code a sample by hand ({helpb tx_gold:tx gold}) and let a classifier
learn from it ({helpb tx_train:tx train}), or describe the categories in words and let an AI model apply them
({helpb tx_llm:tx llm}).

{pstd}{bf:6. Check, then use.} Compare the machine's codes with yours ({helpb tx_validate:tx validate}). In a regression,
{helpb tx_ppi:tx ppi} and {helpb tx_dsl:tx dsl} use the hand-coded sample to allow for the machine's mistakes.

{pstd}
There is more, from finding copied passages to discourse networks; see {helpb txtopical:[TX-4] Commands by topic}.
Nearly every command also has a dialog box, under {bf:User > Text analysis}.

{title:Try it}

{pstd}Click the commands in turn. They use the inaugural addresses of US presidents.{p_end}

{p 8 12 2}{stata "tx webuse inaugural, clear":. tx webuse inaugural, clear}{p_end}
{p 8 12 2}{stata "tx view speech, show(year president) sentiment names":. tx view speech, show(year president) sentiment names}{p_end}
{p 8 12 2}{stata "tx token, name(words) stopwords(english) replace":. tx token, name(words) stopwords(english) replace}{p_end}
{p 8 12 2}{stata "tx dtm, name(m) tokens(words) replace":. tx dtm, name(m) tokens(words) replace}{p_end}
{p 8 12 2}{stata "tx freq, dtm(m) by(party) top(5)":. tx freq, dtm(m) by(party) top(5)}{p_end}
{p 8 12 2}{stata "tx plot cloud, dtm(m) top(80) vertical(30)":. tx plot cloud, dtm(m) top(80) vertical(30)}{p_end}

{title:Where to read more}

{col 14}Section{col 25}Description
{col 14}{hline 52}
{help txintro:{col 14}{bf:[TX-1]}{col 25}{bf:Introduction: the ideas behind text analysis}}
{help txinstall:{col 14}{bf:[TX-2]}{col 25}{bf:Installation, requirements}}
{help txstart:{col 14}{bf:[TX-3]}{col 25}{bf:Getting started}}
{help txtopical:{col 14}{bf:[TX-4]}{col 25}{bf:Commands by topic}}
{help txalphabetical:{col 14}{bf:[TX-5]}{col 25}{bf:Commands in alphabetical order}}

{pstd}On the web: {browse "https://txcommands.org/":txcommands.org} {hline 1}
{browse "https://txcommands.org/tutorials.html":tutorials} {hline 1}
{browse "https://txcommands.org/tx-view-demo.html":try the text viewer} {hline 1}
{browse "https://github.com/thomas-u-grund/tx/discussions":questions and discussion}{p_end}

{title:Where do my texts go?}

{pstd}
They stay on your computer, except when you ask {helpb tx_llm:tx llm} to use an online AI service, which then receives
them. With {cmd:provider(ollama)} the AI model runs on your own computer. {cmd:dryrun} shows what would be sent.

{title:Citing tx}

{pstd}
Grund, T. U. (2027). {it:tx: Text analysis in Stata} (version 0.9.0) [Computer software]. Zenodo.
{browse "https://doi.org/10.5281/zenodo.25881316":https://doi.org/10.5281/zenodo.25881316}.
When you use a method, cite its authors too; the help file of the command names them.

{title:Third-party software}

{pstd}
The licences of the software included are in {browse "https://github.com/thomas-u-grund/tx/blob/main/ado/tx_thirdparty.txt":tx_thirdparty.txt}, installed with the package.

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
