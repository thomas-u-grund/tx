{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##coding:[TX-4.6] Coding and validation}

{pstd}{* txweb}On the web: {browse "https://txcommands.org/reference/ppi.html":this command}. Worked examples with results: {browse "https://txcommands.org/tutorial-trust.html":Tutorial 19, Can the machine be trusted?}.{p_end}

{title:Title}

{p 4 8 2}{cmd:tx ppi} {hline 2} Regression with machine-coded outcomes, corrected by prediction-powered inference

{title:Syntax}

{p 8 16 2}{cmd:tx ppi} {cmd:regress}|{cmd:logit} {it:yhat} [{it:xvars}] {ifin}{cmd:,} {opt gold(varname)} [{it:options}]

{title:Description}

{pstd}
{cmd:tx ppi} answers the question: what would the regression show if every document had been coded by hand? You have a
machine code for all documents and a hand code for a random sample. Regressing the machine code alone gives biased
coefficients when the machine makes errors. {cmd:tx ppi} corrects them with the hand codes, using prediction-powered
inference (PPI++). {cmd:regress} fits a linear model, {cmd:logit} a logistic one.

{pstd}
{it:yhat} is the machine code, present for all documents. The command prints the machine-only, hand-only and corrected
estimates side by side. The data are not changed. {cmd:test}, {cmd:lincom}, {cmd:margins} and {cmd:predict} work
afterwards.

{title:When to use it}

{pstd}
Use it when machine codes are the {it:outcome} of a regression and you have hand codes of a simple random sample, in which
every document had the same chance of being coded, as drawn by {helpb tx_gold:tx gold sample} without {opt by()}. If the
chances differ, use {helpb tx_dsl:tx dsl}. The hand-coded documents must be a random sample: documents chosen because they
looked hard or interesting give wrong answers. To know how good the machine codes are, use
{helpb tx_validate:tx validate}.

{title:Options}

{phang}{opt gold(varname)} the hand-coded outcome, numeric, missing where not coded. Required.{p_end}

{phang}{opt sample(varname)} 1 for the documents drawn for coding, 0 for the others. Every drawn document must have a value
of {opt gold()}. The default is explained below.{p_end}

{phang}{opt pr:obability(varname)} not accepted by {cmd:tx ppi}, which assumes a simple random sample; use
{helpb tx_dsl:tx dsl} for other designs.{p_end}

{phang}{opt lambda(#)} how much weight the machine codes get, from 0 (ignore them) to 1 (the original PPI). By default it
is chosen from the data to make the standard errors small. There is little reason to change it.{p_end}

{phang}{opt cl:uster(varname)} documents of one group, such as one speaker, may be alike; see below.{p_end}

{phang}{opt nocons:tant} no constant.{p_end}

{phang}{opt l:evel(#)} confidence level.{p_end}

{phang}{opt nocomp:are} do not print the comparison.{p_end}

{pstd}
Factor variables are allowed among {it:xvars}. For {cmd:logit}, hand codes must be 0 or 1 and machine codes between 0
and 1.

{pstd}
Without {opt sample()}, the command looks for the variable of {helpb tx_gold:tx gold sample} that marks exactly the
documents with a value of {it:gold}. If the data hold such samples but none matches, it stops. If they hold none, every
document is taken to have had the same chance of being coded, and a warning says so. That is wrong for any other design;
use {helpb tx_dsl:tx dsl} with {opt probability()} then.

{title:How to read the output}

{pstd}
The head gives the machine and hand variables, the numbers of documents and of hand-coded ones, and {it:Lambda}. The first
table holds the corrected coefficients with their standard errors, tests and confidence intervals, read like those of
{cmd:regress} or {cmd:logit}. The second compares three estimates: {it:machine only} uses the machine code for all
documents and is biased if the machine errs; {it:hand only} uses just the hand-coded documents and is sound but imprecise;
{it:corrected} combines them. If machine only differs much from the other two, the machine's errors matter.

{title:Documents of the same speaker}

{pstd}
Without {opt cluster()} every document counts as independent evidence. Documents by one speaker, author, firm or family are
usually alike, and then the intervals are too narrow, often far too narrow: in simulations with 4,000 documents from 20
speakers, nominal 95% intervals for a slope held the truth 50% to 80% of the time. {opt cluster(speaker)} computes the
variance from whole speakers and also chooses lambda with them (as Cluster-Robust PPI++, arXiv:2610.09601). A document to
be hand-coded and one that is not may belong to the same speaker; that is allowed for. For a given lambda the point
estimates do not change. The t statistics have one degree of freedom less than there are speakers with hand codes. The
columns for the machine codes and the hand codes alone are clustered too. Documents with no value of the cluster variable
are left out.

{pstd}
Coverage of 95% intervals for a slope in the same simulations (400 hand-coded, speakers drawn independently, moderate
correlation within them, linear and logit models):

{p2colset 9 24 24 2}{...}
{p2col:speakers}10         20         40         100        400{p_end}
{p2col:coverage}90-90%{space 5}92-92%{space 5}93-94%{space 5}94-95%{space 5}94-94%{p_end}
{p2colreset}{...}

{pstd}
With few speakers (below about 40, or very unequal numbers of documents) the intervals are still somewhat too narrow, and a
note says so. If whole speakers rather than documents were drawn for coding, what counts is how many speakers were coded:
with 4, 10 and 40 coded speakers (of 40, 100 and 400), coverage was 93-95%. {opt cluster()} allows for dependence within
speakers; it does not change which speakers the result is about. If the classifier behind {it:yhat} was cross-validated,
its folds are by document, not by speaker: this does not bias the corrected estimate, but the machine will look better than
on a new speaker.

{title:Machine codes from tx train}

{pstd}
If {it:yhat} comes from {helpb tx_predict:tx predict} and the classifier learnt from the hand codes themselves, it has seen
the answers on exactly the documents that are meant to correct it: a 95% confidence interval may then hold the truth only
about half of the time. The command refuses such codes. Predict the documents learnt from without themselves, with
{opt cv()} and {opt cvpredict()}:

{p 8 8 2}{cmd:. tx train hand, dtm(m) name(c) cv(10) cvpredict(cvp)}{p_end}
{p 8 8 2}{cmd:. tx predict auto, model(c) dtm(m)}{p_end}
{p 8 8 2}{cmd:. replace auto = cvp if !missing(hand)}{p_end}
{p 8 8 2}{cmd:. tx ppi regress auto x, gold(hand)}{p_end}

{pstd}
The check follows the variables made by {cmd:tx train} and {cmd:tx predict}; it cannot see a copy of the predictions made
with {cmd:generate}. The same problem arises with anything else built from the hand codes, such as a word list of
{helpb tx_dictlearn:tx dictlearn} or reference scores of {helpb tx_scale:tx scale}: build it from other documents. Codes
from a model of {helpb tx_finetune:tx finetune} are checked in the same way.

{title:A worked example}

{pstd}
The commands under {it:Examples} draw 300 of the 2,000 invented messages, take {it:truth} as their hand code, and make a
machine code with a crude rule: complaint if the message contains {it:refund} or {it:broken}. The regression asks whether
premium customers complain more, allowing for months as a customer.

{pstd}
With the machine codes alone, the coefficient of {it:premium} is -0.047 (standard error 0.013): premium customers would
complain less. With the 300 hand codes alone it is 0.086 (0.059). The corrected estimate is 0.092 (0.058), with a 95%
interval from -0.022 to 0.206. The machine's errors had turned the sign of the result and made it look precise. The weight
{it:Lambda} is 0.17: the machine codes are so poor here that they add little.

{title:What commonly goes wrong}

{phang}{bf:Hand codes not drawn at random.} The correction then fails, and no figure shows it.{p_end}
{phang}{bf:A sample with unequal chances.} Use {helpb tx_dsl:tx dsl}.{p_end}
{phang}{bf:A machine that saw the answers.} See the section on {cmd:tx train}.{p_end}
{phang}{bf:Too few hand codes.} The intervals are wide. Code more documents; a poor machine does not make up for
them.{p_end}
{phang}{bf:Documents of the same speaker.} Give {opt cluster()}.{p_end}
{phang}{bf:Errors in the explanatory variables.} The correction is for the outcome only. It does not help when a machine
code is on the right-hand side.{p_end}

{title:Technical details}

{pstd}
For the linear model the estimate is the regression of lambda times {it:yhat} on the documents without hand codes, plus the
regression of the difference {it:gold} - lambda {it:yhat} on the hand-coded ones. For the logistic model the same is done
with the logistic loss. The standard errors are robust. Follows Angelopoulos, Duchi and Zrnic (2023), arXiv:2311.01453.

{title:Stored results}

{p 4 4 2}{cmd:e(b)}, {cmd:e(V)}, {cmd:e(N)}, {cmd:e(N_gold)}, {cmd:e(lambda)}, {cmd:e(b_machine)}, {cmd:e(V_machine)},
{cmd:e(b_gold)}, {cmd:e(V_gold)}; with {opt cluster()} also {cmd:e(clustvar)}, {cmd:e(N_clust)}, {cmd:e(N_clust_gold)}
(clusters with hand codes) and {cmd:e(df_r)}; also {cmd:e(cmd)}, {cmd:e(cmdline)}, {cmd:e(model)}, {cmd:e(machine)}.


{title:Examples}

{pstd}Click the commands in turn to run them.{p_end}

{p 8 12 2}{stata "tx webuse messages, clear":. tx webuse messages, clear}{p_end}
{p 8 12 2}{stata "tx gold sample, n(300) generate(gold) seed(1)":. tx gold sample, n(300) generate(gold) seed(1)}{p_end}
{p 8 12 2}{stata "generate hand = truth if gold":. generate hand = truth if gold}{p_end}
{p 8 12 2}{stata `"generate auto = strpos(lower(message), "refund") > 0 | strpos(lower(message), "broken") > 0"':. generate auto = strpos(lower(message), "refund") > 0 | strpos(lower(message), "broken") > 0}{p_end}
{p 8 12 2}{stata "tx ppi regress auto premium months, gold(hand)":. tx ppi regress auto premium months, gold(hand)}{p_end}


{title:Also see}

{pstd}
{helpb tx_gold:tx gold}, {helpb tx_llm:tx llm}, {helpb tx_validate:tx validate}, {helpb tx_dsl:tx dsl}; {helpb txtopical:all commands by topic}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
