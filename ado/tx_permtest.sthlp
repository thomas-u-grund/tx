{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##topicmodels:[TX-4.4] Topic models}

{title:Title}

{p 4 8 2}{cmd:tx permtest} {hline 2} Permutation test of a covariate in a topic model

{title:Syntax}

{p 8 16 2}{cmd:tx permtest} {it:treatment} {ifin}{cmd:,} {opt dtm(matrix)} {opt k(#)} [{opt cont:rols(varlist)} {opt reps(#)} {opt seed(#)} {opt maxit:er(#)}]{p_end}

{title:Names in the syntax}{* txnames}

{phang}{cmd:dtm(matrix)} is the name you gave a word matrix with {cmd:tx dtm, name()}.{p_end}

{title:Description}

{pstd}
A structural topic model can make a covariate look important because it was used to fit the topics. This test, after {cmd:permutationTest()} of the R package {it:stm}, fits the model with {it:treatment} (two values) as prevalence covariate, then refits it {opt reps()} times with the values handed to documents at random. For each topic it shows the difference in mean proportion between the two groups and the share of fits, the real one included, with a difference at least as large.

{pstd}
Every repetition fits the whole model, so start with a small {opt reps()}. The default is 100.

{title:Stored results}

{p 4 4 2}{cmd:r(N)}, {cmd:r(reps)}; matrix {cmd:r(table)}: difference and p, one row per topic


{title:Examples}

{pstd}Click the commands in turn to run them.{p_end}

{p 8 12 2}{stata "tx webuse inaugural, clear":. tx webuse inaugural, clear}{p_end}
{p 8 12 2}{stata "tx dtm, name(m) stopwords(english) numbers(drop) stem replace":. tx dtm, name(m) stopwords(english) numbers(drop) stem replace}{p_end}
{p 8 12 2}{stata "generate after1945 = year >= 1945":. generate after1945 = year >= 1945}{p_end}
{p 8 12 2}{stata "tx permtest after1945, dtm(m) k(4) reps(20)":. tx permtest after1945, dtm(m) k(4) reps(20)}{p_end}


{title:Also see}

{pstd}
{helpb tx_lda:tx lda}, {helpb tx_stm:tx stm}, {helpb tx_effect:tx effect}, {helpb tx_searchk:tx searchk}, {helpb tx_newdocs:tx newdocs}, {helpb tx_rtm:tx rtm}, {helpb tx_nubbi:tx nubbi}, {helpb tx_hlda:tx hlda}, {helpb tx_lsa:tx lsa}, {helpb tx_ca:tx ca}, {helpb tx_topics:tx topics}; {helpb txtopical:all commands by topic}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
