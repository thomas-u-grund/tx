{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##topicmodels:[TX-4.4] Topic models}

{pstd}{* txweb}On the web: {browse "https://txcommands.org/reference/searchk.html":this command}. Worked examples with results: {browse "https://txcommands.org/tutorial-topics.html":Tutorial 13, Topic models}.{p_end}

{title:Title}

{p 4 8 2}{cmd:tx searchk} {hline 2} Compare numbers of topics

{title:Syntax}

{p 8 16 2}{cmd:tx searchk} {ifin}{cmd:,} {opt dtm(matrix)} {opt k(numlist)} [{opt prev:alence(varlist)} {opt lda} {opt method(vem|gibbs)} {opt alpha(#)} {opt maxit:er(#)} {opt seed(#)} {opt frame(name)} {opt replace}]{p_end}

{title:Names in the syntax}{* txnames}

{phang}{cmd:dtm(matrix)} is the name you gave a word matrix with {cmd:tx dtm, name()}.{p_end}

{phang}{cmd:frame(name)} is a name you choose for a new Stata frame, a second dataset in memory, that receives the results; look at it with {cmd:frame} {it:name}{cmd:: list}. Your data stay as they are. {opt replace} overwrites a frame of that name.{p_end}

{title:Description}

{pstd}
{cmd:tx searchk} helps with the question: how many topics? It fits {helpb tx stm} (or, with {opt lda}, {helpb tx lda})
once for every number in {opt k()} and lists the fits side by side. Each time it holds out half of the different words of
a tenth of the documents and asks how well the model predicts them. It also averages two measures of the topics:
{it:coherence}, whether a topic's top words occur together in documents, and {it:exclusivity}, whether they belong to one
topic only. No variables are left behind.

{title:When to use it}

{pstd}
Use it before settling on a model, to narrow the range of {opt k()}. It cannot choose for you. No number settles the
choice: fit the candidates, read their topics and take the number whose topics you can explain and that serves your
question.

{title:Options}

{phang}{opt dtm(matrix)} the word matrix made by {helpb tx dtm}. Required.{p_end}
{phang}{opt k(numlist)} the numbers of topics to try, each from 2 to 500. Required. For example {cmd:k(5 10 20)} or
{cmd:k(5(5)30)}. Every number costs one fit.{p_end}
{phang}{opt prev:alence(varlist)} covariates for the structural topic model. Not with {opt lda}.{p_end}
{phang}{opt lda} compare {helpb tx_lda:tx lda} fits instead.{p_end}
{phang}{opt method(vem|gibbs)} with {opt lda}, how it is fitted. Default {cmd:vem}.{p_end}
{phang}{opt alpha(#)} with {opt lda}, holds alpha at this value.{p_end}
{phang}{opt maxit:er(#)} most iterations of each fit. The default is that of the model: 500 for {cmd:stm}, 1000 for
{cmd:lda}.{p_end}
{phang}{opt seed(#)} the seed, used to choose the held-out words (and for sampling). Default 1.{p_end}
{phang}{opt frame(name)} keeps the table in a new frame.{p_end}
{phang}{opt replace} overwrites a frame of that name.{p_end}

{title:How to read the output}

{p2colset 5 20 22 2}{...}
{p2col:{it:topics}}the number of topics ({it:k} in the frame){p_end}
{p2col:{it:held-out}}average log probability of a held-out word; closer to zero (higher) is better{p_end}
{p2col:{it:perplexity}}exp(-held-out); lower is better{p_end}
{p2col:{it:coherence}}mean over topics; higher (closer to zero) is better{p_end}
{p2col:{it:exclusivity}}mean over topics; higher is better{p_end}
{p2col:{it:iterations}}how long each fit took{p_end}
{p2colreset}{...}

{pstd}
The frame has the variables {it:k}, {it:heldout}, {it:perplexity}, {it:coherence}, {it:exclusivity}, {it:bound} and
{it:iterations}. {cmd:tx plot searchk} draws held-out likelihood, coherence and exclusivity against {it:k}. No warning is
shown when a fit stops before converging; compare {it:iterations} with {opt maxiter()}.

{title:A worked example}

{pstd}
The commands under {it:Examples} below try 3, 5 and 7 topics on the inaugural addresses. The held-out likelihood falls from
-7.08 (3 topics) to -7.25 (5) and -7.31 (7), so perplexity rises from 1188 to 1491. Coherence also falls, from -6.86 to
-7.38, while exclusivity rises from 7.38 to 8.32.

{pstd}
This is a common pattern: more topics are more distinct but less coherent. Here held-out likelihood favours few topics, as
one would expect with only 60 documents (6 of them hold out words). The differences are modest. Read the topics for 3, 5
and 7 before choosing.

{title:What commonly goes wrong}

{phang}{bf:The best number is taken as the truth.} The measures often disagree, and other data splits can reverse small
differences. Try another {opt seed()}.{p_end}
{phang}{bf:Too few documents.} With fewer than 10 documents nothing can be held out and {it:held-out} is missing. With a
few dozen it rests on very few documents.{p_end}
{phang}{bf:Values are compared across different preparations.} Compare only fits of the same word matrix.{p_end}
{phang}{bf:It is slow.} Each value of {opt k()} is a full fit. Start with a few values spaced widely.{p_end}

{title:Technical details}

{pstd}
One tenth of the documents (rounded down) is chosen at random, and in each of them half of the different words are removed
from the fit, except that every word stays somewhere in the training text. The held-out figure is the mean over these
documents of the mean log probability of a removed word. Coherence and exclusivity are those of {helpb tx stm}, as in the
R package {it:stm}, each over the ten most probable words of a topic.

{title:Stored results}

{pstd}matrix {cmd:r(table)}: one row per {it:k}, with columns {it:k}, {it:heldout}, {it:perplexity}, {it:coherence},
{it:exclusivity}, {it:bound} and {it:iterations}{p_end}


{title:Examples}

{pstd}Click the commands in turn to run them.{p_end}

{p 8 12 2}{stata "tx webuse inaugural, clear":. tx webuse inaugural, clear}{p_end}
{p 8 12 2}{stata "tx dtm, name(m) stopwords(english) numbers(drop) stem replace":. tx dtm, name(m) stopwords(english) numbers(drop) stem replace}{p_end}
{p 8 12 2}{stata "tx searchk, dtm(m) k(3 5 7) frame(fits) replace":. tx searchk, dtm(m) k(3 5 7) frame(fits) replace}{p_end}
{p 8 12 2}{stata "tx plot searchk, frame(fits)":. tx plot searchk, frame(fits)}{p_end}


{title:Also see}

{pstd}
{helpb tx_lda:tx lda}, {helpb tx_stm:tx stm}, {helpb tx_effect:tx effect}, {helpb tx_newdocs:tx newdocs}, {helpb tx_permtest:tx permtest}, {helpb tx_rtm:tx rtm}, {helpb tx_nubbi:tx nubbi}, {helpb tx_hlda:tx hlda}, {helpb tx_lsa:tx lsa}, {helpb tx_ca:tx ca}, {helpb tx_topics:tx topics}; {helpb txtopical:all commands by topic}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
