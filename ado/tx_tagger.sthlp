{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##measure:[TX-2.3] Measure}

{title:Title}

{p 4 8 2}{cmd:tx tagger} {hline 2} Learn a tagger from hand-tagged text

{title:Syntax}

{p 8 16 2}{cmd:tx tagger train using} {it:file}{cmd:,} {opt sav:ing(taggerfile)} [{opt wordc:olumn(#)} {opt tagc:olumn(#)} {opt maxit:er(#)} {opt seed(#)} {opt replace}]

{p 8 16 2}{cmd:tx tagger test using} {it:file}{cmd:,} {opt tag:ger(taggerfile)} [{opt wordc:olumn(#)} {opt tagc:olumn(#)}]

{title:Description}

{pstd}
Learns to tag words from a file with one word per line, a blank line between sentences and fields separated by tabs
(CoNLL formats). The defaults, word in column 2 and tag in column 4, read the universal parts of speech of a CoNLL-U
file; {opt tagcolumn(5)} reads its language-specific tags. A file with BIO entity tags gives an entity tagger. The
method is an averaged perceptron reading from left to right.

{pstd}
No tagger and no training text comes with tx: the corpora have licences of their own, which you accept when you fetch
one. English treebanks in CoNLL-U format are at universaldependencies.org.

{title:Stored results}

{p 4 4 2}{cmd:r(N_sentences)}, {cmd:r(N_words)}, {cmd:r(N_tags)}, {cmd:r(accuracy)}


{title:Examples}

{pstd}Click a command to run it. Those that are not underlined need a file, model or package of your own.{p_end}

{p 8 12 2}{cmd:. tx tagger train using en_ewt-ud-train.conllu, saving(ewt.txtagger)}{p_end}
{p 8 12 2}{cmd:. tx tagger test using en_ewt-ud-test.conllu, tagger(ewt.txtagger)}{p_end}


{title:Also see}

{pstd}
{helpb tx_dict:tx dict}, {helpb tx_dictlearn:tx dictlearn}, {helpb tx_sentiment:tx sentiment}, {helpb tx_sim:tx sim}, {helpb tx_strdist:tx strdist}, {helpb tx_reuse:tx reuse}, {helpb tx_dup:tx dup}, {helpb tx_annotate:tx annotate}, {helpb tx_geocode:tx geocode}, {helpb tx_assoc:tx assoc}; {helpb txtopical:all commands by topic}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
