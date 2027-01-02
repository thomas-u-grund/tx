{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##vectors:[TX-4.7] Word vectors and networks}

{pstd}{* txweb}On the web: {browse "https://txcommands.org/reference/similar.html":this command}. Worked examples with results: {browse "https://txcommands.org/tutorial-vectors.html":Tutorial 20, Word vectors}.{p_end}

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
{cmd:tx similar} answers the question: which words are closest to this word? It lists the words whose vectors have the
highest {it:cosine} with that of the word, from a frame made by {helpb tx_vectors:tx vectors}. The cosine is 1 for
vectors that point the same way and 0 for unrelated ones. A word not found as typed is looked up in lower case.

{pstd}
With {cmd:+} and {cmd:-} you can add and subtract words: {cmd:tx similar peace - war} looks for words close to what is
left of {it:peace} when {it:war} is taken away. The vectors of the words are first brought to length 1, and the words
you named are left out of the list. A single word stays in its own list, so {cmd:top(10)} shows it and nine others.

{pstd}
With {opt dtm(matrix)} in place of {opt vectors()}, the terms of a word matrix are ranked by the correlation of their
counts with those of the word across documents: which words appear in the same documents.

{title:When to use it}

{pstd}
Use it to explore how a word is used, to find other words for an idea, or to collect candidates for a word list
({helpb tx_dictlearn:tx dictlearn} does this more formally). With {opt vectors()} you need much text, see
{helpb tx_vectors:tx vectors}. {opt dtm()} needs no vectors and answers a simpler question. To see a word in its
sentences, use {helpb tx_kwic:tx kwic}.

{title:Options}

{phang}{opt vec:tors(frame)} the frame of word vectors made by {cmd:tx vectors, frame()}. Give either this or
{opt dtm()}.{p_end}

{phang}{opt dtm(matrix)} a word matrix made by {helpb tx_dtm:tx dtm}. Give exactly one word, written as the matrix has
it: if the matrix was made with {opt stem}, give the stem.{p_end}

{phang}{opt top(#)} how many words to list; default 10.{p_end}

{phang}{opt dot} rank by the plain dot product instead of the cosine, which favours frequent words. With
{opt vectors()} only.{p_end}

{phang}{opt minc:ount(#)} list only words that occur at least # times, as counted in the variable {cmd:count} of the
frame; default 0. A single word asked for stays in the list. With {opt vectors()} only.{p_end}

{title:How to read the output}

{pstd}
Each line is a word and a number: the cosine (with {opt dot} the dot product, with {opt dtm()} the correlation), largest
first. The same list is in {cmd:r(words)} and the numbers are in {cmd:r(similarity)}. Your data do not change.

{title:A worked example}

{pstd}
The commands under {it:Examples} make vectors from the inaugural addresses and then ask two questions. The words closest
to {it:government} are, after the word itself, {it:economical} (0.74), {it:expenses}, {it:instituted} and {it:scheme}
(about 0.74): the company that {it:government} keeps in talk of public spending and of setting up a government.

{pstd}
For {cmd:peace - war} the list starts with {it:structure} (0.56), {it:cherish}, {it:lasting} (0.55), {it:treaty} (0.51)
and {it:friendship}. Several of these words are rare: {it:structure} occurs 10 times, {it:cherish} and {it:lasting} 16
times, {it:treaty} 25 times. Sixty speeches are far too little text for stable neighbours, so take such lists as leads
to check in the texts.

{title:What commonly goes wrong}

{phang}{bf:Rare words head the list.} Words that occur rarely, such as misspellings from scanned texts, can come first.
Use {opt mincount()}. In the example, {cmd:tx similar freedom, vectors(v) top(8)} begins with {it:mighty} and
{it:ballot}; with {cmd:mincount(50)} it begins with {it:human}, {it:toward}, {it:cause} and {it:democracy}.{p_end}
{phang}{bf:not among the words.} The word has no vector: it was too rare, was removed as a stop word, or is spelled
differently. Look in the frame.{p_end}
{phang}{bf:A stemmed matrix.} With {opt dtm()} and stemming, ask for {it:democraci}, not {it:democracy}.{p_end}
{phang}{bf:Correlations in few documents.} With {opt dtm()}, words that occur in one document only can all reach the
same high value. Trim the matrix with {opt mindocfreq()} of {helpb tx_dtm:tx dtm}.{p_end}

{title:Technical details}

{pstd}
With several words, each vector is divided by its length before it is added or subtracted; with one word the vector is
used as it is. The correlation of {opt dtm()} is the correlation of two columns of counts over the documents.

{title:Stored results}

{p 4 4 2}{cmd:r(words)}, {cmd:r(similarity)}


{title:Examples}

{pstd}Click the commands in turn to run them.{p_end}

{p 8 12 2}{stata "tx webuse inaugural, clear":. tx webuse inaugural, clear}{p_end}
{p 8 12 2}{stata "tx token, name(w) stopwords(english) replace":. tx token, name(w) stopwords(english) replace}{p_end}
{p 8 12 2}{stata "tx vectors, tokens(w) frame(v) replace":. tx vectors, tokens(w) frame(v) replace}{p_end}
{p 8 12 2}{stata "tx similar government, vectors(v) top(8) mincount(50)":. tx similar government, vectors(v) top(8) mincount(50)}{p_end}
{p 8 12 2}{stata "tx similar peace - war, vectors(v) mincount(50)":. tx similar peace - war, vectors(v) mincount(50)}{p_end}


{title:Also see}

{pstd}
{helpb tx_vectors:tx vectors}, {helpb tx_compose:tx compose}, {helpb tx_analogy:tx analogy}, {helpb tx_embedreg:tx embedreg}, {helpb tx_network:tx network}, {helpb tx_blockmodel:tx blockmodel}, {helpb tx_discourse:tx discourse}; {helpb txtopical:all commands by topic}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
