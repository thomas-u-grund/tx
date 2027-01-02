{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##objects:[TX-4.9] Stored objects and utilities}

{title:Title}

{p 4 8 2}{cmd:tx drop} {hline 2} Remove stored objects

{title:Syntax}

{p 8 16 2}{cmd:tx drop} {it:name} [{it:name ...}] | {cmd:_all}

{title:Description}

{pstd}
Removes the stored objects of these names (tokens, matrices, vectors, models, classifiers) and their records.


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
