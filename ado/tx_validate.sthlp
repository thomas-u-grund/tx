{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##coding:[TX-4.6] Coding and validation}

{title:Title}

{p 4 8 2}{cmd:tx validate} {hline 2} Agreement of machine codes with hand codes

{title:Syntax}

{p 8 16 2}{cmd:tx validate} {it:machinevar} {it:handvar} {ifin} [{cmd:,} {opt pr:obability(varname)} {opt cont:inuous}]

{p2colset 5 30 32 2}{...}
{p2col:{opt pr:obability(varname)}}sampling probability; weights each document by its inverse. Found by itself when all documents compared were drawn by {helpb tx_gold:tx gold sample}{p_end}
{p2col:{opt cont:inuous}}for scores rather than categories{p_end}
{p2colreset}{...}

{title:Description}

{pstd}
Compares the two variables on the observations where both are present. For categories: share agreeing, Cohen's kappa, Krippendorff's alpha and macro F1, with precision, recall and F1 by category. With {opt continuous}: correlation, mean absolute error, root mean squared error, bias and alpha. Alpha is always computed without weights.

{title:Stored results}

{p 4 4 2}{cmd:r(N)}, {cmd:r(agreement)}, {cmd:r(kappa)}, {cmd:r(alpha)}, {cmd:r(macro_f1)}, {cmd:r(table)}, {cmd:r(confusion)}; with {opt continuous}: {cmd:r(corr)}, {cmd:r(mae)}, {cmd:r(rmse)}, {cmd:r(bias)}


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
