{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##load:[TX-4.1] Load and prepare text}

{pstd}{* txweb}On the web: {browse "https://txcommands.org/reference/dtm.html":this command}. Worked examples with results: {browse "https://txcommands.org/tutorial-words.html":Tutorial 3, From text to words}.{p_end}

{title:Title}

{p 4 8 2}{cmd:tx dtm} {hline 2} Build a document-term matrix

{title:Syntax}

{p 8 16 2}{cmd:tx dtm} [{it:textvar}] {ifin}{cmd:,} {opt name(matrix)} [{opt tok:ens(tokens)} | {it:token_options}] [{it:options}]

{title:Names in the syntax}{* txnames}

{phang}{cmd:name(matrix)} is a name you choose. It is not a variable or a file: later commands use it to refer to the matrix. It is kept until Stata closes ({helpb tx_save:tx save} keeps it on disk, {helpb tx_dir:tx dir} lists the names in use). For example {cmd:tx dtm, name(m)} and then {cmd:tx lda, dtm(m) k(6)}.{p_end}

{phang}{cmd:tokens(tokens)} is the name you gave the tokens with {cmd:tx token, name()}.{p_end}

{title:Description}

{pstd}
{cmd:tx dtm} builds a {it:document-term matrix}: a table with one row per document, one column per word (a {it:term}), and in
each cell how often the word occurs in the document. Most methods for counting, comparing and modelling texts start from it.
It requires {helpb tx set}. The counts are stored outside the dataset, so there is no limit from Stata's number of variables,
and your data are not changed.

{title:When to use it}

{pstd}
Use it before {helpb tx_lda:tx lda}, {helpb tx_keyness:tx keyness}, {helpb tx_sim:tx sim}, {helpb tx_train:tx train} and other
commands that take {opt dtm()}. A word matrix ignores the order of words. If order matters, use tokens
({helpb tx_token:tx token}), n-grams (pairs of words), or models based on meaning ({helpb tx_embed:tx embed}). To have the
counts as data, use {helpb tx_export:tx export}.

{title:Options}

{phang}{opt name(matrix)} is required: the name of the matrix.{p_end}

{phang}{opt tok:ens(tokens)} uses the result of {helpb tx token}. The words are then exactly those of the tokens, so no token
options may be given. Documents are matched on the identifier, never on the order of observations, and it is an error if a
document's text has changed since the tokens were made.{p_end}

{phang}{it:token_options} are those of {helpb tx token}, such as {opt stopwords()}, {opt stem}, {opt numbers()} and
{opt ngrams()}, used when {opt tokens()} is not given.{p_end}

{phang}{opt minterm:freq(#)} drops terms that occur fewer than # times in all. Default 1, no trimming.{p_end}

{phang}{opt mindoc:freq(#)} drops terms found in fewer than # documents. Default 1. Raise it to remove rare words and
misspellings, which make the matrix large and tell you little.{p_end}

{phang}{opt maxdoc:prop(#)} drops terms found in more than this share of documents, a number above 0 and at most 1. Default 1.
Lower it to remove words that nearly every document has and that therefore tell documents apart badly.{p_end}

{phang}{opt maxterm:s(#)} keeps only the # most frequent terms. Default 0, no limit.{p_end}

{phang}{opt hash(#)} uses feature hashing: every term is put by a fixed rule, computed from its spelling, into one of # columns
(at most 16,777,216), named {it:h1} to {it:h#}. Terms can share a column, and you can no longer read which word a column
is. The same word goes to the same column in every corpus, which keeps the size of a matrix bounded and lets matrices be
compared. Default 0, off.{p_end}

{phang}{opt replace} replaces a matrix of the same name.{p_end}

{title:How to read the output}

{pstd}
One line reports the number of documents, the number of terms and the share of {it:empty cells}. Most cells of a word matrix
are zero, because each document uses only a few of all words; that is normal. To see the counts, use
{cmd:tx export, dtm(}{it:name}{cmd:) frame(}{it:name}{cmd:)}.

{title:A worked example}

{pstd}
The first command under {it:Examples} builds a matrix of the 60 inaugural addresses without English stop words and numbers,
with words reduced to stems: 5,464 terms, and 89.3% of the cells are empty. The second starts from the text again: no stop words are removed and no stems
are formed, because no token options were given for it. It keeps only terms found in at least 5 speeches and in at most 80%
of them, which leaves 2,380 terms and 79.3% empty cells. Without trimming there would be 9,563 terms.

{title:What commonly goes wrong}

{phang}{bf:Options do not carry over.} Each {cmd:tx dtm} starts from the text with its own options. To share them, make tokens
once and use {opt tokens()}.{p_end}

{phang}{bf:Too much trimming.} A high {opt mindocfreq()} in a small collection can remove the very words you care about. Look
at the number of terms after each change.{p_end}

{phang}{bf:Empty documents.} A short document can lose all its terms. It stays in the matrix with zeros, and later commands
may leave it out.{p_end}

{phang}{bf:Changed data.} A matrix holds the texts as they were. Build it again after editing them.{p_end}

{title:Technical details}

{pstd}
The limits {opt mintermfreq()}, {opt mindocfreq()} and {opt maxdocprop()} are applied together to the counts of the whole
matrix; {opt maxterms()} then keeps the most frequent of the remaining terms. With {opt hash(#)}, trimming applies to the
words, before they are hashed.

{title:Stored results}

{p 4 4 2}{cmd:r(N_docs)}, {cmd:r(N_terms)}, {cmd:r(N_nonzero)} (cells that are not zero), {cmd:r(sparsity)} (share of empty cells,
0 to 1), {cmd:r(textvar)}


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
