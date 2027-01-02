{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##vectors:[TX-4.7] Word vectors and networks}

{pstd}{* txweb}On the web: {browse "https://txcommands.org/reference/vectors.html":this command}. Worked examples with results: {browse "https://txcommands.org/tutorial-vectors.html":Tutorial 20, Word vectors}.{p_end}

{title:Title}

{p 4 8 2}{cmd:tx vectors} {hline 2} Word vectors from your own texts

{title:Syntax}

{p 8 16 2}{cmd:tx vectors} {ifin}{cmd:,} {opt tok:ens(tokens)} {opt frame(name)} [{opt method(ppmi|glove|cbow|skipgram|dm|dbow)} {opt maxit:er(#)} {opt neg:ative(#)} {opt rate(#)} {opt samp:le(#)} {opt docv:ectors(stub)} {opt dim(#)} {opt w:indow(#)} {opt minc:ount(#)} {opt map} {opt seed(#)} {opt replace}]

{title:Names in the syntax}{* txnames}

{phang}{cmd:tokens(tokens)} is the name you gave the tokens with {cmd:tx token, name()}.{p_end}

{phang}{cmd:frame(name)} is a name you choose for a new Stata frame, a second dataset in memory, that receives the results; look at it with {cmd:frame} {it:name}{cmd:: list}. Your data stay as they are. {opt replace} overwrites a frame of that name.{p_end}

{title:Description}

{pstd}
{cmd:tx vectors} answers the question: which words are used in similar ways in your texts? It gives every word a
{it:vector}, a list of numbers (100 by default). Words that appear near the same words get vectors that are close. You
can then ask for the words closest to one word ({helpb tx_similar:tx similar}), put words together
({helpb tx_compose:tx compose}), or compare how a word is used in two groups ({helpb tx_embedreg:tx embedreg}).

{pstd}
With the default method, {cmd:ppmi}, every run of {opt window()} consecutive words of a document counts each pair of
words in it once. A pair seen more than {opt mincount()} times gets its pointwise mutual information, and the vectors
are the leading {opt dim()} left singular vectors of that matrix. This is the method of the {it:tidytext}, {it:widyr} and
{it:irlba} workflow in R, and gives the same similarities between words. It is not word2vec; for that use
{opt method(cbow)} or {opt method(skipgram)}.

{pstd}
{opt method(glove)} fits GloVe vectors (Pennington, Socher and Manning 2014) instead: words within {opt window()} of each
other add one over their distance, and vectors are fitted to the logarithms of these sums in {opt maxiter()} passes.

{pstd}
{opt method(cbow)} and {opt method(skipgram)} are word2vec (Mikolov et al. 2013) with negative sampling: the words
around a word predict it, or the word predicts them. {opt method(dm)} and {opt method(dbow)} are paragraph vectors
(doc2vec, Le and Mikolov 2014), which also learn a vector for every document.

{title:When to use it}

{pstd}
Use it when you have much text, thousands of documents at least, and want to know how words are used in {it:these}
texts. With less, the closest words change with {opt dim()}, with {opt seed()} (for the methods that use random
numbers) and with a few documents added or dropped. They then reflect the chance wording of single texts; do not read
them as the meaning of a word. For a small collection, pretrained vectors or a pretrained model ({helpb tx_embed:tx embed})
are an alternative. If you only want to know which words turn up in the same documents, {helpb tx_similar:tx similar}
with {opt dtm()} is simpler. For phrases that occur often, see {helpb tx_collocations:tx collocations}.

{title:Options}

{pstd}{it:if} and {it:in} restrict the documents from which the vectors are learnt, as if the tokens had been made from those observations. Document vectors are missing for observations left out.

{phang}{opt tok:ens(tokens)} the tokens made by {helpb tx_token:tx token}. Required. Stop words that you removed there
are closed over.{p_end}

{phang}{opt frame(name)} the new frame that receives the vectors. Required.{p_end}

{phang}{opt method(name)} {cmd:ppmi} (default), {cmd:glove}, {cmd:cbow}, {cmd:skipgram}, {cmd:dm} or {cmd:dbow}.{p_end}

{phang}{opt dim(#)} numbers per word, from 1 to 1000; default 100. A small vocabulary gives at most as many as there
are words.{p_end}

{phang}{opt w:indow(#)} how far apart two words may be and still count as near, from 2 to 100. Default 8 for
{cmd:ppmi} and {cmd:glove}, 5 for {cmd:cbow} and {cmd:dm}, 10 for {cmd:skipgram} and {cmd:dbow}.{p_end}

{phang}{opt minc:ount(#)} for {cmd:ppmi}, a pair of words must be seen more than # times; default 20. For the other
methods, a word must occur at least # times; default 5. Lower it for a small corpus.{p_end}

{phang}{opt maxit:er(#)} passes over the texts; default 25 for {cmd:glove} and 5 for word2vec and doc2vec. A small
corpus needs many more. {cmd:ppmi} has no passes.{p_end}

{phang}{opt neg:ative(#)} wrong words shown to the model for each right one; default 5. For {cmd:cbow},
{cmd:skipgram}, {cmd:dm} and {cmd:dbow} only, as are the next two.{p_end}

{phang}{opt rate(#)} learning rate at the start, the size of the steps by which the vectors move; default 0.05.{p_end}

{phang}{opt samp:le(#)} how readily frequent words are passed over; default 0.001, 0 for never.{p_end}

{phang}{opt docv:ectors(stub)} with {cmd:dm} and {cmd:dbow}, puts the vector of every document into new variables
{it:stub}1, {it:stub}2, ... of your data, for {helpb tx_similar:tx similar}, {helpb tx_train:tx train} or regression.{p_end}

{phang}{opt map} adds {it:x} and {it:y} to the frame, a two-dimensional picture of the vectors made with UMAP, a method
that tries to keep neighbours together. It needs more than a handful of words.{p_end}

{phang}{opt seed(#)} sets the random numbers of {cmd:glove}, word2vec, doc2vec and {opt map}; default 1. The default
method uses none.{p_end}

{phang}{opt replace} overwrites the frame and the variables of {opt docvectors()}.{p_end}

{title:How to read the output}

{pstd}
On screen is one line with the number of words and dimensions. The frame has one row per word, the most frequent first:

{p2colset 5 22 24 2}{...}
{p2col:{it:word}}the word{p_end}
{p2col:{it:count}}how often it occurs in the tokens{p_end}
{p2col:{it:v1}, {it:v2}, ...}the vector. The single columns have no meaning of their own, and the sign of each is
arbitrary; only the distances between words mean something{p_end}
{p2col:{it:x}, {it:y}}with {opt map}, the place of the word in the picture{p_end}
{p2colreset}{...}

{pstd}
Not every word of the tokens is in the frame: words that are too rare have no vector.

{title:A worked example}

{pstd}
The commands under {it:Examples} use the inaugural addresses of US presidents, with English stop words removed. The 60
speeches hold 67,181 tokens of 9,420 different words, and 3,980 of them get a vector of 100 numbers. The most frequent
are {it:people} (592 uses), {it:government} (575) and {it:us} (507).

{pstd}
The last command asks for the words closest to {it:freedom}. After the word itself come {it:mighty} and {it:ballot}
(cosine 0.93), {it:advance} (0.91) and {it:ideal} (0.84). These words are rare: {it:ballot} occurs 9 times,
{it:mighty} 14 times, {it:freedom} 188 times. Sixty speeches are far too little text for word vectors, and this is what
that looks like. The example shows the steps, not a finding about freedom.

{title:What commonly goes wrong}

{phang}{bf:Too little text.} With a few dozen or a few hundred documents the neighbours of a word are largely
chance.{p_end}
{phang}{bf:Rare words head the lists.} With {cmd:ppmi} pairs, not words, are counted, so a word that occurs a few times
can pass {opt mincount()}. Check the counts, or use {opt mincount()} of {helpb tx_similar:tx similar}.{p_end}
{phang}{bf:Close is not the same meaning.} Words with close vectors appear in similar company. Opposites such as
{it:war} and {it:peace} often do.{p_end}
{phang}{bf:Preparation.} Stop words, stemming and {opt window()} change the vectors. Report what you chose.{p_end}
{phang}{bf:Comparing with R.} The word2vec and doc2vec methods agree with R's {it:word2vec} and {it:doc2vec} in what is
close to what, not number by number: those packages draw their random numbers differently at every run.{p_end}

{title:Technical details}

{pstd}
For {cmd:ppmi} the pointwise mutual information of two words a and b is log10 of p(a,b)/(p(a)p(b)): p(a,b) is the share
of the pair among all pairs counted, p(a) the share of the word among all words. It is high when two words appear
together more often than their frequencies would suggest. Documents shorter than the window add no pairs.

{pstd}
Word2vec and doc2vec use one processor, so a seed gives the same vectors again. For them a document is one sentence.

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
