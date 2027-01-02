{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##topicmodels:[TX-4.4] Topic models}

{title:Title}

{p 4 8 2}{cmd:tx ca} {hline 2} Correspondence analysis of a word matrix

{title:Syntax}

{p 8 16 2}{cmd:tx ca} {ifin}{cmd:,} {opt dtm(matrix)} [{opt k(#)} {opt gen:erate(stub)} {opt frame(name)} {opt princ:ipal} {opt replace}]{p_end}

{title:Names in the syntax}{* txnames}

{phang}{cmd:dtm(matrix)} is the name you gave a word matrix with {cmd:tx dtm, name()}.{p_end}

{phang}{cmd:frame(name)} is a name you choose for a new Stata frame, a second dataset in memory, that receives the results; look at it with {cmd:frame} {it:name}{cmd:: list}. Your data stay as they are. {opt replace} overwrites a frame of that name.{p_end}

{title:Description}

{pstd}
Places documents and words in {opt k()} dimensions (default 2) that show how the documents' word use departs from the average. Coordinates are standard coordinates, as {cmd:textmodel_ca()} of the R package {it:quanteda} reports; with {opt principal} they are scaled by the singular values. The sign of each dimension is arbitrary.

{title:Stored results}

{p 4 4 2}{cmd:r(N)}, {cmd:r(N_terms)}, {cmd:r(k)}, {cmd:r(inertia)}; matrix {cmd:r(sv)}


{title:Examples}

{pstd}Click the commands in turn to run them.{p_end}

{p 8 12 2}{stata "tx webuse inaugural, clear":. tx webuse inaugural, clear}{p_end}
{p 8 12 2}{stata "tx dtm, name(m) stopwords(english) numbers(drop) stem replace":. tx dtm, name(m) stopwords(english) numbers(drop) stem replace}{p_end}
{p 8 12 2}{stata "tx ca, dtm(m) frame(words) replace":. tx ca, dtm(m) frame(words) replace}{p_end}
{p 8 12 2}{stata "tx plot ca, frame(words) label(president)":. tx plot ca, frame(words) label(president)}{p_end}


{title:Also see}

{pstd}
{helpb tx_lda:tx lda}, {helpb tx_stm:tx stm}, {helpb tx_effect:tx effect}, {helpb tx_searchk:tx searchk}, {helpb tx_newdocs:tx newdocs}, {helpb tx_permtest:tx permtest}, {helpb tx_rtm:tx rtm}, {helpb tx_nubbi:tx nubbi}, {helpb tx_hlda:tx hlda}, {helpb tx_lsa:tx lsa}, {helpb tx_topics:tx topics}; {helpb txtopical:all commands by topic}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
