{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##topicmodels:[TX-2.4] Topic models}

{title:Title}

{p 4 8 2}{cmd:tx newdocs} {hline 2} Topics of documents a model did not learn from

{title:Syntax}

{p 8 16 2}{cmd:tx newdocs} {ifin}{cmd:,} {opt mod:el(name)} {opt dtm(matrix)} [{opt gen:erate(stub)} {opt replace}]{p_end}

{title:Names in the syntax}{* txnames}

{phang}{cmd:dtm(matrix)} is the name you gave a word matrix with {cmd:tx dtm, name()}.{p_end}

{phang}{cmd:model()} is the name you gave the fitted model with {cmd:tx stm, name()} or {cmd:tx lda, name()}.{p_end}

{title:Description}

{pstd}
Takes a model kept with {cmd:name()} by {helpb tx stm} or {helpb tx lda} and gives topic proportions to the documents of a word matrix, using the words the model knows. The topics do not change. For a structural model the prior is the average of the training documents, as in {cmd:fitNewDocuments()} of the R package {it:stm}; covariates of the new documents are not used. For a biterm model ({cmd:tx lda, method(biterm)}) the topics come from the
document's pairs of words, as for the documents the model learnt from; a biterm model saved before this was so has to be
fitted again.

{pstd}
{cmd:perplexity} says how surprising the words are given the proportions: lower is better. It is computed on the words the proportions were inferred from, so compare it between models, not with a held-out figure.

{title:Stored results}

{p 4 4 2}{cmd:r(N)}, {cmd:r(known)} (share of words the model knows), {cmd:r(perplexity)}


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
