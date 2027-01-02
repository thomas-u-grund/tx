{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##describe:[TX-4.2] Describe}

{title:Title}

{p 4 8 2}{cmd:tx kwic} {hline 2} Keywords in context

{title:Syntax}

{p 8 16 2}{cmd:tx kwic} {cmd:"}{it:pattern}{cmd:"} {ifin}{cmd:,} {opt tok:ens(tokens)} [{opt w:indow(#)} {opt reg:ex} {opt n(#)} {opt frame(name)} {opt replace}]

{title:Names in the syntax}{* txnames}

{phang}{cmd:tokens(tokens)} is the name you gave the tokens with {cmd:tx token, name()}.{p_end}

{phang}{cmd:frame(name)} is a name you choose for a new Stata frame, a second dataset in memory, that receives the results; look at it with {cmd:frame} {it:name}{cmd:: list}. Your data stay as they are. {opt replace} overwrites a frame of that name.{p_end}

{title:Description}

{pstd}
Shows each match with {opt window()} words (default 5) on either side, in the original text. The pattern is a
word or a phrase; {cmd:*} stands for any characters and {cmd:?} for one. It is lowercased or stemmed as the
tokens were. With {opt regex} it is one regular expression matched against whole tokens (ECMAScript syntax; in
this version {cmd:.} and character classes are reliable for unaccented letters only). Tokens made with
{opt ngrams()} cannot be searched. {opt frame()} keeps {it:docid position left keyword right}.

{title:Stored results}

{p 4 4 2}{cmd:r(N_matches)}, {cmd:r(N_docs)}


{title:Examples}

{pstd}Click the commands in turn to run them.{p_end}

{p 8 12 2}{stata "tx webuse inaugural, clear":. tx webuse inaugural, clear}{p_end}
{p 8 12 2}{stata "tx token, name(w) replace":. tx token, name(w) replace}{p_end}
{p 8 12 2}{stata `"tx kwic "freedom", tokens(w) n(10)"':. tx kwic "freedom", tokens(w) n(10)}{p_end}


{title:Also see}

{pstd}
{helpb tx_view:tx view}, {helpb tx_freq:tx freq}, {helpb tx_find:tx find}, {helpb tx_keyness:tx keyness}, {helpb tx_collocations:tx collocations}, {helpb tx_stats:tx stats}, {helpb tx_summarize:tx summarize}, {helpb tx_coherence:tx coherence}; {helpb txtopical:all commands by topic}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
