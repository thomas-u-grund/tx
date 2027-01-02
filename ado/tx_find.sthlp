{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##describe:[TX-4.2] Describe}

{pstd}{* txweb}On the web: {browse "https://txcommands.org/reference/find.html":this command}. Worked examples with results: {browse "https://txcommands.org/tutorial-petitions.html":Tutorial 7, From a website to results}.{p_end}

{title:Title}

{p 4 8 2}{cmd:tx find} {hline 2} Search each document for words, phrases or patterns

{title:Syntax}

{p 8 16 2}{cmd:tx find} {it:"pattern"} [{it:"pattern"} ...] {ifin} [{cmd:,} {opt text(varname)} {opt gen:erate(name)} {opt frame(name)} {opt reg:ex} {opt without(strings)} {opt all} {opt case} {opt pos:itions} {opt replace}]

{title:Names in the syntax}{* txnames}

{phang}{cmd:frame(name)} is a name you choose for a new Stata frame, a second dataset in memory, that receives the results; look at it with {cmd:frame} {it:name}{cmd:: list}. Your data stay as they are. {opt replace} overwrites a frame of that name.{p_end}

{title:Description}

{pstd}
Requires {helpb tx set}. {cmd:tx find} answers the question: which documents mention something, and how often? It counts
each pattern in the text of each document and can make variables from the counts. A pattern is a word or a phrase
matched against whole words, or a regular expression, a rule that describes text, such as "a year of four digits".

{title:When to use it}

{pstd}
Use it to select documents and to code them by simple rules: speeches that mention freedom, comments that contain a
link or a postcode. It needs no tokens and works on the text itself. To see the matches in their context, use
{helpb tx_kwic:tx kwic}, which shows matches from a tokenised text. For a list of many words in categories, use
{helpb tx_dict:tx dict}.

{title:Options}

{phang}{it:pattern} is a word or a phrase in quotes; {cmd:*} stands for any characters within a word and {cmd:?} for one.
The words of a phrase may be separated by any spaces or line breaks, but not by punctuation. Several patterns can be
given.{p_end}
{phang}{opt text(varname)} searches this variable instead of the text declared with {cmd:tx set}.{p_end}
{phang}{opt generate(name)} creates {it:name}, 1 for a document with a match of any pattern, and {it:name}{cmd:_n1},
{it:name}{cmd:_n2}, ..., the number of matches of each pattern.{p_end}
{phang}{opt positions} also creates {it:name}{cmd:_p1}, ..., the character where each pattern first occurs (missing if it
does not). It needs {opt generate()}.{p_end}
{phang}{opt all} counts a document only if every pattern occurs in it. The default is any pattern.{p_end}
{phang}{opt without(strings)} leaves out documents in which any of these patterns occurs. They do not count in
{it:name}; the numbers of matches are reported all the same.{p_end}
{phang}{opt frame(name)} lists every match: {it:docid}, {it:pattern} (its number), {it:position}, {it:match} and, with
{opt regex}, {it:part}, what the first bracketed part of the expression matched.{p_end}
{phang}{opt regex} reads each pattern as a regular expression (the Unicode expressions of {helpb ustrregexm()}),
searched anywhere in the text, not only in whole words.{p_end}
{phang}{opt case} makes upper and lower case matter. By default case is ignored.{p_end}
{phang}{opt replace} overwrites variables and the frame.{p_end}

{pstd}
{it:if} and {it:in} restrict the search to those documents.

{title:How to read the output}

{pstd}
For each pattern the table shows the number of documents with at least one match and the total number of matches. The
last line gives the documents that count, after {opt all} and {opt without()}.

{title:A worked example}

{pstd}
The commands under {it:Examples} below search the 60 inaugural addresses. {it:freedom} occurs 189 times in 37
documents and {it:liberty} 123 times in 43; 48 documents contain at least one of them. The new variable {cmd:f} is 1 for
these 48, and {cmd:f_n1} and {cmd:f_n2} hold the counts. The second search, {cmd:"nuclear *"}, matches {it:nuclear}
followed by any word: 9 matches in 4 documents. The listing shows Nixon in 1973 ({it:nuclear arms}), Carter in 1977 and
Reagan in 1985.

{title:What commonly goes wrong}

{phang}{bf:Word forms.} {cmd:"nation"} does not find {it:nations} or {it:nation's}: the apostrophe belongs to the word.
Use {cmd:"nation*"}, and read what it caught.{p_end}
{phang}{bf:Counts differ from tx kwic.} A hyphen separates words here, so {cmd:"freedom"} is found in
{it:freedom-loving}; {helpb tx_kwic:tx kwic} treats the compound as one word. That is the difference between 189 here
and 188 there.{p_end}
{phang}{bf:Regular expressions find parts of words.} With {opt regex}, {cmd:"war"} also matches {it:toward}. Write
{cmd:"\bwar\b"} for the whole word.{p_end}
{phang}{bf:A mention is not a position.} A match says that a word is there, not that the writer agrees with it. Read a
sample of the matches.{p_end}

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
