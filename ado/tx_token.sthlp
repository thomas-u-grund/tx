{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##load:[TX-2.1] Load and prepare text}

{title:Title}

{p 4 8 2}{cmd:tx token} {hline 2} Split documents into tokens

{title:Syntax}

{p 8 16 2}{cmd:tx token} [{it:textvar}] {ifin}{cmd:,} {opt name(tokens)} [{it:token_options} {opt replace}]

{title:Token options}

{p2colset 5 30 32 2}{...}
{p2col:{opt nolower}}keep capital letters; the default is to lowercase{p_end}
{p2col:{opt punct}}keep punctuation and symbols as tokens; dropped by default{p_end}
{p2col:{opt numbers(keep|drop)}}default {cmd:keep}{p_end}
{p2col:{opt urls(keep|drop)}}web and e-mail addresses; default {cmd:keep}{p_end}
{p2col:{opt sub:stitute(filename)}}replace words: on each line a word, a tab or comma, and the word to use instead (nothing: remove it){p_end}
{p2col:{opt hyphens(keep|split)}}hyphenated words; default {cmd:keep} whole{p_end}
{p2col:{opt stopwords(language|filename|none)}}words to remove: the list of a language, or a file of your own; default {cmd:none}{p_end}
{p2col:{opt lang:uage(language)}}the language {opt stem} works on; default {cmd:english}{p_end}
{p2col:{opt stem}}reduce words to stems (Snowball){p_end}
{p2col:{opt lemma}}replace words by their dictionary form: {it:mice} {it:mouse}, {it:went} {it:go}; other languages need their package (below){p_end}
{p2col:{opt ngrams(numlist)}}for example {cmd:ngrams(1 2)} for words and pairs of words; default {cmd:1}{p_end}
{p2col:{opt skip(numlist)}}words that may be left out between the words of an n-gram, for example {cmd:skip(0 1)}{p_end}
{p2col:{opt char:acters(#)}}runs of # letters and digits instead of words{p_end}
{p2col:{opt minl:ength(#)}}drop shorter words{p_end}
{p2col:{opt maxl:ength(#)}}drop longer words{p_end}
{p2col:{opt keep(patterns)}}keep only words matching a pattern; {cmd:*} is any run of characters, {cmd:?} one{p_end}
{p2col:{opt drop(patterns)}}drop words matching a pattern{p_end}
{p2col:{opt phr:ases(filename)}}a file with one phrase of several words per line, each to be kept as one token{p_end}
{p2colreset}{...}

{title:Names in the syntax}{* txnames}

{phang}{cmd:name(tokens)} is a name you choose. It is not a variable or a file: later commands use it to refer to the tokens. It is kept until Stata closes ({helpb tx_save:tx save} keeps it on disk, {helpb tx_dir:tx dir} lists the names in use). For example {cmd:tx token, name(w)} and then {cmd:tx dtm, name(m) tokens(w)}.{p_end}

{title:Description}

{pstd}
Requires {helpb tx set}. The result is a named object kept for the Stata session; the data are not changed.
Besides {cmd:english}, {opt stopwords()} and {opt language()} know {cmd:german}, {cmd:french}, {cmd:spanish}, {cmd:italian},
{cmd:portuguese}, {cmd:dutch}, {cmd:swedish}, {cmd:norwegian}, {cmd:danish}, {cmd:finnish} and {cmd:russian}, for example
{cmd:stopwords(german) language(german) stem}. Stemmers and lists are those of the Snowball project (version 3.2.1);
R packages that ship an older version give other stems, mainly for Dutch and German. With {opt language()}, {opt lemma} uses the lemmas of that language, installed with
{cmd:tx install, languages(}{it:language}{cmd:)}; they are learnt from a treebank, not from WordNet, which is what the
next paragraph describes for English.

{pstd}
The steps are applied in this order: split, lowercase, filter, substitute, join phrases, remove words, stem or lemmatise, form n-grams.
Words are removed by stop word list, length and pattern, all before stemming or lemmatising. {opt lemma} does not use the part of speech: of the base forms WordNet knows, it takes the one most often met in running text, so a word such as {it:left} or {it:saw} can get the wrong one. It works on words in lower case only. N-grams do not cross a removed word. Curly apostrophes are treated as straight ones.

{pstd}
{bf:Stop words and negation.} The English list holds {it:no}, {it:not}, {it:nor} and contractions such as {it:don't},
the German list {it:nicht} and {it:kein}: removing stop words turns "not good" into "good". {it:never} and {it:without}
are not in the English list. Where negation matters, keep these words ({helpb tx_token##options:keep options}, or a
list of your own). {helpb tx_topics:tx topics} removes stop words by default.

{pstd}
{bf:Language.} {opt language()} is english unless you say otherwise, also with {cmd:stopwords(german)}: give
{cmd:language(german)} too, or {opt stem} applies the English stemmer. {opt stopwords()} takes a language name in any
case.

{title:Stored results}

{p 4 4 2}{cmd:r(N_docs)}, {cmd:r(N_tokens)}, {cmd:r(N_types)}, {cmd:r(options)}, {cmd:r(textvar)}


{title:Examples}

{pstd}Click the commands in turn to run them.{p_end}

{p 8 12 2}{stata "tx webuse inaugural, clear":. tx webuse inaugural, clear}{p_end}
{p 8 12 2}{stata "tx token, name(words) stopwords(english) stem replace":. tx token, name(words) stopwords(english) stem replace}{p_end}


{title:Also see}

{pstd}
{helpb tx_webuse:tx webuse}, {helpb tx_import:tx import}, {helpb tx_gleanly:tx gleanly}, {helpb tx_set:tx set}, {helpb tx_reshape:tx reshape}, {helpb tx_dtm:tx dtm}, {helpb tx_export:tx export}, {helpb tx_language:tx language}, {helpb tx_spell:tx spell}, {helpb tx_normalize:tx normalize}, {helpb tx_exercise:tx exercise}; {helpb txtopical:all commands by topic}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
