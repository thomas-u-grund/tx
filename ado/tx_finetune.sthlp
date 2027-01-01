{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##predict:[TX-2.5] Scale, classify and predict}

{title:Title}

{p 4 8 2}{cmd:tx finetune} {hline 2} Fine-tune a language model on your hand codes

{title:Syntax}

{p 8 16 2}{cmd:tx finetune} {it:classvar} {ifin}{cmd:,} {opt mod:el(name|file)} {opt sav:ing(filename)} [{it:options}]

{p2colset 5 30 32 2}{...}
{p2col:{opt mod:el(name|file)}}the model to start from: an embedding model or classifier of architecture {it:bert}{p_end}
{p2col:{opt sav:ing(filename)}}the new model, a GGUF file{p_end}
{p2col:{opt text(varname)}}the text; default the variable declared by {helpb tx set}{p_end}
{p2col:{opt val:idation(#)}}share of the documents held out, default 0.2; 0 holds none out{p_end}
{p2col:{opt cluster(varname)}}hold out whole groups, so that no group is on both sides{p_end}
{p2col:{opt bal:ance}}weight the classes so that each counts equally, however rare{p_end}
{p2col:{opt epoch:s(#)}}times through the documents; default 4{p_end}
{p2col:{opt batch(#)}}documents per step; default 16{p_end}
{p2col:{opt lr:ate(#)}}learning rate of the encoder; default 0.00005{p_end}
{p2col:{opt headr:ate(#)}}learning rate of the new layer; default 0.001{p_end}
{p2col:{opt lay:ers(#)}}change only the top # layers of the encoder; default all; 0 trains the new layer alone{p_end}
{p2col:{opt seed(#)}}default 1{p_end}
{p2col:{opt maxl:ength(#)}}read at most # model tokens of each document{p_end}
{p2col:{opt gen:erate(newvar)}}1 for the documents learnt from, 2 for those held out{p_end}
{p2col:{opt frame(name)}}loss, share right and macro F1 after every epoch{p_end}
{p2col:{opt replace}}replace the file, variable or frame{p_end}
{p2colreset}{...}

{title:Names in the syntax}{* txnames}

{phang}{cmd:frame(name)} is a name you choose for a new Stata frame, a second dataset in memory, that receives the results; look at it with {cmd:frame} {it:name}{cmd:: list}. Your data stay as they are. {opt replace} overwrites a frame of that name.{p_end}

{title:Description}

{pstd}
Learns {it:classvar}, numeric or string with 2 to 200 values, from the texts of the documents for which it is not
missing, by changing the weights of a language model: fine-tuning, as done with BERT in Python (Devlin et al. 2019),
here inside tx. A new layer for your classes is put on the encoder, and both are trained by AdamW with a warm-up and a
linearly falling rate, weight decay 0.01, dropout 0.1 before the new layer and gradients limited to length 1. The
result is a model file that {helpb tx classify} and {helpb tx explain} use; its variables are named after your value
labels. The model you start from is not changed.

{pstd}
After every epoch the held-out documents are classified, and the epoch with the lowest loss on them is kept. Held out
are a share of each class, or with {opt cluster()} whole groups (speakers, newspapers, years) drawn until the share is
reached: a model is often much worse on groups it has not seen, and only so does the figure show it.

{pstd}
{opt layers(0)} leaves the encoder as it is and trains only the new layer. That is not fine-tuning; it is there to
compare with.

{title:What to expect}

{pstd}
It runs on the processor, one document at a time; the graphics processor is not used in training. Time grows with the
documents, their length, the epochs and the size of the model: a few thousand short texts with a small model (MiniLM,
6 layers) take minutes; a model of 12 layers and 768 numbers per word takes about ten times as long. Memory stays at a
few times the size of the model. Press Break to stop; nothing is saved then.

{pstd}
The same seed gives the same result on the same computer; small differences between computers are to be expected.
Results also differ somewhat from Python's: dropout is applied only before the new layer, and in training the
activation function has its tanh form (afterwards the exact one, so the accuracy shown is that of
{helpb tx classify}).

{title:Using the codes in regressions}

{pstd}
Documents that the model learnt from, or that chose the epoch, will agree with your codes more than other documents.
{helpb tx ppi} and {helpb tx dsl} therefore refuse codes from a fine-tuned model when the hand codes that correct them
played a part in it. Keep some coded documents out with {it:if}, use {opt generate()}, and correct with those.
{helpb tx validate} on them shows how good the model is.

{title:Stored results}

{p 4 4 2}{cmd:r(N)}, {cmd:r(N_train)}, {cmd:r(N_valid)}, {cmd:r(N_truncated)}, {cmd:r(N_classes)}, {cmd:r(best_epoch)}, {cmd:r(loss)}, {cmd:r(accuracy)}, {cmd:r(f1)} (the last three for the held-out documents) and {cmd:r(file)}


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
