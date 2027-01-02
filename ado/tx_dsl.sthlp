{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##coding:[TX-4.6] Coding and validation}

{pstd}{* txweb}On the web: {browse "https://txcommands.org/reference/dsl.html":this command}. Worked examples with results: {browse "https://txcommands.org/tutorial-trust.html":Tutorial 19, Can the machine be trusted?}; {browse "https://txcommands.org/workflows.html":Tutorial 23, Workflows, start to finish}.{p_end}

{title:Title}

{p 4 8 2}{cmd:tx dsl} {hline 2} Regression with machine-coded outcomes, corrected by design-based supervised learning

{title:Syntax}

{p 8 16 2}{cmd:tx dsl} {cmd:regress}|{cmd:logit} {it:yhat} [{it:xvars}] {ifin}{cmd:,} {opt gold(varname)} [{it:options}]

{title:Description}

{pstd}
{cmd:tx dsl} answers the question: what would the regression show if every document had been coded by hand? You have a
machine code for all documents and a hand code for a random sample. Regressing the machine code alone gives biased
coefficients when the machine makes errors. {cmd:tx dsl} corrects them with the hand codes, by design-based supervised
learning. {cmd:regress} fits a linear model, {cmd:logit} a logistic one.

{pstd}
{it:yhat} is the machine code, present for all documents. The command prints the machine-only, hand-only and corrected
estimates side by side. The data are not changed. {cmd:test}, {cmd:lincom}, {cmd:margins} and {cmd:predict} work
afterwards.

{title:When to use it}

{pstd}
Use it when machine codes are the {it:outcome} of a regression and you have hand codes of a random sample with known
probabilities, which may differ between documents, for example a sample drawn with {cmd:tx gold sample, by()}. With a
simple random sample, {helpb tx_ppi:tx ppi} is an alternative and can be more precise when the machine is poor, because it
chooses how much weight the machine codes get. The hand-coded documents must be a random sample: documents chosen because
they looked hard or interesting give wrong answers.

{title:Options}

{phang}{opt gold(varname)} the hand-coded outcome, numeric, missing where not coded. Required.{p_end}

{phang}{opt sample(varname)} 1 for the documents drawn for coding, 0 for the others. Every drawn document must have a value
of {opt gold()}. The default is explained below.{p_end}

{phang}{opt pr:obability(varname)} the probability with which each document was to be hand-coded, above 0 and at most 1,
for every document. The default is the one stored by {helpb tx_gold:tx gold sample}.{p_end}

{phang}{opt cl:uster(varname)} documents of one group, such as one speaker, may be alike; see below.{p_end}

{phang}{opt nocons:tant} no constant.{p_end}

{phang}{opt l:evel(#)} confidence level.{p_end}

{phang}{opt nocomp:are} do not print the comparison.{p_end}

{pstd}
Factor variables are allowed among {it:xvars}. For {cmd:logit}, hand codes must be 0 or 1 and machine codes between 0
and 1.

{pstd}
Without {opt sample()} and {opt probability()}, the command looks for the variable of {helpb tx_gold:tx gold sample} that
marks exactly the documents with a value of {it:gold}, and uses its probabilities. If the data hold such samples but none
matches, it stops. If they hold none, every document is taken to have had the same chance of being coded (a simple random
sample); that is wrong for any other design, so give {opt probability()} then. A warning says so.

{title:How to read the output}

{pstd}
The head gives the machine and hand variables and the numbers of documents and of hand-coded ones. The first table holds the
corrected coefficients with their standard errors, tests and confidence intervals, read like those of {cmd:regress} or
{cmd:logit}. The second compares three estimates: {it:machine only} uses the machine code for all documents and is biased
if the machine errs; {it:hand only} uses just the hand-coded documents, weighted by 1 over their probability;
{it:corrected} combines both.

{title:Documents of the same speaker}

{pstd}
Without {opt cluster()} every document counts as independent evidence. Documents by one speaker, author, firm or family are
usually alike, and then the intervals are too narrow, often far too narrow: in simulations with 4,000 documents from 20
speakers, nominal 95% intervals for a slope held the truth 50% to 80% of the time. {opt cluster(speaker)} computes the
variance from whole speakers (the cluster-robust sandwich of the design-based pseudo-outcome). The point estimates do not
change. The t statistics have one degree of freedom less than there are speakers. The columns for the machine codes and the
hand codes alone are clustered too. Documents with no value of the cluster variable are left out.

{pstd}
Coverage of 95% intervals for a slope in the same simulations (400 hand-coded, speakers drawn independently, moderate
correlation within them, linear and logit models):

{p2colset 9 24 24 2}{...}
{p2col:speakers}10         20         40         100        400{p_end}
{p2col:coverage}92-93%{space 5}92-94%{space 5}94-95%{space 5}95-96%{space 5}94-96%{p_end}
{p2colreset}{...}

{pstd}
With few speakers (below about 40, or very unequal numbers of documents) the intervals are still somewhat too narrow, and a
note says so. If whole speakers rather than documents were drawn for coding (give {opt probability()}), coverage was 89-95%
with 4 coded speakers out of 40, 92-95% with 10 out of 100, and 95% with 40 out of 400. {opt cluster()} allows for
dependence within speakers; it does not change which speakers the result is about. If the classifier behind {it:yhat} was
cross-validated, its folds are by document, not by speaker: this does not bias the corrected estimate, but the machine will
look better than on a new speaker.

{title:Machine codes from tx train}

{pstd}
If {it:yhat} comes from {helpb tx_predict:tx predict} and the classifier learnt from the hand codes themselves, it has seen
the answers on exactly the documents that are meant to correct it: a 95% confidence interval may then hold the truth only
about half of the time. The command refuses such codes. Predict the documents learnt from without themselves, with
{opt cv()} and {opt cvpredict()}:

{p 8 8 2}{cmd:. tx train hand, dtm(m) name(c) cv(10) cvpredict(cvp)}{p_end}
{p 8 8 2}{cmd:. tx predict auto, model(c) dtm(m)}{p_end}
{p 8 8 2}{cmd:. replace auto = cvp if !missing(hand)}{p_end}
{p 8 8 2}{cmd:. tx dsl regress auto x, gold(hand)}{p_end}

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
complain less. With the 300 hand codes alone it is 0.086 (0.059). The corrected estimate is 0.086 (0.074), so the sign
turns, and the interval includes zero. Its standard error is larger than that of the hand codes alone: with a rule this
poor, the machine codes add noise rather than information. {helpb tx_ppi:tx ppi}, which can give them little weight, has a
standard error of 0.058 on the same data.

{title:What commonly goes wrong}

{phang}{bf:Hand codes not drawn at random.} The correction then fails, and no figure shows it.{p_end}
{phang}{bf:Unknown or wrong probabilities.} Give {opt probability()} if the sample was not drawn with
{cmd:tx gold sample}.{p_end}
{phang}{bf:A machine that saw the answers.} See the section on {cmd:tx train}.{p_end}
{phang}{bf:A poor machine.} The estimate stays sound but the intervals can be wide.{p_end}
{phang}{bf:Documents of the same speaker.} Give {opt cluster()}.{p_end}
{phang}{bf:Errors in the explanatory variables.} The correction is for the outcome only.{p_end}

{title:Technical details}

{pstd}
For each document a new outcome is formed: the machine code, plus, for the hand-coded ones, the difference between hand and
machine code divided by the probability of being coded. Its expected value equals that of the hand code whatever the machine
does. The regression is run on this outcome with robust standard errors. Follows Egami, Hinck, Stewart and Wei (2023),
arXiv:2306.04746, without cross-fitting of a second prediction model.

{title:Stored results}

{p 4 4 2}{cmd:e(b)}, {cmd:e(V)}, {cmd:e(N)}, {cmd:e(N_gold)}, {cmd:e(b_machine)}, {cmd:e(V_machine)}, {cmd:e(b_gold)},
{cmd:e(V_gold)}; with {opt cluster()} also {cmd:e(clustvar)}, {cmd:e(N_clust)}, {cmd:e(N_clust_gold)} (clusters with hand
codes) and {cmd:e(df_r)}; also {cmd:e(cmd)}, {cmd:e(cmdline)}, {cmd:e(model)}, {cmd:e(machine)}.


{title:Examples}

{pstd}Click the commands in turn to run them.{p_end}

{p 8 12 2}{stata "tx webuse messages, clear":. tx webuse messages, clear}{p_end}
{p 8 12 2}{stata "tx gold sample, n(300) generate(gold) seed(1)":. tx gold sample, n(300) generate(gold) seed(1)}{p_end}
{p 8 12 2}{stata "generate hand = truth if gold":. generate hand = truth if gold}{p_end}
{p 8 12 2}{stata `"generate auto = strpos(lower(message), "refund") > 0 | strpos(lower(message), "broken") > 0"':. generate auto = strpos(lower(message), "refund") > 0 | strpos(lower(message), "broken") > 0}{p_end}
{p 8 12 2}{stata "tx dsl regress auto premium months, gold(hand)":. tx dsl regress auto premium months, gold(hand)}{p_end}


{title:Also see}

{pstd}
{helpb tx_gold:tx gold}, {helpb tx_llm:tx llm}, {helpb tx_validate:tx validate}, {helpb tx_ppi:tx ppi}; {helpb txtopical:all commands by topic}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
