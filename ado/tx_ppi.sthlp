{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##coding:[TX-4.6] Coding and validation}

{title:Title}

{p 4 8 2}{cmd:tx ppi} {hline 2} Regression with machine-coded outcomes, corrected by prediction-powered inference

{title:Syntax}

{p 8 16 2}{cmd:tx ppi} {cmd:regress}|{cmd:logit} {it:yhat} [{it:xvars}] {ifin}{cmd:,} {opt gold(varname)} [{it:options}]

{p2colset 5 30 32 2}{...}
{p2col:{opt gold(varname)}}hand-coded outcome, missing where not coded{p_end}
{p2col:{opt sample(varname)}}1 for documents drawn for coding; default: see below{p_end}
{p2col:{opt pr:obability(varname)}}sampling probability; default: the one stored by {helpb tx gold}{p_end}
{p2col:{opt lambda(#)}}weight on the machine codes; default is chosen from the data; 1 is the original PPI{p_end}
{p2col:{opt cl:uster(varname)}}documents of one group, such as one speaker, may be alike; see below{p_end}
{p2col:{opt nocons:tant}}no constant{p_end}
{p2col:{opt l:evel(#)}}confidence level{p_end}
{p2col:{opt nocomp:are}}do not print the comparison{p_end}
{p2colreset}{...}

{title:Description}

{pstd}
Prediction-powered inference (PPI++).

{pstd}
{it:yhat} is the machine code, present for all documents. Regressing it alone gives biased coefficients when the machine makes errors; this command corrects them with the hand codes of a random sample. It prints the machine-only, hand-only and corrected estimates side by side. The data are not changed. {cmd:test}, {cmd:lincom}, {cmd:margins} and {cmd:predict} work afterwards.

{pstd}
The hand-coded documents must be a random sample with known probabilities, as drawn by {helpb tx gold}. Documents chosen because they looked hard or interesting give wrong answers.

{pstd}
Without {opt sample()} and {opt probability()}, the command looks for the variable of {helpb tx gold:tx gold sample} that marks
exactly the documents with a value of {it:gold}, and uses its probabilities. If the data hold such samples but none
matches, it stops. If they hold none, every document is taken to have had the same chance of being coded (a simple
random sample); that is wrong for any other design, so give {opt probability()} then. A warning says so.

{title:Documents of the same speaker}

{pstd}
Without {opt cluster()} every document counts as independent evidence. Documents by one speaker, author, firm or family are
usually alike, and then the intervals are too narrow, often far too narrow: in simulations with 4,000 documents from 20
speakers, nominal 95% intervals for a slope held the truth 50% to 80% of the time. {opt cluster(speaker)} computes the variance from whole speakers
and also chooses lambda with them (as Cluster-Robust PPI++, arXiv:2610.09601). A document to be hand-coded and one
that is not may belong to the same speaker; that is allowed for.
For a given lambda the point estimates do not change. The t statistics have one degree of freedom less than there are speakers with hand codes. The columns for the machine codes and
the hand codes alone are clustered too. Documents with no value of the cluster variable are left out.

{pstd}
Coverage of 95% intervals for a slope in the same simulations (400 hand-coded, speakers drawn independently, moderate
correlation within them, linear and logit models):

{p2colset 9 24 24 2}{...}
{p2col:speakers}10         20         40         100        400{p_end}
{p2col:coverage}90-90%{space 5}92-92%{space 5}93-94%{space 5}94-95%{space 5}94-94%{p_end}
{p2colreset}{...}

{pstd}
With few speakers (below about 40, or very unequal numbers of documents) the intervals are still somewhat too narrow,
and a note says so. If whole speakers rather than documents were drawn for coding, what counts is how many speakers were coded:
with 4, 10 and 40 coded speakers (of 40, 100 and 400), coverage was 93-95%.
{opt cluster()} allows for dependence within speakers; it does not change which speakers the result is about. If the
classifier behind {it:yhat} was cross-validated, its folds are by document, not by speaker: this does not bias the
corrected estimate, but the machine will look better than on a new speaker.

{title:Machine codes from tx train}

{pstd}
If {it:yhat} comes from {helpb tx predict} and the classifier learnt from the hand codes themselves, it has seen the answers
on exactly the documents that are meant to correct it: a 95% confidence interval may then hold the truth only about half of
the time. The command refuses such codes. Predict the documents learnt from without themselves, with {opt cv()} and
{opt cvpredict()}:

{p 8 8 2}{cmd:. tx train hand, dtm(m) name(c) cv(10) cvpredict(cvp)}{p_end}
{p 8 8 2}{cmd:. tx predict auto, model(c) dtm(m)}{p_end}
{p 8 8 2}{cmd:. replace auto = cvp if !missing(hand)}{p_end}
{p 8 8 2}{cmd:. tx ppi regress auto x, gold(hand)}{p_end}

{pstd}
The check follows the variables made by {cmd:tx train} and {cmd:tx predict}; it cannot see a copy of the predictions made
with {cmd:generate}. The same problem arises with anything else built from the hand codes, such as a word list of
{helpb tx dictlearn} or references of {helpb tx scale:tx scale wordscores}: build it from other documents.

{pstd}
All documents must have the same probability of being coded; use {helpb tx dsl} otherwise. Follows Angelopoulos, Duchi and Zrnic (2023), arXiv:2311.01453.

{title:Stored results}

{p 4 4 2}{cmd:e(b)}, {cmd:e(V)}, {cmd:e(N)}, {cmd:e(N_gold)}, {cmd:e(b_machine)}, {cmd:e(V_machine)}, {cmd:e(b_gold)}, {cmd:e(V_gold)}; with {opt cluster()} also {cmd:e(clustvar)}, {cmd:e(N_clust)}, {cmd:e(N_clust_gold)} (clusters with hand codes) and {cmd:e(df_r)}, {cmd:e(lambda)}; also {cmd:e(cmd)}, {cmd:e(cmdline)}, {cmd:e(model)}, {cmd:e(machine)}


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
