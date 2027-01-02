{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##predict:[TX-4.5] Scale, classify and predict}

{pstd}{* txweb}On the web: {browse "https://txcommands.org/reference/scale.html":this command}. Worked examples with results: {browse "https://txcommands.org/tutorial-scaling.html":Tutorial 12, Placing documents on a line}.{p_end}

{title:Title}

{p 4 8 2}{cmd:tx scale} {hline 2} Place documents on one dimension

{title:Syntax}

{p 8 16 2}{cmd:tx scale} {ifin}{cmd:,} {opt dtm(matrix)} {opt gen:erate(newvar)} [{it:options}]

{p 8 16 2}{cmd:tx scale} {ifin}{cmd:,} {opt dtm(matrix)} {opt gen:erate(newvar)} {opt high(words)} {opt low(words)}
[{opt learn(matrix)} {opt dim:ensions(#)} {opt se(newvar)} {opt frame(name)} {opt replace}]

{title:Names in the syntax}{* txnames}

{phang}{cmd:dtm(matrix)} is the name you gave a word matrix with {cmd:tx dtm, name()}.{p_end}

{phang}{cmd:learn(matrix)} is the name you gave a word matrix with {cmd:tx dtm, name()}.{p_end}

{phang}{cmd:frame(name)} is a name you choose for a new Stata frame, a second dataset in memory, that receives the results; look at it with {cmd:frame} {it:name}{cmd:: list}. Your data stay as they are. {opt replace} overwrites a frame of that name.{p_end}

{title:Description}

{pstd}
{cmd:tx scale} answers the question: where does each document stand on one line, from one end to the other? Think of
speeches from left to right, or reviews from unhappy to happy. Every document gets a number, its {it:position}, worked
out from the words it uses. There are four ways to do this, and your options decide which one runs.

{phang}{bf:Wordfish} (Slapin and Proksch 2008) is used when you give neither {opt reference()} nor {opt high()} and
{opt low()}. It needs no coding. It finds the one dimension along which the use of words differs most. Which end is
which is arbitrary, and what the dimension means is for you to find out, from the documents at both ends and from the
words with large {it:beta}.{p_end}

{phang}{bf:Wordscores} (Laver, Benoit and Garry 2003), with {opt reference()}, starts from documents whose positions
you already know and scores the other documents by their words.{p_end}

{phang}{bf:Class affinity} (Perry and Benoit 2017), with {opt reference()} and {opt affinity}, starts from two groups
of documents and gives every document the share of the second group in the mixture of the two groups' words that fits it
best, between 0 and 1.{p_end}

{phang}{bf:Latent semantic scaling} (Watanabe 2021), with {opt high()} and {opt low()}, needs no coded documents. You
name a few words for each end, and it works out which other words belong with them.{p_end}

{title:When to use it}

{pstd}
Use Wordfish when you expect one main line of difference in your texts and have nothing coded, for example party
manifestos of one election. Use Wordscores or class affinity when some documents have a known position or a known side.
Use latent semantic scaling when you can name the ends in a few words. If you want categories rather than a line, use
{helpb tx_train:tx train}. If your texts differ in many directions at once, a topic model
({helpb tx_topics:tx topics}) describes them better than one line. For a ready-made word list see
{helpb tx_sentiment:tx sentiment}.

{title:Options}

{phang}{opt dtm(matrix)} the word matrix of {helpb tx_dtm:tx dtm} whose documents are placed. Required. Trimming rare
words, for example with {cmd:mindocfreq(5)}, is usual.{p_end}

{phang}{opt gen:erate(newvar)} the new variable with the positions. Required.{p_end}

{phang}{opt se(newvar)} also save the standard errors of the positions.{p_end}

{phang}{opt frame(name)} save what was estimated for each word in a new frame; see below. Read it before you trust the
scale.{p_end}

{phang}{opt replace} overwrite variables or the frame.{p_end}

{phang}{opt ref:erence(varname)} a numeric variable with the known scores of some documents, missing for all others.
This chooses Wordscores. At least two different scores are needed.{p_end}

{phang}{opt aff:inity} together with {opt reference()}, which must then take exactly two values: class affinity
scaling. It takes neither {opt rescaled()} nor {opt smooth()}.{p_end}

{phang}{opt res:caled(newvar)} Wordscores only. The scores of new documents bunch towards the middle. This variable
stretches them to the spread of the reference scores, as the authors propose. It is missing for the reference
documents.{p_end}

{phang}{opt smooth(#)} Wordscores only: added to every count of the reference documents. The default is 0. With a value
above 0, every word of the matrix gets a score, also a word that no reference document uses.{p_end}

{phang}{opt dir:ection(# #)} Wordfish only: the observation numbers of two documents; the first is to get the lower
value. Without it, the first document used is put below the second. Observation numbers depend on how the data are
sorted, so sort first.{p_end}

{phang}{opt maxit:er(#)} Wordfish only: the largest number of iterations. The default is 1000. Raise it if the command
says that it stopped before converging.{p_end}

{phang}{opt tol:erance(#)} Wordfish only: when to stop. The default is 1e-10.{p_end}

{phang}{opt high(words)} seed words for the high end. With {opt low()} this chooses latent semantic scaling. {cmd:*}
and {cmd:?} are allowed. Seed words that the matrix does not have are reported and skipped. Write them the way the
matrix holds its words, which matters when it was made with {cmd:stem}.{p_end}

{phang}{opt low(words)} seed words for the low end.{p_end}

{phang}{opt learn(matrix)} latent semantic scaling: the word matrix from which word meanings are learnt. The default is
{opt dtm()}. Meanings are best learnt from sentences, and from a lot of them: cut the texts with
{helpb tx_reshape:tx reshape}, make a second word matrix there and give it here.{p_end}

{phang}{opt dim:ensions(#)} latent semantic scaling: the number of dimensions of the word space, 2 to 1000, default
300. It cannot exceed one less than the number of documents or of words in {opt learn()}. With little text, try a
smaller number such as 50.{p_end}

{title:How to read the output}

{pstd}
The screen shows how many documents and words were used. Wordfish adds the number of iterations, Wordscores and class
affinity the number of reference documents. The positions are in the variable of {opt generate()}. With Wordfish and
latent semantic scaling they have mean 0 and standard deviation 1, so they are relative: a value of 0 is the average of
these documents, not a neutral point. With Wordscores they are on the scale of your reference scores, and with class
affinity between 0 and 1. Documents without words are left missing.

{pstd}
{opt se()} gives a standard error for each position. It reflects how much the document's words vary and how many there
are. It does not reflect doubt about whether the scale measures what you think it does. Wordfish standard errors also
take the word estimates as given.

{pstd}
The frame of {opt frame()} has one observation per word.

{p2colset 5 24 26 2}{...}
{p2col:Wordfish}{it:term}; {it:beta}, how strongly the word separates the two ends (the sign says which end); {it:psi},
how common the word is{p_end}
{p2col:Wordscores}{it:term}; {it:score}, the word's position on the reference scale{p_end}
{p2col:Class affinity}{it:term}; {it:p_low} and {it:p_high}, the word's share in the reference documents with the lower
and the higher value{p_end}
{p2col:Seed words}{it:word}; {it:count}, its uses in {opt learn()}; {it:score}, how much closer it is to the high seeds
than to the low ones; sorted from high to low{p_end}
{p2colreset}{...}

{title:A worked example}

{pstd}
The commands under {it:Examples} use the inaugural addresses of US presidents. The first scaling takes the 21 addresses
since 1945 and uses Wordfish; it converged after 161 iterations on 1,871 words. Truman (1949) comes out highest, at
2.14, and Trump (2025) lowest, at -1.65, with Eisenhower near Truman and Biden (2021) near Trump. The speeches before
1980 are mostly on one side and those after it on the other. So the main difference in the words is here one of time, not
of party. Nothing in the method says that the line must be the one you are interested in. The plot shows the positions
with their standard errors.

{pstd}
The last command uses all 60 addresses and places them between {it:good great prosperity} and {it:bad war danger}, with
the word space reduced to 50 dimensions. The variable {it:tone} is lowest for Madison in 1813 (-3.31), a wartime
address, and highest for Bush in 1989 (2.31). The seeds are general words and 60 speeches are very little text to learn
word meanings from, so take this as a demonstration of the command, not as a finding. With {opt frame()} you can see
which words pull each way.

{title:What commonly goes wrong}

{phang}{bf:Naming the dimension too quickly.} Wordfish always finds a line. It may be time, genre or length of speech
rather than left and right. Read the documents at both ends.{p_end}
{phang}{bf:Rare words with large beta.} Words used only a few times can have the largest {it:beta}. Trim rare words
with {cmd:tx dtm, mindocfreq()} and look at {it:psi} as well.{p_end}
{phang}{bf:Mixing kinds of text.} Speeches, press releases and manifestos differ mainly in style. Scale one kind of
text at a time.{p_end}
{phang}{bf:Seed words are not your concept.} A scale from seed words measures how much a text talks like the seeds,
which is not always what the seeds mean to you. Read the word scores before you use the scale.{p_end}
{phang}{bf:Bunched Wordscores.} Scores of new documents lie close together in the middle. This is a property of the
method; {opt rescaled()} stretches them, but then check the values, which can fall outside the reference range.{p_end}

{title:Technical details}

{pstd}
Wordfish models the count of word {it:w} in document {it:d} as Poisson with mean exp(alpha_d + psi_w + beta_w theta_d).
theta, the position, has mean 0 and standard deviation 1. beta has a normal prior with standard deviation 3 and theta
one with standard deviation 1. The starting values come from a correspondence analysis.

{pstd}
In Wordscores a word's score is the average of the reference scores, weighted by how large a share the word has in each
reference document. A document's score is the average score of its words, counting every use. Words without a score are
ignored.

{pstd}
Class affinity adds 0.5 to the count of every word when it forms the two groups' word shares, and 0.5 to both shares of
the mixture.

{pstd}
Latent semantic scaling takes a truncated singular value decomposition of the matrix of {opt learn()}. A word's score is
the mean cosine similarity of its vector with the high seeds minus that with the low seeds. A document's position is the
mean score of its words, then standardised.

{pstd}
Checks against the R package {it:quanteda.textmodels}: the results of {cmd:textmodel_wordscores()} and of
{cmd:textmodel_affinity()} are the same; Wordfish positions differed from {cmd:textmodel_wordfish()} by at most 0.0005
on the US inaugural addresses. With the same word matrices, latent semantic scaling agrees with {cmd:textmodel_lss()} of
the R package {it:LSX}.

{title:Stored results}

{p 4 4 2}{cmd:r(N)} documents and {cmd:r(N_terms)} words. Wordscores and class affinity also {cmd:r(N_reference)}.
Wordfish also {cmd:r(ll)} (log likelihood), {cmd:r(iterations)} and {cmd:r(converged)}. With latent semantic scaling,
{cmd:r(N_terms)} counts the words of {opt learn()}.


{title:Examples}

{pstd}Click the commands in turn to run them.{p_end}

{p 8 12 2}{stata "tx webuse inaugural, clear":. tx webuse inaugural, clear}{p_end}
{p 8 12 2}{stata "tx dtm, name(m) stopwords(english) numbers(drop) mindocfreq(5) replace":. tx dtm, name(m) stopwords(english) numbers(drop) mindocfreq(5) replace}{p_end}
{p 8 12 2}{stata "tx scale if year >= 1945, dtm(m) generate(pos) se(pos_se) replace":. tx scale if year >= 1945, dtm(m) generate(pos) se(pos_se) replace}{p_end}
{p 8 12 2}{stata "tx plot scale pos if year >= 1945, se(pos_se) label(docid)":. tx plot scale pos if year >= 1945, se(pos_se) label(docid)}{p_end}
{p 8 12 2}{stata "tx scale, dtm(m) high(good great prosperity) low(bad war danger) dimensions(50) generate(tone) replace":. tx scale, dtm(m) high(good great prosperity) low(bad war danger) dimensions(50) generate(tone) replace}{p_end}


{title:Also see}

{pstd}
{helpb tx_train:tx train}, {helpb tx_predict:tx predict}, {helpb tx_setup:tx setup}, {helpb tx_embed:tx embed}, {helpb tx_classify:tx classify}, {helpb tx_explain:tx explain}, {helpb tx_finetune:tx finetune}; {helpb txtopical:all commands by topic}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
