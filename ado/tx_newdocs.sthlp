{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##topicmodels:[TX-4.4] Topic models}

{pstd}{* txweb}On the web: {browse "https://txcommands.org/reference/newdocs.html":this command}. Worked examples with results: {browse "https://txcommands.org/tutorial-topics-over-time.html":Tutorial 14, More on topic models}.{p_end}

{title:Title}

{p 4 8 2}{cmd:tx newdocs} {hline 2} Topics of documents a model did not learn from

{title:Syntax}

{p 8 16 2}{cmd:tx newdocs} {ifin}{cmd:,} {opt mod:el(name)} {opt dtm(matrix)} [{opt gen:erate(stub)} {opt replace}]{p_end}

{title:Names in the syntax}{* txnames}

{phang}{cmd:dtm(matrix)} is the name you gave a word matrix with {cmd:tx dtm, name()}.{p_end}

{phang}{cmd:model()} is the name you gave the fitted model with {cmd:tx stm, name()} or {cmd:tx lda, name()}.{p_end}

{title:Description}

{pstd}
{cmd:tx newdocs} answers the question: how much do new documents deal with topics that were found earlier? It takes a
model kept with {opt name()} by {helpb tx stm} or {helpb tx lda} and gives topic shares to the documents of a word matrix,
using the words the model knows. The topics do not change.

{title:When to use it}

{pstd}
Use it when new texts arrive, or to fit a model on part of the data (for example an earlier period, or a training sample)
and apply it to the rest. If the new texts may bring new themes, fit a new model instead: words the model has not seen are
ignored.

{title:Options}

{phang}{opt mod:el(name)} the name given in {cmd:name()} when the model was fitted. Required. {helpb tx_save:tx save}
keeps a model on disk.{p_end}
{phang}{opt dtm(matrix)} a word matrix that holds the new documents. Required. Prepare it the same way as the matrix of the
model (stop words, stemming and so on), or the words will not match.{p_end}
{phang}{opt gen:erate(stub)} the shares go to {it:stub}1, {it:stub}2, ... Default {cmd:topic}.{p_end}
{phang}{opt replace} writes into variables of the same names; observations outside {it:if} and {it:in} keep their values.{p_end}

{title:How to read the output}

{pstd}
On screen: the number of documents that received shares, the percentage of their word occurrences that the model knows, and
the perplexity. The new variables hold each document's shares, which add up to 1. Their numbers are those of the topics of
the model. Observations left out by {it:if} and {it:in}, and documents without a known word, are missing.

{pstd}
{cmd:perplexity} says how surprising the words are given the shares: lower is better. It is computed on the words the shares
were inferred from, so compare it between models, not with a held-out figure.

{title:A worked example}

{pstd}
The commands under {it:Examples} below fit five topics to the inaugural addresses before 1990 and then place the later
ones. Nine speeches receive shares; the model knows 94.4% of their word occurrences, and the perplexity is 1279.0. In all
nine, the second topic of the earlier model ({it:us}, {it:nation}, {it:world}) has the largest share, between about 51%
and 76%. The option {cmd:generate(new)} keeps these shares apart from the variables of the fit.

{title:What commonly goes wrong}

{phang}{bf:Shares of two models in one variable.} With {opt replace}, the new documents get the new shares and the others
keep what was there. That is what you want after fitting the same model on the other documents, but not otherwise. Use
another {opt generate()} to keep them apart.{p_end}
{phang}{bf:The matrix was prepared differently.} A low percentage of known words is the sign.{p_end}
{phang}{bf:New themes are forced into old topics.} Shares always add up to 1, even when none of the topics fits.{p_end}

{title:Technical details}

{pstd}
For a structural model the prior is the average of the training documents, as in {cmd:fitNewDocuments()} of the R package
{it:stm}; covariates of the new documents are not used. For a biterm model ({cmd:tx lda, method(biterm)}) the topics come
from the document's pairs of words, as for the documents the model learnt from; a biterm model saved before this was so
has to be fitted again.

{title:Stored results}

{pstd}{cmd:r(N)}, {cmd:r(known)} (share of word occurrences the model knows, 0 to 1), {cmd:r(perplexity)}{p_end}


{title:Examples}

{pstd}Click the commands in turn to run them.{p_end}

{p 8 12 2}{stata "tx webuse inaugural, clear":. tx webuse inaugural, clear}{p_end}
{p 8 12 2}{stata "tx dtm, name(m) stopwords(english) numbers(drop) stem replace":. tx dtm, name(m) stopwords(english) numbers(drop) stem replace}{p_end}
{p 8 12 2}{stata "tx stm if year < 1990, dtm(m) k(5) name(s) replace":. tx stm if year < 1990, dtm(m) k(5) name(s) replace}{p_end}
{p 8 12 2}{stata "tx newdocs if year >= 1990, model(s) dtm(m) generate(new) replace":. tx newdocs if year >= 1990, model(s) dtm(m) generate(new) replace}{p_end}


{title:Also see}

{pstd}
{helpb tx_lda:tx lda}, {helpb tx_stm:tx stm}, {helpb tx_effect:tx effect}, {helpb tx_searchk:tx searchk}, {helpb tx_permtest:tx permtest}, {helpb tx_rtm:tx rtm}, {helpb tx_nubbi:tx nubbi}, {helpb tx_hlda:tx hlda}, {helpb tx_lsa:tx lsa}, {helpb tx_ca:tx ca}, {helpb tx_topics:tx topics}; {helpb txtopical:all commands by topic}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
