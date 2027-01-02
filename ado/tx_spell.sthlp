{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##load:[TX-4.1] Load and prepare text}

{pstd}{* txweb}On the web: {browse "https://txcommands.org/reference/spell.html":this command}. Worked examples with results: {browse "https://txcommands.org/annotate.html":Tutorial 22, Lemmas, tagging, names and other languages}.{p_end}

{title:Title}

{p 4 8 2}{cmd:tx spell} {hline 2} Words no English word list knows

{title:Syntax}

{p 8 16 2}{cmd:tx spell} {ifin}{cmd:,} {opt tok:ens(tokens)} {opt frame(name)} [{opt maxc:ount(#)} {opt dist:ance(#)} {opt sug:gestions(#)} {opt replace}]

{title:Names in the syntax}{* txnames}

{phang}{cmd:tokens(tokens)} is the name you gave the tokens with {cmd:tx token, name()}.{p_end}

{phang}{cmd:frame(name)} is a name you choose for a new Stata frame, a second dataset in memory, that receives the results; look at it with {cmd:frame} {it:name}{cmd:: list}. Your data stay as they are. {opt replace} overwrites a frame of that name.{p_end}

{title:Description}

{pstd}
{cmd:tx spell} lists the words of your texts that no English word list knows and proposes the closest listed word for each.
Unknown words are typing errors, names, special terms, or old or foreign words. Nothing is changed in the data.

{title:When to use it}

{pstd}
Use it on texts that people typed or that a computer read from paper, to learn how clean they are, and to collect corrections
for {opt substitute()} in {helpb tx_token:tx token}. It is for English only. Give it tokens that were neither stemmed nor
lemmatised: stems are often not words.

{title:Options}

{pstd}{it:if} and {it:in} restrict the documents whose words are checked, as if the tokens had been made from those observations.

{phang}{opt tok:ens(tokens)} is required: the tokens to check.{p_end}

{phang}{opt frame(name)} is required: the new frame with the results.{p_end}

{phang}{opt maxc:ount(#)} leaves out words met more than # times, which are usually names or terms rather than slips. Default 0,
no limit.{p_end}

{phang}{opt dist:ance(#)} is the largest number of edits between a word and a suggestion, 1 or 2 (the default). An edit is a
letter added, dropped or changed, or two neighbours swapped.{p_end}

{phang}{opt sug:gestions(#)} is the number of suggestions per word, 1 to 20. Default 1.{p_end}

{phang}{opt replace} replaces a frame of that name.{p_end}

{title:How to read the output}

{pstd}
A line reports how many words are not listed, out of how many different words. The frame is sorted by how often the words
occur and has these variables:

{p2colset 5 22 24 2}{...}
{p2col:{it:word}}the word that is not listed, in lower case{p_end}
{p2col:{it:count}}how often it occurs{p_end}
{p2col:{it:rank}}1 for the first suggestion, 2 for the second, and so on; one row per suggestion{p_end}
{p2col:{it:suggestion}}the proposed word; empty if none is close enough{p_end}
{p2col:{it:distance}}edits between the two; missing if there is no suggestion{p_end}
{p2colreset}{...}

{title:A worked example}

{pstd}
The commands under {it:Examples} below check the inaugural addresses, which are carefully written. Of 9,563 different words,
129 with at most two uses are not listed. Among them are {it:cometh} (an old form; suggested {it:comet}),
{it:ratifications} (a plural the lists lack) and {it:afte} (suggested {it:after}). Only reading the passage tells whether a
word is a real slip; find it with {helpb tx_kwic:tx kwic}.

{title:What commonly goes wrong}

{phang}{bf:Names are flagged.} The lists know few names. A suggestion for a name is usually nonsense.{p_end}

{phang}{bf:Suggestions are accepted unread.} The closest word is not always the one meant. Read before you replace.{p_end}

{phang}{bf:Errors that make words.} {it:form} typed for {it:from} is listed and so is not reported.{p_end}

{phang}{bf:Skipped words.} Words with digits or with letters other than a to z, such as accented ones, are not checked.{p_end}

{title:Technical details}

{pstd}
The lists are SCOWL (American, British and Canadian words up to size 60) and WordNet. Possessives ({it:nation's}) and
hyphenated words whose parts are all listed count as known. Among equally close suggestions the one more frequent in your
texts, then the commoner word of the language, comes first.

{title:Stored results}

{p 4 4 2}{cmd:r(N_unknown)}, words not listed, and {cmd:r(N_types)}, different words checked or skipped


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
