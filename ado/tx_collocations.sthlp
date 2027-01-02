{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##describe:[TX-4.2] Describe}

{pstd}{* txweb}On the web: {browse "https://txcommands.org/reference/collocations.html":this command}. Worked examples with results: {browse "https://txcommands.org/tutorial-kwic.html":Tutorial 9, Words and phrases in context}.{p_end}

{title:Title}

{p 4 8 2}{cmd:tx collocations} {hline 2} Words that belong together

{title:Syntax}

{p 8 16 2}{cmd:tx collocations} {ifin}{cmd:,} {opt tok:ens(tokens)} [{opt minc:ount(#)} {opt top(#)} {opt frame(name)} {opt replace}]

{title:Names in the syntax}{* txnames}

{phang}{cmd:tokens(tokens)} is the name you gave the tokens with {cmd:tx token, name()}.{p_end}

{phang}{cmd:frame(name)} is a name you choose for a new Stata frame, a second dataset in memory, that receives the results; look at it with {cmd:frame} {it:name}{cmd:: list}. Your data stay as they are. {opt replace} overwrites a frame of that name.{p_end}

{title:Description}

{pstd}
{cmd:tx collocations} answers the question: which words belong together? It lists pairs of adjacent words, within
sentences, seen at least {opt mincount()} times, and measures how much more often the two stand together than you would
expect if words were placed independently. Such pairs are called {it:collocations}: {it:United States},
{it:those who}.

{title:When to use it}

{pstd}
Use it early, to find names and fixed expressions that should count as one unit, and to learn the set phrases of a kind
of speech. It looks at pairs of neighbours only. For what follows a longer phrase, use
{helpb tx_plot:tx plot wordtree}; for keyword phrases, {helpb tx_summarize:tx summarize, keywords}; for words that occur
in the same documents, {helpb tx_network:tx network}.

{title:Options}

{pstd}{it:if} and {it:in} restrict the documents in which pairs are counted, as if the tokens had been made from those observations.

{phang}{opt tokens(tokens)} is the tokens to use. Required. They must be made without {opt ngrams()}.{p_end}
{phang}{opt mincount(#)} is the fewest times a pair must occur; default 5. Raise it in large collections, lower it in
small ones.{p_end}
{phang}{opt top(#)} is the number of pairs shown; default 20.{p_end}
{phang}{opt frame(name)} keeps all pairs that occur often enough.{p_end}
{phang}{opt replace} overwrites a frame of that name.{p_end}

{title:How to read the output}

{pstd}
The pairs are ordered by {it:z}, largest first.

{p2colset 5 22 24 2}{...}
{p2col:{it:term}}the two words{p_end}
{p2col:{it:count}}how often they stand together{p_end}
{p2col:{it:lambda}}how strongly the second word is tied to the first (a log odds ratio); 0 means not at all{p_end}
{p2col:{it:z}}{it:lambda} divided by its standard error: how sure we can be that {it:lambda} is not 0{p_end}
{p2col:{it:pmi}}how many times more often than expected, on a scale of powers of 2: 1 is twice, 3 is eight times{p_end}
{p2col:{it:g2}}the likelihood ratio statistic{p_end}
{p2col:{it:phi}}the correlation between having the first word in first place and the second in second place, -1 to 1{p_end}
{p2col:{it:dpforward}}how much the first word raises the chance that the second follows{p_end}
{p2col:{it:dpbackward}}how much the second word raises the chance that the first came before{p_end}
{p2colreset}{...}

{pstd}
{it:dpforward} and {it:dpbackward} are not shown on screen, where there is no room for them; they are in the results of {opt frame()}.

{pstd}
Use {it:z} to leave out chance pairs, and {it:phi} or {it:pmi} to see which of the rest are most tightly bound.

{title:A worked example}

{pstd}
The commands under {it:Examples} below list pairs in the 60 inaugural addresses that occur at least 20 times; there
are 510. First is {it:of the} (1,788 times), which is frequent grammar and little else; {it:it is}, {it:has been} and
{it:have been} follow. {it:united states}, 165 times, is a name: its {it:phi} of 0.61 is by far the highest on the list.
Its {it:dpforward} (0.78) is larger than its {it:dpbackward} (0.48): after {it:united}, {it:states} is very likely,
while {it:states} is often preceded by something else. {it:let us} (101 times) shows the same pattern.

{pstd}
The pairs can be joined into one token with the {opt phrases()} option of {helpb tx token}: put the ones you want in
a file, one per line.

{title:What commonly goes wrong}

{phang}{bf:Grammar at the top.} Tokens with stop words give pairs such as {it:of the}. Tokens made with
{opt stopwords()} show pairs of content words, but only pairs that were neighbours in the text.{p_end}
{phang}{bf:Rare pairs look strong.} {it:pmi} favours rare pairs. Keep {opt mincount()} high enough.{p_end}
{phang}{bf:One document repeats itself.} A phrase said many times in one speech can rank high. Check with
{helpb tx_kwic:tx kwic}.{p_end}
{phang}{bf:No pair is frequent enough.} The command says so; lower {opt mincount()}.{p_end}

{title:Technical details}

{pstd}
{it:lambda} is the log odds ratio of the second word following the first, with 0.5 added to each cell, and {it:z} is
{it:lambda} divided by its standard error, as in {cmd:textstat_collocations()} of the R package
{it:quanteda.textstats}. {it:pmi} is the log (base 2) of the observed over the expected count, and {it:g2} the
likelihood ratio statistic.

{pstd}
{it:phi} and the measures above are the same whichever word you start from. Delta P (Ellis 2006; Gries 2013) is not.
{it:dpforward} is the share of pairs beginning with the first word that go on to the second, minus that share among all
other pairs. {it:dpbackward} is the same the other way round. In {it:of course}, {it:course} tells more about {it:of}
than {it:of} about {it:course}.

{title:Stored results}

{p 4 4 2}{cmd:r(N_collocations)}: the number of pairs seen at least {opt mincount()} times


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
