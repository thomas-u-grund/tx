{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##topicmodels:[TX-2.4] Topic models}

{title:Title}

{p 4 8 2}{cmd:tx topics} {hline 2} Find topics from the meaning of documents

{title:Syntax}

{p 8 16 2}{cmd:tx topics} [{it:textvar}] {ifin}{cmd:,} {opt gen:erate(newvar)} {opt emb(vectors)}|{opt mod:el(name|file)} [{it:options}]

{p2colset 5 30 32 2}{...}
{p2col:{opt gen:erate(newvar)}}topic of each document, labelled with its words{p_end}
{p2col:{opt emb(vectors)}}vectors made by {helpb tx embed}{p_end}
{p2col:{opt mod:el(name|file)}}or a model, to make the vectors now; with {opt maxl:ength(#)}, {opt trunc:ation(mode)} (as in {helpb tx embed}) and {opt cpu}{p_end}
{p2col:{opt k(#)}}make exactly # topics; by default the number is found{p_end}
{p2col:{opt mins:ize(#)}}smallest topic when the number is found; default 10{p_end}
{p2col:{opt nei:ghbors(#)}}neighbours used to reduce the vectors; default 15{p_end}
{p2col:{opt comp:onents(#)}}dimensions after reduction; default 5{p_end}
{p2col:{opt seed(#)}}random number seed; default 1{p_end}
{p2col:{opt stab:ility(#)}}repeat with # other seeds and report how much the grouping changes{p_end}
{p2col:{opt str:ength(newvar)}}how close each document is to the centre of its topic{p_end}
{p2col:{opt frame(name)}}the words of each topic with their scores{p_end}
{p2col:{opt top(#)}}words per topic in {opt frame()}; default 10{p_end}
{p2col:{it:token_options}}as in {helpb tx token}, for the words that describe the topics; here {cmd:numbers(drop)} and the stop words of {opt language()} (english unless you say otherwise) are the defaults, and {opt maxlength()} is that of the model, not of a word{p_end}
{p2col:{opt force}}allow more than 100,000 documents{p_end}
{p2col:{opt replace}}replace variables and frame{p_end}
{p2colreset}{...}

{title:Names in the syntax}{* txnames}

{phang}{cmd:emb(vectors)} is the name you gave document vectors with {cmd:tx embed, name()}.{p_end}

{phang}{cmd:frame(name)} is a name you choose for a new Stata frame, a second dataset in memory, that receives the results; look at it with {cmd:frame} {it:name}{cmd:: list}. Your data stay as they are. {opt replace} overwrites a frame of that name.{p_end}

{title:Description}

{pstd}
Documents are grouped by the similarity of their embeddings, and each group is described by the words that set it
apart. The method follows BERTopic (Grootendorst 2022): UMAP reduces the vectors, HDBSCAN finds dense groups, and
class-based TF-IDF ranks the words. It is an own implementation and does not give the same numbers as the Python
package. From 4,096 documents on, nearest
neighbours are found approximately, as the package does. With {opt k()}, spherical k-means on the vectors is used instead and every document gets a topic.

{pstd}
Without {opt k()}, documents that belong to no dense group are left missing. That can be a large part of the data.
Topics are numbered by size.

{pstd}
Documents that are copies or near copies of each other, such as form letters or boilerplate, can form topics of
their own. Look for them first with {helpb tx dup}.

{pstd}
Topics are a way to explore, not a finding. Results depend on the model and the settings, and with other seeds can
change, sometimes after a change to the input too small to see: use {opt stability()}, read documents from each topic, and before using topics as measurements check them
against hand codes ({helpb tx gold}, {helpb tx validate}).

{pstd}
Comparing every document with every other takes time that grows with the square of their number.

{title:Stored results}

{p 4 4 2}{cmd:r(N)}, {cmd:r(N_topics)}, {cmd:r(N_none)} and, with {opt stability()}, {cmd:r(stability)}


{title:Examples}

{pstd}Click a command to run it. Those that are not underlined need a file, model or package of your own.{p_end}

{p 8 12 2}{stata "tx webuse residents, clear":. tx webuse residents, clear}{p_end}
{p 8 12 2}{cmd:. tx setup minilm, from(minilm.gguf)}{p_end}
{p 8 12 2}{cmd:. tx topics, model(minilm) generate(topic)}{p_end}


{title:Also see}

{pstd}
{helpb tx_lda:tx lda}, {helpb tx_stm:tx stm}, {helpb tx_effect:tx effect}, {helpb tx_searchk:tx searchk}, {helpb tx_newdocs:tx newdocs}, {helpb tx_permtest:tx permtest}, {helpb tx_rtm:tx rtm}, {helpb tx_nubbi:tx nubbi}, {helpb tx_hlda:tx hlda}, {helpb tx_lsa:tx lsa}, {helpb tx_ca:tx ca}; {helpb txtopical:all commands by topic}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
