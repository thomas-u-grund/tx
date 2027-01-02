{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##load:[TX-4.1] Load and prepare text}

{title:Title}

{p 4 8 2}{cmd:tx export} {hline 2} Copy tokens or word counts into a frame or into the data

{title:Syntax}

{p 8 16 2}{cmd:tx export}{cmd:,} {opt dtm(matrix)} | {opt tok:ens(tokens)} {opt frame(name)} [{opt tfidf} {opt replace}]{p_end}
{p 8 16 2}{cmd:tx export}{cmd:,} {opt tok:ens(tokens)} {opt gen:erate(newvar)} [{opt replace}]{p_end}
{p 8 16 2}{cmd:tx export}{cmd:,} {opt dtm(matrix)} {opt var:iables(prefix)} [{opt tfidf} {opt replace}]

{title:Names in the syntax}{* txnames}

{phang}{cmd:dtm(matrix)} is the name you gave a word matrix with {cmd:tx dtm, name()}.{p_end}

{phang}{cmd:tokens(tokens)} is the name you gave the tokens with {cmd:tx token, name()}.{p_end}

{phang}{cmd:frame(name)} is a name you choose for a new Stata frame, a second dataset in memory, that receives the results; look at it with {cmd:frame} {it:name}{cmd:: list}. Your data stay as they are. {opt replace} overwrites a frame of that name.{p_end}

{title:Description}

{pstd}
With {opt dtm()}, the frame has one row for each document and term that occurs in it, with variables {it:docid}, {it:term} and {it:count}. With {opt tfidf}, it also has {it:tf} (share of the words of the document), {it:idf} (natural log of the number of documents over the number with the term) and {it:tfidf}, their product, as R's {it:tidytext} computes them; documents without a counted word are not counted. ({helpb tx_sim:tx sim} and {helpb tx_train:tx train} weight counts, with base 10; {helpb tx_lsa:tx lsa} counts, with the natural logarithm.) With {opt tokens()}, it has one row for each token: {it:docid}, {it:position}, {it:sentence} and {it:token}.

{pstd}
{opt generate()} writes the tokens of each document back into the data, separated by spaces: the text as it looks after
{helpb tx_token:tx token} removed, replaced, stemmed or joined words.

{pstd}
{opt variables()} adds one variable per term to the data, holding its count in each document (its tf-idf with
{opt tfidf}). Names are the prefix and the term, made legal for Stata; the term is in the variable label. Documents that
are not in the matrix are missing. {opt variables()} and {opt generate()} stop if the text of a document has changed since
the matrix or the tokens were made. Trim the matrix first if it has many terms.

{title:Stored results}

{p 4 4 2}{cmd:r(N)}; with {opt variables()} also {cmd:r(N_variables)}


{title:Examples}

{pstd}Click the commands in turn to run them.{p_end}

{p 8 12 2}{stata "tx webuse inaugural, clear":. tx webuse inaugural, clear}{p_end}
{p 8 12 2}{stata "tx dtm, name(m) stopwords(english) numbers(drop) stem replace":. tx dtm, name(m) stopwords(english) numbers(drop) stem replace}{p_end}
{p 8 12 2}{stata "tx export, dtm(m) frame(cells) replace":. tx export, dtm(m) frame(cells) replace}{p_end}
{p 8 12 2}{stata "frame cells: list in 1/10":. frame cells: list in 1/10}{p_end}
{p 8 12 2}{stata "tx token, name(w) stopwords(english) replace":. tx token, name(w) stopwords(english) replace}{p_end}
{p 8 12 2}{stata "tx export, tokens(w) generate(clean) replace":. tx export, tokens(w) generate(clean) replace}{p_end}
{p 8 12 2}{stata "tx dtm, name(few) stopwords(english) maxterms(20) replace":. tx dtm, name(few) stopwords(english) maxterms(20) replace}{p_end}
{p 8 12 2}{stata "tx export, dtm(few) variables(n_) replace":. tx export, dtm(few) variables(n_) replace}{p_end}


{title:Also see}

{pstd}
{helpb tx_webuse:tx webuse}, {helpb tx_import:tx import}, {helpb tx_gleanly:tx gleanly}, {helpb tx_set:tx set}, {helpb tx_reshape:tx reshape}, {helpb tx_token:tx token}, {helpb tx_dtm:tx dtm}, {helpb tx_language:tx language}, {helpb tx_spell:tx spell}, {helpb tx_normalize:tx normalize}, {helpb tx_exercise:tx exercise}; {helpb txtopical:all commands by topic}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
