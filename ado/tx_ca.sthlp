{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##topicmodels:[TX-4.4] Topic models}

{pstd}{* txweb}On the web: {browse "https://txcommands.org/reference/ca.html":this command}. Worked examples with results: {browse "https://txcommands.org/tutorial-scaling.html":Tutorial 12, Placing documents on a line}; {browse "https://txcommands.org/tutorial-similar-texts.html":Tutorial 11, Similar and copied texts}.{p_end}

{title:Title}

{p 4 8 2}{cmd:tx ca} {hline 2} Correspondence analysis of a word matrix

{title:Syntax}

{p 8 16 2}{cmd:tx ca} {ifin}{cmd:,} {opt dtm(matrix)} [{opt dim(#)} {opt gen:erate(stub)} {opt frame(name)} {opt princ:ipal} {opt replace}]{p_end}

{title:Names in the syntax}{* txnames}

{phang}{cmd:dtm(matrix)} is the name you gave a word matrix with {cmd:tx dtm, name()}.{p_end}

{phang}{cmd:frame(name)} is a name you choose for a new Stata frame, a second dataset in memory, that receives the results; look at it with {cmd:frame} {it:name}{cmd:: list}. Your data stay as they are. {opt replace} overwrites a frame of that name.{p_end}

{title:Description}

{pstd}
{cmd:tx ca} answers the question: which documents and words depart from the average in the same way? It is
{it:correspondence analysis} of the word matrix. It places documents and words in {opt dim()} dimensions that show how each
document's share of each word differs from what one would expect from the totals. Documents close to each other use words
alike; a word far in the direction of a document is used unusually often there.

{title:When to use it}

{pstd}
Use it to look at a collection without a theory: which texts go together, and which words go with them. Dimensions are found
from the data and may stand for time, genre or topic rather than what you had in mind. To place texts on a scale you define,
see {helpb tx_scale:tx scale}. For topics, see {helpb tx_lda:tx lda}.

{title:Options}

{phang}{opt dtm(matrix)} the word matrix. Required.{p_end}
{phang}{opt dim(#)} number of dimensions, 1 to 500. Default 2.{p_end}
{phang}{opt gen:erate(stub)} coordinates of the documents go to {it:stub}1, {it:stub}2, ... Default {cmd:dim}.{p_end}
{phang}{opt frame(name)} a new frame with the coordinates of the words.{p_end}
{phang}{opt princ:ipal} scales the coordinates by the singular values (principal coordinates). By default they are standard
coordinates.{p_end}
{phang}{opt replace} replaces variables and frame.{p_end}

{title:How to read the output}

{pstd}
On screen: for each dimension the {it:singular value} and the {it:share of inertia}. {it:Inertia} is the total departure of
the matrix from independence; the share says how much of it a dimension accounts for. With text these shares are often
small, because there are so many words, so a small share is not in itself a sign of failure.

{pstd}
The variables hold the coordinates of the documents, and the frame has {it:word}, {it:count}, {it:dim1}, {it:dim2}, ... for
the words. {cmd:tx plot ca} draws documents and words on the first two dimensions (see {helpb tx_plot:tx plot}); it needs
{opt dim()} of at least 2.

{title:A worked example}

{pstd}
The commands under {it:Examples} below place the inaugural addresses and their words in two dimensions. The first accounts for
5.2% of the inertia, the second for 2.8%. The first dimension runs roughly through time: nineteenth-century presidents are
negative (for example -1.14 for Jackson in 1829), recent ones positive (1.94 for Biden). Among the frequent words,
{it:america}, {it:american} and {it:new} lie far to the positive side, {it:constitut}, {it:public} and {it:state} to the
negative side.

{pstd}
The last command draws the picture, labelling the speeches with the president's name and showing the 30 most frequent words.
Words that occur once can lie far from everything; do not read much into them.

{title:What commonly goes wrong}

{phang}{bf:Rare words dominate the edges.} Use {opt mincount()} in {helpb tx dtm}.{p_end}
{phang}{bf:The sign is read as meaningful.} The direction of each axis is arbitrary.{p_end}
{phang}{bf:Distances between words and documents are read as measured.} With the default coordinates, read directions, not
exact distances between a word and a document.{p_end}
{phang}{bf:One document decides a dimension.} Check which documents lie far out.{p_end}

{title:Technical details}

{pstd}
A singular value decomposition of the counts, each divided by the square root of its row and column totals; the first,
trivial dimension is removed. Standard coordinates are as {cmd:textmodel_ca()} of the R package {it:quanteda} reports; with
{opt principal} they are multiplied by the singular values. Documents without words are left out. At least 3 documents and 3
words are needed.

{title:Stored results}

{pstd}{cmd:r(N)}, {cmd:r(N_terms)}, {cmd:r(k)}, {cmd:r(inertia)} (total inertia); matrix {cmd:r(sv)}{p_end}


{title:Examples}

{pstd}Click the commands in turn to run them.{p_end}

{p 8 12 2}{stata "tx webuse inaugural, clear":. tx webuse inaugural, clear}{p_end}
{p 8 12 2}{stata "tx dtm, name(m) stopwords(english) numbers(drop) stem replace":. tx dtm, name(m) stopwords(english) numbers(drop) stem replace}{p_end}
{p 8 12 2}{stata "tx ca, dtm(m) frame(words) replace":. tx ca, dtm(m) frame(words) replace}{p_end}
{p 8 12 2}{stata "tx plot ca, frame(words) label(president)":. tx plot ca, frame(words) label(president)}{p_end}


{title:Also see}

{pstd}
{helpb tx_lda:tx lda}, {helpb tx_stm:tx stm}, {helpb tx_effect:tx effect}, {helpb tx_searchk:tx searchk}, {helpb tx_newdocs:tx newdocs}, {helpb tx_permtest:tx permtest}, {helpb tx_rtm:tx rtm}, {helpb tx_nubbi:tx nubbi}, {helpb tx_hlda:tx hlda}, {helpb tx_lsa:tx lsa}, {helpb tx_topics:tx topics}; {helpb txtopical:all commands by topic}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
