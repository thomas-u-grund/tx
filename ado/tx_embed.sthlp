{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##predict:[TX-4.5] Scale, classify and predict}

{pstd}{* txweb}On the web: {browse "https://txcommands.org/reference/embed.html":this command}. Worked examples with results: {browse "https://txcommands.org/models.html":Tutorial 16, Local AI models}.{p_end}

{title:Title}

{p 4 8 2}{cmd:tx embed} {hline 2} Turn documents into vectors

{title:Syntax}

{p 8 16 2}{cmd:tx embed} [{it:textvar}] {ifin}{cmd:,} {opt mod:el(name|file)} [{opt name(vectors)} {opt gen:erate(prefix)} {opt maxl:ength(#)} {opt trunc:ation(mode)} {opt cpu} {opt replace}]

{title:Names in the syntax}{* txnames}

{phang}{cmd:name(vectors)} is a name you choose. It is not a variable or a file: later commands use it to refer to the vectors. It is kept until Stata closes ({helpb tx_save:tx save} keeps it on disk, {helpb tx_dir:tx dir} lists the names in use). For example {cmd:tx embed, model(minilm) name(v)} and then {cmd:tx sim, emb(v) frame(near)}.{p_end}

{title:Description}

{pstd}
{cmd:tx embed} turns each document into a list of numbers, a {it:vector}, that stands for its meaning. An AI model that
runs on your computer reads the text and gives the vector, of length 1. Documents with similar meaning get similar
vectors, also when they use different words. With the vectors you can look for similar documents or analyse them as
variables.

{pstd}
The text is {it:textvar}, or the text variable declared with {helpb tx_set:tx set}. At least one of {opt name()} and
{opt generate()} is needed.

{title:When to use it}

{pstd}
Use it when meaning matters more than the exact words: finding documents that say the same thing in other words, or
comparing short texts that share few words. For comparisons of word use, {helpb tx_sim:tx sim} on a word matrix of
{helpb tx_dtm:tx dtm} is quicker and needs no model. To sort documents into categories, see {helpb tx_classify:tx classify}
and {helpb tx_train:tx train}.

{title:Options}

{phang}{opt mod:el(name|file)} a model installed with {helpb tx_setup:tx setup}, or a GGUF file. Required.{p_end}

{phang}{opt name(vectors)} keep the vectors under a name, for {helpb tx_sim:tx sim}.{p_end}

{phang}{opt gen:erate(prefix)} add one variable for each dimension, {it:prefix}1, {it:prefix}2, and so on. A model can
have several hundred.{p_end}

{phang}{opt maxl:ength(#)} read at most # model tokens (pieces of words) of each document. The default is what the model
can read. Some models were trained on shorter texts than their file allows, and the file does not say so. For
all-MiniLM-L6-v2 use {cmd:maxlength(256)}, which reproduces the Python package sentence-transformers.{p_end}

{phang}{opt trunc:ation(mode)} what to do with documents longer than that: {cmd:warn} (default), {cmd:error},
{cmd:allow} or {cmd:split}; see {it:Long documents}.{p_end}

{phang}{opt cpu} do not use the graphics processor.{p_end}

{phang}{opt replace} overwrite the vectors or variables.{p_end}

{title:Long documents}

{pstd}
A model reads a limited number of tokens, often 256 or 512, a few hundred words. Of a longer document only the beginning
is used. With {cmd:truncation(warn)}, the default, a warning says how many documents were cut. With
{cmd:truncation(error)} the command stops with error 498 and saves nothing: no vectors, no variables, and an object of
that name stays as it was; the documents are still all read by the model before it stops. With {cmd:truncation(allow)}
nothing is said. {cmd:r(N_truncated)} counts the documents cut, also those cut because of {opt maxlength()}.

{pstd}
{cmd:truncation(split)} reads the whole of every document. One that is longer than the model reads is cut into pieces
that it can read, one after the other (at {opt maxlength()} tokens if given), each piece gets a vector, and the
document's vector is their average, each weighted by its number of tokens, scaled to length 1 again. A document that fits
is one piece and gets exactly the vector it gets otherwise. {cmd:r(N_split)} counts the documents read in pieces. It
takes as long as the pieces do. An average is not the same as reading the whole text at once: in a long document that
turns to many subjects each counts for its share, and the vector may be near none of them. Pieces may break in the middle
of a sentence or a word. To decide yourself where a document is divided, or to keep the parts apart, use
{helpb tx_reshape:tx reshape}.

{title:How to read the output}

{pstd}
The screen shows the number of documents, the number of dimensions and the text variable, and any warning about long
documents. A single number of a vector means nothing by itself; what counts is how close two vectors are. Measure that
with {helpb tx_sim:tx sim}.

{title:A worked example}

{pstd}
The lines under {it:Examples} need a model that you have installed under the name {it:minilm}. The first makes one vector
per document and keeps them as {it:v}. The second asks {helpb tx_sim:tx sim} for the five most similar documents of each
document, in the frame {it:near}.

{title:What commonly goes wrong}

{phang}{bf:Long documents are cut.} Read the warning. Use {cmd:truncation(split)} or {helpb tx_reshape:tx reshape}.{p_end}
{phang}{bf:The wrong language.} A model for English does poorly on other languages. The list of
{helpb tx_setup:tx setup} names the languages.{p_end}
{phang}{bf:Vectors of different models.} They cannot be compared. Embed everything with one model.{p_end}
{phang}{bf:Similar does not mean agreeing.} Two texts about the same subject with opposite views can be close.{p_end}

{title:Stored results}

{p 4 4 2}{cmd:r(N)} documents, {cmd:r(N_dim)} dimensions, {cmd:r(N_truncated)} and {cmd:r(N_split)}.


{title:Examples}

{pstd}Click a command to run it. Those that are not underlined need a file, model or package of your own.{p_end}

{p 8 12 2}{cmd:. tx embed, model(minilm) name(v)}{p_end}
{p 8 12 2}{cmd:. tx sim, emb(v) frame(near) top(5)}{p_end}


{title:Also see}

{pstd}
{helpb tx_scale:tx scale}, {helpb tx_train:tx train}, {helpb tx_predict:tx predict}, {helpb tx_setup:tx setup}, {helpb tx_classify:tx classify}, {helpb tx_explain:tx explain}, {helpb tx_finetune:tx finetune}; {helpb txtopical:all commands by topic}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
