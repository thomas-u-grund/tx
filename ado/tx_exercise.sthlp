{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##load:[TX-4.1] Load and prepare text}

{pstd}{* txweb}On the web: {browse "https://txcommands.org/reference/exercise.html":this command}. Worked examples with results: {browse "https://txcommands.org/tutorial-exercises.html":Tutorial 24, Language exercises}.{p_end}

{title:Title}

{p 4 8 2}{cmd:tx exercise} {hline 2} Language exercises from a text: cloze, C-test, jumbled words

{title:Syntax}

{p 8 16 2}{cmd:tx exercise} [{it:textvar}] {ifin}{cmd:,} {opt gen:erate(newvar)} [{opt type(cloze|ctest|jumble)} {opt ev:ery(#)} {opt off:set(#)} {opt key(newvar)} {opt gap(string)} {opt seed(#)} {opt replace}]

{title:Description}

{pstd}
{cmd:tx exercise} makes language exercises from your texts, for teaching or for testing reading ability. A {it:cloze test}
leaves out whole words, a {it:C-test} leaves out the second half of words, and {it:jumbled words} have the letters inside them
mixed up. The exercise goes into a new variable; the text stays as it is.

{title:When to use it}

{pstd}
Use it when you need many exercises from real texts. For research on proficiency, choose and check the texts yourself: the
command only makes the gaps. To measure how hard a text is to read, use {helpb tx_stats:tx stats}.

{title:Options}

{phang}{opt gen:erate(newvar)} is required: the variable with the exercise.{p_end}

{phang}{opt type(cloze|ctest|jumble)} chooses the exercise. {cmd:cloze} (default): whole words are left out. {cmd:ctest}: the
second half of words is left out. {cmd:jumble}: the letters inside words are mixed up.{p_end}

{phang}{opt ev:ery(#)} works on every #th word. The default is 5 for cloze, 2 for a C-test and 1 for jumbled words. A larger
number makes the exercise easier.{p_end}

{phang}{opt off:set(#)} passes over # words before counting starts; default 0. Use it to make a second version with other gaps.
It applies to cloze tests and C-tests.{p_end}

{phang}{opt key(newvar)} stores the words that were taken out, numbered, for marking. Not with {cmd:jumble}.{p_end}

{phang}{opt gap(string)} is what stands for a word in a cloze test; default seven underscores. Only with cloze.{p_end}

{phang}{opt seed(#)} sets the random numbers for jumbled words, so that you get the same exercise again; default 1. Your own
random-number state is not changed.{p_end}

{phang}{opt replace} replaces existing variables.{p_end}

{pstd}Without {it:textvar}, the variable declared by {helpb tx_set:tx set} is used.

{title:How to read the output}

{pstd}
A line gives the number of gaps made, or of words jumbled, in all documents together. The exercise is in the new variable,
one per document. The key reads "1 the; 2 hand; 3 summoned", in the order of the gaps.

{title:A worked example}

{pstd}
The commands under {it:Examples} below make C-tests from all 60 inaugural addresses, 66,478 gaps. In Washington's address of
1789 the first sentence stays whole and the second starts "On t__ one ha__, I was summ____ by m_ Country". Its key begins
"1 the; 2 hand; 3 summoned; 4 my". A cloze test of the same texts has 27,193 gaps, and jumbling changes words such as
{it:summoned}. Whole speeches are long for a test: cut them first with {helpb tx_reshape:tx reshape} and {cmd:unit(paragraph)}.

{title:What commonly goes wrong}

{phang}{bf:Texts too long.} A test of a whole speech has thousands of gaps. Use paragraphs or chunks.{p_end}

{phang}{bf:Odd gaps.} Every word counts, names included; letters that follow a number, as in {it:14th}, do not. A hyphenated word
counts as one. Read the exercise before you give it to anyone.{p_end}

{phang}{bf:Several right answers.} In a cloze test another word can fit the gap. Decide in advance how you mark.{p_end}

{title:Technical details}

{pstd}
In a cloze test and a C-test the first and the last sentence stay whole when there are more than two, so that the reader has a
frame, and words are counted from the second sentence on. A text of one or two sentences gets gaps throughout. A sentence
ends here at a full stop, question or exclamation mark followed by a space; the full stop of {it:Mr.}, {it:Mrs.}, {it:Ms.}, {it:Dr.}, {it:Prof.} and {it:St.} does not count. A C-test
does not count words of one letter, and of a word with an odd number of letters the larger half is deleted. A jumbled word
keeps its first and last letter; words of fewer than four letters stay as they are, and jumbling covers the whole text. The
exercises are those of the functions {it:clozeDelete}, {it:cTest} and {it:jumbleWords} of the R package {it:koRpus}; which
sentences and words are counted may differ.

{title:Stored results}

{p 4 4 2}{cmd:r(N_gaps)} gaps made or words jumbled


{title:Examples}

{pstd}Click the commands in turn to run them.{p_end}

{p 8 12 2}{stata "tx webuse inaugural, clear":. tx webuse inaugural, clear}{p_end}
{p 8 12 2}{stata "tx reshape, unit(paragraph) frame(parts) replace":. tx reshape, unit(paragraph) frame(parts) replace}{p_end}
{p 8 12 2}{stata "frame parts: tx exercise speech in 2, type(ctest) generate(test) key(answers)":. frame parts: tx exercise speech in 2, type(ctest) generate(test) key(answers)}{p_end}
{p 8 12 2}{stata "frame parts: list test answers in 2":. frame parts: list test answers in 2}{p_end}


{title:Also see}

{pstd}
{helpb tx_webuse:tx webuse}, {helpb tx_import:tx import}, {helpb tx_gleanly:tx gleanly}, {helpb tx_set:tx set}, {helpb tx_reshape:tx reshape}, {helpb tx_token:tx token}, {helpb tx_dtm:tx dtm}, {helpb tx_export:tx export}, {helpb tx_language:tx language}, {helpb tx_spell:tx spell}, {helpb tx_normalize:tx normalize}; {helpb txtopical:all commands by topic}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
