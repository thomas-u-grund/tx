{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##describe:[TX-4.2] Describe}

{title:Title}

{p 4 8 2}{cmd:tx find} {hline 2} Search each document for words, phrases or patterns

{title:Syntax}

{p 8 16 2}{cmd:tx find} {it:"pattern"} [{it:"pattern"} ...] {ifin} [{cmd:,} {opt text(varname)} {opt gen:erate(name)} {opt frame(name)} {opt reg:ex} {opt without(strings)} {opt all} {opt case} {opt pos:itions} {opt replace}]

{title:Names in the syntax}{* txnames}

{phang}{cmd:frame(name)} is a name you choose for a new Stata frame, a second dataset in memory, that receives the results; look at it with {cmd:frame} {it:name}{cmd:: list}. Your data stay as they are. {opt replace} overwrites a frame of that name.{p_end}

{title:Description}

{pstd}
Requires {helpb tx set}. Counts how often each pattern occurs in the text of each document. A pattern is a word or a
phrase matched against whole words; {cmd:*} stands for any characters within a word and {cmd:?} for one. With {opt regex}
each pattern is a regular expression (the Unicode expressions of {helpb ustrregexm()}) searched anywhere in the text.
Case is ignored unless {opt case} is given. Unlike {helpb tx_kwic:tx kwic}, which shows matches in their context from a
tokenised text, {cmd:tx find} works on the text itself and makes variables.

{title:Options}

{phang}{opt generate(name)} creates {it:name}, 1 for a document with a match of any pattern, and {it:name}{cmd:_n1},
{it:name}{cmd:_n2}, ..., the number of matches of each pattern.{p_end}
{phang}{opt positions} also creates {it:name}{cmd:_p1}, ..., the character where each pattern first occurs.{p_end}
{phang}{opt all} counts a document only if every pattern occurs in it.{p_end}
{phang}{opt without(strings)} leaves out documents in which any of these patterns occurs. They do not count in
{it:name}; the numbers of matches are reported all the same.{p_end}
{phang}{opt frame(name)} lists every match: {it:docid}, {it:pattern} (its number), {it:position}, {it:match} and, with
{opt regex}, {it:part}, what the first bracketed part of the expression matched.{p_end}
{phang}{opt replace} overwrites variables and the frame.{p_end}

{title:Stored results}

{p 4 4 2}{cmd:r(N)} documents searched, {cmd:r(N_docs)} documents that count, {cmd:r(N_matches)}


{title:Examples}

{pstd}Click the commands in turn to run them.{p_end}

{p 8 12 2}{stata "tx webuse inaugural, clear":. tx webuse inaugural, clear}{p_end}
{p 8 12 2}{stata `"tx find "freedom" "liberty", generate(f)"':. tx find "freedom" "liberty", generate(f)}{p_end}
{p 8 12 2}{stata `"tx find "nuclear *", frame(m) replace"':. tx find "nuclear *", frame(m) replace}{p_end}
{p 8 12 2}{stata "frame m: list docid match in 1/8":. frame m: list docid match in 1/8}{p_end}


{title:Also see}

{pstd}
{helpb tx_view:tx view}, {helpb tx_freq:tx freq}, {helpb tx_kwic:tx kwic}, {helpb tx_keyness:tx keyness}, {helpb tx_collocations:tx collocations}, {helpb tx_stats:tx stats}, {helpb tx_summarize:tx summarize}, {helpb tx_coherence:tx coherence}; {helpb txtopical:all commands by topic}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
