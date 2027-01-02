{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##measure:[TX-4.3] Measure}

{pstd}{* txweb}On the web: {browse "https://txcommands.org/reference/dup.html":this command}. Worked examples with results: {browse "https://txcommands.org/tutorial-similar-texts.html":Tutorial 11, Similar and copied texts}.{p_end}

{title:Title}

{p 4 8 2}{cmd:tx dup} {hline 2} Find duplicate and near-duplicate documents

{title:Syntax}

{p 8 16 2}{cmd:tx dup} [{it:textvar}] {ifin}{cmd:,} {opt gen:erate(newvar)} [{opt thr:eshold(#)} {opt shi:ngle(#)} {opt replace}]

{title:Description}

{pstd}
{cmd:tx dup} answers the question: which documents are copies, or nearly copies, of one another? It puts them in
numbered groups. Typical cases are form letters sent to a consultation, the same article printed by several papers,
or an answer entered twice in a survey.

{title:When to use it}

{pstd}
Use it early, before counting or modelling, because many copies of one text can dominate the results. For passages
shared by documents that otherwise differ use {helpb tx_reuse:tx reuse}; for a graded measure of likeness use
{helpb tx_sim:tx sim}; for near-identical names or titles use {helpb tx_strdist:tx strdist}.

{title:Options}

{phang}{it:textvar} is the text variable; without it, the one declared with {helpb tx_set:tx set}. The data must be set
with an identifier.{p_end}

{phang}{opt generate(newvar)} is required: the new variable with the group number.{p_end}

{phang}{opt threshold(#)} the smallest share of common runs of words for two documents to count as near duplicates, from
0.5 to 1; default 0.9. At 1 only documents with the same set of runs are grouped. Lower it to catch copies that were
edited.{p_end}

{phang}{opt shingle(#)} the length of the runs of words; default 5. A document shorter than this counts as one run.{p_end}

{phang}{opt replace} replaces {it:newvar}.{p_end}

{title:How to read the output}

{pstd}
The screen says how many documents fall in how many groups. {it:newvar} numbers the groups and is missing for documents
without a duplicate. Documents without words are also missing. Documents linked through others fall in the same group:
if A is like B and B like C, all three are one group even if A and C are less alike. List the data by group to read
them.

{title:A worked example}

{pstd}
The commands under {it:Examples} below use 14 invented comments to a council about closing a library. With
{cmd:threshold(.7)}, 6 of the 14 fall in one group: they begin "I am writing to oppose the plan to close the public
library on Mill Street". The other 8 are alone and are missing. With the default, 0.9, only 3 of the 14 are grouped, so
the threshold matters: report it. The last command lists the comments by group.

{title:What commonly goes wrong}

{phang}{bf:Chains.} Through links of likeness a group can hold two quite different texts. Read large groups.{p_end}
{phang}{bf:Short texts.} With few words one changed word changes most runs. Lower {opt shingle()} or
{opt threshold()}.{p_end}
{phang}{bf:Dropping copies without thought.} A form letter sent 500 times is 500 opinions, if that is what you count.
Decide what a document stands for.{p_end}
{phang}{bf:Missing pairs near the threshold.} See below.{p_end}

{title:Technical details}

{pstd}
Two documents are near duplicates if the sets of runs of {opt shingle()} words they contain have a Jaccard similarity
of at least {opt threshold()}: the number of runs in both, over the number in either. Case and punctuation are ignored.
Candidate pairs are found by locality-sensitive hashing and then compared exactly, so no reported pair is a false
match; a pair close to the threshold can in rare cases be missed.

{title:Stored results}

{p 4 4 2}{cmd:r(N)} (documents), {cmd:r(N_groups)} and {cmd:r(N_duplicated)} (documents in a group)


{title:Examples}

{pstd}Click the commands in turn to run them.{p_end}

{p 8 12 2}{stata "tx webuse comments, clear":. tx webuse comments, clear}{p_end}
{p 8 12 2}{stata "tx dup, generate(copy) threshold(.7) replace":. tx dup, generate(copy) threshold(.7) replace}{p_end}
{p 8 12 2}{stata "list copy comment, sepby(copy)":. list copy comment, sepby(copy)}{p_end}


{title:Also see}

{pstd}
{helpb tx_dict:tx dict}, {helpb tx_dictlearn:tx dictlearn}, {helpb tx_sentiment:tx sentiment}, {helpb tx_sim:tx sim}, {helpb tx_strdist:tx strdist}, {helpb tx_reuse:tx reuse}, {helpb tx_annotate:tx annotate}, {helpb tx_geocode:tx geocode}, {helpb tx_tagger:tx tagger}, {helpb tx_assoc:tx assoc}; {helpb txtopical:all commands by topic}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
