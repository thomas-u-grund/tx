{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##topicmodels:[TX-4.4] Topic models}

{pstd}{* txweb}On the web: {browse "https://txcommands.org/reference/effect.html":this command}. Worked examples with results: {browse "https://txcommands.org/tutorial-topics.html":Tutorial 13, Topic models}; {browse "https://txcommands.org/tutorial-study.html":Tutorial 25, A whole study, start to finish}.{p_end}

{title:Title}

{p 4 8 2}{cmd:tx effect} {hline 2} How topic proportions differ with covariates

{title:Syntax}

{p 8 16 2}{cmd:tx effect} {it:varlist} {ifin}{cmd:,} {opt mod:el(name)} [{opt top:ics(numlist)} {opt draw:s(#)} {opt seed(#)} {opt l:evel(#)}]

{title:Names in the syntax}{* txnames}

{phang}{cmd:model()} is the name you gave the fitted model with {cmd:tx stm, name()}.{p_end}

{title:Description}

{pstd}
{cmd:tx effect} answers the question: do documents with different covariates use the topics differently, and how sure can
we be? It regresses the topic shares of a model made by {cmd:tx stm, name()} on covariates, one regression per topic. The
shares are estimates, and the standard errors take that into account: {opt draws()} sets of shares are drawn from the
model, each is regressed, and the results are combined (the method of composition), as {cmd:estimateEffect()} of the R
package {it:stm} does with global uncertainty. A plain {helpb regress} on the shares would give standard errors that are
too small.

{title:When to use it}

{pstd}
Use it after {helpb tx_stm:tx stm}, to report how topics differ with year, group or treatment. It needs a structural model;
models of {helpb tx_lda:tx lda} are refused. For a two-valued covariate, {helpb tx_permtest:tx permtest} is a check that
does not rest on the model having seen the covariate.

{title:Options}

{phang}{it:varlist} the covariates of the regression. Factor variables are allowed. They may differ from the
{opt prevalence()} variables of the model, but usually should be the same.{p_end}
{phang}{opt mod:el(name)} the name given in {cmd:tx stm, name()}. Required.{p_end}
{phang}{opt top:ics(numlist)} which topics to regress. Default all.{p_end}
{phang}{opt draw:s(#)} how many sets of shares are drawn. Default 25. More draws give steadier standard errors and take
longer.{p_end}
{phang}{opt seed(#)} the seed of the draws. Default 1.{p_end}
{phang}{opt l:evel(#)} the confidence level. The default is that of Stata, normally 95.{p_end}

{title:How to read the output}

{pstd}
An ordinary Stata regression table with one block per topic. A coefficient is the change in the topic's share of a
document for one unit of the covariate: 0.005 per year is half a percentage point per year. {it:_cons} is the share when
all covariates are zero, which for a calendar year is far outside the data; centre the variable if you want to read it.

{pstd}
The results are stored as estimation results, one equation per topic, so {helpb test}, {helpb lincom} and {it:coefplot}
work. {helpb predict} and {helpb margins} are not available. {cmd:tx plot effects} draws the coefficients with their
intervals ({helpb tx_plot:tx plot}).

{title:A worked example}

{pstd}
The commands under {it:Examples} below fit five topics to the inaugural addresses with the year as covariate and then
regress the shares on the year. Topic 2 ({it:us}, {it:nation}, {it:america}, {it:world}) rises: the coefficient is 0.0050
per year (standard error 0.0005), about 50 percentage points per century. Topic 1 ({it:govern}, {it:state},
{it:constitut}) falls by 0.0035 per year, and topic 4 by 0.0021. For topics 3 and 5 there is no clear trend (p = 0.18
and 0.68).

{pstd}
The straight line is a summary. A change of 50 points per century cannot go on, so for prediction a spline
({helpb mkspline}) in both {cmd:tx stm} and {cmd:tx effect} is better.

{title:What commonly goes wrong}

{phang}{bf:The standard errors are read as all the uncertainty.} They reflect the uncertainty about each document's shares
for the topics of this model. They do not reflect that another number of topics, another preparation of the text or
another start would give other topics. With small collections this can matter more: check that a result holds in other
models.{p_end}
{phang}{bf:Many tests.} Several topics times several covariates will produce some small p-values by chance.{p_end}
{phang}{bf:The shares add to 1.} A rise in one topic means a fall somewhere else. Read the topics together.{p_end}
{phang}{bf:The data changed.} The documents in memory must be those the model was fitted on.{p_end}

{title:Technical details}

{pstd}
For each draw the shares are simulated from each document's estimated mean and the model's uncertainty, and each topic's
share is regressed by least squares on the covariates and a constant. The reported coefficients are the means over the
draws. The variance is the average variance within draws plus the variance between draws. Degrees of freedom are the
number of documents less the number of covariate columns less 1. Collinear terms are dropped.

{title:Stored results}

{pstd}{cmd:e(b)}, {cmd:e(V)}, {cmd:e(N)}, {cmd:e(df_r)}, {cmd:e(draws)}, {cmd:e(model)}, {cmd:e(sample)},
{cmd:e(cmd)} ({cmd:tx_effect}), {cmd:e(cmdline)}{p_end}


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
