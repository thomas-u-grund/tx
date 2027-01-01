{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##describe:[TX-2.2] Describe}

{title:Title}

{p 4 8 2}{cmd:tx summarize} {hline 2} The most central sentences of each document

{title:Syntax}

{p 8 16 2}{cmd:tx summarize} [{it:textvar}] {ifin}{cmd:,} [{opt sent:ences(#)} {opt gen:erate(newvar)} {opt frame(name)} {opt thres:hold(#)} {opt damp:ing(#)} {opt replace}]{p_end}

{p 8 16 2}{cmd:tx summarize} [{it:textvar}] {ifin}{cmd:,} {opt key:words} {opt frame(name)} [{opt maxw:ords(#)} {opt minc:ount(#)} {opt lang:uage(language)} {opt replace}]

{p2colset 5 30 32 2}{...}
{p2col:{opt key:words}}list keyword phrases of all texts together instead of sentences{p_end}
{p2col:{opt maxw:ords(#)}}longest phrase; default 2{p_end}
{p2col:{opt minc:ount(#)}}fewest times a phrase must be found; default 2{p_end}
{p2col:{opt lang:uage(language)}}whose stop words separate the phrases; default {cmd:english}{p_end}
{p2colreset}{...}

{title:Names in the syntax}{* txnames}

{phang}{cmd:frame(name)} is a name you choose for a new Stata frame, a second dataset in memory, that receives the results; look at it with {cmd:frame} {it:name}{cmd:: list}. Your data stay as they are. {opt replace} overwrites a frame of that name.{p_end}

{title:Description}

{pstd}
Picks sentences with LexRank (Erkan and Radev 2004). Two sentences of a document are joined when the cosine of their words, weighted by how rare each word is among all sentences, is above {opt threshold()} (default 0.1); sentences joined to many well-joined sentences rank high. {opt sentences()} of them are kept (default 3), in their order in the document.

{pstd}
{opt generate()} puts them in a string variable, at most 2045 bytes; {opt frame()} lists them with their rank and score. Give one of the two. Nothing is rewritten: a summary is made of the document's own sentences.

{pstd}
With {opt keywords} the command uses RAKE (Rose and others 2010): a candidate phrase is a run of words between stop
words, numbers and punctuation. A word scores the number of other words it stood next to in such phrases, divided by
how often it occurred, and a phrase scores the sum over its different words. The scores are those of
{it:keywords_rake} of the R package {it:udpipe} when the stop words are the only words it is told to pass over. The
frame holds {it:keyword}, {it:words}, {it:count} and {it:score}, the highest score first. To compare the words of two
groups of texts instead, see {helpb tx_keyness:tx keyness}.

{title:Stored results}

{p 4 4 2}{cmd:r(N)}, {cmd:r(N_sentences)}, {cmd:r(N_kept)}; with {opt keywords}, {cmd:r(N)} and {cmd:r(N_keywords)}


{title:Examples}

{pstd}Click the commands in turn to run them.{p_end}

{p 8 12 2}{stata "tx webuse inaugural, clear":. tx webuse inaugural, clear}{p_end}
{p 8 12 2}{stata "tx summarize, sentences(2) generate(short) replace":. tx summarize, sentences(2) generate(short) replace}{p_end}
{p 8 12 2}{stata "list president year short in -2/l":. list president year short in -2/l}{p_end}


{title:Also see}

{pstd}
{helpb tx_view:tx view}, {helpb tx_freq:tx freq}, {helpb tx_kwic:tx kwic}, {helpb tx_find:tx find}, {helpb tx_keyness:tx keyness}, {helpb tx_collocations:tx collocations}, {helpb tx_stats:tx stats}, {helpb tx_coherence:tx coherence}; {helpb txtopical:all commands by topic}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
