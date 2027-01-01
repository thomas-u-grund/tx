{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##predict:[TX-2.5] Scale, classify and predict}

{title:Title}

{p 4 8 2}{cmd:tx explain} {hline 2} Which words drove a language model's classification

{title:Syntax}

{p 8 16 2}{cmd:tx explain} [{it:textvar}] {ifin}{cmd:,} {opt mod:el(name|file)} [{opt meth:od(method)} {opt cl:ass(name)} {opt cat:egories(list)} {opt temp:late(text)} {opt mult:iple} {opt samp:les(#)} {opt seed(#)} {opt top(#)} {opt frame(name)} {opt maxl:ength(#)} {opt cpu} {opt replace}]

{p2colset 5 30 32 2}{...}
{p2col:{opt mod:el(name|file)}}the classifier, as in {helpb tx classify}{p_end}
{p2col:{opt meth:od(method)}}{cmd:occlusion} (default), {cmd:lime} or {cmd:shapley}; see below{p_end}
{p2col:{opt cl:ass(name)}}the class to explain, by name or number; default: the most probable one of each document{p_end}
{p2col:{opt cat:egories(list)}}your own categories (zero-shot), as in {helpb tx classify}, with {opt temp:late()} and {opt mult:iple}{p_end}
{p2col:{opt samp:les(#)}}{cmd:lime}: changed texts per document, default 1000; {cmd:shapley}: orders of the words, default 25{p_end}
{p2col:{opt seed(#)}}for {cmd:lime} and {cmd:shapley}; default 1{p_end}
{p2col:{opt top(#)}}words listed per document; default 10{p_end}
{p2col:{opt frame(name)}}every word of every document, with its weight{p_end}
{p2col:{opt maxl:ength(#)}}read at most # model tokens of each document{p_end}
{p2col:{opt cpu}}do not use the graphics processor{p_end}
{p2colreset}{...}

{title:Names in the syntax}{* txnames}

{phang}{cmd:frame(name)} is a name you choose for a new Stata frame, a second dataset in memory, that receives the results; look at it with {cmd:frame} {it:name}{cmd:: list}. Your data stay as they are. {opt replace} overwrites a frame of that name.{p_end}

{title:Description}

{pstd}
Gives each word of a document a weight: how much it raised (positive) or lowered (negative) the probability that a
classifier gave to a class. The model is not opened up. Words are taken out of the text, the changed text is
classified again, and the change in the probability is recorded. Punctuation stays; a word taken out is deleted, not
replaced.

{title:The three methods}

{pstd}
{cmd:method(occlusion)} leaves out one word at a time: the weight is the probability with all words minus the
probability without that word. It reads each document once per word, and is the quickest. When two words each would do
(or are needed together), leaving out one says little (or gives all the credit to both), and the weights need not add
up to anything.

{pstd}
{cmd:method(lime)} follows LIME for text (Ribeiro, Singh and Guestrin 2016). Many copies of the document are made
with a random number of words removed; copies nearer the original count more; and a linear model (ridge regression,
penalty 1) of the probability on which words are present is fitted. The weights are its coefficients. {cmd:r2} in the
frame says how well the linear model fits near the document: when it is low, do not read much into the weights. The
kernel width is 25 and all words enter the model; other LIME software may select words first and give other numbers.

{pstd}
{cmd:method(shapley)} estimates Shapley values: the words are added one at a time to an empty text, in random orders
(taken in pairs, an order and its reverse), and each word is credited with the average change it brings. The weights
of a document add up to the probability with all words minus the probability with none ({cmd:baseline} in the frame).
It reads the model about {opt samples()} times the number of words. This is sampling, not the exact value and not the
SHAP library's approximations.

{title:What the weights cannot say}

{pstd}
They describe this model on this text, not why a person would file the text so, and not what the model would do with
other texts. A text with words removed is often not good English, and the model was not trained on such texts.
Weights are for words, not for phrases. {cmd:lime} and {cmd:shapley} change from seed to seed; if a word you rely on
does too, raise {opt samples()}. Each document costs hundreds or thousands of readings: explain a few documents
chosen with {it:if} or {it:in}, not a whole corpus.

{title:The frame}

{pstd}
One observation per word: the document ({cmd:obs}, its observation number, and your identifier if the data are
{helpb tx set}), {cmd:position}, {cmd:word}, {cmd:weight}, {cmd:class}, {cmd:p} (the probability with every word) and,
by method, {cmd:r2} or {cmd:baseline}.

{title:Stored results}

{p 4 4 2}{cmd:r(N)} (documents), {cmd:r(N_words)}, {cmd:r(N_truncated)}, {cmd:r(N_evaluations)} (texts the model read) and {cmd:r(method)}


{title:Examples}

{pstd}Click a command to run it. Those that are not underlined need a file, model or package of your own.{p_end}

{p 8 12 2}{cmd:. tx explain message, model(complaints.gguf) frame(words)}{p_end}
{p 8 12 2}{cmd:. tx explain message in 1/3, model(zeroshot) categories("a refund" "a delivery") method(shapley) class("a refund")}{p_end}


{title:Also see}

{pstd}
{helpb tx_scale:tx scale}, {helpb tx_train:tx train}, {helpb tx_predict:tx predict}, {helpb tx_setup:tx setup}, {helpb tx_embed:tx embed}, {helpb tx_classify:tx classify}, {helpb tx_finetune:tx finetune}; {helpb txtopical:all commands by topic}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
