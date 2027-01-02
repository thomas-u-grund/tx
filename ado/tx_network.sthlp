{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##vectors:[TX-4.7] Word vectors and networks}

{pstd}{* txweb}On the web: {browse "https://txcommands.org/reference/network.html":this command}. Worked examples with results: {browse "https://txcommands.org/tutorial-discourse.html":Tutorial 21, Text networks and discourse networks}.{p_end}

{title:Title}

{p 4 8 2}{cmd:tx network} {hline 2} Make a text network for {cmd:nwcommands}

{title:Syntax}

{p 8 16 2}{cmd:tx network} {ifin}{cmd:,} {opt dtm(matrix)} {opt frame(name)} [{opt words} {opt force} {opt replace}]

{title:Names in the syntax}{* txnames}

{phang}{cmd:dtm(matrix)} is the name you gave a word matrix with {cmd:tx dtm, name()}.{p_end}

{phang}{cmd:frame(name)} is a name you choose for a new Stata frame, a second dataset in memory, that receives the results; look at it with {cmd:frame} {it:name}{cmd:: list}. Your data stay as they are. {opt replace} overwrites a frame of that name.{p_end}

{title:Description}

{pstd}
{cmd:tx network} answers the question: which documents, or which words, are connected in your texts? It writes a list of
ties into a frame, one row per tie, with the variables {it:from}, {it:to} and {it:weight}. Two documents are tied if
they share a term that not all documents use. With {opt words}, words are tied by the documents they share. This is the
method of Bail's R package {it:textnets}. The command makes the ties; it does not draw or analyse the network.

{title:When to use it}

{pstd}
Use it when you want to see your texts as a network, for instance to find groups of similar speakers. Analyse and draw
it with {cmd:nwcommands}, which is installed separately. For how similar two documents are,
{helpb tx_sim:tx sim} is more direct. For networks of actors and the positions they take, use
{helpb tx_discourse:tx discourse}. To find blocks of nodes, see {helpb tx_blockmodel:tx blockmodel}.

{title:Options}

{pstd}{it:if} and {it:in} restrict the documents between which, or from which, ties are made, as if the matrix had been made from those observations.

{phang}{opt dtm(matrix)} a word matrix made by {helpb tx_dtm:tx dtm}. Required. It decides which terms count: stop
words, stemming and trimming are set there.{p_end}

{phang}{opt frame(name)} the new frame with the ties. Required.{p_end}

{phang}{opt words} tie words instead of documents.{p_end}

{phang}{opt force} allow more than 1,000,000 ties, up to 20,000,000.{p_end}

{phang}{opt replace} overwrites the frame.{p_end}

{title:How to read the output}

{pstd}
On screen is the number of ties. In the frame, {it:from} and {it:to} are the identifiers of two documents (or two
terms), and {it:weight} says how strong the tie is. Each pair appears once. The weights are only meaningful compared with
one another.

{title:A worked example}

{pstd}
The commands under {it:Examples} tie the inaugural addresses through their stemmed words. There are 1,770 ties, which is
every possible pair of 60 speeches: each two speeches share some word that not all use. The network is therefore
complete, and the information is in the weights. They run from 0.0001 to 0.0013. The strongest tie is between Trump's
speeches of 2017 and 2025. The last two commands need {cmd:nwcommands}: {cmd:frame change ties} switches to the frame,
and {cmd:nwfromedge from to weight, undirected} turns the list into a network.

{title:What commonly goes wrong}

{phang}{bf:Everything is tied to everything.} With long documents almost every pair shares some word. Keep only ties
above a weight you choose, or trim the matrix.{p_end}
{phang}{bf:Too many ties.} Networks grow with the square of their size. With {opt words} the 60 speeches give about 4.7
million ties. Trim the matrix with {opt mindocfreq()} or {opt maxterms()} of {helpb tx_dtm:tx dtm} before you use
{opt force}.{p_end}
{phang}{bf:Length and period.} A tie between two texts can reflect when they were written as much as what they
say.{p_end}
{phang}{bf:Groups as nodes.} To have one node per speaker or party, combine their texts first
({helpb tx_reshape:tx reshape}).{p_end}

{title:Technical details}

{pstd}
For documents, the weight is the sum, over the shared terms, of the products of their TF-IDF weights: the term's share
of the document's words times the natural logarithm of the number of documents over the number with the term. For words,
the weight is the sum over documents of the products of two numbers, one for each word: the share of the word's uses
that fall in the document, times the natural logarithm of the number of terms over the number of different terms in the
document.

{pstd}
{it:textnets} can also keep only nouns. {cmd:tx network} has no option for that: tag the words with
{helpb tx_annotate:tx annotate}, put the nouns of each document into a text variable and build the matrix from that.

{title:Stored results}

{p 4 4 2}{cmd:r(N_ties)}


{title:Examples}

{pstd}Click a command to run it. Those that are not underlined need a file, model or package of your own.{p_end}

{p 8 12 2}{stata "tx webuse inaugural, clear":. tx webuse inaugural, clear}{p_end}
{p 8 12 2}{stata "tx dtm, name(m) stopwords(english) numbers(drop) stem replace":. tx dtm, name(m) stopwords(english) numbers(drop) stem replace}{p_end}
{p 8 12 2}{stata "tx network, dtm(m) frame(ties) replace":. tx network, dtm(m) frame(ties) replace}{p_end}
{p 8 12 2}{stata "frame ties: list in 1/10":. frame ties: list in 1/10}{p_end}
{p 8 12 2}{cmd:. frame change ties}{p_end}
{p 8 12 2}{cmd:. nwfromedge from to weight, undirected}{p_end}


{title:Also see}

{pstd}
{helpb tx_vectors:tx vectors}, {helpb tx_similar:tx similar}, {helpb tx_compose:tx compose}, {helpb tx_analogy:tx analogy}, {helpb tx_embedreg:tx embedreg}, {helpb tx_blockmodel:tx blockmodel}, {helpb tx_discourse:tx discourse}; {helpb txtopical:all commands by topic}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
