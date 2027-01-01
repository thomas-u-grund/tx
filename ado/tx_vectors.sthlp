{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##vectors:[TX-2.6] Word vectors and networks}

{title:Title}

{p 4 8 2}{cmd:tx vectors} {hline 2} Word vectors from your own texts

{title:Syntax}

{p 8 16 2}{cmd:tx vectors}{cmd:,} {opt tok:ens(tokens)} {opt frame(name)} [{opt method(ppmi|glove|cbow|skipgram|dm|dbow)} {opt maxit:er(#)} {opt neg:ative(#)} {opt rate(#)} {opt samp:le(#)} {opt docv:ectors(stub)} {opt dim(#)} {opt w:indow(#)} {opt minc:ount(#)} {opt map} {opt seed(#)} {opt replace}]

{title:Names in the syntax}{* txnames}

{phang}{cmd:tokens(tokens)} is the name you gave the tokens with {cmd:tx token, name()}.{p_end}

{phang}{cmd:frame(name)} is a name you choose for a new Stata frame, a second dataset in memory, that receives the results; look at it with {cmd:frame} {it:name}{cmd:: list}. Your data stay as they are. {opt replace} overwrites a frame of that name.{p_end}

{title:Description}

{pstd}
Words that appear near the same words get vectors that are close. Every run of {opt window()} consecutive words of
a document counts each pair of words in it once. A pair seen more than {opt mincount()} times gets its pointwise
mutual information, log10 of p(a,b)/(p(a)p(b)), and the vectors are the leading {opt dim()} left singular vectors
of that matrix. This is the method of the {it:tidytext}, {it:widyr} and {it:irlba} workflow in R, and gives the same
similarities between words. Because pairs and not words are counted, a word that occurs a few times can pass
{opt mincount()}, and rare words can then head the lists of {helpb tx similar}: check their counts in the frame. It is not word2vec; for that use {opt method(cbow)} or {opt method(skipgram)}.

{pstd}
{opt method(glove)} fits GloVe vectors (Pennington, Socher and Manning 2014) instead: words within {opt window()} of each
other add one over their distance, and vectors are fitted to the logarithms of these sums in {opt maxiter()}
passes (default 25). Here {opt mincount()} is how often a word must occur, default 5.

{pstd}
{opt method(cbow)} and {opt method(skipgram)} are word2vec (Mikolov et al. 2013) with negative sampling: the words around
a word predict it, or the word predicts them. {opt method(dm)} and {opt method(dbow)} are paragraph vectors (doc2vec, Le
and Mikolov 2014), which also learn a vector for every document; {opt docvectors(stub)} puts it into variables {it:stub}1,
{it:stub}2, ... of the data, for {helpb tx similar}, {helpb tx train} or regression. A document is one sentence. These
methods use one processor, so a seed gives the same vectors again. They agree with R's {it:word2vec} and {it:doc2vec}
in what is close to what, not number by number: those packages draw their random numbers differently at every run.

{pstd}
The frame gets one row per word, the most frequent first, with {it:word}, {it:count} and {it:v1}, {it:v2}, ...
The sign of each vector column is arbitrary. Documents shorter than the window add no pairs. Stop words removed by
{helpb tx token} are closed over.

{pstd}
Vectors need a lot of text: thousands of documents at least. With less, the closest words change with {opt seed()}, with
{opt dim()} and with a few documents added or dropped, and reflect the chance wording of single texts; do not read them
as the meaning of a word. Pretrained models ({helpb tx embed}) are an alternative.

{title:Options}

{pstd}{opt dim(#)}; default 100. {opt window(#)}; default 8 (cbow and dm 5, skipgram and dbow 10). {opt mincount(#)};
default 20 (5 for the other methods); lower it for a small corpus. {opt maxiter(#)}; passes over the texts, default 25
(glove) and 5 (word2vec, doc2vec); a small corpus needs many more. {opt negative(#)} wrong words per right one, default 5;
{opt rate(#)} learning rate at the start, default 0.05; {opt sample(#)} how readily frequent words are passed over, default
0.001, 0 for never.

{pstd}{opt map} adds {it:x} and {it:y}, a two-dimensional picture of the vectors made with UMAP; {opt seed(#)} sets its
random numbers.

{title:Stored results}

{p 4 4 2}{cmd:r(N_words)}, {cmd:r(N_dim)}, {cmd:r(N_pairs)} (cells of the matrix)


{title:Examples}

{pstd}Click the commands in turn to run them.{p_end}

{p 8 12 2}{stata "tx webuse inaugural, clear":. tx webuse inaugural, clear}{p_end}
{p 8 12 2}{stata "tx token, name(w) stopwords(english) replace":. tx token, name(w) stopwords(english) replace}{p_end}
{p 8 12 2}{stata "tx vectors, tokens(w) frame(v) replace":. tx vectors, tokens(w) frame(v) replace}{p_end}
{p 8 12 2}{stata "tx similar freedom, vectors(v) top(8)":. tx similar freedom, vectors(v) top(8)}{p_end}


{title:Also see}

{pstd}
{helpb tx_similar:tx similar}, {helpb tx_compose:tx compose}, {helpb tx_analogy:tx analogy}, {helpb tx_embedreg:tx embedreg}, {helpb tx_network:tx network}, {helpb tx_blockmodel:tx blockmodel}, {helpb tx_discourse:tx discourse}; {helpb txtopical:all commands by topic}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
