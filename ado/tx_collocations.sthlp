{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##describe:[TX-2.2] Describe}

{title:Title}

{p 4 8 2}{cmd:tx collocations} {hline 2} Words that belong together

{title:Syntax}

{p 8 16 2}{cmd:tx collocations}{cmd:,} {opt tok:ens(tokens)} [{opt minc:ount(#)} {opt top(#)} {opt frame(name)} {opt replace}]

{title:Names in the syntax}{* txnames}

{phang}{cmd:tokens(tokens)} is the name you gave the tokens with {cmd:tx token, name()}.{p_end}

{phang}{cmd:frame(name)} is a name you choose for a new Stata frame, a second dataset in memory, that receives the results; look at it with {cmd:frame} {it:name}{cmd:: list}. Your data stay as they are. {opt replace} overwrites a frame of that name.{p_end}

{title:Description}

{pstd}
Lists pairs of adjacent words, within sentences, seen at least {opt mincount()} times (default 5), ordered by {it:z}.
{it:lambda} is the log odds ratio of the second word following the first, with 0.5 added to each cell, and {it:z} is
{it:lambda} divided by its standard error, as in {cmd:textstat_collocations()} of the R package
{it:quanteda.textstats}. {it:pmi} is the log (base 2) of the observed over the expected count, and {it:g2} the
likelihood ratio statistic. {it:pmi} favours rare pairs.

{pstd}
{it:phi} is the correlation, over all pairs, between having the first word in first place and the second in second
place; it lies between -1 and 1. {it:phi} and the measures above are the same whichever word you start from. Delta P
(Ellis 2006; Gries 2013) is not. {it:dpforward} is the share of pairs beginning with the first word that go on to the
second, minus that share among all other pairs: how strongly the first word announces the second.
{it:dpbackward} is the same the other way round: how strongly the second word announces that the first came before.
In {it:of course}, {it:course} tells more about {it:of} than {it:of} about {it:course}. In the frame these are the
variables {cmd:phi}, {cmd:dpforward} and {cmd:dpbackward}.

{pstd}
The pairs can be joined into one token with the {opt phrases()} option of {helpb tx token}: put the ones you want in
a file, one per line.


{title:Stored results}

{p 4 4 2}{cmd:r(N_collocations)}: the pairs listed in the table


{title:Examples}

{pstd}Click the commands in turn to run them.{p_end}

{p 8 12 2}{stata "tx webuse inaugural, clear":. tx webuse inaugural, clear}{p_end}
{p 8 12 2}{stata "tx token, name(w) replace":. tx token, name(w) replace}{p_end}
{p 8 12 2}{stata "tx collocations, tokens(w) mincount(20) top(15)":. tx collocations, tokens(w) mincount(20) top(15)}{p_end}


{title:Also see}

{pstd}
{helpb tx_view:tx view}, {helpb tx_freq:tx freq}, {helpb tx_kwic:tx kwic}, {helpb tx_find:tx find}, {helpb tx_keyness:tx keyness}, {helpb tx_stats:tx stats}, {helpb tx_summarize:tx summarize}, {helpb tx_coherence:tx coherence}; {helpb txtopical:all commands by topic}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
