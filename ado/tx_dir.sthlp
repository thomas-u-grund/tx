{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##objects:[TX-4.9] Stored objects and utilities}

{title:Title}

{p 4 8 2}{cmd:tx dir} {hline 2} List stored objects

{title:Syntax}

{p 8 16 2}{cmd:tx dir}

{title:Description}

{pstd}
Objects last for the Stata session unless saved with {helpb tx save}. {cmd:clear} does not remove them.


{title:Stored results}

{p 4 4 2}{cmd:r(tokens)}, {cmd:r(dtm)}, {cmd:r(emb)}, {cmd:r(stm)}, {cmd:r(clf)}: the names of each kind


{title:Examples}

{pstd}Click the commands in turn to run them.{p_end}

{p 8 12 2}{stata "tx webuse inaugural, clear":. tx webuse inaugural, clear}{p_end}
{p 8 12 2}{stata "tx dtm, name(m) stopwords(english) numbers(drop) stem replace":. tx dtm, name(m) stopwords(english) numbers(drop) stem replace}{p_end}
{p 8 12 2}{stata "tx dir":. tx dir}{p_end}


{title:Also see}

{pstd}
{helpb tx_describe:tx describe}, {helpb tx_drop:tx drop}, {helpb tx_save:tx save}, {helpb tx_use:tx use}, {helpb tx_version:tx version}, {helpb tx_install:tx install}, {helpb tx_menu:tx menu}; {helpb txtopical:all commands by topic}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
