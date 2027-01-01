{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##measure:[TX-2.3] Measure}

{title:Title}

{p 4 8 2}{cmd:tx dictlearn} {hline 2} Build a dictionary from an outcome or from seed words

{title:Syntax}

{p 8 16 2}{cmd:tx dictlearn} {it:outcome} {ifin}{cmd:,} {opt dtm(matrix)} {opt sav:ing(filename)} [{opt logit} {opt cat:egory(name)} {opt count:s} {opt seed(#)} {opt sel:ection(method)} {opt replace}]{p_end}
{p 8 16 2}{cmd:tx dictlearn} {ifin}{cmd:,} {opt tok:ens(tokens)} {opt seedw:ords(filename)} {opt sav:ing(filename)} [{opt w:indow(#)} {opt minc:ount(#)} {opt minp:airs(#)} {opt top(#)} {opt frame(name)} {opt replace}]

{title:Names in the syntax}{* txnames}

{phang}{cmd:dtm(matrix)} is the name you gave a word matrix with {cmd:tx dtm, name()}.{p_end}

{phang}{cmd:tokens(tokens)} is the name you gave the tokens with {cmd:tx token, name()}.{p_end}

{phang}{cmd:frame(name)} is a name you choose for a new Stata frame, a second dataset in memory, that receives the results; look at it with {cmd:frame} {it:name}{cmd:: list}. Your data stay as they are. {opt replace} overwrites a frame of that name.{p_end}

{title:Description}

{pstd}
Runs Stata's {helpb lasso} of {it:outcome} on the share of each word in each document ({opt counts}: on its count) and
saves the words it keeps, with their coefficients as weights, as a dictionary for {helpb tx dict}. With {opt logit},
{it:outcome} is 0 or 1. {opt selection()} is passed to {cmd:lasso}; the default is {cmd:selection(cv)}, and {cmd:selection(plugin)} where cross-validation finds no best penalty.

{pstd}
The score of {cmd:tx dict} plus the constant shown is the lasso prediction (the log odds with {opt logit}). Trim the
matrix first ({opt mindocfreq()}, stop words): every word is a variable.

{pstd}
To score documents, the text has to be cut into words exactly as for the matrix (stemming, stop words and so on), so use the
{cmd:tx dict} command that is printed, also kept in {cmd:r(score)}. A share is of all words of a document, also of words
trimmed off the matrix. Documents that are not in the matrix are not used. Matrices made with {opt ngrams()} or
{opt characters()} are refused, as {cmd:tx dict} cannot score with them.

{title:From seed words}

{pstd}
No outcome is needed: give a few words for each category in a dictionary file ({opt seedwords()}), and the words that
keep company with them are added. For every word and category, {cmd:tx dictlearn} computes the normalised pointwise
mutual information (between -1 and 1) of the word and the seed words over all pairs of words at most {opt window(#)}
(default 5) positions apart in a document. A word goes to its best category if the value is above 0, the word occurs
at least {opt mincount(#)} times (default 10) and is seen near the seeds at least {opt minpairs(#)} times (default 3).
The {opt top(#)} (default 30) words of each category are saved, after the seeds. {opt frame()} holds them with
{it:npmi}, {it:pairs} and {it:count}. Remove stop words when making the tokens, and read the list before using it: words
that keep company are not always words that mean the same.

{title:Stored results}

{p 4 4 2}{cmd:r(N)}, {cmd:r(N_words)}, {cmd:r(constant)}, {cmd:r(score)}; from seed words {cmd:r(N)}, {cmd:r(N_words)}


{title:Examples}

{pstd}Click a command to run it. Those that are not underlined need a file, model or package of your own.{p_end}

{p 8 12 2}{stata "tx webuse messages, clear":. tx webuse messages, clear}{p_end}
{p 8 12 2}{stata "tx dtm, name(m) stopwords(english) stem replace":. tx dtm, name(m) stopwords(english) stem replace}{p_end}
{p 8 12 2}{stata "tx dictlearn truth, dtm(m) logit saving(complaint_words.tsv) replace":. tx dictlearn truth, dtm(m) logit saving(complaint_words.tsv) replace}{p_end}
{p 8 12 2}{stata "tx dict using complaint_words.tsv, generate(d_) proportion replace":. tx dict using complaint_words.tsv, generate(d_) proportion replace}{p_end}
{p 8 12 2}{cmd:. tx dictlearn, tokens(w) seedwords(seeds.csv) saving(more.tsv)}{p_end}


{title:Also see}

{pstd}
{helpb tx_dict:tx dict}, {helpb tx_sentiment:tx sentiment}, {helpb tx_sim:tx sim}, {helpb tx_strdist:tx strdist}, {helpb tx_reuse:tx reuse}, {helpb tx_dup:tx dup}, {helpb tx_annotate:tx annotate}, {helpb tx_geocode:tx geocode}, {helpb tx_tagger:tx tagger}, {helpb tx_assoc:tx assoc}; {helpb txtopical:all commands by topic}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
