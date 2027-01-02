{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##objects:[TX-4.9] Stored objects and utilities}

{pstd}{* txweb}On the web: {browse "https://txcommands.org/reference/save.html":this command}. Worked examples with results: {browse "https://txcommands.org/tutorial-your-texts.html":Tutorial 2, Bring in your own texts}.{p_end}

{title:Title}

{p 4 8 2}{cmd:tx save} {hline 2} Save stored objects to a file

{title:Syntax}

{p 8 16 2}{cmd:tx save} {it:filename} [{cmd:,} {opt obj:ects(names)} {opt data} {opt replace}]

{title:Description}

{pstd}
{cmd:tx save} writes tokens, matrices, vectors, classifiers and fitted topic models to one file, so that you can use them
in a later session: objects otherwise last only until you close Stata. The file has the extension {cmd:.txdta}. It is not
a Stata dataset: load it with {helpb tx_use:tx use}. It holds data derived from the texts; treat it as you treat them.

{pstd}
Each object's record of how it was made ({helpb tx_describe:tx describe}) goes into the file with it, and the file
records the command, version, platform and date of saving, which {helpb tx_use:tx use} shows. A file written by this
version cannot be loaded by an earlier one.

{title:When to use it}

{pstd}
Use it after steps that take long, such as fitting a topic model, or to hand a project to a colleague. For a dataset
alone, Stata's {cmd:save} is enough. To write tokens or a matrix for other programs, use {helpb tx_export:tx export}.

{title:Options}

{phang}{it:filename} where to write; {cmd:.txdta} is added if you give no extension.{p_end}

{phang}{opt obj:ects(names)} save only these objects; default: all.{p_end}

{phang}{opt data} also save the dataset in memory, texts and {helpb tx_set:tx set} included, so that one file is enough
to carry on elsewhere. {opt data} alone, with no stored objects, is allowed.{p_end}

{phang}{opt replace} overwrite an existing file.{p_end}

{title:How to read the output}

{pstd}
The command says how many objects it saved, where, and whether the data are in the file.

{title:A worked example}

{pstd}
The commands under {it:Examples} build a word matrix and save it with the data to {cmd:mywork.txdta} in the working
folder. The file then holds the 60 inaugural addresses themselves as well as the matrix {cmd:m}.

{title:What commonly goes wrong}

{phang}{bf:Saving without data.} Objects are matched to documents. Without {opt data} you must load the same documents
before you use them again.{p_end}
{phang}{bf:Sharing texts by accident.} With {opt data} the file contains all texts.{p_end}
{phang}{bf:File already exists.} Add {opt replace}.{p_end}

{title:Stored results}

{p 4 4 2}{cmd:r(filename)}, {cmd:r(objects)}


{title:Examples}

{pstd}Click the commands in turn to run them.{p_end}

{p 8 12 2}{stata "tx webuse inaugural, clear":. tx webuse inaugural, clear}{p_end}
{p 8 12 2}{stata "tx dtm, name(m) stopwords(english) numbers(drop) stem replace":. tx dtm, name(m) stopwords(english) numbers(drop) stem replace}{p_end}
{p 8 12 2}{stata "tx save mywork, data replace":. tx save mywork, data replace}{p_end}


{title:Also see}

{pstd}
{helpb tx_dir:tx dir}, {helpb tx_describe:tx describe}, {helpb tx_drop:tx drop}, {helpb tx_use:tx use}, {helpb tx_version:tx version}, {helpb tx_install:tx install}, {helpb tx_menu:tx menu}; {helpb txtopical:all commands by topic}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
