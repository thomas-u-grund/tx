{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##topicmodels:[TX-2.4] Topic models}

{title:Title}

{p 4 8 2}{cmd:tx lda} {hline 2} Latent Dirichlet allocation

{title:Syntax}

{p 8 16 2}{cmd:tx lda} {ifin}{cmd:,} {opt dtm(matrix)} {opt k(#)} [{opt gen:erate(stub)} {opt frame(name)} {opt top(#)}
{opt alpha(#)} {opt maxit:er(#)} {opt tol:erance(#)} {opt held:out} {opt seed(#)} {opt name(model)} {opt replace}]

{p 8 16 2}{cmd:tx lda} {ifin}{cmd:,} {opt dtm(matrix)} {opt k(#)} {opt method(gibbs)} [{opt burn:in(#)} {opt eta(#)} {opt noopt:imize}
{opt stab:ility(#)} {opt resp:onse(varname)} {opt fit:ted(newvar)} {it:options}]

{p 8 16 2}{cmd:tx lda} {ifin}{cmd:,} {opt dtm(matrix)} {opt seeds(filename)} [{opt resid:ual(#)} {opt method(seeded|keyword)} {opt prev:alence(varlist)} {opt seq:uence(varname)} {opt gamma(#)} {opt time(varname)} {opt state:s(#)}
{opt seedw:eight(#)} {it:options}]

{p 8 16 2}{cmd:tx lda} {ifin}{cmd:,} {opt dtm(matrix)} {opt k(#)} {opt method(biterm)} [{opt maxit:er(#)} {opt alpha(#)} {opt eta(#)}
{opt seed(#)} {it:options}]

{title:Names in the syntax}{* txnames}

{phang}{cmd:name(model)} is a name you choose. It is not a variable or a file: later commands use it to refer to the fitted model, as model(name). It is kept until Stata closes ({helpb tx_save:tx save} keeps it on disk, {helpb tx_dir:tx dir} lists the names in use).{p_end}

{phang}{cmd:dtm(matrix)} is the name you gave a word matrix with {cmd:tx dtm, name()}.{p_end}

{phang}{cmd:frame(name)} is a name you choose for a new Stata frame, a second dataset in memory, that receives the results; look at it with {cmd:frame} {it:name}{cmd:: list}. Your data stay as they are. {opt replace} overwrites a frame of that name.{p_end}

{title:Description}

{pstd}
Finds {opt k()} topics in a word matrix by variational EM (Blei, Ng and Jordan 2003), estimating one alpha for all
topics, starting from 50/{it:k}. The start of the topics is the spectral start of {helpb tx stm}, so the same data
give the same result; there is nothing random to seed. With the same start the results agree closely with
{cmd:LDA()} of the R package {it:topicmodels}.

{pstd}
{bf:Small collections.} Topic models need many documents with many words. With a few hundred documents or fewer, or very
short ones, a model still returns {opt k()} tidy-looking topics, but they can change much with {opt k()}, with how the
text was prepared, with the start and with a few documents added or dropped. Do not read them as findings before you
have checked that they come back: {opt method(gibbs)} with {opt stability(#)}, other values of {opt k()}, and reading
the documents that are high on each topic.

{pstd}
{opt alpha(#)} holds alpha fixed. Alpha says how evenly a document is spread over the topics: small values give
documents few topics each. By default it is estimated. On short documents the estimate can become large, and then
all topics come out alike; {cmd:tx lda} says so. Try {cmd:alpha(0.1)}.

{pstd}
The other options and the frame are as for {helpb tx stm}; {opt maxiter()} is 1000 and {opt tolerance()} 1e-4 by default.

{title:Gibbs sampling}

{pstd}
{opt method(gibbs)} goes through the documents in the order of the data, so the same {opt seed()} gives the same result
only for data in the same order: sort by the identifier before {helpb tx dtm}.

{pstd}
{opt method(gibbs)} samples the topic of every word in turn (Griffiths and Steyvers 2004) for {opt maxiter()}
iterations, by default 1000. After {opt burnin()}/2 iterations, one alpha per topic and the word prior eta are
re-estimated every ten iterations (Minka's fixed point, as in {it:mallet}); {opt nooptimize} holds them at
{opt alpha()} and {opt eta()} (defaults 50/{it:k} and 0.01). The result depends on {opt seed()}; the same seed
gives the same result.

{pstd}
{opt stability(#)} fits the model from {it:#} random starts and reports, for each topic of the first, the mean
cosine between its words and those of the closest topic of every other start. Low values mark topics that would
not come back.

{pstd}
{opt response(varname)} is supervised topic modelling (Blei and McAuliffe 2007): topics are chosen to explain a
numeric outcome as well as the words. {cmd:r(coefficients)} has the outcome's coefficient on each topic's share and
{opt fitted()} the fitted values. Documents with a missing outcome are left out; use {helpb tx newdocs} for their
topics.

{title:Short texts: the biterm model}

{pstd}
Tweets, titles and survey answers have too few words each for LDA to learn which words go together. {opt method(biterm)}
(Yan, Guo, Lan and Cheng 2013) gives a topic to every pair of words of a document instead, learning from all pairs at once,
and works out each document's topics from its pairs. It is sampled for {opt maxiter()} iterations (default 1000), with
{opt alpha()} (default 50/{it:k}) and {opt eta()} (0.01) held fixed. The R package {it:BTM} pairs words at most 15 apart;
here any two words of a document make a pair, which is the same for texts of up to 15 words.

{title:Guided topics}

{pstd}
{opt seeds(filename)} names the topics you are looking for by a few words each. The file is a dictionary as for
{helpb tx dict}: one line per word, {cmd:category,term}, with {cmd:*} and {cmd:?} allowed. Every category becomes one topic,
in the order of the file, and {opt residual(#)} adds that many topics with no seed words. {opt k()} is left out. Seed words
are single words; a phrase is ignored unless it is a term of the word matrix. If the matrix is stemmed, the seed words are
stemmed too.

{pstd}
{cmd:method(seeded)}, the default, is seeded LDA (Lu et al. 2011; Watanabe and Baturo 2023): each seed word gets extra
weight in its topic, {opt seedweight()} times the number of words in the data (default 0.01). Alpha is held at 0.5 and
eta at 0.1. A seed word can still belong to other topics. With the default weight a seeded topic of a large
collection can stay small and hold little beyond its seed words; look at the shares and words, and try a larger
{opt seedweight()}.

{pstd}
{cmd:method(keyword)} is the keyword-assisted topic model (Eshima, Imai and Sasaki 2024): a word of a seeded topic comes
either from the topic's words overall or from its keywords alone, and the model learns how often. Words count by the
information they carry, so frequent words weigh less. {cmd:r(keyword_share)} has the part of each topic that comes from its
keywords. This share is only loosely determined by the data and differs more between seeds than the topics do.
The model, its priors (eta 0.01 for words, 0.1 for keywords, Gamma priors on the alphas, which are sampled) and the weights
of the words are those of the R package {it:keyATM}. With the same texts the two agree closely where the topics are clear,
not to the digit, since the draws differ.

{marker check}{...}
{pstd}
{bf:Check guided topics before you use them.} A seed word does not make a topic about that word. {cmd:tx lda} warns
when not one seed word of a topic is among its ten most probable words ({cmd:r(lost)} names those topics), and when one
topic holds more than 70% of the words. No warning is not proof: fit with several values of {opt seed()} and see that the
topics, and the shares of the documents, come back. This matters most with {cmd:method(keyword)} on few documents whose
words are spread over all topics. On the 60 inaugural speeches the keyword model did not give reliable topics, with or
without {opt time()} or {opt prevalence()}, and {it:keyATM} did not either; on their 5,400 sentences it collapsed into one
large topic with most seeds, as {it:keyATM} also did with some. There, {cmd:method(seeded)}, the default, gave topics
that matched their seed words.

{pstd}
{opt burnin()} and {opt eta()} need sampling and are refused with {cmd:method(vem)}; {opt seedweight()} needs {opt seeds()}.

{pstd}
Guided topics are sampled: {opt burnin()}, {opt maxiter()}, {opt alpha()}, {opt eta()}, {opt nooptimize} and {opt seed()}
work as above. A seeded topic is what the data make of your words, not a count of them: read its words before naming it,
and fit a few seeds to see that it holds.

{pstd}
{opt prevalence(varlist)}, with {opt seeds()}, lets covariates of a document shift how much it uses each topic. The
prior of document {it:d} for topic {it:k} is exp({it:x_d'b_k}) instead of one number per topic (Dirichlet-multinomial
regression, Mimno and McCallum 2008); with {cmd:method(keyword)} this is the covariate model of the R package
{it:keyATM}. {it:b} is returned in {cmd:r(prevalence)}, one row per topic. With {cmd:method(keyword)} it is sampled, as in
{it:keyATM} (normal prior, standard deviation 1 for standardised covariates), and {cmd:r(prevalence)} is the mean of the
draws of the second half; the two agree roughly, not to the digit, and single seeds can differ, so try several. With
{cmd:method(seeded)} {it:b} is taken at the top of its posterior. A coefficient moves the prior of its own topic only: compare topics with each other. For
trends over time, give the spline variables of {helpb mkspline}. {helpb tx_newdocs:tx newdocs} uses the average prior.

{title:Order and time}

{pstd}
{opt sequence(varname)} is for documents that are parts of longer texts, such as the sentences or paragraphs of
{helpb tx_reshape:tx reshape}: a part whose value of {it:varname} is that of the observation before it leans towards
that part's topics. {opt gamma(#)}, 0 to 1 (default 0.5), says how much: the topic counts of the part before, times
{it:gamma}, are added to the prior (sequential LDA, as {it:textmodel_seqlda} of the R package {it:seededlda}; the
alphas are held fixed, and results agree with it only roughly). It goes with {cmd:method(gibbs)} and with {opt seeds()}.

{pstd}
{opt time(varname)} {opt states(#)}, with {opt seeds()} and {cmd:method(keyword)}, is the dynamic keyword model of
{it:keyATM}: the periods (the values of {it:varname}) pass through {opt states()} states one after the other, and each
state has its own prior for the topics, so the change points are estimated. {cmd:r(states)} gives each period's state
and {cmd:r(state_alpha)} the priors, both as drawn in the last iteration. The states come from one run of the sampler:
check them with other seeds, and see {help tx_lda##check:the checks above}.

{title:Stored results}

{p 4 4 2}As {helpb tx stm}, and {cmd:r(alpha)}, {cmd:r(perplexity)}; with Gibbs sampling {cmd:r(eta)}, matrices
{cmd:r(alphas)}, and as asked {cmd:r(stability)}, {cmd:r(coefficients)} and {cmd:r(residual)}; with {opt seeds()} {cmd:r(topics)},
the names of the topics, and with {cmd:method(keyword)} {cmd:r(keyword_share)}; with {opt seeds()} also {cmd:r(lost)}, the guided topics without a seed word among their top ten; with {opt prevalence()} also {cmd:r(prevalence)}.


{title:Examples}

{pstd}Click a command to run it. Those that are not underlined need a file, model or package of your own.{p_end}

{p 8 12 2}{stata "tx webuse inaugural, clear":. tx webuse inaugural, clear}{p_end}
{p 8 12 2}{stata "tx dtm, name(m) stopwords(english) numbers(drop) stem replace":. tx dtm, name(m) stopwords(english) numbers(drop) stem replace}{p_end}
{p 8 12 2}{stata "tx lda, dtm(m) k(6) frame(words) replace":. tx lda, dtm(m) k(6) frame(words) replace}{p_end}
{p 8 12 2}{stata "frame words: list if rank <= 5, sepby(topic)":. frame words: list if rank <= 5, sepby(topic)}{p_end}
{p 8 12 2}{cmd:. tx lda, dtm(m) seeds(themes.csv) residual(3) replace}{p_end}


{title:Also see}

{pstd}
{helpb tx_stm:tx stm}, {helpb tx_effect:tx effect}, {helpb tx_searchk:tx searchk}, {helpb tx_newdocs:tx newdocs}, {helpb tx_permtest:tx permtest}, {helpb tx_rtm:tx rtm}, {helpb tx_nubbi:tx nubbi}, {helpb tx_hlda:tx hlda}, {helpb tx_lsa:tx lsa}, {helpb tx_ca:tx ca}, {helpb tx_topics:tx topics}; {helpb txtopical:all commands by topic}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
