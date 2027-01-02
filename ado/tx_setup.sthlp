{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##predict:[TX-4.5] Scale, classify and predict}

{title:Title}

{p 4 8 2}{cmd:tx setup} {hline 2} Download and install models

{title:Syntax}

{p 8 16 2}{cmd:tx setup}

{p 8 16 2}{cmd:tx setup} {it:name}{cmd:,} {opt download} [{opt replace}]

{p 8 16 2}{cmd:tx setup} {it:name}{cmd:,} {opt from(filename)} [{opt replace}]

{p 8 16 2}{cmd:tx setup} {it:name}{cmd:,} {opt remove}

{p2colset 5 30 32 2}{...}
{p2col:{opt download}}fetch a model of the list from Hugging Face{p_end}
{p2col:{opt from(filename)}}a model file in GGUF format{p_end}
{p2col:{opt remove}}delete an installed model{p_end}
{p2colreset}{...}

{title:Description}

{pstd}
{cmd:tx setup} alone lists the models that can be downloaded and those installed in the {cmd:txmodels} folder of your PERSONAL
directory.

{pstd}
With {opt download}, {it:name} is a name from the list. {cmd:tx} states the model, where it comes from, its size and its licence,
downloads it from huggingface.co, checks its sha256 checksum and that it loads, and installs it. A file that fails a check is
deleted. An interrupted download is kept: run the same command to continue it, or add {opt replace} to start again. Only this
option uses the network, and none of your texts are sent. It needs {cmd:curl}, which comes with macOS.

{pstd}
With {opt from()}, {cmd:tx} copies a model file of your own, after checking that it loads. Models of the BERT family are
supported (BERT, DistilBERT, RoBERTa and their sentence-embedding variants), in GGUF format.

{title:The list}

{pstd}
The list is in the file {cmd:tx_models.csv}, with the repository, file, revision and checksum of each model. The files are
conversions that others have published on Hugging Face; {cmd:tx} does not make or host them. The list holds models whose
weights have licences that allow commercial use. The data a model was trained on can have other terms: {cmd:tx setup} prints what
is known, and you should check before you use a model. The downloads of the listed models had not been tried when the list was
made.

{title:Stored results}

{p 4 4 2}Without a name: {cmd:r(models)} (installed), {cmd:r(available)} and {cmd:r(folder)}. With {opt download}: {cmd:r(model)}, {cmd:r(n_embd)}, {cmd:r(n_cls)} and
{cmd:r(labels)}. With {opt from()}: the last three.


{title:Examples}

{pstd}Click a command to run it. Those that are not underlined need a file, model or package of your own.{p_end}

{p 8 12 2}{cmd:. tx setup}{p_end}
{p 8 12 2}{cmd:. tx setup granite_en, download}{p_end}
{p 8 12 2}{cmd:. tx setup minilm, from(minilm.gguf)}{p_end}


{title:Also see}

{pstd}
{helpb tx_scale:tx scale}, {helpb tx_train:tx train}, {helpb tx_predict:tx predict}, {helpb tx_embed:tx embed}, {helpb tx_classify:tx classify}, {helpb tx_explain:tx explain}, {helpb tx_finetune:tx finetune}; {helpb txtopical:all commands by topic}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
