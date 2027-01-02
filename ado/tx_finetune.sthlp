{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##predict:[TX-4.5] Scale, classify and predict}

{pstd}{* txweb}On the web: {browse "https://txcommands.org/reference/finetune.html":this command}. Worked examples with results: {browse "https://txcommands.org/models.html":Tutorial 16, Local AI models}; {browse "https://txcommands.org/tutorial-local-models.html":Tutorial 17, Local AI models, step by step}.{p_end}

{title:Title}

{p 4 8 2}{cmd:tx finetune} {hline 2} Fine-tune an AI model on your hand codes

{title:Syntax}

{p 8 16 2}{cmd:tx finetune} {it:classvar} {ifin}{cmd:,} {opt mod:el(name|file)} {opt sav:ing(filename)} [{it:options}]

{title:Description}

{pstd}
{cmd:tx finetune} answers the question: can an AI model learn your categories from your hand codes? It takes a model,
changes its weights so that it fits your coded texts, and saves the result as a new model file. This is
{it:fine-tuning}, as done with BERT in Python (Devlin et al. 2019), here inside {cmd:tx}. The model you start from is
not changed. The new model is used by {helpb tx_classify:tx classify} and {helpb tx_explain:tx explain}; its variables are
named after your value labels.

{pstd}
{it:classvar} can be numeric or a string, with 2 to 200 values. Documents where it is missing are not used. At least 10
coded documents are needed, but in practice far more.

{title:When to use it}

{pstd}
Use it when you have several hundred coded documents and the words alone do not carry your categories, for example
irony, stance or tone. Try {helpb tx_train:tx train} first: it is much quicker, needs no model and is easier to explain.
If you have no codes, see {helpb tx_classify:tx classify} with {opt categories()} or {helpb tx_llm:tx llm}.

{title:Options}

{phang}{opt mod:el(name|file)} the model to start from: an embedding model or classifier of architecture {it:bert}.
Required.{p_end}

{phang}{opt sav:ing(filename)} the new model, a GGUF file; {cmd:.gguf} is added if you leave it out. It cannot be the
model you start from. Required.{p_end}

{phang}{opt text(varname)} the text; the default is the variable declared with {helpb tx_set:tx set}.{p_end}

{phang}{opt val:idation(#)} the share of the documents held out to choose the epoch, default 0.2; 0 holds none
out.{p_end}

{phang}{opt cluster(varname)} hold out whole groups (speakers, newspapers, years), so that no group is on both sides. A
model is often much worse on groups it has not seen, and only so does the figure show it. Needs {opt validation()}
above 0; documents without a value of {it:varname} are left out.{p_end}

{phang}{opt bal:ance} weight the classes so that each counts equally, however rare.{p_end}

{phang}{opt epoch:s(#)} how many times the documents are gone through; default 4.{p_end}

{phang}{opt batch(#)} documents per step; default 16.{p_end}

{phang}{opt lr:ate(#)} the learning rate of the encoder, the part taken from the starting model; default 0.00005.{p_end}

{phang}{opt headr:ate(#)} the learning rate of the new layer for your classes; default 0.001.{p_end}

{phang}{opt lay:ers(#)} change only the top # layers of the encoder; the default is all. {opt layers(0)} trains the new
layer alone. That is not fine-tuning; it is there to compare with.{p_end}

{phang}{opt seed(#)} default 1.{p_end}

{phang}{opt maxl:ength(#)} read at most # model tokens of each document.{p_end}

{phang}{opt gen:erate(newvar)} 1 for the documents learnt from, 2 for those held out. Use it if the codes are to go into
{helpb tx_ppi:tx ppi} or {helpb tx_dsl:tx dsl}.{p_end}

{phang}{opt frame(name)} loss, share right and macro F1 after every epoch.{p_end}

{phang}{opt replace} replace the file, variable or frame.{p_end}

{title:How to read the output}

{pstd}
The screen shows how many documents were learnt from and held out, and warns about cut documents. Then it names the
epoch that was kept, the one with the lowest loss on the held-out documents, with the {it:share right} and {it:macro F1}
(the average over the classes of the F1 score, which punishes missing a rare class) on them. These documents chose the
epoch, so the figures are somewhat optimistic. With {cmd:validation(0)} nothing says how good the model is.

{pstd}
In the frame of {opt frame()}, {it:train_loss} and {it:valid_loss} measure the errors on the documents learnt from and
held out; smaller is better. If {it:train_loss} falls while {it:valid_loss} rises, the model is learning the documents by
heart.

{title:What to expect}

{pstd}
It runs on the processor, one document at a time; the graphics processor is not used in training. Time grows with the
documents, their length, the epochs and the size of the model: a few thousand short texts with a small model (MiniLM, 6
layers) take minutes; a model of 12 layers and 768 numbers per word takes about ten times as long. Memory stays at a few
times the size of the model. Press Break to stop; nothing is saved then.

{pstd}
The same seed gives the same result on the same computer; small differences between computers are to be expected.
Results also differ somewhat from Python's: dropout is applied only before the new layer, and in training the activation
function has its tanh form (afterwards the exact one, so the accuracy shown is that of {helpb tx_classify:tx classify}).

{title:Using the codes in regressions}

{pstd}
Documents that the model learnt from, or that chose the epoch, will agree with your codes more than other documents.
{helpb tx_ppi:tx ppi} and {helpb tx_dsl:tx dsl} therefore refuse codes from a fine-tuned model when the hand codes that
correct them played a part in it. Keep some coded documents out with {it:if}, use {opt generate()}, and correct with
those. {helpb tx_validate:tx validate} on them shows how good the model is.

{title:A worked example}

{pstd}
The lines under {it:Examples} need a starting model installed as {it:minilm}. They load the invented customer messages,
fine-tune on the variable {it:truth}, save the model in {cmd:complaints.gguf} and note in {it:used} which documents were
learnt from and held out. The last line applies the new model. Here every message has a code; with your own data you
would keep some coded documents out for checking.

{title:What commonly goes wrong}

{phang}{bf:Too few documents or a rare class.} The model then learns little. Code more, or use {opt balance}.{p_end}
{phang}{bf:Judging on the documents learnt from.} Only documents kept out give an honest figure.{p_end}
{phang}{bf:Groups on both sides.} If texts of one speaker are both learnt from and held out, the figure is too good. Use
{opt cluster()}.{p_end}
{phang}{bf:It takes long.} Start with a small model and a small number of documents.{p_end}
{phang}{bf:Long documents.} Only the beginning is read.{p_end}

{title:Technical details}

{pstd}
A new layer for your classes is put on the encoder, and both are trained by AdamW with a warm-up and a linearly falling
rate, weight decay 0.01, dropout 0.1 before the new layer and gradients limited to length 1. Held out are a share of each
class, or with {opt cluster()} whole groups drawn until the share is reached.

{title:Stored results}

{p 4 4 2}{cmd:r(N)}, {cmd:r(N_train)}, {cmd:r(N_valid)}, {cmd:r(N_truncated)}, {cmd:r(N_classes)}, {cmd:r(best_epoch)},
{cmd:r(file)}, and with held-out documents {cmd:r(loss)}, {cmd:r(accuracy)} and {cmd:r(f1)}.


{title:Examples}

{pstd}Click a command to run it. Those that are not underlined need a file, model or package of your own.{p_end}

{p 8 12 2}{cmd:. tx webuse messages, clear}{p_end}
{p 8 12 2}{cmd:. tx finetune truth, model(minilm) saving(complaints.gguf) generate(used)}{p_end}
{p 8 12 2}{cmd:. tx classify message, model(complaints.gguf) generate(ft_)}{p_end}


{title:Also see}

{pstd}
{helpb tx_scale:tx scale}, {helpb tx_train:tx train}, {helpb tx_predict:tx predict}, {helpb tx_setup:tx setup}, {helpb tx_embed:tx embed}, {helpb tx_classify:tx classify}, {helpb tx_explain:tx explain}; {helpb txtopical:all commands by topic}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
