{smcl}
{* *! version 0.9.0  31dec2026}{...}

{title:tx {hline 2} text analysis for Stata}

{pstd}
{cmd:tx} analyses English text held in string variables: speeches, reviews, survey answers, news, court decisions.
It counts words and dictionaries, scores sentiment, finds topics, places documents on a scale, learns categories from
hand codes, codes documents with language models and corrects regressions for the errors of machine codes. Results
are ordinary variables, frames and graphs. The work is done by compiled plugins; no other software is needed.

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
{p 8 12 2}{stata "tx token, name(words) stopwords(english) replace":. tx token, name(words) stopwords(english) replace}{p_end}
{p 8 12 2}{stata "tx dtm, name(m) tokens(words) replace":. tx dtm, name(m) tokens(words) replace}{p_end}
{p 8 12 2}{stata "tx freq, dtm(m) by(party) top(5)":. tx freq, dtm(m) by(party) top(5)}{p_end}
{p 8 12 2}{stata "tx plot cloud, dtm(m) top(80) vertical(30)":. tx plot cloud, dtm(m) top(80) vertical(30)}{p_end}

{title:What does tx work with?}

{pstd}
A {it:document} is one observation: its text sits in a string variable and one variable identifies it. {helpb tx_set:tx set}
says which variables those are, once. Two things are built from the texts and kept outside the dataset, under a name
you choose: a table of {it:tokens} (the words of each document in order, {helpb tx_token:tx token}) and a
{it:document-term matrix} (how often each word occurs in each document, {helpb tx_dtm:tx dtm}). Commands take them in
{opt tokens()} and {opt dtm()}. {helpb tx_dir:tx dir} lists them and {helpb tx_save:tx save} keeps them.

{title:Where to go}

{p2colset 5 38 40 2}{...}
{p2col:New to text analysis}{helpb txintro:[TX-1] Introduction}{p_end}
{p2col:New to tx}{helpb txstart:[TX-4] Getting started}{p_end}
{p2col:You know what you want to do}{helpb txtopical:[TX-2] Commands by topic}{p_end}
{p2col:You know the command}{helpb txalphabetical:[TX-3] Alphabetical list}{p_end}
{p2colreset}{...}

{title:Third-party software}

{pstd}
The licences of the software included are in {cmd:tx_thirdparty.txt}, installed with the package.

{pstd}This is a development version.{p_end}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
