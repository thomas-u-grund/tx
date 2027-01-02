{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##topicmodels:[TX-4.4] Topic models}

{pstd}{* txweb}On the web: {browse "https://txcommands.org/reference/stm.html":this command}. Worked examples with results: {browse "https://txcommands.org/tutorial-topics.html":Tutorial 13, Topic models}; {browse "https://txcommands.org/tutorial-topics-over-time.html":Tutorial 14, More on topic models}.{p_end}

{title:Title}

{p 4 8 2}{cmd:tx stm} {hline 2} Structural topic model

{title:Syntax}

{p 8 16 2}{cmd:tx stm} {ifin}{cmd:,} {opt dtm(matrix)} {opt k(#)} [{it:options}]

{title:Names in the syntax}{* txnames}

{phang}{cmd:dtm(matrix)} is the name you gave a word matrix with {cmd:tx dtm, name()}.{p_end}

{title:Description}

{pstd}
{cmd:tx stm} answers two questions at once: what are these documents about, and does that differ with what you know about
them, such as year, party or treatment group? It finds {opt k()} {it:topics} in a word matrix. A topic is a list of
probabilities over words, and each document is a mixture of topics. With {opt prevalence()} the mixture may depend on
document covariates. This is the {it:structural topic model} of Roberts, Stewart and Tingley, as the R package {it:stm}
fits it. Without {opt prevalence()} it is the correlated topic model.

{pstd}
With {opt content()}, how a topic is worded may also differ between groups, for example how two parties talk about taxes.

{pstd}
{bf:Small collections.} With a few hundred documents or fewer, or very short ones, the topics, and any effect of a
covariate on them, can change much with {opt k()}, with how the text was prepared, with the start and with a few
documents added or dropped. The same data giving the same result (the spectral start) does not show that the result is
stable. Fit other values of {opt k()}, compare {opt init(random)} with several {opt seed()}s, and read the documents.

{title:When to use it}

{pstd}
Use it when you have covariates that should shape the topics, or whose relation to the topics you want to study. Follow
it with {helpb tx_effect:tx effect} for estimates with standard errors. Without covariates, {helpb tx_lda:tx lda} is the
simpler choice, and it also offers sampling, guided topics and a model for short texts. {helpb tx_searchk:tx searchk}
compares numbers of topics, and {helpb tx_permtest:tx permtest} checks the effect of a two-valued covariate.

{title:Options}

{phang}{opt dtm(matrix)} the word matrix made by {helpb tx dtm}. Required.{p_end}
{phang}{opt k(#)} the number of topics, 2 to 500. Required. There must be more words than topics and at least as many
documents with words as topics.{p_end}
{phang}{opt prev:alence(varlist)} covariates of how much documents use each topic. Factor variables such as {cmd:i.party}
are allowed.{p_end}
{phang}{opt gammap:rior(pooled|l1)} the prior on the prevalence coefficients. Default {cmd:pooled}; {cmd:l1} is a lasso,
for many covariates. It needs {opt prevalence()}.{p_end}
{phang}{opt sigma:prior(#)} 0 to 1: pulls the correlations between topics towards none. Default 0.{p_end}
{phang}{opt init(spectral|lda|random)} how the fit starts. Default {cmd:spectral}, which uses no random numbers.{p_end}
{phang}{opt cont:ent(varname)} a variable with 2 to 20 values by which topics use different words.{p_end}
{phang}{opt kap:pa(l1|jeffreys)} with {opt content()}, how the words by group are estimated. Default {cmd:l1}.{p_end}
{phang}{opt gen:erate(stub)} the topic shares go to {it:stub}1, {it:stub}2, ... Default {cmd:topic}.{p_end}
{phang}{opt frame(name)} a new frame with the top words of each topic.{p_end}
{phang}{opt name(model)} keeps the model for {helpb tx effect} and {helpb tx newdocs}.{p_end}
{phang}{opt top(#)} words per topic in the frame. Default 10.{p_end}
{phang}{opt maxit:er(#)} the most iterations. Default 500.{p_end}
{phang}{opt tol:erance(#)} stop when the bound (the measure of fit) improves by less than this share. Default 1e-5.{p_end}
{phang}{opt held:out} holds out half of the different words of a tenth of the documents and reports how well they are
predicted ({cmd:r(heldout)}).{p_end}
{phang}{opt seed(#)} chooses the held-out words and the {cmd:lda} and {cmd:random} starts. Default 1.{p_end}
{phang}{opt replace} replaces variables, frame or model.{p_end}

{pstd}
The options of sampling, such as {opt method()}, {opt eta()}, {opt burnin()} and {opt alpha()}, belong to
{helpb tx_lda:tx lda} and are refused here.

{title:How to read the output}

{pstd}
On screen: the documents and words used, the iterations, and one line per topic with its {it:share}, the average
proportion of the documents that belongs to it, and its most probable words. A warning appears if the fit stopped before
converging.

{pstd}
In your data, {cmd:topic1}, {cmd:topic2}, ... hold each document's share of each topic; a document's shares add up to 1.
Documents without words, with a missing covariate, or not in the matrix are missing.

{pstd}
The frame has one row per topic and word:

{p2colset 5 18 20 2}{...}
{p2col:{it:topic}}the topic's number{p_end}
{p2col:{it:rank}}1 for the first word{p_end}
{p2col:{it:prob}}the most probable words of the topic{p_end}
{p2col:{it:beta}}the probability of the word in {it:prob}{p_end}
{p2col:{it:frex}}words both frequent in the topic and rare in the others{p_end}
{p2col:{it:lift}}words much more likely in the topic than in the text as a whole; often rare words{p_end}
{p2col:{it:score}}another ranking that marks topics off from each other{p_end}
{p2col:{it:group}}with {opt content()}: the words overall ("all") and each group's most probable words{p_end}
{p2colreset}{...}

{pstd}
{it:prob}, {it:frex}, {it:lift} and {it:score} are the four lists of {cmd:labelTopics()} in {it:stm}. Each is a ranking of
its own. With {opt content()}, the group rows fill only {it:prob} and {it:beta}.

{title:A worked example}

{pstd}
The commands under {it:Examples} below fit five topics to the 60 inaugural addresses, letting the year shape how much
each speech uses each topic. The fit converges after 43 iterations. Topic 2 ({it:us}, {it:nation}, {it:america},
{it:world}) has a share of 29%, topic 1 ({it:govern}, {it:state}, {it:constitut}, {it:power}) 23%, topic 4 21%,
topic 3 ({it:nation}, {it:world}, {it:peopl}, {it:can}) 15% and topic 5 12%.

{pstd}
The {it:frex} words tell more than the most probable ones: {it:union}, {it:object}, {it:constitut} and {it:opinion} for
topic 1, {it:thank}, {it:dream}, {it:america} and {it:togeth} for topic 2. Single documents can be almost entirely on one
topic: Washington's address of 1789 has more than 99% of topic 1. To see how the topics move with the year, go on with
{cmd:tx effect c.year, model(s)}.

{title:What commonly goes wrong}

{phang}{bf:A topic is named from three words.} Read the {it:frex} words and several documents with a high share.{p_end}
{phang}{bf:One run is reported.} Fit other values of {opt k()} and another start, and see whether the topics you care
about come back.{p_end}
{phang}{bf:Covariates drop observations.} Documents with a missing value of a covariate are left out of the fit.
Check the number of documents in the output.{p_end}
{phang}{bf:The variables are used as measurements with standard errors.} A plain {helpb regress} on the shares ignores that
they are estimates. Use {helpb tx_effect:tx effect}.{p_end}
{phang}{bf:Comparing with R gives other numbers.} See the note on {cmd:recoverEG} under Technical details.{p_end}

{title:Technical details}

{pstd}
The model is fitted by variational EM with the spectral start, the variational updates and the prior on the coefficients
of {it:stm}. The one difference: the recovery step of the start is solved exactly, which in {it:stm} is
{cmd:control=list(recoverEG=FALSE)}. {it:stm}'s default approximates that step, and its result can change with the last
digit of the input. Compare with R using that setting.

{pstd}
With {opt content()}, the default {cmd:kappa(l1)} is {it:stm}'s default: a lasso, with the penalty that minimises
deviance + 2 (number of coefficients). {cmd:kappa(jeffreys)} is its {cmd:kappa.prior="Jeffreys"}. {it:stm} stops its
inner optimisation early and {cmd:tx} does not. With {cmd:kappa(jeffreys)} the two then differ in the third decimal. With
the lasso, {it:stm}'s defaults can differ from {cmd:tx} in the first or second decimal of a topic proportion; with
{cmd:control=list(tau.tol=1e-12, tau.maxit=1e7)} they agree to the third. {helpb tx newdocs} places new documents with
the groups' words weighted by their documents, as {it:stm}'s {cmd:fitNewDocuments} does by default; their own group is
not used.

{pstd}
Splines and interactions work as in other commands: make the variables with {helpb mkspline} or write {cmd:c.day##c.day}.

{pstd}
{opt gammaprior(l1)}, {opt sigmaprior()} and {opt init()} are {it:stm}'s {cmd:gamma.prior="L1"}, {cmd:sigma.prior} and
{cmd:init.type}. The lasso keeps or drops a covariate for all topics together, with the penalty that minimises the
residual sum of squares + 2 (number of coefficients). The {cmd:lda} and {cmd:random} starts draw random numbers of their
own, so their results agree with {it:stm}'s only as two starts of {it:stm} agree; compare several seeds and keep the fit
with the highest {cmd:r(bound)}.

{pstd}
{bf:Choosing the number of topics.} {helpb tx searchk} fits several values of {opt k()} and lists them side by side.
Compare coherence (higher is better), exclusivity (higher is better) and the held-out likelihood. Then read the topics. No
number settles the choice.

{title:Stored results}

{pstd}Scalars: {cmd:r(N)} documents, {cmd:r(N_terms)} words, {cmd:r(k)}, {cmd:r(iterations)}, {cmd:r(converged)},
{cmd:r(bound)}; with {opt heldout} {cmd:r(heldout)}.{p_end}
{pstd}Matrices, one row per topic: {cmd:r(share)}, {cmd:r(coherence)}, {cmd:r(exclusivity)}; {cmd:r(corr)}, the
correlations of the topic proportions across documents.{p_end}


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
