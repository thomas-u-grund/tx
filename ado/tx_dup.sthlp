{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##measure:[TX-2.3] Measure}

{title:Title}

{p 4 8 2}{cmd:tx dup} {hline 2} Find duplicate and near-duplicate documents

{title:Syntax}

{p 8 16 2}{cmd:tx dup} [{it:textvar}] {ifin}{cmd:,} {opt gen:erate(newvar)} [{opt thr:eshold(#)} {opt shi:ngle(#)} {opt replace}]

{p2colset 5 30 32 2}{...}
{p2col:{opt thr:eshold(#)}}smallest share of common runs of words; default 0.9, between 0.5 and 1{p_end}
{p2col:{opt shi:ngle(#)}}length of the runs of words; default 5{p_end}
{p2colreset}{...}

{title:Description}

{pstd}
Two documents are near duplicates if the sets of runs of {opt shingle()} words they contain have a Jaccard similarity of at least {opt threshold()}, which lies between .5 and 1. Documents linked through others fall in the same group. {it:newvar} numbers the groups and is missing for documents without a duplicate. Case and punctuation are ignored.

{pstd}
Candidate pairs are found by locality-sensitive hashing and then compared exactly, so no reported pair is a false match; a pair close to the threshold can in rare cases be missed.

{title:Stored results}

{p 4 4 2}{cmd:r(N)}, {cmd:r(N_groups)} and {cmd:r(N_duplicated)}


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
