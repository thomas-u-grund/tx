{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##topicmodels:[TX-2.4] Topic models}

{title:Title}

{p 4 8 2}{cmd:tx nubbi} {hline 2} What entities are about, and what their relations are about (Nubbi)

{title:Syntax}

{p 8 16 2}{cmd:tx nubbi} {ifin}{cmd:,} {opt dtm(matrix)} {opt ent:ities(var var)} {opt k(#)} {opt frame(name)} {opt pair:s(name)} [{opt kp:air(#)} {opt maxit:er(#)} {opt alpha(#)} {opt eta(#)} {opt xi(#)} {opt seed(#)} {opt replace}]

{p2colset 5 30 32 2}{...}
{p2col:{opt ent:ities(var var)}}who each document is about; the second is empty for a document about one{p_end}
{p2col:{opt k(#)}}topics of entities{p_end}
{p2col:{opt kp:air(#)}}topics of relations; default: as many as {opt k()}{p_end}
{p2col:{opt frame(name)}}one row per entity with its topic shares{p_end}
{p2col:{opt pair:s(name)}}one row per pair: where the words about it come from and its relation-topic shares{p_end}
{p2col:{opt maxit:er(#)}}sweeps of the sampler; default 1000{p_end}
{p2col:{opt alpha(#)} {opt eta(#)} {opt xi(#)}}priors of the shares, of the topic words, and of a word's source;
defaults 0.1, 0.01, 1{p_end}
{p2colreset}{...}

{title:Names in the syntax}{* txnames}

{phang}{cmd:dtm(matrix)} is the name you gave a word matrix with {cmd:tx dtm, name()}.{p_end}

{phang}{cmd:frame(name)} is a name you choose for a new Stata frame, a second dataset in memory, that receives the results; look at it with {cmd:frame} {it:name}{cmd:: list}. Your data stay as they are. {opt replace} overwrites a frame of that name.{p_end}

{title:Description}

{pstd}
Some texts are about one person, organisation or country, others about two of them together. Nubbi ({it:networks
uncovered by Bayesian inference}; Chang, Boyd-Graber and Blei 2009) learns both at once: a word in a text about two may
come from what the first is about, from what the second is about, or from their relation. So the relation topics
collect what is particular to the pair, such as trade or conflict, rather than what each is known for anyway.

{pstd}
Use {cmd:if} to leave out documents about no one. Every entity needs no text of its own, but the model can separate
relations from entities only if some documents are about one entity.

{title:Stored results}

{p 4 4 2}{cmd:r(N)}, {cmd:r(N_terms)}, {cmd:r(N_entities)}, {cmd:r(N_pairs)}, {cmd:r(words_1)}, ...,
{cmd:r(relation_1)}, ...


{title:Examples}

{pstd}Click a command to run it. Those that are not underlined need a file, model or package of your own.{p_end}

{p 8 12 2}{cmd:. tx nubbi, dtm(m) entities(country other) k(10) frame(countries) pairs(relations)}{p_end}


{title:Also see}

{pstd}
{helpb tx_lda:tx lda}, {helpb tx_stm:tx stm}, {helpb tx_effect:tx effect}, {helpb tx_searchk:tx searchk}, {helpb tx_newdocs:tx newdocs}, {helpb tx_permtest:tx permtest}, {helpb tx_rtm:tx rtm}, {helpb tx_hlda:tx hlda}, {helpb tx_lsa:tx lsa}, {helpb tx_ca:tx ca}, {helpb tx_topics:tx topics}; {helpb txtopical:all commands by topic}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
