{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##predict:[TX-4.5] Scale, classify and predict}

{title:Title}

{p 4 8 2}{cmd:tx classify} {hline 2} Classify documents with a fine-tuned model

{title:Syntax}

{p 8 16 2}{cmd:tx classify} [{it:textvar}] {ifin}{cmd:,} {opt mod:el(name|file)} {opt gen:erate(prefix)} [{opt cat:egories(list)} {opt temp:late(text)} {opt mult:iple} {opt maxl:ength(#)} {opt trunc:ation(mode)} {opt cpu} {opt replace}]

{p2colset 5 30 32 2}{...}
{p2col:{opt gen:erate(prefix)}}one probability for each class, and {it:prefix}{cmd:class}{p_end}
{p2col:{opt mod:el(name|file)}}a model installed with {helpb tx setup}, or a GGUF file{p_end}
{p2col:{opt cat:egories(list)}}your own categories, each in quotes; see below{p_end}
{p2col:{opt temp:late(text)}}the sentence each category is put into, at {cmd:{c -(}{c )-}}; default {it:This text is about {c -(}{c )-}.}{p_end}
{p2col:{opt mult:iple}}a text can belong to several categories: each probability stands on its own{p_end}
{p2col:{opt maxl:ength(#)}}read at most # model tokens of each document; the default is what the model can read{p_end}
{p2col:{opt trunc:ation(mode)}}what to do when documents are longer than that: {cmd:warn} (default), {cmd:error} or {cmd:allow}; see below{p_end}
{p2col:{opt cpu}}do not use the graphics processor{p_end}
{p2colreset}{...}

{title:Description}

{pstd}
Applies a classifier that runs on this computer. The new variables are named after the classes of the model.

{pstd}
A model trained on one kind of text can do badly on another. Code a random sample by hand ({helpb tx gold}), check agreement ({helpb tx validate}), and use {helpb tx dsl} or {helpb tx ppi} in regressions.

{title:Categories of your own}

{pstd}
With {opt categories()} no training is needed (zero-shot classification, Yin, Hay and Roth 2019). The model must be a
natural language inference model: one that says whether a sentence follows from a text. For every document and
category it judges the sentence {it:This text is about the category.}, so write categories as words that fit into it,
such as {cmd:categories("the economy" "war and peace")}. Without {opt multiple} the probabilities of a document add
up to 1, even when no category fits. The variables are named after the categories, with blanks as {it:_}.

{pstd}
tx was checked with MoritzLaurer/roberta-base-zeroshot-v2.0-c from Hugging Face (MIT licence, English), converted to
GGUF; its probabilities agree with the Python library transformers to within 0.001. Zero-shot labels are guesses:
check them against hand codes before you use them.

{title:Long documents}

{pstd}
A model reads a limited number of tokens (pieces of words), often 256 or 512, a few hundred words. Of a longer
document only the beginning is used. With {cmd:truncation(warn)}, the default, a warning says how many documents were
cut. With {cmd:truncation(error)} the command stops with error 498 and makes no variables; the documents are still all read by the
model before it stops. With {cmd:truncation(allow)} nothing is said. {cmd:r(N_truncated)} counts the documents cut,
also those cut because of {opt maxlength()}. To use whole documents, split them into shorter ones first, for example
with {helpb tx reshape}.

{pstd}
{helpb tx_embed:tx embed} can read a long document in pieces and average them; {cmd:tx classify} on purpose cannot. A
classifier was trained to judge one passage, and what the probabilities of several passages mean together depends on
the question: whether a topic is raised anywhere (the highest), how much of the speech is about it (the average), or
what it opens with. That choice changes results, so make it yourself: split with {helpb tx reshape}
({cmd:unit(chunk)}), classify the pieces, and {helpb collapse} the probabilities as your question requires.

{title:Stored results}

{p 4 4 2}{cmd:r(N)}, {cmd:r(N_tokens)}, {cmd:r(N_truncated)}, {cmd:r(labels)} and {cmd:r(variables)}


{title:Examples}

{pstd}Click a command to run it. Those that are not underlined need a file, model or package of your own.{p_end}

{p 8 12 2}{cmd:. tx classify, model(sst2) generate(s_)}{p_end}
{p 8 12 2}{cmd:. tx classify, model(zeroshot) generate(z_) categories("the economy" "war and peace")}{p_end}


{title:Also see}

{pstd}
{helpb tx_scale:tx scale}, {helpb tx_train:tx train}, {helpb tx_predict:tx predict}, {helpb tx_setup:tx setup}, {helpb tx_embed:tx embed}, {helpb tx_explain:tx explain}, {helpb tx_finetune:tx finetune}; {helpb txtopical:all commands by topic}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
