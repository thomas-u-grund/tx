{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##describe:[TX-2.2] Describe}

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
The Data Editor shows only the beginning of a long text. {cmd:tx view} writes one web page with the whole texts and opens
it. On the page you can go from document to document, sort them by sentiment, dictionary counts or topic, search for
words, and switch each kind of marking on and off. Each switch lists
what its colours mean, codes are named in the margin beside their passages, and small marks at the right edge show where
in the text they are.

{pstd}
The marks come from the tx command named in the option, worked out on a copy of the data, which stay as they are.
Keyness is computed among the documents shown, without English stop words and numbers. {opt topics()} colours only the
top words of each topic, each with the topic that is most likely for it in that document: a topic model does not assign
words to topics one by one, so read the colours as a guide.

{title:Notes and codes}

{pstd}
Write a note on a document, or select words and give them a code. Codes are those of {opt categories()}, and you can
add new ones on the page; a new name is written with _ for spaces. Under {bf:Appearance} and each switch you choose
colours, how things are marked (highlight, underline, box, text colour) and the text size, which the browser remembers. {bf:Export codes} writes a CSV file in the
format of {helpb tx_gold:tx gold code, passages}, which {cmd:tx gold import using} {it:file}{cmd:, frame(}{it:name}{cmd:)} reads.
Until then they are kept in the browser.

{pstd}
{bf:Export for MAXQDA / NVivo} writes a REFI-QDA project ({cmd:.qdpx}), which MAXQDA, NVivo, ATLAS.ti and others open:
the texts, your codes and notes, the {opt show()} variables and scores, and, if you tick them, the markings of tx as
codes under {it:tx}.

{pstd}
The page holds the texts, works without the internet and sends nothing anywhere. Keep it as you keep the texts. It takes
at most 2,000 documents.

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
