{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##load:[TX-4.1] Load and prepare text}

{title:Title}

{p 4 8 2}{cmd:tx reshape} {hline 2} One observation per sentence, paragraph or chunk

{title:Syntax}

{p 8 16 2}{cmd:tx reshape} [{it:textvar}] {ifin}{cmd:,} {opt unit(unit)} {opt frame(name)} [{opt size(#)} {opt over:lap(#)} {opt replace}]

{p2colset 5 30 32 2}{...}
{p2col:{opt unit(unit)}}{cmd:sentence}, {cmd:paragraph} (separated by blank lines) or {cmd:chunk}{p_end}
{p2col:{opt frame(name)}}the new frame{p_end}
{p2col:{opt size(#)}}words in a chunk{p_end}
{p2col:{opt over:lap(#)}}words that a chunk repeats from the one before; default 0{p_end}
{p2col:{opt replace}}replace the frame{p_end}
{p2colreset}{...}

{p 8 16 2}{cmd:tx reshape} [{it:textvar}] {ifin}{cmd:,} {opt by(varlist)} {opt frame(name)} [{opt replace}]

{title:Names in the syntax}{* txnames}

{phang}{cmd:frame(name)} is a name you choose for a new Stata frame, a second dataset in memory, that receives the results; look at it with {cmd:frame} {it:name}{cmd:: list}. Your data stay as they are. {opt replace} overwrites a frame of that name.{p_end}

{title:Description}

{pstd}
Makes a frame with one observation for every part of every document. It keeps all variables, the text variable
holding just the part, and adds {it:part} (1, 2, ... within the document) and {it:unit}, which identifies the part.
The frame is already {helpb tx set}, so other commands work on it at once. The data in memory are not changed.

{pstd}
Sentences end at a full stop, question or exclamation mark followed by a capital, digit or quote, except after common
abbreviations and initials, and at blank lines. The last chunk of a document may be shorter than {opt size()}.
Documents without words have no part.

{pstd}
To go back to one observation per document, use {helpb collapse} on the results, by the identifier.

{pstd}
{opt by(varlist)} goes the other way: one observation per combination of the variables given, whose text is the
texts of its documents in their order, separated by a blank line. The frame holds {it:unit}, those variables,
{it:n_docs} and the text. Observations with no text or a missing group are left out.

{title:Stored results}

{p 4 4 2}{cmd:r(N)}, {cmd:r(N_docs)}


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
