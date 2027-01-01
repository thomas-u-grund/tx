{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##topicmodels:[TX-2.4] Topic models}

{title:Title}

{p 4 8 2}{cmd:tx stm} {hline 2} Structural topic model

{title:Syntax}

{p 8 16 2}{cmd:tx stm} {ifin}{cmd:,} {opt dtm(matrix)} {opt k(#)} [{it:options}]

{p2colset 5 30 32 2}{...}
{p2col:{opt dtm(matrix)}}the word matrix, required{p_end}
{p2col:{opt k(#)}}number of topics, required{p_end}
{p2col:{opt prev:alence(varlist)}}covariates of how much documents use each topic; factor variables allowed{p_end}
{p2col:{opt gammap:rior(pooled|l1)}}prior on the prevalence coefficients; default {cmd:pooled}; {cmd:l1} is a lasso, for many covariates{p_end}
{p2col:{opt sigma:prior(#)}}0 to 1: pull the covariance of the topics towards none; default 0{p_end}
{p2col:{opt init(spectral|lda|random)}}how the fit starts; default {cmd:spectral}{p_end}
{p2col:{opt cont:ent(varname)}}covariate (2 to 20 values) by which topics use different words{p_end}
{p2col:{opt kap:pa(l1|jeffreys)}}with {opt content()}: how the words by group are estimated; default {cmd:l1}{p_end}
{p2col:{opt gen:erate(stub)}}topic proportions go to {it:stub}1, {it:stub}2, ...; default {cmd:topic}{p_end}
{p2col:{opt frame(name)}}frame with the top words of each topic{p_end}
{p2col:{opt name(model)}}keep the model for {helpb tx effect} and {helpb tx newdocs}{p_end}
{p2col:{opt top(#)}}words per topic in the frame; default 10{p_end}
{p2col:{opt maxit:er(#)}}most iterations; default 500{p_end}
{p2col:{opt tol:erance(#)}}stop when the bound improves by less than this share; default 1e-5{p_end}
{p2col:{opt held:out}}hold out half the words of a tenth of the documents and report how well they are predicted{p_end}
{p2col:{opt seed(#)}}chooses the held-out words and the {cmd:lda} and {cmd:random} starts; the spectral start uses no random numbers{p_end}
{p2col:{opt replace}}replace variables, frame or model{p_end}
{p2colreset}{...}

{title:Names in the syntax}{* txnames}

{phang}{cmd:name(model)} is a name you choose. It is not a variable or a file: later commands use it to refer to the fitted model, as model(name). It is kept until Stata closes ({helpb tx_save:tx save} keeps it on disk, {helpb tx_dir:tx dir} lists the names in use).{p_end}

{phang}{cmd:dtm(matrix)} is the name you gave a word matrix with {cmd:tx dtm, name()}.{p_end}

{phang}{cmd:frame(name)} is a name you choose for a new Stata frame, a second dataset in memory, that receives the results; look at it with {cmd:frame} {it:name}{cmd:: list}. Your data stay as they are. {opt replace} overwrites a frame of that name.{p_end}

{title:Description}

{pstd}
Finds {opt k()} topics in a word matrix made by {helpb tx dtm}. Each document is a mixture of topics, and with
{opt prevalence()} the mixture may depend on document covariates. This is the structural topic model of Roberts,
Stewart and Tingley as the R package {it:stm} fits it: the same spectral start, the same variational updates and
the same prior on the coefficients. {cmd:tx stm} is fitted by variational EM: {opt eta()} and {opt burnin()} are refused. Without {opt prevalence()} it is the correlated topic model.

{pstd}
The one difference: the recovery step of the start is solved exactly, which in {it:stm} is
{cmd:control=list(recoverEG=FALSE)}. {it:stm}'s default approximates that step, and its result can change with the
last digit of the input. Compare with R using that setting.

{pstd}
With {opt content()}, how a topic is worded may differ between the groups, for example how two parties talk about
taxes. This is {it:stm}'s content model. The default, {cmd:kappa(l1)}, is {it:stm}'s default: a lasso, with the penalty that
minimises deviance + 2 (number of coefficients). {cmd:kappa(jeffreys)} is its {cmd:kappa.prior="Jeffreys"}. The frame
then has a variable {it:group}: the words overall ("all") and each group's most probable words. {it:stm} stops its
inner optimisation early and {cmd:tx} does not. With {cmd:kappa(jeffreys)} the two then differ in the third decimal. With
the lasso, {it:stm}'s defaults can differ from {cmd:tx} in the first or second decimal of a topic proportion; with
{cmd:control=list(tau.tol=1e-12, tau.maxit=1e7)} they agree to the third. {helpb tx newdocs} places new
documents with the groups' words weighted by their documents, as {it:stm}'s {cmd:fitNewDocuments} does by default;
their own group is not used.

{pstd}
Documents without words, observations with missing covariates, and documents that are not in the matrix are left out. Splines and interactions work as
in other commands: make the variables with {helpb mkspline} or write {cmd:c.day##c.day}.

{pstd}
{opt gammaprior(l1)}, {opt sigmaprior()} and {opt init()} are {it:stm}'s {cmd:gamma.prior="L1"}, {cmd:sigma.prior} and
{cmd:init.type}. The lasso keeps or drops a covariate for all topics together, with the penalty that minimises the
residual sum of squares + 2 (number of coefficients). The {cmd:lda} and {cmd:random} starts draw random numbers
of their own, so their results agree with {it:stm}'s only as two starts of {it:stm} agree; compare several seeds and
keep the fit with the highest {cmd:r(bound)}.

{pstd}
{bf:Small collections.} With a few hundred documents or fewer, or very short ones, the topics, and any effect of a
covariate on them, can change much with {opt k()}, with how the text was prepared, with the start and with a few
documents added or dropped. The same data giving the same result (the spectral start) does not show that the result is
stable. Fit other values of {opt k()}, compare {opt init(random)} with several {opt seed()}s, and read the documents.

{title:Choosing the number of topics}

{pstd}
{helpb tx searchk} fits several values of {opt k()} and lists them side by side. Compare {cmd:r(coherence)} (higher is better), {cmd:r(exclusivity)} (higher is
better) and, with {opt heldout}, {cmd:r(heldout)}. Then read the topics. No number settles the choice.

{title:Stored results}

{p 4 4 2}{cmd:r(N)}, {cmd:r(N_terms)}, {cmd:r(k)}, {cmd:r(iterations)}, {cmd:r(converged)}, {cmd:r(bound)},
{cmd:r(heldout)}; matrices {cmd:r(share)}, {cmd:r(coherence)}, {cmd:r(exclusivity)}, one row per topic, and
{cmd:r(corr)}, the correlations of the topic proportions across documents

{title:The frame}

{p 4 4 2}{it:topic}, {it:rank}, and four ways of choosing words: {it:prob} (most probable, with its probability
{it:beta}), {it:frex} (frequent and exclusive), {it:lift} and {it:score}, as {cmd:labelTopics()} in {it:stm}.


{title:Examples}

{pstd}Click the commands in turn to run them.{p_end}

{p 8 12 2}{stata "tx webuse inaugural, clear":. tx webuse inaugural, clear}{p_end}
{p 8 12 2}{stata "tx dtm, name(m) stopwords(english) numbers(drop) stem replace":. tx dtm, name(m) stopwords(english) numbers(drop) stem replace}{p_end}
{p 8 12 2}{stata "tx stm, dtm(m) k(5) prevalence(c.year) name(s) frame(words) replace":. tx stm, dtm(m) k(5) prevalence(c.year) name(s) frame(words) replace}{p_end}
{p 8 12 2}{stata "frame words: list if rank <= 5, sepby(topic)":. frame words: list if rank <= 5, sepby(topic)}{p_end}


{title:Also see}

{pstd}
{helpb tx_lda:tx lda}, {helpb tx_effect:tx effect}, {helpb tx_searchk:tx searchk}, {helpb tx_newdocs:tx newdocs}, {helpb tx_permtest:tx permtest}, {helpb tx_rtm:tx rtm}, {helpb tx_nubbi:tx nubbi}, {helpb tx_hlda:tx hlda}, {helpb tx_lsa:tx lsa}, {helpb tx_ca:tx ca}, {helpb tx_topics:tx topics}; {helpb txtopical:all commands by topic}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
