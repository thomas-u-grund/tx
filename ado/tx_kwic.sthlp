{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##describe:[TX-4.2] Describe}

{pstd}{* txweb}On the web: {browse "https://txcommands.org/reference/kwic.html":this command}. Worked examples with results: {browse "https://txcommands.org/tutorial-kwic.html":Tutorial 9, Words and phrases in context}; {browse "https://txcommands.org/tutorial-counting.html":Tutorial 8, Describe, count and compare}.{p_end}

{title:Title}

{p 4 8 2}{cmd:tx kwic} {hline 2} Keywords in context

{title:Syntax}

{p 8 16 2}{cmd:tx kwic} {cmd:"}{it:pattern}{cmd:"} {ifin}{cmd:,} {opt tok:ens(tokens)} [{opt w:indow(#)} {opt reg:ex} {opt top(#)} {opt frame(name)} {opt replace}]

{title:Names in the syntax}{* txnames}

{phang}{cmd:tokens(tokens)} is the name you gave the tokens with {cmd:tx token, name()}.{p_end}

{phang}{cmd:frame(name)} is a name you choose for a new Stata frame, a second dataset in memory, that receives the results; look at it with {cmd:frame} {it:name}{cmd:: list}. Your data stay as they are. {opt replace} overwrites a frame of that name.{p_end}

{title:Description}

{pstd}
{cmd:tx kwic} answers the question: how is this word used? It lists every match of a word or phrase with the words
before and after it, taken from the original text. Such a list is called a {it:concordance}, or keywords in context.

{title:When to use it}

{pstd}
Use it whenever a count, a keyness score or a topic points to a word, to find out what the word means in your texts. It
needs tokens made with {helpb tx_token:tx token}. To make variables that say which documents contain a word, use
{helpb tx_find:tx find}. To read whole documents, use {helpb tx_view:tx view}. To see which continuations of a phrase
are common, use {helpb tx_plot:tx plot wordtree}.

{title:Options}

{phang}{it:pattern} is a word or a phrase in quotes. {cmd:*} stands for any characters and {cmd:?} for one. It is
lowercased or stemmed as the tokens were; a word with {cmd:*} or {cmd:?} is not stemmed.{p_end}
{phang}{opt tokens(tokens)} is the tokens to search. Required. Tokens made with {opt ngrams()} cannot be searched.{p_end}
{phang}{opt window(#)} is the number of words shown on each side; default 5. Use more when the meaning depends on the
sentences around.{p_end}
{phang}{opt regex} treats the pattern as one regular expression matched against whole tokens (ECMAScript syntax; in
this version {cmd:.} and character classes are reliable for unaccented letters only).{p_end}
{phang}{opt top(#)} is the number of matches shown on screen; default 20. {cmd:top(0)} shows none.{p_end}
{phang}{opt frame(name)} keeps all matches.{p_end}
{phang}{opt replace} overwrites a frame of that name.{p_end}

{pstd}
{it:if} and {it:in} restrict the search to those documents of the data.

{title:How to read the output}

{pstd}
The first line gives the number of matches and of documents with a match. Then each match has a line: the start of the
document identifier, the words before, the match in bold, and the words after. The sides are cut to fit your screen.

{p2colset 5 22 24 2}{...}
{p2col:{it:docid}}the document{p_end}
{p2col:{it:position}}the number of the first matching token within the document{p_end}
{p2col:{it:left}}the text before the match{p_end}
{p2col:{it:keyword}}the match as written in the text{p_end}
{p2col:{it:right}}the text after the match{p_end}
{p2colreset}{...}

{title:A worked example}

{pstd}
The commands under {it:Examples} below tokenise the 60 inaugural addresses (140,567 tokens) and search for
{it:freedom}, with ten words on each side. There are 188 matches in 37 documents; the first ten are shown. The first
three come from Jefferson in 1801, who speaks of freedom of religion, of the press and of the person. Later matches
show other uses, such as {it:inseparable from the enjoyment of freedom} (Adams, 1825). Add {opt frame()} to keep all
188 and read them.

{title:What commonly goes wrong}

{phang}{bf:A form is missed.} {cmd:"freedom"} finds only that word. {cmd:"free*"} finds 406 matches in these speeches,
among them {it:free} and {it:freemen}. Read what a wildcard caught.{p_end}
{phang}{bf:Compounds.} A hyphenated word is one token: {it:freedom-loving} is not a match of {cmd:"freedom"}, but of
{cmd:"freedom*"}.{p_end}
{phang}{bf:A phrase is not found.} If the tokens were made with {opt stopwords()}, a phrase that contains a stop word
cannot be found. Search tokens that keep them.{p_end}
{phang}{bf:The texts changed.} If a text was edited after {cmd:tx token}, the command stops. Make the tokens again.{p_end}

{title:Stored results}

{p 4 4 2}{cmd:r(N_matches)}, {cmd:r(N_docs)}


{title:Examples}

{pstd}Click the commands in turn to run them.{p_end}

{p 8 12 2}{stata "tx webuse inaugural, clear":. tx webuse inaugural, clear}{p_end}
{p 8 12 2}{stata "tx token, name(w) replace":. tx token, name(w) replace}{p_end}
{p 8 12 2}{stata `"tx kwic "freedom", tokens(w) top(10)"':. tx kwic "freedom", tokens(w) top(10)}{p_end}


{title:Also see}

{pstd}
{helpb tx_view:tx view}, {helpb tx_freq:tx freq}, {helpb tx_find:tx find}, {helpb tx_keyness:tx keyness}, {helpb tx_collocations:tx collocations}, {helpb tx_stats:tx stats}, {helpb tx_summarize:tx summarize}, {helpb tx_coherence:tx coherence}; {helpb txtopical:all commands by topic}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
