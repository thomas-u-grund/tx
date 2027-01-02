{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##load:[TX-4.1] Load and prepare text}

{title:Title}

{p 4 8 2}{cmd:tx language} {hline 2} Which language each document is in

{title:Syntax}

{p 8 16 2}{cmd:tx language} [{it:textvar}] {ifin}{cmd:,} {opt gen:erate(newvar)} [{opt sh:are(newvar)} {opt mins:hare(#)} {opt replace}]

{title:Description}

{pstd}
Gives each document the ISO 639-1 code of the language whose stop words (Snowball lists) make up the largest share of
its words: da, de, en, es, fi, fr, hu, it, nl, no, pt, ro, ru or sv. Below {opt minshare()} (default .05) the code is
left empty. Meant to find the documents that are not English; very short texts and close relatives (da and no) are
often wrong. Other languages are not recognised.

{title:Stored results}

{p 4 4 2}{cmd:r(N)}, {cmd:r(N_named)}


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
