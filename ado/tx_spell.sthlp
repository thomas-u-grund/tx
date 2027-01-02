{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##load:[TX-4.1] Load and prepare text}

{title:Title}

{p 4 8 2}{cmd:tx spell} {hline 2} Words no English word list knows

{title:Syntax}

{p 8 16 2}{cmd:tx spell}{cmd:,} {opt tok:ens(tokens)} {opt frame(name)} [{opt maxc:ount(#)} {opt dist:ance(#)} {opt sug:gestions(#)} {opt replace}]

{title:Names in the syntax}{* txnames}

{phang}{cmd:tokens(tokens)} is the name you gave the tokens with {cmd:tx token, name()}.{p_end}

{phang}{cmd:frame(name)} is a name you choose for a new Stata frame, a second dataset in memory, that receives the results; look at it with {cmd:frame} {it:name}{cmd:: list}. Your data stay as they are. {opt replace} overwrites a frame of that name.{p_end}

{title:Description}

{pstd}
Lists the words that are in neither SCOWL (American, British and Canadian words up to size 60) nor WordNet, with for each the closest listed word at most {opt distance()} edits away (1 or 2, the default): a letter
added, dropped, changed, or two neighbours swapped. Among equally close words the one more frequent in your texts, then
the commoner word of the language, comes first. {opt maxcount(#)} leaves out words met more than # times, which are
usually names or terms rather than slips.

{pstd}
The lists know few names; read the suggestions before using them. Nothing is changed in the data.

{title:Stored results}

{p 4 4 2}{cmd:r(N_unknown)}, {cmd:r(N_types)}


{title:Examples}

{pstd}Click the commands in turn to run them.{p_end}

{p 8 12 2}{stata "tx webuse inaugural, clear":. tx webuse inaugural, clear}{p_end}
{p 8 12 2}{stata "tx token, name(w) replace":. tx token, name(w) replace}{p_end}
{p 8 12 2}{stata "tx spell, tokens(w) frame(spell) maxcount(2) replace":. tx spell, tokens(w) frame(spell) maxcount(2) replace}{p_end}
{p 8 12 2}{stata "frame spell: list in 1/10":. frame spell: list in 1/10}{p_end}


{title:Also see}

{pstd}
{helpb tx_webuse:tx webuse}, {helpb tx_import:tx import}, {helpb tx_gleanly:tx gleanly}, {helpb tx_set:tx set}, {helpb tx_reshape:tx reshape}, {helpb tx_token:tx token}, {helpb tx_dtm:tx dtm}, {helpb tx_export:tx export}, {helpb tx_language:tx language}, {helpb tx_normalize:tx normalize}, {helpb tx_exercise:tx exercise}; {helpb txtopical:all commands by topic}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
