{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##load:[TX-4.1] Load and prepare text}

{title:Title}

{p 4 8 2}{cmd:tx exercise} {hline 2} Language exercises from a text: cloze, C-test, jumbled words

{title:Syntax}

{p 8 16 2}{cmd:tx exercise} [{it:textvar}] {ifin}{cmd:,} {opt gen:erate(newvar)} [{opt type(cloze|ctest|jumble)} {opt ev:ery(#)} {opt off:set(#)} {opt key(newvar)} {opt gap(string)} {opt seed(#)} {opt replace}]

{p2colset 5 30 32 2}{...}
{p2col:{opt gen:erate(newvar)}}the exercise{p_end}
{p2col:{opt type()}}{cmd:cloze} (default): whole words are left out; {cmd:ctest}: the second half of words is left out;
{cmd:jumble}: the letters inside words are mixed up{p_end}
{p2col:{opt ev:ery(#)}}every #th word; default 5 for cloze, 2 for a C-test, 1 for jumbled words{p_end}
{p2col:{opt off:set(#)}}words passed over before counting starts; default 0{p_end}
{p2col:{opt key(newvar)}}the words that were taken out, numbered{p_end}
{p2col:{opt gap(string)}}what stands for a word in a cloze test; default seven underscores{p_end}
{p2col:{opt seed(#)}}for jumbled words; default 1{p_end}
{p2col:{opt replace}}replace the variables{p_end}
{p2colreset}{...}

{title:Description}

{pstd}
In a cloze test and a C-test the first and the last sentence stay whole, so that the reader has a frame, and words are
counted from the second sentence on. A text of one or two sentences gets gaps throughout. A C-test does not count words
of one letter, and of a word with an odd number of letters the larger half is deleted. A jumbled word keeps its first
and last letter; words of fewer than four letters stay as they are. The exercises are those of the functions
{it:clozeDelete}, {it:cTest} and {it:jumbleWords} of the R package {it:koRpus}; which sentences and words are counted
may differ.

{title:Stored results}

{p 4 4 2}{cmd:r(N_gaps)} gaps made or words jumbled


{title:Examples}

{pstd}Click the commands in turn to run them.{p_end}

{p 8 12 2}{stata "tx webuse inaugural, clear":. tx webuse inaugural, clear}{p_end}
{p 8 12 2}{stata "tx exercise, type(ctest) generate(test) key(answers) replace":. tx exercise, type(ctest) generate(test) key(answers) replace}{p_end}
{p 8 12 2}{stata "list answers in 1":. list answers in 1}{p_end}


{title:Also see}

{pstd}
{helpb tx_webuse:tx webuse}, {helpb tx_import:tx import}, {helpb tx_gleanly:tx gleanly}, {helpb tx_set:tx set}, {helpb tx_reshape:tx reshape}, {helpb tx_token:tx token}, {helpb tx_dtm:tx dtm}, {helpb tx_export:tx export}, {helpb tx_language:tx language}, {helpb tx_spell:tx spell}, {helpb tx_normalize:tx normalize}; {helpb txtopical:all commands by topic}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
