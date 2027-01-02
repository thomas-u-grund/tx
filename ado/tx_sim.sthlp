{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##measure:[TX-4.3] Measure}

{title:Title}

{p 4 8 2}{cmd:tx sim} {hline 2} Similarity of documents

{title:Syntax}

{p 8 16 2}{cmd:tx sim} {ifin}{cmd:,} {opt dtm(matrix)} {opt to(id)} {opt gen:erate(newvar)} [{opt weight:ing(scheme)} {opt meas:ure(measure)} {opt replace}]

{p 8 16 2}{cmd:tx sim} {ifin}{cmd:,} {opt dtm(matrix)} {opt to(id)} {opt gen:erate(newvar)} {opt meas:ure(wmd|rwmd)} {opt vec:tors(frame)} [{opt replace}]

{p 8 16 2}{cmd:tx sim}{cmd:,} {opt dtm(matrix)} {opt frame(name)} [{opt top(#)} {opt min(#)} {opt max(#)} {opt weight:ing(scheme)} {opt meas:ure(measure)} {opt force} {opt replace}]

{p2colset 5 30 32 2}{...}
{p2col:{opt to(id)}}compare every document with this one{p_end}
{p2col:{opt frame(name)}}list the most similar documents of every document{p_end}
{p2col:{opt top(#)}}how many per document; default 5{p_end}
{p2col:{opt min(#)}}only pairs at least this similar; default 0, so negative similarities are left out unless {cmd:min(-1)}{p_end}
{p2col:{opt max(#)}}only pairs at most this far apart (distances){p_end}
{p2col:{opt weight:ing(scheme)}}{it:count} (default), {it:prop}, {it:binary}, {it:log}, {it:augmented}, {it:tfidf} or {it:bm25}{p_end}
{p2col:{opt meas:ure(measure)}}similarity or distance; default {it:cosine}{p_end}
{p2col:{opt force}}allow {opt frame()} with more than 20,000 documents{p_end}
{p2colreset}{...}

{pstd}
With {opt emb(vectors)} in place of {opt dtm(matrix)}, the vectors made by {helpb tx embed} are compared by cosine.

{title:Names in the syntax}{* txnames}

{phang}{cmd:dtm(matrix)} is the name you gave a word matrix with {cmd:tx dtm, name()}.{p_end}

{phang}{cmd:emb(vectors)} is the name you gave document vectors with {cmd:tx embed, name()}.{p_end}

{phang}{cmd:frame(name)} is a name you choose for a new Stata frame, a second dataset in memory, that receives the results; look at it with {cmd:frame} {it:name}{cmd:: list}. Your data stay as they are. {opt replace} overwrites a frame of that name.{p_end}

{phang}{cmd:vectors(frame)} is the frame of word vectors made by {cmd:tx vectors, frame()}.{p_end}

{title:Description}

{pstd}
Similarities: {it:cosine}, {it:correlation} (Pearson, over all terms), and {it:jaccard} and {it:dice}, which compare
the sets of terms. Distances: {it:euclidean} and {it:manhattan} between the weighted vectors, and {it:hellinger} and
{it:jensenshannon} (natural logarithm) between the shares of the terms in each document. With a distance the frame
holds {it:distance} instead of {it:similarity}, closest first.

{pstd}
{it:log} is 1 plus the base 10 logarithm of the count, {it:augmented} is 0.5 plus half the count over the largest
count in the document, {it:bm25} is Okapi BM25 with k1 = 1.2 and b = 0.75, and
{it:tfidf} is the count times the base 10 logarithm of the number of documents over the number containing the term. The frame has variables {it:docid}, {it:other}, {it:similarity} and {it:rank}. A document without terms has no similarity.

{pstd}
{it:wmd} is the word mover's distance (Kusner et al. 2015): the least distance the words of a document have to travel,
in the space of the word vectors in {opt vectors()} (a frame as made by {helpb tx vectors}), to turn into those of the
other. Documents can be close without sharing a word. {it:rwmd} is its fast lower bound, in which every word goes to
its nearest counterpart. Words without a vector are left out. The time {it:wmd} takes grows with the cube of the
number of different words, so use it on short texts and {it:rwmd} on long ones.

{title:Stored results}

{p 4 4 2}{cmd:r(N)} or {cmd:r(N_pairs)}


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
