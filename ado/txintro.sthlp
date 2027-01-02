{smcl}
{* *! version 0.9.0  31dec2026}{...}

{phang}
{help tx:TX-1} {hline 2} Introduction

{title:Contents}

{col 14}Section{col 27}Topic
{col 14}{hline 52}
{help txintro##text:{col 14}{bf:[TX-1.1]}{col 27}{bf:Texts as data}}
{help txintro##words:{col 14}{bf:[TX-1.2]}{col 27}{bf:The words used}}
{help txintro##choose:{col 14}{bf:[TX-1.3]}{col 27}{bf:Which method for which question}}
{help txintro##trust:{col 14}{bf:[TX-1.4]}{col 27}{bf:Can the numbers be trusted?}}


{marker text}{...}
{title:Texts as data}

{pstd}
A computer cannot read, but it can count. Most methods of text analysis turn texts into numbers (how often a word
occurs, how alike two texts are, which of ten topics a text is about) and leave the rest to statistics. The numbers
are useful when they are checked against what a person would say after reading.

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

{marker choose}{...}
{title:Which method for which question}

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
A sentiment score or a machine-made code is a measurement with errors, and the errors are rarely random. Draw some
documents ({helpb tx_gold:tx gold sample}), code them by hand ({helpb tx_gold:tx gold code}), and compare
({helpb tx_validate:tx validate}). If the codes go into a regression, {helpb tx_ppi:tx ppi} and
{helpb tx_dsl:tx dsl} use the hand-coded part to correct estimates and standard errors.

{title:Also see}

{pstd}{helpb txstart:[TX-4] Getting started}, {helpb txtopical:[TX-2] Commands by topic}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
