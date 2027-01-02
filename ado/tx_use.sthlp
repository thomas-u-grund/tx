{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##objects:[TX-4.9] Stored objects and utilities}

{pstd}{* txweb}On the web: {browse "https://txcommands.org/reference/use.html":this command}. Worked examples with results: {browse "https://txcommands.org/tutorial-your-texts.html":Tutorial 2, Bring in your own texts}.{p_end}

{title:Title}

{p 4 8 2}{cmd:tx use} {hline 2} Load objects saved by tx save

{title:Syntax}

{p 8 16 2}{cmd:tx use} {it:filename} [{cmd:,} {opt replace} {opt clear}]

{title:Description}

{pstd}
{cmd:tx use} loads the objects saved by {helpb tx_save:tx save} into the current session. Objects are matched to the
data by identifier and text, so load the same documents before using them, unless the file was saved with {opt data}:
then {cmd:tx use} loads the dataset too. Files written by earlier versions load as before; their objects have no record
of how they were made.

{title:Options}

{phang}{it:filename} the file to read; {cmd:.txdta} is added if you give no extension.{p_end}

{phang}{opt replace} overwrite stored objects of the same name. Without it the command stops and loads nothing.{p_end}

{phang}{opt clear} needed when the file holds data and the data in memory have changed since they were last saved.{p_end}

{title:How to read the output}

{pstd}
The command shows the size of the dataset if it loaded one, the names of the objects, and when and with which version the
file was saved.

{title:A worked example}

{pstd}
The commands under {it:Examples} save a word matrix with the data, drop all objects, and load the file again. The 60
inaugural addresses and the matrix {cmd:m} are back. {opt clear} is there because the data in memory may have changed.

{title:What commonly goes wrong}

{phang}{bf:Object already exists.} Add {opt replace}, or remove the old one with {helpb tx_drop:tx drop}.{p_end}
{phang}{bf:Different documents.} A file saved without {opt data} fits only the documents it was made from.{p_end}
{phang}{bf:Not a Stata file.} {cmd:use} cannot read a {cmd:.txdta} file, and {cmd:tx use} cannot read a {cmd:.dta}
file.{p_end}

{title:Stored results}

{p 4 4 2}{cmd:r(objects)}; for a file that records its own making also {cmd:r(saved_cmdline)}, {cmd:r(saved_version)},
{cmd:r(saved_platform)}, {cmd:r(saved_date)} and, if saved with {opt data}, {cmd:r(signature)} of the documents


{title:Examples}

{pstd}Click the commands in turn to run them.{p_end}

{p 8 12 2}{stata "tx webuse inaugural, clear":. tx webuse inaugural, clear}{p_end}
{p 8 12 2}{stata "tx dtm, name(m) stopwords(english) numbers(drop) stem replace":. tx dtm, name(m) stopwords(english) numbers(drop) stem replace}{p_end}
{p 8 12 2}{stata "tx save mywork, data replace":. tx save mywork, data replace}{p_end}
{p 8 12 2}{stata "tx drop _all":. tx drop _all}{p_end}
{p 8 12 2}{stata "tx use mywork, clear":. tx use mywork, clear}{p_end}


{title:Also see}

{pstd}
{helpb tx_dir:tx dir}, {helpb tx_describe:tx describe}, {helpb tx_drop:tx drop}, {helpb tx_save:tx save}, {helpb tx_version:tx version}, {helpb tx_install:tx install}, {helpb tx_menu:tx menu}; {helpb txtopical:all commands by topic}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
