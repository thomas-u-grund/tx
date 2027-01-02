{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##describe:[TX-4.2] Describe}

{pstd}{* txweb}On the web: {browse "https://txcommands.org/reference/coherence.html":this command}.{p_end}

{title:Title}

{p 4 8 2}{cmd:tx coherence} {hline 2} How well each sentence follows from the one before

{title:Syntax}

{p 8 16 2}{cmd:tx coherence} [{it:textvar}] {ifin}{cmd:,} {opt vec:tors(frame)} {opt gen:erate(newvar)} [{opt replace}]{p_end}

{title:Names in the syntax}{* txnames}

{phang}{cmd:vectors(frame)} is the frame of word vectors made by {cmd:tx vectors, frame()}.{p_end}

{title:Description}

{pstd}
{cmd:tx coherence} answers the question: does each sentence stay close in subject to the one before? It gives each
document one number. Higher means that neighbouring sentences use words of similar meaning.

{pstd}
To know which words are similar in meaning it needs {it:word vectors}: a list of numbers for every word, such that words
used in similar company get similar numbers. {helpb tx_vectors:tx vectors} makes them from your texts, or you can import
a published set.

{title:When to use it}

{pstd}
Use it to compare how tightly texts of a similar kind hang together, for example essays on one task or answers to one
question. It does not judge whether an argument is sound. For the similarity of whole documents use
{helpb tx_sim:tx sim}.

{title:Options}

{pstd}
{it:textvar} is the text to use; without it, the text declared with {helpb tx_set:tx set}. The data must be tx set.
{it:if} and {it:in} restrict the documents.

{phang}{opt vec:tors(frame)} is a frame of word vectors: a string variable {it:word} and numeric {it:v1}, {it:v2}, ...,
as {helpb tx_vectors:tx vectors} makes them. Words are looked up in lower case, so vectors of stems do not fit.{p_end}
{phang}{opt gen:erate(newvar)} is the new variable.{p_end}
{phang}{opt replace} overwrites it.{p_end}

{title:How to read the output}

{pstd}
Stata reports the number of documents with two or more sentences that have known words. The variable is the mean cosine
between neighbouring sentences: 1 would mean the same direction, 0 unrelated. Documents with fewer than two such
sentences are missing. Compare the numbers with each other, not with a fixed standard: they depend on the vectors.

{title:A worked example}

{pstd}
The commands under {it:Examples} below tokenise the 60 inaugural addresses without stop words, learn word vectors from
them (3,980 words) and compute the coherence of each address. The mean is 0.19. The last five lie between 0.17 and 0.20.
The highest value in the data is 0.38, for Nixon in 1973. Before reading much into such a difference, read the speech:
repeating the same words from sentence to sentence also raises the score.

{title:What commonly goes wrong}

{phang}{bf:Vectors from too little text.} 60 speeches are a small basis for word vectors. With little text, use a
published set.{p_end}
{phang}{bf:Numbers compared across vector sets.} Another set of vectors gives other values.{p_end}
{phang}{bf:Missing words.} Words without a vector are ignored, and a sentence with none is skipped.{p_end}
{phang}{bf:Repetition.} A text that repeats itself scores high without being well argued.{p_end}

{title:Technical details}

{pstd}
A sentence's vector is the sum of the vectors of its words; the result is the mean cosine between neighbouring
sentences, as {cmd:coherence()} of the R package {it:LSAfun} computes it.

{title:Stored results}

{p 4 4 2}{cmd:r(N)}, the number of documents with a value


{title:Examples}

{pstd}Click the commands in turn to run them.{p_end}

{p 8 12 2}{stata "tx webuse inaugural, clear":. tx webuse inaugural, clear}{p_end}
{p 8 12 2}{stata "tx token, name(w) stopwords(english) replace":. tx token, name(w) stopwords(english) replace}{p_end}
{p 8 12 2}{stata "tx vectors, tokens(w) frame(v) replace":. tx vectors, tokens(w) frame(v) replace}{p_end}
{p 8 12 2}{stata "tx coherence, vectors(v) generate(coh) replace":. tx coherence, vectors(v) generate(coh) replace}{p_end}
{p 8 12 2}{stata "list president year coh in -5/l":. list president year coh in -5/l}{p_end}


{title:Also see}

{pstd}
{helpb tx_view:tx view}, {helpb tx_freq:tx freq}, {helpb tx_kwic:tx kwic}, {helpb tx_find:tx find}, {helpb tx_keyness:tx keyness}, {helpb tx_collocations:tx collocations}, {helpb tx_stats:tx stats}, {helpb tx_summarize:tx summarize}; {helpb txtopical:all commands by topic}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
