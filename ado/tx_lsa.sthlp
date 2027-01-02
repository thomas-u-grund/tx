{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##topicmodels:[TX-4.4] Topic models}

{title:Title}

{p 4 8 2}{cmd:tx lsa} {hline 2} Latent semantic analysis

{title:Syntax}

{p 8 16 2}{cmd:tx lsa} {ifin}{cmd:,} {opt dtm(matrix)} [{opt k(#)} {opt gen:erate(stub)} {opt frame(name)} {opt weight:ing(logentropy|tfidf|count)} {opt replace}]{p_end}

{title:Names in the syntax}{* txnames}

{phang}{cmd:dtm(matrix)} is the name you gave a word matrix with {cmd:tx dtm, name()}.{p_end}

{phang}{cmd:frame(name)} is a name you choose for a new Stata frame, a second dataset in memory, that receives the results; look at it with {cmd:frame} {it:name}{cmd:: list}. Your data stay as they are. {opt replace} overwrites a frame of that name.{p_end}

{title:Description}

{pstd}
A truncated singular value decomposition of the word matrix, rows documents. Documents get coordinates {it:stub}1, {it:stub}2, ... (default {cmd:dim}), and the frame gets the same coordinates for words: singular vectors times singular values. Documents, or words, that are close in these coordinates are used alike.

{pstd}
{opt k()} is 50 by default. {cmd:weighting(tfidf)} is the count of a word in a document times the natural logarithm of {it:N}/{it:df}, {it:N} the number of documents analysed and {it:df} the number of them with the word. {opt weighting()} is {cmd:logentropy} by default: log(count+1) times one minus the word's normalised entropy across documents (Dumais 1991). The sign of each dimension is chosen so that its largest word loading is positive.

{title:Stored results}

{p 4 4 2}{cmd:r(N)}, {cmd:r(N_terms)}, {cmd:r(k)}; matrix {cmd:r(sv)} (singular values)


{title:Examples}

{pstd}Click the commands in turn to run them.{p_end}

{p 8 12 2}{stata "tx webuse inaugural, clear":. tx webuse inaugural, clear}{p_end}
{p 8 12 2}{stata "tx dtm, name(m) stopwords(english) numbers(drop) stem replace":. tx dtm, name(m) stopwords(english) numbers(drop) stem replace}{p_end}
{p 8 12 2}{stata "tx lsa, dtm(m) k(10) frame(words) replace":. tx lsa, dtm(m) k(10) frame(words) replace}{p_end}


{title:Also see}

{pstd}
{helpb tx_lda:tx lda}, {helpb tx_stm:tx stm}, {helpb tx_effect:tx effect}, {helpb tx_searchk:tx searchk}, {helpb tx_newdocs:tx newdocs}, {helpb tx_permtest:tx permtest}, {helpb tx_rtm:tx rtm}, {helpb tx_nubbi:tx nubbi}, {helpb tx_hlda:tx hlda}, {helpb tx_ca:tx ca}, {helpb tx_topics:tx topics}; {helpb txtopical:all commands by topic}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
