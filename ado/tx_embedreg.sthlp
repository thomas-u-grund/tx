{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##vectors:[TX-2.6] Word vectors and networks}

{title:Title}

{p 4 8 2}{cmd:tx embedreg} {hline 2} Does a word mean something different from one group to another?

{title:Syntax}

{p 8 16 2}{cmd:tx embedreg} {it:word} [{it:word ...}] {ifin}{cmd:,} {opt tok:ens(tokens)} {opt vec:tors(frame)} [{it:options}]

{p2colset 5 30 32 2}{...}
{p2col:{opt by(varlist)}}what may explain the use of the word; factor variables are allowed{p_end}
{p2col:{opt w:indow(#)}}words on either side that make up the context; default 6{p_end}
{p2col:{opt notran:sform}}use the plain mean of the context vectors, without the estimated map{p_end}
{p2col:{opt minc:ount(#)}}the map is estimated from words that occur at least this often; default 5{p_end}
{p2col:{opt perm:utations(#)}}permutations for the p-values; default 1000; 0 for none{p_end}
{p2col:{opt seed(#)}}of the permutations; default 1{p_end}
{p2col:{opt cl:uster(varname)}}permute and leave out clusters of documents, such as speakers; default: documents{p_end}
{p2col:{opt occ:urrences}}permute and leave out single occurrences, as {it:conText} does; see below{p_end}
{p2col:{opt l:evel(#)}}of the confidence intervals{p_end}
{p2col:{opt near:est(#)}}words listed in the frame for each side; default 10{p_end}
{p2col:{opt nearv:ars(varlist)}}list words only for these variables of {opt by()}{p_end}
{p2col:{opt nearm:in(#)}}list only words that occur at least # times in the tokens{p_end}
{p2col:{opt comp:are(words)}}list these words, with cosine and difference, instead of the nearest ones{p_end}
{p2col:{opt mind:ocs(#)}}leave out factor levels with fewer than # documents that hold the word{p_end}
{p2col:{opt frame(name)}}frame with the nearest words{p_end}
{p2col:{opt replace}}replace the frame{p_end}
{p2colreset}{...}

{title:Names in the syntax}{* txnames}

{phang}{cmd:tokens(tokens)} is the name you gave the tokens with {cmd:tx token, name()}.{p_end}

{phang}{cmd:frame(name)} is a name you choose for a new Stata frame, a second dataset in memory, that receives the results; look at it with {cmd:frame} {it:name}{cmd:: list}. Your data stay as they are. {opt replace} overwrites a frame of that name.{p_end}

{phang}{cmd:vectors(frame)} is the frame of word vectors made by {cmd:tx vectors, frame()}.{p_end}

{title:Description}

{pstd}
{cmd:tx embedreg} is embedding regression (Rodriguez, Spirling and Stewart 2023). Every time {it:word} occurs, the words
around it say how it is used there: their vectors are averaged, and the average is taken through a linear map (a la carte
embedding, Khodak et al. 2018). The result is one vector per occurrence. These vectors are regressed on the variables of
{opt by()}, which are read from the data at the occurrence's document. {it:word} may hold {cmd:*} and {cmd:?}; several words
are treated as one.

{pstd}
{opt tokens()} are the words of {helpb tx token}; keep stop words and do not stem if the vectors have neither removed nor
stems. {opt vectors()} names a frame with a variable {cmd:word} and variables {cmd:v1}, {cmd:v2}, ..., as {helpb tx vectors}
makes. The map uses all the tokens of {opt tokens()}, not only the documents chosen by {it:if} and {it:in}. It depends
on the tokens, the vectors, {opt window()} and {opt mincount()} only, so it is estimated once and kept until the plugin
is unloaded or one of these changes. Vectors trained elsewhere on much more text, such as GloVe, can be loaded into such a frame, and are the better
choice for a small collection. The map is estimated from your texts when they have at least twice as many words with
vectors as the vectors have dimensions; otherwise the plain mean is used, and the command says so.

{pstd}
For each variable the table gives the {it:norm}, the squared length of its coefficient vector less the part that sampling
alone would give, so it can be slightly negative when there is no difference. A larger norm means a larger difference in
how the word is used. Norms can be compared between variables of one regression, but their size has no meaning on its own.
They can be very small numbers, as the vectors of {helpb tx vectors} are; the table then shows them with an exponent.

{pstd}
{cmd:r(b)} holds the coefficient vectors themselves, one row per variable and {cmd:_cons} last, one column per dimension.
They keep the direction that the norm loses.

{title:Levels with few documents}

{pstd}
What can be estimated depends on the documents that hold the word. A level of a factor variable that none of them has is
left out, with a note. A level that only one of them has gets no standard error and no interval, because the jackknife
cannot leave that document out, and its norm is unreliable; when it is the base level, this holds for all levels of the
variable. A note names levels with fewer than 5 documents (clusters, with {opt cluster()}; occurrences, with
{opt occurrences}). {opt mindocs(#)} leaves their documents out.

{title:Standard errors and p-values}

{pstd}
The standard error says how much the norm would differ in another sample of documents. It is not the basis of a test:
the norm divided by its standard error is not a {it:z} statistic, and an interval that leaves out 0 is not a test
result. To test for a difference use the p-value.

{pstd}
The variables of {opt by()} describe documents, and the occurrences within a document are alike. So whole documents are
kept together: standard errors are from a jackknife that leaves out one document at a time (in 1,000 random groups of
documents when there are more), p-values from giving each document the values of another one, and the norm takes off a
cluster-robust estimate of the sampling variance. With several variables their values are permuted together, so that each
p-value is computed as if none of the variables of {opt by()} mattered.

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

{pstd}
With {opt by()}, {opt frame()} holds for each variable the words near the use of {it:word} at its high and at its low value
(0 and 1, or a standard deviation below and above the mean) that are most nearer to that side than to the other.
Rare words, such as misspellings from scanned texts, can head such lists: see {opt nearmin()}. With many variables, such
as a factor with many levels, a large {opt nearest()} makes a very long frame: name the variables of interest in
{opt nearvars()}, as written in {opt by()} ({cmd:nearvars(region)}) or in the table ({cmd:nearvars(2.region)}).
{opt compare()} lists the words you give, for both sides, with their {cmd:cosine} and the signed {cmd:difference} from
the other side. Without
{opt by()} there is no regression, and the words nearest to the average use are listed. Read them with the texts: see
{helpb tx kwic}.

{pstd}
With {opt occurrences}, the same vectors and no map, the norms, standard errors and intervals agree with {cmd:conText()} of
the R package {it:conText}. The map is estimated here with words weighted by the logarithm of their counts, so results with it differ.

{title:Stored results}

{p 4 4 2}{cmd:r(N)} occurrences, {cmd:r(N_docs)}, {cmd:r(N_dim)}, {cmd:r(N_map)} words behind the map (0: none), and with
{opt by()} {cmd:r(N_clust)} documents or clusters and the matrices {cmd:r(table)} and {cmd:r(b)}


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
