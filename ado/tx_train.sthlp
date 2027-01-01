{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##predict:[TX-2.5] Scale, classify and predict}

{title:Title}

{p 4 8 2}{cmd:tx train} {hline 2} Learn a category of documents from their words

{title:Syntax}

{p 8 16 2}{cmd:tx train} {it:classvar} {ifin}{cmd:,} {opt dtm(matrix)} {opt name(model)} [{it:options}]

{p 8 16 2}{cmd:tx train} {ifin}{cmd:,} {opt seeds(filename|geography)} {opt dtm(matrix)} {opt name(model)} [{opt smooth(#)} {opt frame(name)} {opt replace}]

{p2colset 5 28 30 2}{...}
{p2col:{opt meth:od(method)}}{cmd:nb} (naive Bayes, the default), {cmd:logit}, {cmd:svm}, {cmd:forest}, {cmd:knn} or {cmd:boost}{p_end}
{p2col:{opt weight:ing(scheme)}}{cmd:count} (default), {cmd:prop}, {cmd:binary}, {cmd:log}, {cmd:tfidf} or {cmd:bns}{p_end}
{p2col:{opt unit}}scale every document to length 1{p_end}
{p2col:{opt cv(#)}}cross-validate with # folds{p_end}
{p2col:{opt cvp:redict(newvar)}}the class of each document predicted without it{p_end}
{p2col:{opt seed(#)}}for folds and forests; default 1{p_end}
{p2col:{opt frame(name)}}the weight of every word{p_end}
{p2col:{opt replace}}replace model, variable or frame{p_end}
{syntab:naive Bayes}
{p2col:{opt smooth(numlist)}}added to every count; default 1{p_end}
{p2col:{opt prior(prior)}}{cmd:uniform} (default), {cmd:docfreq} or {cmd:termfreq}{p_end}
{p2col:{opt bern:oulli}}presence of words rather than counts{p_end}
{syntab:logit, svm and boost}
{p2col:{opt lam:bda(numlist)}}logit: penalty; default 1; larger shrinks more. boost: one value, on the leaf values{p_end}
{p2col:{opt al:pha(#)}}logit: elastic net, the share of the penalty on absolute values; default 0, up to 1 (lasso){p_end}
{p2col:{opt cost(numlist)}}svm: cost of errors; default 1; smaller shrinks more{p_end}
{syntab:knn}
{p2col:{opt k(numlist)}}neighbours; default 5{p_end}
{p2col:{opt dis:tance(name)}}{cmd:cosine} (default) or {cmd:euclidean}{p_end}
{p2col:{opt distw:eight}}nearer neighbours count more{p_end}
{syntab:boost}
{p2col:{opt round:s(numlist)}}trees added one after another; default 100{p_end}
{p2col:{opt eta(#)}}size of each step; default 0.3{p_end}
{p2col:{opt maxd:epth(#)}}depth of a tree; default 6{p_end}
{p2col:{opt minw:eight(#)}}least weight in a leaf; default 1{p_end}
{syntab:forest}
{p2col:{opt trees(#)}}default 500{p_end}
{p2col:{opt mtry(numlist)}}words tried at each split; default (0) the square root of their number{p_end}
{p2col:{opt leaf(#)}}fewest documents in a leaf; default 1{p_end}
{p2col:{opt maxd:epth(#)}}default 0, no limit{p_end}
{p2col:{opt noboot:strap}}every tree learns from all documents{p_end}
{p2colreset}{...}

{title:Names in the syntax}{* txnames}

{phang}{cmd:name(model)} is a name you choose. It is not a variable or a file: later commands use it to refer to the fitted model, as model(name). It is kept until Stata closes ({helpb tx_save:tx save} keeps it on disk, {helpb tx_dir:tx dir} lists the names in use).{p_end}

{phang}{cmd:dtm(matrix)} is the name you gave a word matrix with {cmd:tx dtm, name()}.{p_end}

{phang}{cmd:frame(name)} is a name you choose for a new Stata frame, a second dataset in memory, that receives the results; look at it with {cmd:frame} {it:name}{cmd:: list}. Your data stay as they are. {opt replace} overwrites a frame of that name.{p_end}

{title:Description}

{pstd}
Learns {it:classvar}, numeric or string with 2 to 200 values, from the documents of {it:object} (made by {helpb tx dtm})
for which it is not missing. {helpb tx predict} applies the model.

{pstd}
When {opt smooth()}, {opt lambda()}, {opt cost()}, {opt mtry()}, {opt k()} or {opt rounds()} list several values, {opt cv()} is required and the
value with the highest share right is used. That share is then somewhat optimistic; keep some hand-coded documents
aside to check the final model with {helpb tx validate}.

{pstd}
{cmd:tfidf} is the count of a word in a document times log10({it:D}/{it:df}), {it:D} the number of documents learnt
from and {it:df} the number of them with the word (within each fold when cross-validating). {helpb tx_export:tx export}
and {helpb tx_lsa:tx lsa} use other forms.

{pstd}
{cmd:bns} weights the presence of a word by its bi-normal separation (Forman 2003), computed from the documents
learnt from (within each fold when cross-validating).

{pstd}
Machine codes of a classifier that are to be used as a variable in a regression with {helpb tx_ppi:tx ppi} or
{helpb tx_dsl:tx dsl} must not come from a model that has seen the answers of the hand-coded documents. Give {opt cv(10)}
and {opt cvpredict(cvp)}, predict all documents with {helpb tx predict}, and then replace the predictions of the coded
documents by {it:cvp}: {cmd:replace auto = cvp if !missing(hand)}.

{title:Without hand-coding: seed words}

{pstd}
With {opt seeds(filename)} no coded variable is needed. The file names a few words for every class, as for {helpb tx dict}
({cmd:category,term}). Documents holding a class's word count as examples of it, and the model learns which other words go
with them; {helpb tx predict} then classifies every document, also those without a seed word. This is Watanabe's {it:newsmap}
(2018), and gives its weights and classes. {cmd:seeds(geography)} uses newsmap's English seed words for countries, the
classes being two-letter country codes; remove stop words first ({it:us} would else count for the United States), and make
the matrix with {cmd:ngrams(1 2)} for names of two words. {opt probability()} of {helpb tx predict} gives the scores.

{title:Methods}

{pstd}
{cmd:nb} matches {cmd:textmodel_nb()} of the R package quanteda.textmodels. {cmd:logit} minimises the summed log loss
plus lambda/2 times the squared coefficients, intercepts unpenalised (R's glmnet with alpha 0, standardize FALSE and
lambda divided by the number of documents). {cmd:svm} is LIBLINEAR's L2-regularised L2-loss classifier with bias 1,
one class against the rest. {cmd:forest} is Breiman's random forest with gini splits; results depend on {opt seed()},
not on the number of processors, and differ from R's randomForest by chance. With {opt alpha()} above 0, {cmd:logit} adds
lambda times (alpha |w| + (1-alpha)/2 w^2), as glmnet with that alpha and standardize FALSE; many words get weight 0.
{cmd:knn} lets the {opt k()} most similar documents vote; documents equally far at the last place all vote, and a tied vote
goes to the class of the nearest one. {cmd:boost} is gradient boosting as in XGBoost with exact splits, a word not in a
document counting as 0; equal splits are settled by the order of the words in the matrix.

{title:Stored results}

{p 4 4 2}{cmd:r(N)}, {cmd:r(N_classes)}, {cmd:r(N_terms)}, {cmd:r(fit)}, {cmd:r(chosen)}, {cmd:r(oob)} (forest); with
{opt cv()}: {cmd:r(accuracy)}, {cmd:r(f1)}, {cmd:r(confusion)}; with {opt seeds()} {cmd:r(N)}, {cmd:r(N_seeded)}, {cmd:r(N_classes)}, {cmd:r(N_terms)}


{title:Examples}

{pstd}Click the commands in turn to run them.{p_end}

{p 8 12 2}{stata "tx webuse messages, clear":. tx webuse messages, clear}{p_end}
{p 8 12 2}{stata "tx dtm, name(m) stopwords(english) stem replace":. tx dtm, name(m) stopwords(english) stem replace}{p_end}
{p 8 12 2}{stata "generate hand = truth if _n <= 500":. generate hand = truth if _n <= 500}{p_end}
{p 8 12 2}{stata "tx train hand, dtm(m) name(c) method(logit) cv(5) replace":. tx train hand, dtm(m) name(c) method(logit) cv(5) replace}{p_end}


{title:Also see}

{pstd}
{helpb tx_scale:tx scale}, {helpb tx_predict:tx predict}, {helpb tx_setup:tx setup}, {helpb tx_embed:tx embed}, {helpb tx_classify:tx classify}, {helpb tx_explain:tx explain}, {helpb tx_finetune:tx finetune}; {helpb txtopical:all commands by topic}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
