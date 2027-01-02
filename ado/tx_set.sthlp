{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##load:[TX-4.1] Load and prepare text}

{pstd}{* txweb}On the web: {browse "https://txcommands.org/reference/set.html":this command}. Worked examples with results: {browse "https://txcommands.org/tutorial-your-texts.html":Tutorial 2, Bring in your own texts}; {browse "https://txcommands.org/tutorial-first-session.html":Tutorial 1, Your first session}.{p_end}

{title:Title}

{p 4 8 2}{cmd:tx set} {hline 2} Declare the text variable and the document identifier

{title:Syntax}

{p 8 16 2}{cmd:tx set} {it:textvar}{cmd:,} {opt id(varname)}

{p 8 16 2}{cmd:tx set,} {opt id(varname)}

{p 8 16 2}{cmd:tx set}

{p 8 16 2}{cmd:tx set,} {opt clear}

{title:Description}

{pstd}
{cmd:tx set} tells {cmd:tx} which variable holds your texts and which variable tells the documents apart. One observation is
one document. {it:textvar} is a string or {cmd:strL} variable (a {cmd:strL} can hold very long texts). {opt id()} is a
numeric or string variable that is unique and never missing. Do this once; most other {cmd:tx} commands need it. It is like
{cmd:xtset} for panel data.

{pstd}
Alone, {cmd:tx set} reports what is declared. The declaration is saved with the dataset.

{title:When to use it}

{pstd}
Use it after you have loaded or imported your own texts. {helpb tx_webuse:tx webuse} and {helpb tx_gleanly:tx gleanly}
declare the variables for you. {cmd:tx token}, {cmd:tx dtm} and {cmd:tx stats} also take a variable name, which is used
instead of the declared one. With several text variables, declare the identifier alone and name the variable each time.
Tokens and matrices remember their variable.

{title:Options}

{phang}{opt id(varname)} is the variable that identifies the documents. It is required when you declare a text variable.
Given alone, it declares the identifier only.{p_end}

{phang}{opt clear} removes the declaration. Your data stay. It takes no variable and no {opt id()}.{p_end}

{title:How to read the output}

{pstd}
The output names the text variable and the identifier and counts the documents. {it:blank} is the number of documents with
no text or only white space. A note appears if some texts are not valid UTF-8; see {help unicode translate}.

{title:A worked example}

{pstd}
The commands under {it:Examples} below load the inaugural addresses and declare the variable {it:speech} as the text and
{it:docid} as the identifier. There are 60 documents and none is blank. {cmd:tx webuse} had already declared them, so here
the command only shows how it is done. The last command reports the declaration.

{title:What commonly goes wrong}

{phang}{bf:The identifier is not unique.} {cmd:tx set} stops if {opt id()} has duplicate or missing values. If you have no
suitable variable, type {cmd:generate long id = _n} and use that.{p_end}

{phang}{bf:The text is not a string.} A numeric variable, or one that only shows value labels, cannot be the text. Use
{helpb decode} first.{p_end}

{phang}{bf:Renamed or dropped variables.} The declaration stores the names. After renaming, run {cmd:tx set} again.{p_end}

{title:Stored results}

{p2colset 5 22 24 2}{...}
{p2col:{cmd:r(N)}}documents{p_end}
{p2col:{cmd:r(N_empty)}}documents with no text or only white space{p_end}
{p2col:{cmd:r(N_badutf8)}}documents that are not valid UTF-8{p_end}
{p2col:{cmd:r(textvar)}}text variable{p_end}
{p2col:{cmd:r(idvar)}}identifier{p_end}
{p2colreset}{...}

{pstd}
When the identifier alone is declared, only {cmd:r(idvar)} is stored.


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
