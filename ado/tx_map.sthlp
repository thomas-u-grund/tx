{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##pictures:[TX-2.7] Pictures}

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
Places every observation on a plane so that those with similar numbers are close. The numbers are the variables given,
such as the topic shares of {helpb tx stm} or the word vectors of {helpb tx vectors}, or the document vectors of
{helpb tx embed}. Both methods compare rows by cosine distance. Draw the result with {helpb scatter}.

{pstd}
{it:umap} (McInnes, Healy and Melville 2018) is the method of {helpb tx topics}. {it:tsne} (van der Maaten and Hinton
2008) is computed over all pairs, for at most 20,000 rows; it shows groups well and takes time and memory that grow
with the square of the number.

{pstd}
Read such maps with care. Only nearness means something: the axes have no meaning, and neither have the distances
between clusters or their sizes. Another seed or setting can arrange the same data differently.

{title:Stored results}

{p 4 4 2}{cmd:r(N)}; with {it:tsne} {cmd:r(divergence)}, the Kullback-Leibler divergence it reached


{title:Examples}

{pstd}Click the commands in turn to run them.{p_end}

{p 8 12 2}{stata "tx webuse inaugural, clear":. tx webuse inaugural, clear}{p_end}
{p 8 12 2}{stata "tx dtm, name(m) stopwords(english) numbers(drop) stem replace":. tx dtm, name(m) stopwords(english) numbers(drop) stem replace}{p_end}
{p 8 12 2}{stata "tx lsa, dtm(m) k(10) generate(d) replace":. tx lsa, dtm(m) k(10) generate(d) replace}{p_end}
{p 8 12 2}{stata "tx map d1-d10, generate(x y) method(tsne) perplexity(10) replace":. tx map d1-d10, generate(x y) method(tsne) perplexity(10) replace}{p_end}
{p 8 12 2}{stata "tx plot map x y, over(party)":. tx plot map x y, over(party)}{p_end}


{title:Also see}

{pstd}
{helpb tx_plot:tx plot}; {helpb txtopical:all commands by topic}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
