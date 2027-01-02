{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##pictures:[TX-4.8] Pictures}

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

{p2colset 5 22 24 2}{...}
{p2col:{it:cloud}}the {opt top()} most frequent words (default 80), larger and nearer the middle the more frequent; {opt vertical()} is the percentage of words set upright (default 0); {opt colors()} gives the colours the words take in turn (quote RGB values); direction, angle and colour mean nothing; {opt sizes()} is the size of the rarest and of the most frequent word (default 2 11, in per cent of the picture) and {opt mincount()} leaves out rarer words. With {opt by(varname)}, a comparison cloud for 2 to 8 groups: a word goes to the group whose share of it is furthest above the average of the groups, is drawn in that group's part of the circle and colour, and is as large as that difference (as {it:comparison.cloud} in the R package {it:wordcloud}); add {opt common} for a commonality cloud instead: only the words every group uses, as large as the smallest of the groups' shares{p_end}
{p2col:{it:keyness}}the words that set two groups apart, from the frame of {helpb tx keyness}{p_end}
{p2col:{it:zipf}}word frequency against rank, both on log scales{p_end}
{p2col:{it:dispersion}}where in each document the words occur; documents with none of them get no row{p_end}
{p2col:{it:wordtree}}what is said after a word or phrase, as a tree (Wattenberg and Viegas 2008): {it:build} branches to {it:more} and {it:a}, {it:more} to {it:homes} and {it:houses}. A branch's letters are larger the more often it occurs; words that always come together are written as one branch. {opt side()} draws what follows ({cmd:right}, the default), what goes before ({cmd:left}) or both; with {cmd:both} the two sides are counted separately, so a path on the left says nothing about which path on the right it goes with. {opt depth()} is how many words are followed (1 to 8, default 4), {opt branches()} how many continuations of a word are drawn (1 to 20, default 5, the most frequent) and {opt mincount()} leaves out rarer ones (default 2), so that the branches need not add up to their trunk. The word or phrase is found as in {helpb tx kwic}, also with {cmd:*} or {opt regex}; if different words match, the first is written in the middle. Make the tokens with their stop words, or the branches join words that were not next to each other. {opt frame()} keeps the branches: {it:side}, {it:id}, {it:parent}, {it:level}, {it:count}, {it:words} and the position {it:x}, {it:y}; {cmd:r(N_matches)}, {cmd:r(N_docs)} and {cmd:r(N_branches)} are returned{p_end}
{p2col:{it:scale}}positions from {helpb tx scale} with confidence intervals{p_end}
{p2col:{it:topics}}the words of each topic, from the frame of {helpb tx lda}, {helpb tx stm} or {helpb tx topics}{p_end}
{p2col:{it:effects}}coefficients and intervals of the last {helpb tx effect}{p_end}
{p2col:{it:dendrogram}}hierarchical clustering of at most 2,000 documents by their distance (1 - similarity); above 100, the upper branches{p_end}
{p2col:{it:heatmap}}the similarity, or distance, of every pair of at most 200 documents; Stata draws the cells of the first and last row and column at half size{p_end}
{p2col:{it:browser}}a web page with the words of every topic and the documents most about it{p_end}
{p2col:{it:searchk}}held-out likelihood, coherence and exclusivity against the number of topics, from the frame of {helpb tx searchk}{p_end}
{p2col:{it:map}}two map coordinates from {helpb tx map}, coloured by {opt over()} (at most 15 groups){p_end}
{p2col:{it:ca}}documents and the {opt top()} most frequent words (default 30) on the first two dimensions of {helpb tx ca}{p_end}
{p2colreset}{...}

{pstd}
Other options are passed to the graph, so that {opt name()}, {opt title()} or {opt scheme()} work. Plots are ordinary
Stata graphs; save them with {helpb graph export}.

{pstd}
{it:browser} writes the text of documents into the file; protect it like the texts.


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
