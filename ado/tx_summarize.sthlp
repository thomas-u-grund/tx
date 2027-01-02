{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##describe:[TX-4.2] Describe}

{pstd}{* txweb}On the web: {browse "https://txcommands.org/reference/summarize.html":this command}. Worked examples with results: {browse "https://txcommands.org/tutorial-kwic.html":Tutorial 9, Words and phrases in context}.{p_end}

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
{cmd:tx summarize} answers the question: which sentences, or phrases, stand for a text? By default it picks the most
central sentences of each document. Nothing is rewritten: a summary is made of the document's own sentences. With
{opt keywords} it instead lists keyword phrases of all texts together.

{title:When to use it}

{pstd}
Use it to skim a large collection or to pick sentences to read first. It is not a summary in your own words and may miss
the point of a text. To compare the words of two groups, use {helpb tx_keyness:tx keyness}; for themes across
documents, a topic model such as {helpb tx_stm:tx stm}; to read whole texts, {helpb tx_view:tx view}.

{title:Options}

{pstd}
{it:textvar} is the text to use; without it, the text declared with {helpb tx_set:tx set}. The data must be tx set.
{it:if} and {it:in} restrict the documents. For sentences:

{phang}{opt sent:ences(#)} is the number of sentences kept per document; default 3. Shorter documents keep all.{p_end}
{phang}{opt gen:erate(newvar)} puts them in a string variable, in their order in the document, at most 2045 bytes. Give
{opt generate()}, {opt frame()} or both.{p_end}
{phang}{opt frame(name)} lists the kept sentences with their rank and score.{p_end}
{phang}{opt thres:hold(#)} is how alike two sentences must be to count as joined, from 0 to below 1; default 0.1. Raise it
to join only very similar sentences.{p_end}
{phang}{opt damp:ing(#)} is the damping of the ranking, from 0 to below 1; default 0.85. There is seldom a reason to
change it.{p_end}
{phang}{opt replace} overwrites the variable or frame.{p_end}

{pstd}
For keyword phrases:

{phang}{opt key:words} lists keyword phrases of all texts together. It needs {opt frame()} and not {opt generate()}.{p_end}
{phang}{opt maxw:ords(#)} is the most different words a phrase may have; default 2. Longer phrases are left out.{p_end}
{phang}{opt minc:ount(#)} is the fewest times a phrase must be found; default 2.{p_end}
{phang}{opt lang:uage(language)} says whose stop words separate the phrases; default {cmd:english}. Also german, french,
spanish, italian, portuguese, dutch, swedish, norwegian, danish, finnish and russian.{p_end}

{title:How to read the output}

{pstd}
Stata reports the number of documents, of sentences and of sentences kept, or of keyword phrases.

{p2colset 5 22 24 2}{...}
{p2col:{it:docid}}the document{p_end}
{p2col:{it:sentence}}the number of the sentence within the document{p_end}
{p2col:{it:rank}}1 is the most central sentence of that document{p_end}
{p2col:{it:score}}its centrality; compare only within a document{p_end}
{p2col:{it:text}}the sentence{p_end}
{p2colreset}{...}

{pstd}
With {opt keywords} the frame holds {it:keyword}, {it:words} (the number of different words), {it:count} and {it:score},
the highest score first.

{title:A worked example}

{pstd}
The commands under {it:Examples} below keep two sentences of each of the 60 inaugural addresses: 120 sentences of
5,451. The last two rows show what comes out. For Biden (2021) one of the sentences is {it:I will be a President for all Americans};
for Trump (2025) the summary begins {it:But we are going to bring it back and make it great again}. Both are central in
the sense that they share words with many other sentences of the speech, but neither says what the speech was about.

{title:What commonly goes wrong}

{phang}{bf:A sentence without its context.} A sentence that begins with {it:But} or {it:It} may be unclear on its own.
Read it in the text.{p_end}
{phang}{bf:Short documents.} With no more sentences than {opt sentences()}, the summary is the whole text.{p_end}
{phang}{bf:Very long documents.} A document may have at most 10,000 sentences. Split longer ones with
{helpb tx_reshape:tx reshape, by(chunk)}.{p_end}
{phang}{bf:Odd keywords.} A phrase found twice can score high. Raise {opt mincount()}, and set {opt language()} for
texts that are not in English.{p_end}

{title:Technical details}

{pstd}
Sentences are picked with LexRank (Erkan and Radev 2004). Two sentences of a document are joined when the cosine of
their words, weighted by how rare each word is among all sentences, is above {opt threshold()}; sentences joined to many
well-joined sentences rank high.

{pstd}
With {opt keywords} the command uses RAKE (Rose and others 2010): a candidate phrase is a run of words between stop
words, numbers and punctuation. A word scores the number of other words it stood next to in such phrases, divided by
how often it occurred, and a phrase scores the sum over its different words. The scores are those of
{it:keywords_rake} of the R package {it:udpipe} when the stop words are the only words it is told to pass over.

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
