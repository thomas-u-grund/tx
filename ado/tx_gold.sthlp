{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##coding:[TX-4.6] Coding and validation}

{pstd}{* txweb}On the web: {browse "https://txcommands.org/reference/gold.html":this command}. Worked examples with results: {browse "https://txcommands.org/tutorial-classify.html":Tutorial 15, Code by hand, train a classifier}; {browse "https://txcommands.org/tutorial-trust.html":Tutorial 19, Can the machine be trusted?}.{p_end}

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

{title:Names in the syntax}{* txnames}

{phang}{cmd:frame(name)} is a name you choose for a new Stata frame, a second dataset in memory, that receives the results; look at it with {cmd:frame} {it:name}{cmd:: list}. Your data stay as they are. {opt replace} overwrites a frame of that name.{p_end}

{title:Description}

{pstd}
To know how good machine codes are, somebody has to read some documents. {cmd:tx gold} helps with this hand coding. It
has four subcommands.

{phang}{cmd:tx gold sample} draws documents at random and records with what probability.
{helpb tx_validate:tx validate}, {helpb tx_ppi:tx ppi} and {helpb tx_dsl:tx dsl} use that.{p_end}
{phang}{cmd:tx gold code} writes a page for the browser on which a coder codes them.{p_end}
{phang}{cmd:tx gold import} reads the saved codes back into the data.{p_end}
{phang}{cmd:tx gold words} puts the passages marked by several coders on a common footing, to compare them.{p_end}

{pstd}
{cmd:tx gold code} writes one page for the browser and opens it. The page shows one text at a time with a button for each
category. Press the number of a category to code and go on; arrow keys move; a note can be typed. The page works without
a network connection and sends nothing anywhere. Work is kept in the browser while you go, so the page can be closed and
opened again. {bf:Save codes} writes {it:file}{cmd:_codes.csv} (with a coder's name,
{it:file}{cmd:_codes_}{it:name}{cmd:.csv}), usually into the downloads folder. A saved file can be loaded into the page
again, to go on in another browser.

{pstd}
{cmd:tx gold import} matches the codes to the data by the identifier of {helpb tx_set:tx set}. A file that is not in the
current folder is looked for in the Downloads folder. Nothing is changed if a coded document is not in the data or its
text has another length than when the page was made.

{title:When to use it}

{pstd}
Use it whenever codes from a word list, a classifier or an AI model will be used as data: draw a random sample, code it
by hand, and compare with {helpb tx_validate:tx validate}. It is also how you make the training documents for
{helpb tx_train:tx train}. To read documents and make notes without a fixed set of categories, use
{helpb tx_view:tx view} or {helpb tx_annotate:tx annotate}.

{title:Options}

{pstd}
{bf:tx gold sample}

{phang}{opt n(#)} the number of documents to draw (with {opt by()}, from each group). Required.{p_end}

{phang}{opt gen:erate(newvar)} 1 for drawn documents, 0 for all others, also outside {it:if} and {it:in}. The probability
of being drawn goes to {it:newvar}{cmd:_p} and is missing outside {it:if} and {it:in}. Required.{p_end}

{phang}{opt by(varname)} draw the same number from each group, for example to have enough of a small group.{p_end}

{phang}{opt seed(#)} make the draw reproducible. There is no default: without it the draw is different each time. With it
the command runs {cmd:set seed} and leaves the state changed.{p_end}

{phang}{opt replace} overwrite the two variables.{p_end}

{pstd}
Documents outside {it:if} and {it:in}, and those with a missing {opt by()} value, cannot be drawn.
{helpb tx_ppi:tx ppi} and {helpb tx_dsl:tx dsl} leave them out, so that results are about the documents the sample was
drawn from. If the data are {helpb tx_set:tx set}, documents are taken in the order of the identifier, so the draw does
not depend on how the data are sorted.

{pstd}
{bf:tx gold code}

{phang}{opt cat:egories(words)} the codes, at least two different words of letters, digits, _ or -; keys 1 to 9 choose
the first nine. Required.{p_end}

{phang}{opt code:book(filename)} a text file with the coding rules, shown on the page.{p_end}

{phang}{opt show(varlist)} variables to show above each text; leave out whatever the coder should not know.{p_end}

{phang}{opt coder(name)} name of the coder, kept with every code.{p_end}

{phang}{opt noopen} do not open the page in the browser.{p_end}

{phang}{opt pass:ages} the coder marks passages in each text instead of giving the text one code; see
{it:Passages}.{p_end}

{phang}{opt replace} overwrite the page.{p_end}

{pstd}
{it:textvar} names the text, if not the one of {helpb tx_set:tx set}. At most 5,000 documents fit on a page; draw a sample
first.

{pstd}
{bf:tx gold import}

{phang}{opt gen:erate(newvar)} the codes, numbered in the order of {opt categories()} with value labels; notes go to
{it:newvar}{cmd:_note}. Documents not coded are missing.{p_end}

{phang}{opt frame(name)} for passages: a new frame with one observation per passage.{p_end}

{phang}{opt replace} replace the variables or the frame.{p_end}

{pstd}
{bf:tx gold words}

{phang}{opt frame(name)} a new frame with one observation per word. Required; {opt replace} overwrites it. The frames
named before the comma are those made by {cmd:tx gold import, frame()}, coded with the same categories.{p_end}

{title:Passages}

{pstd}
With {opt passages} the coder selects words with the mouse and presses the number of a category, or clicks its button. A
selection is widened to whole words. A word has at most one code: a new passage replaces any that it overlaps. Clicking a
marked passage removes it. {bf:Done with this text} records that the text was read, also where nothing was marked; only
those texts count as read.

{pstd}
{cmd:tx gold import, frame()} makes a frame with {it:docid}, {it:start} and {it:end} (the first and last character of the
passage, counted as by {help f_usubstr:usubstr()}), {it:code}, {it:passage}, {it:note} (on the document), {it:coder} and
{it:done}. A text that was read and has no passage gives one observation with a missing code. The file is refused if a
text in the data is not the one that was coded.

{pstd}
To measure how far two coders agree, or a coder and a machine that marks passages, {cmd:tx gold words} makes a new frame
with one observation per word of every text that {it:all} the frames named have marked done, with a variable for each
frame, named after it, holding that coder's code or {it:none}. Then use {helpb tx_validate:tx validate} on two of them
(in its tables one is called the machine and the other the hand code):

{p 8 12 2}{cmd:. tx gold code using p.html, categories(people elite) passages coder(anna)}{p_end}
{p 8 12 2}{cmd:. tx gold import using p_codes_anna.csv, frame(anna)}{p_end}
{p 8 12 2}{cmd:. tx gold import using p_codes_ben.csv, frame(ben)}{p_end}
{p 8 12 2}{cmd:. tx gold words anna ben, frame(w)}{p_end}
{p 8 12 2}{cmd:. frame w: tx validate anna ben}{p_end}

{pstd}
This is agreement word by word: two passages that overlap in part agree on the words they share. Because most words are
usually in no passage, the share of words agreed on is high even for coders who seldom agree; read Cohen's kappa or
Krippendorff's alpha and the table by category. The alpha is the one for separate units; it is not the alpha for unitized
text (Krippendorff's alpha_U), which also judges where each coder cut the passages. Words are runs of characters between
blanks.

{title:How to read the output}

{pstd}
{cmd:tx gold sample} says how many documents were drawn and names the two variables. {cmd:tx gold code} says how many
documents are on the page and prints the {cmd:tx gold import} line to use afterwards. {cmd:tx gold import} says how many
documents have a code; for passages, how many passages and texts marked as done. {cmd:tx gold words} gives the number of
words.

{title:A worked example}

{pstd}
The first lines under {it:Examples} load the 2,000 invented messages and draw 100 of them with {cmd:seed(1)}. The variable
{it:gold} is 1 for these and 0 for the other 1,900, and {it:gold_p} holds the probability of being drawn. The third line
writes the page {cmd:coding.html} with those 100 messages and the categories {it:complaint} and {it:other}. Code them in
the browser, press {bf:Save codes}, and the last line reads the file back into the variable {it:hand}.

{title:What commonly goes wrong}

{phang}{bf:Choosing documents by hand.} Documents picked because they looked hard or interesting give wrong results in
{cmd:tx ppi} and {cmd:tx dsl}. Use {cmd:tx gold sample}.{p_end}
{phang}{bf:Codes left in the browser.} The codes are in the data only after {bf:Save codes} and
{cmd:tx gold import}.{p_end}
{phang}{bf:Changed texts.} If the text or identifier changes after the page is made, the codes are refused.{p_end}
{phang}{bf:The coder sees too much.} Variables in {opt show()} can steer the coder.{p_end}
{phang}{bf:The page is the data.} It holds the texts; pass it on only to people who may read them.{p_end}

{pstd}
To have two people code the same documents, give each a copy of the page, import each file into its own variable and
compare them with {helpb tx_validate:tx validate}.

{title:Stored results}

{p 4 4 2}{cmd:tx gold sample}: {cmd:r(n)} drawn, {cmd:r(N)} documents drawn from. {cmd:tx gold code}: {cmd:r(N)},
{cmd:r(filename)}. {cmd:tx gold import}: {cmd:r(N)} (documents coded, or passages), and {cmd:r(N_docs)} (texts done) for
passages. {cmd:tx gold words}: {cmd:r(N)} words.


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
