{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##predict:[TX-2.5] Scale, classify and predict}

{title:Title}

{p 4 8 2}{cmd:tx embed} {hline 2} Turn documents into vectors

{title:Syntax}

{p 8 16 2}{cmd:tx embed} [{it:textvar}] {ifin}{cmd:,} {opt mod:el(name|file)} [{opt name(vectors)} {opt gen:erate(prefix)} {opt maxl:ength(#)} {opt trunc:ation(mode)} {opt cpu} {opt replace}]

{p2colset 5 30 32 2}{...}
{p2col:{opt name(vectors)}}keep the vectors as an object, for {helpb tx sim}{p_end}
{p2col:{opt gen:erate(prefix)}}add one variable for each dimension{p_end}
{p2col:{opt mod:el(name|file)}}a model installed with {helpb tx setup}, or a GGUF file{p_end}
{p2col:{opt maxl:ength(#)}}read at most # model tokens of each document; the default is what the model can read{p_end}
{p2col:{opt trunc:ation(mode)}}what to do when documents are longer than that: {cmd:warn} (default), {cmd:error}, {cmd:allow} or {cmd:split}; see below{p_end}
{p2col:{opt cpu}}do not use the graphics processor{p_end}
{p2colreset}{...}

{title:Names in the syntax}{* txnames}

{phang}{cmd:name(vectors)} is a name you choose. It is not a variable or a file: later commands use it to refer to the vectors. It is kept until Stata closes ({helpb tx_save:tx save} keeps it on disk, {helpb tx_dir:tx dir} lists the names in use). For example {cmd:tx embed, model(minilm) name(v)} and then {cmd:tx sim, emb(v) frame(near)}.{p_end}

{title:Description}

{pstd}
Each document gets one vector of unit length from an encoder model that runs on this computer. Documents with similar meaning have similar vectors. At least one of {opt name()} and {opt generate()} is needed.

{pstd}
Some models were trained on shorter texts than their file allows, and the file does not say so. For
all-MiniLM-L6-v2 use {cmd:maxlength(256)}, which reproduces the Python package sentence-transformers.

{title:Long documents}

{pstd}
A model reads a limited number of tokens (pieces of words), often 256 or 512, a few hundred words. Of a longer
document only the beginning is used. With {cmd:truncation(warn)}, the default, a warning says how many documents were
cut. With {cmd:truncation(error)} the command stops with error 498 and saves nothing: no vectors, no variables, and an object of that name stays as it was; the documents are still all read by the
model before it stops. With {cmd:truncation(allow)} nothing is said. {cmd:r(N_truncated)} counts the documents cut,
also those cut because of {opt maxlength()}.

{pstd}
{cmd:truncation(split)} reads the whole of every document. One that is longer than the model reads is cut into pieces
that it can read, one after the other (at {opt maxlength()} tokens if given), each piece gets a vector, and the
document's vector is their average, each weighted by its number of tokens, scaled to length 1 again. A document that
fits is one piece and gets exactly the vector it gets otherwise. {cmd:r(N_split)} counts the documents read in
pieces. It takes as long as the pieces do. An average is not the same as reading the whole text at once: in a long
document that turns to many subjects each counts for its share, and the vector may be near none of them. Pieces may
break in the middle of a sentence or a word. To decide yourself where a document is divided, or to keep the parts
apart, use {helpb tx reshape}.

{title:Stored results}

{p 4 4 2}{cmd:r(N)}, {cmd:r(N_dim)}, {cmd:r(N_truncated)} and {cmd:r(N_split)}


{title:Examples}

{pstd}Click a command to run it. Those that are not underlined need a file, model or package of your own.{p_end}

{p 8 12 2}{cmd:. tx embed, model(minilm) name(v)}{p_end}
{p 8 12 2}{cmd:. tx sim, emb(v) frame(near) top(5)}{p_end}


{title:Also see}

{pstd}
{helpb tx_scale:tx scale}, {helpb tx_train:tx train}, {helpb tx_predict:tx predict}, {helpb tx_setup:tx setup}, {helpb tx_classify:tx classify}, {helpb tx_explain:tx explain}, {helpb tx_finetune:tx finetune}; {helpb txtopical:all commands by topic}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
