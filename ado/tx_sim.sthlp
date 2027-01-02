{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##measure:[TX-4.3] Measure}

{pstd}{* txweb}On the web: {browse "https://txcommands.org/reference/sim.html":this command}. Worked examples with results: {browse "https://txcommands.org/tutorial-similar-texts.html":Tutorial 11, Similar and copied texts}.{p_end}

{title:Title}

{p 4 8 2}{cmd:tx sim} {hline 2} Similarity of documents

{title:Syntax}

{p 8 16 2}{cmd:tx sim} {ifin}{cmd:,} {opt dtm(matrix)} {opt to(id)} {opt gen:erate(newvar)} [{opt weight:ing(scheme)} {opt meas:ure(measure)} {opt replace}]

{p 8 16 2}{cmd:tx sim} {ifin}{cmd:,} {opt dtm(matrix)} {opt to(id)} {opt gen:erate(newvar)} {opt meas:ure(wmd|rwmd)} {opt vec:tors(frame)} [{opt replace}]

{p 8 16 2}{cmd:tx sim}{cmd:,} {opt dtm(matrix)} {opt frame(name)} [{opt top(#)} {opt min(#)} {opt max(#)} {opt weight:ing(scheme)} {opt meas:ure(measure)} {opt force} {opt replace}]

{title:Names in the syntax}{* txnames}

{phang}{cmd:dtm(matrix)} is the name you gave a word matrix with {cmd:tx dtm, name()}.{p_end}

{phang}{cmd:frame(name)} is a name you choose for a new Stata frame, a second dataset in memory, that receives the results; look at it with {cmd:frame} {it:name}{cmd:: list}. Your data stay as they are. {opt replace} overwrites a frame of that name.{p_end}

{phang}{cmd:vectors(frame)} is the frame of word vectors made by {cmd:tx vectors, frame()}.{p_end}

{title:Description}

{pstd}
{cmd:tx sim} answers the question: how alike are two documents in the words they use? It works in two ways. With
{opt to()} it compares every document with one you name, and adds a variable to your data. With {opt frame()} it lists,
for every document, the documents most like it. The comparison is made from the word matrix of
{helpb tx_dtm:tx dtm}, or from document vectors made by {helpb tx_embed:tx embed}.

{title:When to use it}

{pstd}
Use it to find the speeches, answers or articles closest to a reference text, to follow how much a text changes over
time, or to build a network of similar documents. It compares whole documents. To find passages copied from one to
another use {helpb tx_reuse:tx reuse}; to find documents that are nearly copies use {helpb tx_dup:tx dup}; to compare
short strings such as names use {helpb tx_strdist:tx strdist}. Two documents can say the same thing in different
words, which word counts cannot see: word vectors ({cmd:measure(wmd)}) or document vectors ({opt emb()}) can, in part.

{title:Options}

{phang}{opt dtm(matrix)} the word matrix to compare with. Its preparation (stop words, stemming) decides what counts as
alike.{p_end}

{phang}{opt emb(vectors)}, in place of {opt dtm(matrix)}, compares the document vectors of {helpb tx_embed:tx embed} by
cosine. {opt weighting()} and {opt measure()} do not apply.{p_end}

{phang}{opt to(id)} compares every document with this one; give its identifier. Needs {opt generate()}.{p_end}

{phang}{opt generate(newvar)} the new variable, with {opt to()}.{p_end}

{phang}{opt frame(name)} lists the most similar documents of every document in a new frame. Give either this or
{opt to()}.{p_end}

{phang}{opt top(#)} how many documents to list for each, with {opt frame()}; default 5.{p_end}

{phang}{opt min(#)} keeps only pairs at least this similar, with {opt frame()}. The default, 0, keeps only similarities
above 0, so negative correlations are left out unless you give {cmd:min(-1)}.{p_end}

{phang}{opt max(#)} keeps only pairs at most this far apart, with {opt frame()} and a distance.{p_end}

{phang}{opt weighting(scheme)} how a word's count is turned into its weight: {it:count} (default), {it:prop}, {it:binary},
{it:log}, {it:augmented}, {it:tfidf} or {it:bm25}. {it:tfidf} gives less weight to words that appear in many documents,
which is often what you want.{p_end}

{phang}{opt measure(measure)} the similarity or distance; default {it:cosine}. See below.{p_end}

{phang}{opt vectors(frame)} the word vectors for {cmd:measure(wmd)} or {cmd:measure(rwmd)}.{p_end}

{phang}{opt force} allows {opt frame()} with more than 20,000 documents, which takes long.{p_end}

{phang}{opt replace} replaces the variable or frame.{p_end}

{pstd}
{it:if} and {it:in} go with {opt to()} only: they choose which documents get a value. The weights are still computed
from all documents in the matrix.

{title:Measures}

{pstd}
Similarities, larger means closer: {it:cosine}, {it:correlation} (Pearson, over all terms), and {it:jaccard} and
{it:dice}, which compare the sets of terms and ignore {opt weighting()}. Distances, smaller means closer:
{it:euclidean} and {it:manhattan} between the weighted vectors, and {it:hellinger} and {it:jensenshannon} (natural
logarithm) between the shares of the terms in each document, whatever {opt weighting()} says.

{pstd}
{it:wmd} is the word mover's distance (Kusner et al. 2015): the least distance the words of a document have to travel,
in the space of the word vectors in {opt vectors()} (a frame as made by {helpb tx_vectors:tx vectors}), to turn into
those of the other. Documents can be close without sharing a word. {it:rwmd} is its fast lower bound, in which every
word goes to its nearest counterpart. Words without a vector are left out. These two work with {opt to()} only. The
time {it:wmd} takes grows with the cube of the number of different words, so use it on short texts and {it:rwmd} on
long ones.

{title:How to read the output}

{pstd}
With {opt to()}, the screen says how many documents were compared. The new variable holds the similarity (or distance)
of each document to the chosen one; the chosen one itself is included. A document without terms, or not in the
matrix, is missing.

{pstd}
With {opt frame()}, the screen gives the number of pairs, and the frame has one row per document and neighbour:
{it:docid} (the document), {it:other} (its neighbour), {it:similarity} (or {it:distance}) and {it:rank}, 1 for the
closest. The list need not be mutual: A may be B's closest without B being A's.

{title:A worked example}

{pstd}
The commands under {it:Examples} below compare the inaugural addresses, weighting by {it:tfidf}. The first {cmd:tx sim}
measures every speech against that of Biden in 2021. After sorting, Biden's own speech is on top with 1, followed by
Bush in 2001 (0.30), Clinton in 1993 (0.23), Bush in 1989 (0.23) and Trump in 2017 (0.21). The second asks for the
three closest neighbours of every speech: 60 documents times 3 gives 180 pairs. For Washington's first address the
closest is Harrison's of 1841, at 0.20. Values of this size are common for long texts on different matters: judge them
against the other values, not against 1.

{title:What commonly goes wrong}

{phang}{bf:Preparation decides.} With stop words kept and plain counts, every document looks like every other. Remove
stop words or use {it:tfidf}.{p_end}
{phang}{bf:Length.} {it:euclidean} and {it:manhattan} distances between counts grow with length. Use {it:cosine}, or
weight by {it:prop}.{p_end}
{phang}{bf:Direction.} With a distance, small is close; with a similarity, large is close. Sort accordingly.{p_end}
{phang}{bf:Same words, different position.} Two documents that argue for and against the same plan share their words and
look alike.{p_end}

{title:Technical details}

{pstd}
{it:log} is 1 plus the base 10 logarithm of the count, {it:augmented} is 0.5 plus half the count over the largest count
in the document, {it:bm25} is Okapi BM25 with k1 = 1.2 and b = 0.75, and {it:tfidf} is the count times the base 10
logarithm of the number of documents over the number containing the term.

{title:Stored results}

{p 4 4 2}{cmd:r(N)} (documents compared) with {opt to()}, {cmd:r(N_pairs)} with {opt frame()}


{title:Examples}

{pstd}Click the commands in turn to run them.{p_end}

{p 8 12 2}{stata "tx webuse inaugural, clear":. tx webuse inaugural, clear}{p_end}
{p 8 12 2}{stata "tx dtm, name(m) stopwords(english) numbers(drop) stem replace":. tx dtm, name(m) stopwords(english) numbers(drop) stem replace}{p_end}
{p 8 12 2}{stata `"tx sim, dtm(m) to("2021-Biden") weighting(tfidf) generate(like) replace"':. tx sim, dtm(m) to("2021-Biden") weighting(tfidf) generate(like) replace}{p_end}
{p 8 12 2}{stata "gsort -like":. gsort -like}{p_end}
{p 8 12 2}{stata "list docid like in 1/5":. list docid like in 1/5}{p_end}
{p 8 12 2}{stata "tx sim, dtm(m) frame(near) top(3) weighting(tfidf) replace":. tx sim, dtm(m) frame(near) top(3) weighting(tfidf) replace}{p_end}


{title:Also see}

{pstd}
{helpb tx_dict:tx dict}, {helpb tx_dictlearn:tx dictlearn}, {helpb tx_sentiment:tx sentiment}, {helpb tx_strdist:tx strdist}, {helpb tx_reuse:tx reuse}, {helpb tx_dup:tx dup}, {helpb tx_annotate:tx annotate}, {helpb tx_geocode:tx geocode}, {helpb tx_tagger:tx tagger}, {helpb tx_assoc:tx assoc}; {helpb txtopical:all commands by topic}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
