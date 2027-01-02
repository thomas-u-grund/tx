{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##predict:[TX-4.5] Scale, classify and predict}

{title:Title}

{p 4 8 2}{cmd:tx scale} {hline 2} Place documents on one dimension

{title:Syntax}

{p 8 16 2}{cmd:tx scale} {ifin}{cmd:,} {opt dtm(matrix)} {opt gen:erate(newvar)} [{it:options}]

{p 8 16 2}{cmd:tx scale} {ifin}{cmd:,} {opt dtm(matrix)} {opt gen:erate(newvar)} {opt high(words)} {opt low(words)}
[{opt learn(matrix)} {opt dim:ensions(#)} {opt se(newvar)} {opt frame(name)} {opt replace}]

{p2colset 5 30 32 2}{...}
{p2col:{opt ref:erence(varname)}}known scores of some documents; this chooses Wordscores{p_end}
{p2col:{opt aff:inity}}with {opt reference()} naming two groups: class affinity scaling{p_end}
{p2col:{opt se(newvar)}}standard errors{p_end}
{p2col:{opt res:caled(newvar)}}Wordscores: the other documents on the spread of the reference scores{p_end}
{p2col:{opt smooth(#)}}Wordscores: added to every count of the reference documents; default 0{p_end}
{p2col:{opt dir:ection(# #)}}Wordfish: the observation numbers of two documents, the first to get the lower value (they depend on how the data are sorted){p_end}
{p2col:{opt frame(name)}}frame with what was estimated for each word{p_end}
{p2col:{opt high(words)}}seed words for the high end of the scale; this chooses latent semantic scaling{p_end}
{p2col:{opt low(words)}}seed words for the low end{p_end}
{p2col:{opt learn(matrix)}}word matrix to learn word meanings from, usually of sentences; default {opt dtm()}{p_end}
{p2col:{opt dim:ensions(#)}}dimensions of the word space; default 300{p_end}
{p2col:{opt maxit:er(#)}}Wordfish: most iterations; default 1000{p_end}
{p2col:{opt tol:erance(#)}}Wordfish: when to stop; default 1e-10{p_end}
{p2col:{opt replace}}replace variables or frame{p_end}
{p2colreset}{...}

{title:Names in the syntax}{* txnames}

{phang}{cmd:dtm(matrix)} is the name you gave a word matrix with {cmd:tx dtm, name()}.{p_end}

{phang}{cmd:learn(matrix)} is the name you gave a word matrix with {cmd:tx dtm, name()}.{p_end}

{phang}{cmd:frame(name)} is a name you choose for a new Stata frame, a second dataset in memory, that receives the results; look at it with {cmd:frame} {it:name}{cmd:: list}. Your data stay as they are. {opt replace} overwrites a frame of that name.{p_end}

{title:Description}

{pstd}
{bf:Wordfish} (Slapin and Proksch 2008) finds, without any coding, the one dimension along which the use of words
differs most. Positions have mean 0 and standard deviation 1. Which end is which is arbitrary: without
{opt direction()} the first document used is put below the second. What the dimension means is for you to find out,
from the documents at both ends and from the words with large {it:beta}.

{pstd}
{bf:Wordscores} (Laver, Benoit and Garry 2003) starts from documents whose positions you know, given in
{opt reference()}, and scores the other documents by their words. Scores of new documents bunch towards the middle;
{opt rescaled()} stretches them as the authors propose. Words that no reference document uses are ignored. The reference
documents need at least two different scores.

{pstd}
{bf:Class affinity} (Perry and Benoit 2017), with {opt affinity}: {opt reference()} puts some documents in one of two
groups (it takes two values), and every document gets the share of the group with the higher value in the mixture of
the two groups' words that fits it best, between 0 and 1. Unlike Wordscores it does not bunch new documents in the
middle. The results are those of {cmd:textmodel_affinity()} of {it:quanteda.textmodels}.

{pstd}
{bf:Latent semantic scaling} (Watanabe 2021), with {opt high()} and {opt low()}, places documents on a scale that you
name by a few words for each end, without any coded documents. From the matrix in {opt learn()} it learns which words
are used alike, gives every word a score by how much closer it is to the high seeds than to the low ones, and gives every
document of {opt dtm()} the mean score of its words. Positions have mean 0 and standard deviation 1. {cmd:*} and {cmd:?}
are allowed in seed words; seeds that the matrix does not have are reported and skipped.

{pstd}
The word meanings are best learned from sentences, and from a lot of them: cut the texts with
{helpb tx reshape}, make a second word matrix there and give it in {opt learn()}. Read the frame of word scores before you
trust the scale. A scale from seed words measures how much a text talks like the seeds, which is not always what the seeds
mean to you. With the same word matrices the results agree with {cmd:textmodel_lss()} of the R package {it:LSX}.

{pstd}
All work on the word matrix of {helpb tx dtm}; trimming rare words is usual. Documents without words are left out.
Against {cmd:textmodel_wordscores()} of the R package {it:quanteda.textmodels} the results are the same; against
{cmd:textmodel_wordfish()} positions differed by at most 0.0005 on the US inaugural addresses.

{title:Stored results}

{p 4 4 2}{cmd:r(N)}, {cmd:r(N_terms)}; Wordscores {cmd:r(N_reference)}; Wordfish {cmd:r(ll)}, {cmd:r(iterations)},
{cmd:r(converged)}; latent semantic scaling only {cmd:r(N)} and {cmd:r(N_terms)}, the words of {opt learn()}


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
