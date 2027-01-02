{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##predict:[TX-4.5] Scale, classify and predict}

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
Applies a model of {helpb tx train} to the documents of {it:object}. Make the matrix with the same tokenising options as
the one learnt from. Words the model has not seen are left out; the share it knows is reported. {opt replace} overwrites variables that exist.
{opt probability(stub)}
adds one variable per class, {it:stub}1, {it:stub}2, ..., holding the probability (for {cmd:svm}, the decision value).

{title:Stored results}

{p 4 4 2}{cmd:r(N)} and {cmd:r(known)}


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
