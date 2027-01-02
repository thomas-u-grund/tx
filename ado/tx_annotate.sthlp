{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##measure:[TX-4.3] Measure}

{title:Title}

{p 4 8 2}{cmd:tx annotate} {hline 2} Lemma and tag of every token, noun phrases and names

{title:Syntax}

{p 8 16 2}{cmd:tx annotate}{cmd:,} {opt tok:ens(tokens)} [{opt frame(name)} {opt noun:phrases(name)} {opt tag:ger(language|taggerfile)} {opt parse} {opt ent:ities(name)} {opt hyph:enate} {opt replace}]

{title:Names in the syntax}{* txnames}

{phang}{cmd:tokens(tokens)} is the name you gave the tokens with {cmd:tx token, name()}.{p_end}

{phang}{cmd:frame(name)} is a name you choose for a new Stata frame, a second dataset in memory, that receives the results; look at it with {cmd:frame} {it:name}{cmd:: list}. Your data stay as they are. {opt replace} overwrites a frame of that name.{p_end}

{title:Description}

{pstd}
Makes a frame with one row per token: {it:docid}, {it:position}, {it:sentence}, {it:token}, {it:lemma} and, with a
tagger of {helpb tx tagger}, {it:tag}. With universal part-of-speech tags the lemma is that of the part of speech.
{cmd:tagger(english)} is a ready-made English tagger of universal part-of-speech tags, installed by
{helpb tx_install:tx install}. It was trained on web writing (UD English-EWT, annotations CC BY-SA 4.0) and tags 94% of that
collection's test words right; expect less on other kinds of text. A word it saw little of is judged largely by its
ending. The collection uses {it:housing} only five times, so the tagger also learnt from 46 short sentences written for
{cmd:tx} with that word as a noun and as a verb; in debates of the UK Parliament it still tags some nouns as verbs (as in
{it:housing supply}), and other words that are rare in web writing may fare worse. Look at the words behind a count of
tags before you rely on it. Make the tokens with {cmd:nolower punct} when tagging: a tagger reads capitals and punctuation.

{pstd}
{cmd:tagger(german)}, {cmd:french}, {cmd:spanish}, {cmd:italian}, {cmd:portuguese}, {cmd:dutch}, {cmd:swedish}, {cmd:norwegian}, {cmd:danish},
{cmd:finnish} or {cmd:russian} tags that language and gives its lemmas, after
{cmd:tx install, languages(}{it:language}{cmd:)} ({helpb tx_install:tx install}). On text they had not learnt from, the
taggers get 92 to 98 words in 100 right and the lemmas 82 to 97 (Finnish lowest). Lemmas are learnt from a few
thousand sentences: a rare word can get a wrong one. The Italian treebank is small and made of grammar examples; check
Italian on your own text. {opt parse}, {opt entities()} and {opt hyphenate} are English only, and the pattern of
{opt nounphrases()} is that of English word order.

{pstd}
{opt parse} adds, to the frame, which word each word depends on: {it:head}, the {it:position} of that word in the
document (0 for the main word of a sentence), and {it:relation}, how it depends on it, such as {it:nsubj} (subject),
{it:obj} (object) or {it:amod} (adjective of a noun), in the names of Universal Dependencies. It uses the English
parser installed by {helpb tx_install:tx install}, together with {cmd:tagger(english)}. On the test texts of
UD English-EWT it finds the right head for 84% of words, and head and relation for 81%; expect less on other kinds of
text.

{pstd}
{opt nounphrases()} makes a frame with one row per noun phrase: {it:docid}, {it:sentence}, {it:position} of its first
word, {it:words}, {it:phrase} and {it:head}, its last noun. A noun phrase here is a run of adjectives and nouns that
ends in a noun, taken as long as it goes (the filter of Justeson and Katz 1995), read off the tags; articles and
phrases joined by {it:of} are not included. It needs a tagger with universal tags.

{pstd}
{opt entities()} makes a frame with one row for every name of a person, place or organisation: {it:docid}, {it:sentence},
{it:position} of its first word, {it:words}, {it:name} and {it:kind} (person, place or organisation). Adjectives on
their own, such as {it:American}, are not counted as names, and a possessive ending is taken off. Nor is a
draft law a person: a {it:Bill} that ends a phrase such as {it:the renters' reform Bill}, or follows a title such as
{it:Domestic Abuse Bill}, is left out, while {it:Bill Clinton} and {it:Bill said} stay. Some
organisations are spelled with such an ending ({it:McDonald's}), so from an organisation it is taken off only after an
abbreviation ({it:SNP's}) or when the name without it is also found. It uses the English recogniser installed by
{helpb tx_install:tx install}, together with {cmd:tagger(english)}. On test sentences it had not learnt from, about
3 of 4 names it reports are right, and it finds about 7 of 10 (web writing and Wikipedia; F1 0.73). Read what it
found before you count with it, and expect different results on other kinds of text.

{pstd}
{opt hyphenate} adds the variable {it:hyphenated}: the word with a hyphen wherever it may be broken at the end of a
line, such as {it:gov-ern-ment}. It is the method of Liang (1983) with the American English patterns that TeX uses, so
the breaks are those of TeX; they are not always the syllables.

{title:Stored results}

{p 4 4 2}{cmd:r(N)}; with {opt nounphrases()} also {cmd:r(N_phrases)}, with {opt entities()} {cmd:r(N_entities)}


{title:Examples}

{pstd}Click a command to run it. Those that are not underlined need a file, model or package of your own.{p_end}

{p 8 12 2}{stata "tx webuse inaugural, clear":. tx webuse inaugural, clear}{p_end}
{p 8 12 2}{cmd:. tx token, name(w) nolower punct replace}{p_end}
{p 8 12 2}{cmd:. tx annotate, tokens(w) tagger(english) frame(ann) replace}{p_end}
{p 8 12 2}{cmd:. frame ann: tabulate tag}{p_end}
{p 8 12 2}{cmd:. tx annotate, tokens(w) tagger(english) nounphrases(np) replace}{p_end}
{p 8 12 2}{cmd:. frame np: contract phrase, sort}{p_end}
{p 8 12 2}{cmd:. tx annotate, tokens(w) parse frame(dep) replace}{p_end}
{p 8 12 2}{cmd:. frame dep: list position token head relation in 1/12}{p_end}
{p 8 12 2}{cmd:. tx annotate, tokens(w) entities(who) replace}{p_end}
{p 8 12 2}{cmd:. frame who: contract name kind, freq(n)}{p_end}
{p 8 12 2}{cmd:. frame who: gsort -n}{p_end}


{title:Also see}

{pstd}
{helpb tx_dict:tx dict}, {helpb tx_dictlearn:tx dictlearn}, {helpb tx_sentiment:tx sentiment}, {helpb tx_sim:tx sim}, {helpb tx_strdist:tx strdist}, {helpb tx_reuse:tx reuse}, {helpb tx_dup:tx dup}, {helpb tx_geocode:tx geocode}, {helpb tx_tagger:tx tagger}, {helpb tx_assoc:tx assoc}; {helpb txtopical:all commands by topic}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
