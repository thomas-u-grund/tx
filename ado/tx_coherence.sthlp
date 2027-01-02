{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##describe:[TX-4.2] Describe}

{title:Title}

{p 4 8 2}{cmd:tx coherence} {hline 2} How well each sentence follows from the one before

{title:Syntax}

{p 8 16 2}{cmd:tx coherence} [{it:textvar}] {ifin}{cmd:,} {opt vec:tors(frame)} {opt gen:erate(newvar)} [{opt replace}]{p_end}

{title:Names in the syntax}{* txnames}

{phang}{cmd:vectors(frame)} is the frame of word vectors made by {cmd:tx vectors, frame()}.{p_end}

{title:Description}

{pstd}
A sentence's vector is the sum of the vectors of its words; the result is the mean cosine between neighbouring sentences, as {cmd:coherence()} of the R package {it:LSAfun} computes it. {opt vectors()} names a frame of word vectors: a string variable {it:word} and numeric {it:v1}, {it:v2}, ..., as {helpb tx vectors} makes them or imported from a published set. Documents with fewer than two sentences with known words are missing.

{title:Stored results}

{p 4 4 2}{cmd:r(N)}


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
