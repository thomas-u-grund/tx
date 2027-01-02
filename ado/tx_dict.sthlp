{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##measure:[TX-4.3] Measure}

{title:Title}

{p 4 8 2}{cmd:tx dict} {hline 2} Count the words of a dictionary in each document

{title:Syntax}

{p 8 16 2}{cmd:tx dict} [{it:textvar}] {cmd:using} {it:filename} {ifin}{cmd:,} {opt gen:erate(prefix)} [{opt tok:ens(tokens)} {opt prop:ortion} {opt lev:els(#)} {opt replace} {it:token_options}]

{p2colset 5 30 32 2}{...}
{p2col:{opt gen:erate(prefix)}}new variables are {it:prefix} followed by the category name{p_end}
{p2col:{opt tok:ens(tokens)}}use the result of {helpb tx token}{p_end}
{p2col:{opt prop:ortion}}divide by the number of tokens of the document{p_end}
{p2col:{opt lev:els(#)}}nested categories: how many steps of the tree to report; default all{p_end}
{p2col:{it:token_options}}as in {helpb tx token}{p_end}
{p2colreset}{...}

{title:Names in the syntax}{* txnames}

{phang}{cmd:tokens(tokens)} is the name you gave the tokens with {cmd:tx token, name()}.{p_end}

{title:Description}

{pstd}
The dictionary is a text file with one entry on each line: category, term and optionally a weight, separated by commas or tabs. A {cmd:.dic} file in the format of LIWC (categories between two {cmd:%} lines, then each term with its category numbers) is read too. A term may be several words, and {cmd:*} and {cmd:?} stand for any characters. A word counts once in a category even if several entries match it; of overlapping entries the longer one wins.

{pstd}
{bf:Nested categories.} A category written {it:parent}{cmd:/}{it:child} is part of its parent: {cmd:economy/tax} and {cmd:economy/trade}
make the variables {it:prefix}{cmd:economy}, {it:prefix}{cmd:economy_tax} and {it:prefix}{cmd:economy_trade}. A word counts once in the parent however
many of its children match it. {opt levels(1)} reports the top categories only.

{pstd}
Matching ignores case unless the tokens keep it. If the tokens are stemmed, plain words in the dictionary are stemmed too.

{title:Stored results}

{p 4 4 2}{cmd:r(N)}, {cmd:r(variables)} and {cmd:r(N_nomatch)}, the number of entries that cannot match because they
contain a stop word that {opt stopwords()} removed from the text, such as "cost of living". A note names them.


{title:Examples}

{pstd}Click a command to run it. Those that are not underlined need a file, model or package of your own.{p_end}

{p 8 12 2}{stata "tx webuse inaugural, clear":. tx webuse inaugural, clear}{p_end}
{p 8 12 2}{cmd:. tx dict using moral.csv, generate(mf_) proportion}{p_end}


{title:Also see}

{pstd}
{helpb tx_dictlearn:tx dictlearn}, {helpb tx_sentiment:tx sentiment}, {helpb tx_sim:tx sim}, {helpb tx_strdist:tx strdist}, {helpb tx_reuse:tx reuse}, {helpb tx_dup:tx dup}, {helpb tx_annotate:tx annotate}, {helpb tx_geocode:tx geocode}, {helpb tx_tagger:tx tagger}, {helpb tx_assoc:tx assoc}; {helpb txtopical:all commands by topic}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
