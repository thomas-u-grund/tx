{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##topicmodels:[TX-4.4] Topic models}

{pstd}{* txweb}On the web: {browse "https://txcommands.org/reference/lda.html":this command}. Worked examples with results: {browse "https://txcommands.org/tutorial-topics.html":Tutorial 13, Topic models}; {browse "https://txcommands.org/tutorial-topics-over-time.html":Tutorial 14, More on topic models}.{p_end}

{title:Title}

{p 4 8 2}{cmd:tx lda} {hline 2} Latent Dirichlet allocation

{title:Syntax}

{p 8 16 2}{cmd:tx lda} {ifin}{cmd:,} {opt dtm(matrix)} {opt k(#)} [{opt gen:erate(stub)} {opt frame(name)} {opt top(#)}
{opt alpha(#)} {opt maxit:er(#)} {opt tol:erance(#)} {opt held:out} {opt seed(#)} {opt name(model)} {opt replace}]

{p 8 16 2}{cmd:tx lda} {ifin}{cmd:,} {opt dtm(matrix)} {opt k(#)} {opt method(gibbs)} [{opt burn:in(#)} {opt eta(#)} {opt noopt:imize}
{opt stab:ility(#)} {opt resp:onse(varname)} {opt fit:ted(newvar)} {it:options}]

{p 8 16 2}{cmd:tx lda} {ifin}{cmd:,} {opt dtm(matrix)} {opt seedwords(filename)} [{opt resid:ual(#)} {opt method(seeded|keyword)} {opt prev:alence(varlist)} {opt seq:uence(varname)} {opt gamma(#)} {opt time(varname)} {opt state:s(#)}
{opt seedw:eight(#)} {it:options}]

{p 8 16 2}{cmd:tx lda} {ifin}{cmd:,} {opt dtm(matrix)} {opt k(#)} {opt method(biterm)} [{opt maxit:er(#)} {opt alpha(#)} {opt eta(#)}
{opt seed(#)} {it:options}]

{title:Names in the syntax}{* txnames}

{phang}{cmd:name(model)} is a name you choose. It is not a variable or a file: later commands use it to refer to the fitted model, as model(name). It is kept until Stata closes ({helpb tx_save:tx save} keeps it on disk, {helpb tx_dir:tx dir} lists the names in use).{p_end}

{phang}{cmd:dtm(matrix)} is the name you gave a word matrix with {cmd:tx dtm, name()}.{p_end}

{phang}{cmd:frame(name)} is a name you choose for a new Stata frame, a second dataset in memory, that receives the results; look at it with {cmd:frame} {it:name}{cmd:: list}. Your data stay as they are. {opt replace} overwrites a frame of that name.{p_end}

{title:Description}

{pstd}
{cmd:tx lda} answers the question: what are these documents about, when you do not know in advance? It finds {opt k()}
{it:topics} in a word matrix. A topic is a list of probabilities over words: some words are likely in it, most are not.
Every document is a mixture of the topics, for example 70% of one and 30% of another. Neither the topics nor their names
are given to the model; you read the likely words and the documents and decide what each topic is about. This is latent
Dirichlet allocation (Blei, Ng and Jordan 2003).

{pstd}
The command has several variants. By default it is fitted by variational EM. {opt method(gibbs)} fits the same model by
sampling, {opt method(biterm)} is for very short texts, and {opt seedwords()} asks for topics around words that you name.

{pstd}
{bf:Small collections.} Topic models need many documents with many words. With a few hundred documents or fewer, or very
short ones, a model still returns {opt k()} tidy-looking topics, but they can change much with {opt k()}, with how the
text was prepared, with the start and with a few documents added or dropped. Do not read them as findings before you
have checked that they come back: {opt method(gibbs)} with {opt stability(#)}, other values of {opt k()}, and reading
the documents that are high on each topic.

{title:When to use it}

{pstd}
Use it to get an overview of a collection that is too large to read, and to have a number per document that says how much
it deals with each theme. If covariates such as year or party matter, {helpb tx_stm:tx stm} builds them into the model,
and {helpb tx_effect:tx effect} tests how topics differ with them. To compare numbers of topics, use
{helpb tx_searchk:tx searchk}. If you already know the categories, a word list ({helpb tx_dict:tx dict}) or a classifier
({helpb tx_train:tx train}) does the job more directly. To group texts by meaning rather than by shared words, see
{helpb tx_topics:tx topics}.

{title:Options}

{pstd}{bf:All variants}

{phang}{opt dtm(matrix)} the word matrix made by {helpb tx dtm}. Required.{p_end}
{phang}{opt k(#)} the number of topics, 2 to 500. Required, except with {opt seedwords()}. There must be more words than
topics and at least as many documents with words as topics.{p_end}
{phang}{opt gen:erate(stub)} the names of the new variables with each document's topic shares: {it:stub}1, {it:stub}2, ...
Default {cmd:topic}.{p_end}
{phang}{opt frame(name)} a new frame with the top words of each topic.{p_end}
{phang}{opt top(#)} the number of words per topic in the frame. Default 10.{p_end}
{phang}{opt name(model)} keeps the fitted model for {helpb tx_newdocs:tx newdocs}. {cmd:tx effect} needs a model from
{cmd:tx stm}.{p_end}
{phang}{opt maxit:er(#)} the most iterations. Default 1000. Raise it if the output says that the fit stopped before
converging.{p_end}
{phang}{opt tol:erance(#)} variational EM stops when the bound (its measure of fit) improves by less than this share.
Default 1e-4. Sampling runs for all iterations.{p_end}
{phang}{opt held:out} holds out half of the different words of a tenth of the documents and reports how well they are
predicted. It is not available with {opt method(biterm)}.{p_end}
{phang}{opt seed(#)} the seed of the random numbers, used for sampling and for choosing the held-out words. Default 1.{p_end}
{phang}{opt replace} replaces variables, frame or model of the same names.{p_end}
{phang}{opt method(name)} {cmd:vem} (the default), {cmd:gibbs} or {cmd:biterm}; with {opt seedwords()}, {cmd:seeded} (the
default) or {cmd:keyword}.{p_end}
{phang}{opt alpha(#)} how evenly a document is spread over the topics: small values give a document few topics. With
{cmd:vem} it is estimated by default and held fixed if you give it. With {cmd:gibbs} it is the starting value (default
50/{it:k}), and with {cmd:method(seeded)} it is held fixed (default 0.5).{p_end}

{pstd}{bf:Sampling} (with {opt method(gibbs)}, and with {opt seedwords()})

{phang}{opt burn:in(#)} after half this many iterations the priors are re-estimated as the sampler goes. Default 200.
{cmd:method(seeded)} holds the priors fixed.{p_end}
{phang}{opt eta(#)} the prior of the words in a topic: small values give topics with few likely words. Default 0.01.{p_end}
{phang}{opt noopt:imize} holds alpha and eta at their starting values.{p_end}
{phang}{opt stab:ility(#)} fits the model from {it:#} random starts (2 to 100) and reports how well each topic of the
first comes back. Not with {opt seedwords()}.{p_end}
{phang}{opt resp:onse(varname)} a numeric outcome that the topics should also explain. It implies {opt method(gibbs)}.{p_end}
{phang}{opt fit:ted(newvar)} with {opt response()}, a new variable with the fitted values of the outcome.{p_end}

{pstd}{bf:Guided topics and ordered texts}

{phang}{opt seedwords(filename)} a file of seed words, one topic per category. See below.{p_end}
{phang}{opt resid:ual(#)} topics without seed words, added to the seeded ones. Default 0.{p_end}
{phang}{opt seedw:eight(#)} how strongly seed words are pulled into their topic with {cmd:method(seeded)}. Default 0.01.{p_end}
{phang}{opt prev:alence(varlist)} with {opt seedwords()}, covariates of how much documents use each topic.{p_end}
{phang}{opt seq:uence(varname)} documents with the same value that follow each other are parts of one longer text.{p_end}
{phang}{opt gamma(#)} with {opt sequence()}, how strongly a part leans towards the one before, 0 to 1. Default 0.5.{p_end}
{phang}{opt time(varname)} {opt state:s(#)} with {cmd:method(keyword)}, lets the topics' priors change between
{it:#} stretches of time.{p_end}

{title:How to read the output}

{pstd}
On screen: the number of documents and words used, the iterations, and one line per topic with its {it:share}, the average
proportion of the documents that belongs to it, and its most probable words. The shares add up to 1. The topic numbers
are labels only; they have no order.

{pstd}
In your data, {cmd:topic1}, {cmd:topic2}, ... hold the share of each document in each topic. The shares of a document add
up to 1. Documents without words, or left out by {it:if} and {it:in}, are missing.

{pstd}
The frame of {opt frame()} has one row per topic and word:

{p2colset 5 18 20 2}{...}
{p2col:{it:topic}}the topic's number{p_end}
{p2col:{it:rank}}1 for the first word{p_end}
{p2col:{it:prob}}the most probable words of the topic{p_end}
{p2col:{it:beta}}the probability of the word in {it:prob}{p_end}
{p2col:{it:frex}}words that are both frequent in the topic and rare in the others{p_end}
{p2col:{it:lift}}words much more likely in the topic than in the text as a whole; often rare words{p_end}
{p2col:{it:score}}another ranking that favours words that mark the topic off from the others{p_end}
{p2colreset}{...}

{pstd}
Each of the last four columns is a ranking of its own: the words in one row need not be related. Read {it:prob} and
{it:frex} first.

{pstd}
{cmd:r(coherence)} is higher when a topic's top words tend to occur in the same documents. {cmd:r(exclusivity)} is higher
when its top words are not top words elsewhere. Both are for comparing models of the same data.

{title:A worked example}

{pstd}
The commands under {it:Examples} below look for six topics in the 60 inaugural addresses of US presidents, with common
words and numbers removed and words reduced to their stems. The fit converges after 13 iterations. Topic 2 has the
largest share, 29%; its most probable words are {it:us}, {it:nation}, {it:america}, {it:world} and {it:american}. Topic 4,
with 11%, has {it:state}, {it:war}, {it:govern}, {it:great} and {it:nation}.

{pstd}
Note how much the topics share: {it:nation}, {it:govern} and {it:peopl} are near the top of most of them. That is to be
expected with 60 speeches of one kind. The {it:frex} column helps to tell the topics apart, for example {it:thank},
{it:america}, {it:dream} and {it:togeth} for topic 2. To see whether such topics would come back, refit with
{cmd:method(gibbs) stability(5)}. With five topics this gives values between 0.60 and 0.88 for these data: some topics
come back well, others much less.

{pstd}
The last command under Examples uses a file of seed words, {it:themes.csv}, that you write yourself.

{title:What commonly goes wrong}

{phang}{bf:Topics are taken as facts.} The model always returns {opt k()} topics. Check several values of {opt k()},
several starts, and read documents with a high share before naming a topic.{p_end}
{phang}{bf:All topics look the same.} On short documents the estimate of alpha can become large, and every document is
spread over all topics. {cmd:tx lda} says so. Try {cmd:alpha(0.1)}.{p_end}
{phang}{bf:Filler words fill the topics.} Remove stop words and very rare or very common words with
{helpb tx dtm}.{p_end}
{phang}{bf:Earlier results are replaced.} With {opt replace}, a rerun with fewer topics also drops the topic variables
left over from the larger model. Use another {opt generate()} to keep both.{p_end}
{phang}{bf:Order matters for sampling.} {opt method(gibbs)} goes through the documents in the order of the data, so sort by
the identifier before {helpb tx dtm} if you want the same result again.{p_end}

{title:Technical details}

{pstd}
Variational EM (Blei, Ng and Jordan 2003) estimates one alpha for all topics, starting from 50/{it:k}. The start of the
topics is the spectral start of {helpb tx stm}, so the same data give the same result; there is nothing random to seed.
With the same start the results agree closely with {cmd:LDA()} of the R package {it:topicmodels}.

{pstd}
{cmd:perplexity} is exp(-{it:bound}/number of words) on the text the model was fitted to; lower is better.

{pstd}
{bf:Gibbs sampling.} {opt method(gibbs)} samples the topic of every word in turn (Griffiths and Steyvers 2004) for
{opt maxiter()} iterations, by default 1000. After {opt burnin()}/2 iterations, one alpha per topic and the word prior eta
are re-estimated every ten iterations (Minka's fixed point, as in {it:mallet}); {opt nooptimize} holds them at
{opt alpha()} and {opt eta()} (defaults 50/{it:k} and 0.01). The result depends on {opt seed()}; the same seed gives the
same result.

{pstd}
{opt stability(#)} reports, for each topic of the first run, the mean cosine between its words and those of the closest
topic of every other start, each topic matched once. 1 means the same; low values mark topics that would not come back.

{pstd}
{opt response(varname)} is supervised topic modelling (Blei and McAuliffe 2007): topics are chosen to explain a numeric
outcome as well as the words. {cmd:r(coefficients)} has one coefficient per topic. The fitted value of a document is the
sum of the coefficients weighted by its topic shares, so a coefficient is the fitted outcome of a document wholly on that
topic. Documents with a missing outcome are left out; use {helpb tx newdocs} for their topics.

{pstd}
{bf:Short texts: the biterm model.} Tweets, titles and survey answers have too few words each for LDA to learn which words
go together. {opt method(biterm)} (Yan, Guo, Lan and Cheng 2013) gives a topic to every pair of words of a document
instead, learning from all pairs at once, and works out each document's topics from its pairs. It is sampled for
{opt maxiter()} iterations (default 1000), with {opt alpha()} (default 50/{it:k}) and {opt eta()} (0.01) held fixed. The
R package {it:BTM} pairs words at most 15 apart; here any two words of a document make a pair, which is the same for
texts of up to 15 words. It is not for long documents.

{pstd}
{bf:Guided topics.} {opt seedwords(filename)} names the topics you are looking for by a few words each. The file is a
dictionary as for {helpb tx dict}: one line per word, {cmd:category,term}, with {cmd:*} and {cmd:?} allowed. Every
category becomes one topic, in the order of the file, and {opt residual(#)} adds that many topics with no seed words.
{opt k()} is left out. Seed words are single words; a phrase is ignored unless it is a term of the word matrix. If the
matrix is stemmed, the seed words are stemmed too.

{pstd}
{cmd:method(seeded)}, the default, is seeded LDA (Lu et al. 2011; Watanabe and Baturo 2023): each seed word gets extra
weight in its topic, {opt seedweight()} times the number of words in the data. Alpha is held at 0.5 and eta at 0.1. A seed
word can still belong to other topics. With the default weight a seeded topic of a large collection can stay small and
hold little beyond its seed words; look at the shares and words, and try a larger {opt seedweight()}.

{pstd}
{cmd:method(keyword)} is the keyword-assisted topic model (Eshima, Imai and Sasaki 2024): a word of a seeded topic comes
either from the topic's words overall or from its keywords alone, and the model learns how often. Words count by the
information they carry, so frequent words weigh less. {cmd:r(keyword_share)} has the part of each topic that comes from
its keywords. This share is only loosely determined by the data and differs more between seeds than the topics do. The
model, its priors (eta 0.01 for words, 0.1 for keywords, Gamma priors on the alphas, which are sampled) and the weights
of the words are those of the R package {it:keyATM}. With the same texts the two agree closely where the topics are
clear, not to the digit, since the draws differ.

{marker check}{...}
{pstd}
{bf:Check guided topics before you use them.} A seed word does not make a topic about that word. {cmd:tx lda} warns
when not one seed word of a topic is among its ten most probable words ({cmd:r(lost)} names those topics), and when one
topic holds more than 70% of the words. No warning is not proof: fit with several values of {opt seed()} and see that the
topics, and the shares of the documents, come back. This matters most with {cmd:method(keyword)} on few documents whose
words are spread over all topics. On the 60 inaugural speeches the keyword model did not give reliable topics, with or
without {opt time()} or {opt prevalence()}, and {it:keyATM} did not either; on their 5,400 sentences it collapsed into one
large topic with most seeds, as {it:keyATM} also did with some. There, {cmd:method(seeded)}, the default, gave topics
that matched their seed words. A seeded topic is what the data make of your words, not a count of them: read its words
before naming it.

{pstd}
{opt burnin()} and {opt eta()} need sampling and are refused with {cmd:method(vem)}; {opt seedweight()} needs
{opt seedwords()}.

{pstd}
{bf:Covariates with guided topics.} {opt prevalence(varlist)}, with {opt seedwords()}, lets covariates of a document shift how
much it uses each topic. The prior of document {it:d} for topic {it:k} is exp({it:x_d'b_k}) instead of one number per
topic (Dirichlet-multinomial regression, Mimno and McCallum 2008); with {cmd:method(keyword)} this is the covariate model
of the R package {it:keyATM}. {it:b} is returned in {cmd:r(prevalence)}, one row per topic. With {cmd:method(keyword)} it
is sampled, as in {it:keyATM} (normal prior, standard deviation 1 for standardised covariates), and {cmd:r(prevalence)} is
the mean of the draws of the second half; the two agree roughly, not to the digit, and single seeds can differ, so try
several. With {cmd:method(seeded)} {it:b} is taken at the top of its posterior. A coefficient moves the prior of its own
topic only: compare topics with each other. For trends over time, give the spline variables of {helpb mkspline}.
{helpb tx_newdocs:tx newdocs} uses the average prior.

{pstd}
{bf:Order and time.} {opt sequence(varname)} is for documents that are parts of longer texts, such as the sentences or
paragraphs of {helpb tx_reshape:tx reshape}: a part whose value of {it:varname} is that of the observation before it leans
towards that part's topics. The topic counts of the part before, times {opt gamma()}, are added to the prior (sequential
LDA, as {it:textmodel_seqlda} of the R package {it:seededlda}; the alphas are held fixed, and results agree with it only
roughly). It goes with {cmd:method(gibbs)} and with {opt seedwords()}.

{pstd}
{opt time(varname)} {opt states(#)}, with {opt seedwords()} and {cmd:method(keyword)}, is the dynamic keyword model of
{it:keyATM}: the periods (the values of {it:varname}) pass through {opt states()} states one after the other, and each
state has its own prior for the topics, so the change points are estimated. {cmd:r(states)} gives each period's state and
{cmd:r(state_alpha)} the priors, both as drawn in the last iteration. The states come from one run of the sampler: check
them with other seeds, and see {help tx_lda##check:the checks above}.

{title:Stored results}

{pstd}Scalars: {cmd:r(N)} documents, {cmd:r(N_terms)} words, {cmd:r(k)}, {cmd:r(iterations)}, {cmd:r(converged)},
{cmd:r(bound)}, {cmd:r(alpha)}, {cmd:r(perplexity)}; with {opt heldout} {cmd:r(heldout)}; with sampling {cmd:r(eta)}; with
{opt response()} {cmd:r(residual)}, the residual variance of the outcome.{p_end}
{pstd}Matrices, one row per topic: {cmd:r(share)}, {cmd:r(coherence)}, {cmd:r(exclusivity)}; {cmd:r(corr)}, the
correlations of the topic shares across documents; with sampling {cmd:r(alphas)}; as asked {cmd:r(stability)},
{cmd:r(coefficients)}, {cmd:r(keyword_share)}, {cmd:r(prevalence)}, {cmd:r(states)} and {cmd:r(state_alpha)}.{p_end}
{pstd}With {opt seedwords()}: {cmd:r(topics)}, the names of the topics, and {cmd:r(lost)}, the guided topics without a seed
word among their top ten.{p_end}


{title:Examples}

{pstd}Click a command to run it. Those that are not underlined need a file, model or package of your own.{p_end}

{p 8 12 2}{stata "tx webuse inaugural, clear":. tx webuse inaugural, clear}{p_end}
{p 8 12 2}{stata "tx dtm, name(m) stopwords(english) numbers(drop) stem replace":. tx dtm, name(m) stopwords(english) numbers(drop) stem replace}{p_end}
{p 8 12 2}{stata "tx lda, dtm(m) k(6) frame(words) replace":. tx lda, dtm(m) k(6) frame(words) replace}{p_end}
{p 8 12 2}{stata "frame words: list if rank <= 5, sepby(topic)":. frame words: list if rank <= 5, sepby(topic)}{p_end}
{p 8 12 2}{cmd:. tx lda, dtm(m) seedwords(themes.csv) residual(3) replace}{p_end}


{title:Also see}

{pstd}
{helpb tx_stm:tx stm}, {helpb tx_effect:tx effect}, {helpb tx_searchk:tx searchk}, {helpb tx_newdocs:tx newdocs}, {helpb tx_permtest:tx permtest}, {helpb tx_rtm:tx rtm}, {helpb tx_nubbi:tx nubbi}, {helpb tx_hlda:tx hlda}, {helpb tx_lsa:tx lsa}, {helpb tx_ca:tx ca}, {helpb tx_topics:tx topics}; {helpb txtopical:all commands by topic}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
