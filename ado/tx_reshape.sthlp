{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##load:[TX-4.1] Load and prepare text}

{pstd}{* txweb}On the web: {browse "https://txcommands.org/reference/reshape.html":this command}. Worked examples with results: {browse "https://txcommands.org/tutorial-your-texts.html":Tutorial 2, Bring in your own texts}; {browse "https://txcommands.org/tutorial-topics-over-time.html":Tutorial 14, More on topic models}.{p_end}

{title:Title}

{p 4 8 2}{cmd:tx reshape} {hline 2} One observation per sentence, paragraph or chunk

{title:Syntax}

{p 8 16 2}{cmd:tx reshape} [{it:textvar}] {ifin}{cmd:,} {opt unit(unit)} {opt frame(name)} [{opt size(#)} {opt over:lap(#)} {opt replace}]

{p 8 16 2}{cmd:tx reshape} [{it:textvar}] {ifin}{cmd:,} {opt by(varlist)} {opt frame(name)} [{opt replace}]

{title:Names in the syntax}{* txnames}

{phang}{cmd:frame(name)} is a name you choose for a new Stata frame, a second dataset in memory, that receives the results; look at it with {cmd:frame} {it:name}{cmd:: list}. Your data stay as they are. {opt replace} overwrites a frame of that name.{p_end}

{title:Description}

{pstd}
{cmd:tx reshape} changes what counts as one document. With {opt unit()} it makes a new frame with one observation for every
sentence, paragraph or chunk (a piece of a fixed number of words) of every document. With {opt by()} it goes the other way
and joins documents into one per group. The data in memory are not changed. The new frame is already {helpb tx set}, so
other commands work on it at once.

{title:When to use it}

{pstd}
Split documents when they are long and speak of many things, for example speeches or interviews: topic models, sentiment
and reading of examples often work better on paragraphs or chunks than on whole documents. Join documents when you have
many very short ones and want one text per person, party or month. If you only want to see a word in its sentence, use
{helpb tx_kwic:tx kwic}. This command is not Stata's {helpb reshape}.

{title:Options}

{phang}{opt unit(unit)} says how to split: {cmd:sentence}, {cmd:paragraph} (separated by blank lines) or {cmd:chunk}.{p_end}

{phang}{opt by(varlist)} says how to join: one observation per combination of these variables. Give either {opt unit()} or
{opt by()}.{p_end}

{phang}{opt frame(name)} is the new frame. It is required and cannot be the current one.{p_end}

{phang}{opt size(#)} is the number of words in a chunk. It is required with {cmd:unit(chunk)} and not allowed otherwise.{p_end}

{phang}{opt over:lap(#)} is the number of words that a chunk repeats from the one before, so that a thought cut in two is
whole in one of them. Default 0; it must be below {opt size()}.{p_end}

{phang}{opt replace} replaces a frame of that name.{p_end}

{title:How to read the output}

{pstd}
A line says how many parts or groups the frame has and from how many documents. Look at it with
{cmd:frame} {it:name}{cmd:: list} or switch to it with {cmd:frame change} {it:name}.

{pstd}
With {opt unit()}, the frame keeps all your variables, the text variable now holding just the part, and adds {it:part} (1,
2, ... within the document) and {it:unit}, which identifies the part, such as {it:1789-Washington.2}. Documents without
words have no part.

{pstd}
With {opt by()}, the frame holds {it:unit}, the {opt by()} variables, {it:n_docs} (how many documents were joined) and the
text: the texts of the documents in their order, separated by a blank line. Observations with no text or a missing group are
left out.

{title:A worked example}

{pstd}
The commands under {it:Examples} below split the 60 inaugural addresses into sentences. The frame {it:s} has 5,451
observations and seven variables: the five you had, plus {it:part} and {it:unit}. The first sentence of Washington's
address of 1789 is its greeting, which ends in a colon and stands on its own because a blank line follows. The same data
give 1,850 paragraphs, or 1,770 chunks with {cmd:size(100) overlap(20)}.

{pstd}
To go back to one observation per document, use {helpb collapse} on results from the parts, by the identifier.

{title:What commonly goes wrong}

{phang}{bf:No blank lines.} Paragraphs are found only where the text has blank lines. Without them {cmd:unit(paragraph)}
gives back whole documents.{p_end}

{phang}{bf:Splitting twice.} The command stops if the data already have a variable named {it:part} or {it:unit}. Start from
the original documents.{p_end}

{phang}{bf:Parts are not independent.} Sentences of one speech resemble each other. Account for this in models, for example
by clustering standard errors on the document.{p_end}

{phang}{bf:Overlap counted twice.} With {opt overlap()} some words appear in two chunks. Do not count words in such a
frame.{p_end}

{title:Technical details}

{pstd}
Sentences end at a full stop, question mark, exclamation mark or ellipsis followed by a space and a capital, digit or
opening quote or bracket, except after common abbreviations and initials, and at blank lines. Chunks are measured in words and
numbers; punctuation does not count but is kept. The last chunk of a document may be shorter than {opt size()}.

{title:Stored results}

{p 4 4 2}{cmd:r(N)}, the parts or groups, and {cmd:r(N_docs)}, the documents they come from


{title:Examples}

{pstd}Click the commands in turn to run them.{p_end}

{p 8 12 2}{stata "tx webuse inaugural, clear":. tx webuse inaugural, clear}{p_end}
{p 8 12 2}{stata "tx reshape, unit(sentence) frame(s) replace":. tx reshape, unit(sentence) frame(s) replace}{p_end}
{p 8 12 2}{stata "frame s: describe":. frame s: describe}{p_end}


{title:Also see}

{pstd}
{helpb tx_webuse:tx webuse}, {helpb tx_import:tx import}, {helpb tx_gleanly:tx gleanly}, {helpb tx_set:tx set}, {helpb tx_token:tx token}, {helpb tx_dtm:tx dtm}, {helpb tx_export:tx export}, {helpb tx_language:tx language}, {helpb tx_spell:tx spell}, {helpb tx_normalize:tx normalize}, {helpb tx_exercise:tx exercise}; {helpb txtopical:all commands by topic}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
