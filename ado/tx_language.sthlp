{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##load:[TX-4.1] Load and prepare text}

{pstd}{* txweb}On the web: {browse "https://txcommands.org/reference/language.html":this command}. Worked examples with results: {browse "https://txcommands.org/annotate.html":Tutorial 22, Lemmas, tagging, names and other languages}.{p_end}

{title:Title}

{p 4 8 2}{cmd:tx language} {hline 2} Which language each document is in

{title:Syntax}

{p 8 16 2}{cmd:tx language} [{it:textvar}] {ifin}{cmd:,} {opt gen:erate(newvar)} [{opt sh:are(newvar)} {opt mins:hare(#)} {opt replace}]

{title:Description}

{pstd}
{cmd:tx language} guesses which language each document is written in. It gives each document the two-letter ISO 639-1 code of
the language whose stop words (very common words such as {it:the} or {it:und}) make up the largest share of its words:
da, de, en, es, fi, fr, hu, it, nl, no, pt, ro, ru or sv.

{title:When to use it}

{pstd}
Use it to find the documents that are not in the language you expect, for example German answers in an English survey, before
you prepare texts or apply a word list. It is a quick screen, not a careful language identification: other languages are not
recognised.

{title:Options}

{phang}{opt gen:erate(newvar)} is required: the variable that receives the code.{p_end}

{phang}{opt sh:are(newvar)} also stores the share of words that are stop words of the chosen language, so that you can see how
sure the guess is.{p_end}

{phang}{opt mins:hare(#)} leaves the code empty when that share is below #, from 0 to 1. Default .05. Raise it to name only
clear cases.{p_end}

{phang}{opt replace} replaces existing variables.{p_end}

{pstd}Without {it:textvar}, the variable declared by {helpb tx_set:tx set} is used.

{title:How to read the output}

{pstd}
One line says how many documents were looked at and how many got a language. The code is in the new variable; an empty value
means that no language reached {opt minshare()}. The share is missing for documents without words.

{title:A worked example}

{pstd}
The commands under {it:Examples} below look at the 60 inaugural addresses. All are found to be English ({it:en}). With
{opt share()}, {cmd:summarize sh} shows that between 48% and 56% of the words of each speech are English stop words, 52% on
average. Such high shares are typical of long prose.

{title:What commonly goes wrong}

{phang}{bf:Very short texts.} A few words give the method little to go on. Close relatives, such as Danish and Norwegian, are
often confused.{p_end}

{phang}{bf:Mixed languages.} A document gets one code, that of the language with the most stop words, even if part of it is in
another.{p_end}

{phang}{bf:A language that is not listed.} A text in, say, Polish or Turkish gets an empty code or a wrong one.{p_end}

{title:Technical details}

{pstd}
The words of each document are lowercased and compared with the Snowball stop word lists of the fourteen languages. The
language with the most matches wins; ties go to the one with more different stop words matched.

{title:Stored results}

{p 4 4 2}{cmd:r(N)}, documents looked at, and {cmd:r(N_named)}, documents given a language


{title:Examples}

{pstd}Click the commands in turn to run them.{p_end}

{p 8 12 2}{stata "tx webuse inaugural, clear":. tx webuse inaugural, clear}{p_end}
{p 8 12 2}{stata "tx language, generate(lang) share(sh) replace":. tx language, generate(lang) share(sh) replace}{p_end}
{p 8 12 2}{stata "tabulate lang":. tabulate lang}{p_end}


{title:Also see}

{pstd}
{helpb tx_webuse:tx webuse}, {helpb tx_import:tx import}, {helpb tx_gleanly:tx gleanly}, {helpb tx_set:tx set}, {helpb tx_reshape:tx reshape}, {helpb tx_token:tx token}, {helpb tx_dtm:tx dtm}, {helpb tx_export:tx export}, {helpb tx_spell:tx spell}, {helpb tx_normalize:tx normalize}, {helpb tx_exercise:tx exercise}; {helpb txtopical:all commands by topic}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
