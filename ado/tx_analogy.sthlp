{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##vectors:[TX-4.7] Word vectors and networks}

{pstd}{* txweb}On the web: {browse "https://txcommands.org/reference/analogy.html":this command}. Worked examples with results: {browse "https://txcommands.org/tutorial-vectors.html":Tutorial 20, Word vectors}.{p_end}

{title:Title}

{p 4 8 2}{cmd:tx analogy} {hline 2} Test word vectors on analogy questions

{title:Syntax}

{p 8 16 2}{cmd:tx analogy using} {it:file}{cmd:,} {opt vec:tors(frame)} [{opt det:ail(name)} {opt replace}]{p_end}

{title:Names in the syntax}{* txnames}

{phang}{cmd:vectors(frame)} is the frame of word vectors made by {cmd:tx vectors, frame()}.{p_end}

{title:Description}

{pstd}
{cmd:tx analogy} answers the question: how well do my word vectors solve analogies? A question is four words,
{it:a b c d}, meaning that {it:a} is to {it:b} as {it:c} is to {it:d}, for example {it:man king woman queen}. The
command guesses the fourth word from the first three and counts how often it is right. The answer is the word nearest
to {it:b} - {it:a} + {it:c} by cosine, the three question words left out.

{title:When to use it}

{pstd}
Use it to compare sets of vectors, for instance from different methods or settings of {helpb tx_vectors:tx vectors}, or
vectors loaded from elsewhere. It is a test of vectors trained on very large amounts of text. It says little about
whether your vectors serve your research question; for that, look at the neighbours of the words you care about
({helpb tx_similar:tx similar}) and read the texts.

{title:Options}

{phang}{cmd:using} {it:file} the file of questions. Each line holds four words; a line with a colon, a space and a name
starts a section. The file of Mikolov and others (2013), {it:questions-words.txt}, has this form; it is not
shipped.{p_end}

{phang}{opt vec:tors(frame)} the frame of word vectors, as made by {cmd:tx vectors, frame()}. Required.{p_end}

{phang}{opt det:ail(name)} a frame with one row per section and the variables {it:section}, {it:questions} and
{it:correct}.{p_end}

{phang}{opt replace} overwrites that frame.{p_end}

{title:How to read the output}

{pstd}
The first line gives the number of questions answered and the number skipped because a word has no vector. The second
gives the number right and the {it:accuracy}, their share of the questions answered. Skipped questions do not count
against the accuracy, so report both numbers.

{title:A worked example}

{pstd}
The command under {it:Examples} needs a question file of your own, here {it:questions-words.txt}, and a frame {cmd:v}
of vectors. No output is shown because the file is not shipped. Vectors trained on a small collection score near zero,
and many questions are skipped because their words do not occur in it.

{title:What commonly goes wrong}

{phang}{bf:Many questions skipped.} The words of the file are not in your texts. The accuracy then rests on few
questions.{p_end}
{phang}{bf:Line does not have four words.} The command stops and names the line.{p_end}
{phang}{bf:Capital letters.} The words of the file are turned into lower case. The words of the frame are used as they
are, so vectors with capitals are not matched.{p_end}

{title:Technical details}

{pstd}
All vectors are first brought to length 1. Then {it:b} - {it:a} + {it:c} is formed and compared with every word.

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
