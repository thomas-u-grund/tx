{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##coding:[TX-2.8] Coding and validation}

{title:Title}

{p 4 8 2}{cmd:tx gold} {hline 2} Hand coding: draw documents, code them in the browser, read the codes back

{title:Syntax}

{p 8 16 2}{cmd:tx gold sample} {ifin}{cmd:,} {opt n(#)} {opt gen:erate(newvar)} [{opt by(varname)} {opt seed(#)} {opt replace}]

{p 8 16 2}{cmd:tx gold code} [{it:textvar}] {cmd:using} {it:file}{cmd:.html} {ifin}{cmd:,} {opt cat:egories(words)} [{opt code:book(filename)} {opt show(varlist)} {opt coder(name)} {opt noopen} {opt replace}]

{p 8 16 2}{cmd:tx gold import} {cmd:using} {it:file}{cmd:.csv}{cmd:,} {opt gen:erate(newvar)} [{opt replace}]

{pstd}
To code passages instead of whole documents:

{p 8 16 2}{cmd:tx gold code} ... {cmd:,} {opt cat:egories(words)} {opt pass:ages} [the other options above]

{p 8 16 2}{cmd:tx gold import} {cmd:using} {it:file}{cmd:.csv}{cmd:,} {opt frame(name)} [{opt replace}]

{p 8 16 2}{cmd:tx gold words} {it:passageframe} [{it:passageframe} ...]{cmd:,} {opt frame(name)} [{opt replace}]

{title:Options of tx gold sample}

{p2colset 5 30 32 2}{...}
{p2col:{opt n(#)}}number of documents to draw{p_end}
{p2col:{opt gen:erate(newvar)}}1 for drawn documents, 0 for all others, also outside {it:if} and {it:in}; the probability, {it:newvar}{cmd:_p}, is missing there{p_end}
{p2col:{opt by(varname)}}draw the same number from each group{p_end}
{p2col:{opt seed(#)}}make the draw reproducible{p_end}
{p2colreset}{...}

{pstd}
Documents outside {it:if} and {it:in}, and those with a missing {opt by()} value, cannot be drawn. {helpb tx_ppi:tx ppi}
and {helpb tx_dsl:tx dsl} leave them out, so that results are about the documents the sample was drawn from.

{title:Options of tx gold code}

{p2colset 5 30 32 2}{...}
{p2col:{opt cat:egories(words)}}the codes, at least two words of letters, digits, _ or -; keys 1 to 9 choose the first nine{p_end}
{p2col:{opt code:book(filename)}}a text file with the coding rules, shown on the page{p_end}
{p2col:{opt show(varlist)}}variables to show above each text; leave out whatever the coder should not know{p_end}
{p2col:{opt coder(name)}}name of the coder, kept with every code{p_end}
{p2col:{opt noopen}}do not open the page in the browser{p_end}
{p2col:{opt pass:ages}}the coder marks passages in each text instead of giving the text one code; see {it:Passages}{p_end}
{p2col:{opt replace}}overwrite the page{p_end}
{p2colreset}{...}

{title:Options of tx gold import}

{p2colset 5 30 32 2}{...}
{p2col:{opt gen:erate(newvar)}}the codes, numbered in the order of {opt categories()} with value labels; notes go to {it:newvar}{cmd:_note}{p_end}
{p2col:{opt replace}}replace those variables{p_end}
{p2colreset}{...}

{title:Names in the syntax}{* txnames}

{phang}{cmd:frame(name)} is a name you choose for a new Stata frame, a second dataset in memory, that receives the results; look at it with {cmd:frame} {it:name}{cmd:: list}. Your data stay as they are. {opt replace} overwrites a frame of that name.{p_end}

{title:Description}

{pstd}
To know how good machine codes are, somebody has to read some documents. {cmd:tx gold sample} draws them at random
and records with what probability, which {helpb tx_validate:tx validate}, {helpb tx_ppi:tx ppi} and {helpb tx_dsl:tx dsl} use.

{pstd}
The draw does not depend on how the data are sorted if they are {helpb tx_set:tx set} (documents are taken in the
order of the identifier). There is no default seed: without {opt seed()} the draw uses Stata's current random-number
state and is different each time; with {opt seed()} the command runs {cmd:set seed} and leaves the state changed.

{pstd}
{cmd:tx gold code} writes one page for the browser and opens it. The page shows one text at a time with a button for
each category. Press the number of a category to code and move on; arrow keys move; a note can be typed. The page
works without a network connection and sends nothing anywhere. Work is kept in the browser while you go, so the page
can be closed and opened again. {bf:Save codes} writes {it:file}{cmd:_codes.csv} (with {opt coder()},
{it:file}{cmd:_codes_}{it:name}{cmd:.csv}), usually into the downloads folder.

{pstd}
{cmd:tx gold import} matches the codes to the data by the identifier of {helpb tx_set:tx set}. A file that is not in the
current folder is looked for in the Downloads folder. Nothing is changed if a coded document is not in the data or
its text has another length than when the page was made.

{pstd}
To have two people code the same documents, give each a copy of the page, import each file into its own variable and
compare them with {helpb tx_validate:tx validate}. The page holds the texts: pass it on only to people who may read them.

{title:Passages}

{pstd}
With {opt passages} the coder selects words with the mouse and presses the number of a category, or clicks its button.
A selection is widened to whole words. A word has at most one code: a new passage replaces any that it overlaps.
Clicking a marked passage removes it. {bf:Done with this text} records that the text was read, also where nothing was
marked; only those texts count as read.

{pstd}
{cmd:tx gold import, frame()} makes a frame with one observation per passage: {it:docid}, {it:start} and {it:end} (its
first and last character, counted as by {help f_usubstr:usubstr()}), {it:code}, {it:passage}, {it:note} (on the
document), {it:coder} and {it:done}. A text that was read and has no passage gives one observation with a missing code.
The file is refused if a text in the data is not the one that was coded.

{pstd}
To measure how far two coders agree, or a coder and a machine that marks passages, {cmd:tx gold words} puts them on
a common footing: a new frame with one observation per word of every text that {it:all} the frames named have marked
done, with a variable for each frame, named after it, holding that coder's code or {it:none}. Then use
{helpb tx_validate:tx validate} on two of them (in its tables one is called the machine and the other the hand code):

{p 8 12 2}{cmd:. tx gold code using p.html, categories(people elite) passages coder(anna)}{p_end}
{p 8 12 2}{cmd:. tx gold import using p_codes_anna.csv, frame(anna)}{p_end}
{p 8 12 2}{cmd:. tx gold import using p_codes_ben.csv, frame(ben)}{p_end}
{p 8 12 2}{cmd:. tx gold words anna ben, frame(w)}{p_end}
{p 8 12 2}{cmd:. frame w: tx validate anna ben}{p_end}

{pstd}
This is agreement word by word: two passages that overlap in part agree on the words they share. Because most words are
usually in no passage, the share of words agreed on is high even for coders who seldom agree; read Cohen's kappa or
Krippendorff's alpha and the table by category. The alpha is the one for separate units; it is not the alpha for
unitized text (Krippendorff's alpha_U), which also judges where each coder cut the passages. Words are runs of
characters between blanks.

{title:Stored results}

{p 4 4 2}{cmd:tx gold sample}: {cmd:r(n)} drawn, {cmd:r(N)} documents drawn from. {cmd:tx gold code}: {cmd:r(N)}, {cmd:r(filename)}. {cmd:tx gold import}: {cmd:r(N)} (documents coded, or passages), and {cmd:r(N_docs)} (texts done) for passages. {cmd:tx gold words}: {cmd:r(N)} words.


{title:Examples}

{pstd}Click a command to run it. Those that are not underlined need a file, model or package of your own.{p_end}

{p 8 12 2}{stata "tx webuse messages, clear":. tx webuse messages, clear}{p_end}
{p 8 12 2}{stata "tx gold sample, n(100) generate(gold) seed(1) replace":. tx gold sample, n(100) generate(gold) seed(1) replace}{p_end}
{p 8 12 2}{cmd:. tx gold code using coding.html if gold, categories(complaint other)}{p_end}
{p 8 12 2}{cmd:. tx gold import using coding_codes.csv, generate(hand)}{p_end}


{title:Also see}

{pstd}
{helpb tx_llm:tx llm}, {helpb tx_validate:tx validate}, {helpb tx_ppi:tx ppi}, {helpb tx_dsl:tx dsl}; {helpb txtopical:all commands by topic}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
