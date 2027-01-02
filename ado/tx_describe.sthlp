{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##objects:[TX-4.9] Stored objects and utilities}

{title:Title}

{p 4 8 2}{cmd:tx describe} {hline 2} Describe a stored object

{title:Syntax}

{p 8 16 2}{cmd:tx describe} {it:name}

{title:Description}

{pstd}
Shows what kind of object {it:name} is (tokens, word matrix, document vectors, topic model or classifier), its size,
and the record of how it was made. The record is written when the object is made, travels with it through
{helpb tx_save:tx save} and {helpb tx_use:tx use}, and holds:

{p 8 10 2}- the command as typed, and the options in force, defaults included;{p_end}
{p 8 10 2}- the objects it was made from, with their commands;{p_end}
{p 8 10 2}- a signature of the documents used (their number and a hash of identifiers and texts). It does not depend
on how the data are sorted: the same documents give the same signature, a changed text another one;{p_end}
{p 8 10 2}- the number of observations; how many documents were left out ({it:if}, {it:in}, or documents without a
word), how many for a missing value of a variable the model needs, how many empty texts were kept, and how many texts
were cut short by a model;{p_end}
{p 8 10 2}- the model file and its sha256 checksum, stop word lists, stemmer, lemmas and other files used (name and checksum);{p_end}
{p 8 10 2}- the seed, the date, the versions of tx and Stata, and the platform.{p_end}

{pstd}
Commands and file names are recorded as typed, so a path you typed is in the record. An object made by an earlier
version of tx has no record and is used as before.

{title:Stored results}

{p 4 4 2}{cmd:r(kind)}, {cmd:r(options)}, {cmd:r(N_docs)}; by kind {cmd:r(N_tokens)} {cmd:r(N_types)}, {cmd:r(N_terms)}
{cmd:r(N_nonzero)}, {cmd:r(N_dim)}, {cmd:r(k)}, {cmd:r(N_classes)} {cmd:r(method)}. From the record:
{cmd:r(cmdline)}, {cmd:r(effective)}, {cmd:r(source1)}, ..., {cmd:r(signature)}, {cmd:r(N_data)}, {cmd:r(N_excluded)},
{cmd:r(N_missing)}, {cmd:r(N_empty)}, {cmd:r(N_truncated)}, {cmd:r(model)}, {cmd:r(model_checksum)},
{cmd:r(resources)}, {cmd:r(seed)}, {cmd:r(date)}, {cmd:r(tx_version)}, {cmd:r(stata_version)}, {cmd:r(platform)},
{cmd:r(os)}. If one name stands for objects of several kinds, all are shown and {cmd:r()} holds the first.


{title:Examples}

{pstd}Click the commands in turn to run them.{p_end}

{p 8 12 2}{stata "tx webuse inaugural, clear":. tx webuse inaugural, clear}{p_end}
{p 8 12 2}{stata "tx dtm, name(m) stopwords(english) numbers(drop) stem replace":. tx dtm, name(m) stopwords(english) numbers(drop) stem replace}{p_end}
{p 8 12 2}{stata "tx describe m":. tx describe m}{p_end}


{title:Also see}

{pstd}
{helpb tx_dir:tx dir}, {helpb tx_drop:tx drop}, {helpb tx_save:tx save}, {helpb tx_use:tx use}, {helpb tx_version:tx version}, {helpb tx_install:tx install}, {helpb tx_menu:tx menu}; {helpb txtopical:all commands by topic}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
