{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##vectors:[TX-4.7] Word vectors and networks}

{title:Title}

{p 4 8 2}{cmd:tx similar} {hline 2} Words with similar vectors

{title:Syntax}

{p 8 16 2}{cmd:tx similar} {it:word} [{cmd:+} {it:word} | {cmd:-} {it:word} ...]{cmd:,} {opt vec:tors(frame)} [{opt top(#)} {opt dot} {opt minc:ount(#)}]

{p 8 16 2}{cmd:tx similar} {it:word}{cmd:,} {opt dtm(matrix)} [{opt top(#)}]

{title:Names in the syntax}{* txnames}

{phang}{cmd:dtm(matrix)} is the name you gave a word matrix with {cmd:tx dtm, name()}.{p_end}

{phang}{cmd:vectors(frame)} is the frame of word vectors made by {cmd:tx vectors, frame()}.{p_end}

{title:Description}

{pstd}
Lists the words closest to a word by the cosine of their vectors, from a frame made by {helpb tx vectors}. A word not found as typed is looked up in lower case.
With {cmd:+} and {cmd:-}, the unit vectors of the words are added and subtracted, and those words are left out of
the list. A single word stays in its own list, so {cmd:top(10)} shows it and nine others. {opt dot} ranks by the plain dot product instead, which favours frequent words.
Words that occur rarely, such as misspellings from scanned texts, can head the list; {opt mincount(#)} lists only words
with at least # occurrences, as counted in the variable {cmd:count} of the frame.

{pstd}
With {opt dtm(matrix)} in place of {opt vectors()}, the terms of a word matrix are ranked by the correlation of their
counts with those of the word across documents: which words appear in the same documents.

{title:Stored results}

{p 4 4 2}{cmd:r(words)}, {cmd:r(similarity)}


{title:Examples}

{pstd}Click the commands in turn to run them.{p_end}

{p 8 12 2}{stata "tx webuse inaugural, clear":. tx webuse inaugural, clear}{p_end}
{p 8 12 2}{stata "tx token, name(w) stopwords(english) replace":. tx token, name(w) stopwords(english) replace}{p_end}
{p 8 12 2}{stata "tx vectors, tokens(w) frame(v) replace":. tx vectors, tokens(w) frame(v) replace}{p_end}
{p 8 12 2}{stata "tx similar government, vectors(v) top(8)":. tx similar government, vectors(v) top(8)}{p_end}
{p 8 12 2}{stata "tx similar peace - war, vectors(v)":. tx similar peace - war, vectors(v)}{p_end}


{title:Also see}

{pstd}
{helpb tx_vectors:tx vectors}, {helpb tx_compose:tx compose}, {helpb tx_analogy:tx analogy}, {helpb tx_embedreg:tx embedreg}, {helpb tx_network:tx network}, {helpb tx_blockmodel:tx blockmodel}, {helpb tx_discourse:tx discourse}; {helpb txtopical:all commands by topic}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
