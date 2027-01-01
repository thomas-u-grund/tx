{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##topicmodels:[TX-2.4] Topic models}

{title:Title}

{p 4 8 2}{cmd:tx effect} {hline 2} How topic proportions differ with covariates

{title:Syntax}

{p 8 16 2}{cmd:tx effect} {it:varlist} {ifin}{cmd:,} {opt mod:el(name)} [{opt top:ics(numlist)} {opt draw:s(#)} {opt seed(#)} {opt l:evel(#)}]

{title:Names in the syntax}{* txnames}

{phang}{cmd:model()} is the name you gave the fitted model with {cmd:tx stm, name()}.{p_end}

{title:Description}

{pstd}
Regresses the topic proportions of a model made by {cmd:tx stm, name()} on covariates. The proportions are
estimates, and the standard errors take that into account: {opt draws()} sets of proportions are drawn from the
model, each is regressed, and the results are combined (method of composition), as {cmd:estimateEffect()} of the R
package {it:stm} does with global uncertainty. A plain {helpb regress} on the proportions would give standard errors
that are too small.

{pstd}
The results are ordinary estimation results with one equation per topic, so {helpb test}, {helpb lincom} and
{it:coefplot} work. {helpb predict} and {helpb margins} are not available.

{pstd}
The standard errors reflect the uncertainty about each document's proportions for the topics of this model. They do not
reflect that another number of topics, another preparation of the text or another start would give other topics. With
small collections this can matter more than the standard errors: check that a result holds in other models before
reporting it. {it:p}-values for many topics and covariates also need the usual caution about multiple testing.

{title:Options}

{pstd}{opt topics(numlist)}; default all. {opt draws(#)}; default 25. {opt seed(#)}; default 1.

{title:Stored results}

{p 4 4 2}{cmd:e(b)}, {cmd:e(V)}, {cmd:e(N)}, {cmd:e(df_r)}, {cmd:e(draws)}, {cmd:e(model)}, {cmd:e(sample)}, {cmd:e(cmd)} ({cmd:tx_effect}), {cmd:e(cmdline)}


{title:Examples}

{pstd}Click the commands in turn to run them.{p_end}

{p 8 12 2}{stata "tx webuse inaugural, clear":. tx webuse inaugural, clear}{p_end}
{p 8 12 2}{stata "tx dtm, name(m) stopwords(english) numbers(drop) stem replace":. tx dtm, name(m) stopwords(english) numbers(drop) stem replace}{p_end}
{p 8 12 2}{stata "tx stm, dtm(m) k(5) prevalence(c.year) name(s) replace":. tx stm, dtm(m) k(5) prevalence(c.year) name(s) replace}{p_end}
{p 8 12 2}{stata "tx effect c.year, model(s)":. tx effect c.year, model(s)}{p_end}


{title:Also see}

{pstd}
{helpb tx_lda:tx lda}, {helpb tx_stm:tx stm}, {helpb tx_searchk:tx searchk}, {helpb tx_newdocs:tx newdocs}, {helpb tx_permtest:tx permtest}, {helpb tx_rtm:tx rtm}, {helpb tx_nubbi:tx nubbi}, {helpb tx_hlda:tx hlda}, {helpb tx_lsa:tx lsa}, {helpb tx_ca:tx ca}, {helpb tx_topics:tx topics}; {helpb txtopical:all commands by topic}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
