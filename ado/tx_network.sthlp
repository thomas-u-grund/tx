{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##vectors:[TX-4.7] Word vectors and networks}

{title:Title}

{p 4 8 2}{cmd:tx network} {hline 2} Make a text network for {cmd:nwcommands}

{title:Syntax}

{p 8 16 2}{cmd:tx network}{cmd:,} {opt dtm(matrix)} {opt frame(name)} [{opt words} {opt force} {opt replace}]

{title:Names in the syntax}{* txnames}

{phang}{cmd:dtm(matrix)} is the name you gave a word matrix with {cmd:tx dtm, name()}.{p_end}

{phang}{cmd:frame(name)} is a name you choose for a new Stata frame, a second dataset in memory, that receives the results; look at it with {cmd:frame} {it:name}{cmd:: list}. Your data stay as they are. {opt replace} overwrites a frame of that name.{p_end}

{title:Description}

{pstd}
The frame gets one row for each tie, with variables {it:from}, {it:to} and {it:weight}. Two documents are tied if they
share a term that not all documents use; the weight is the sum, over the shared terms, of the products of their
TF-IDF weights (share of the document's words times the natural logarithm of the number of documents over the number with the term). This is the method of Bail's R package {it:textnets}. With {opt words}, words are tied by the
documents they share, weighted as that package does it.

{pstd}
Analyse and draw the network with {cmd:nwcommands}, which is installed separately. To treat groups of documents as
one node, combine their texts first. {it:textnets} can also keep only nouns. {cmd:tx network} has no option for that: tag the words with
{helpb tx annotate}, put the nouns of each document into a text variable and build the matrix from that, or trim the
matrix with the options of {helpb tx dtm}.

{pstd}
Networks of documents grow with the square of their number. More than 1,000,000 ties need {opt force}.

{title:Stored results}

{p 4 4 2}{cmd:r(N_ties)}


{title:Examples}

{pstd}Click a command to run it. Those that are not underlined need a file, model or package of your own.{p_end}

{p 8 12 2}{stata "tx webuse inaugural, clear":. tx webuse inaugural, clear}{p_end}
{p 8 12 2}{stata "tx dtm, name(m) stopwords(english) numbers(drop) stem replace":. tx dtm, name(m) stopwords(english) numbers(drop) stem replace}{p_end}
{p 8 12 2}{stata "tx network, dtm(m) frame(ties) replace":. tx network, dtm(m) frame(ties) replace}{p_end}
{p 8 12 2}{stata "frame ties: list in 1/10":. frame ties: list in 1/10}{p_end}
{p 8 12 2}{cmd:. frame change ties}{p_end}
{p 8 12 2}{cmd:. nwfromedge from to weight, undirected}{p_end}


{title:Also see}

{pstd}
{helpb tx_vectors:tx vectors}, {helpb tx_similar:tx similar}, {helpb tx_compose:tx compose}, {helpb tx_analogy:tx analogy}, {helpb tx_embedreg:tx embedreg}, {helpb tx_blockmodel:tx blockmodel}, {helpb tx_discourse:tx discourse}; {helpb txtopical:all commands by topic}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
