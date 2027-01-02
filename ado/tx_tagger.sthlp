{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##measure:[TX-4.3] Measure}

{pstd}{* txweb}On the web: {browse "https://txcommands.org/reference/tagger.html":this command}. Worked examples with results: {browse "https://txcommands.org/annotate.html":Tutorial 22, Lemmas, tagging, names and other languages}.{p_end}

{title:Title}

{p 4 8 2}{cmd:tx tagger} {hline 2} Learn a tagger from hand-tagged text

{title:Syntax}

{p 8 16 2}{cmd:tx tagger train using} {it:file}{cmd:,} {opt sav:ing(taggerfile)} [{opt wordc:olumn(#)} {opt tagc:olumn(#)} {opt maxit:er(#)} {opt seed(#)} {opt replace}]

{p 8 16 2}{cmd:tx tagger test using} {it:file}{cmd:,} {opt tag:ger(taggerfile)} [{opt wordc:olumn(#)} {opt tagc:olumn(#)}]

{title:Description}

{pstd}
A tagger labels each word of a sentence, for example with its part of speech. {cmd:tx tagger} learns one from text that
people have already labelled by hand, so that {helpb tx_annotate:tx annotate} can label your texts. There are two
subcommands. {cmd:tx tagger train} learns a tagger from a file and saves it. {cmd:tx tagger test} measures how well a
saved tagger does on another file.

{title:When to use it}

{pstd}
Most users do not need it: {cmd:tx annotate} comes with ready-made taggers for English and for other languages
({helpb tx_install:tx install}). Use it when you have hand-labelled text of your own kind (for instance transcripts or
historical documents), want a different set of labels, or need a language without a ready-made tagger. To label whole
documents rather than words use {helpb tx_classify:tx classify}.

{title:The file to learn from}

{pstd}
One word per line, a blank line between sentences and fields separated by tabs (CoNLL formats). The defaults, word in
column 2 and tag in column 4, read the universal parts of speech of a CoNLL-U file; {cmd:tagcolumn(5)} reads its
language-specific tags. A file with BIO entity tags gives an entity tagger. No training text comes with
{cmd:tx tagger}: the collections have licences of their own, which you accept when you fetch one. English treebanks in
CoNLL-U format are at universaldependencies.org.

{title:Options}

{phang}{cmd:using} {it:file} the hand-tagged file, for training or testing.{p_end}

{phang}{opt saving(taggerfile)} ({cmd:train}, required) the tagger file to write.{p_end}

{phang}{opt tagger(taggerfile)} ({cmd:test}, required) the tagger to test.{p_end}

{phang}{opt wordcolumn(#)} the column with the words, counted from 1; default 2.{p_end}

{phang}{opt tagcolumn(#)} the column with the tags; default 4.{p_end}

{phang}{opt maxiter(#)} ({cmd:train}) how many times the training file is read, from 1 to 100; default 8.{p_end}

{phang}{opt seed(#)} ({cmd:train}) random-number seed; default 1.{p_end}

{phang}{opt replace} ({cmd:train}) overwrites the tagger file.{p_end}

{title:How to read the output}

{pstd}
The screen gives the number of sentences, words and different tags, and the share of words tagged right. After
{cmd:train} that share is on the text learnt from and is too good; only {cmd:test} on text the tagger has not seen says
how well it will do. Text of another kind will usually do worse than the test.

{title:A worked example}

{pstd}
The commands under {it:Examples} below use the training and test files of the English Web Treebank (UD English-EWT),
which you fetch yourself. Training reads 12,544 sentences with 204,578 words and 17 tags, and tags 99.65% of the words
of the training file right. On the test file, 2,077 sentences with 25,094 words, the share is 94.58%. That second
number is the one to report. Numbers depend on the release of the treebank.

{title:What commonly goes wrong}

{phang}{bf:Judging on the training text.} It is always optimistic.{p_end}
{phang}{bf:Wrong columns.} Check {opt wordcolumn()} and {opt tagcolumn()} against your file; a wrong column gives a
tagger that has learnt the wrong thing.{p_end}
{phang}{bf:Different tags.} {opt nounphrases()} in {cmd:tx annotate} needs the universal tags.{p_end}
{phang}{bf:Licences.} Read the licence of the collection before you share a tagger trained on it.{p_end}

{title:Technical details}

{pstd}
The method is an averaged perceptron reading from left to right.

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
