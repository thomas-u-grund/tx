{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##load:[TX-4.1] Load and prepare text}

{title:Title}

{p 4 8 2}{cmd:tx webuse} {hline 2} Load an example dataset

{title:Syntax}

{p 8 16 2}{cmd:tx webuse}

{p 8 16 2}{cmd:tx webuse} {it:name} [{cmd:,} {opt clear}]

{p 8 16 2}{cmd:tx webuse set} [{it:url} | {it:folder}]

{title:Description}

{pstd}
Alone, {cmd:tx webuse} lists the example datasets. With a name it loads one, with the text variable and the identifier
already declared ({helpb tx set}), so that {helpb tx token} works at once.

{p2colset 5 22 24 2}{...}
{p2col:{it:inaugural}}US presidents' inaugural addresses (public domain){p_end}
{p2col:{it:reviews}}invented product reviews with star ratings{p_end}
{p2col:{it:comments}}invented comments to a council, some copied from a form letter{p_end}
{p2col:{it:messages}}invented customer messages, marked as complaint or not{p_end}
{p2col:{it:residents}}invented comments of residents on four subjects{p_end}
{p2col:{it:statements}}invented claims of actors in an energy debate (for {helpb tx discourse}){p_end}
{p2col:{it:housing}}31,166 contributions in the UK Parliament (Commons and Lords) that mention housing, 2019 to 2026; large (about 100 MB of data in memory){p_end}
{p2col:{it:housing_sample}}a fixed random 3,000 of them, for trying things out{p_end}
{p2colreset}{...}

{pstd}
The datasets are in the folder {cmd:txdata} of the {cmd:tx} repository. {cmd:tx webuse} takes the installed copy (see {helpb tx_install:tx install}) and,
without one, downloads it from there. In {it:housing} and {it:housing_sample} the text is
{cmd:text} and the document identifier {cmd:doc}; use {cmd:keep if kind == 1} for anything about speakers or parties, and see
{cmd:notes}.

{pstd}
{it:housing} and {it:housing_sample}: contains Parliamentary information licensed under the
{browse "https://www.parliament.uk/site-information/copyright-parliament/open-parliament-licence/":Open Parliament Licence v3.0}.
The licence does not cover personal data, and using it does not mean that Parliament endorses your work. {cmd:tx webuse set} fetches them from a web
address or a folder of your own; without an argument it goes back to the default.


{title:Stored results}

{p 4 4 2}With a dataset name: {cmd:r(N)} and {cmd:r(filename)}


{title:Examples}

{pstd}Click the commands in turn to run them.{p_end}

{p 8 12 2}{stata "tx webuse":. tx webuse}{p_end}
{p 8 12 2}{stata "tx webuse inaugural, clear":. tx webuse inaugural, clear}{p_end}


{title:Also see}

{pstd}
{helpb tx_import:tx import}, {helpb tx_gleanly:tx gleanly}, {helpb tx_set:tx set}, {helpb tx_reshape:tx reshape}, {helpb tx_token:tx token}, {helpb tx_dtm:tx dtm}, {helpb tx_export:tx export}, {helpb tx_language:tx language}, {helpb tx_spell:tx spell}, {helpb tx_normalize:tx normalize}, {helpb tx_exercise:tx exercise}; {helpb txtopical:all commands by topic}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
