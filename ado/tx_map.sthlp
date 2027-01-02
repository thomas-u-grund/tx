{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##pictures:[TX-4.8] Pictures}

{pstd}{* txweb}On the web: {browse "https://txcommands.org/reference/map.html":this command}. Worked examples with results: {browse "https://txcommands.org/tutorial-similar-texts.html":Tutorial 11, Similar and copied texts}; {browse "https://txcommands.org/tutorial-topics.html":Tutorial 13, Topic models}.{p_end}

{title:Title}

{p 4 8 2}{cmd:tx map} {hline 2} A two-dimensional map of documents or words

{title:Syntax}

{p 8 16 2}{cmd:tx map} {it:varlist} {ifin}{cmd:,} {opt gen:erate(x y)} [{it:options}]

{p 8 16 2}{cmd:tx map} {ifin}{cmd:,} {opt emb(vectors)} {opt gen:erate(x y)} [{it:options}]

{p2colset 5 30 32 2}{...}
{p2col:{opt meth:od(name)}}{it:umap} (default) or {it:tsne}{p_end}
{p2col:{opt nei:ghbors(#)}}umap: neighbours that count; default 15{p_end}
{p2col:{opt perp:lexity(#)}}tsne: how wide a neighbourhood; default 30{p_end}
{p2col:{opt maxit:er(#)}}tsne: default 1000{p_end}
{p2col:{opt seed(#)}}default 1; the same seed gives the same map{p_end}
{p2col:{opt replace}}replace the variables{p_end}
{p2colreset}{...}

{title:Names in the syntax}{* txnames}

{phang}{cmd:emb(vectors)} is the name you gave document vectors with {cmd:tx embed, name()}.{p_end}

{title:Description}

{pstd}
{cmd:tx map} answers the question: which of my documents, or words, are like each other, seen all at once? It places
every observation on a plane so that those with similar numbers are close, and stores the two coordinates. The numbers
are the variables given, such as the topic shares of {helpb tx stm}, the dimensions of {helpb tx lsa} or the word vectors
of {helpb tx vectors}, or the document vectors of {helpb tx embed}. Draw the result with {helpb tx_plot:tx plot map} or
{helpb scatter}.

{title:When to use it}

{pstd}
Use it to look for groups and outliers before you define any, or to show how documents relate. Do not use it to measure
differences; for that use {helpb tx_sim:tx sim}. For a plane whose axes can be read in terms of words, use
{helpb tx_ca:tx ca}.

{title:Options}

{pstd}
Give either a {it:varlist} of at least two variables or {opt emb()}. {it:if} and {it:in} restrict the rows. Rows with a
missing value or with only zeros are left out; at least 5 rows are needed.

{phang}{opt emb(vectors)} maps the document vectors of {helpb tx_embed:tx embed} instead of variables.{p_end}
{phang}{opt gen:erate(x y)} names the two new variables. Required.{p_end}
{phang}{opt meth:od(name)} is {cmd:umap} (default), for at most 500,000 rows, or {cmd:tsne}, for at most 20,000.{p_end}
{phang}{opt nei:ghbors(#)} (umap) is how many neighbours count for each row; default 15. Small values show local detail,
large ones the broad shape.{p_end}
{phang}{opt perp:lexity(#)} (tsne) is how wide a neighbourhood is; default 30. It cannot exceed a third of the number of
rows, so lower it for small data.{p_end}
{phang}{opt maxit:er(#)} (tsne) is the number of steps; default 1000.{p_end}
{phang}{opt seed(#)} is the start of the random numbers; default 1. The same seed gives the same map.{p_end}
{phang}{opt replace} replaces the variables.{p_end}

{title:How to read the output}

{pstd}
Only nearness means something: the axes have no meaning, and neither have the distances between clusters or their sizes.
Another seed or setting can arrange the same data differently.

{title:A worked example}

{pstd}
The commands under {it:Examples} below reduce the word matrix of the 60 inaugural addresses to 10 dimensions with
{helpb tx_lsa:tx lsa} and map these with t-SNE. The picture shows the addresses strung out from one corner to the other,
the parties mixed. In this run the position follows the year of the address closely: speeches given at about the same
time use similar words, whatever the party. That the line runs diagonally means nothing.

{title:What commonly goes wrong}

{phang}{bf:Reading the axes.} They are not variables. Do not label them or regress on them.{p_end}
{phang}{bf:Believing every cluster.} Try another seed and another {opt neighbors()} or {opt perplexity()}. Keep only what
stays.{p_end}
{phang}{bf:Variables on very different scales.} Rows are compared by the direction of their values, so a variable with
large numbers dominates.{p_end}
{phang}{bf:Takes too long.} t-SNE grows with the square of the number of rows. Use umap for large data.{p_end}

{title:Technical details}

{pstd}
Both methods compare rows by cosine distance. {cmd:umap} (McInnes, Healy and Melville 2018) is the method of
{helpb tx topics}. {cmd:tsne} (van der Maaten and Hinton 2008) is computed over all pairs.

{title:Stored results}

{p 4 4 2}{cmd:r(N)}; with {it:tsne} {cmd:r(divergence)}, the Kullback-Leibler divergence it reached


{title:Examples}

{pstd}Click the commands in turn to run them.{p_end}

{p 8 12 2}{stata "tx webuse inaugural, clear":. tx webuse inaugural, clear}{p_end}
{p 8 12 2}{stata "tx dtm, name(m) stopwords(english) numbers(drop) stem replace":. tx dtm, name(m) stopwords(english) numbers(drop) stem replace}{p_end}
{p 8 12 2}{stata "tx lsa, dtm(m) dim(10) generate(d) replace":. tx lsa, dtm(m) dim(10) generate(d) replace}{p_end}
{p 8 12 2}{stata "tx map d1-d10, generate(x y) method(tsne) perplexity(10) replace":. tx map d1-d10, generate(x y) method(tsne) perplexity(10) replace}{p_end}
{p 8 12 2}{stata "tx plot map x y, over(party)":. tx plot map x y, over(party)}{p_end}


{title:Also see}

{pstd}
{helpb tx_plot:tx plot}; {helpb txtopical:all commands by topic}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
