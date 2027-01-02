{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##measure:[TX-4.3] Measure}

{pstd}{* txweb}On the web: {browse "https://txcommands.org/reference/dictlearn.html":this command}. Worked examples with results: {browse "https://txcommands.org/tutorial-classify.html":Tutorial 15, Code by hand, train a classifier}.{p_end}

{title:Title}

{p 4 8 2}{cmd:tx dictlearn} {hline 2} Build a dictionary from an outcome or from seed words

{title:Syntax}

{p 8 16 2}{cmd:tx dictlearn} {it:outcome} {ifin}{cmd:,} {opt dtm(matrix)} {opt sav:ing(filename)} [{opt logit} {opt cat:egory(name)} {opt count:s} {opt seed(#)} {opt sel:ection(method)} {opt replace}]{p_end}
{p 8 16 2}{cmd:tx dictlearn} {ifin}{cmd:,} {opt tok:ens(tokens)} {opt seedw:ords(filename)} {opt sav:ing(filename)} [{opt w:indow(#)} {opt minc:ount(#)} {opt minp:airs(#)} {opt top(#)} {opt frame(name)} {opt replace}]

{title:Names in the syntax}{* txnames}

{phang}{cmd:dtm(matrix)} is the name you gave a word matrix with {cmd:tx dtm, name()}.{p_end}

{phang}{cmd:tokens(tokens)} is the name you gave the tokens with {cmd:tx token, name()}.{p_end}

{phang}{cmd:frame(name)} is a name you choose for a new Stata frame, a second dataset in memory, that receives the results; look at it with {cmd:frame} {it:name}{cmd:: list}. Your data stay as they are. {opt replace} overwrites a frame of that name.{p_end}

{title:Description}

{pstd}
{cmd:tx dictlearn} builds a dictionary for you, in one of two ways. The first starts from an outcome: you have a
variable, such as a hand code saying whether a message is a complaint, and you ask which words go with it. The second
starts from seed words: you give a few words for each concept, and the command finds other words that keep company
with them. Either way the result is a file that {helpb tx_dict:tx dict} can read, so you can look at it, edit it and
use it on other texts.

{title:When to use it}

{pstd}
Use the outcome form when you have coded or measured documents and want a short, readable word list that predicts the
code. If you only care about predicting and not about the words, {helpb tx_classify:tx classify} is usually the better
tool. Use the seed form when you have no outcome but know some words for each concept. To see which words differ
between two groups without building a score, use {helpb tx_keyness:tx keyness}.

{title:From an outcome}

{pstd}
The command runs Stata's {helpb lasso} of the outcome on the share of each word in each document. The lasso is a
regression that sets most coefficients to exactly zero. The words it keeps, with their coefficients as weights, are
saved as a dictionary. With {opt logit} the outcome is 0 or 1; without it the regression is linear.

{pstd}
The score that {cmd:tx dict} gives with these weights, plus the constant shown on screen, is the lasso prediction (the
log odds with {opt logit}). Trim the matrix first ({opt mindocfreq()}, stop words): every word is a variable.

{title:From seed words}

{pstd}
No outcome is needed: give a few words for each category in a dictionary file ({opt seedwords()}), and the words that
keep company with them are added. Seed words must be single words. For every word and category, {cmd:tx dictlearn}
computes how much more often the word is found near the seed words than chance would have it, as the normalised
pointwise mutual information, a number between -1 and 1. A word goes to its best category if the value is above 0, the
word occurs at least {opt mincount(#)} times and is seen near the seeds at least {opt minpairs(#)} times. Remove stop
words when making the tokens, and read the list before using it: words that keep company are not always words that
mean the same.

{title:Options}

{pstd}
{bf:Both forms}

{phang}{opt saving(filename)} is required: the dictionary file to write.{p_end}

{phang}{opt replace} overwrites that file, and a frame of the name given in {opt frame()}.{p_end}

{pstd}
{bf:From an outcome}

{phang}{opt dtm(matrix)} is required: the word matrix of {helpb tx_dtm:tx dtm} whose words are the predictors. Matrices
made with {opt ngrams()} or {opt characters()} are refused, as {cmd:tx dict} cannot score with them.{p_end}

{phang}{opt logit} is for an outcome coded 0 and 1.{p_end}

{phang}{opt category(name)} is the category name written to the file; the default is the name of the outcome.{p_end}

{phang}{opt counts} uses the count of each word instead of its share of the document. Counts grow with the length of a
document; shares are the default.{p_end}

{phang}{opt seed(#)} is the random-number seed of the lasso; default 1.{p_end}

{phang}{opt selection(method)} is passed to {cmd:lasso}. The default is {cmd:selection(cv)}, cross-validation; where
that finds no best penalty, {cmd:selection(plugin)} is used instead and a note says so.{p_end}

{pstd}
{bf:From seed words}

{phang}{opt tokens(tokens)} is required: the tokens of {helpb tx_token:tx token}.{p_end}

{phang}{opt seedwords(filename)} is required: a dictionary file with the words you start from.{p_end}

{phang}{opt window(#)}: two words count as near if they are at most this many positions apart in a document; default
5.{p_end}

{phang}{opt mincount(#)}: the least number of times a word must occur; default 10.{p_end}

{phang}{opt minpairs(#)}: the least number of times it must be seen near the seeds; default 3.{p_end}

{phang}{opt top(#)}: how many words to keep for each category, after the seeds; default 30.{p_end}

{phang}{opt frame(name)} puts the words found in a frame.{p_end}

{title:How to read the output}

{pstd}
From an outcome, the screen says how many documents and words went in and how many words the lasso kept. It then
prints a {cmd:tx dict} command and a constant. Use exactly that command to score documents: the text has to be cut
into words as it was for the matrix (stemming, stop words and so on). The same command is kept in {cmd:r(score)}.
A share is of all words of a document, also of words trimmed off the matrix. Documents that are not in the matrix are
not used. A positive weight means that the word goes with a higher value of the outcome, a negative one with a lower
value.

{pstd}
From seed words, the screen says how many words were found. The file holds the seeds followed by the words found. The
frame of {opt frame()} has {it:category}, {it:term}, {it:npmi} (the closeness to the seeds, higher is closer),
{it:pairs} (how often the word was seen near them) and {it:count} (how often it occurs).

{title:A worked example}

{pstd}
The commands under {it:Examples} below use 2,000 invented customer messages, of which the variable {cmd:truth} says
whether each is a complaint. The matrix has 82 words. Cross-validation finds no best penalty here (Stata prints a
message saying so), so the command uses the plug-in rule, and the lasso keeps 14 words. The printed command is
{cmd:tx dict message using complaint_words.tsv, generate(s_) proportion stem stopwords(english)}, with the constant
0.709. Among the largest weights, {it:pleas} (the stem of {it:please}) and {it:add} count against a complaint, and
{it:order}, {it:work} and {it:monday} for it. The next command scores the messages: the mean of {cmd:d_truth} is -0.82
for messages that are not complaints and 0.16 for complaints. Add the constant to get the log odds.

{pstd}
Testing a list on the same messages it was learnt from flatters it. Keep some documents aside with {it:if} and check
the scores there. The last command, with {cmd:seeds.csv}, needs a file of seed words that you write yourself.

{title:What commonly goes wrong}

{phang}{bf:Words that stand for something else.} The lasso takes any word that helps predict, including names, dates and
signatures. Read the list and ask whether each word belongs to your concept.{p_end}
{phang}{bf:Scoring text cut differently.} A list learnt on stems scores nothing like it on whole words. Use the printed
command as it is.{p_end}
{phang}{bf:Forgetting the constant.} The score alone is not the prediction.{p_end}
{phang}{bf:Too many words.} With a large matrix the lasso is slow and may exceed the number of variables Stata allows.
Trim with {opt mindocfreq()} or {opt maxterms()} in {helpb tx_dtm:tx dtm}.{p_end}
{phang}{bf:Seeds that are too rare.} If the seed words hardly occur, few words pass {opt minpairs()}.{p_end}

{title:Technical details}

{pstd}
For a word and a category, let p(w,c) be the share of all pairs of nearby words in which the word is beside a seed of
the category, and p(w) and p(c) the shares of the pairs with the word and with a seed. The normalised pointwise mutual
information is ln[p(w,c)/(p(w)p(c))] divided by -ln p(w,c).

{title:Stored results}

{p 4 4 2}From an outcome: {cmd:r(N)} (documents), {cmd:r(N_words)} (words kept), {cmd:r(constant)} and
{cmd:r(score)} (the {cmd:tx dict} command). From seed words: {cmd:r(N)} (documents) and {cmd:r(N_words)} (words
found).


{title:Examples}

{pstd}Click a command to run it. Those that are not underlined need a file, model or package of your own.{p_end}

{p 8 12 2}{stata "tx webuse messages, clear":. tx webuse messages, clear}{p_end}
{p 8 12 2}{stata "tx dtm, name(m) stopwords(english) stem replace":. tx dtm, name(m) stopwords(english) stem replace}{p_end}
{p 8 12 2}{stata "tx dictlearn truth, dtm(m) logit saving(complaint_words.tsv) replace":. tx dictlearn truth, dtm(m) logit saving(complaint_words.tsv) replace}{p_end}
{p 8 12 2}{stata "tx dict using complaint_words.tsv, generate(d_) proportion replace":. tx dict using complaint_words.tsv, generate(d_) proportion replace}{p_end}
{p 8 12 2}{cmd:. tx dictlearn, tokens(w) seedwords(seeds.csv) saving(more.tsv)}{p_end}


{title:Also see}

{pstd}
{helpb tx_dict:tx dict}, {helpb tx_sentiment:tx sentiment}, {helpb tx_sim:tx sim}, {helpb tx_strdist:tx strdist}, {helpb tx_reuse:tx reuse}, {helpb tx_dup:tx dup}, {helpb tx_annotate:tx annotate}, {helpb tx_geocode:tx geocode}, {helpb tx_tagger:tx tagger}, {helpb tx_assoc:tx assoc}; {helpb txtopical:all commands by topic}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
