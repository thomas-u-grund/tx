{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##load:[TX-4.1] Load and prepare text}

{pstd}{* txweb}On the web: {browse "https://txcommands.org/reference/webuse.html":this command}. Worked examples with results: {browse "https://txcommands.org/tutorial-first-session.html":Tutorial 1, Your first session}.{p_end}

{title:Title}

{p 4 8 2}{cmd:tx webuse} {hline 2} Load an example dataset

{title:Syntax}

{p 8 16 2}{cmd:tx webuse}

{p 8 16 2}{cmd:tx webuse} {it:name} [{cmd:,} {opt clear}]

{p 8 16 2}{cmd:tx webuse set} [{it:url} | {it:folder}]

{title:Description}

{pstd}
{cmd:tx webuse} gives you texts to practise on before you use your own. Alone, it lists the example datasets. With a name it
loads one, with the text variable and the identifier already declared ({helpb tx set}), so that {helpb tx token} works at
once. All examples in these help files start this way.

{p2colset 5 22 24 2}{...}
{p2col:{it:inaugural}}US presidents' inaugural addresses, one per speech (public domain){p_end}
{p2col:{it:reviews}}15 invented product reviews with star ratings{p_end}
{p2col:{it:comments}}invented comments to a council, some copied from a form letter{p_end}
{p2col:{it:messages}}2,000 invented customer messages, marked as complaint or not{p_end}
{p2col:{it:residents}}invented comments of residents on four subjects{p_end}
{p2col:{it:statements}}invented claims of actors in an energy debate (for {helpb tx discourse}){p_end}
{p2col:{it:housing}}31,166 contributions in the UK Parliament (Commons and Lords) that mention housing, 2019 to 2026; large (about 100 MB of data in memory){p_end}
{p2col:{it:housing_sample}}a fixed random 3,000 of them, for trying things out{p_end}
{p2colreset}{...}

{pstd}
In {it:housing} and {it:housing_sample} the text is {cmd:text} and the document identifier {cmd:doc}; use {cmd:keep if kind == 1}
for anything about speakers or parties, and see {cmd:notes}. The invented datasets are made up for teaching. Do not draw
conclusions about the world from them.

{pstd}
{it:housing} and {it:housing_sample}: contains Parliamentary information licensed under the
{browse "https://www.parliament.uk/site-information/copyright-parliament/open-parliament-licence/":Open Parliament Licence v3.0}.
The licence does not cover personal data, and using it does not mean that Parliament endorses your work.

{title:Options}

{phang}{opt clear} replaces the data in memory. Without it, {cmd:tx webuse} stops if your data have changes you have not saved.{p_end}

{phang}{cmd:tx webuse set} [{it:url} | {it:folder}] fetches the examples from a web address or a folder of your own, for
example in a class without internet access. The setting lasts until you close Stata. Without an argument it goes back to
the default.{p_end}

{title:A worked example}

{pstd}
The commands under {it:Examples} below first print the list of datasets. Then they load the inaugural addresses: 60
observations and 5 variables, namely {it:docid} (year and name), {it:year}, {it:president}, {it:party} and {it:speech},
the text. Type {cmd:describe} to see them and {cmd:tx set} to see that the text is already declared.

{title:Technical details}

{pstd}
The datasets are in the folder {cmd:txdata} of the {cmd:tx} repository. {cmd:tx webuse} takes the installed copy (see
{helpb tx_install:tx install}) and, without one, downloads it from there.

{title:Stored results}

{pstd}Without a name: {cmd:r(names)}, the names of the datasets.


{title:Examples}

{pstd}Click the commands in turn to run them.{p_end}

{p 8 12 2}{stata "tx webuse":. tx webuse}{p_end}
{p 8 12 2}{stata "tx webuse inaugural, clear":. tx webuse inaugural, clear}{p_end}


{title:Also see}

{pstd}
{helpb tx_import:tx import}, {helpb tx_gleanly:tx gleanly}, {helpb tx_set:tx set}, {helpb tx_reshape:tx reshape}, {helpb tx_token:tx token}, {helpb tx_dtm:tx dtm}, {helpb tx_export:tx export}, {helpb tx_language:tx language}, {helpb tx_spell:tx spell}, {helpb tx_normalize:tx normalize}, {helpb tx_exercise:tx exercise}; {helpb txtopical:all commands by topic}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
