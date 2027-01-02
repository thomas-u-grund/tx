{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##predict:[TX-4.5] Scale, classify and predict}

{pstd}{* txweb}On the web: {browse "https://txcommands.org/reference/classify.html":this command}. Worked examples with results: {browse "https://txcommands.org/models.html":Tutorial 16, Local AI models}; {browse "https://txcommands.org/tutorial-local-models.html":Tutorial 17, Local AI models, step by step}.{p_end}

{title:Title}

{p 4 8 2}{cmd:tx classify} {hline 2} Classify documents with a fine-tuned model

{title:Syntax}

{p 8 16 2}{cmd:tx classify} [{it:textvar}] {ifin}{cmd:,} {opt mod:el(name|file)} {opt gen:erate(prefix)} [{opt cat:egories(list)} {opt temp:late(text)} {opt mult:iple} {opt maxl:ength(#)} {opt trunc:ation(mode)} {opt cpu} {opt replace}]

{title:Description}

{pstd}
{cmd:tx classify} answers the question: which category does an AI model give to each text? The model runs on your
computer, and your texts are not sent anywhere. For each category you get the probability, and {it:prefix}{cmd:class}
holds the most probable one. The text is {it:textvar}, or the text variable declared with {helpb tx_set:tx set}.

{pstd}
There are two kinds of use. A {it:classifier} already has its categories, fixed when it was trained, for example a model
of your own from {helpb tx_finetune:tx finetune}. A {it:zero-shot} model lets you name the categories yourself with
{opt categories()}.

{title:When to use it}

{pstd}
Use it when a trained model exists for your categories, or to try categories of your own without coding first. With
coded documents of your own, compare {helpb tx_train:tx train} (words only, quick) and {helpb tx_finetune:tx finetune}.
For coding rules that need more than a few words, see {helpb tx_llm:tx llm}. A model trained on one kind of text can do
badly on another. Code a random sample by hand ({helpb tx_gold:tx gold}), check agreement
({helpb tx_validate:tx validate}), and use {helpb tx_dsl:tx dsl} or {helpb tx_ppi:tx ppi} in regressions.

{title:Options}

{phang}{opt mod:el(name|file)} a model installed with {helpb tx_setup:tx setup}, or a GGUF file. Required.{p_end}

{phang}{opt gen:erate(prefix)} the start of the names of the new variables. Required.{p_end}

{phang}{opt cat:egories(list)} your own categories, each in quotes; see below. Only for zero-shot models.{p_end}

{phang}{opt temp:late(text)} the sentence each category is put into, at {cmd:{c -(}{c )-}}; the default is {it:This text is about} {c -(}{c )-}{it:.} Only with {opt categories()}.{p_end}

{phang}{opt mult:iple} a text can belong to several categories: each probability stands on its own and they need not add
up to 1. Only with {opt categories()}.{p_end}

{phang}{opt maxl:ength(#)} read at most # model tokens (pieces of words) of each document. The default is what the model
can read.{p_end}

{phang}{opt trunc:ation(mode)} what to do with longer documents: {cmd:warn} (default), {cmd:error} or {cmd:allow}; see
{it:Long documents}.{p_end}

{phang}{opt cpu} do not use the graphics processor.{p_end}

{phang}{opt replace} overwrite the variables.{p_end}

{title:Categories of your own}

{pstd}
With {opt categories()} no training is needed (zero-shot classification, Yin, Hay and Roth 2019). The model must be a
natural language inference model: one that says whether a sentence follows from a text, such as {it:nli_en} in the list
of {helpb tx_setup:tx setup}. For every document and category it judges the sentence {it:This text is about the category.}, so write categories as words that fit into it, such as {cmd:categories("the economy" "war and peace")}.
Without {opt multiple} the probabilities of a document add up to 1, even when no category fits. Give at least two
categories, or one with {opt multiple}. The variables are named after the categories, with blanks as {it:_} and long
names shortened to 20 characters.

{pstd}
tx was checked with MoritzLaurer/roberta-base-zeroshot-v2.0-c from Hugging Face (MIT licence, English), converted to
GGUF; its probabilities agree with the Python library transformers to within 0.001. Zero-shot labels are guesses: check
them against hand codes before you use them.

{title:Long documents}

{pstd}
A model reads a limited number of tokens, often 256 or 512, a few hundred words. Of a longer document only the beginning
is used. With {cmd:truncation(warn)}, the default, a warning says how many documents were cut. With
{cmd:truncation(error)} the command stops with error 498 and makes no variables; the documents are still all read by the
model before it stops. With {cmd:truncation(allow)} nothing is said. {cmd:r(N_truncated)} counts the documents cut, also
those cut because of {opt maxlength()}. To use whole documents, split them into shorter ones first, for example with
{helpb tx_reshape:tx reshape}.

{pstd}
{helpb tx_embed:tx embed} can read a long document in pieces and average them; {cmd:tx classify} on purpose cannot. A
classifier was trained to judge one passage, and what the probabilities of several passages mean together depends on the
question: whether a topic is raised anywhere (the highest), how much of the speech is about it (the average), or what it
opens with. That choice changes results, so make it yourself: split with {helpb tx_reshape:tx reshape}
({cmd:unit(chunk)}), classify the pieces, and {helpb collapse} the probabilities as your question requires.

{title:How to read the output}

{pstd}
The screen shows the number of documents, a warning about long ones, and a table of {it:prefix}{cmd:class}, the most
probable category. Each other new variable is the probability of one category, named {it:prefix} plus the category; its
label says which model made it. Look at the probabilities, not only at the class: 0.51 and 0.99 give the same class.

{title:A worked example}

{pstd}
The lines under {it:Examples} need models of your own. The first applies a classifier called {it:sst2} and makes
variables starting with {it:s_}. The second names two categories, {it:the economy} and {it:war and peace}, for a
zero-shot model called {it:zeroshot}; it makes {it:z_the_economy}, {it:z_war_and_peace} and {it:z_class}. If you
downloaded {it:nli_en} with {helpb tx_setup:tx setup}, write {cmd:model(nli_en)}.

{title:What commonly goes wrong}

{phang}{bf:No category fits.} Without {opt multiple} the probabilities add up to 1 all the same. Add a category for
other texts or use {opt multiple}.{p_end}
{phang}{bf:Wording matters.} Another wording of a category or another {opt template()} can change the results. Fix the
wording before you look at the results you care about, and report it.{p_end}
{phang}{bf:Wrong model for the task.} A model with categories of its own takes no {opt categories()}; a zero-shot model
requires them.{p_end}
{phang}{bf:Long documents.} Only the beginning is read.{p_end}
{phang}{bf:Trusting without checking.} Compare with hand codes on your own texts.{p_end}

{title:Stored results}

{p 4 4 2}{cmd:r(N)}, {cmd:r(N_tokens)} (model tokens read), {cmd:r(N_truncated)}, {cmd:r(labels)} and {cmd:r(variables)}.


{title:Examples}

{pstd}Click a command to run it. Those that are not underlined need a file, model or package of your own.{p_end}

{p 8 12 2}{cmd:. tx classify, model(sst2) generate(s_)}{p_end}
{p 8 12 2}{cmd:. tx classify, model(zeroshot) generate(z_) categories("the economy" "war and peace")}{p_end}


{title:Also see}

{pstd}
{helpb tx_scale:tx scale}, {helpb tx_train:tx train}, {helpb tx_predict:tx predict}, {helpb tx_setup:tx setup}, {helpb tx_embed:tx embed}, {helpb tx_explain:tx explain}, {helpb tx_finetune:tx finetune}; {helpb txtopical:all commands by topic}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
