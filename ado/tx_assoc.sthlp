{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##measure:[TX-4.3] Measure}

{pstd}{* txweb}On the web: {browse "https://txcommands.org/reference/assoc.html":this command}. Worked examples with results: {browse "https://txcommands.org/tutorial-classify.html":Tutorial 15, Code by hand, train a classifier}.{p_end}

{title:Title}

{p 4 8 2}{cmd:tx assoc} {hline 2} Association rules between words

{title:Syntax}

{p 8 16 2}{cmd:tx assoc} {ifin}{cmd:,} {opt dtm(matrix)} {opt frame(name)} [{opt sup:port(#)} {opt conf:idence(#)} {opt maxl:ength(#)} {opt replace}]

{title:Names in the syntax}{* txnames}

{phang}{cmd:dtm(matrix)} is the name you gave a word matrix with {cmd:tx dtm, name()}.{p_end}

{phang}{cmd:frame(name)} is a name you choose for a new Stata frame, a second dataset in memory, that receives the results; look at it with {cmd:frame} {it:name}{cmd:: list}. Your data stay as they are. {opt replace} overwrites a frame of that name.{p_end}

{title:Description}

{pstd}
{cmd:tx assoc} finds rules of the form "documents that use these words also use that one". The words on the left of a
rule may be one or several; on the right there is one. This is the method known from shopping baskets (people who buy
bread also buy butter), applied to documents and words.

{title:When to use it}

{pstd}
Use it to explore which words go together across documents, above all in short texts such as survey answers. It does
not say why, and the same pattern can come from a fixed phrase. For words that occur next to each other see
{helpb tx_collocations:tx collocations}; for networks of words see {helpb tx_network:tx network}; for themes that
bundle many words see {helpb tx_topics:tx topics}.

{title:Options}

{pstd}{it:if} and {it:in} restrict the documents from which rules are drawn, as if the matrix had been made from those observations.

{phang}{opt dtm(matrix)} is required: the word matrix. Only whether a word is in a document counts, not how often.{p_end}

{phang}{opt frame(name)} is required: the new frame that receives the rules.{p_end}

{phang}{opt support(#)} the least share of documents that have all the words of a rule; default 0.1, above 0 and at most
1. Lower it to see rarer patterns; the number of rules then grows fast.{p_end}

{phang}{opt confidence(#)} the least share of the documents with the left side that also have the right; default 0.8, from
0 to 1.{p_end}

{phang}{opt maxlength(#)} the most words in a rule, both sides together; default 3, from 2 to 10.{p_end}

{phang}{opt replace} replaces the frame.{p_end}

{title:How to read the output}

{pstd}
The screen gives the number of rules and documents. The frame holds one row per rule, highest {it:lift} first:

{p2colset 5 22 24 2}{...}
{p2col:{it:lhs}}the words on the left{p_end}
{p2col:{it:rhs}}the word on the right{p_end}
{p2col:{it:support}}share of all documents with all the words{p_end}
{p2col:{it:confidence}}share of the documents with {it:lhs} that also have {it:rhs}{p_end}
{p2col:{it:lift}}the confidence over the share of documents with {it:rhs}; above 1 the words go together more than
chance{p_end}
{p2col:{it:count}}number of documents with all the words{p_end}
{p2colreset}{...}

{title:A worked example}

{pstd}
The commands under {it:Examples} below use 120 invented comments of residents. With a support of 0.05 and a confidence
of 0.6 there are 121 rules. The first rows have a lift of 20, a confidence of 1 and a count of 6: {it:library} and
{it:branch} go with {it:local}, and {it:pitch} with {it:football}. Rules often come in mirror images, here
{it:football} to {it:pitch} and {it:pitch} to {it:football}. With so few documents, 6 cases can produce an impressive
lift; look at the count and read the comments.

{title:What commonly goes wrong}

{phang}{bf:Too many rules.} A low {opt support()} on a large vocabulary can be too much. The command stops and asks you
to raise {opt support()}, lower {opt maxlength()} or trim the matrix.{p_end}
{phang}{bf:No rules.} Lower {opt support()} or {opt confidence()}, or stem the words.{p_end}
{phang}{bf:High lift from few documents.} Check {it:count}.{p_end}
{phang}{bf:Rules mistaken for causes.} A rule says only that words occur in the same documents.{p_end}

{title:Technical details}

{pstd}
The method is that of Agrawal and Srikant (1994). The rules match those of {cmd:apriori()} of the R package arules with
{cmd:minlen=2}.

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
