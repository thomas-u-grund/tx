{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##topicmodels:[TX-4.4] Topic models}

{pstd}{* txweb}On the web: {browse "https://txcommands.org/reference/lsa.html":this command}. Worked examples with results: {browse "https://txcommands.org/tutorial-similar-texts.html":Tutorial 11, Similar and copied texts}; {browse "https://txcommands.org/tutorial-scaling.html":Tutorial 12, Placing documents on a line}.{p_end}

{title:Title}

{p 4 8 2}{cmd:tx lsa} {hline 2} Latent semantic analysis

{title:Syntax}

{p 8 16 2}{cmd:tx lsa} {ifin}{cmd:,} {opt dtm(matrix)} [{opt dim(#)} {opt gen:erate(stub)} {opt frame(name)} {opt weight:ing(logentropy|tfidf|count)} {opt replace}]{p_end}

{title:Names in the syntax}{* txnames}

{phang}{cmd:dtm(matrix)} is the name you gave a word matrix with {cmd:tx dtm, name()}.{p_end}

{phang}{cmd:frame(name)} is a name you choose for a new Stata frame, a second dataset in memory, that receives the results; look at it with {cmd:frame} {it:name}{cmd:: list}. Your data stay as they are. {opt replace} overwrites a frame of that name.{p_end}

{title:Description}

{pstd}
{cmd:tx lsa} answers the question: which documents, and which words, are used alike? It is {it:latent semantic analysis}: a
truncated singular value decomposition of the word matrix, which replaces thousands of word counts by a few numbers per
document, the {it:dimensions}. Documents with similar coordinates use words in a similar way, even if they do not share the
exact words. Words get coordinates in the same space.

{title:When to use it}

{pstd}
Use it to make a compact set of variables for clustering, prediction or measuring similarity. Its dimensions are not topics:
they can be negative and are hard to name. For themes you can read, use {helpb tx_lda:tx lda} or {helpb tx_stm:tx stm}. To
place documents and words on axes for a picture, {helpb tx_ca:tx ca} is often clearer. To compare texts by meaning, see
{helpb tx_embed:tx embed} and {helpb tx_similar:tx similar}.

{title:Options}

{phang}{opt dtm(matrix)} the word matrix. Required.{p_end}
{phang}{opt dim(#)} number of dimensions, 1 to 500. Default 50. With a small collection fewer may be possible.{p_end}
{phang}{opt gen:erate(stub)} coordinates of the documents go to {it:stub}1, {it:stub}2, ... Default {cmd:dim}.{p_end}
{phang}{opt frame(name)} a new frame with the coordinates of the words.{p_end}
{phang}{opt weight:ing(logentropy|tfidf|count)} how counts are weighted before the decomposition. Default
{cmd:logentropy}. {cmd:count} leaves them as they are.{p_end}
{phang}{opt replace} replaces variables and frame.{p_end}

{title:How to read the output}

{pstd}
On screen: the numbers of documents, words and dimensions. The variables {cmd:dim1}, {cmd:dim2}, ... are the coordinates of the
documents; documents without words are missing. The frame has {it:word}, {it:count} (how often it occurs) and {it:dim1},
{it:dim2}, ... {cmd:r(sv)} holds the singular values, largest first: they show how much each dimension carries.

{pstd}
The first dimension usually reflects length and common words more than any theme. Look at it before you use it.

{title:A worked example}

{pstd}
The commands under {it:Examples} below take ten dimensions from the inaugural addresses. The first singular value is 32.4, the
next 16.6, then 15.1. All speeches have positive values on the first dimension, and the longest, Harrison's of 1841, has the
largest (12.2): it mostly measures how much a speech says.

{pstd}
The second dimension separates old from modern speeches. Values are negative for most early addresses and rise to 4.5 for
2025. The words with the highest values are {it:america}, {it:thank}, {it:today} and {it:challeng}; with the lowest,
{it:roman}, {it:aristocraci} and {it:legislatur}. To see this, list the variables with the year, or sort the frame on
{it:dim2}.

{title:What commonly goes wrong}

{phang}{bf:Dimensions are read as topics.} They are directions of variation, not themes.{p_end}
{phang}{bf:The first dimension is length.} Check its correlation with the number of words.{p_end}
{phang}{bf:The sign is read as meaningful.} The sign is chosen so that the largest word loading is positive; only the
contrast between the ends has meaning.{p_end}
{phang}{bf:Too many or too few dimensions.} There is no test. Try a few values and see whether your result holds.{p_end}

{title:Technical details}

{pstd}
The word matrix, rows documents, is decomposed into its {opt dim()} largest singular values and vectors. Coordinates are
singular vectors times singular values, for documents and for words. {cmd:weighting(tfidf)} is the count of a word in a
document times the natural logarithm of {it:N}/{it:df}, {it:N} the number of documents analysed and {it:df} the number of them
with the word. {cmd:logentropy} is log(count+1) times one minus the word's normalised entropy across documents (Dumais 1991).

{title:Stored results}

{pstd}{cmd:r(N)}, {cmd:r(N_terms)}, {cmd:r(k)} (dimensions found); matrix {cmd:r(sv)} (singular values){p_end}


{title:Examples}

{pstd}Click the commands in turn to run them.{p_end}

{p 8 12 2}{stata "tx webuse inaugural, clear":. tx webuse inaugural, clear}{p_end}
{p 8 12 2}{stata "tx dtm, name(m) stopwords(english) numbers(drop) stem replace":. tx dtm, name(m) stopwords(english) numbers(drop) stem replace}{p_end}
{p 8 12 2}{stata "tx lsa, dtm(m) dim(10) frame(words) replace":. tx lsa, dtm(m) dim(10) frame(words) replace}{p_end}


{title:Also see}

{pstd}
{helpb tx_lda:tx lda}, {helpb tx_stm:tx stm}, {helpb tx_effect:tx effect}, {helpb tx_searchk:tx searchk}, {helpb tx_newdocs:tx newdocs}, {helpb tx_permtest:tx permtest}, {helpb tx_rtm:tx rtm}, {helpb tx_nubbi:tx nubbi}, {helpb tx_hlda:tx hlda}, {helpb tx_ca:tx ca}, {helpb tx_topics:tx topics}; {helpb txtopical:all commands by topic}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
