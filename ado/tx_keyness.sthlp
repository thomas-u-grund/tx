{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##describe:[TX-4.2] Describe}

{title:Title}

{p 4 8 2}{cmd:tx keyness} {hline 2} Terms that set one group of documents apart

{title:Syntax}

{p 8 16 2}{cmd:tx keyness} {ifin}{cmd:,} {opt dtm(matrix)} {opt by(varname)} {opt targ:et(value)} [{opt ref:erence(value)} {opt meas:ure(chi2|lr)} {opt minc:ount(#)} {opt top(#)} {opt frame(name)} {opt replace}]

{title:Names in the syntax}{* txnames}

{phang}{cmd:dtm(matrix)} is the name you gave a word matrix with {cmd:tx dtm, name()}.{p_end}

{phang}{cmd:frame(name)} is a name you choose for a new Stata frame, a second dataset in memory, that receives the results; look at it with {cmd:frame} {it:name}{cmd:: list}. Your data stay as they are. {opt replace} overwrites a frame of that name.{p_end}

{title:Description}

{pstd}
Compares the target documents with the reference documents (default: all others with a value of {opt by()}).
{cmd:chi2} (default) is the signed chi-squared statistic, {cmd:lr} the signed likelihood ratio; both use Yates'
continuity correction when an expected count is below 5. {it:logratio} is the base-2 logarithm of the ratio of relative
frequencies (a zero count counts as one half); it measures how large a difference is, which matters because in
large collections almost every difference is statistically significant. {opt mincount()} leaves out rare terms.
A value of {opt by()} may be given as its value label.

{title:Stored results}

{p 4 4 2}{cmd:r(table)}, {cmd:r(N_target)}, {cmd:r(N_reference)}, {cmd:r(N_missing)} (documents in neither group, those left out by {it:if} and {it:in} included)


{title:Examples}

{pstd}Click the commands in turn to run them.{p_end}

{p 8 12 2}{stata "tx webuse inaugural, clear":. tx webuse inaugural, clear}{p_end}
{p 8 12 2}{stata "tx dtm, name(m) stopwords(english) numbers(drop) stem replace":. tx dtm, name(m) stopwords(english) numbers(drop) stem replace}{p_end}
{p 8 12 2}{stata `"tx keyness, dtm(m) by(party) target("Democratic") reference("Republican")"':. tx keyness, dtm(m) by(party) target("Democratic") reference("Republican")}{p_end}


{title:Also see}

{pstd}
{helpb tx_view:tx view}, {helpb tx_freq:tx freq}, {helpb tx_kwic:tx kwic}, {helpb tx_find:tx find}, {helpb tx_collocations:tx collocations}, {helpb tx_stats:tx stats}, {helpb tx_summarize:tx summarize}, {helpb tx_coherence:tx coherence}; {helpb txtopical:all commands by topic}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
