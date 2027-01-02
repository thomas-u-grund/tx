{smcl}
{* *! version 0.9.0  31dec2026}{...}

{phang}
{help tx:TX-1} {hline 2} Introduction

{title:Contents}

{col 14}Section{col 27}Topic
{col 14}{hline 52}
{help txintro##text:{col 14}{bf:[TX-1.1]}{col 27}{bf:Texts as data}}
{help txintro##numbers:{col 14}{bf:[TX-1.2]}{col 27}{bf:From text to numbers}}
{help txintro##measure:{col 14}{bf:[TX-1.3]}{col 27}{bf:Ways of measuring}}
{help txintro##choose:{col 14}{bf:[TX-1.4]}{col 27}{bf:Which method for which question}}
{help txintro##trust:{col 14}{bf:[TX-1.5]}{col 27}{bf:Can the numbers be trusted?}}
{help txintro##words:{col 14}{bf:[TX-1.6]}{col 27}{bf:The words used}}


{marker text}{...}
{title:Texts as data}

{pstd}
Much of what people say and decide is written down: speeches, laws, news reports, reviews, answers to open questions,
posts online. Researchers have long read such texts closely, and coded them by hand. That works well for a hundred
documents and badly for a hundred thousand.

{pstd}
A computer does not understand a text the way a reader does, but it can count, and it never tires. Text analysis turns
texts into numbers (how often a word occurs, how alike two texts are, which of ten themes a text is about) and leaves
the rest to statistics. In return for reading everything, you get a simplified picture of each document. The work lies
in choosing a simplification that keeps what your question is about.

{marker numbers}{...}
{title:From text to numbers}

{pstd}
The usual first step is to cut each text into words, called {it:tokens}, and to count them. The result is a large
table with one row per document and one column per word, the {it:document-term matrix}. It forgets the order of the
words: "the government taxes the banks" and "the banks tax the government" look nearly the same. For many questions,
such as what a speech is about, that matters little. For questions about who did what to whom, it matters a lot.

{pstd}
Before counting you make choices. Very common words such as {it:the} and {it:of} are often dropped. Endings may be cut
off, so that {it:tax} and {it:taxes} count as one. Rare words can be left out. None of these choices is right for every
study, and they can change the results. Try more than one, and say in your paper what you did.

{pstd}
Another way to turn text into numbers is to use an {it:AI model} that has learned from very much text. It represents a
word or a whole document as a list of numbers (a {it:vector}) such that texts with similar meaning get similar numbers,
even when they use different words.

{marker measure}{...}
{title:Ways of measuring}

{pstd}
{it:Counting and comparing.} The simplest methods show which words are frequent, which are typical of one group, and in
what context a word appears. They are easy to explain and a good place to start.

{pstd}
{it:Word lists.} A {it:dictionary} says in advance which words stand for which idea, and the computer counts them in
each document. You see exactly what is measured. The risk is that words mean different things in different places:
{it:liability} is bad news in a product review and an ordinary term in an annual report.

{pstd}
{it:Finding patterns without examples.} A {it:topic model} looks for words that tend to occur together and reports how
much of each document belongs to each group of words. {it:Scaling} places documents along a line according to the words
they use. Such {it:unsupervised} methods need no coding by hand, but they do not know what you are interested in. You
have to read documents to find out what a topic or a dimension means.

{pstd}
{it:Learning from examples.} If you can code some documents yourself, a {it:classifier} can learn which words go with
which category and code the rest. This is {it:supervised} learning. How well it does depends on how clear the categories
are and how many examples you give it.

{pstd}
{it:Asking an AI model.} Large AI models (LLMs, such as Claude or Llama) can apply categories that you describe in
plain words, much as you would instruct a research assistant. They need no training examples from you, but they make
mistakes too, and results can change with the model and with the wording of your instructions.

{marker choose}{...}
{title:Which method for which question}

{pstd}Start from the question, not from the method:{p_end}

{p2colset 5 48 50 2}{...}
{p2col:{it:Question}}{it:Commands}{p_end}
{p2line}
{p2col:What do the texts actually say?}{helpb tx_view:view}, {helpb tx_kwic:kwic}{p_end}
{p2col:What is talked about?}{helpb tx_freq:freq}, {helpb tx_lda:lda}, {helpb tx_stm:stm}, {helpb tx_topics:topics}{p_end}
{p2col:How do groups differ?}{helpb tx_keyness:keyness}, {helpb tx_stm:stm}, {helpb tx_effect:effect}{p_end}
{p2col:Where do documents stand, from left to right?}{helpb tx_scale:scale}, {helpb tx_ca:ca}{p_end}
{p2col:How often does my concept occur?}{helpb tx_dict:dict}, {helpb tx_sentiment:sentiment}{p_end}
{p2col:Which category is each document? I can code some.}{helpb tx_gold:gold}, {helpb tx_train:train}, {helpb tx_predict:predict}{p_end}
{p2col:Which category? An AI model should read them.}{helpb tx_llm:llm code}, {helpb tx_classify:classify}{p_end}
{p2col:Which documents are alike or copied?}{helpb tx_sim:sim}, {helpb tx_dup:dup}, {helpb tx_map:map}{p_end}
{p2col:What does a word mean in these texts?}{helpb tx_kwic:kwic}, {helpb tx_vectors:vectors}, {helpb tx_similar:similar}{p_end}
{p2col:Who and where is mentioned?}{helpb tx_annotate:annotate}, {helpb tx_geocode:geocode}{p_end}
{p2col:Who says what, and who agrees?}{helpb tx_discourse:discourse}, {helpb tx_network:network}{p_end}
{p2colreset}{...}

{marker trust}{...}
{title:Can the numbers be trusted?}

{pstd}
Every method above can be wrong, and its errors are rarely random: a word list may miss the irony of one party more
often than of another, and a classifier may do worse on old speeches than on new ones. If the errors are related to what
you want to explain, your conclusions can be wrong even when most documents are coded correctly.

{pstd}
So check. Draw documents at random ({helpb tx_gold:tx gold sample}), code them by hand without looking at the machine's
answer ({helpb tx_gold:tx gold code}), and compare the two ({helpb tx_validate:tx validate}). If the codes go into a
regression, {helpb tx_ppi:tx ppi} and {helpb tx_dsl:tx dsl} use the hand-coded part to correct estimates and standard
errors. For word lists, topics and scales, reading the documents with the highest and lowest values
({helpb tx_view:tx view}) is the least one should do.

{marker words}{...}
{title:The words used}

{p2colset 5 28 30 2}{...}
{p2col:{it:document}}one text, one observation: a speech, a review, an answer{p_end}
{p2col:{it:corpus}}all the documents{p_end}
{p2col:{it:token}}one word (or number) at one place in a document{p_end}
{p2col:{it:term}}a word as such; "taxes" used ten times is one term and ten tokens{p_end}
{p2col:{it:stopwords}}very common words such as {it:the} and {it:of}, often left out{p_end}
{p2col:{it:stemming}}cutting endings so that {it:tax}, {it:taxes} and {it:taxing} count as one{p_end}
{p2col:{it:n-gram}}{it:n} words in a row kept as one term, such as {it:health_care}{p_end}
{p2col:{it:document-term matrix}}one row per document, one column per term, counts in the cells{p_end}
{p2col:{it:dictionary}}lists of words that stand for categories{p_end}
{p2col:{it:topic model}}finds groups of words that occur together, and how much of each document belongs to each group{p_end}
{p2col:{it:embedding}, {it:vector}}a list of numbers that stands for the meaning of a word or a document{p_end}
{p2col:{it:AI model}}a program that has learned from very much text; large ones (LLMs, such as Claude or Llama) follow instructions{p_end}
{p2col:{it:supervised}}learned from examples coded by hand; {it:unsupervised} methods need none{p_end}
{p2colreset}{...}

{title:Also see}

{pstd}{helpb txstart:[TX-3] Getting started}, {helpb txtopical:[TX-4] Commands by topic}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
