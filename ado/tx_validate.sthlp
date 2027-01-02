{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##coding:[TX-4.6] Coding and validation}

{pstd}{* txweb}On the web: {browse "https://txcommands.org/reference/validate.html":this command}. Worked examples with results: {browse "https://txcommands.org/tutorial-trust.html":Tutorial 19, Can the machine be trusted?}; {browse "https://txcommands.org/tutorial-classify.html":Tutorial 15, Code by hand, train a classifier}.{p_end}

{title:Title}

{p 4 8 2}{cmd:tx validate} {hline 2} Agreement of machine codes with hand codes

{title:Syntax}

{p 8 16 2}{cmd:tx validate} {it:machinevar} {it:handvar} {ifin} [{cmd:,} {opt pr:obability(varname)} {opt cont:inuous}]

{title:Description}

{pstd}
{cmd:tx validate} answers the question: how well do the machine's codes agree with yours? It compares two variables on the
observations where both are present: one from a machine ({it:machinevar}) and one coded by hand ({it:handvar}). For
categories it gives the share agreeing, Cohen's kappa, Krippendorff's alpha and macro F1, with precision, recall and F1 by
category. With {opt continuous} it compares scores instead: correlation, mean absolute error, root mean squared error,
bias and alpha.

{title:When to use it}

{pstd}
Use it every time codes from a word list, a classifier or an AI model are to be reported or used. Use it also to compare
two coders with one another. The hand codes should come from a random sample ({helpb tx_gold:tx gold sample}) and from
documents the machine did not learn from. To correct a regression for the machine's errors, use {helpb tx_dsl:tx dsl} or
{helpb tx_ppi:tx ppi}.

{title:Options}

{phang}{opt pr:obability(varname)} the probability with which each document was drawn; each is weighted by 1 over it, so
that the results refer to all documents. Values must be above 0 and at most 1. It is found by itself when all documents
compared were drawn by {cmd:tx gold sample}.{p_end}

{phang}{opt cont:inuous} for scores rather than categories.{p_end}

{title:How to read the output}

{pstd}
For categories:

{p2colset 5 26 28 2}{...}
{p2col:{it:agreement}}the share of documents with the same code{p_end}
{p2col:{it:Cohen's kappa}}agreement beyond what two coders with these shares would reach by chance: 1 is perfect, 0 no
better than chance{p_end}
{p2col:{it:Krippendorff's alpha}}a second chance-corrected measure, computed without weights{p_end}
{p2col:{it:macro F1}}the average of F1 over the categories, so that a rare category counts as much as a common one{p_end}
{p2col:{it:precision}}of the documents the machine gave a category, the share that really have it{p_end}
{p2col:{it:recall}}of the documents that really have the category, the share the machine found{p_end}
{p2col:{it:F1}}one number combining precision and recall{p_end}
{p2col:{it:n}}documents with the category by hand (weighted){p_end}
{p2colreset}{...}

{pstd}
The last table counts hand codes (rows) against machine codes (columns). With {opt continuous} the bias is the machine
minus the hand score, on average. Both variables may be numeric or strings; if one numeric variable has value labels and
the other none, the labels are used for both.

{title:A worked example}

{pstd}
The commands under {it:Examples} draw 300 of the 2,000 invented messages and "code" them with {it:truth}. The machine
here is a very simple rule: a message is a complaint if it contains {it:refund} or {it:broken}. The two agree on 60% of
the 300 messages, but kappa is only 0.13 and alpha 0.02: little better than chance. The table by category shows why. When
the rule says complaint it is right two times in three (precision 0.68), but it finds only 19% of the complaints (recall
0.19). In the confusion table, 108 complaints were coded as none. A share agreeing alone would have hidden this.

{title:What commonly goes wrong}

{phang}{bf:Agreement looks high because one category is common.} Read kappa, alpha and recall of the rare
category.{p_end}
{phang}{bf:The machine learnt from these documents.} The agreement is then too good. Use documents it did not see.{p_end}
{phang}{bf:A sample that is not random.} The results then say nothing about the other documents.{p_end}
{phang}{bf:Two codings with different labels.} Codes must mean the same in both variables.{p_end}

{title:Technical details}

{pstd}
Weights are 1 over the probability, scaled to add up to the number of documents. Kappa is (po - pe)/(1 - pe), where po is
the weighted share agreeing and pe the share expected from the two sets of totals. Alpha is Krippendorff's alpha for two
coders, nominal for categories and interval for scores; it is always computed without weights. F1 is 2 precision recall /
(precision + recall), 0 when both are 0.

{title:Stored results}

{p 4 4 2}{cmd:r(N)}, {cmd:r(agreement)}, {cmd:r(kappa)}, {cmd:r(alpha)}, {cmd:r(macro_f1)}, {cmd:r(table)},
{cmd:r(confusion)}; with {opt continuous}: {cmd:r(N)}, {cmd:r(corr)}, {cmd:r(mae)}, {cmd:r(rmse)}, {cmd:r(bias)},
{cmd:r(alpha)}.


{title:Examples}

{pstd}Click the commands in turn to run them.{p_end}

{p 8 12 2}{stata "tx webuse messages, clear":. tx webuse messages, clear}{p_end}
{p 8 12 2}{stata "tx gold sample, n(300) generate(gold) seed(1)":. tx gold sample, n(300) generate(gold) seed(1)}{p_end}
{p 8 12 2}{stata "generate hand = truth if gold":. generate hand = truth if gold}{p_end}
{p 8 12 2}{stata `"generate auto = strpos(lower(message), "refund") > 0 | strpos(lower(message), "broken") > 0"':. generate auto = strpos(lower(message), "refund") > 0 | strpos(lower(message), "broken") > 0}{p_end}
{p 8 12 2}{stata "tx validate auto hand if gold, probability(gold_p)":. tx validate auto hand if gold, probability(gold_p)}{p_end}


{title:Also see}

{pstd}
{helpb tx_gold:tx gold}, {helpb tx_llm:tx llm}, {helpb tx_ppi:tx ppi}, {helpb tx_dsl:tx dsl}; {helpb txtopical:all commands by topic}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
