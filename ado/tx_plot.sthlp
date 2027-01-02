{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##pictures:[TX-4.8] Pictures}

{pstd}{* txweb}On the web: {browse "https://txcommands.org/reference/plot.html":this command}. Worked examples with results: {browse "https://txcommands.org/tutorial-counting.html":Tutorial 8, Describe, count and compare}; {browse "https://txcommands.org/tutorial-topics.html":Tutorial 13, Topic models}.{p_end}

{title:Title}

{p 4 8 2}{cmd:tx plot} {hline 2} Pictures of texts

{title:Syntax}

{p 8 16 2}{cmd:tx plot cloud}{cmd:,} {opt dtm(matrix)} [{opt by(varname)} {opt com:mon} {opt top(#)} {opt ver:tical(#)} {opt col:ors(list)} {opt siz:es(# #)} {opt minc:ount(#)}]

{p 8 16 2}{cmd:tx plot keyness}{cmd:,} {opt frame(name)} [{opt top(#)}]

{p 8 16 2}{cmd:tx plot zipf}{cmd:,} {opt dtm(matrix)}

{p 8 16 2}{cmd:tx plot dispersion} {cmd:"}{it:word}{cmd:"} [{cmd:"}{it:word}{cmd:"} ...] {ifin}{cmd:,} {opt tok:ens(tokens)} [{opt top(#)}]

{p 8 16 2}{cmd:tx plot scale} {it:position} {ifin}{cmd:,} {opt lab:el(varname)} [{opt se(varname)} {opt l:evel(#)}]

{p 8 16 2}{cmd:tx plot topics}{cmd:,} {opt frame(name)} [{opt top(#)}]

{p 8 16 2}{cmd:tx plot effects} [{cmd:,} {opt top:ic(numlist)} {opt l:evel(#)}]

{p 8 16 2}{cmd:tx plot dendrogram}{cmd:,} {opt dtm(matrix)}|{opt emb(vectors)} [{opt lab:el(varname)} {opt link:age(name)} {opt meas:ure(measure)} {opt weight:ing(scheme)}]

{p 8 16 2}{cmd:tx plot heatmap}{cmd:,} {opt dtm(matrix)}|{opt emb(vectors)} [{opt lab:el(varname)} {opt meas:ure(measure)} {opt weight:ing(scheme)}]

{p 8 16 2}{cmd:tx plot browser using} {it:filename.html}{cmd:,} {opt frame(name)} {opt th:eta(stub)} [{opt lab:el(varname)} {opt doc:uments(#)} {opt replace}]

{p 8 16 2}{cmd:tx plot searchk}{cmd:,} {opt frame(name)}

{p 8 16 2}{cmd:tx plot map} {it:x} {it:y} {ifin} [{cmd:,} {opt over(varname)} {opt lab:el(varname)}]

{p 8 16 2}{cmd:tx plot ca} {ifin}{cmd:,} {opt frame(name)} [{opt gen:erate(stub)} {opt lab:el(varname)} {opt top(#)}]

{p 8 16 2}{cmd:tx plot wordtree} {cmd:"}{it:word or phrase}{cmd:"} {ifin}{cmd:,} {opt tok:ens(tokens)} [{opt side(right|left|both)} {opt dep:th(#)} {opt bra:nches(#)} {opt minc:ount(#)} {opt reg:ex} {opt frame(name)} {opt replace}]

{title:Names in the syntax}{* txnames}

{phang}{cmd:dtm(matrix)} is the name you gave a word matrix with {cmd:tx dtm, name()}.{p_end}

{phang}{cmd:tokens(tokens)} is the name you gave the tokens with {cmd:tx token, name()}.{p_end}

{phang}{cmd:emb(vectors)} is the name you gave document vectors with {cmd:tx embed, name()}.{p_end}

{phang}{cmd:frame(name)} is the frame an earlier command filled through its own {opt frame()} option.{p_end}

{title:Description}

{pstd}
{cmd:tx plot} answers the question: what does this result look like? Its subcommands draw Stata graphs from word
matrices, tokens and the results of other tx commands; {cmd:browser} writes a web page instead. Other options are passed
to the graph, so that {opt name()}, {opt title()} or {opt scheme()} work. Save a plot with {helpb graph export}.

{p2colset 5 22 24 2}{...}
{p2col:{cmd:cloud}}the most frequent words, or the words of groups compared{p_end}
{p2col:{cmd:keyness}}the words that set two groups apart{p_end}
{p2col:{cmd:zipf}}word frequency against rank{p_end}
{p2col:{cmd:dispersion}}where in each document words occur{p_end}
{p2col:{cmd:wordtree}}what is said after or before a word or phrase{p_end}
{p2col:{cmd:scale}}positions of documents with their uncertainty{p_end}
{p2col:{cmd:topics}}the words of each topic{p_end}
{p2col:{cmd:effects}}how topic shares change with variables{p_end}
{p2col:{cmd:searchk}}fit measures for different numbers of topics{p_end}
{p2col:{cmd:browser}}a web page of topics and their documents{p_end}
{p2col:{cmd:dendrogram}}a tree of which documents are most alike{p_end}
{p2col:{cmd:heatmap}}the similarity of every pair of documents{p_end}
{p2col:{cmd:map}}documents on a two-dimensional map{p_end}
{p2col:{cmd:ca}}documents and words from correspondence analysis{p_end}
{p2colreset}{...}

{title:When to use it}

{pstd}
Use it to look at a result and to show it to others. A picture leaves out numbers: check them in the tables of the
command that made them, such as {helpb tx_freq:tx freq} or {helpb tx_keyness:tx keyness}.

{title:Options}

{pstd}
{cmd:tx plot cloud}

{phang}{opt dtm(matrix)} is the word matrix. Required.{p_end}
{phang}{opt by(varname)} draws a comparison cloud for 2 to 8 groups: a word goes to the group whose share of it is
furthest above the average of the groups, is drawn in that group's part of the circle and colour, and is as large as
that difference (as {it:comparison.cloud} in the R package {it:wordcloud}).{p_end}
{phang}{opt com:mon} with {opt by()} draws a commonality cloud instead: only the words every group uses, as large as the
smallest of the groups' shares.{p_end}
{phang}{opt top(#)} is the number of words, 1 to 300; default 80.{p_end}
{phang}{opt ver:tical(#)} is the percentage of words set upright; default 0.{p_end}
{phang}{opt col:ors(list)} gives the colours the words take in turn, or the groups; quote RGB values.{p_end}
{phang}{opt siz:es(# #)} is the size of the rarest and of the most frequent word, in per cent of the picture; default 2
11.{p_end}
{phang}{opt minc:ount(#)} leaves out rarer words; not with {opt by()}.{p_end}

{pstd}
{cmd:tx plot keyness}

{phang}{opt frame(name)} is the frame of {helpb tx_keyness:tx keyness}. Required.{p_end}
{phang}{opt top(#)} is the number of words on each side; default 15.{p_end}

{pstd}
{cmd:tx plot zipf}

{phang}{opt dtm(matrix)} is the word matrix. Required.{p_end}

{pstd}
{cmd:tx plot dispersion} takes one or more words or phrases, as {helpb tx_kwic:tx kwic} reads them, and {it:if} and
{it:in}.

{phang}{opt tok:ens(tokens)} is the tokens. Required.{p_end}
{phang}{opt top(#)} is the number of documents shown, the first with a match in the order of the tokens; default 30.{p_end}

{pstd}
{cmd:tx plot wordtree} takes one word or phrase, found as in {helpb tx_kwic:tx kwic}, and {it:if} and {it:in}.

{phang}{opt tok:ens(tokens)} is the tokens. Required. Make them with their stop words, or the branches join words that
were not next to each other.{p_end}
{phang}{opt side(right|left|both)} draws what follows (the default), what goes before, or both. With {cmd:both} the two
sides are counted separately, so a path on the left says nothing about which path on the right it goes with.{p_end}
{phang}{opt dep:th(#)} is how many words are followed, 1 to 8; default 4.{p_end}
{phang}{opt bra:nches(#)} is how many continuations of a word are drawn, the most frequent, 1 to 20; default 5.{p_end}
{phang}{opt minc:ount(#)} leaves out rarer continuations; default 2.{p_end}
{phang}{opt reg:ex} reads the word as a regular expression. If different words match, the first is written in the
middle.{p_end}
{phang}{opt frame(name)} keeps the branches; {opt replace} overwrites it.{p_end}

{pstd}
{cmd:tx plot scale} takes a variable of positions, as made by {helpb tx_scale:tx scale}, and {it:if} and {it:in}, at
most 200 rows.

{phang}{opt lab:el(varname)} names the rows. Required.{p_end}
{phang}{opt se(varname)} holds the standard errors; with it, confidence intervals are drawn.{p_end}
{phang}{opt l:evel(#)} is their level; default as Stata's {cmd:c(level)}.{p_end}

{pstd}
{cmd:tx plot topics}

{phang}{opt frame(name)} is the frame of words from {helpb tx lda}, {helpb tx stm} or {helpb tx topics}. Required.{p_end}
{phang}{opt top(#)} is the number of words per topic; default 8. At most 30 topics.{p_end}

{pstd}
{cmd:tx plot effects} draws the coefficients and intervals of the last {helpb tx effect}, without constants and base
levels.

{phang}{opt top:ic(numlist)} draws only these topics.{p_end}
{phang}{opt l:evel(#)} is the level of the intervals.{p_end}

{pstd}
{cmd:tx plot searchk}

{phang}{opt frame(name)} is the frame of {helpb tx searchk}. Required.{p_end}

{pstd}
{cmd:tx plot browser using} {it:filename.html}

{phang}{opt frame(name)} is the frame of words from {helpb tx lda} or {helpb tx stm}. Required.{p_end}
{phang}{opt th:eta(stub)} is the start of the names of the topic proportion variables. Required.{p_end}
{phang}{opt lab:el(varname)} names the documents; default their row number.{p_end}
{phang}{opt doc:uments(#)} is the number of documents shown for each topic; default 5.{p_end}
{phang}{opt replace} overwrites the page.{p_end}

{pstd}
{cmd:tx plot dendrogram} clusters documents by their distance (1 - similarity), at most 2,000; {cmd:tx plot heatmap}
draws the similarity, or distance, of every pair of at most 200 documents.

{phang}{opt dtm(matrix)} or {opt emb(vectors)} says what to compare. Give one.{p_end}
{phang}{opt meas:ure(measure)} is {cmd:cosine} (default), {cmd:jaccard}, {cmd:dice}, {cmd:correlation}, or a distance:
{cmd:euclidean}, {cmd:manhattan}, {cmd:hellinger}, {cmd:jensenshannon}.{p_end}
{phang}{opt weight:ing(scheme)} is {cmd:count} (default), {cmd:prop}, {cmd:binary}, {cmd:log}, {cmd:augmented},
{cmd:tfidf} or {cmd:bm25}, as in {helpb tx_sim:tx sim}.{p_end}
{phang}{opt lab:el(varname)} names the documents; default their identifiers.{p_end}
{phang}{opt link:age(name)} (dendrogram) is {cmd:average} (default), {cmd:single}, {cmd:complete}, {cmd:waverage},
{cmd:median}, {cmd:centroid} or {cmd:wards}, as in {helpb cluster}.{p_end}

{pstd}
{cmd:tx plot map} {it:x y} draws two coordinates from {helpb tx_map:tx map}.

{phang}{opt over(varname)} colours the points by group, at most 15.{p_end}
{phang}{opt lab:el(varname)} labels the points.{p_end}

{pstd}
{cmd:tx plot ca} draws documents and words on the first two dimensions of {helpb tx_ca:tx ca}.

{phang}{opt frame(name)} is the frame of words of {cmd:tx ca}. Required.{p_end}
{phang}{opt gen:erate(stub)} is the stub of the document coordinates; default {cmd:dim}.{p_end}
{phang}{opt lab:el(varname)} labels the documents.{p_end}
{phang}{opt top(#)} is the number of most frequent words shown; default 30.{p_end}

{title:How to read the output}

{pstd}
{bf:Cloud.} Size shows frequency, or with {opt by()} the difference between groups. Direction, angle and, without
{opt by()}, colour mean nothing. Words that do not fit are left out, and Stata says how many.

{pstd}
{bf:Keyness.} Bars for the target point one way, for the reference the other; longer bars mean stronger evidence of a
difference.

{pstd}
{bf:Zipf.} Both axes are logarithmic. A few words occur very often and most very rarely.

{pstd}
{bf:Dispersion.} One row per document with at least one of the words; each tick is a use, at its position from the start
(0) to the end (1). Documents with none get no row.

{pstd}
{bf:Word tree.} A branch's letters are larger the more often it occurs; words that always come together are written as
one branch. Rare continuations are not drawn, so the branches need not add up to their trunk. With {opt frame()} you
get {it:side}, {it:id}, {it:parent}, {it:level}, {it:count}, {it:words} and the position {it:x}, {it:y}.

{pstd}
{bf:Dendrogram and heatmap.} Documents that join low in the tree are alike. Above 100 documents only the upper branches
are shown, with the number of documents in each. In the heatmap darker means closer; the diagonal is empty, and Stata
draws the cells of the first and last row and column at half size.

{pstd}
{bf:Searchk.} Held-out likelihood, coherence and exclusivity against the number of topics; higher is better for each,
and they seldom agree.

{pstd}
{bf:Map and ca.} Nearness matters. On a {cmd:tx map} the axes mean nothing.

{title:A worked example}

{pstd}
The commands under {it:Examples} below use the 60 inaugural addresses. The first cloud has {it:nation}, {it:govern} and
{it:peopl} in the middle, the words {helpb tx_freq:tx freq} puts first. The comparison cloud splits the speeches at
1900: {it:state}, {it:constitut} and {it:public} belong to the earlier ones (the group labelled 1), {it:america},
{it:world} and {it:us} to the later ones. The Zipf plot falls steadily from the most frequent word, used 715 times, to a
long flat step of words used once. The dispersion plot shows {it:war} and {it:peace} in the speeches since 1945; the
2017 address has neither word and so no row. The word tree follows {it:we must}, found 129 times in 33 speeches; the
most frequent next word is {it:be} (13 times), then {it:do} and {it:not} (6 each).

{title:What commonly goes wrong}

{phang}{bf:Reading a cloud as evidence.} Long words look larger, and sizes are hard to compare. Report the counts.{p_end}
{phang}{bf:Stems in pictures.} A matrix made with {opt stem} shows stems such as {it:countri}. Make another matrix without
{opt stem} for the picture.{p_end}
{phang}{bf:Wrong frame.} Each plot needs the frame of its own command; another one stops with an error.{p_end}
{phang}{bf:Too many documents.} Dendrograms and heatmaps have limits; make the matrix from fewer documents.{p_end}
{phang}{bf:Sharing the browser page.} {cmd:tx plot browser} writes the text of documents into the file; protect it like the
texts.{p_end}

{title:Technical details}

{pstd}
The word tree follows Wattenberg and Viegas (2008).

{title:Stored results}

{p 4 4 2}Only {cmd:tx plot wordtree} returns results: {cmd:r(N_matches)}, {cmd:r(N_docs)} and {cmd:r(N_branches)}.


{title:Examples}

{pstd}Click the commands in turn to run them.{p_end}

{p 8 12 2}{stata "tx webuse inaugural, clear":. tx webuse inaugural, clear}{p_end}
{p 8 12 2}{stata "tx dtm, name(m) stopwords(english) numbers(drop) stem replace":. tx dtm, name(m) stopwords(english) numbers(drop) stem replace}{p_end}
{p 8 12 2}{stata "tx plot cloud, dtm(m) top(80) vertical(30)":. tx plot cloud, dtm(m) top(80) vertical(30)}{p_end}
{p 8 12 2}{stata "generate era = year < 1900":. generate era = year < 1900}{p_end}
{p 8 12 2}{stata "tx plot cloud, dtm(m) by(era) top(90)":. tx plot cloud, dtm(m) by(era) top(90)}{p_end}
{p 8 12 2}{stata "tx plot zipf, dtm(m)":. tx plot zipf, dtm(m)}{p_end}
{p 8 12 2}{stata "tx token, name(w) replace":. tx token, name(w) replace}{p_end}
{p 8 12 2}{stata `"tx plot dispersion "war" "peace" if year >= 1945, tokens(w)"':. tx plot dispersion "war" "peace" if year >= 1945, tokens(w)}{p_end}
{p 8 12 2}{stata `"tx plot wordtree "we must", tokens(w) depth(5)"':. tx plot wordtree "we must", tokens(w) depth(5)}{p_end}


{title:Also see}

{pstd}
{helpb tx_map:tx map}; {helpb txtopical:all commands by topic}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
