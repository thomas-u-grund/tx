{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##measure:[TX-4.3] Measure}

{pstd}{* txweb}On the web: {browse "https://txcommands.org/reference/annotate.html":this command}. Worked examples with results: {browse "https://txcommands.org/annotate.html":Tutorial 22, Lemmas, tagging, names and other languages}.{p_end}

{title:Title}

{p 4 8 2}{cmd:tx annotate} {hline 2} Lemma and tag of every token, noun phrases and names

{title:Syntax}

{p 8 16 2}{cmd:tx annotate} {ifin}{cmd:,} {opt tok:ens(tokens)} [{opt frame(name)} {opt noun:phrases(name)} {opt tag:ger(language|taggerfile)} {opt parse} {opt ent:ities(name)} {opt hyph:enate} {opt replace}]

{title:Names in the syntax}{* txnames}

{phang}{cmd:tokens(tokens)} is the name you gave the tokens with {cmd:tx token, name()}.{p_end}

{phang}{cmd:frame(name)} is a name you choose for a new Stata frame, a second dataset in memory, that receives the results; look at it with {cmd:frame} {it:name}{cmd:: list}. Your data stay as they are. {opt replace} overwrites a frame of that name.{p_end}

{title:Description}

{pstd}
{cmd:tx annotate} looks at each word in its sentence and says what it is: its dictionary form (the {it:lemma}, so
{it:were} becomes {it:be}), its part of speech (noun, verb and so on, the {it:tag}), and, if you ask, which word it
depends on, which runs of words are noun phrases, and which are names of people, places or organisations. The results
go into new frames, one row per word, phrase or name.

{title:When to use it}

{pstd}
Use it when the words alone are not enough: to count nouns or adjectives only, to find who or what is spoken of, to
see which verbs go with which subject. It is slower to read and check than word counts, and it makes mistakes, so use
it only if the question needs it. For lemmas only, {opt lemma} in {helpb tx_token:tx token} is enough; for phrases that
occur unusually often together see {helpb tx_collocations:tx collocations}; to build your own tagger see
{helpb tx_tagger:tx tagger}.

{title:Options}

{pstd}{it:if} and {it:in} restrict the documents whose words are annotated, as if the tokens had been made from those observations.

{phang}{opt tokens(tokens)} is required. Make the tokens with {cmd:nolower punct} when tagging: a tagger reads capitals
and punctuation, and a note is printed if they are missing.{p_end}

{phang}{opt frame(name)} the frame of one row per token. Give at least one of {opt frame()}, {opt nounphrases()} and
{opt entities()}; they must be different frames.{p_end}

{phang}{opt tagger(language|taggerfile)} the tagger: {cmd:english}, another language from the list below, or a file made
by {helpb tx_tagger:tx tagger}. Without it no tags are made and the lemmas come from rules. {opt parse} and
{opt entities()} use {cmd:english} by themselves.{p_end}

{phang}{opt nounphrases(name)} a frame with one row per noun phrase. It needs a tagger with universal tags.{p_end}

{phang}{opt parse} adds to the frame which word each word depends on. English; needs {opt frame()}.{p_end}

{phang}{opt entities(name)} a frame with one row for every name of a person, place or organisation. English.{p_end}

{phang}{opt hyphenate} adds to the frame the word with a hyphen wherever it may be broken at the end of a line. English;
needs {opt frame()}.{p_end}

{phang}{opt replace} replaces the frames.{p_end}

{title:The taggers}

{pstd}
{cmd:tagger(english)} is a ready-made English tagger of universal part-of-speech tags, installed by
{helpb tx_install:tx install}. It was trained on web writing (UD English-EWT, annotations CC BY-SA 4.0) and tags 94% of
that collection's test words right; expect less on other kinds of text. A word it saw little of is judged largely by
its ending. The collection uses {it:housing} only five times, so the tagger also learnt from 46 short sentences written
for {cmd:tx} with that word as a noun and as a verb; in debates of the UK Parliament it still tags some nouns as verbs
(as in {it:housing supply}), and other words that are rare in web writing may fare worse. Look at the words behind a
count of tags before you rely on it.

{pstd}
{cmd:tagger(german)}, {cmd:french}, {cmd:spanish}, {cmd:italian}, {cmd:portuguese}, {cmd:dutch}, {cmd:swedish},
{cmd:norwegian}, {cmd:danish}, {cmd:finnish} or {cmd:russian} tags that language and gives its lemmas, after
{cmd:tx install, languages(}{it:language}{cmd:)} ({helpb tx_install:tx install}). On text they had not learnt from, the
taggers get 92 to 98 words in 100 right and the lemmas 82 to 97 (Finnish lowest). Lemmas are learnt from a few
thousand sentences: a rare word can get a wrong one. The Italian treebank is small and made of grammar examples; check
Italian on your own text. {opt parse}, {opt entities()} and {opt hyphenate} are English only, and the pattern of
{opt nounphrases()} is that of English word order.

{title:How to read the output}

{pstd}
{bf:The token frame} has {it:docid}, {it:position} (of the word in the document), {it:sentence}, {it:token}, {it:tag}
(only with a tagger) and {it:lemma}. With universal tags the lemma is that of the part of speech, and a proper noun
({cmd:PROPN}) keeps its form. The tags are those of Universal Dependencies, such as {cmd:NOUN}, {cmd:VERB}, {cmd:ADJ}
and {cmd:PROPN}.

{pstd}
{opt parse} adds {it:head}, the {it:position} of the word on which this word depends (0 for the main word of a
sentence), and {it:relation}, how it depends on it, such as {it:nsubj} (subject), {it:obj} (object) or {it:amod}
(adjective of a noun). It uses the English parser installed by {helpb tx_install:tx install}. On the test texts of
UD English-EWT it finds the right head for 84% of words, and head and relation for 81%; expect less on other kinds of
text.

{pstd}
{bf:The noun phrase frame} has {it:docid}, {it:sentence}, {it:position} of the first word, {it:words} (how many),
{it:phrase} and {it:head}, its last noun. A noun phrase here is a run of adjectives and nouns that ends in a noun,
taken as long as it goes (the filter of Justeson and Katz 1995), read off the tags; articles and phrases joined by
{it:of} are not included.

{pstd}
{bf:The name frame} has {it:docid}, {it:sentence}, {it:position} of the first word, {it:words}, {it:name} and {it:kind}
(person, place or organisation). Adjectives on their own, such as {it:American}, are not counted as names, and a
possessive ending is taken off. Nor is a draft law a person: a {it:Bill} that ends a phrase such as
{it:the renters' reform Bill}, or follows a title such as {it:Domestic Abuse Bill}, is left out, while
{it:Bill Clinton} and {it:Bill said} stay. Some organisations are spelled with such an ending ({it:McDonald's}), so
from an organisation it is taken off only after an abbreviation ({it:SNP's}) or when the name without it is also found.
It uses the English recogniser installed by {helpb tx_install:tx install}. On test sentences it had not learnt from,
about 3 of 4 names it reports are right, and it finds about 7 of 10 (web writing and Wikipedia; F1 0.73). Read what it
found before you count with it, and expect different results on other kinds of text.

{pstd}
{opt hyphenate} adds {it:hyphenated}, such as {it:gov-ern-ment}.

{title:A worked example}

{pstd}
The commands under {it:Examples} below annotate the inaugural addresses. They need the English models, which
{cmd:tx install} fetches. The tokens keep capitals and punctuation. The token frame has 154,632 rows; the most common
tag is {cmd:NOUN}, with 31,387 rows (20%). The noun phrase run finds 31,707 phrases; counting them, {it:people} comes
first with 462, then {it:country} (268), {it:world} (239) and {it:Government} (235). Phrases keep their capitals, so
{it:Government} and {it:government} are counted apart. To count them, type {cmd:frame np: contract phrase} and sort by
{cmd:_freq}.

{pstd}
With {opt parse}, the first speech starts with {it:Fellow-Citizens}, marked as the main word of its sentence
({it:head} 0), and {it:Senate} depends on it. With {opt entities()} there are 1,155 names: {it:America} (243, a
place), {it:United States} (151), {it:God} (81, a person) and {it:Congress} (66, an organisation) lead. The very first
name found is {it:Fellow-Citizens}, marked as a person, which it is not: read the list before you use it.

{title:What commonly goes wrong}

{phang}{bf:Lower-case tokens.} Without {cmd:nolower punct} the tagger guesses far worse.{p_end}
{phang}{bf:Another kind of text.} The models learnt from web writing. Old speeches, transcripts and social media are
harder.{p_end}
{phang}{bf:Names counted apart.} {it:America}, {it:United States} and {it:United States of America} are three rows.
Decide which to merge.{p_end}
{phang}{bf:Models not installed.} The command says which to install with {cmd:tx install}.{p_end}
{phang}{bf:Stop words removed first.} A tagger reads whole sentences: do not remove stop words before tagging.{p_end}

{title:Technical details}

{pstd}
The method of the taggers is an averaged perceptron (see {helpb tx_tagger:tx tagger}). {opt hyphenate} is the method of
Liang (1983) with the American English patterns that TeX uses, so the breaks are those of TeX; they are not always the
syllables.

{title:Stored results}

{p 4 4 2}{cmd:r(N)} (tokens); with {opt nounphrases()} also {cmd:r(N_phrases)}, with {opt entities()} {cmd:r(N_entities)}


{title:Examples}

{pstd}Click a command to run it. Those that are not underlined need a file, model or package of your own.{p_end}

{p 8 12 2}{stata "tx webuse inaugural, clear":. tx webuse inaugural, clear}{p_end}
{p 8 12 2}{cmd:. tx token, name(w) nolower punct replace}{p_end}
{p 8 12 2}{cmd:. tx annotate, tokens(w) tagger(english) frame(ann) replace}{p_end}
{p 8 12 2}{cmd:. frame ann: tabulate tag}{p_end}
{p 8 12 2}{cmd:. tx annotate, tokens(w) tagger(english) nounphrases(np) replace}{p_end}
{p 8 12 2}{cmd:. frame np: contract phrase}{p_end}
{p 8 12 2}{cmd:. frame np: gsort -_freq}{p_end}
{p 8 12 2}{cmd:. frame np: list in 1/10}{p_end}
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
