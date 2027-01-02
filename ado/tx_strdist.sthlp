{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##measure:[TX-4.3] Measure}

{title:Title}

{p 4 8 2}{cmd:tx strdist} {hline 2} How different are two strings, character by character

{title:Syntax}

{p 8 16 2}{cmd:tx strdist} {it:var1 var2} {ifin}{cmd:,} {opt gen:erate(newvar)} [{it:options}]

{p 8 16 2}{cmd:tx strdist} {it:var} {ifin}{cmd:,} {opt to(string)} {opt gen:erate(newvar)} [{it:options}]

{p 8 16 2}{cmd:tx strdist} {it:var} {ifin}{cmd:,} {opt frame(name)} {opt match(var)} {opt gen:erate(newvar)} [{it:options}]

{p2colset 5 30 32 2}{...}
{p2col:{opt meth:od(name)}}default {cmd:jw}; see below{p_end}
{p2col:{opt sim:ilarity}}similarity from 0 to 1 instead of the distance{p_end}
{p2col:{opt low:er}}ignore case{p_end}
{p2col:{opt q(#)}}length of the pieces for {cmd:qgram}, {cmd:cosine}, {cmd:jaccard}; default 2{p_end}
{p2col:{opt p(#)}}{cmd:jw}: bonus for a shared start, 0 to 0.25; default 0.1{p_end}
{p2col:{opt idvar(var)}}a variable that identifies the documents, which {opt generate()} may then not overwrite (the {helpb tx_set:tx set} identifier is protected anyway){p_end}
{p2col:{opt replace}}replace variables{p_end}
{p2colreset}{...}

{title:Names in the syntax}{* txnames}

{phang}{cmd:frame(name)} is a name you choose for a new Stata frame, a second dataset in memory, that receives the results; look at it with {cmd:frame} {it:name}{cmd:: list}. Your data stay as they are. {opt replace} overwrites a frame of that name.{p_end}

{title:Description}

{pstd}
Compares two string variables, a variable with one string, or each value of a variable with all values of a variable in
another frame. In the last case the distance is to the nearest one, and {it:newvar}{cmd:_match} holds that entry: fuzzy
matching of names, titles or addresses. Every value is compared with every entry, so 10,000 by 10,000 takes a while.

{p2colset 5 20 22 2}{...}
{p2col:{cmd:lv}}Levenshtein: insertions, deletions, substitutions{p_end}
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
there is nothing to compare.

{pstd}
The distances are otherwise those of the R package {it:stringdist}. For the closeness in meaning or in words of whole documents see
{helpb tx_sim:tx sim}.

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
