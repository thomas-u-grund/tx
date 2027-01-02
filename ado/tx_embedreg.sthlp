{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##vectors:[TX-4.7] Word vectors and networks}

{pstd}{* txweb}On the web: {browse "https://txcommands.org/reference/embedreg.html":this command}. Worked examples with results: {browse "https://txcommands.org/tutorial-vectors.html":Tutorial 20, Word vectors}.{p_end}

{title:Title}

{p 4 8 2}{cmd:tx embedreg} {hline 2} Does a word mean something different from one group to another?

{title:Syntax}

{p 8 16 2}{cmd:tx embedreg} {it:word} [{it:word ...}] {ifin}{cmd:,} {opt tok:ens(tokens)} {opt vec:tors(frame)} [{it:options}]

{title:Names in the syntax}{* txnames}

{phang}{cmd:tokens(tokens)} is the name you gave the tokens with {cmd:tx token, name()}.{p_end}

{phang}{cmd:vectors(frame)} is the frame of word vectors made by {cmd:tx vectors, frame()}.{p_end}

{title:Description}

{pstd}
{cmd:tx embedreg} answers the question: is a word used differently by one group than by another? It is embedding
regression (Rodriguez, Spirling and Stewart 2023). Every time {it:word} occurs, the words around it say how it is used
there: their vectors are averaged, and the average is taken through a linear map (a la carte embedding, Khodak et al.
2018). The result is one vector per occurrence. These vectors are regressed on the variables of {opt by()}, which are
read from the data at the occurrence's document. {it:word} may hold {cmd:*} and {cmd:?}; several words are treated as
one.

{pstd}
Without {opt by()} there is no regression, and the words nearest to the average use are listed.

{title:When to use it}

{pstd}
Use it when two groups use the same word and you want to know whether they use it in the same surroundings: {it:immigrant}
in two parties, {it:government} before and after a war. It needs word vectors, and the word must occur often enough in
enough documents. To learn which words a group uses more than another, use {helpb tx_keyness:tx keyness}. To see the
passages, use {helpb tx_kwic:tx kwic}; always read some before you explain a difference.

{title:Options}

{phang}{opt tok:ens(tokens)} the tokens of {helpb tx_token:tx token}. Required. Keep stop words and do not stem if the
vectors have neither removed nor stems.{p_end}

{phang}{opt vec:tors(frame)} a frame with a variable {cmd:word} and variables {cmd:v1}, {cmd:v2}, ..., as
{helpb tx_vectors:tx vectors} makes. Required. Vectors trained elsewhere on much more text, such as GloVe, can be loaded
into such a frame, and are the better choice for a small collection.{p_end}

{phang}{opt by(varlist)} what may explain the use of the word; factor variables are allowed.{p_end}

{phang}{opt w:indow(#)} words on either side that make up the context; default 6.{p_end}

{phang}{opt notran:sform} use the plain mean of the context vectors, without the estimated map.{p_end}

{phang}{opt minc:ount(#)} the map is estimated from words that occur at least this often; default 5.{p_end}

{phang}{opt perm:utations(#)} permutations for the p-values; default 1000; 0 for none.{p_end}

{phang}{opt seed(#)} the random numbers of the permutations; default 1.{p_end}

{phang}{opt cl:uster(varname)} permute and leave out clusters of documents, such as speakers; default: documents. With
{opt by()}.{p_end}

{phang}{opt occ:urrences} permute and leave out single occurrences, as {it:conText} does; see below. With
{opt by()}.{p_end}

{phang}{opt l:evel(#)} level of the confidence intervals; default 95, or as set by {cmd:set level}.{p_end}

{phang}{opt near:est(#)} words listed for each side; default 10.{p_end}

{phang}{opt nearv:ars(varlist)} list words only for these variables of {opt by()}, as written there
({cmd:nearvars(region)}) or in the table ({cmd:nearvars(2.region)}). Useful with a factor with many levels, where a
large {opt nearest()} makes a very long frame.{p_end}

{phang}{opt nearm:in(#)} list only words that occur at least # times in the tokens.{p_end}

{phang}{opt comp:are(words)} list these words, with {cmd:cosine} and signed {cmd:difference} from the other side,
instead of the nearest ones.{p_end}

{phang}{opt mind:ocs(#)} leave out factor levels with fewer than # documents (clusters, occurrences) that hold the
word.{p_end}

{phang}{opt frame(name)} frame with the nearest words. With {opt by()}, needed for {opt nearmin()}, {opt compare()} and
{opt nearvars()}.{p_end}

{phang}{opt replace} replace the frame.{p_end}

{title:How to read the output}

{pstd}
Above the table: the number of occurrences, the documents that hold them, the dimensions, the number of words behind the
map, and what was permuted. The table has one row per variable:

{p2colset 5 22 24 2}{...}
{p2col:{it:norm}}the size of the difference: the squared length of the coefficient vector less the part that sampling
alone would give, so it can be slightly negative when there is no difference{p_end}
{p2col:{it:std. err.}}how much the norm would differ in another sample of documents{p_end}
{p2col:{it:conf. interval}}norm plus and minus that uncertainty{p_end}
{p2col:{it:p}}from the permutations: the share of random re-assignments with a norm at least as large{p_end}
{p2colreset}{...}

{pstd}
A larger norm means a larger difference in how the word is used. Norms can be compared between variables of one
regression, but their size has no meaning on its own. They can be very small numbers, as the vectors of
{helpb tx_vectors:tx vectors} are; the table then shows them with an exponent.

{pstd}
The frame holds for each variable the words near the use of {it:word} at its high and at its low value (0 and 1, or a
standard deviation below and above the mean) that are most nearer to that side than to the other:

{p2colset 5 22 24 2}{...}
{p2col:{it:term}}the variable{p_end}
{p2col:{it:at}}{it:low} or {it:high}{p_end}
{p2col:{it:rank}}1 for the word that sets the side apart most{p_end}
{p2col:{it:word}}the word{p_end}
{p2col:{it:cosine}}its cosine with the use on that side{p_end}
{p2col:{it:difference}}that cosine less the cosine with the other side{p_end}
{p2colreset}{...}

{pstd}
{cmd:r(b)} holds the coefficient vectors themselves, one row per variable and {cmd:_cons} last, one column per
dimension. They keep the direction that the norm loses.

{title:A worked example}

{pstd}
The commands under {it:Examples} ask whether {it:government} is used differently in inaugural addresses since 1945
({cmd:modern} = 1) than before. The word occurs 575 times in 53 of the 60 speeches. The map is estimated from 2,654
words. The norm of {cmd:modern} is 0.0012 with standard error 0.0006 and interval -0.0001 to 0.0024. The p-value is
shown as 0.000: none of the 1,000 permutations reached a norm that large. The interval includes 0 although p is small.
This is no contradiction: the interval is not a test.

{pstd}
The frame then shows the words on each side. Before 1945 ({it:low}) they include {it:general}, {it:principles},
{it:promote}, {it:executive} and {it:welfare}; since 1945 ({it:high}) {it:nothing}, {it:succeed}, {it:resolve},
{it:build} and {it:join}. This suggests a shift in how presidents speak about government, but much else changed over
those years too, and the vectors come from only 60 speeches. Read the passages before you draw a conclusion.

{title:Levels with few documents}

{pstd}
What can be estimated depends on the documents that hold the word. A level of a factor variable that none of them has is
left out, with a note. A level that only one of them has gets no standard error and no interval, because the jackknife
cannot leave that document out, and its norm is unreliable; when it is the base level, this holds for all levels of the
variable. A note names levels with fewer than 5 documents (clusters, with {opt cluster()}; occurrences, with
{opt occurrences}). {opt mindocs(#)} leaves their documents out.

{title:Standard errors and p-values}

{pstd}
The standard error is not the basis of a test: the norm divided by its standard error is not a {it:z} statistic, and an
interval that leaves out 0 is not a test result. To test for a difference use the p-value.

{pstd}
The variables of {opt by()} describe documents, and the occurrences within a document are alike. So whole documents are
kept together: standard errors are from a jackknife that leaves out one document at a time (in 1,000 random groups of
documents when there are more), p-values from giving each document the values of another one, and the norm takes off a
cluster-robust estimate of the sampling variance. With several variables their values are permuted together, so that
each p-value is computed as if none of the variables of {opt by()} mattered.

{pstd}
Documents are often not independent either: the speeches of one speaker, the reviews of one firm. Name that level in
{opt cluster()}, and it is kept together instead. The variables of {opt by()} must then be the same throughout each
cluster; when they are not (speeches of one speaker before and after an election), only {cmd:permutations(0)} is
allowed with that {opt cluster()}, which gives jackknife standard errors and no p-values.

{pstd}
{opt occurrences} treats every occurrence as independent, as {cmd:conText()} of the R package {it:conText} does. When
documents hold several occurrences, its standard errors are too small and its p-values reject far too often.

{pstd}
A p-value answers whether the difference is larger than between groups of documents drawn at random. It does not show
that the difference is caused by the variable, or that the groups differ in meaning rather than in topic. With few
clusters the p-values are coarse and the standard errors unreliable. Clusters of very different sizes, or a dependence
above the level of {opt cluster()}, can still make them too small. As a check on your own data, give documents (or
clusters) random groups several times: p below .05 should appear about once in twenty.

{title:What commonly goes wrong}

{phang}{bf:Judging by the interval.} Use the p-value to test for a difference.{p_end}
{phang}{bf:Rare words in the frame.} Misspellings from scanned texts and other rare words can head the lists. Use
{opt nearmin()}.{p_end}
{phang}{bf:Tokens and vectors prepared differently.} If the tokens are stemmed but the vectors are not, few words
match.{p_end}
{phang}{bf:Small collections.} Vectors made from little text give unreliable neighbours. Consider vectors trained on
much more text.{p_end}
{phang}{bf:Topic taken for meaning.} A difference in surroundings can come from what the documents are about.{p_end}

{title:Technical details}

{pstd}
The map uses all the tokens of {opt tokens()}, not only the documents chosen by {it:if} and {it:in}. It depends on the
tokens, the vectors, {opt window()} and {opt mincount()} only, so it is estimated once and kept until the plugin is
unloaded or one of these changes. It is estimated from your texts when they have at least twice as many words with
vectors as the vectors have dimensions; otherwise the plain mean is used, and the command says so.

{pstd}
With {opt occurrences}, the same vectors and no map, the norms, standard errors and intervals agree with {cmd:conText()}
of the R package {it:conText}. The map is estimated here with words weighted by the logarithm of their counts, so
results with it differ.

{title:Stored results}

{p 4 4 2}{cmd:r(N)} occurrences, {cmd:r(N_docs)}, {cmd:r(N_dim)}, {cmd:r(N_map)} words behind the map (0: none), and
with {opt by()} {cmd:r(N_clust)} documents or clusters and the matrices {cmd:r(table)} (columns {it:norm}, {it:se},
{it:lower}, {it:upper}, {it:p}) and {cmd:r(b)}


{title:Examples}

{pstd}Click the commands in turn to run them.{p_end}

{p 8 12 2}{stata "tx webuse inaugural, clear":. tx webuse inaugural, clear}{p_end}
{p 8 12 2}{stata "tx token, name(w) stopwords(english) replace":. tx token, name(w) stopwords(english) replace}{p_end}
{p 8 12 2}{stata "tx vectors, tokens(w) frame(v) replace":. tx vectors, tokens(w) frame(v) replace}{p_end}
{p 8 12 2}{stata "generate modern = year >= 1945":. generate modern = year >= 1945}{p_end}
{p 8 12 2}{stata "tx embedreg government, tokens(w) vectors(v) by(modern) frame(near) replace":. tx embedreg government, tokens(w) vectors(v) by(modern) frame(near) replace}{p_end}
{p 8 12 2}{stata "frame near: list, sepby(at)":. frame near: list, sepby(at)}{p_end}


{title:Also see}

{pstd}
{helpb tx_vectors:tx vectors}, {helpb tx_similar:tx similar}, {helpb tx_compose:tx compose}, {helpb tx_analogy:tx analogy}, {helpb tx_network:tx network}, {helpb tx_blockmodel:tx blockmodel}, {helpb tx_discourse:tx discourse}; {helpb txtopical:all commands by topic}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
