{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##measure:[TX-4.3] Measure}

{title:Title}

{p 4 8 2}{cmd:tx sentiment} {hline 2} Sentiment of each document

{title:Syntax}

{p 8 16 2}{cmd:tx sentiment} [{it:textvar}] {ifin} [{cmd:,} {opt gen:erate(prefix)} {opt whole} {opt replace}]

{p 8 16 2}{cmd:tx sentiment} [{it:textvar}] {ifin}{cmd:,} {opt lex:icon(filename)} [{opt shift:ers(filename)} {opt bef:ore(#)} {opt aft:er(#)}
{opt amp:lifier(#)} {opt adv:ersative(#)} {opt frame(name)} {opt gen:erate(prefix)} {opt replace}]

{p2colset 5 30 32 2}{...}
{p2col:{opt gen:erate(prefix)}}default {cmd:sent_}{p_end}
{p2col:{opt whole}}score each document as one unit{p_end}
{p2colreset}{...}

{title:Names in the syntax}{* txnames}

{phang}{cmd:frame(name)} is a name you choose for a new Stata frame, a second dataset in memory, that receives the results; look at it with {cmd:frame} {it:name}{cmd:: list}. Your data stay as they are. {opt replace} overwrites a frame of that name.{p_end}

{title:Description}

{pstd}
Scores English text with VADER (Hutto and Gilbert 2014), a word list with rules for negation, intensifiers, capitals and punctuation that was built for short social media texts. Four variables are added: {it:compound}, from -1 to 1, and the shares {it:pos}, {it:neu} and {it:neg}.

{pstd}
By default each sentence is scored and the scores are averaged over the sentences of the document. With {opt whole} the numbers are those of the Python package vaderSentiment 3.3.2 applied to the whole text (except where the next section says that tx reads more); in long texts its compound score is pushed towards -1 or 1.

{title:Emoji, emoticons and drawn-out words}

{pstd}
Emoticons in the VADER list, such as {it::)} and {it::(}, are read as they stand. Emoji are read by their names, as
vaderSentiment does: a face with tears of joy counts {it:tears} and {it:joy}. Many names hold no word of the list, and a
broken heart counts its {it:heart}. tx therefore gives these a value of its own, on the scale of the list (-4 to 4):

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
one of that letter: {it:baaaad} is read as {it:bad}, {it:goooood} as {it:good}. The extra letters add no strength. Words
the list knows are never changed. All of this applies to the built-in scorer only: with {opt lexicon()} emoji are not
read and words are taken as written; {helpb tx_normalize:tx normalize} can write them out first.

{pstd}
Check the scores against hand codes of your own texts before relying on them: see {helpb tx validate}.

{title:Your own word list}

{pstd}
With {opt lexicon(filename)}, sentences are scored from your own list, one {cmd:word,value} on each line; the word may be a
phrase. Words nearby change the value: a {it:negator} turns it round ({it:not good}), an {it:amplifier} strengthens it
({it:very good}), a {it:de-amplifier} weakens it ({it:slightly good}), and an {it:adversative} such as {it:but} shifts the weight:
a word after it counts 2 plus {opt adversative()} times as much, a word it follows almost not at all. The {opt before()}
words in front and the {opt after()} words behind are looked at. Where there is a comma, semicolon or colon before or
after the word, the words from that mark are looked at instead, however many they are. A sentence's score is the sum divided by the square root of its number
of words; {it:prefix}{cmd:score} is the mean over the sentences of the document, and {opt frame()} has every sentence.
This is the method of the R package {it:sentimentr} (Rinker); with the same lists the sentence scores agree, except
for hyphenated words, which {cmd:tx} keeps as one word and {it:sentimentr} reads as their parts.

{pstd}
An English list of shifters is built in. {opt shifters(filename)} replaces it: lines of {cmd:word,type} with type
{cmd:negator}, {cmd:amplifier}, {cmd:deamplifier} or {cmd:adversative}. {opt amplifier()} (default 0.8) and
{opt adversative()} (default 0.25) set the strengths. For other languages give both files.

{title:Stored results}

{p 4 4 2}{cmd:r(N)}, {cmd:r(mean_compound)}, {cmd:r(mean_pos)}, {cmd:r(mean_neu)} and {cmd:r(mean_neg)}; with {opt lexicon()} {cmd:r(mean_score)} and {cmd:r(N_sentences)}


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
