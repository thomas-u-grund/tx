{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##topicmodels:[TX-4.4] Topic models}

{pstd}{* txweb}On the web: {browse "https://txcommands.org/reference/permtest.html":this command}. Worked examples with results: {browse "https://txcommands.org/tutorial-topics-over-time.html":Tutorial 14, More on topic models}.{p_end}

{title:Title}

{p 4 8 2}{cmd:tx permtest} {hline 2} Permutation test of a covariate in a topic model

{title:Syntax}

{p 8 16 2}{cmd:tx permtest} {it:treatment} {ifin}{cmd:,} {opt dtm(matrix)} {opt k(#)} [{opt cont:rols(varlist)} {opt reps(#)} {opt seed(#)} {opt maxit:er(#)}]{p_end}

{title:Names in the syntax}{* txnames}

{phang}{cmd:dtm(matrix)} is the name you gave a word matrix with {cmd:tx dtm, name()}.{p_end}

{title:Description}

{pstd}
{cmd:tx permtest} answers the question: is the difference in topic use between two groups larger than what the model would
produce with groups assigned at random? A structural topic model can make a covariate look important because it was used to
fit the topics. This test, after {cmd:permutationTest()} of the R package {it:stm}, fits the model with {it:treatment} (two
values) as prevalence covariate, then refits it {opt reps()} times with the values handed to documents at random.

{title:When to use it}

{pstd}
Use it to check a finding from {helpb tx_effect:tx effect} for a covariate with two values, such as treatment and control or
before and after. It does not handle covariates with more values or continuous ones. It is slow, because every repetition
fits the whole model.

{title:Options}

{phang}{it:treatment} a numeric variable with exactly two values among the documents used. Required.{p_end}
{phang}{opt dtm(matrix)} the word matrix. Required.{p_end}
{phang}{opt k(#)} the number of topics, at least 2. Required.{p_end}
{phang}{opt cont:rols(varlist)} further prevalence covariates, the same in every fit. Factor variables are allowed.{p_end}
{phang}{opt reps(#)} number of random assignments. Default 100. Start with a small number to see how long it takes.{p_end}
{phang}{opt seed(#)} the seed of the random assignments. Default 1. Your random-number state is left as it was.{p_end}
{phang}{opt maxit:er(#)} most iterations of each fit. Default 500.{p_end}

{title:How to read the output}

{pstd}
On screen: the number of documents and repetitions, and a line per topic with the {it:difference} in mean topic share
between the two groups (the higher value of {it:treatment} less the lower) and {it:p}. {it:p} is the share of fits, the real
one included, with a difference at least as large in size. With {it:R} repetitions the smallest possible value is
1/({it:R}+1). No variables are added to the data, and the topic words are not shown; see them with
{cmd:tx stm, prevalence()} using the same variable and {opt k()}.

{title:A worked example}

{pstd}
The commands under {it:Examples} below compare inaugural addresses from 1945 on with earlier ones, with four topics and 20
repetitions. The differences are -0.36, 0.80, -0.05 and -0.39 for topics 1 to 4. The later speeches use topic 2 far more
({it:us}, {it:nation}, {it:america}, {it:world}) and topics 1 and 4 less. These three have p = 0.048, the smallest value
possible with 20 repetitions (1/21). For topic 3, p = 0.52.

{pstd}
Use many more repetitions for a value you want to report. Also remember that the two periods differ in many ways, so the
test does not say why the speeches differ.

{title:What commonly goes wrong}

{phang}{bf:Too few repetitions.} With 20, p cannot be below 0.048.{p_end}
{phang}{bf:A small p is read as a cause.} The test says the difference is unlikely under random assignment of labels. It
does not remove confounding.{p_end}
{phang}{bf:The topics are not checked.} A topic number means something only after you read its words.{p_end}
{phang}{bf:Topics can shift between fits.} Every fit is paired with the first one, each topic with the one whose shares go
most closely with it across the documents (R's {it:stm} pairs them by their word probabilities instead). With few
documents a topic may have no close counterpart, and its result then means little.{p_end}

{title:Technical details}

{pstd}
Each repetition gives the values of {it:treatment} to the documents in a random order, keeping the number in each group, and
fits {helpb tx stm} with that variable and {opt controls()} as prevalence covariates. The statistic is the difference in the
mean share of each topic between the two groups. p = (1 + number of repetitions with a difference at least as large) /
(1 + {opt reps()}). Documents with a missing treatment or control are left out.

{title:Stored results}

{pstd}{cmd:r(N)}, {cmd:r(reps)}; matrix {cmd:r(table)}: difference and p, one row per topic{p_end}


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
