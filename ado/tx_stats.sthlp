{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##describe:[TX-2.2] Describe}

{title:Title}

{p 4 8 2}{cmd:tx stats} {hline 2} Length, diversity and readability of each document

{title:Syntax}

{p 8 16 2}{cmd:tx stats} [{it:textvar}] {ifin} [{cmd:,} {opt tok:ens(tokens)} {opt word:s} {opt sent:ences} {opt syl:lables} {opt fle:sch} {opt fk} {opt ttr} {opt mat:tr(#)} {it:measures} {opt meas:ures(names)} {opt fam:iliar(filename)} {opt msttr(#)} {opt gen:erate(prefix)} {opt replace}]

{title:Names in the syntax}{* txnames}

{phang}{cmd:tokens(tokens)} is the name you gave the tokens with {cmd:tx token, name()}.{p_end}

{title:Description}

{pstd}
Adds one variable per statistic; the default is {it:words sentences flesch} with prefix {cmd:tx_}. {it:fk} is the
Flesch-Kincaid grade level, {it:ttr} the ratio of different words to words, and {opt mattr(#)} its average over a
moving window of # words. Words are words and numbers. Syllables follow the CMU Pronouncing
Dictionary (first pronunciation), and a spelling rule for words that are not in it. A document without words
has missing values.

{pstd}
Syllables and all readability formulas were made for English (a few, noted below, for German). For other languages in Latin
letters their values are computed but do not mean what they mean for English. For a document mostly in another script
(Cyrillic, Greek, Arabic, Chinese and so on) they are missing. Chinese and Japanese are not cut into words, so their word
counts and measures of vocabulary mean little either.

{pstd}
Further measures of reading difficulty: {opt fog}, {opt smog}, {opt ari} (automated readability index),
{opt cole:man} (Coleman-Liau), {opt lix}, {opt rix} and {opt for:cast}. A long word has more than 6 letters and a
polysyllable 3 or more syllables.

{pstd}
Further measures of vocabulary: {opt cttr}, {opt her:dan} (C), {opt gui:raud} (R), {opt maas}, {opt yule:k} (K),
{opt sim:pson} (D), {opt hap:ax} (words used once), {opt ent:ropy} (bits), {opt mtld} and {opt hdd}. {it:hdd} draws
42 words and is missing for shorter documents. Most of these depend on the length of the document; MATTR, MTLD and
HD-D are meant to depend on it less.

{title:More measures: measures()}

{pstd}
{opt measures(names)} takes any of these, and names the variables after them.

{p2colset 5 34 36 2}{...}
{p2col:{cmd:sentencelength wordlength wordsyllables}}words per sentence, characters and syllables per word{p_end}
{p2col:{cmd:coleman1 coleman2}}Coleman's formulas{p_end}
{p2col:{cmd:clecp clgrade}}Coleman-Liau cloze percentage and grade from it{p_end}
{p2col:{cmd:farr fleschpsk}}simplified and recalculated Flesch{p_end}
{p2col:{cmd:fogpsk fognri linsear}}recalculated Fog, the Navy's Fog, Linsear Write{p_end}
{p2col:{cmd:forcastrgl}}FORCAST reading grade level{p_end}
{p2col:{cmd:smogc smogsimple smogde}}other SMOG equations, the last for German{p_end}
{p2col:{cmd:dbryan1 dbryan2 elf strain wheeler}}Danielson-Bryan, Easy Listening, Strain, Wheeler-Smith{p_end}
{p2col:{cmd:dickes nws nws2 nws3 nws4}}formulas made for German texts{p_end}
{p2col:{cmd:fucks}}Fucks' style characteristic{p_end}
{p2col:{cmd:uber summer yulei vm}}further measures of vocabulary: Dugast, Summer, Yule's I, Herdan's Vm{p_end}
{p2col:{cmd:dalechall dalechallold dalechallpsk}}Dale-Chall; need {opt familiar()}{p_end}
{p2col:{cmd:spache spacheold}}Spache; need {opt familiar()}{p_end}
{p2colreset}{...}

{pstd}
{opt familiar(filename)} is a file of words that readers are taken to know, separated by spaces or lines. The Dale-Chall
and Spache formulas count the words that are not on it. Their authors' word lists are not part of {cmd:tx}; use the one
you have the right to use. {opt msttr(#)} is the mean type-token ratio of consecutive segments of # words.

{pstd}
The results agree closely with {cmd:textstat_readability()} and {cmd:textstat_lexdiv()} of the R package
{it:quanteda.textstats}, up to how texts are split into words and sentences. For {cmd:fogpsk}, {cmd:fognri},
{cmd:linsear} and {cmd:spache}, {cmd:tx} follows the formulas as published, and the numbers differ from that package.

{pstd}
Counts of particular things need no command of their own: Stata's regular expressions give them. The number of
hashtags, links and numbers in each text:

{p 8 8 2}{cmd:generate hashtags = ustrlen(ustrregexra(text, "#\w+", "!!")) - ustrlen(ustrregexra(text, "#\w+", "!"))}{p_end}
{p 8 8 2}{cmd:generate links = ustrlen(ustrregexra(text, "https?://\S+", "!!")) - ustrlen(ustrregexra(text, "https?://\S+", "!"))}{p_end}
{p 8 8 2}{cmd:generate numbers = ustrlen(ustrregexra(text, "\d+([.,]\d+)*", "!!")) - ustrlen(ustrregexra(text, "\d+([.,]\d+)*", "!"))}{p_end}

{title:Stored results}

{p 4 4 2}{cmd:r(N)}, {cmd:r(N_nonlatin)} (documents mostly not in Latin letters) and {cmd:r(mean_}{it:statistic}{cmd:)}


{title:Examples}

{pstd}Click the commands in turn to run them.{p_end}

{p 8 12 2}{stata "tx webuse inaugural, clear":. tx webuse inaugural, clear}{p_end}
{p 8 12 2}{stata "tx stats, words sentences flesch replace":. tx stats, words sentences flesch replace}{p_end}
{p 8 12 2}{stata "list president year tx_words tx_sentences tx_flesch in -5/l":. list president year tx_words tx_sentences tx_flesch in -5/l}{p_end}


{title:Also see}

{pstd}
{helpb tx_view:tx view}, {helpb tx_freq:tx freq}, {helpb tx_kwic:tx kwic}, {helpb tx_find:tx find}, {helpb tx_keyness:tx keyness}, {helpb tx_collocations:tx collocations}, {helpb tx_summarize:tx summarize}, {helpb tx_coherence:tx coherence}; {helpb txtopical:all commands by topic}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
