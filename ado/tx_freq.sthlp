{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##describe:[TX-4.2] Describe}

{pstd}{* txweb}On the web: {browse "https://txcommands.org/reference/freq.html":this command}. Worked examples with results: {browse "https://txcommands.org/tutorial-counting.html":Tutorial 8, Describe, count and compare}.{p_end}

{title:Title}

{p 4 8 2}{cmd:tx freq} {hline 2} Most frequent terms

{title:Syntax}

{p 8 16 2}{cmd:tx freq} {ifin}{cmd:,} {opt dtm(matrix)} [{opt by(varname)} {opt top(#)} {opt sort(count|docfreq)} {opt frame(name)} {opt replace}]

{title:Names in the syntax}{* txnames}

{phang}{cmd:dtm(matrix)} is the name you gave a word matrix with {cmd:tx dtm, name()}.{p_end}

{phang}{cmd:frame(name)} is a name you choose for a new Stata frame, a second dataset in memory, that receives the results; look at it with {cmd:frame} {it:name}{cmd:: list}. Your data stay as they are. {opt replace} overwrites a frame of that name.{p_end}

{title:Description}

{pstd}
{cmd:tx freq} answers the question: which words occur most often? It lists the top terms of a matrix made by
{helpb tx dtm}, for all documents together or for each group of documents.

{title:When to use it}

{pstd}
Use it first, to get a feel for the texts and to check the preparation: if words you do not want are at the top, change
the stop words, stemming or other settings of {helpb tx dtm}. It does not tell you what sets groups apart, since the same
common words head every list; for that use {helpb tx_keyness:tx keyness}. To see a word in its sentences, use
{helpb tx_kwic:tx kwic}. To draw the list, use {helpb tx_plot:tx plot cloud}.

{title:Options}

{phang}{opt dtm(matrix)} is the word matrix to count. Required.{p_end}
{phang}{opt by(varname)} makes a separate list for each value of {it:varname}. Documents with a missing value are left
out.{p_end}
{phang}{opt top(#)} is the number of terms listed, per group with {opt by()}; default 20.{p_end}
{phang}{opt sort(count|docfreq)} orders the terms by how often they occur ({cmd:count}, the default) or by the number of
documents that contain them ({cmd:docfreq}). Use {cmd:docfreq} when a few long documents dominate the counts.{p_end}
{phang}{opt frame(name)} keeps the full table, all terms, not only those listed.{p_end}
{phang}{opt replace} overwrites a frame of that name.{p_end}

{pstd}
{it:if} and {it:in} restrict the count to those documents of the data.

{title:How to read the output}

{p2colset 5 22 24 2}{...}
{p2col:{it:group}}the value of {opt by()}, only with {opt by()}{p_end}
{p2col:{it:term}}the word; if the matrix was made with {opt stem}, the stem ({it:peopl} stands for people and
peoples){p_end}
{p2col:{it:count}}how often the term occurs{p_end}
{p2col:{it:docfreq}}in how many documents it occurs{p_end}
{p2col:{it:rank}}its place by the column you sort by; equal values share a rank, and the next rank is skipped{p_end}
{p2colreset}{...}

{title:A worked example}

{pstd}
The commands under {it:Examples} below count the words of the 60 inaugural addresses, after removing English stop
words and numbers and stemming. The matrix has 5,464 terms. {it:nation} comes first, with 715 uses in 59 of the 60
addresses, followed by {it:govern} (668) and {it:peopl} (640). {it:right} and {it:one} each occur 286 times, so both have
rank 18 and the next word has rank 20.

{pstd}
The last command gives the top five words for each party. {it:nation} leads among the Democrats (252) and the
Republicans (330), and {it:govern} among the Whigs (107). Do not compare these counts across groups: the Republicans
have 25 addresses, the Federalists only one.

{title:What commonly goes wrong}

{phang}{bf:Comparing raw counts between groups.} Groups differ in the number and length of documents. Compare shares, or
use {helpb tx_keyness:tx keyness}.{p_end}
{phang}{bf:Function words at the top.} The matrix was made without {opt stopwords()}. Make it again.{p_end}
{phang}{bf:Stems read as words.} With {opt stem}, {it:countri} or {it:everi} are stems, not spelling errors.{p_end}
{phang}{bf:One long document dominates.} Look at {it:docfreq}, or sort by it.{p_end}

{title:Technical details}

{pstd}
Terms with equal values of the sort column are listed by the other column, larger first, and then alphabetically.

{title:Stored results}

{p 4 4 2}{cmd:r(table)} (the listed rows: {it:count}, {it:docfreq} and {it:rank}), {cmd:r(N_terms)} (terms in the
matrix), {cmd:r(N_missing)} (documents left out by {it:if} and {it:in} or without a value of {opt by()}; 0 if none)


{title:Examples}

{pstd}Click the commands in turn to run them.{p_end}

{p 8 12 2}{stata "tx webuse inaugural, clear":. tx webuse inaugural, clear}{p_end}
{p 8 12 2}{stata "tx dtm, name(m) stopwords(english) numbers(drop) stem replace":. tx dtm, name(m) stopwords(english) numbers(drop) stem replace}{p_end}
{p 8 12 2}{stata "tx freq, dtm(m) top(20)":. tx freq, dtm(m) top(20)}{p_end}
{p 8 12 2}{stata "tx freq, dtm(m) by(party) top(5)":. tx freq, dtm(m) by(party) top(5)}{p_end}


{title:Also see}

{pstd}
{helpb tx_view:tx view}, {helpb tx_kwic:tx kwic}, {helpb tx_find:tx find}, {helpb tx_keyness:tx keyness}, {helpb tx_collocations:tx collocations}, {helpb tx_stats:tx stats}, {helpb tx_summarize:tx summarize}, {helpb tx_coherence:tx coherence}; {helpb txtopical:all commands by topic}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
