{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##topicmodels:[TX-4.4] Topic models}

{pstd}{* txweb}On the web: {browse "https://txcommands.org/reference/hlda.html":this command}. Worked examples with results: {browse "https://txcommands.org/tutorial-topics-over-time.html":Tutorial 14, More on topic models}.{p_end}

{title:Title}

{p 4 8 2}{cmd:tx hlda} {hline 2} A hierarchy of topics

{title:Syntax}

{p 8 16 2}{cmd:tx hlda} {ifin}{cmd:,} {opt dtm(matrix)} {opt frame(name)} [{opt depth(#)} {opt gen:erate(stub)} {opt alpha(#)} {opt gamma(#)} {opt eta(#)} {opt maxit:er(#)} {opt seed(#)} {opt top(#)} {opt replace}]{p_end}

{title:Names in the syntax}{* txnames}

{phang}{cmd:dtm(matrix)} is the name you gave a word matrix with {cmd:tx dtm, name()}.{p_end}

{phang}{cmd:frame(name)} is a name you choose for a new Stata frame, a second dataset in memory, that receives the results; look at it with {cmd:frame} {it:name}{cmd:: list}. Your data stay as they are. {opt replace} overwrites a frame of that name.{p_end}

{title:Description}

{pstd}
{cmd:tx hlda} answers the question: how are the themes of a collection nested? It fits hierarchical latent Dirichlet
allocation (Blei and others 2010). The topics form a tree of {opt depth()} levels: general words at the {it:root}, more
special ones further down. The number of topics is not chosen in advance. Each document follows one path from the root to the
bottom, and its words are spread over the topics of that path.

{title:When to use it}

{pstd}
Use it to explore the structure of a collection, when you suspect broad themes with narrower ones inside. The tree is only one
description and can change with the seed. For a flat set of topics use {helpb tx_lda:tx lda} or {helpb tx_stm:tx stm}.

{title:Options}

{phang}{opt dtm(matrix)} the word matrix. Required.{p_end}
{phang}{opt frame(name)} a new frame with one row per topic. Required.{p_end}
{phang}{opt depth(#)} levels of the tree, 2 to 10. Default 3.{p_end}
{phang}{opt gen:erate(stub)} the new variables: {it:stub}1, {it:stub}2, ... for the topics of a document's path and
{it:stub}share1, ... for the share of its words at each level. Default {cmd:node}.{p_end}
{phang}{opt gamma(#)} how readily new branches start. Default 1. Larger values give more branches.{p_end}
{phang}{opt eta(#)} how many words a topic spreads over. Default 0.1.{p_end}
{phang}{opt alpha(#)} how evenly a document uses its levels. Default 10.{p_end}
{phang}{opt maxit:er(#)} sweeps of the sampler. Default 500.{p_end}
{phang}{opt seed(#)} the seed. Default 1. The result depends on it.{p_end}
{phang}{opt top(#)} words per topic in the frame. Default 8.{p_end}
{phang}{opt replace} replaces variables and frame.{p_end}

{title:How to read the output}

{pstd}
On screen: the numbers of documents, words and topics. The frame has one row per topic:

{p2colset 5 20 22 2}{...}
{p2col:{it:node}}the topic's number; {it:stub}1, {it:stub}2, ... refer to it{p_end}
{p2col:{it:parent}}the node above it; 0 for the root{p_end}
{p2col:{it:level}}1 for the root{p_end}
{p2col:{it:documents}}how many documents pass through the topic{p_end}
{p2col:{it:words}}its most probable words{p_end}
{p2colreset}{...}

{pstd}
Read a branch from the top: a node on level 2 with its children on level 3. Nodes with very few documents are usually not
worth reading.

{title:A worked example}

{pstd}
The commands under {it:Examples} below use 120 invented comments of residents. The tree has 23 topics. The root holds general
words ({it:say}, {it:months}, {it:neighbours}, {it:also}, {it:people}). On level 2 there are five branches: one about the bus
(30 comments), one about the library (30), one about pavements and streets (30), and two about parks and playgrounds (16 and
14). The third level splits them further, for example the library into closing times and new books.

{pstd}
Several third-level nodes hold a single comment. That is what the model does with leftovers; do not interpret them.

{title:What commonly goes wrong}

{phang}{bf:Stop words fill the root.} Remove them in {helpb tx dtm}. The root tends to collect what is common.{p_end}
{phang}{bf:One seed is trusted.} Compare several values of {opt seed()} and see which branches come back.{p_end}
{phang}{bf:Many tiny nodes.} Try a smaller {opt gamma()}, and look at {it:documents}.{p_end}

{title:Technical details}

{pstd}
Fitted by sampling with a nested Chinese restaurant process: a document picks a path, branching into a new topic with a
probability that grows with {opt gamma()}, and its words are assigned to the levels of the path. {it:stub}share{it:l} is the
share of the document's words at level {it:l}.

{title:Stored results}

{pstd}{cmd:r(N)}, {cmd:r(N_terms)}, {cmd:r(N_nodes)}{p_end}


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
