{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##load:[TX-4.1] Load and prepare text}

{pstd}{* txweb}On the web: {browse "https://txcommands.org/reference/export.html":this command}. Worked examples with results: {browse "https://txcommands.org/tutorial-words.html":Tutorial 3, From text to words}.{p_end}

{title:Title}

{p 4 8 2}{cmd:tx export} {hline 2} Copy tokens or word counts into a frame or into the data

{title:Syntax}

{p 8 16 2}{cmd:tx export} {ifin}{cmd:,} {opt dtm(matrix)} | {opt tok:ens(tokens)} {opt frame(name)} [{opt tfidf} {opt replace}]{p_end}
{p 8 16 2}{cmd:tx export} {ifin}{cmd:,} {opt tok:ens(tokens)} {opt gen:erate(newvar)} [{opt replace}]{p_end}
{p 8 16 2}{cmd:tx export} {ifin}{cmd:,} {opt dtm(matrix)} {opt var:iables(prefix)} [{opt tfidf} {opt replace}]

{title:Names in the syntax}{* txnames}

{phang}{cmd:dtm(matrix)} is the name you gave a word matrix with {cmd:tx dtm, name()}.{p_end}

{phang}{cmd:tokens(tokens)} is the name you gave the tokens with {cmd:tx token, name()}.{p_end}

{phang}{cmd:frame(name)} is a name you choose for a new Stata frame, a second dataset in memory, that receives the results; look at it with {cmd:frame} {it:name}{cmd:: list}. Your data stay as they are. {opt replace} overwrites a frame of that name.{p_end}

{title:Description}

{pstd}
Tokens and word matrices are kept outside your dataset. {cmd:tx export} writes no file; unlike Stata's
{helpb export}, it copies them into Stata, where you can list, merge,
graph or model them with ordinary commands. You can put them into a new frame, in long form, or back into your data.

{title:When to use it}

{pstd}
Use it to look at what {helpb tx_token:tx token} made of your texts, to compute your own measures, or to use word counts as
variables in a regression. For word frequencies alone, {helpb tx_freq:tx freq} is simpler.

{title:Options}

{pstd}{it:if} and {it:in} restrict the documents that are written out, as if the tokens had been made from those observations. With {opt generate()} and {opt variables()}, observations left out are empty or missing.

{pstd}Give {opt dtm()} or {opt tokens()}, and one of {opt frame()}, {opt generate()} and {opt variables()}.

{phang}{opt dtm(matrix)} names the word matrix to copy.{p_end}

{phang}{opt tok:ens(tokens)} names the tokens to copy.{p_end}

{phang}{opt frame(name)} puts the result into a new frame, in long form.{p_end}

{phang}{opt gen:erate(newvar)} writes the tokens of each document back into the data, separated by spaces: the text as it
looks after {helpb tx_token:tx token} removed, replaced, stemmed or joined words. It needs {opt tokens()}.{p_end}

{phang}{opt var:iables(prefix)} adds one variable per term to the data, holding its count in each document. It needs
{opt dtm()}.{p_end}

{phang}{opt tfidf} adds the tf-idf weights (with {opt frame()}), or stores them instead of counts (with {opt variables()}). It
needs {opt dtm()}. Tf-idf gives more weight to words that are frequent in a document but rare in the collection.{p_end}

{phang}{opt replace} replaces an existing frame or existing variables.{p_end}

{title:How to read the output}

{pstd}
With {opt dtm()} and {opt frame()}, the frame has one row for each document and term that occurs in it, with variables
{it:docid}, {it:term} and {it:count}; words that do not occur have no row. With {opt tfidf} it also has {it:tf}, {it:idf} and
{it:tfidf}.

{pstd}
With {opt tokens()} and {opt frame()}, it has one row for each token: {it:docid}, {it:position} (the place of the token in the
document, counting removed words too), {it:sentence} and {it:token}.

{pstd}
With {opt variables()}, the names are the prefix and the term, made legal for Stata, and the term is in the variable label.
Documents that are not in the matrix are missing; documents in it that have none of the terms get zeros.

{title:A worked example}

{pstd}
The commands under {it:Examples} make a matrix of the inaugural addresses and copy it to the frame {it:cells}: 34,975 rows,
one per speech and word that occurs in it. The first ten belong to Washington's address of 1789, with stems such as {it:hous}
and {it:senat}. Then the tokens without stop words are written back as the variable {it:clean}: the speech that began
"Fellow-Citizens of the Senate and of the House of Representatives" now begins "fellow-citizens senate house
representatives". Last, a matrix of the 20 most frequent words becomes 20 variables {it:n_one}, {it:n_country} and so on,
each counting one word in each speech.

{title:What commonly goes wrong}

{phang}{bf:Too many variables.} A matrix with thousands of terms will not fit into the data, and long lists are hard to use.
Trim it first with {opt maxterms()} or {opt mindocfreq()} in {helpb tx_dtm:tx dtm}.{p_end}

{phang}{bf:The text has changed.} {opt variables()} and {opt generate()} stop if the text of a document has changed since the
matrix or the tokens were made. Make them again.{p_end}

{phang}{bf:Raw counts in comparisons.} Long documents have higher counts. Divide by the number of words before you compare
documents.{p_end}

{title:Technical details}

{pstd}
{it:tf} is the share of the words of the document, {it:idf} the natural logarithm of the number of documents over the number
of documents with the term, and {it:tfidf} their product, as R's {it:tidytext} computes them; documents without a counted word
are not counted. Other commands weight differently: {helpb tx_sim:tx sim} and {helpb tx_train:tx train} weight counts, with
base 10; {helpb tx_lsa:tx lsa} counts, with the natural logarithm.

{title:Stored results}

{p 4 4 2}{cmd:r(N)}, rows of the frame or documents written; with {opt variables()} also {cmd:r(N_variables)}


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
