{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##objects:[TX-4.9] Stored objects and utilities}

{title:Title}

{p 4 8 2}{cmd:tx use} {hline 2} Load objects saved by tx save

{title:Syntax}

{p 8 16 2}{cmd:tx use} {it:filename} [{cmd:,} {opt replace} {opt clear}]

{title:Description}

{pstd}
Objects are matched to the data by identifier and text, so load the same documents before using them, unless the file was saved with {opt data}: then {cmd:tx use} loads the
dataset too, and needs {opt clear} if the data in memory have changed. {opt replace} overwrites stored objects of the same name.


Files written by earlier versions load as before; their objects have no record of how they were made.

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
