{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##measure:[TX-4.3] Measure}

{pstd}{* txweb}On the web: {browse "https://txcommands.org/reference/reuse.html":this command}. Worked examples with results: {browse "https://txcommands.org/tutorial-similar-texts.html":Tutorial 11, Similar and copied texts}.{p_end}

{title:Title}

{p 4 8 2}{cmd:tx reuse} {hline 2} Passages that documents share

{title:Syntax}

{p 8 16 2}{cmd:tx reuse} {ifin}{cmd:,} {opt tok:ens(tokens)} {opt frame(name)} [{it:options}]

{title:Names in the syntax}{* txnames}

{phang}{cmd:tokens(tokens)} is the name you gave the tokens with {cmd:tx token, name()}.{p_end}

{phang}{cmd:frame(name)} is a name you choose for a new Stata frame, a second dataset in memory, that receives the results; look at it with {cmd:frame} {it:name}{cmd:: list}. Your data stay as they are. {opt replace} overwrites a frame of that name.{p_end}

{title:Description}

{pstd}
{cmd:tx reuse} answers the question: where do documents have text in common? Laws that copy model bills, articles that
repeat a press release, speeches that quote earlier speeches, essays that borrow. It finds the passages themselves,
not just that two documents are alike, and it still finds them when words were changed, left out or added.

{title:When to use it}

{pstd}
Use it when you care about particular borrowed passages. For documents that are copies of each other as a whole see
{helpb tx_dup:tx dup}; for a general measure of how alike two documents are see {helpb tx_sim:tx sim}. The command
works from the tokens of {helpb tx_token:tx token}; its default, lower case without punctuation, is usual here.

{title:Options}

{phang}{opt tokens(tokens)} is required: the tokens to compare.{p_end}

{phang}{opt frame(name)} is required: the new frame that receives the passages.{p_end}

{phang}{opt ngram(#)} two documents are compared if they share a run of # words; default 5. A larger number skips
phrases everyone uses, but also short or much changed borrowings.{p_end}

{phang}{opt minimum(#)} report only passages with at least # words that are the same; default 8.{p_end}

{phang}{opt passages(#)} the most passages reported for one pair of documents; default 20.{p_end}

{phang}{opt common(#)} a run of words found in more documents than this does not make a pair; default 100.{p_end}

{phang}{opt frequent(#)} do not compare pairs; list the passages found in at least # documents. See below.{p_end}

{phang}{opt notext} leaves out the text of the passages, which is most of the size of a large result.{p_end}

{phang}{opt positions} adds where each passage begins and ends, counted in words of the document.{p_end}

{phang}{opt match(#)}, {opt mismatch(#)} and {opt gap(#)} the scores of the alignment for a word that is the same, a word
that differs and a word left out; defaults 2, -1 and -1. Make {opt mismatch()} and {opt gap()} more negative to demand
closer copies.{p_end}

{phang}{opt replace} replaces the frame.{p_end}

{title:How to read the output}

{pstd}
The screen gives the number of documents, shared passages and pairs. The frame has one row per passage:

{p2colset 5 24 26 2}{...}
{p2col:{it:id1}, {it:id2}}the two documents{p_end}
{p2col:{it:score}}the alignment score: higher for longer and closer passages{p_end}
{p2col:{it:matched}}the number of words that are the same{p_end}
{p2col:{it:words1}, {it:words2}}the length of the passage in each document{p_end}
{p2col:{it:first1} to {it:last2}}with {opt positions}, the numbers of the first and last words{p_end}
{p2col:{it:passage1}, {it:passage2}}the text in each document, cut at 2,045 bytes{p_end}
{p2colreset}{...}

{pstd}
The text is the stretch of the original text from the first to the last word of the passage, with its capital letters
and punctuation, not the tokens.

{title:Large collections}

{pstd}
{opt common()} counts documents, not shares. The same passage is in more documents when there are more documents, so
in a large collection the most widespread passages exceed {opt common()} and are not found, although they would be in a
sample of it. Raising {opt common()} finds them, but the number of pairs grows with the square of the number of
documents that share a passage.

{pstd}
{opt frequent(#)} is meant for that case. It compares no pairs. Runs of {opt ngram()} words found in at least #
documents are chained, one to the next, where one mostly follows the other, and each chain is a passage. The frame has
one row per passage and document: {it:passage} (numbered, the most widespread first), {it:documents} (in how many it
is), {it:id}, {it:words} and {it:text} (with {opt positions} also {it:first} and {it:last}). A document is listed when
it has at least {opt minimum()} words of the passage in one stretch. There is no alignment: a changed word ends the
stretch, and a passage that is often varied can appear as two. {opt passages()}, {opt common()}, {opt match()},
{opt mismatch()} and {opt gap()} do not apply.

{pstd}
Memory goes mostly into the result: one row for every passage of every pair. {opt notext} makes the rows small. When a
very large result is to be expected, a note says so early; long runs report how far they are. Press Break to stop.
Pairs are compared on several processors ({cmd:set processors}); the result does not depend on their number.

{title:A worked example}

{pstd}
The commands under {it:Examples} below look for passages of at least 10 matching words in the inaugural addresses. The
60 speeches give 61 shared passages in 55 pairs. The first row, Jefferson in 1801 and Polk in 1845, has 49 words the
same in a passage of 54 words in one and 56 in the other: it begins "the support of the State governments in all their
rights". Others are quotations, such as a verse from the Bible shared by Harding (1921) and Carter (1977), and
set formulas such as the oath of office. We also ran the command with {cmd:frequent(5)}: it finds one passage in
six speeches, the words of the oath, "preserve, protect, and defend the Constitution of the".

{title:What commonly goes wrong}

{phang}{bf:Stock phrases.} Forms of address, oaths and legal formulas are shared by nature. Raise {opt ngram()} or
{opt minimum()}, or lower {opt common()}.{p_end}
{phang}{bf:Direction.} A shared passage does not say who copied whom. Use dates.{p_end}
{phang}{bf:A common source.} Two documents may both quote a third.{p_end}
{phang}{bf:Long documents.} For pairs of long documents a passage that shares no run of {opt ngram()} words is not
found.{p_end}
{phang}{bf:Widespread passages missing.} In large collections, see {opt common()} and {opt frequent()} above.{p_end}

{title:Technical details}

{pstd}
Pairs that share a run of {opt ngram()} words are aligned word by word (local alignment, Smith and Waterman 1981). Where
the product of the two lengths is at most 4,000,000 words, that is for documents up to about 2,000 words each, the
whole pair is aligned, and the best passage is that of {cmd:align_local()} of the R package {it:textreuse}. Longer
pairs are aligned only around the runs they share.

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
