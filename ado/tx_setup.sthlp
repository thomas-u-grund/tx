{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##predict:[TX-4.5] Scale, classify and predict}

{pstd}{* txweb}On the web: {browse "https://txcommands.org/reference/setup.html":this command}. Worked examples with results: {browse "https://txcommands.org/models.html":Tutorial 16, Local AI models}; {browse "https://txcommands.org/tutorial-local-models.html":Tutorial 17, Local AI models, step by step}.{p_end}

{title:Title}

{p 4 8 2}{cmd:tx setup} {hline 2} Download and install models

{title:Syntax}

{p 8 16 2}{cmd:tx setup}

{p 8 16 2}{cmd:tx setup} {it:name}{cmd:,} {opt download} [{opt replace}]

{p 8 16 2}{cmd:tx setup} {it:name}{cmd:,} {opt from(filename)} [{opt replace}]

{p 8 16 2}{cmd:tx setup} {it:name}{cmd:,} {opt remove}

{title:Description}

{pstd}
Some commands of {cmd:tx} use an AI model that runs on your own computer: {helpb tx_embed:tx embed},
{helpb tx_classify:tx classify}, {helpb tx_explain:tx explain} and {helpb tx_finetune:tx finetune}. A model is a file.
{cmd:tx setup} lists, downloads, installs and removes these files.

{pstd}
{cmd:tx setup} alone lists the models that can be downloaded, with their task, size, licence and languages, and those
installed in the {cmd:txmodels} folder of your PERSONAL directory. It uses no network.

{pstd}
With {opt download}, {it:name} is a name from the list. {cmd:tx} states the model, where it comes from, its size and its
licence, downloads it from huggingface.co, checks its sha256 checksum and that it loads, and installs it. A file that
fails a check is deleted. An interrupted download is kept: run the same command to continue it, or add {opt replace} to
start again. Only this option uses the network, and none of your texts are sent. It needs {cmd:curl}, which comes with
macOS.

{pstd}
With {opt from()}, {cmd:tx} copies a model file of your own, after checking that it loads. Models of the BERT family are
supported (BERT, DistilBERT, RoBERTa and their sentence-embedding variants), in GGUF format.

{pstd}
{cmd:tx setup} is part of the package {cmd:txnn}, which {helpb tx_install:tx install} brings. On a Mac it needs Apple
silicon.

{title:When to use it}

{pstd}
Use it once for each model, before the command that needs it. Counting words, dictionaries, topic models and
{helpb tx_train:tx train} need no model.

{title:Options}

{phang}{opt download} fetch the model {it:name} from the list.{p_end}

{phang}{opt from(filename)} install a model file in GGUF format under the name {it:name}.{p_end}

{phang}{opt remove} delete the installed model {it:name}.{p_end}

{phang}{opt replace} overwrite an installed model of that name, or start an interrupted download again.{p_end}

{title:How to read the output}

{pstd}
The list shows each model's name, its task ({it:embedding} for {cmd:tx embed} and {cmd:tx topics}, {it:zeroshot} for
{cmd:tx classify} with {cmd:categories()}, {it:classify} for {cmd:tx classify}), size, licence and languages, with a line
on what it is for. A star marks those installed. Below are the folder of the models and the installed models, including
those you installed from your own files.

{title:The list}

{pstd}
The list is in the file {cmd:tx_models.csv}, with the repository, file, revision and checksum of each model. The files
are conversions that others have published on Hugging Face; {cmd:tx} does not make or host them. The list holds models
whose weights have licences that allow commercial use. The data a model was trained on can have other terms:
{cmd:tx setup} prints what is known, and you should check before you use a model. The downloads of the listed models had
not been tried when the list was made.

{title:A worked example}

{pstd}
{cmd:tx setup} shows seven models, from {it:bge_small} (37 MB, embedding, English) to {it:bge_m3} (635 MB, embedding,
many languages), with {it:nli_en} (167 MB) for categories of your own. The second line under {it:Examples} downloads the
small embedding model {it:granite_en} (63 MB). The third installs a file {cmd:minilm.gguf} that you have yourself, under
the name {it:minilm}.

{title:What commonly goes wrong}

{phang}{bf:The download stops.} Run the same command again; it continues where it stopped.{p_end}
{phang}{bf:The checksum differs.} The file is not the listed one and is deleted. Nothing is installed.{p_end}
{phang}{bf:A name is taken.} Use {opt replace} to overwrite an installed model.{p_end}
{phang}{bf:A file will not load.} With {opt from()} only BERT-type models in GGUF format work.{p_end}
{phang}{bf:The wrong kind of model.} An embedding model has no categories and cannot be used by
{cmd:tx classify}.{p_end}

{title:Stored results}

{p 4 4 2}Without a name: {cmd:r(models)} (installed), {cmd:r(available)} and {cmd:r(folder)}. With {opt download}:
{cmd:r(model)}, {cmd:r(n_embd)}, {cmd:r(n_cls)} and {cmd:r(labels)}. With {opt from()}: the last three.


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
