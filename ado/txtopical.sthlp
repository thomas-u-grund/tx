{smcl}
{* *! version 0.9.0  31dec2026}{...}

{phang}
{help tx:TX-2} {hline 2} Commands by topic


{title:Contents}

{col 14}Section{col 31}Topic
{col 14}{hline 56}
{help txtopical##load:{col 14}{bf:[TX-2.1]}{col 31}{bf:Load and prepare text}}
{help txtopical##describe:{col 14}{bf:[TX-2.2]}{col 31}{bf:Describe}}
{help txtopical##measure:{col 14}{bf:[TX-2.3]}{col 31}{bf:Measure}}
{help txtopical##topicmodels:{col 14}{bf:[TX-2.4]}{col 31}{bf:Topic models}}
{help txtopical##predict:{col 14}{bf:[TX-2.5]}{col 31}{bf:Scale, classify and predict}}
{help txtopical##vectors:{col 14}{bf:[TX-2.6]}{col 31}{bf:Word vectors and networks}}
{help txtopical##pictures:{col 14}{bf:[TX-2.7]}{col 31}{bf:Pictures}}
{help txtopical##coding:{col 14}{bf:[TX-2.8]}{col 31}{bf:Coding and validation}}
{help txtopical##objects:{col 14}{bf:[TX-2.9]}{col 31}{bf:Stored objects and utilities}}


{marker load}{...}
{title:Load and prepare text}

{p2colset 5 24 26 2}{...}
{p2col:{helpb tx_webuse:tx webuse}}Load an example dataset{p_end}
{p2col:{helpb tx_import:tx import}}Read documents from files{p_end}
{p2col:{helpb tx_gleanly:tx gleanly}}Collect posts, comments, reviews, speeches, documents, news and research abstracts{p_end}
{p2col:{helpb tx_set:tx set}}Declare the text variable and the document identifier{p_end}
{p2col:{helpb tx_reshape:tx reshape}}One observation per sentence, paragraph or chunk{p_end}
{p2col:{helpb tx_token:tx token}}Split documents into tokens{p_end}
{p2col:{helpb tx_dtm:tx dtm}}Build a document-term matrix{p_end}
{p2col:{helpb tx_export:tx export}}Copy tokens or word counts into a frame or into the data{p_end}
{p2col:{helpb tx_language:tx language}}Which language each document is in{p_end}
{p2col:{helpb tx_spell:tx spell}}Words no English word list knows{p_end}
{p2col:{helpb tx_normalize:tx normalize}}Emoji, emoticons, slang and drawn-out words turned into ordinary text{p_end}
{p2col:{helpb tx_exercise:tx exercise}}Language exercises from a text: cloze, C-test, jumbled words{p_end}
{p2colreset}{...}


{marker describe}{...}
{title:Describe}

{p2colset 5 24 26 2}{...}
{p2col:{helpb tx_view:tx view}}Read texts in the browser, with what tx found marked, and code them{p_end}
{p2col:{helpb tx_freq:tx freq}}Most frequent terms{p_end}
{p2col:{helpb tx_kwic:tx kwic}}Keywords in context{p_end}
{p2col:{helpb tx_find:tx find}}Search each document for words, phrases or patterns{p_end}
{p2col:{helpb tx_keyness:tx keyness}}Terms that set one group of documents apart{p_end}
{p2col:{helpb tx_collocations:tx collocations}}Words that belong together{p_end}
{p2col:{helpb tx_stats:tx stats}}Length, diversity and readability of each document{p_end}
{p2col:{helpb tx_summarize:tx summarize}}The most central sentences of each document{p_end}
{p2col:{helpb tx_coherence:tx coherence}}How well each sentence follows from the one before{p_end}
{p2colreset}{...}


{marker measure}{...}
{title:Measure}

{p2colset 5 24 26 2}{...}
{p2col:{helpb tx_dict:tx dict}}Count the words of a dictionary in each document{p_end}
{p2col:{helpb tx_dictlearn:tx dictlearn}}Build a dictionary from an outcome or from seed words{p_end}
{p2col:{helpb tx_sentiment:tx sentiment}}Sentiment of each document{p_end}
{p2col:{helpb tx_sim:tx sim}}Similarity of documents{p_end}
{p2col:{helpb tx_strdist:tx strdist}}How different are two strings, character by character{p_end}
{p2col:{helpb tx_reuse:tx reuse}}Passages that documents share{p_end}
{p2col:{helpb tx_dup:tx dup}}Find duplicate and near-duplicate documents{p_end}
{p2col:{helpb tx_annotate:tx annotate}}Lemma and tag of every token, noun phrases and names{p_end}
{p2col:{helpb tx_geocode:tx geocode}}Coordinates for place names{p_end}
{p2col:{helpb tx_tagger:tx tagger}}Learn a tagger from hand-tagged text{p_end}
{p2col:{helpb tx_assoc:tx assoc}}Association rules between words{p_end}
{p2colreset}{...}


{marker topicmodels}{...}
{title:Topic models}

{p2colset 5 24 26 2}{...}
{p2col:{helpb tx_lda:tx lda}}Latent Dirichlet allocation{p_end}
{p2col:{helpb tx_stm:tx stm}}Structural topic model{p_end}
{p2col:{helpb tx_effect:tx effect}}How topic proportions differ with covariates{p_end}
{p2col:{helpb tx_searchk:tx searchk}}Compare numbers of topics{p_end}
{p2col:{helpb tx_newdocs:tx newdocs}}Topics of documents a model did not learn from{p_end}
{p2col:{helpb tx_permtest:tx permtest}}Permutation test of a covariate in a topic model{p_end}
{p2col:{helpb tx_rtm:tx rtm}}Topics of documents that link to one another{p_end}
{p2col:{helpb tx_nubbi:tx nubbi}}What entities are about, and what their relations are about (Nubbi){p_end}
{p2col:{helpb tx_hlda:tx hlda}}A hierarchy of topics{p_end}
{p2col:{helpb tx_lsa:tx lsa}}Latent semantic analysis{p_end}
{p2col:{helpb tx_ca:tx ca}}Correspondence analysis of a word matrix{p_end}
{p2col:{helpb tx_topics:tx topics}}Find topics from the meaning of documents{p_end}
{p2colreset}{...}


{marker predict}{...}
{title:Scale, classify and predict}

{p2colset 5 24 26 2}{...}
{p2col:{helpb tx_scale:tx scale}}Place documents on one dimension{p_end}
{p2col:{helpb tx_train:tx train}}Learn a category of documents from their words{p_end}
{p2col:{helpb tx_predict:tx predict}}Predict the class of documents{p_end}
{p2col:{helpb tx_setup:tx setup}}Download and install models{p_end}
{p2col:{helpb tx_embed:tx embed}}Turn documents into vectors{p_end}
{p2col:{helpb tx_classify:tx classify}}Classify documents with a fine-tuned model{p_end}
{p2col:{helpb tx_explain:tx explain}}Which words drove a language model's classification{p_end}
{p2col:{helpb tx_finetune:tx finetune}}Fine-tune a language model on your hand codes{p_end}
{p2colreset}{...}


{marker vectors}{...}
{title:Word vectors and networks}

{p2colset 5 24 26 2}{...}
{p2col:{helpb tx_vectors:tx vectors}}Word vectors from your own texts{p_end}
{p2col:{helpb tx_similar:tx similar}}Words with similar vectors{p_end}
{p2col:{helpb tx_compose:tx compose}}Word vectors put together: phrases, neighbourhoods, one-way similarity{p_end}
{p2col:{helpb tx_analogy:tx analogy}}Test word vectors on analogy questions{p_end}
{p2col:{helpb tx_embedreg:tx embedreg}}Does a word mean something different from one group to another?{p_end}
{p2col:{helpb tx_network:tx network}}Make a text network for nwcommands{p_end}
{p2col:{helpb tx_blockmodel:tx blockmodel}}Mixed-membership stochastic blockmodel: blocks of nodes from their links{p_end}
{p2col:{helpb tx_discourse:tx discourse}}Discourse networks from coded statements{p_end}
{p2colreset}{...}


{marker pictures}{...}
{title:Pictures}

{p2colset 5 24 26 2}{...}
{p2col:{helpb tx_plot:tx plot}}Pictures of texts{p_end}
{p2col:{helpb tx_map:tx map}}A two-dimensional map of documents or words{p_end}
{p2colreset}{...}


{marker coding}{...}
{title:Coding and validation}

{p2colset 5 24 26 2}{...}
{p2col:{helpb tx_gold:tx gold}}Hand coding: draw documents, code them in the browser, read the codes back{p_end}
{p2col:{helpb tx_llm:tx llm}}Code documents with a language model{p_end}
{p2col:{helpb tx_validate:tx validate}}Agreement of machine codes with hand codes{p_end}
{p2col:{helpb tx_ppi:tx ppi}}Regression with machine-coded outcomes, corrected by prediction-powered inference{p_end}
{p2col:{helpb tx_dsl:tx dsl}}Regression with machine-coded outcomes, corrected by design-based supervised learning{p_end}
{p2colreset}{...}


{marker objects}{...}
{title:Stored objects and utilities}

{p2colset 5 24 26 2}{...}
{p2col:{helpb tx_dir:tx dir}}List stored objects{p_end}
{p2col:{helpb tx_describe:tx describe}}Describe a stored object{p_end}
{p2col:{helpb tx_drop:tx drop}}Remove stored objects{p_end}
{p2col:{helpb tx_save:tx save}}Save stored objects to a file{p_end}
{p2col:{helpb tx_use:tx use}}Load objects saved by tx save{p_end}
{p2col:{helpb tx_version:tx version}}Report the version and check that the plugin loads{p_end}
{p2col:{helpb tx_install:tx install}}Install or update tx{p_end}
{p2col:{helpb tx_menu:tx menu}}Menu and dialog boxes{p_end}
{p2colreset}{...}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
