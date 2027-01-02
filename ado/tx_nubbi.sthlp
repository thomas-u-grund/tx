{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##topicmodels:[TX-4.4] Topic models}

{pstd}{* txweb}On the web: {browse "https://txcommands.org/reference/nubbi.html":this command}. Worked examples with results: {browse "https://txcommands.org/tutorial-discourse.html":Tutorial 21, Text networks and discourse networks}.{p_end}

{title:Title}

{p 4 8 2}{cmd:tx nubbi} {hline 2} What entities are about, and what their relations are about (Nubbi)

{title:Syntax}

{p 8 16 2}{cmd:tx nubbi} {ifin}{cmd:,} {opt dtm(matrix)} {opt ent:ities(var var)} {opt k(#)} {opt frame(name)} {opt pair:s(name)} [{opt kp:air(#)} {opt maxit:er(#)} {opt alpha(#)} {opt eta(#)} {opt xi(#)} {opt seed(#)} {opt replace}]

{title:Names in the syntax}{* txnames}

{phang}{cmd:dtm(matrix)} is the name you gave a word matrix with {cmd:tx dtm, name()}.{p_end}

{phang}{cmd:frame(name)} is a name you choose for a new Stata frame, a second dataset in memory, that receives the results; look at it with {cmd:frame} {it:name}{cmd:: list}. Your data stay as they are. {opt replace} overwrites a frame of that name.{p_end}

{title:Description}

{pstd}
Some texts are about one person, organisation or country, others about two of them together. {cmd:tx nubbi} answers two
questions at once: what is each of them about, and what is particular about the relation between two? It fits Nubbi
({it:networks uncovered by Bayesian inference}; Chang, Boyd-Graber and Blei 2009). A word in a text about two may come from
what the first is about, from what the second is about, or from their relation. So the relation topics collect what is
particular to the pair, such as trade or conflict, rather than what each is known for anyway.

{title:When to use it}

{pstd}
Use it when you know which persons, organisations or places each document is about, for example a news paragraph naming one
or two countries. If you want the network of who is mentioned with whom, or who agrees with whom, use
{helpb tx_network:tx network} or {helpb tx_discourse:tx discourse}; for links between whole documents,
{helpb tx_rtm:tx rtm}.

{title:Options}

{phang}{opt dtm(matrix)} the word matrix of the documents. Required.{p_end}
{phang}{opt ent:ities(var var)} two variables naming who each document is about. Required. Leave the second empty (or
missing) for a document about one.{p_end}
{phang}{opt k(#)} topics of entities, 2 to 500. Required.{p_end}
{phang}{opt kp:air(#)} topics of relations, 2 to 500. Default: as many as {opt k()}.{p_end}
{phang}{opt frame(name)} a new frame with one row per entity and its topic shares. Required.{p_end}
{phang}{opt pair:s(name)} a new frame with one row per pair. Required, and another name than {opt frame()}.{p_end}
{phang}{opt maxit:er(#)} sweeps of the sampler. Default 1000, at least 20.{p_end}
{phang}{opt alpha(#)} prior of the topic shares. Default 0.1.{p_end}
{phang}{opt eta(#)} prior of the words in a topic. Default 0.01.{p_end}
{phang}{opt xi(#)} prior of where a word comes from (first, second, relation). Default 1.{p_end}
{phang}{opt seed(#)} the seed. Default 1. The result depends on it.{p_end}
{phang}{opt replace} overwrites the two frames.{p_end}

{title:How to read the output}

{pstd}
On screen: the numbers of documents, words, entities and pairs, then the six most probable words of each topic of entities
and of each topic of relations. Nothing is added to your data.

{pstd}
The frame of {opt frame()} has {it:entity}, {it:alone} and {it:together} (the number of documents about it alone and with
another) and {it:topic1}, ..., the shares of the entity topics; each variable is labelled with the topic's words. The frame of
{opt pairs()} has {it:entity} and {it:other}, {it:from_entity}, {it:from_other} and {it:from_pair} (the shares of the pair's
words that come from each source) and {it:relation1}, ..., the shares of the relation topics. Order within a pair does not
matter.

{title:A worked example}

{pstd}
The command under {it:Examples} assumes a word matrix {it:m} of documents with the variables {it:country} and {it:other}. It
finds ten topics of countries and ten of relations, and writes the frames {it:countries} and {it:relations}. Look first at
{it:from_pair}: where it is small, the text about the two says little beyond what is said about each, and the relation shares
rest on few words.

{title:What commonly goes wrong}

{phang}{bf:A document names no one.} Every document used needs at least one entity. Use {it:if} to leave the others out.{p_end}
{phang}{bf:No document is about two.} Then there are no relations and the command stops. Relations can be separated from
entities only if some documents are about one entity.{p_end}
{phang}{bf:One entity has several spellings.} "US" and "United States" are two entities. Make the names alike
first.{p_end}
{phang}{bf:Rare pairs.} A pair with one short document has little to estimate from.{p_end}

{title:Technical details}

{pstd}
Fitted by collapsed Gibbs sampling. A document about one entity draws its words from that entity's mixture of {opt k()}
topics; a document about two draws each word from the first entity's mixture, the second's, or a mixture of {opt kpair()}
relation topics of the pair. Estimates are averages over every tenth sweep of the second half. Naming the same entity twice
counts as one.

{title:Stored results}

{pstd}{cmd:r(N)}, {cmd:r(N_terms)}, {cmd:r(N_entities)}, {cmd:r(N_pairs)}; the words of the topics in {cmd:r(words_1)}, ...
and {cmd:r(relation_1)}, ...{p_end}


{title:Examples}

{pstd}Click a command to run it. Those that are not underlined need a file, model or package of your own.{p_end}

{p 8 12 2}{cmd:. tx nubbi, dtm(m) entities(country other) k(10) frame(countries) pairs(relations)}{p_end}


{title:Also see}

{pstd}
{helpb tx_lda:tx lda}, {helpb tx_stm:tx stm}, {helpb tx_effect:tx effect}, {helpb tx_searchk:tx searchk}, {helpb tx_newdocs:tx newdocs}, {helpb tx_permtest:tx permtest}, {helpb tx_rtm:tx rtm}, {helpb tx_hlda:tx hlda}, {helpb tx_lsa:tx lsa}, {helpb tx_ca:tx ca}, {helpb tx_topics:tx topics}; {helpb txtopical:all commands by topic}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
