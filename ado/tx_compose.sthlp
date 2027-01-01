{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##vectors:[TX-2.6] Word vectors and networks}

{title:Title}

{p 4 8 2}{cmd:tx compose} {hline 2} Word vectors put together: phrases, neighbourhoods, one-way similarity

{title:Syntax}

{p 8 16 2}{cmd:tx compose} {it:word} [{it:word} ...]{cmd:,} {opt vec:tors(frame)} [{opt meth:od(name)} {opt w:eights(# # [#])} {opt lam:bda(#)} {opt act:ivate(#)} {opt k(#)} {opt top(#)} {opt z:score(#)} {opt with(word)} {opt frame(name)} {opt replace}]

{p 8 16 2}{cmd:tx compose} {it:word} {it:word}{cmd:,} {opt vec:tors(frame)} {opt asym:metric} [{opt thres:hold(#)}]

{p 8 16 2}{cmd:tx compose} {cmd:"}{it:question}{cmd:"}{cmd:,} {opt vec:tors(frame)} {opt cho:ices("answer" "answer" ...)}

{p2colset 5 30 32 2}{...}
{p2col:{opt vec:tors(frame)}}the word vectors, from {cmd:tx vectors, frame()}{p_end}
{p2col:{opt meth:od(name)}}{cmd:add} (default), {cmd:weighted}, {cmd:multiply}, {cmd:combined}, {cmd:dilation},
{cmd:convolution} or {cmd:predication}{p_end}
{p2col:{opt w:eights(# # [#])}}for {cmd:weighted} and {cmd:combined}; default 1 1 1{p_end}
{p2col:{opt lam:bda(#)}}for {cmd:dilation}; default 2{p_end}
{p2col:{opt act:ivate(#)} {opt k(#)}}for {cmd:predication}: of the {it:activate} words nearest the first (default 20),
the {it:k} nearest the second come along (default 3){p_end}
{p2col:{opt top(#)}}closest words listed; default 10{p_end}
{p2col:{opt z:score(#)}}neighbours are the words whose similarity is more than # standard deviations above the average,
for example 3.5{p_end}
{p2col:{opt with(word)}}also report the cosine with this word{p_end}
{p2col:{opt frame(name)}}frame with the composed vector{p_end}
{p2colreset}{...}

{title:Names in the syntax}{* txnames}

{phang}{cmd:frame(name)} is a name you choose for a new Stata frame, a second dataset in memory, that receives the results; look at it with {cmd:frame} {it:name}{cmd:: list}. Your data stay as they are. {opt replace} overwrites a frame of that name.{p_end}

{phang}{cmd:vectors(frame)} is the frame of word vectors made by {cmd:tx vectors, frame()}.{p_end}

{title:Description}

{pstd}
Makes one vector from the vectors of one or more words and describes it: the closest words, its {it:length}, its
{it:density} (the mean cosine of those words: how crowded its neighbourhood is) and its {it:entropy}. With one word
this is the semantic neighbourhood density. The ways of composing are those of Mitchell and Lapata (2010), and
{cmd:predication} is Kintsch's (2001): the first word is the predicate, the second its argument.

{pstd}
{opt asymmetric} asks how far one word's meaning lies within another's, which the cosine cannot say: {it:weedsprec},
{it:cosweeds}, {it:clarkede} and {it:invcl} (dimensions count when above {opt threshold()}) and Kintsch's measure by
vector length. {it:clarkede} of the first word in the second is the share of the first word's weight that the second has
too; {it:invcl} is the square root of that share times one minus the same share the other way round (Lenci and Benotto
2012). These measures are made for vectors without negative values, such as counts or association weights of word
pairs; on vectors with negative values, as those of {helpb tx vectors}, they have no clear meaning. {opt choices()} picks the answer whose words, added up, are closest to those of the question; unknown
words are passed over.

{pstd}
These are measures of the R package {it:LSAfun}, with the same results on the same vectors, with these exceptions:
{it:invcl} is computed as published, with the reverse inclusion in the second factor; {it:cosweeds} here is the formula of its help, the square root of {it:weedsprec} times the cosine, which the package's
function does not return; and its {it:entropy} leaves out more than the negative components. {it:conSIM}, whose formula
the package does not give, is not offered.

{title:Stored results}

{p 4 4 2}{cmd:r(length)}, {cmd:r(density)}, {cmd:r(entropy)}, {cmd:r(proximity)}, {cmd:r(size)}, {cmd:r(neighbors)},
{cmd:r(similarity)}, {cmd:r(vector)}, with {cmd:method(predication)} {cmd:r(taken)}; with {opt asymmetric} the six measures; with {opt choices()} {cmd:r(best)} and
{cmd:r(similarity_1)}, ...


{title:Examples}

{pstd}Click the commands in turn to run them.{p_end}

{p 8 12 2}{stata "tx webuse inaugural, clear":. tx webuse inaugural, clear}{p_end}
{p 8 12 2}{stata "tx token, name(w) stopwords(english) replace":. tx token, name(w) stopwords(english) replace}{p_end}
{p 8 12 2}{stata "tx vectors, tokens(w) frame(v) replace":. tx vectors, tokens(w) frame(v) replace}{p_end}
{p 8 12 2}{stata "tx compose american people, vectors(v)":. tx compose american people, vectors(v)}{p_end}
{p 8 12 2}{stata "tx compose american people, vectors(v) method(predication)":. tx compose american people, vectors(v) method(predication)}{p_end}
{p 8 12 2}{stata "tx compose liberty freedom, vectors(v) asymmetric":. tx compose liberty freedom, vectors(v) asymmetric}{p_end}


{title:Also see}

{pstd}
{helpb tx_vectors:tx vectors}, {helpb tx_similar:tx similar}, {helpb tx_analogy:tx analogy}, {helpb tx_embedreg:tx embedreg}, {helpb tx_network:tx network}, {helpb tx_blockmodel:tx blockmodel}, {helpb tx_discourse:tx discourse}; {helpb txtopical:all commands by topic}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
