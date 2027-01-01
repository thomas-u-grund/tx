{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##describe:[TX-2.2] Describe}

{title:Title}

{p 4 8 2}{cmd:tx freq} {hline 2} Most frequent terms

{title:Syntax}

{p 8 16 2}{cmd:tx freq} {ifin}{cmd:,} {opt dtm(matrix)} [{opt by(varname)} {opt top(#)} {opt sort(count|docfreq)} {opt frame(name)} {opt replace}]

{title:Names in the syntax}{* txnames}

{phang}{cmd:dtm(matrix)} is the name you gave a word matrix with {cmd:tx dtm, name()}.{p_end}

{phang}{cmd:frame(name)} is a name you choose for a new Stata frame, a second dataset in memory, that receives the results; look at it with {cmd:frame} {it:name}{cmd:: list}. Your data stay as they are. {opt replace} overwrites a frame of that name.{p_end}

{title:Description}

{pstd}
Lists the {opt top()} terms (default 20) of a matrix made by {helpb tx dtm}, overall or for each value of
{opt by()}. {opt frame()} keeps the full table: {it:term count docfreq rank}, and {it:group} with {opt by()}.
Terms that tie share a rank. {it:if} and {it:in} restrict the count to those documents of the data.

{title:Stored results}

{p 4 4 2}{cmd:r(table)} (the listed rows), {cmd:r(N_terms)}; with {opt by()}, {it:if} or {it:in} also {cmd:r(N_missing)}, the documents left out (by {it:if} and {it:in}, or without a value of {opt by()})


{title:Examples}

{pstd}Click the commands in turn to run them.{p_end}

{p 8 12 2}{stata "tx webuse inaugural, clear":. tx webuse inaugural, clear}{p_end}
{p 8 12 2}{stata "tx dtm, name(m) stopwords(english) numbers(drop) stem replace":. tx dtm, name(m) stopwords(english) numbers(drop) stem replace}{p_end}
{p 8 12 2}{stata "tx freq, dtm(m) top(20)":. tx freq, dtm(m) top(20)}{p_end}
{p 8 12 2}{stata "tx freq, dtm(m) by(party) top(5)":. tx freq, dtm(m) by(party) top(5)}{p_end}


{title:Also see}

{pstd}
{helpb tx_view:tx view}, {helpb tx_kwic:tx kwic}, {helpb tx_find:tx find}, {helpb tx_keyness:tx keyness}, {helpb tx_collocations:tx collocations}, {helpb tx_stats:tx stats}, {helpb tx_summarize:tx summarize}, {helpb tx_coherence:tx coherence}; {helpb txtopical:all commands by topic}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
