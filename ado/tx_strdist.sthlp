{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##measure:[TX-4.3] Measure}

{pstd}{* txweb}On the web: {browse "https://txcommands.org/reference/strdist.html":this command}. Worked examples with results: {browse "https://txcommands.org/tutorial-similar-texts.html":Tutorial 11, Similar and copied texts}.{p_end}

{title:Title}

{p 4 8 2}{cmd:tx strdist} {hline 2} How different are two strings, character by character

{title:Syntax}

{p 8 16 2}{cmd:tx strdist} {it:var1 var2} {ifin}{cmd:,} {opt gen:erate(newvar)} [{it:options}]

{p 8 16 2}{cmd:tx strdist} {it:var} {ifin}{cmd:,} {opt to(string)} {opt gen:erate(newvar)} [{it:options}]

{p 8 16 2}{cmd:tx strdist} {it:var} {ifin}{cmd:,} {opt frame(name)} {opt match(var)} {opt gen:erate(newvar)} [{it:options}]

{title:Names in the syntax}{* txnames}

{phang}{cmd:frame(name)} is a name you choose for a new Stata frame, a second dataset in memory, that receives the results; look at it with {cmd:frame} {it:name}{cmd:: list}. Your data stay as they are. {opt replace} overwrites a frame of that name.{p_end}

{title:Description}

{pstd}
{cmd:tx strdist} answers the question: how different are two short texts, character by character? It is for names,
titles, codes and addresses that should be the same but are written differently. It compares two string variables
observation by observation, one variable with one string, or each value of a variable with all values of a variable in
another frame. In the last case the distance is to the nearest one, and {it:newvar}{cmd:_match} holds that entry:
fuzzy matching of names, titles or addresses.

{title:When to use it}

{pstd}
Use it to clean or link data: spelling variants of a party name, typing errors in occupations, matching a list of
firms against a register. It looks only at characters. For the closeness in words or meaning of whole documents see
{helpb tx_sim:tx sim}, for shared passages {helpb tx_reuse:tx reuse}, and to correct the spelling of words in texts see
{helpb tx_spell:tx spell}.

{title:Options}

{phang}{opt generate(newvar)} is required: the new variable with the distance or similarity.{p_end}

{phang}{opt to(string)} compares one variable with this string.{p_end}

{phang}{opt frame(name)} and {opt match(var)} compare each value with all values of {it:var} in the frame {it:name}; they
go together. The nearest entry is put in {it:newvar}{cmd:_match}; of entries equally near, the first. Give either a
second variable, or {opt to()}, or these two.{p_end}

{phang}{opt method(name)} the measure; default {cmd:jw}. See below.{p_end}

{phang}{opt similarity} gives a similarity from 0 to 1 instead of the distance, so that methods and lengths can be
compared.{p_end}

{phang}{opt lower} ignores case.{p_end}

{phang}{opt q(#)} the length of the pieces for {cmd:qgram}, {cmd:cosine} and {cmd:jaccard}; default 2.{p_end}

{phang}{opt p(#)} for {cmd:jw}: the bonus for a shared start, from 0 to 0.25; default 0.1.{p_end}

{phang}{opt idvar(var)} a variable that identifies the documents, which {opt generate()} may then not overwrite (the
{helpb tx_set:tx set} identifier is protected anyway).{p_end}

{phang}{opt replace} replaces variables.{p_end}

{title:Methods}

{p2colset 5 20 22 2}{...}
{p2col:{cmd:lv}}Levenshtein: the number of insertions, deletions and substitutions{p_end}
{p2col:{cmd:osa}}also swaps of neighbouring characters{p_end}
{p2col:{cmd:dl}}Damerau-Levenshtein: swaps also with other edits between{p_end}
{p2col:{cmd:hamming}}substitutions only; missing when the lengths differ{p_end}
{p2col:{cmd:lcs}}insertions and deletions only{p_end}
{p2col:{cmd:jw}}Jaro-Winkler, from 0 to 1; good for names{p_end}
{p2col:{cmd:qgram}}differences in the counts of pieces of {opt q()} characters{p_end}
{p2col:{cmd:cosine jaccard}}of those pieces; good for longer strings and changed word order{p_end}
{p2col:{cmd:soundex}}0 if two English names sound alike by Soundex, else 1{p_end}
{p2colreset}{...}

{pstd}
{cmd:qgram}, {cmd:cosine} and {cmd:jaccard} are missing when one of two different strings is shorter than {opt q()}:
there is nothing to compare. The edit measures and {cmd:jw} refuse very long texts.

{title:How to read the output}

{pstd}
The screen gives the number of values compared and the mean. A distance is 0 for identical strings and grows with the
difference; for {cmd:lv}, {cmd:osa}, {cmd:dl}, {cmd:hamming}, {cmd:lcs} and {cmd:qgram} it is a count with no upper
limit other than the length. With {opt similarity}, 1 means identical.

{title:A worked example}

{pstd}
The commands under {it:Examples} below use the inaugural addresses. The first compares the president's name with his
party by {cmd:lv}: this only shows how the command works on two variables, and the mean number of edits is 9.8. The
second compares each name with the misspelt {it:Washingten} and asks for a similarity by {cmd:jw}. The two Washington
speeches get 0.96, Adams 0.53 and Jefferson 0.38. Only those two are above 0.8. When matching, look at the values
just above and below your cut before you fix it.

{title:What commonly goes wrong}

{phang}{bf:Capitals and spaces.} {it:IBM} and {it:ibm} differ in every character. Use {opt lower}, and trim blanks.{p_end}
{phang}{bf:A threshold taken on trust.} No value is right for all data. Read the matches near the threshold.{p_end}
{phang}{bf:The nearest is not always a match.} With {opt frame()} every value gets a nearest entry, however far it
is. Filter on the distance.{p_end}
{phang}{bf:Large lists.} Every value is compared with every entry, so 10,000 by 10,000 takes a while.{p_end}
{phang}{bf:Word order.} {it:Smith, John} and {it:John Smith} are far apart by {cmd:lv}; use {cmd:cosine} or
{cmd:jaccard}.{p_end}

{title:Technical details}

{pstd}
The distances are those of the R package {it:stringdist}, except for the missing values of short strings described
above. Characters are Unicode characters. For {cmd:jw} the distance is (1 - Jaro similarity) times (1 - {opt p()} times
the length of the shared start, at most 4). The similarity is 1 minus the distance over its largest possible value:
the longer length for {cmd:lv}, {cmd:osa} and {cmd:dl}, the length for {cmd:hamming}, the sum of the lengths for
{cmd:lcs} and the total number of pieces for {cmd:qgram}; the other measures already lie between 0 and 1.

{title:Stored results}

{p 4 4 2}{cmd:r(N)} values compared and {cmd:r(mean)}


{title:Examples}

{pstd}Click the commands in turn to run them.{p_end}

{p 8 12 2}{stata "tx webuse inaugural, clear":. tx webuse inaugural, clear}{p_end}
{p 8 12 2}{stata "tx strdist president party, method(lv) generate(d)":. tx strdist president party, method(lv) generate(d)}{p_end}
{p 8 12 2}{stata "tx strdist president, to(Washingten) generate(s) similarity":. tx strdist president, to(Washingten) generate(s) similarity}{p_end}
{p 8 12 2}{stata "list president d s in 1/5":. list president d s in 1/5}{p_end}


{title:Also see}

{pstd}
{helpb tx_dict:tx dict}, {helpb tx_dictlearn:tx dictlearn}, {helpb tx_sentiment:tx sentiment}, {helpb tx_sim:tx sim}, {helpb tx_reuse:tx reuse}, {helpb tx_dup:tx dup}, {helpb tx_annotate:tx annotate}, {helpb tx_geocode:tx geocode}, {helpb tx_tagger:tx tagger}, {helpb tx_assoc:tx assoc}; {helpb txtopical:all commands by topic}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
