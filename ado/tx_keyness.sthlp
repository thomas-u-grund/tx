{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##describe:[TX-4.2] Describe}

{pstd}{* txweb}On the web: {browse "https://txcommands.org/reference/keyness.html":this command}. Worked examples with results: {browse "https://txcommands.org/tutorial-counting.html":Tutorial 8, Describe, count and compare}; {browse "https://txcommands.org/tutorial-study.html":Tutorial 25, A whole study, start to finish}.{p_end}

{title:Title}

{p 4 8 2}{cmd:tx keyness} {hline 2} Terms that set one group of documents apart

{title:Syntax}

{p 8 16 2}{cmd:tx keyness} {ifin}{cmd:,} {opt dtm(matrix)} {opt by(varname)} {opt targ:et(value)} [{opt ref:erence(value)} {opt meas:ure(chi2|lr)} {opt minc:ount(#)} {opt top(#)} {opt frame(name)} {opt replace}]

{title:Names in the syntax}{* txnames}

{phang}{cmd:dtm(matrix)} is the name you gave a word matrix with {cmd:tx dtm, name()}.{p_end}

{phang}{cmd:frame(name)} is a name you choose for a new Stata frame, a second dataset in memory, that receives the results; look at it with {cmd:frame} {it:name}{cmd:: list}. Your data stay as they are. {opt replace} overwrites a frame of that name.{p_end}

{title:Description}

{pstd}
{cmd:tx keyness} answers the question: which words set one group of documents apart? You name the group you are
interested in, the {it:target}, and what to compare it with, the {it:reference}. For every word it asks whether the word
makes up a larger, or smaller, share of all words in the target than in the reference. The words with the most
convincing differences come first. The reference is all other documents with a value of {opt by()}, unless you name one
group in {opt reference()}. A value of {opt by()} may be given as its value label.

{title:When to use it}

{pstd}
Use it early, to learn how two groups differ: two parties, men and women, one-star and five-star reviews, before and
after an event. You need no word list and no idea in advance what to look for. It shows which words differ, not why,
and it cannot tell you what a word means in your texts. For that, read the passages ({helpb tx_kwic:tx kwic},
{helpb tx_view:tx view}).

{title:How to read the output}

{p2colset 5 22 24 2}{...}
{p2col:{it:term}}the word; if the matrix was made with {opt stem}, the stem ({it:democraci} stands for democracy and
democracies){p_end}
{p2col:{it:stat}}how convincing the difference is. Positive: more typical of the target; negative: of the reference{p_end}
{p2col:{it:p}}the probability of a difference this large by chance, if words were drawn one by one at random{p_end}
{p2col:{it:logratio}}how large the difference is: 0 means the same share, 1 twice as large in the target, 2 four times,
-1 half{p_end}
{p2col:{it:n_target}}how often the word occurs in the target documents{p_end}
{p2col:{it:n_reference}}how often it occurs in the reference documents{p_end}
{p2colreset}{...}

{pstd}
Read {it:stat} and {it:logratio} together. With much text, a small difference in a common word gets a large {it:stat}.
With little text, a large {it:logratio} can rest on a handful of uses. Look at the counts before you say anything.

{pstd}
The table on screen shows only the top of the list, which holds the words of the target. The words of the reference are
at the other end: keep all words with {opt frame()} and sort, or swap {opt target()} and {opt reference()}.

{title:A worked example}

{pstd}
The commands under {it:Examples} below compare the inaugural addresses of Democratic and Republican presidents. The
first word is {it:democraci}: 52 uses by Democrats and 17 by Republicans. Its {it:logratio} of 2.2 says that its share
of the words is more than four times as large in the Democratic speeches. The word {it:us} also ranks high, with 222
uses against 220. The counts are almost equal, but the Democratic speeches have fewer words in all, so its share there
is about half as large again ({it:logratio} 0.6). At the other end of the list, {it:law} is typical of the Republican
speeches: 40 uses against 189.

{pstd}
The last command shows {it:democracy} in its sentences. It also shows that presidents of other parties used the word.
Before concluding that Democrats care more about democracy, read how each side used it, and ask whether the two sets of
speeches differ in other ways, above all in when they were given.

{title:What commonly goes wrong}

{phang}{bf:One long document decides.} A word used forty times in one speech and nowhere else can top the list. Check
in how many documents a word occurs, with {helpb tx_kwic:tx kwic}.{p_end}
{phang}{bf:p is taken literally.} Words in a text are not drawn one by one, and thousands of words are tested at once.
Use {it:p} to rank words, not to test a hypothesis.{p_end}
{phang}{bf:Names and procedure.} Names, forms of address and other words that come with the occasion often rank high.
They are real differences, but seldom the ones you are after.{p_end}
{phang}{bf:The groups differ in more than one way.} If one group mostly wrote later, keyness shows the change of
language over time as well as the difference between the groups.{p_end}
{phang}{bf:Preparation.} Stop words, stemming and {opt mincount()} change the list. Report what you chose.{p_end}

{title:Technical details}

{pstd}
{cmd:chi2} (default) is the signed chi-squared statistic, {cmd:lr} the signed likelihood ratio; both use Yates'
continuity correction when an expected count is below 5. {it:logratio} is the base-2 logarithm of the ratio of relative
frequencies (a zero count counts as one half). {opt mincount()} leaves out rare terms.

{title:Stored results}

{p 4 4 2}{cmd:r(table)}, {cmd:r(N_target)}, {cmd:r(N_reference)}, {cmd:r(N_missing)} (documents in neither group, those left out by {it:if} and {it:in} included)


{title:Examples}

{pstd}Click the commands in turn to run them.{p_end}

{p 8 12 2}{stata "tx webuse inaugural, clear":. tx webuse inaugural, clear}{p_end}
{p 8 12 2}{stata "tx dtm, name(m) stopwords(english) numbers(drop) stem replace":. tx dtm, name(m) stopwords(english) numbers(drop) stem replace}{p_end}
{p 8 12 2}{stata `"tx keyness, dtm(m) by(party) target("Democratic") reference("Republican") frame(k) replace"':. tx keyness, dtm(m) by(party) target("Democratic") reference("Republican") frame(k) replace}{p_end}
{p 8 12 2}{stata "tx plot keyness, frame(k)":. tx plot keyness, frame(k)}{p_end}
{p 8 12 2}{stata "tx token, name(w) replace":. tx token, name(w) replace}{p_end}
{p 8 12 2}{stata `"tx kwic "democracy", tokens(w) top(5)"':. tx kwic "democracy", tokens(w) top(5)}{p_end}


{title:Also see}

{pstd}
{helpb tx_view:tx view}, {helpb tx_freq:tx freq}, {helpb tx_kwic:tx kwic}, {helpb tx_find:tx find}, {helpb tx_collocations:tx collocations}, {helpb tx_stats:tx stats}, {helpb tx_summarize:tx summarize}, {helpb tx_coherence:tx coherence}; {helpb txtopical:all commands by topic}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
