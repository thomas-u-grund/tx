{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##measure:[TX-2.3] Measure}

{title:Title}

{p 4 8 2}{cmd:tx reuse} {hline 2} Passages that documents share

{title:Syntax}

{p 8 16 2}{cmd:tx reuse} {ifin}{cmd:,} {opt tok:ens(tokens)} {opt frame(name)} [{it:options}]

{p2colset 5 30 32 2}{...}
{p2col:{opt ngram(#)}}two documents are compared if they share a run of # words; default 5{p_end}
{p2col:{opt min:imum(#)}}report passages with at least # words that are the same; default 8{p_end}
{p2col:{opt pass:ages(#)}}most passages per pair of documents; default 20{p_end}
{p2col:{opt com:mon(#)}}runs of words found in more documents than this do not make a pair; default 100{p_end}
{p2col:{opt freq:uent(#)}}list the passages found in at least # documents instead of comparing pairs; see below{p_end}
{p2col:{opt notext}}leave out the text of the passages{p_end}
{p2col:{opt pos:itions}}where each passage begins and ends, counted in words of the document{p_end}
{p2col:{opt match(#)} {opt mis:match(#)} {opt gap(#)}}alignment scores; defaults 2, -1, -1{p_end}
{p2col:{opt replace}}replace the frame{p_end}
{p2colreset}{...}

{title:Names in the syntax}{* txnames}

{phang}{cmd:tokens(tokens)} is the name you gave the tokens with {cmd:tx token, name()}.{p_end}

{phang}{cmd:frame(name)} is a name you choose for a new Stata frame, a second dataset in memory, that receives the results; look at it with {cmd:frame} {it:name}{cmd:: list}. Your data stay as they are. {opt replace} overwrites a frame of that name.{p_end}

{title:Description}

{pstd}
Finds where documents have text in common: laws that copy model bills, articles that repeat a press release, essays that
borrow. Pairs that share a run of {opt ngram()} words are aligned word by word (local alignment, Smith and Waterman 1981),
so a passage is still found when words in it were changed, left out or added.

{pstd}
The frame has one row per passage: the two documents ({cmd:id1}, {cmd:id2}), the alignment {cmd:score}, the number of
words that are the same ({cmd:matched}), the length of the passage in each ({cmd:words1}, {cmd:words2}) and its text
({cmd:passage1}, {cmd:passage2}, cut at 2,045 bytes). The text is the stretch of the original text from the first to the
last word of the passage, with its capital letters and punctuation, not the tokens. {opt positions} adds {cmd:first1},
{cmd:last1}, {cmd:first2} and {cmd:last2}, the numbers of those words among the words of each document in the tokens;
{opt notext} drops the two texts, which are most of the size of a large result. Words are those of {helpb tx token}; its default, lower case without
punctuation, is usual here.

{pstd}
For documents up to about 2,000 words each the whole pair is aligned, and the best passage is that of
{cmd:align_local()} of the R package {it:textreuse}. Longer pairs are aligned only around the runs they share, so a
passage that shares no run of {opt ngram()} words there is not found. Phrases everyone uses show up too: raise
{opt ngram()} or {opt minimum()}, or lower {opt common()}. For documents that are copies of each other as a whole see
{helpb tx_dup:tx dup}.

{title:Large collections}

{pstd}
{opt common()} counts documents, not shares. The same passage is in more documents when there are more documents, so
in a large collection the most widespread passages exceed {opt common()} and are not found, although they would be in a
sample of it. Raising {opt common()} finds them, but the number of pairs grows with the square of the number of documents
that share a passage.

{pstd}
{opt frequent(#)} is meant for that case. It compares no pairs. Runs of {opt ngram()} words found in at least # documents
are chained, one to the next, where one mostly follows the other, and each chain is a passage. The frame has one row per
passage and document: {cmd:passage} (numbered, the most widespread first), {cmd:documents} (in how many it is),
{cmd:id}, {cmd:words} and {cmd:text} (with {opt positions} also {cmd:first} and {cmd:last}). A document is listed when it
has at least {opt minimum()} words of the passage in one stretch. There is no alignment: a changed word ends the
stretch, and a passage that is often varied can appear as two. {opt passages()}, {opt common()}, {opt match()},
{opt mismatch()} and {opt gap()} do not apply.

{pstd}
Memory goes mostly into the result: one row for every passage of every pair. {opt notext} makes the rows small. When a
very large result is to be expected, a note says so early; long runs report how far they are. Press Break to stop. Pairs
are compared on several processors ({cmd:set processors}); the result does not depend on their number.

{title:Stored results}

{p 4 4 2}{cmd:r(N)} documents, {cmd:r(N_passages)}, {cmd:r(N_pairs)}; with {opt frequent()} {cmd:r(N)},
{cmd:r(N_passages)} passages and {cmd:r(N_rows)} rows


{title:Examples}

{pstd}Click the commands in turn to run them.{p_end}

{p 8 12 2}{stata "tx webuse inaugural, clear":. tx webuse inaugural, clear}{p_end}
{p 8 12 2}{stata "tx token, name(t) replace":. tx token, name(t) replace}{p_end}
{p 8 12 2}{stata "tx reuse, tokens(t) frame(same) minimum(10) replace":. tx reuse, tokens(t) frame(same) minimum(10) replace}{p_end}
{p 8 12 2}{stata "frame same: list id1 id2 matched passage1 in 1/5":. frame same: list id1 id2 matched passage1 in 1/5}{p_end}


{title:Also see}

{pstd}
{helpb tx_dict:tx dict}, {helpb tx_dictlearn:tx dictlearn}, {helpb tx_sentiment:tx sentiment}, {helpb tx_sim:tx sim}, {helpb tx_strdist:tx strdist}, {helpb tx_dup:tx dup}, {helpb tx_annotate:tx annotate}, {helpb tx_geocode:tx geocode}, {helpb tx_tagger:tx tagger}, {helpb tx_assoc:tx assoc}; {helpb txtopical:all commands by topic}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
