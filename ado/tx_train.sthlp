{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##predict:[TX-4.5] Scale, classify and predict}

{pstd}{* txweb}On the web: {browse "https://txcommands.org/reference/train.html":this command}. Worked examples with results: {browse "https://txcommands.org/tutorial-classify.html":Tutorial 15, Code by hand, train a classifier}.{p_end}

{title:Title}

{p 4 8 2}{cmd:tx train} {hline 2} Learn a category of documents from their words

{title:Syntax}

{p 8 16 2}{cmd:tx train} {it:classvar} {ifin}{cmd:,} {opt dtm(matrix)} {opt name(model)} [{it:options}]

{p 8 16 2}{cmd:tx train} {ifin}{cmd:,} {opt seedwords(filename|geography)} {opt dtm(matrix)} {opt name(model)} [{opt smooth(#)} {opt frame(name)} {opt replace}]

{title:Names in the syntax}{* txnames}

{phang}{cmd:name(model)} is a name you choose. It is not a variable or a file: later commands use it to refer to the fitted model, as model(name). It is kept until Stata closes ({helpb tx_save:tx save} keeps it on disk, {helpb tx_dir:tx dir} lists the names in use).{p_end}

{phang}{cmd:dtm(matrix)} is the name you gave a word matrix with {cmd:tx dtm, name()}.{p_end}

{phang}{cmd:frame(name)} is a name you choose for a new Stata frame, a second dataset in memory, that receives the results; look at it with {cmd:frame} {it:name}{cmd:: list}. Your data stay as they are. {opt replace} overwrites a frame of that name.{p_end}

{title:Description}

{pstd}
{cmd:tx train} answers the question: can a computer learn from the documents you have coded, and code the rest? You give
it a variable with a category for some documents, such as complaint or not, and a word matrix of
{helpb tx_dtm:tx dtm}. It learns which words go with which category. The result is a {it:model}, stored under the name
you give, which {helpb tx_predict:tx predict} applies to all documents.

{pstd}
The variable {it:classvar} can be numeric or a string, with 2 to 200 values. Documents where it is missing are not
learnt from. Value labels travel with the model.

{pstd}
With {opt seedwords()} you need no coded variable: a few words for each category take its place; see below.

{title:When to use it}

{pstd}
Use it when you have, or can make, a few hundred coded documents and many more without codes, and the categories show in
the words used. Draw the documents to code at random with {helpb tx_gold:tx gold sample}. If you can write the category
down as a short word list, {helpb tx_dict:tx dict} is simpler and easier to explain. If the meaning depends on how words
are combined, an AI model may do better ({helpb tx_finetune:tx finetune}, {helpb tx_llm:tx llm}). For a position on a
line rather than a category, see {helpb tx_scale:tx scale}.

{title:Options}

{pstd}
{bf:All methods}

{phang}{opt dtm(matrix)} the word matrix to learn from. Required.{p_end}

{phang}{opt name(model)} the name under which the model is kept. Required.{p_end}

{phang}{opt meth:od(method)} {cmd:nb} (naive Bayes, the default), {cmd:logit} (logistic regression), {cmd:svm} (support
vector machine), {cmd:forest} (random forest), {cmd:knn} (nearest neighbours) or {cmd:boost} (boosted trees). Naive
Bayes and logistic regression are good places to start. Compare methods with {opt cv()}.{p_end}

{phang}{opt weight:ing(scheme)} what each word counts in a document: {cmd:count} (default), {cmd:prop} (share of the
document's words), {cmd:binary} (present or not), {cmd:log} (1 plus log10 of the count), {cmd:tfidf} or {cmd:bns}; see
{it:Technical details}.{p_end}

{phang}{opt unit} scale every document to length 1, so that long and short documents weigh alike.{p_end}

{phang}{opt cv(#)} cross-validate with # folds: the coded documents are split into # parts, and each part is predicted by
a model that learnt from the others. The folds are drawn within categories. Use it almost always; 5 or 10 are
usual.{p_end}

{phang}{opt cvp:redict(newvar)} save the category of each coded document as predicted without it. Needs {opt cv()}.{p_end}

{phang}{opt seed(#)} for the folds and for forests; default 1.{p_end}

{phang}{opt frame(name)} save the weight of every word in a new frame.{p_end}

{phang}{opt replace} overwrite the model, the variable or the frame.{p_end}

{pstd}
{bf:Naive Bayes}

{phang}{opt smooth(numlist)} added to every count, so that a word never seen in a category does not rule it out; default
1.{p_end}

{phang}{opt prior(prior)} how likely each category is before reading: {cmd:uniform} (default, all alike),
{cmd:docfreq} (their share of the documents) or {cmd:termfreq} (their share of the words). Use {cmd:docfreq} if the
categories are very unequal and your coded documents are a random sample.{p_end}

{phang}{opt bern:oulli} use whether a word is present rather than how often.{p_end}

{pstd}
{bf:Logistic regression, support vector machine and boosting}

{phang}{opt lam:bda(numlist)} {cmd:logit}: the penalty on large coefficients, default 1; larger shrinks more.
{cmd:boost}: one value only, a penalty on the values of the leaves, default 1.{p_end}

{phang}{opt al:pha(#)} {cmd:logit}: elastic net, the share of the penalty put on absolute values, from 0 (default) to 1
(lasso). Above 0, many words get weight 0.{p_end}

{phang}{opt cost(numlist)} {cmd:svm}: the cost of errors, default 1; smaller shrinks more.{p_end}

{pstd}
{bf:Nearest neighbours}

{phang}{opt k(numlist)} the number of most similar documents that vote; default 5.{p_end}

{phang}{opt dis:tance(name)} {cmd:cosine} (default) or {cmd:euclidean}.{p_end}

{phang}{opt distw:eight} nearer neighbours count more.{p_end}

{pstd}
{bf:Boosted trees}

{phang}{opt round:s(numlist)} trees added one after another; default 100.{p_end}

{phang}{opt eta(#)} the size of each step; default 0.3.{p_end}

{phang}{opt maxd:epth(#)} the depth of a tree; default 6.{p_end}

{phang}{opt minw:eight(#)} the least weight in a leaf; default 1.{p_end}

{pstd}
{bf:Random forest}

{phang}{opt trees(#)} the number of trees; default 500.{p_end}

{phang}{opt mtry(numlist)} words tried at each split; the default, 0, is the square root of their number.{p_end}

{phang}{opt leaf(#)} the fewest documents in a leaf; default 1.{p_end}

{phang}{opt maxd:epth(#)} the depth of a tree; default 0, no limit.{p_end}

{phang}{opt noboot:strap} every tree learns from all documents rather than from a random draw.{p_end}

{pstd}
{bf:Several values and seed words}

{phang}When {opt smooth()}, {opt lambda()} (for {cmd:logit}), {opt cost()}, {opt mtry()}, {opt k()} or {opt rounds()}
list several values, {opt cv()} is required and the value with the highest share right is used; of equal values the
first. That share is then somewhat optimistic. Keep some hand-coded documents aside and check the final model on them
with {helpb tx_validate:tx validate}.{p_end}

{phang}{opt seedwords(filename|geography)} categories from seed words instead of a coded variable. It goes only with
{opt dtm()}, {opt name()}, {opt smooth()} (one value), {opt frame()} and {opt replace}.{p_end}

{title:Without hand-coding: seed words}

{pstd}
With {opt seedwords(filename)} the file names a few words for every category, in the form of {helpb tx_dict:tx dict}
({cmd:category,term}). Documents holding a category's word count as examples of it, and the model learns which other words
go with them. {helpb tx_predict:tx predict} then classifies every document with words, also those without a seed word.
This is Watanabe's {it:newsmap} (2018), and gives its weights and categories. {cmd:seedwords(geography)} uses newsmap's
English seed words for countries, the categories being two-letter country codes. Remove stop words first ({it:us} would
else count for the United States), and make the matrix with {cmd:ngrams(1 2)} for names of two words.

{title:How to read the output}

{pstd}
The first line gives the method and the numbers of documents learnt from, categories and words. The {it:share right on the documents learnt from} is flattering, because the model has seen the answers. Read the cross-validated figures
instead: {it:share right}, and {it:macro F1}, the average over the categories of a score that is high only when a
category is both found and not wrongly given. Macro F1 tells you more when one category is rare. A table follows with
the true categories in the rows and the predicted ones in the columns, listed as {it:c1}, {it:c2} and so on, with the
key above it. With several values of an option, the share right of each and the one chosen are shown. A random forest
also reports the share right {it:out of bag}, on documents a tree did not see.

{pstd}
The frame of {opt frame()} has {it:term}, {it:class} and {it:weight}. For {cmd:nb} the weight is the logarithm of the
word's probability in the category, so compare categories for the same word. For {cmd:logit} and {cmd:svm} it is the
coefficient; with two categories only those of the second are listed, and a positive weight speaks for it. For
{cmd:forest} and {cmd:boost} it is how much the word helped to separate the categories, and {it:class} is empty.
{cmd:knn} has no word weights.

{title:A worked example}

{pstd}
The commands under {it:Examples} use 2,000 invented customer messages. The variable {it:truth} says whether a message is
a complaint; here it stands in for your own coding. Copying it to {it:hand} for the first 500 messages is like having
coded 500. The logistic regression learns from 500 documents and 82 word stems. In 5-fold cross-validation it is right
on every one of them: 297 that are not complaints and 203 that are.

{pstd}
A perfect result comes from the data, which are invented and simple. Real texts will not do this well. If you see a
share right of 1.000 on your own data, check that no word or number in the text gives the code away.

{title:What commonly goes wrong}

{phang}{bf:Judging by the fit.} The share right on the documents learnt from says little. Use {opt cv()}.{p_end}
{phang}{bf:Rare categories.} If 95 in 100 documents are {it:no}, saying {it:no} always is right 95 times in 100. Read
macro F1 and the table.{p_end}
{phang}{bf:Coded documents that are not a random sample.} A model learnt from documents picked by hand may do much
worse on the rest.{p_end}
{phang}{bf:A different matrix for prediction.} The matrix used by {cmd:tx predict} must be made with the same options as
the one learnt from.{p_end}
{phang}{bf:Predicted codes in a regression.} Errors of the machine bias coefficients. Use {helpb tx_ppi:tx ppi} or
{helpb tx_dsl:tx dsl}, and see the next section.{p_end}

{title:Codes for use in regressions}

{pstd}
Codes that go into {helpb tx_ppi:tx ppi} or {helpb tx_dsl:tx dsl} must not come from a model that has seen the answers
of the hand-coded documents. Give {opt cv(10)} and {opt cvpredict(cvp)}, predict all documents with
{helpb tx_predict:tx predict}, and then replace the predictions of the coded documents by {it:cvp}:
{cmd:replace auto = cvp if !missing(hand)}.

{title:Technical details}

{pstd}
{cmd:tfidf} is the count of a word in a document times log10({it:D}/{it:df}), {it:D} the number of documents learnt
from and {it:df} the number of them with the word (within each fold when cross-validating). {helpb tx_export:tx export}
and {helpb tx_lsa:tx lsa} use other forms. {cmd:bns} counts the presence of a word times its bi-normal separation
(Forman 2003), computed from the documents learnt from (within each fold when cross-validating).

{pstd}
{cmd:nb} matches {cmd:textmodel_nb()} of the R package quanteda.textmodels. {cmd:logit} minimises the summed log loss
plus lambda/2 times the squared coefficients, intercepts unpenalised (R's glmnet with alpha 0, standardize FALSE and
lambda divided by the number of documents). With {opt alpha()} above 0 it adds lambda times
(alpha |w| + (1-alpha)/2 w^2), as glmnet with that alpha and standardize FALSE. {cmd:svm} is LIBLINEAR's L2-regularised
L2-loss classifier with bias 1, one category against the rest. {cmd:forest} is Breiman's random forest with gini splits;
results depend on {opt seed()}, not on the number of processors, and differ from R's randomForest by chance. {cmd:knn}
lets the most similar documents vote; documents equally far at the last place all vote, and a tied vote goes to the
category of the nearest one. {cmd:boost} is gradient boosting as in XGBoost with exact splits, a word not in a document
counting as 0; equal splits are settled by the order of the words in the matrix.

{title:Stored results}

{p 4 4 2}{cmd:r(N)}, {cmd:r(N_classes)}, {cmd:r(N_terms)}, {cmd:r(fit)} (share right on the documents learnt from),
{cmd:r(chosen)} (the value used), {cmd:r(oob)} (forest); with {opt cv()}: {cmd:r(accuracy)}, {cmd:r(f1)},
{cmd:r(confusion)}. With {opt seedwords()}: {cmd:r(N)}, {cmd:r(N_seeded)}, {cmd:r(N_classes)}, {cmd:r(N_terms)}.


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
