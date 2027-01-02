{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##vectors:[TX-4.7] Word vectors and networks}

{pstd}{* txweb}On the web: {browse "https://txcommands.org/reference/compose.html":this command}. Worked examples with results: {browse "https://txcommands.org/tutorial-vectors.html":Tutorial 20, Word vectors}.{p_end}

{title:Title}

{p 4 8 2}{cmd:tx compose} {hline 2} Word vectors put together: phrases, neighbourhoods, one-way similarity

{title:Syntax}

{p 8 16 2}{cmd:tx compose} {it:word} [{it:word} ...]{cmd:,} {opt vec:tors(frame)} [{opt meth:od(name)} {opt w:eights(# # [#])} {opt lam:bda(#)} {opt act:ivate(#)} {opt k(#)} {opt top(#)} {opt z:score(#)} {opt with(word)} {opt frame(name)} {opt replace}]

{p 8 16 2}{cmd:tx compose} {it:word} {it:word}{cmd:,} {opt vec:tors(frame)} {opt asym:metric} [{opt thres:hold(#)}]

{p 8 16 2}{cmd:tx compose} {cmd:"}{it:question}{cmd:"}{cmd:,} {opt vec:tors(frame)} {opt cho:ices("answer" "answer" ...)}

{title:Names in the syntax}{* txnames}

{phang}{cmd:frame(name)} is a name you choose for a new Stata frame, a second dataset in memory, that receives the results; look at it with {cmd:frame} {it:name}{cmd:: list}. Your data stay as they are. {opt replace} overwrites a frame of that name.{p_end}

{phang}{cmd:vectors(frame)} is the frame of word vectors made by {cmd:tx vectors, frame()}.{p_end}

{title:Description}

{pstd}
{cmd:tx compose} answers the question: what does a phrase, or a set of words, come close to? It makes one vector from
the vectors of one or more words and describes it: the closest words, its {it:length}, its {it:density} (the mean cosine
of those words: how crowded its neighbourhood is) and its {it:entropy}. With one word this is the semantic
neighbourhood density. The ways of composing are those of Mitchell and Lapata (2010), and {cmd:predication} is
Kintsch's (2001): the first word is the predicate, the second its argument.

{pstd}
{opt asymmetric} asks how far one word's meaning lies within another's, which the cosine cannot say. {opt choices()}
picks the answer whose words, added up, are closest to those of the question; unknown words are passed over.

{title:When to use it}

{pstd}
Use it when your question is about a phrase or a combination of words, or when you need the measures that the R package
{it:LSAfun} gives, such as neighbourhood density. For the neighbours of single words, {helpb tx_similar:tx similar} is
enough. For the meaning of a whole document, see {helpb tx_embed:tx embed}. Like all word vector methods it needs much
text, or vectors trained elsewhere on much text and loaded into a frame.

{title:Options}

{phang}{opt vec:tors(frame)} the word vectors, from {cmd:tx vectors, frame()}. Required.{p_end}

{phang}{opt meth:od(name)} how to put the words together: {cmd:add} (default), {cmd:weighted}, {cmd:multiply},
{cmd:combined}, {cmd:dilation}, {cmd:convolution} or {cmd:predication}. {cmd:add}, {cmd:multiply} and
{cmd:convolution} take any number of words; the others take two.{p_end}

{phang}{opt w:eights(# # [#])} for {cmd:weighted} and {cmd:combined}: the weights of the first word, of the second and,
for {cmd:combined}, of their product; default 1 1 1.{p_end}

{phang}{opt lam:bda(#)} for {cmd:dilation}: how strongly the second word is stretched in the direction of the first;
default 2.{p_end}

{phang}{opt act:ivate(#)} for {cmd:predication}: how many words nearest the first word are candidates; default 20.{p_end}

{phang}{opt k(#)} for {cmd:predication}: how many of these candidates, those nearest the second word, are added;
default 3, at most {opt activate()}.{p_end}

{phang}{opt top(#)} how many closest words to list; default 10. The words you give are not listed.{p_end}

{phang}{opt z:score(#)} count as neighbours the words whose similarity is more than # standard deviations above the
average, for example 3.5. All of them are then listed, and {opt top()} does not apply.{p_end}

{phang}{opt with(word)} also report the cosine of the composed vector with this word.{p_end}

{phang}{opt frame(name)} a frame that receives the composed vector, with variables {it:dimension} and {it:value}.{p_end}

{phang}{opt replace} overwrites that frame.{p_end}

{phang}{opt asym:metric} compare two words in one direction: how far the first lies within the second.{p_end}

{phang}{opt thres:hold(#)} with {opt asymmetric}, a dimension counts when its value is above #; default 0.{p_end}

{phang}{opt cho:ices("answer" "answer" ...)} compare a question with several answers, each in quotes.{p_end}

{title:How to read the output}

{pstd}
The first line names the words and the method; {cmd:predication} also shows the neighbours it added. Then come:

{p2colset 5 22 24 2}{...}
{p2col:{it:length}}the length of the composed vector{p_end}
{p2col:{it:density}}the mean cosine of the closest words. High: many words lie close by{p_end}
{p2col:{it:entropy}}how the positive values of the vector are spread, computed as {it:LSAfun} does{p_end}
{p2col:{it:closest words}}each word with its cosine{p_end}
{p2colreset}{...}

{pstd}
With {opt asymmetric} the screen shows six numbers: {it:cosine} (the same in both directions), {it:weedsprec},
{it:cosweeds}, {it:clarkede}, {it:invcl} and {it:kintsch}. A higher value says that more of the first word is covered by
the second. With {opt choices()} it shows the similarity of every answer; the best is in {cmd:r(best)}.

{title:A worked example}

{pstd}
The commands under {it:Examples} use vectors from the inaugural addresses. Adding {it:american} and {it:people} gives a
vector of length 0.76 with density 0.80. Its closest words are {it:dedicated}, {it:avail}, {it:read} and {it:master},
all with a cosine of about 0.80: the differences are in the third decimal, so their order means little.

{pstd}
With {cmd:method(predication)}, three words come along, {it:hearts}, {it:hands} and {it:degree}. Now {it:hearts} leads
with 0.84, and the next words follow at 0.76.

{pstd}
The last command compares {it:liberty} with {it:freedom} in one direction ({it:cosine} 0.25, {it:weedsprec} 0.59,
{it:clarkede} 0.41). It shows what the output looks like, but do not interpret these numbers: the asymmetric measures
are made for vectors without negative values, and those of {cmd:tx vectors} have them. All of this rests on 60 speeches,
too little text for word vectors.

{title:What commonly goes wrong}

{phang}{bf:Reading close numbers as a ranking.} When many words have nearly the same cosine, their order is
chance.{p_end}
{phang}{bf:Asymmetric measures on the wrong vectors.} With negative values, as in the frames of
{helpb tx_vectors:tx vectors}, they have no clear meaning. Use vectors made of counts or association weights.{p_end}
{phang}{bf:not among the words.} One of the words has no vector, perhaps because it is rare or a stop word.{p_end}
{phang}{bf:Word order.} {cmd:add} ignores the order of the words; {cmd:predication} does not, and the first word is the
predicate.{p_end}

{title:Technical details}

{pstd}
With u the vector of the first word and v that of the second: {cmd:add} sums the vectors; {cmd:weighted} is a u + b v;
{cmd:multiply} multiplies dimension by dimension; {cmd:combined} is a u + b v + c times that product;
{cmd:dilation} is (u'u) v + (lambda - 1) (u'v) u; {cmd:convolution} is the circular convolution; {cmd:predication}
adds u, v and the {opt k()} chosen neighbours. The entropy is the log of the number of dimensions less the sum of
x log x over the positive values x.

{pstd}
For {opt asymmetric}, only values above {opt threshold()} count. {it:weedsprec} is the share of the first word's weight
in dimensions that the second word has too. {it:clarkede} is the share of the first word's weight that the second has
too, taking in each dimension the smaller of the two. {it:invcl} is the square root of that share times one minus the
same share the other way round (Lenci and Benotto 2012). {it:cosweeds} is the square root of {it:weedsprec} times the
cosine. {it:kintsch} measures by the length of the vectors.

{pstd}
These are measures of the R package {it:LSAfun}, with the same results on the same vectors, with these exceptions:
{it:invcl} is computed as published, with the reverse inclusion in the second factor; {it:cosweeds} here is the formula
of its help, which the package's function does not return; and its {it:entropy} leaves out more than the negative
components. {it:conSIM}, whose formula the package does not give, is not offered.

{title:Stored results}

{p 4 4 2}{cmd:r(length)}, {cmd:r(density)}, {cmd:r(entropy)}, {cmd:r(proximity)}, {cmd:r(size)}, {cmd:r(neighbors)},
{cmd:r(similarity)}, {cmd:r(vector)}, with {cmd:method(predication)} {cmd:r(taken)}; with {opt asymmetric} the six
measures; with {opt choices()} {cmd:r(best)} and {cmd:r(similarity_1)}, ...


{title:Examples}

{pstd}Click the commands in turn to run them.{p_end}

{p 8 12 2}{stata "tx webuse inaugural, clear":. tx webuse inaugural, clear}{p_end}
{p 8 12 2}{stata "tx token, name(w) stopwords(english) replace":. tx token, name(w) stopwords(english) replace}{p_end}
{p 8 12 2}{stata "tx vectors, tokens(w) frame(v) replace":. tx vectors, tokens(w) frame(v) replace}{p_end}
{p 8 12 2}{stata "tx compose american people, vectors(v)":. tx compose american people, vectors(v)}{p_end}
{p 8 12 2}{stata "tx compose american people, vectors(v) method(predication)":. tx compose american people, vectors(v) method(predication)}{p_end}


{title:Also see}

{pstd}
{helpb tx_vectors:tx vectors}, {helpb tx_similar:tx similar}, {helpb tx_analogy:tx analogy}, {helpb tx_embedreg:tx embedreg}, {helpb tx_network:tx network}, {helpb tx_blockmodel:tx blockmodel}, {helpb tx_discourse:tx discourse}; {helpb txtopical:all commands by topic}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
