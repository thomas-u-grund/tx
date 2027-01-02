{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##topicmodels:[TX-4.4] Topic models}

{pstd}{* txweb}On the web: {browse "https://txcommands.org/reference/rtm.html":this command}. Worked examples with results: {browse "https://txcommands.org/tutorial-topics-over-time.html":Tutorial 14, More on topic models}.{p_end}

{title:Title}

{p 4 8 2}{cmd:tx rtm} {hline 2} Topics of documents that link to one another

{title:Syntax}

{p 8 16 2}{cmd:tx rtm} {ifin}{cmd:,} {opt dtm(matrix)} {opt k(#)} {opt link:s(frame)} [{opt from(var)} {opt to(var)} {opt gen:erate(stub)} {opt sug:gest(frame)} {opt top(#)} {opt maxit:er(#)} {opt alpha(#)} {opt eta(#)} {opt neg:atives(#)} {opt seed(#)} {opt replace}]{p_end}

{title:Names in the syntax}{* txnames}

{phang}{cmd:dtm(matrix)} is the name you gave a word matrix with {cmd:tx dtm, name()}.{p_end}

{title:Description}

{pstd}
{cmd:tx rtm} answers the question: what do linked documents have in common? It fits the {it:relational topic model} of
Chang and Blei (2009): documents that are linked, by citation, reply or hyperlink, tend to share topics. The model learns
the topics from the words and the links together, and for each topic how much sharing it raises the chance of a link.

{title:When to use it}

{pstd}
Use it for collections with links between documents, such as articles that cite each other or posts that answer each
other, when you want topics that account for the links, or want to find documents that are likely to belong together but
are not linked. Without links, use {helpb tx_lda:tx lda} or {helpb tx_stm:tx stm}. For links between persons or
organisations named in the text, see {helpb tx_nubbi:tx nubbi}.

{title:Options}

{phang}{opt dtm(matrix)} the word matrix of the documents. Required.{p_end}
{phang}{opt k(#)} number of topics, 2 to 500 and no more than the documents with words. Required.{p_end}
{phang}{opt link:s(frame)} a frame with one link per observation. Required.{p_end}
{phang}{opt from(var)} {opt to(var)} the variables of that frame that hold the document identifiers of the two ends.
Defaults {cmd:from} and {cmd:to}.{p_end}
{phang}{opt gen:erate(stub)} topic shares go to {it:stub}1, {it:stub}2, ... Default {cmd:topic}.{p_end}
{phang}{opt sug:gest(frame)} a new frame listing, for each document, the unlinked documents it is likeliest to be linked
with. It compares every pair, and takes at most 20,000 documents.{p_end}
{phang}{opt top(#)} how many suggestions per document. Default 5.{p_end}
{phang}{opt maxit:er(#)} sweeps of the sampler. Default 1000, at least 10.{p_end}
{phang}{opt alpha(#)} how evenly a document is spread over topics. Default 0.1.{p_end}
{phang}{opt eta(#)} prior of the words in a topic. Default 0.01.{p_end}
{phang}{opt neg:atives(#)} number of pretend pairs without a link that keeps the estimates finite. Default the number of
links.{p_end}
{phang}{opt seed(#)} the seed. Default 1. The result depends on it.{p_end}
{phang}{opt replace} replaces variables and the suggest frame.{p_end}

{title:How to read the output}

{pstd}
On screen: the documents, words and links used, and for each topic its {it:link weight} and six most probable words. A
higher weight means that two documents sharing the topic are more likely to be linked; a negative weight, less likely. A
note counts links that are left out because an end names a document that is not used, or both ends name the same document.
The variables {cmd:topic1}, ... hold the shares of each document; documents without words are missing.

{pstd}
The frame of {opt suggest()} has {it:docid}, {it:other}, {it:rank} (1 is the likeliest) and {it:probability}. Read the
probabilities as a ranking of candidates, not as measured chances.

{title:A worked example}

{pstd}
The command under {it:Examples} assumes a word matrix {it:m} of your documents and a frame {it:cites} with the variables
{it:from} and {it:to}, holding the identifiers of citing and cited documents. It fits ten topics and writes the most likely
missing links to the frame {it:s}.

{title:What commonly goes wrong}

{phang}{bf:The identifiers do not match.} The values of {it:from} and {it:to} must be those of the identifier variable of
the documents. Check the number of links in the output.{p_end}
{phang}{bf:Direction is expected.} A link from A to B is the same as from B to A, and repeated links count once.{p_end}
{phang}{bf:Suggested links are taken as missing links.} They are documents with similar topics. Read them.{p_end}
{phang}{bf:One seed is trusted.} Fit with several values of {opt seed()}.{p_end}

{title:Technical details}

{pstd}
Fitted by Gibbs sampling with the exponential link function: the probability of a link between two documents is
exp(intercept + the sum over topics of the weight times the two documents' shares), at most 1. The intercept and weights are
the closed-form estimates of the paper, updated during sampling. The shares of a document are (words assigned to the topic +
alpha) / (words + {it:k} alpha).

{title:Stored results}

{pstd}{cmd:r(N)}, {cmd:r(N_terms)}, {cmd:r(N_links)}, {cmd:r(intercept)}; matrix {cmd:r(weight)}, one row per
topic{p_end}


{title:Examples}

{pstd}Click a command to run it. Those that are not underlined need a file, model or package of your own.{p_end}

{p 8 12 2}{cmd:. tx rtm, dtm(m) k(10) links(cites) suggest(s)}{p_end}


{title:Also see}

{pstd}
{helpb tx_lda:tx lda}, {helpb tx_stm:tx stm}, {helpb tx_effect:tx effect}, {helpb tx_searchk:tx searchk}, {helpb tx_newdocs:tx newdocs}, {helpb tx_permtest:tx permtest}, {helpb tx_nubbi:tx nubbi}, {helpb tx_hlda:tx hlda}, {helpb tx_lsa:tx lsa}, {helpb tx_ca:tx ca}, {helpb tx_topics:tx topics}; {helpb txtopical:all commands by topic}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
