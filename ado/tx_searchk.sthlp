{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##topicmodels:[TX-2.4] Topic models}

{title:Title}

{p 4 8 2}{cmd:tx searchk} {hline 2} Compare numbers of topics

{title:Syntax}

{p 8 16 2}{cmd:tx searchk} {ifin}{cmd:,} {opt dtm(matrix)} {opt k(numlist)} [{opt prev:alence(varlist)} {opt lda} {opt method(vem|gibbs)} {opt alpha(#)} {opt maxit:er(#)} {opt seed(#)} {opt frame(name)} {opt replace}]{p_end}

{title:Names in the syntax}{* txnames}

{phang}{cmd:dtm(matrix)} is the name you gave a word matrix with {cmd:tx dtm, name()}.{p_end}

{phang}{cmd:frame(name)} is a name you choose for a new Stata frame, a second dataset in memory, that receives the results; look at it with {cmd:frame} {it:name}{cmd:: list}. Your data stay as they are. {opt replace} overwrites a frame of that name.{p_end}

{title:Description}

{pstd}
Fits {helpb tx stm} (or, with {opt lda}, {helpb tx lda}) once for every number in {opt k()}, each time holding out half of the words of a tenth of the documents, and lists the held-out log likelihood per word, the perplexity it implies, and the mean semantic coherence and exclusivity of the topics. No variables are left behind. No number settles the choice: read the topics of the candidates.

{title:Stored results}

{p 4 4 2}matrix {cmd:r(table)}: one row per {it:k}


{title:Examples}

{pstd}Click the commands in turn to run them.{p_end}

{p 8 12 2}{stata "tx webuse inaugural, clear":. tx webuse inaugural, clear}{p_end}
{p 8 12 2}{stata "tx dtm, name(m) stopwords(english) numbers(drop) stem replace":. tx dtm, name(m) stopwords(english) numbers(drop) stem replace}{p_end}
{p 8 12 2}{stata "tx searchk, dtm(m) k(3 5 7) frame(fits) replace":. tx searchk, dtm(m) k(3 5 7) frame(fits) replace}{p_end}
{p 8 12 2}{stata "tx plot searchk, frame(fits)":. tx plot searchk, frame(fits)}{p_end}


{title:Also see}

{pstd}
{helpb tx_lda:tx lda}, {helpb tx_stm:tx stm}, {helpb tx_effect:tx effect}, {helpb tx_newdocs:tx newdocs}, {helpb tx_permtest:tx permtest}, {helpb tx_rtm:tx rtm}, {helpb tx_nubbi:tx nubbi}, {helpb tx_hlda:tx hlda}, {helpb tx_lsa:tx lsa}, {helpb tx_ca:tx ca}, {helpb tx_topics:tx topics}; {helpb txtopical:all commands by topic}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
