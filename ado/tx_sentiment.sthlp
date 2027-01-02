{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##measure:[TX-4.3] Measure}

{pstd}{* txweb}On the web: {browse "https://txcommands.org/reference/sentiment.html":this command}. Worked examples with results: {browse "https://txcommands.org/tutorial-dictionaries.html":Tutorial 10, Dictionaries and sentiment}.{p_end}

{title:Title}

{p 4 8 2}{cmd:tx sentiment} {hline 2} Sentiment of each document

{title:Syntax}

{p 8 16 2}{cmd:tx sentiment} [{it:textvar}] {ifin} [{cmd:,} {opt gen:erate(prefix)} {opt whole} {opt replace}]

{p 8 16 2}{cmd:tx sentiment} [{it:textvar}] {ifin}{cmd:,} {opt lex:icon(filename)} [{opt shift:ers(filename)} {opt bef:ore(#)} {opt aft:er(#)}
{opt amp:lifier(#)} {opt adv:ersative(#)} {opt frame(name)} {opt gen:erate(prefix)} {opt replace}]

{title:Names in the syntax}{* txnames}

{phang}{cmd:frame(name)} is a name you choose for a new Stata frame, a second dataset in memory, that receives the results; look at it with {cmd:frame} {it:name}{cmd:: list}. Your data stay as they are. {opt replace} overwrites a frame of that name.{p_end}

{title:Description}

{pstd}
{cmd:tx sentiment} answers the question: how positive or negative is each document? It adds variables to your data
with a score for each. By default it uses VADER (Hutto and Gilbert 2014), a word list in which each word has a value,
with rules for negation, intensifiers, capitals and punctuation, built for short English social media texts. With
{opt lexicon()} it scores from a word list of your own instead, in any language for which you have one.

{title:When to use it}

{pstd}
Use it for a first, cheap measure of tone in short, everyday English: reviews, comments, posts. It works less well on
long, formal or specialised text, and it does not see irony. A positive score says that the words are positive, not
that the writer supports anything in particular. If you want to measure another concept, use
{helpb tx_dict:tx dict}; if you need the attitude towards a target or a judgment a word list cannot make, hand code a
sample and train a classifier ({helpb tx_classify:tx classify}) or ask an AI model ({helpb tx_llm:tx llm}). Whatever
you use, check the scores against hand codes of your own texts before relying on them
({helpb tx_validate:tx validate}).

{title:Options}

{pstd}
{bf:Both ways of scoring}

{phang}{it:textvar} is the text variable; without it, the one declared with {helpb tx_set:tx set}.{p_end}

{phang}{opt generate(prefix)} sets what the new variables begin with; the default is {cmd:sent_}.{p_end}

{phang}{opt replace} replaces variables that exist, and a frame of the name given in {opt frame()}.{p_end}

{pstd}
{bf:The built-in method}

{phang}{opt whole} scores each document as one unit. By default each sentence is scored and the scores are averaged over
the sentences, which keeps long texts from piling up. With {opt whole} the numbers are those of the Python package
vaderSentiment 3.3.2 applied to the whole text (except where the section on emoji says that tx reads more); in long
texts its compound score is pushed towards -1 or 1.{p_end}

{pstd}
{bf:Your own word list}

{phang}{opt lexicon(filename)} scores from your list: one {cmd:word,value} on each line; the word may be a phrase. Words
are matched without regard to case, and hyphens are removed from the text, so write a hyphenated word without the
hyphen.{p_end}

{phang}{opt shifters(filename)} replaces the built-in English list of words that change the meaning of others: lines of
{cmd:word,type}, with type {cmd:negator}, {cmd:amplifier}, {cmd:deamplifier} or {cmd:adversative}. For other languages
give both files.{p_end}

{phang}{opt before(#)} and {opt after(#)} say how many words before and after a scored word are looked at for shifters;
defaults 5 and 2. Where there is a comma, semicolon or colon before or after the word, the words from that mark are
looked at instead, however many they are.{p_end}

{phang}{opt amplifier(#)} is the strength of amplifiers and de-amplifiers; default 0.8.{p_end}

{phang}{opt adversative(#)} is the extra weight that a word such as {it:but} gives; default 0.25. At 0 the rule for
adversatives is off.{p_end}

{phang}{opt frame(name)} puts every sentence and its score in a frame.{p_end}

{title:Emoji, emoticons and drawn-out words}

{pstd}
This section is about the built-in method. Emoticons in the VADER list, such as {it::)} and {it::(}, are read as they
stand. Emoji are read by their names, as vaderSentiment does: a face with tears of joy counts {it:tears} and {it:joy}.
Many names hold no word of the list, and a broken heart counts its {it:heart}. tx therefore gives these a value of its
own, on the scale of the list (-4 to 4):

{p 8 8 2}👍 2, 👎 -2, 👏 2, 🙌 2.2, 💪 1.5, 🙏 1.2, 🤩 3, 🤍 3.2, 🫶 2.5, 💯 2, 🏆 2, 🎊 1.7, 🌟 1.5, ✅ 1, 😉 1, 😋 1.6,
😛 1, 😜 1.2{p_end}
{p 8 8 2}💔 -2.5, 🙄 -1.5, 😒 -1.6, 😖 -1.8, 😣 -1.6, 😤 -1.8, 😡 -2.8, 🤬 -3.2, 🤢 -2.2, 🤮 -2.8, 🤒 -1.5, 🤕 -1.6,
🤦 -1.6, 💩 -1.8, 🖕 -3, ❌ -1, 🚫 -1.2{p_end}
{p 8 8 2}{it:^^} 1.5, {it:^_^} 2, {it:^-^} 2, {it:-_-} -1.2, {it:T_T} -2, {it:T-T} -2, {it:=(} -2, {it:<33} 2.5{p_end}

{pstd}
These values are our own judgment, not taken from a study. Other emoji without a word of the list count as neutral. An
emoji can mean the opposite of its name (irony, or 💀 for something very funny), which no list sees.

{pstd}
A word that the list does not know and that has a letter three times or more in a row is looked up again with two or
one of that letter: {it:baaaad} is read as {it:bad}, {it:goooood} as {it:good}. The extra letters add no strength.
Words the list knows are never changed. With {opt lexicon()} emoji are not read and words are taken as written;
{helpb tx_normalize:tx normalize} can write them out first.

{title:How to read the output}

{pstd}
On screen you see how many documents were scored and the mean of each new variable. With the built-in method four
variables are added:

{p2colset 5 22 24 2}{...}
{p2col:{it:sent_compound}}the overall score, from -1 (very negative) to 1 (very positive); 0 is neutral{p_end}
{p2col:{it:sent_pos}}the share of the text that is positive, 0 to 1{p_end}
{p2col:{it:sent_neu}}the share that is neutral{p_end}
{p2col:{it:sent_neg}}the share that is negative{p_end}
{p2colreset}{...}

{pstd}
With {opt lexicon()} there is one variable, {it:sent_score}, the mean over the sentences of the document. It has no
fixed range, because the values come from your list. The frame of {opt frame()} has {it:obs} (the number of the
observation), {it:sentence}, {it:words}, {it:score} and {it:text}.

{title:A worked example}

{pstd}
The commands under {it:Examples} below score 15 invented product reviews. The mean of {it:sent_compound} is 0.12. The
first review, "Absolutely wonderful kettle. It boils fast and looks great on the counter!", which has five stars, gets
0.64. The second, "Stopped working after two weeks. A complete waste of money.", with one star, gets -0.32. The third,
which only says what is in the box, gets 0. The fifth, with two stars, gets -0.41. Across all reviews the mean compound
score rises with the stars, from -0.43 for one star to 0.63 for five. These reviews were written to be clear cases, so
expect a much weaker relation on real text.

{title:What commonly goes wrong}

{phang}{bf:Irony and politeness.} {it:Great, another delay} reads as positive.{p_end}
{phang}{bf:Topic taken for tone.} A speech about war or illness uses negative words even when it is hopeful.{p_end}
{phang}{bf:Other languages.} The built-in list is English. Use {opt lexicon()} and {opt shifters()}.{p_end}
{phang}{bf:Long documents.} Averaging over many sentences pulls scores towards the middle; {opt whole} pushes them to the
ends. Report which you used.{p_end}
{phang}{bf:Comparing the two methods.} Scores from your own list are on a different scale from VADER's.{p_end}

{title:Technical details}

{pstd}
The VADER compound score is the sum of the adjusted word values, x, turned into x divided by the square root of
x squared plus 15. Sentences without words are left out of the average.

{pstd}
With your own list, a negator turns a value round ({it:not good}), an amplifier strengthens it ({it:very good}), a
de-amplifier weakens it ({it:slightly good}), and an adversative such as {it:but} shifts the weight: a word after it
counts 2 plus {opt adversative()} times as much, a word it follows almost not at all. An even number of negators
cancels out, and under a negator an amplifier works as a de-amplifier. A sentence's score is the sum divided by the
square root of its number of words. This is the method of the R package {it:sentimentr} (Rinker); with the same lists
the sentence scores agree, except for hyphenated words, which {cmd:tx} keeps as one word and {it:sentimentr} reads as
their parts.

{title:Stored results}

{p 4 4 2}{cmd:r(N)} and {cmd:r(mean_compound)}, {cmd:r(mean_pos)}, {cmd:r(mean_neu)} and {cmd:r(mean_neg)}; with
{opt lexicon()} {cmd:r(N)}, {cmd:r(mean_score)} and {cmd:r(N_sentences)}


{title:Examples}

{pstd}Click the commands in turn to run them.{p_end}

{p 8 12 2}{stata "tx webuse reviews, clear":. tx webuse reviews, clear}{p_end}
{p 8 12 2}{stata "tx sentiment, replace":. tx sentiment, replace}{p_end}
{p 8 12 2}{stata "list stars sent_compound review in 1/5":. list stars sent_compound review in 1/5}{p_end}


{title:Also see}

{pstd}
{helpb tx_dict:tx dict}, {helpb tx_dictlearn:tx dictlearn}, {helpb tx_sim:tx sim}, {helpb tx_strdist:tx strdist}, {helpb tx_reuse:tx reuse}, {helpb tx_dup:tx dup}, {helpb tx_annotate:tx annotate}, {helpb tx_geocode:tx geocode}, {helpb tx_tagger:tx tagger}, {helpb tx_assoc:tx assoc}; {helpb txtopical:all commands by topic}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
