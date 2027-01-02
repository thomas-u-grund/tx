{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##objects:[TX-4.9] Stored objects and utilities}

{pstd}{* txweb}On the web: {browse "https://txcommands.org/reference/drop.html":this command}. Worked examples with results: {browse "https://txcommands.org/tutorial-words.html":Tutorial 3, From text to words}.{p_end}

{title:Title}

{p 4 8 2}{cmd:tx drop} {hline 2} Remove stored objects

{title:Syntax}

{p 8 16 2}{cmd:tx drop} {it:name} [{it:name ...}] | {cmd:_all}

{title:Description}

{pstd}
{cmd:tx drop} removes stored objects (tokens, word matrices, document vectors, topic models, classifiers) and their
records. Use it to free space or to start again. Your dataset and your frames are not touched. To keep an object for
later, save it first with {helpb tx_save:tx save}.

{title:Options}

{phang}{it:name} one or more names of objects. If a name stands for objects of several kinds, all of them are removed.
All names are checked before anything is erased: if one is not found, nothing is removed.{p_end}

{phang}{cmd:_all} removes every stored object.{p_end}

{title:A worked example}

{pstd}
The commands under {it:Examples} build a word matrix {cmd:m} and drop it. {helpb tx_dir:tx dir} then no longer lists it.
Nothing is printed, and there is no way to undo it; build the object again with the command that made it.


{title:Examples}

{pstd}Click the commands in turn to run them.{p_end}

{p 8 12 2}{stata "tx webuse inaugural, clear":. tx webuse inaugural, clear}{p_end}
{p 8 12 2}{stata "tx dtm, name(m) stopwords(english) numbers(drop) stem replace":. tx dtm, name(m) stopwords(english) numbers(drop) stem replace}{p_end}
{p 8 12 2}{stata "tx drop m":. tx drop m}{p_end}


{title:Also see}

{pstd}
{helpb tx_dir:tx dir}, {helpb tx_describe:tx describe}, {helpb tx_save:tx save}, {helpb tx_use:tx use}, {helpb tx_version:tx version}, {helpb tx_install:tx install}, {helpb tx_menu:tx menu}; {helpb txtopical:all commands by topic}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
