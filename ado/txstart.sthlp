{smcl}
{* *! version 0.9.0  31dec2026}{...}

{phang}
{help tx:TX-3} {hline 2} Getting started

{title:Contents}

{col 14}Section{col 27}Topic
{col 14}{hline 52}
{help txstart##first:{col 14}{bf:[TX-3.1]}{col 27}{bf:A first session}}
{help txstart##own:{col 14}{bf:[TX-3.2]}{col 27}{bf:Your own texts}}
{help txstart##ideas:{col 14}{bf:[TX-3.3]}{col 27}{bf:Three ideas to know}}
{help txstart##code:{col 14}{bf:[TX-3.4]}{col 27}{bf:Coding by hand and checking a machine}}
{help txstart##next:{col 14}{bf:[TX-3.5]}{col 27}{bf:Where to look next}}


{marker first}{...}
{title:A first session}

{pstd}Click the commands in turn. They use the US presidents' inaugural addresses.{p_end}

{pstd}Load them and look:{p_end}
{p 8 12 2}{stata "tx webuse inaugural, clear":. tx webuse inaugural, clear}{p_end}
{p 8 12 2}{stata "describe":. describe}{p_end}
{p 8 12 2}{stata "list docid president party in -5/l":. list docid president party in -5/l}{p_end}

{pstd}Read the speeches in your browser, with sentiment and names marked. You can select words there and give them a code
({helpb tx_view:tx view}):{p_end}
{p 8 12 2}{stata "tx view speech, show(year president) sentiment names":. tx view speech, show(year president) sentiment names}{p_end}

{pstd}How long and how readable is each speech?{p_end}
{p 8 12 2}{stata "tx stats, words flesch replace":. tx stats, words flesch replace}{p_end}
{p 8 12 2}{stata "twoway scatter tx_flesch year":. twoway scatter tx_flesch year}{p_end}

{pstd}Split into words, leave out stopwords, and count:{p_end}
{p 8 12 2}{stata "tx token, name(words) stopwords(english) numbers(drop) replace":. tx token, name(words) stopwords(english) numbers(drop) replace}{p_end}
{p 8 12 2}{stata "tx dtm, name(m) tokens(words) replace":. tx dtm, name(m) tokens(words) replace}{p_end}
{p 8 12 2}{stata "tx freq, dtm(m) top(15)":. tx freq, dtm(m) top(15)}{p_end}
{p 8 12 2}{stata "tx plot cloud, dtm(m) top(100) vertical(30)":. tx plot cloud, dtm(m) top(100) vertical(30)}{p_end}

{pstd}How do the two large parties differ, and where is a word used?{p_end}
{p 8 12 2}{stata `"tx keyness, dtm(m) by(party) target("Democratic") reference("Republican")"':. tx keyness, dtm(m) by(party) target("Democratic") reference("Republican")}{p_end}
{p 8 12 2}{stata `"tx kwic "freedom", tokens(words) top(10)"':. tx kwic "freedom", tokens(words) top(10)}{p_end}

{pstd}Five topics:{p_end}
{p 8 12 2}{stata "tx lda, dtm(m) k(5) frame(topics) replace":. tx lda, dtm(m) k(5) frame(topics) replace}{p_end}
{p 8 12 2}{stata "frame topics: list if rank <= 6, sepby(topic)":. frame topics: list if rank <= 6, sepby(topic)}{p_end}

{marker own}{...}
{title:Your own texts}

{pstd}
Texts in a spreadsheet or CSV file: {helpb import excel} or {helpb import delimited} (add {cmd:bindquotes(strict)} and
{cmd:maxquotedrows(unlimited)} when texts span several lines), then {helpb tx_set:tx set}:

{p 8 12 2}{cmd:. import delimited using answers.csv, clear bindquotes(strict) maxquotedrows(unlimited) encoding(utf-8)}{p_end}
{p 8 12 2}{cmd:. tx set answer, id(respondent)}{p_end}

{pstd}
A folder with one file per document: {helpb tx_import:tx import}. PDF files need a Mac
or Windows (see {helpb txinstall:[TX-2]}).

{marker ideas}{...}
{title:Three ideas to know}

{phang}{bf:1.} {cmd:tx set} comes first. It is saved with the dataset.{p_end}
{phang}{bf:2.} Tokens and matrices have names and live outside the dataset. {helpb tx_dir:tx dir} shows them;
{cmd:clear} does not remove them, {helpb tx_drop:tx drop} does. {cmd:tx save} {it:name}{cmd:, data} keeps them with the data.{p_end}
{phang}{bf:3.} The preparation changes the results. Lowercasing, stopwords and stemming are options of
{helpb tx_token:tx token}; say in your paper what you chose.{p_end}

{marker code}{...}
{title:Coding by hand and checking a machine}

{p 8 12 2}{stata "tx webuse messages, clear":. tx webuse messages, clear}{p_end}
{p 8 12 2}{stata "tx gold sample, n(100) generate(gold) seed(1) replace":. tx gold sample, n(100) generate(gold) seed(1) replace}{p_end}
{p 8 12 2}{cmd:. tx gold code using coding.html if gold, categories(complaint other)}{p_end}
{pstd}A page opens in the browser: press 1 or 2 for each message, then {bf:Save codes}.{p_end}
{p 8 12 2}{cmd:. tx gold import using coding_codes.csv, generate(hand)}{p_end}

{pstd}
Then {helpb tx_train:tx train} learns the category from those codes, or {helpb tx_llm:tx llm code} asks an AI
model, and {helpb tx_validate:tx validate} says how often they agree with you.

{marker next}{...}
{title:Where to look next}

{p2colset 5 38 40 2}{...}
{p2col:What the words mean}{helpb txintro:[TX-1] Introduction}{p_end}
{p2col:Everything tx can do}{helpb txtopical:[TX-4] Commands by topic}{p_end}
{p2col:Tutorials with results and graphs}{browse "https://txcommands.org/tutorials.html":txcommands.org/tutorials}{p_end}
{p2col:Example datasets}{helpb tx_webuse:tx webuse}{p_end}
{p2colreset}{...}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
