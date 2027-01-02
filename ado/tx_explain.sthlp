{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##predict:[TX-4.5] Scale, classify and predict}

{pstd}{* txweb}On the web: {browse "https://txcommands.org/reference/explain.html":this command}. Worked examples with results: {browse "https://txcommands.org/tutorial-local-models.html":Tutorial 17, Local AI models, step by step}; {browse "https://txcommands.org/models.html":Tutorial 16, Local AI models}.{p_end}

{title:Title}

{p 4 8 2}{cmd:tx explain} {hline 2} Which words drove an AI model's classification

{title:Syntax}

{p 8 16 2}{cmd:tx explain} [{it:textvar}] {ifin}{cmd:,} {opt mod:el(name|file)} [{opt meth:od(method)} {opt cl:ass(name)} {opt cat:egories(list)} {opt temp:late(text)} {opt mult:iple} {opt samp:les(#)} {opt seed(#)} {opt top(#)} {opt frame(name)} {opt maxl:ength(#)} {opt cpu} {opt replace}]

{title:Names in the syntax}{* txnames}

{phang}{cmd:frame(name)} is a name you choose for a new Stata frame, a second dataset in memory, that receives the results; look at it with {cmd:frame} {it:name}{cmd:: list}. Your data stay as they are. {opt replace} overwrites a frame of that name.{p_end}

{title:Description}

{pstd}
{cmd:tx explain} answers the question: which words made the AI model classify a text as it did? Every word of a document
gets a weight: how much it raised (positive) or lowered (negative) the probability that the classifier gave to a class.
The model is not opened up. Words are taken out of the text, the changed text is classified again, and the change in the
probability is recorded. Punctuation stays; a word taken out is deleted, not replaced.

{title:When to use it}

{pstd}
Use it after {helpb tx_classify:tx classify} or {helpb tx_finetune:tx finetune}, to look at single documents: a
surprising code, an error, or a few examples to show. It is a way to find out whether a model relies on words it should
not, such as names. It is not a summary of a corpus; for words that set groups apart see
{helpb tx_keyness:tx keyness}.

{title:Options}

{phang}{opt mod:el(name|file)} the classifier, as in {helpb tx_classify:tx classify}. Required.{p_end}

{phang}{opt meth:od(method)} {cmd:occlusion} (default), {cmd:lime} or {cmd:shapley}; see below.{p_end}

{phang}{opt cl:ass(name)} the class to explain, by name or number. The default is the most probable class of each
document.{p_end}

{phang}{opt cat:egories(list)} your own categories, for a zero-shot model, as in {helpb tx_classify:tx classify}.{p_end}

{phang}{opt temp:late(text)}, {opt mult:iple} as in {helpb tx_classify:tx classify}; only with {opt categories()}.{p_end}

{phang}{opt samp:les(#)} for {cmd:lime} the number of changed texts per document, default 1000, at least 10; for
{cmd:shapley} the number of random orders of the words, default 25. Not for {cmd:occlusion}. Raise it if results change
much from seed to seed.{p_end}

{phang}{opt seed(#)} for {cmd:lime} and {cmd:shapley}; default 1.{p_end}

{phang}{opt top(#)} words listed on screen for each document; default 10.{p_end}

{phang}{opt frame(name)} save every word of every document with its weight.{p_end}

{phang}{opt maxl:ength(#)} read at most # model tokens of each document.{p_end}

{phang}{opt cpu} do not use the graphics processor.{p_end}

{phang}{opt replace} overwrite the frame.{p_end}

{title:The three methods}

{pstd}
{cmd:method(occlusion)} leaves out one word at a time: the weight is the probability with all words minus the
probability without that word. It reads each document once per word, and is the quickest. When two words each would do
(or are needed together), leaving out one says little (or gives all the credit to both), and the weights need not add up
to anything.

{pstd}
{cmd:method(lime)} follows LIME for text (Ribeiro, Singh and Guestrin 2016). Many copies of the document are made with a
random number of words removed; copies nearer the original count more; and a linear model (ridge regression, penalty 1)
of the probability on which words are present is fitted. The weights are its coefficients. {cmd:r2} in the frame says how
well the linear model fits near the document: when it is low, do not read much into the weights. The kernel width is 25
and all words enter the model; other LIME software may select words first and give other numbers.

{pstd}
{cmd:method(shapley)} estimates Shapley values: the words are added one at a time to an empty text, in random orders
(taken in pairs, an order and its reverse), and each word is credited with the average change it brings. The weights of a
document add up to the probability with all words minus the probability with none ({cmd:baseline} in the frame). It reads
the model about {opt samples()} times the number of words. This is sampling, not the exact value and not the SHAP
library's approximations.

{title:How to read the output}

{pstd}
The screen names the model and method and counts the documents, words and texts the model read. For the first 5
documents it lists the words with the largest weights, positive or negative, up to {opt top()}: {it:obs} (or your
identifier, if the data are {helpb tx_set:tx set}), {it:word}, {it:weight}, {it:class} and {it:p}, the probability of
the class with every word.

{pstd}
The frame of {opt frame()} has one observation per word: the document ({cmd:obs}, its observation number, and your
identifier if declared), {cmd:position}, {cmd:word}, {cmd:weight}, {cmd:class}, {cmd:p} and, by method, {cmd:r2} or
{cmd:baseline}.

{title:What the weights cannot say}

{pstd}
They describe this model on this text, not why a person would file the text so, and not what the model would do with
other texts. A text with words removed is often not good English, and the model was not trained on such texts. Weights
are for words, not for phrases.

{title:A worked example}

{pstd}
The lines under {it:Examples} need models of your own. The first explains every message in the data with a classifier
saved in {cmd:complaints.gguf} (as {helpb tx_finetune:tx finetune} makes one) and keeps the weights in the frame
{it:words}. With many documents, add {it:in} or {it:if}. The second explains the first three messages with a zero-shot
model called {it:zeroshot}, for the category {it:a refund}, with Shapley values.

{title:What commonly goes wrong}

{phang}{bf:Too many documents.} Each document costs hundreds or thousands of readings. Explain a few documents chosen
with {it:if} or {it:in}, not a whole corpus.{p_end}
{phang}{bf:Seed to seed.} {cmd:lime} and {cmd:shapley} change with the seed; if a word you rely on does too, raise
{opt samples()}.{p_end}
{phang}{bf:Reading weights as causes.} They show what the model reacts to, not why an author wrote so.{p_end}
{phang}{bf:Cut documents.} Only the words the model read are explained; a warning says so.{p_end}

{title:Stored results}

{p 4 4 2}{cmd:r(N)} (documents), {cmd:r(N_words)}, {cmd:r(N_truncated)}, {cmd:r(N_evaluations)} (texts the model read)
and {cmd:r(method)}.


{title:Examples}

{pstd}Click a command to run it. Those that are not underlined need a file, model or package of your own.{p_end}

{p 8 12 2}{cmd:. tx explain message, model(complaints.gguf) frame(words)}{p_end}
{p 8 12 2}{cmd:. tx explain message in 1/3, model(zeroshot) categories("a refund" "a delivery") method(shapley) class("a refund")}{p_end}


{title:Also see}

{pstd}
{helpb tx_scale:tx scale}, {helpb tx_train:tx train}, {helpb tx_predict:tx predict}, {helpb tx_setup:tx setup}, {helpb tx_embed:tx embed}, {helpb tx_classify:tx classify}, {helpb tx_finetune:tx finetune}; {helpb txtopical:all commands by topic}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
