{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##load:[TX-2.1] Load and prepare text}

{title:Title}

{p 4 8 2}{cmd:tx set} {hline 2} Declare the text variable and the document identifier

{title:Syntax}

{p 8 16 2}{cmd:tx set} {it:textvar}{cmd:,} {opt id(varname)}

{p 8 16 2}{cmd:tx set,} {opt id(varname)}

{p 8 16 2}{cmd:tx set}

{p 8 16 2}{cmd:tx set,} {opt clear}

{title:Description}

{pstd}
One observation is one document. {it:textvar} is a string or {cmd:strL} variable. {opt id()} is a numeric or string
variable that is unique and never missing. The declaration is saved with the dataset. Without arguments,
{cmd:tx set} reports it; {opt clear} removes it.

{pstd}
{cmd:tx token}, {cmd:tx dtm} and {cmd:tx stats} also take a variable name, which is used instead of the
declared one. With several text variables, declare the identifier alone and name the variable each time.
Tokens and matrices remember their variable.

{title:Stored results}

{p2colset 5 22 24 2}{...}
{p2col:{cmd:r(N)}}documents{p_end}
{p2col:{cmd:r(N_empty)}}documents with no text or only white space{p_end}
{p2col:{cmd:r(N_badutf8)}}documents that are not valid UTF-8{p_end}
{p2col:{cmd:r(textvar)}}text variable{p_end}
{p2col:{cmd:r(idvar)}}identifier{p_end}
{p2colreset}{...}


{title:Examples}

{pstd}Click the commands in turn to run them.{p_end}

{p 8 12 2}{stata "tx webuse inaugural, clear":. tx webuse inaugural, clear}{p_end}
{p 8 12 2}{stata "tx set speech, id(docid)":. tx set speech, id(docid)}{p_end}
{p 8 12 2}{stata "tx set":. tx set}{p_end}


{title:Also see}

{pstd}
{helpb tx_webuse:tx webuse}, {helpb tx_import:tx import}, {helpb tx_gleanly:tx gleanly}, {helpb tx_reshape:tx reshape}, {helpb tx_token:tx token}, {helpb tx_dtm:tx dtm}, {helpb tx_export:tx export}, {helpb tx_language:tx language}, {helpb tx_spell:tx spell}, {helpb tx_normalize:tx normalize}, {helpb tx_exercise:tx exercise}; {helpb txtopical:all commands by topic}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
