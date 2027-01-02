{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##topicmodels:[TX-4.4] Topic models}

{pstd}{* txweb}On the web: {browse "https://txcommands.org/reference/topics.html":this command}. Worked examples with results: {browse "https://txcommands.org/models.html":Tutorial 16, Local AI models}.{p_end}

{title:Title}

{p 4 8 2}{cmd:tx topics} {hline 2} Find topics from the meaning of documents

{title:Syntax}

{p 8 16 2}{cmd:tx topics} [{it:textvar}] {ifin}{cmd:,} {opt gen:erate(newvar)} {opt emb(vectors)}|{opt mod:el(name|file)} [{it:options}]

{title:Names in the syntax}{* txnames}

{phang}{cmd:emb(vectors)} is the name you gave document vectors with {cmd:tx embed, name()}.{p_end}

{title:Description}

{pstd}
{cmd:tx topics} answers the question: which documents talk about the same thing, even in different words? It groups
documents by the similarity of their {it:embeddings}, lists of numbers that an AI model computes to stand for the meaning of
a text, and then describes each group by the words that set it apart. Each document gets one topic or none, unlike
{helpb tx_lda:tx lda} and {helpb tx_stm:tx stm}, where it is a mixture.

{pstd}
The method follows BERTopic (Grootendorst 2022): UMAP reduces the vectors, HDBSCAN finds dense groups, and class-based
TF-IDF ranks the words. It is an own implementation and does not give the same numbers as the Python package.

{title:When to use it}

{pstd}
Use it for short texts, such as answers to open questions, comments or headlines, where word-count topic models have too
little to go on, and when you want documents sorted into groups. It needs an AI model on your machine
({helpb tx_setup:tx setup}). If shared words are what you want, or shares of several themes per document, use
{helpb tx_lda:tx lda} or {helpb tx_stm:tx stm}. If you know the categories already, see
{helpb tx_train:tx train}.

{title:Options}

{phang}{it:textvar} the text variable. By default the one declared by {helpb tx_set:tx set}. With {opt emb()} it must be the
variable the vectors were made from.{p_end}
{phang}{opt gen:erate(newvar)} the topic of each document, labelled with its words. Required.{p_end}
{phang}{opt emb(vectors)} vectors made by {helpb tx embed}. Give either this or {opt model()}.{p_end}
{phang}{opt mod:el(name|file)} an AI model, to make the vectors now.{p_end}
{phang}{opt maxl:ength(#)} {opt trunc:ation(mode)} {opt cpu} with {opt model()}, as in {helpb tx embed}.{p_end}
{phang}{opt k(#)} make exactly # topics (2 or more). By default the number is found.{p_end}
{phang}{opt mins:ize(#)} smallest topic when the number is found. Default 10. Smaller values give more, smaller topics.{p_end}
{phang}{opt nei:ghbors(#)} neighbours used to reduce the vectors. Default 15. Smaller values favour finer detail.{p_end}
{phang}{opt comp:onents(#)} dimensions after reduction. Default 5.{p_end}
{phang}{opt seed(#)} random number seed. Default 1.{p_end}
{phang}{opt stab:ility(#)} repeat with # other seeds and report how much the grouping changes.{p_end}
{phang}{opt str:ength(newvar)} how close each document is to the centre of its topic.{p_end}
{phang}{opt frame(name)} a new frame with the words of each topic and their scores.{p_end}
{phang}{opt top(#)} words per topic in {opt frame()}. Default 10.{p_end}
{phang}{it:token_options} as in {helpb tx token}, for the words that describe the topics. Here {cmd:numbers(drop)} and the
stop words of {opt language()} (English unless you say otherwise) are the defaults, and {opt maxlength()} is that of the
model, not of a word.{p_end}
{phang}{opt force} allow more than 100,000 documents.{p_end}
{phang}{opt replace} replace variables and frame.{p_end}

{title:How to read the output}

{pstd}
On screen: the number of documents, of topics and of documents in no topic, then each topic's size and first words. Topics are
numbered by size, 1 the largest.

{pstd}
The variable of {opt generate()} holds the topic number; its value label gives the first five words. Documents in no dense
group are missing, and this can be a large part of the data. With {opt k()} every document gets a topic. Documents without
words get no topic either.

{pstd}
{opt strength()} is the cosine between a document's vector and the mean vector of its topic: close to 1 is typical of the
topic. The frame has {it:topic}, {it:n} (documents in it), {it:rank}, {it:term} and {it:score}, a higher score meaning the
word marks the topic more. With {opt stability()} a number up to 1 follows: 1 means the same grouping with every seed, values
near 0 mean no agreement.

{title:A worked example}

{pstd}
The commands under {it:Examples} below load 120 invented comments of residents, install a small embedding model from a file
you have (here {it:minilm.gguf}), and group the comments. The second command is needed only once. Then read the words of each
topic, tabulate the new variable, and read some comments of each group, for instance those with the highest {opt strength()}.

{title:What commonly goes wrong}

{phang}{bf:Topics are taken as findings.} Results depend on the model and the settings, and with other seeds can change,
sometimes after a change to the input too small to see. Use {opt stability()}, read documents from each topic, and before
using topics as measurements check them against hand codes ({helpb tx gold}, {helpb tx validate}).{p_end}
{phang}{bf:Form letters make topics.} Copies and near copies can form groups of their own. Look for them first with
{helpb tx dup}.{p_end}
{phang}{bf:Many documents have no topic.} Try a smaller {opt minsize()}, or set {opt k()}.{p_end}
{phang}{bf:Long texts are cut off.} A model reads a limited length; see {opt truncation()} in {helpb tx embed}.{p_end}

{title:Technical details}

{pstd}
UMAP (McInnes and others 2018) reduces the vectors and HDBSCAN (Campello and others 2013) finds the groups. From 4,096
documents on, nearest neighbours are found approximately, as the Python package does. With {opt k()}, spherical k-means on the
vectors is used instead. The score of a word in a topic is its share of the topic's words times ln(1 + {it:a}/{it:f}), with
{it:a} the average number of words per group and {it:f} the word's total count; documents in no topic count as one more group.
Stability is the mean adjusted Rand index between the first run and the further ones. Comparing every document with every other
takes time that grows with the square of their number.

{title:Stored results}

{pstd}{cmd:r(N)}, {cmd:r(N_topics)}, {cmd:r(N_none)} and, with {opt stability()}, {cmd:r(stability)}{p_end}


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
