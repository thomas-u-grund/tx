{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##predict:[TX-4.5] Scale, classify and predict}

{pstd}{* txweb}On the web: {browse "https://txcommands.org/reference/predict.html":this command}. Worked examples with results: {browse "https://txcommands.org/tutorial-classify.html":Tutorial 15, Code by hand, train a classifier}.{p_end}

{title:Title}

{p 4 8 2}{cmd:tx predict} {hline 2} Predict the class of documents

{title:Syntax}

{p 8 16 2}{cmd:tx predict} {it:newvar} {ifin}{cmd:,} {opt mod:el(model)} {opt dtm(matrix)} [{opt pr:obability(stub)} {opt replace}]

{p 8 16 2}{cmd:tx predict} {ifin}{cmd:,} {opt gen:erate(newvar)} {opt mod:el(model)} {opt dtm(matrix)} [{opt pr:obability(stub)} {opt replace}]

{title:Names in the syntax}{* txnames}

{phang}{cmd:dtm(matrix)} is the name you gave a word matrix with {cmd:tx dtm, name()}.{p_end}

{phang}{cmd:model()} is the name you gave the fitted model with {cmd:tx train, name()}.{p_end}

{title:Description}

{pstd}
{cmd:tx predict} answers the question: which category does the model give to each document? It applies a model made by
{helpb tx_train:tx train} to the documents of a word matrix and saves the categories in a new variable. Name the
variable after {cmd:tx predict} or in {opt generate()}, not both.

{title:When to use it}

{pstd}
Use it after {helpb tx_train:tx train}, to code the documents that nobody has read, or to code a new collection of the
same kind of text. To see how good the codes are, compare them with hand codes the model did not learn from
({helpb tx_validate:tx validate}). For AI models that need no word matrix see {helpb tx_classify:tx classify} and
{helpb tx_llm:tx llm}.

{title:Options}

{phang}{opt gen:erate(newvar)} the new variable, if you did not name it after {cmd:tx predict}.{p_end}

{phang}{opt mod:el(model)} the name you gave with {cmd:tx train, name()}. Required.{p_end}

{phang}{opt dtm(matrix)} the word matrix of the documents to classify. Required. Make it with the same options
(stemming, stop words, n-grams) as the one the model learnt from; if they differ, a note says so.{p_end}

{phang}{opt pr:obability(stub)} also save one variable for each category, {it:stub}1, {it:stub}2, and so on, in the order
of the categories. For most methods it holds a probability; for {cmd:svm} the decision value and for a model made with
{opt seedwords()} a score. The variable labels say which category is which.{p_end}

{phang}{opt replace} overwrite variables that exist.{p_end}

{title:How to read the output}

{pstd}
The screen shows how many documents were classified and what share of their words the model knows. Words it has not seen
are left out. A low share means that the new texts differ from those learnt from, and the codes are then less to be
trusted. The new variable has the values of the variable that was learnt, with its value labels if it had any. Its
label names the model. A document with no known word still gets a category (with a model made with {opt seedwords()}, a
document without words is left missing).

{title:A worked example}

{pstd}
The commands under {it:Examples} train a naive Bayes model on the first 500 of 2,000 invented messages and apply it to
all of them. The model knows 100% of the words. The table shows 1,214 messages that are not complaints and 786 that are,
and every one is right. This counts the 500 messages learnt from; the other 1,500 are the honest test, and there too all
are right (917 and 583). Invented messages are this easy. Do not expect it of real text.

{title:What commonly goes wrong}

{phang}{bf:Testing on the documents learnt from.} Compare predictions with codes the model has not seen,
{cmd:if} those documents were not learnt from, or use {cmd:tx train, cv()}.{p_end}
{phang}{bf:Another preparation of the text.} A matrix made with or without stemming or stop words gives the model words
it does not know. Watch the note and the share of words known.{p_end}
{phang}{bf:Reading probabilities as certainty.} Naive Bayes in particular often gives probabilities very close to 0 or 1
that are not that sure.{p_end}
{phang}{bf:Using predictions as data.} In regressions correct for the machine's errors with {helpb tx_ppi:tx ppi} or
{helpb tx_dsl:tx dsl}, and predict the hand-coded documents by cross-validation ({helpb tx_train:tx train},
{opt cvpredict()}).{p_end}

{title:Stored results}

{p 4 4 2}{cmd:r(N)} documents classified and {cmd:r(known)}, the share of their words the model knows (0 to 1).


{title:Examples}

{pstd}Click the commands in turn to run them.{p_end}

{p 8 12 2}{stata "tx webuse messages, clear":. tx webuse messages, clear}{p_end}
{p 8 12 2}{stata "tx dtm, name(m) stopwords(english) stem replace":. tx dtm, name(m) stopwords(english) stem replace}{p_end}
{p 8 12 2}{stata "generate hand = truth if _n <= 500":. generate hand = truth if _n <= 500}{p_end}
{p 8 12 2}{stata "tx train hand, dtm(m) name(c) replace":. tx train hand, dtm(m) name(c) replace}{p_end}
{p 8 12 2}{stata "tx predict auto, model(c) dtm(m)":. tx predict auto, model(c) dtm(m)}{p_end}
{p 8 12 2}{stata "tabulate auto truth":. tabulate auto truth}{p_end}


{title:Also see}

{pstd}
{helpb tx_scale:tx scale}, {helpb tx_train:tx train}, {helpb tx_setup:tx setup}, {helpb tx_embed:tx embed}, {helpb tx_classify:tx classify}, {helpb tx_explain:tx explain}, {helpb tx_finetune:tx finetune}; {helpb txtopical:all commands by topic}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
