{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##describe:[TX-4.2] Describe}

{pstd}{* txweb}On the web: {browse "https://txcommands.org/reference/view.html":this command}; {browse "https://txcommands.org/tx-view-demo.html":try the viewer}.{p_end}

{title:Title}

{p 4 8 2}{cmd:tx view} {hline 2} Read texts in the browser, with what tx found marked, and code them

{title:Syntax}

{p 8 16 2}{cmd:tx view} [{it:textvar}] [{cmd:using} {it:file}{cmd:.html}] {ifin} [{cmd:,} {it:options}]

{p2colset 5 30 32 2}{...}
{p2col:{opt show(varlist)}}variables to show with each text{p_end}
{p2col:{opt high:light(words)}}words to mark when the page opens; {cmd:*} stands for any characters{p_end}
{p2col:{opt dict:ionary(filename)}}mark the words of a dictionary, as for {helpb tx_dict:tx dict}{p_end}
{p2col:{opt sent:iment}}mark positive and negative words and sentences, as {helpb tx_sentiment:tx sentiment} scores them{p_end}
{p2col:{opt nam:es}}underline people, places and organisations, as {helpb tx_annotate:tx annotate} finds them{p_end}
{p2col:{opt gram:mar}}colour nouns, verbs and adjectives (switched off until ticked on the page){p_end}
{p2col:{opt key:ness(varname)}}mark the words that the group of a text uses unusually often{p_end}
{p2col:{opt top:ics(framename)}}colour the top words of the topics; the frame made by {opt frame()} of {helpb tx_stm:tx stm} or {helpb tx_lda:tx lda}{p_end}
{p2col:{opt topicv:ars(stub)}}the topic proportions of the documents; default {cmd:topic}{p_end}
{p2col:{opt cod:es(framename)}}show passages coded before, as read by {helpb tx_gold:tx gold import}{p_end}
{p2col:{opt cat:egories(words)}}codes that can be given to passages on the page; default {cmd:flag}{p_end}
{p2col:{opt coder(name)}}name of the coder, kept with every code{p_end}
{p2col:{opt noopen}}do not open the page in the browser{p_end}
{p2col:{opt replace}}overwrite the page{p_end}
{p2colreset}{...}

{title:Description}

{pstd}
{cmd:tx view} answers the question: what do my texts actually say? The Data Editor shows only the beginning of a long
text. {cmd:tx view} writes one web page with the whole texts and opens it. On the page you can go from document to
document, search for words, see what other tx commands found marked in the text, and give passages your own codes.

{pstd}
The marks come from the tx command named in the option, worked out on a copy of the data, which stay as they are.
Keyness is computed among the documents shown, without English stop words and numbers. {opt topics()} colours only the
top words of each topic, each with the topic that is most likely for it in that document: a topic model does not assign
words to topics one by one, so read the colours as a guide.

{title:When to use it}

{pstd}
Use it before you count anything, to get to know the texts, and again after every analysis, to check what a score or
a topic rests on. Use it to code passages by hand. To see all uses of one word side by side, {helpb tx_kwic:tx kwic}
is quicker. To mark which documents contain a word as a variable, use {helpb tx_find:tx find}. The page takes at most
2,000 documents; for a larger collection choose some with {it:if} or {it:in}, or draw a sample with
{helpb tx_gold:tx gold sample}.

{title:Options}

{pstd}
{it:textvar} is the text to show; without it, the text variable declared with {helpb tx_set:tx set}. The data must be
tx set. {cmd:using} {it:file} names the page ({cmd:.html} is added if you give no ending). Without {cmd:using} the page
is a temporary file.

{phang}{opt show(varlist)} shows these variables with each text, value labels as their text. They also appear in the
list of documents, and the filter box above the list finds them.{p_end}
{phang}{opt highlight(words)} puts these words in the search box when the page opens, so that they are marked.
{cmd:*} stands for any characters.{p_end}
{phang}{opt dictionary(filename)} marks the words of a dictionary, as for {helpb tx_dict:tx dict}, and counts them by
category for each document.{p_end}
{phang}{opt sentiment} marks positive and negative words and sentences, as {helpb tx_sentiment:tx sentiment} scores
them. The list of documents can then be sorted from most negative or most positive.{p_end}
{phang}{opt names} underlines people, places and organisations, as {helpb tx_annotate:tx annotate} finds them.{p_end}
{phang}{opt grammar} colours nouns, proper nouns, verbs and adjectives, with the English tagger of
{helpb tx_annotate:tx annotate}. The switch is off until you tick it on the page.{p_end}
{phang}{opt keyness(varname)} marks the words that the group of a text uses unusually often, compared with the other
groups. {it:varname} must have 2 to 10 groups among the documents shown. At most 60 words per group are marked, and
only words with a keyness of at least 3.84 (see {helpb tx_keyness:tx keyness}).{p_end}
{phang}{opt topics(framename)} colours the top words of the topics. Give the frame made by {opt frame()} of
{helpb tx_stm:tx stm} or {helpb tx_lda:tx lda}.{p_end}
{phang}{opt topicvars(stub)} names the variables with the topic proportions of the documents; default {cmd:topic}, for
{cmd:topic1}, {cmd:topic2} and so on. Only with {opt topics()}.{p_end}
{phang}{opt codes(framename)} shows passages coded before, read into a frame by {helpb tx_gold:tx gold import}. The frame
needs {it:docid}, {it:start}, {it:end} and {it:code}.{p_end}
{phang}{opt categories(words)} are the codes that can be given to passages on the page; default {cmd:flag}. A name may
contain only letters, digits, _ and -. You can add more on the page.{p_end}
{phang}{opt coder(name)} is the name of the coder, kept with every code. It can also be typed on the page.{p_end}
{phang}{opt noopen} writes the page without opening it. In batch mode the page is never opened.{p_end}
{phang}{opt replace} overwrites a page of the same name.{p_end}

{title:How to read the output}

{pstd}
Stata reports the number of documents and the file. On the page, the list of documents is on the left and can be
filtered and sorted: in the order of the data, by sentiment, by a dictionary category or by a topic, when you asked
for these. The text is in the middle. On the right are the switches for each kind of marking, with what the colours mean
and how many words of each kind the document has. Codes are named in the margin beside their passages, and small marks
at the right edge show where in the text they are. Under {bf:Appearance} and each switch you choose colours, how things
are marked (highlight, underline, box, text colour) and the text size, which the browser remembers.

{pstd}
The arrow keys go to the previous and next document. Select words and click a code, or press its number (the first
nine codes have one). A new code name is written with _ for spaces. You can also write a note on a document and mark it
as read.

{title:Notes, codes and other programs}

{pstd}
Codes and notes are kept in the browser until you export them. {bf:Export codes} writes a CSV file, in the browser's
download folder, in the format of {helpb tx_gold:tx gold code, passages}, which
{cmd:tx gold import using} {it:file}{cmd:, frame(}{it:name}{cmd:)} reads. If you gave a coder name, it is part of the
file name.

{pstd}
{bf:Export for MAXQDA / NVivo} writes a REFI-QDA project ({cmd:.qdpx}), which MAXQDA, NVivo, ATLAS.ti and others open:
the texts, your codes and notes, the {opt show()} variables and scores, and, if you tick them, the markings of tx as
codes under {it:tx}.

{pstd}
The page holds the texts, works without the internet and sends nothing anywhere. Keep it as you keep the texts.

{title:A worked example}

{pstd}
The commands under {it:Examples} below load the 60 inaugural addresses of US presidents and make a page of them, with
the year and the president shown for each. {cmd:tx view} reports 60 documents and the name of a temporary file, and
opens the page. Type {cmd:free*} into the search box to mark {it:free}, {it:freedom} and the like. To keep the page,
give it a name, for instance {cmd:tx view speech using speeches, show(year president)}, and add options such as
{opt highlight(freedom liberty)} or {opt sentiment} to mark more.

{title:What commonly goes wrong}

{phang}{bf:Codes seem to be lost.} The browser keeps codes under the file name, the documents shown and the codes named
in Stata. A page without {cmd:using} gets a new name each time. Name the page, and press {bf:Export codes} before you
close it.{p_end}
{phang}{bf:Codes are never exported.} Clearing the browser's data removes them. Export after each session.{p_end}
{phang}{bf:Too many documents.} Above 2,000 the command stops. Use {it:if}, {it:in} or a sample.{p_end}
{phang}{bf:Marks taken as findings.} Sentiment, names and grammar are made for English and make mistakes. Use the page to
check them.{p_end}
{phang}{bf:The page is passed on.} It contains the full texts. Do not share it if you may not share them.{p_end}

{title:Stored results}

{p 4 4 2}{cmd:r(N)}, the number of documents; {cmd:r(filename)}, the page.


{title:Examples}

{pstd}Click the commands in turn to run them.{p_end}

{p 8 12 2}{stata "tx webuse inaugural, clear":. tx webuse inaugural, clear}{p_end}
{p 8 12 2}{stata "tx view speech, show(year president)":. tx view speech, show(year president)}{p_end}


{title:Also see}

{pstd}
{helpb tx_freq:tx freq}, {helpb tx_kwic:tx kwic}, {helpb tx_find:tx find}, {helpb tx_keyness:tx keyness}, {helpb tx_collocations:tx collocations}, {helpb tx_stats:tx stats}, {helpb tx_summarize:tx summarize}, {helpb tx_coherence:tx coherence}; {helpb txtopical:all commands by topic}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
