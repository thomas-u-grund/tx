{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##load:[TX-4.1] Load and prepare text}

{title:Title}

{p 4 8 2}{cmd:tx dtm} {hline 2} Build a document-term matrix

{title:Syntax}

{p 8 16 2}{cmd:tx dtm} [{it:textvar}] {ifin}{cmd:,} {opt name(matrix)} [{opt tok:ens(tokens)} | {it:token_options}] [{it:options}]

{p2colset 5 30 32 2}{...}
{p2col:{opt tok:ens(tokens)}}use the result of {helpb tx token}{p_end}
{p2col:{it:token_options}}as in {helpb tx token}, when {opt tokens()} is not given{p_end}
{p2col:{opt minterm:freq(#)}}drop terms occurring fewer than # times{p_end}
{p2col:{opt mindoc:freq(#)}}drop terms found in fewer than # documents{p_end}
{p2col:{opt maxdoc:prop(#)}}drop terms found in more than this share of documents{p_end}
{p2col:{opt maxterm:s(#)}}keep the # most frequent terms{p_end}
{p2col:{opt hash(#)}}feature hashing: at most # columns{p_end}
{p2col:{opt replace}}replace an existing matrix of the same name{p_end}
{p2colreset}{...}

{title:Names in the syntax}{* txnames}

{phang}{cmd:name(matrix)} is a name you choose. It is not a variable or a file: later commands use it to refer to the matrix. It is kept until Stata closes ({helpb tx_save:tx save} keeps it on disk, {helpb tx_dir:tx dir} lists the names in use). For example {cmd:tx dtm, name(m)} and then {cmd:tx lda, dtm(m) k(6)}.{p_end}

{phang}{cmd:tokens(tokens)} is the name you gave the tokens with {cmd:tx token, name()}.{p_end}

{title:Description}

{pstd}
Requires {helpb tx set}. Counts are stored outside the dataset, so there is no limit from Stata's number of
variables. With {opt tokens()}, documents are matched on the identifier, never on the order of observations,
and it is an error if a document's text has changed since the tokens were made.

{pstd}
With {opt hash(#)} every term is assigned by a fixed hash of its spelling to one of # columns, named {it:h1} to {it:h#};
terms can share a column. The same word goes to the same column in every corpus, which keeps the size of a matrix
bounded and lets matrices be compared. Trimming applies to the words, before they are hashed.

{title:Stored results}

{p 4 4 2}{cmd:r(N_docs)}, {cmd:r(N_terms)}, {cmd:r(N_nonzero)}, {cmd:r(sparsity)}, {cmd:r(textvar)}


{title:Examples}

{pstd}Click the commands in turn to run them.{p_end}

{p 8 12 2}{stata "tx webuse inaugural, clear":. tx webuse inaugural, clear}{p_end}
{p 8 12 2}{stata "tx dtm, name(m) stopwords(english) numbers(drop) stem replace":. tx dtm, name(m) stopwords(english) numbers(drop) stem replace}{p_end}
{p 8 12 2}{stata "tx dtm, name(rare) mindocfreq(5) maxdocprop(.8) replace":. tx dtm, name(rare) mindocfreq(5) maxdocprop(.8) replace}{p_end}


{title:Also see}

{pstd}
{helpb tx_webuse:tx webuse}, {helpb tx_import:tx import}, {helpb tx_gleanly:tx gleanly}, {helpb tx_set:tx set}, {helpb tx_reshape:tx reshape}, {helpb tx_token:tx token}, {helpb tx_export:tx export}, {helpb tx_language:tx language}, {helpb tx_spell:tx spell}, {helpb tx_normalize:tx normalize}, {helpb tx_exercise:tx exercise}; {helpb txtopical:all commands by topic}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
