{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##measure:[TX-4.3] Measure}

{pstd}{* txweb}On the web: {browse "https://txcommands.org/reference/dict.html":this command}. Worked examples with results: {browse "https://txcommands.org/tutorial-dictionaries.html":Tutorial 10, Dictionaries and sentiment}.{p_end}

{title:Title}

{p 4 8 2}{cmd:tx dict} {hline 2} Count the words of a dictionary in each document

{title:Syntax}

{p 8 16 2}{cmd:tx dict} [{it:textvar}] {cmd:using} {it:filename} {ifin}{cmd:,} {opt gen:erate(prefix)} [{opt tok:ens(tokens)} {opt prop:ortion} {opt lev:els(#)} {opt replace} {it:token_options}]

{title:Names in the syntax}{* txnames}

{phang}{cmd:tokens(tokens)} is the name you gave the tokens with {cmd:tx token, name()}.{p_end}

{title:Description}

{pstd}
{cmd:tx dict} answers the question: how much does each document talk about the things on my lists? A dictionary is a
list of words and phrases, each assigned to a category, for example words of care and words of fairness. The command
counts, in every document, how often the entries of each category occur, and adds one variable per category to your
data. This is the simplest and most transparent way to measure a concept in text: every number can be traced back to
the words that made it.

{title:When to use it}

{pstd}
Use it when you know in advance what you are looking for and can write it down as words, or when a published dictionary
exists for your concept and your kind of text. If you do not yet know which words matter, look first with
{helpb tx_keyness:tx keyness} or {helpb tx_dictlearn:tx dictlearn}, which builds a list from data. For sentiment in
English, {helpb tx_sentiment:tx sentiment} also looks at negation and emphasis, which a plain count does not. If the
concept is not tied to particular words, hand code a sample and train a classifier ({helpb tx_classify:tx classify}).

{title:The dictionary file}

{pstd}
The dictionary is a text file in UTF-8 with one entry on each line: category, term and optionally a weight, separated
by tabs or commas. A first line {cmd:category,term} is taken as a heading. For example:

{p 8 8 2}{cmd:care,protect*}{p_end}
{p 8 8 2}{cmd:economy/tax,income tax}{p_end}
{p 8 8 2}{cmd:mood,wonderful,2}{p_end}

{pstd}
A {cmd:.dic} file in the format of LIWC (categories between two {cmd:%} lines, then each term with its category
numbers) is read too; its entries have weight 1, and conditional entries are not read. A term may be several words,
and {cmd:*} and {cmd:?} stand for any run of characters and for one character. A category name cannot contain spaces,
and the prefix followed by the category must be a legal Stata variable name.

{pstd}
{bf:Nested categories.} A category written {it:parent}{cmd:/}{it:child} is part of its parent: {cmd:economy/tax} and
{cmd:economy/trade} make the variables {it:prefix}{cmd:economy}, {it:prefix}{cmd:economy_tax} and
{it:prefix}{cmd:economy_trade}. A word counts once in the parent however many of its children match it.

{title:Options}

{phang}{opt generate(prefix)} is required. The new variables are the prefix followed by the category name.{p_end}

{phang}{opt tokens(tokens)} counts in the tokens you made with {helpb tx_token:tx token}. Use it when you want the
dictionary to see the text cut up exactly as in your other steps. Without it the command cuts up the text itself,
following {it:token_options}. The tokens must be made without {opt ngrams()}.{p_end}

{phang}{opt proportion} divides each count by the number of words of the document, so that long and short documents can
be compared. Words removed as stop words are not counted in that number. A document without words gets a missing
value. The default is plain counts.{p_end}

{phang}{opt levels(#)} applies to nested categories: it reports only the first # steps of the tree, so {cmd:levels(1)}
gives the top categories only. The default is all of them.{p_end}

{phang}{opt replace} replaces variables that already exist.{p_end}

{phang}{it:token_options} are those of {helpb tx_token:tx token}, such as {opt stopwords()}, {opt stem}, {opt lemma}
or {opt nolower}. They cannot be used together with {opt tokens()}, which has already fixed how the text was split.{p_end}

{title:How to read the output}

{pstd}
On screen you see how many documents were scored, from which text variable, and the mean of each new variable. In the
data, each variable holds for every document the number of matches of that category, or with {opt proportion} the
share of its words. If the dictionary has weights, a match adds its weight instead of 1, so the number is a weighted
sum and may be negative.

{pstd}
A word counts once in a category even if several entries match it. Of entries that begin at the same word the longer
one wins, and words already used by a match are not matched again in that category. The same words can count in
several categories. Matching ignores case unless the tokens keep it. If the tokens are stemmed or lemmatised, plain
words in the dictionary are treated the same way; entries with {cmd:*} or {cmd:?} are matched as written.

{title:A worked example}

{pstd}
The commands under {it:Examples} below load the inaugural addresses and count the words of a dictionary of your own,
here a file of moral words called {cmd:moral.csv}, which tx does not come with. With {cmd:generate(mf_)} the new
variables begin with {cmd:mf_}, one for each category in the file, and {opt proportion} makes each the share of the
speech taken up by words of that category. Summarise them, sort by one of them, and read the top documents
({helpb tx_kwic:tx kwic}) to see whether the matches mean what you think they mean.

{title:What commonly goes wrong}

{phang}{bf:Words with two meanings.} A word on your list may mean something else in your texts. Read a sample of the
matches before you trust the scores.{p_end}
{phang}{bf:A dictionary from elsewhere.} A list made for one kind of text, or for another time, may miss most of what
matters in yours. Validate it against hand codes ({helpb tx_validate:tx validate}).{p_end}
{phang}{bf:Stop words inside phrases.} If {opt stopwords()} removed a word that an entry contains, such as {it:of} in
{it:cost of living}, the entry can never match. A note names such entries and {cmd:r(N_nomatch)} counts them.{p_end}
{phang}{bf:Raw counts compared across lengths.} Longer documents contain more of everything. Use {opt proportion}, or
control for length.{p_end}
{phang}{bf:Negation.} {it:Not fair} counts as {it:fair}.{p_end}

{title:Technical details}

{pstd}
A score is the sum over the matches of their weights (1 if none is given), divided with {opt proportion} by the number
of words of the document.

{title:Stored results}

{p 4 4 2}{cmd:r(N)} (documents), {cmd:r(variables)} (the new variables) and {cmd:r(N_nomatch)}, the number of entries
that cannot match because they contain a stop word that {opt stopwords()} removed from the text, such as "cost of
living". A note names them.


{title:Examples}

{pstd}Click a command to run it. Those that are not underlined need a file, model or package of your own.{p_end}

{p 8 12 2}{stata "tx webuse inaugural, clear":. tx webuse inaugural, clear}{p_end}
{p 8 12 2}{cmd:. tx dict using moral.csv, generate(mf_) proportion}{p_end}


{title:Also see}

{pstd}
{helpb tx_dictlearn:tx dictlearn}, {helpb tx_sentiment:tx sentiment}, {helpb tx_sim:tx sim}, {helpb tx_strdist:tx strdist}, {helpb tx_reuse:tx reuse}, {helpb tx_dup:tx dup}, {helpb tx_annotate:tx annotate}, {helpb tx_geocode:tx geocode}, {helpb tx_tagger:tx tagger}, {helpb tx_assoc:tx assoc}; {helpb txtopical:all commands by topic}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
