{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##objects:[TX-4.9] Stored objects and utilities}

{pstd}{* txweb}On the web: {browse "https://txcommands.org/reference/dir.html":this command}. Worked examples with results: {browse "https://txcommands.org/tutorial-words.html":Tutorial 3, From text to words}.{p_end}

{title:Title}

{p 4 8 2}{cmd:tx dir} {hline 2} List stored objects

{title:Syntax}

{p 8 16 2}{cmd:tx dir}

{title:Description}

{pstd}
{cmd:tx dir} answers the question: what have I made so far? The commands of {cmd:tx} keep their results, such as tokens
and word matrices, as {it:objects} with names, apart from your dataset. {cmd:tx dir} lists them. Objects last for the
Stata session unless saved with {helpb tx_save:tx save}. {cmd:clear} does not remove them.

{title:How to read the output}

{p2colset 5 22 24 2}{...}
{p2col:{it:name}}the name you gave{p_end}
{p2col:{it:kind}}{cmd:tokens}, {cmd:dtm} (word matrix), {cmd:emb} (document vectors), {cmd:stm} (topic model) or
{cmd:clf} (classifier){p_end}
{p2col:{it:documents}}number of documents, a dot if the object does not record it{p_end}
{p2col:{it:types/terms/dim/topics}}its size: different words for tokens, terms for a matrix or a classifier, dimensions
for document vectors, topics for a topic model{p_end}
{p2colreset}{...}

{pstd}
With nothing stored the command says {cmd:no objects}. For how an object was made, see
{helpb tx_describe:tx describe}.

{title:A worked example}

{pstd}
The commands under {it:Examples} build a word matrix {cmd:m} from the inaugural addresses. {cmd:tx dir} then shows one
line: {cmd:m}, a {cmd:dtm} with 60 documents and 5,464 terms.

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
