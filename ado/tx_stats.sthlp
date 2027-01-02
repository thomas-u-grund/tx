{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##describe:[TX-4.2] Describe}

{pstd}{* txweb}On the web: {browse "https://txcommands.org/reference/stats.html":this command}. Worked examples with results: {browse "https://txcommands.org/tutorial-counting.html":Tutorial 8, Describe, count and compare}; {browse "https://txcommands.org/tutorial-your-texts.html":Tutorial 2, Bring in your own texts}.{p_end}

{title:Title}

{p 4 8 2}{cmd:tx stats} {hline 2} Length, diversity and readability of each document

{title:Syntax}

{p 8 16 2}{cmd:tx stats} [{it:textvar}] {ifin} [{cmd:,} {opt tok:ens(tokens)} {opt word:s} {opt sent:ences} {opt syl:lables} {opt fle:sch} {opt fk} {opt ttr} {opt mat:tr(#)} {it:measures} {opt meas:ures(names)} {opt fam:iliar(filename)} {opt msttr(#)} {opt gen:erate(prefix)} {opt replace}]

{title:Names in the syntax}{* txnames}

{phang}{cmd:tokens(tokens)} is the name you gave the tokens with {cmd:tx token, name()}.{p_end}

{title:Description}

{pstd}
{cmd:tx stats} answers the question: how long is each text, how varied are its words, and how hard is it to read? It adds
one variable per statistic to your data; the default is {it:words sentences flesch}, with prefix {cmd:tx_}. Words are
words and numbers. A document without words has missing values.

{title:When to use it}

{pstd}
Use it early, to describe your documents and to find unusually short or long ones, and whenever length or difficulty is a
variable in your analysis. It says nothing about what a text is about; for that see {helpb tx_freq:tx freq} or
{helpb tx_dict:tx dict}.

{title:Options}

{pstd}
{it:textvar} is the text to measure; without it, the text declared with {helpb tx_set:tx set}. The data must be tx set.
Name as many statistics as you like; if you name any, only those are made.

{phang}{opt words}, {opt sentences}, {opt syllables} count words, sentences and syllables.{p_end}
{phang}{opt flesch} is Flesch reading ease: higher means easier. {opt fk} is the Flesch-Kincaid grade level: higher means
harder.{p_end}
{phang}{opt ttr} is the type-token ratio, the number of different words divided by the number of words.{p_end}
{phang}{opt mattr(#)} is that ratio averaged over a moving window of # words; 50 is a common choice.{p_end}
{phang}{opt msttr(#)} is the mean type-token ratio of consecutive segments of # words. If you give both {opt mattr()} and
{opt msttr()}, use the same number.{p_end}
{phang}{opt fog}, {opt smog}, {opt ari} (automated readability index), {opt cole:man} (Coleman-Liau), {opt lix},
{opt rix} and {opt for:cast} are further measures of reading difficulty. A long word has more than 6 letters and a
polysyllable 3 or more syllables.{p_end}
{phang}{opt cttr}, {opt her:dan} (C), {opt gui:raud} (R), {opt maas}, {opt yule:k} (K), {opt sim:pson} (D), {opt hap:ax}
(words used once), {opt ent:ropy} (bits), {opt mtld} and {opt hdd} are further measures of vocabulary. {it:hdd} draws 42
words and is missing for shorter documents.{p_end}
{phang}{opt meas:ures(names)} takes further measures by name; see below.{p_end}
{phang}{opt fam:iliar(filename)} is a file of words that readers are taken to know, separated by spaces or lines. The
Dale-Chall and Spache formulas need it and count the words that are not on it. Their authors' word lists are not part of
{cmd:tx}; use the one you have the right to use.{p_end}
{phang}{opt tok:ens(tokens)} counts the words and sentences of stored tokens instead of splitting the text anew. The
tokens must be made without {opt punct}, {opt stem}, {opt lemma}, {opt stopwords()}, {opt ngrams()} and options that
drop, join or change words.{p_end}
{phang}{opt gen:erate(prefix)} is the start of the new variable names; default {cmd:tx_}.{p_end}
{phang}{opt replace} overwrites variables of those names. Documents left out by {it:if} or {it:in} then have missing
values.{p_end}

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

{title:How to read the output}

{pstd}
Stata reports the number of documents and the mean of each new variable. Flesch reading ease is usually between 0 and
100, though it can fall outside; the Flesch-Kincaid grade and most other grade measures stand for years of school.

{title:A worked example}

{pstd}
The commands under {it:Examples} below measure the 60 inaugural addresses. On average they have 2,343 words in 91
sentences, with a reading ease of 43.8. The last five are much easier than that: between 54 (Obama, 2013) and 74
(Biden, 2021). Biden used 227 short sentences for 2,372 words, Obama in 2009 only 112 for 2,390. In these speeches the
reading ease rises strongly with the year. The first addresses have very long sentences: Washington in 1789 used 1,430
words in 24 sentences and scores 4.7.

{title:What commonly goes wrong}

{phang}{bf:Vocabulary measures compared across lengths.} Longer texts repeat more words, so {it:ttr} falls with length.
Most measures of vocabulary depend on length; {it:mattr}, {it:mtld} and {it:hdd} are meant to depend on it less.{p_end}
{phang}{bf:Formulas used outside English.} Syllables and all readability formulas were made for English (a few, noted
above, for German). For other languages in Latin letters their values are computed but do not mean what they mean for
English. For a document mostly in another script (Cyrillic, Greek, Arabic, Chinese and so on) they are missing.{p_end}
{phang}{bf:Chinese and Japanese.} They are not cut into words, so their word counts and measures of vocabulary mean
little.{p_end}
{phang}{bf:Readability taken as quality.} The formulas count sentence and word length. They do not know whether a text
is clear.{p_end}
{phang}{bf:Messy texts.} Lists, headings and missing full stops change the sentence count and so the scores. Look at very
high and very low values.{p_end}

{title:Technical details}

{pstd}
Flesch is 206.835 - 1.015 (words / sentences) - 84.6 (syllables / words); Flesch-Kincaid is 0.39 (words / sentences) +
11.8 (syllables / words) - 15.59. Syllables follow the CMU Pronouncing Dictionary (first pronunciation), and a spelling
rule for words that are not in it; a number counts as one syllable.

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
