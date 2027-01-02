{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##topicmodels:[TX-4.4] Topic models}

{title:Title}

{p 4 8 2}{cmd:tx rtm} {hline 2} Topics of documents that link to one another

{title:Syntax}

{p 8 16 2}{cmd:tx rtm} {ifin}{cmd:,} {opt dtm(matrix)} {opt k(#)} {opt link:s(frame)} [{opt from(var)} {opt to(var)} {opt gen:erate(stub)} {opt sug:gest(frame)} {opt top(#)} {opt maxit:er(#)} {opt alpha(#)} {opt eta(#)} {opt neg:atives(#)} {opt seed(#)} {opt replace}]{p_end}

{title:Names in the syntax}{* txnames}

{phang}{cmd:dtm(matrix)} is the name you gave a word matrix with {cmd:tx dtm, name()}.{p_end}

{title:Description}

{pstd}
The relational topic model of Chang and Blei (2009): documents that are linked, by citation, reply or hyperlink, tend to share topics. {opt links()} names a frame with one link per observation: two variables, by default {it:from} and {it:to}, that hold the values of the document identifier. Direction is ignored.

{pstd}
Fitted by Gibbs sampling with the exponential link function; {cmd:r(weight)} says how much two documents sharing a topic raises the probability of a link. {opt alpha()} is 0.1 and {opt eta()} 0.01 by default. {opt negatives()} is the number of pretend pairs without a link that keeps the estimates finite (default: the number of links). {opt suggest()} lists, for each document, the {opt top()} unlinked documents it is likeliest to be linked with; it compares every pair.

{title:Stored results}

{p 4 4 2}{cmd:r(N)}, {cmd:r(N_terms)}, {cmd:r(N_links)}, {cmd:r(intercept)}; matrix {cmd:r(weight)}


{title:Examples}

{pstd}Click a command to run it. Those that are not underlined need a file, model or package of your own.{p_end}

{p 8 12 2}{cmd:. tx rtm, dtm(m) k(10) links(cites) suggest(s)}{p_end}


{title:Also see}

{pstd}
{helpb tx_lda:tx lda}, {helpb tx_stm:tx stm}, {helpb tx_effect:tx effect}, {helpb tx_searchk:tx searchk}, {helpb tx_newdocs:tx newdocs}, {helpb tx_permtest:tx permtest}, {helpb tx_nubbi:tx nubbi}, {helpb tx_hlda:tx hlda}, {helpb tx_lsa:tx lsa}, {helpb tx_ca:tx ca}, {helpb tx_topics:tx topics}; {helpb txtopical:all commands by topic}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
