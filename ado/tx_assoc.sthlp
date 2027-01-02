{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##measure:[TX-4.3] Measure}

{title:Title}

{p 4 8 2}{cmd:tx assoc} {hline 2} Association rules between words

{title:Syntax}

{p 8 16 2}{cmd:tx assoc}{cmd:,} {opt dtm(matrix)} {opt frame(name)} [{opt sup:port(#)} {opt conf:idence(#)} {opt maxl:ength(#)} {opt replace}]

{title:Names in the syntax}{* txnames}

{phang}{cmd:dtm(matrix)} is the name you gave a word matrix with {cmd:tx dtm, name()}.{p_end}

{phang}{cmd:frame(name)} is a name you choose for a new Stata frame, a second dataset in memory, that receives the results; look at it with {cmd:frame} {it:name}{cmd:: list}. Your data stay as they are. {opt replace} overwrites a frame of that name.{p_end}

{title:Description}

{pstd}
Finds rules "documents that use these words also use that one" (Agrawal and Srikant 1994). {opt support()} is the least
share of documents with all the words of a rule (default .1), {opt confidence()} the least share of those with the
left side that also have the right (default .8), {opt maxlength()} the most words in a rule, both sides (default 3).
{it:lift} is the confidence over the share of documents with the right-hand word; above 1 the words go together. The
rules match those of {cmd:apriori()} of the R package arules with {cmd:minlen=2}.

{title:Stored results}

{p 4 4 2}{cmd:r(N_rules)}, {cmd:r(N_docs)}


{title:Examples}

{pstd}Click the commands in turn to run them.{p_end}

{p 8 12 2}{stata "tx webuse residents, clear":. tx webuse residents, clear}{p_end}
{p 8 12 2}{stata "tx dtm, name(m) stopwords(english) replace":. tx dtm, name(m) stopwords(english) replace}{p_end}
{p 8 12 2}{stata "tx assoc, dtm(m) support(.05) confidence(.6) frame(rules) replace":. tx assoc, dtm(m) support(.05) confidence(.6) frame(rules) replace}{p_end}
{p 8 12 2}{stata "frame rules: list in 1/10":. frame rules: list in 1/10}{p_end}


{title:Also see}

{pstd}
{helpb tx_dict:tx dict}, {helpb tx_dictlearn:tx dictlearn}, {helpb tx_sentiment:tx sentiment}, {helpb tx_sim:tx sim}, {helpb tx_strdist:tx strdist}, {helpb tx_reuse:tx reuse}, {helpb tx_dup:tx dup}, {helpb tx_annotate:tx annotate}, {helpb tx_geocode:tx geocode}, {helpb tx_tagger:tx tagger}; {helpb txtopical:all commands by topic}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
