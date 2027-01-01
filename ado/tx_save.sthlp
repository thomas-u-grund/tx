{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##objects:[TX-2.9] Stored objects and utilities}

{title:Title}

{p 4 8 2}{cmd:tx save} {hline 2} Save stored objects to a file

{title:Syntax}

{p 8 16 2}{cmd:tx save} {it:filename} [{cmd:,} {opt obj:ects(names)} {opt data} {opt replace}]

{title:Description}

{pstd}
Writes tokens, matrices, vectors, classifiers and fitted topic models to one {cmd:.txdta} file (not a Stata dataset: load it with {helpb tx use}). It holds data derived from the texts; treat it as you treat them.
With {opt data} the file also holds the dataset in memory, texts and {helpb tx set} included, so that one file is
enough to carry on elsewhere. {opt data} alone, with no stored objects, is allowed.


Each object's record of how it was made ({helpb tx_describe:tx describe}) goes into the file with it, and the file
records the command, version, platform and date of saving, which {helpb tx_use:tx use} shows. A file written by this
version cannot be loaded by an earlier one.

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
