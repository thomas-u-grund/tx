{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##topicmodels:[TX-4.4] Topic models}

{title:Title}

{p 4 8 2}{cmd:tx hlda} {hline 2} A hierarchy of topics

{title:Syntax}

{p 8 16 2}{cmd:tx hlda} {ifin}{cmd:,} {opt dtm(matrix)} {opt frame(name)} [{opt depth(#)} {opt gen:erate(stub)} {opt alpha(#)} {opt gamma(#)} {opt eta(#)} {opt maxit:er(#)} {opt seed(#)} {opt top(#)} {opt replace}]{p_end}

{title:Names in the syntax}{* txnames}

{phang}{cmd:dtm(matrix)} is the name you gave a word matrix with {cmd:tx dtm, name()}.{p_end}

{phang}{cmd:frame(name)} is a name you choose for a new Stata frame, a second dataset in memory, that receives the results; look at it with {cmd:frame} {it:name}{cmd:: list}. Your data stay as they are. {opt replace} overwrites a frame of that name.{p_end}

{title:Description}

{pstd}
Hierarchical latent Dirichlet allocation (Blei and others 2010). Topics form a tree of {opt depth()} levels (default 3): general words at the root, more special ones further down. The number of topics is not chosen in advance. Each document follows one path from the root; {it:stub}1, {it:stub}2, ... (default {cmd:node}) hold the topics of its path and {it:stub}share1, ... the share of its words at each level.

{pstd}
The frame has one row per topic: {it:node}, {it:parent} (0 for the root), {it:level}, {it:documents} and {it:words}. {opt gamma()} (default 1) is how readily new branches start; {opt eta()} (0.1) how many words a topic spreads over; {opt alpha()} (10) how evenly a document uses its levels. The result depends on {opt seed()}, and several seeds are worth comparing. Stop words are best removed, though the root tends to collect what is common.

{title:Stored results}

{p 4 4 2}{cmd:r(N)}, {cmd:r(N_terms)}, {cmd:r(N_nodes)}


{title:Examples}

{pstd}Click the commands in turn to run them.{p_end}

{p 8 12 2}{stata "tx webuse residents, clear":. tx webuse residents, clear}{p_end}
{p 8 12 2}{stata "tx dtm, name(m) stopwords(english) replace":. tx dtm, name(m) stopwords(english) replace}{p_end}
{p 8 12 2}{stata "tx hlda, dtm(m) frame(tree) depth(3) replace":. tx hlda, dtm(m) frame(tree) depth(3) replace}{p_end}
{p 8 12 2}{stata "frame tree: list in 1/15, sepby(level)":. frame tree: list in 1/15, sepby(level)}{p_end}


{title:Also see}

{pstd}
{helpb tx_lda:tx lda}, {helpb tx_stm:tx stm}, {helpb tx_effect:tx effect}, {helpb tx_searchk:tx searchk}, {helpb tx_newdocs:tx newdocs}, {helpb tx_permtest:tx permtest}, {helpb tx_rtm:tx rtm}, {helpb tx_nubbi:tx nubbi}, {helpb tx_lsa:tx lsa}, {helpb tx_ca:tx ca}, {helpb tx_topics:tx topics}; {helpb txtopical:all commands by topic}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
