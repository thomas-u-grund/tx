{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##vectors:[TX-2.6] Word vectors and networks}

{title:Title}

{p 4 8 2}{cmd:tx analogy} {hline 2} Test word vectors on analogy questions

{title:Syntax}

{p 8 16 2}{cmd:tx analogy using} {it:file}{cmd:,} {opt vec:tors(frame)} [{opt det:ail(name)} {opt replace}]{p_end}

{title:Names in the syntax}{* txnames}

{phang}{cmd:vectors(frame)} is the frame of word vectors made by {cmd:tx vectors, frame()}.{p_end}

{title:Description}

{pstd}
Each line of the file holds four words, {it:a b c d}, meaning that {it:a} is to {it:b} as {it:c} is to {it:d}; lines starting with a colon name a section. The answer is the word nearest to {it:b} - {it:a} + {it:c} by cosine, the three question words left out. Questions with a word that has no vector are skipped and counted. The file of Mikolov and others (2013), {it:questions-words.txt}, has this form; it is not shipped. Vectors trained on a small collection score near zero.

{pstd}
{opt vectors()} names the frame of word vectors.

{title:Stored results}

{p 4 4 2}{cmd:r(N_questions)}, {cmd:r(correct)}, {cmd:r(accuracy)}, {cmd:r(skipped)}


{title:Examples}

{pstd}Click a command to run it. Those that are not underlined need a file, model or package of your own.{p_end}

{p 8 12 2}{cmd:. tx analogy using questions-words.txt, vectors(v)}{p_end}


{title:Also see}

{pstd}
{helpb tx_vectors:tx vectors}, {helpb tx_similar:tx similar}, {helpb tx_compose:tx compose}, {helpb tx_embedreg:tx embedreg}, {helpb tx_network:tx network}, {helpb tx_blockmodel:tx blockmodel}, {helpb tx_discourse:tx discourse}; {helpb txtopical:all commands by topic}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
