{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##load:[TX-4.1] Load and prepare text}

{pstd}{* txweb}On the web: {browse "https://txcommands.org/reference/token.html":this command}. Worked examples with results: {browse "https://txcommands.org/tutorial-words.html":Tutorial 3, From text to words}.{p_end}

{title:Title}

{p 4 8 2}{cmd:tx token} {hline 2} Split documents into tokens

{title:Syntax}

{p 8 16 2}{cmd:tx token} [{it:textvar}] {ifin}{cmd:,} {opt name(tokens)} [{it:token_options} {opt replace}]

{title:Names in the syntax}{* txnames}

{phang}{cmd:name(tokens)} is a name you choose. It is not a variable or a file: later commands use it to refer to the tokens. It is kept until Stata closes ({helpb tx_save:tx save} keeps it on disk, {helpb tx_dir:tx dir} lists the names in use). For example {cmd:tx token, name(w)} and then {cmd:tx dtm, name(m) tokens(w)}.{p_end}

{title:Description}

{pstd}
Computers do not see words in a text, only characters. {cmd:tx token} splits every document into {it:tokens}: words,
numbers and web addresses, and punctuation if you ask for it. On the way you can clean them, for example by removing very
common words or by putting different forms of a word together. The result is a named object kept for the Stata session; your
data are not changed. It requires {helpb tx set}.

{title:When to use it}

{pstd}
Use it when a later command needs the words in their order, such as {helpb tx_kwic:tx kwic},
{helpb tx_collocations:tx collocations} or {helpb tx_spell:tx spell}, or when you want several word matrices from the same
preparation ({cmd:tx dtm, tokens()}). If you only need counts, {helpb tx_dtm:tx dtm} splits the texts itself and takes the
same token options. To see the tokens as data, use {helpb tx_export:tx export}.

{marker options}{...}
{title:Options}

{phang}{opt name(tokens)} is required: the name of the result.{p_end}

{phang}{opt replace} replaces tokens of the same name.{p_end}

{pstd}The token options, which {helpb tx_dtm:tx dtm} also takes:

{phang}{opt nolower} keeps capital letters. The default is to lowercase, so that {it:The} and {it:the} are one word.{p_end}

{phang}{opt punct} keeps punctuation and symbols as tokens; they are dropped by default.{p_end}

{phang}{opt numbers(keep|drop)} says what to do with numbers; default {cmd:keep}.{p_end}

{phang}{opt urls(keep|drop)} says what to do with web and e-mail addresses; default {cmd:keep}.{p_end}

{phang}{opt hyphens(keep|split)} says what to do with hyphenated words; default {cmd:keep} whole.{p_end}

{phang}{opt sub:stitute(filename)} replaces words: on each line a word, a tab or comma, and the word to use instead (nothing:
remove it). Use it to put together spellings or names.{p_end}

{phang}{opt phr:ases(filename)} names a file with one phrase of several words per line, each to be kept as one token, such as
{it:united states}; the token is written {it:united_states}.{p_end}

{phang}{opt stopwords(language|filename|none)} removes words: the list of a language, or a file of your own. Default
{cmd:none}. Stop words are very common words such as {it:the} and {it:of}; remove them when you care about content.{p_end}

{phang}{opt lang:uage(language)} is the language {opt stem} and {opt lemma} work on; default {cmd:english}.{p_end}

{phang}{opt stem} reduces words to stems (Snowball): endings are cut, so that {it:nation} and {it:nations} become one. A stem
need not be a real word.{p_end}

{phang}{opt lemma} replaces words by their dictionary form: {it:mice} becomes {it:mouse}, {it:went} becomes {it:go}. The results
are easier to read than stems, but see below. Give {opt stem} or {opt lemma}, not both.{p_end}

{phang}{opt minl:ength(#)} drops words shorter than # characters; {opt maxl:ength(#)} drops longer ones.{p_end}

{phang}{opt keep(patterns)} keeps only words matching a pattern; {cmd:*} is any run of characters, {cmd:?} one.
{opt drop(patterns)} removes words matching a pattern.{p_end}

{phang}{opt ngrams(numlist)} makes runs of neighbouring words, for example {cmd:ngrams(1 2)} for words and pairs of words;
default {cmd:1}, up to 10. A pair is written {it:health_care}.{p_end}

{phang}{opt skip(numlist)} lets words be left out between the words of an n-gram, for example {cmd:skip(0 1)}: pairs of
neighbours and pairs with one word between them. It needs {opt ngrams()} of 2 or more.{p_end}

{phang}{opt char:acters(#)} makes runs of # letters and digits instead of words (1 to 50). This can help with misspelt or
compound-rich texts. Of the other options only {opt nolower}, {opt numbers()}, {opt urls()} and {opt hyphens()} are accepted
with it, and of these only {opt nolower} changes the result at present: numbers and addresses stay in.{p_end}

{title:Languages}

{pstd}
Besides {cmd:english}, {opt stopwords()} and {opt language()} know {cmd:german}, {cmd:french}, {cmd:spanish}, {cmd:italian},
{cmd:portuguese}, {cmd:dutch}, {cmd:swedish}, {cmd:norwegian}, {cmd:danish}, {cmd:finnish} and {cmd:russian}, for example
{cmd:stopwords(german) language(german) stem}. {opt language()} is english unless you say otherwise, also with
{cmd:stopwords(german)}: give {cmd:language(german)} too, or {opt stem} applies the English stemmer. {opt stopwords()} takes
a language name in any case. With {opt language()}, {opt lemma} uses the lemmas of that language, installed with
{cmd:tx install, languages(}{it:language}{cmd:)}.

{title:How to read the output}

{pstd}
One line reports the number of documents, of tokens (all words counted each time they occur) and of types (the different
words), and the variable the text came from. The tokens themselves are not shown; see them with
{cmd:tx export, tokens(}{it:name}{cmd:) frame(}{it:name}{cmd:)}.

{title:A worked example}

{pstd}
The commands under {it:Examples} below remove English stop words from the inaugural addresses and stem the rest: 60
documents, 67,181 tokens and 5,539 types. Without any option the same speeches give 140,567 tokens and 9,563 types. So
more than half of all tokens were stop words. With stop words removed but no stemming there are 9,420 types; stemming brings
them down to 5,539, because forms such as plurals now count as one word.

{title:What commonly goes wrong}

{phang}{bf:Negation is lost.} The English stop word list holds {it:no}, {it:not}, {it:nor} and contractions such as
{it:don't}, the German list {it:nicht} and {it:kein}: removing stop words turns "not good" into "good". {it:never} and
{it:without} are not in the English list. Where negation matters, keep these words (use a list of your own with
{opt stopwords()}, or do not remove stop words).{p_end}

{phang}{bf:The wrong stemmer.} For texts in another language give {opt language()}. Note that {helpb tx_topics:tx topics}
removes stop words by default.{p_end}

{phang}{bf:The wrong lemma.} {opt lemma} does not use the part of speech, so a word such as {it:left} or {it:saw} can get the
wrong one. It works on words in lower case only.{p_end}

{phang}{bf:Dictionaries after stemming.} A word list written with full words will not match stems. Apply word lists to
unstemmed tokens.{p_end}

{phang}{bf:Choices are not reported.} Every option changes the results. Write down what you chose; {helpb tx_describe:tx describe}
shows it later.{p_end}

{title:Technical details}

{pstd}
A word is a run of letters, digits and underscores. An apostrophe inside it stays, as do full stops or colons between
letters, full stops or commas between digits and, unless {cmd:hyphens(split)} is given, hyphens. A hashtag or an
{it:@name} is one token. A token of digits only is a number. Curly apostrophes are treated as straight ones.

{pstd}
The steps are applied in this order: split, lowercase, substitute, join phrases, remove words (stop word list, length and
pattern), stem or lemmatise, form n-grams. Numbers, addresses and punctuation that are not wanted are left out right after
splitting. Words are removed before stemming or lemmatising, so lists and patterns meet the full words. N-grams do not cross
a removed word.

{pstd}
Stemmers and stop word lists are those of the Snowball project (version 3.2.1); R packages that ship an older version give
other stems, mainly for Dutch and German. For English, {opt lemma} takes, of the base forms WordNet knows, the one most often
met in running text. Lemmas for other languages are learnt from a treebank (a collection of texts annotated by hand), not
from WordNet.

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
