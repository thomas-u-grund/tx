{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##coding:[TX-2.8] Coding and validation}

{title:Title}

{p 4 8 2}{cmd:tx llm code} {hline 2} Code documents with a language model

{title:Syntax}

{p 8 16 2}{cmd:tx llm extract} [{it:textvar}] {ifin}{cmd:,} {opt prov:ider(name)} {opt mod:el(id)} {opt code:book(filename)} {opt field:s(list)} {opt gen:erate(prefix)} [{it:options}]

{p 8 16 2}{cmd:tx llm extract} [{it:textvar}] {ifin}{cmd:,} {opt prov:ider(name)} {opt mod:el(id)} {opt code:book(filename)} {opt field:s(list)} {opt many} {opt frame(name)} [{it:options}]

{p 8 16 2}{cmd:tx llm code} [{it:textvar}] {ifin}{cmd:,} {opt prov:ider(name)} {opt mod:el(id)} {opt code:book(filename)} {opt cat:egories(words)} {opt gen:erate(newvar)} [{it:options}]

{p2colset 5 30 32 2}{...}
{p2col:{opt prov:ider(name)}}{cmd:anthropic}, {cmd:openai} (also compatible servers), {cmd:huggingface} or {cmd:ollama}{p_end}
{p2col:{opt mod:el(id)}}the model, as the provider names it{p_end}
{p2col:{opt code:book(filename)}}a text file that describes the categories and how to decide{p_end}
{p2col:{opt cat:egories(words)}}the codes the model may give{p_end}
{p2col:{opt gen:erate(newvar)}}the codes, numbered in the order of {opt categories()} with value labels{p_end}
{p2col:{opt dry:run}}send nothing; report what would be sent{p_end}
{p2col:{opt cache(filename)}}keep every answer in this file and never ask twice{p_end}
{p2col:{opt keyf:ile(filename)}}read the API key from a file{p_end}
{p2col:{opt keye:nv(name)}}read it from this environment variable{p_end}
{p2col:{opt base:url(url)}}another server address{p_end}
{p2col:{opt eff:ort(level)}}how much a reasoning model may think{p_end}
{p2col:{opt maxt:okens(#)}}limit on the length of an answer{p_end}
{p2col:{opt par:allel(#)}}requests at once; default 4{p_end}
{p2col:{opt ret:ries(#)}}retries of a request that fails for a passing reason; default 5{p_end}
{p2col:{opt time:out(#)}}seconds to wait for one answer; default 600{p_end}
{p2col:{opt context:length(#)}}ollama: tokens the model may read; set from the longest document by default{p_end}
{p2col:{opt nofall:back}}anthropic: no other model may answer what this one refuses{p_end}
{p2col:{opt replace}}replace {it:newvar}{p_end}
{p2colreset}{...}

{title:Extracting several things}

{pstd}
{cmd:tx llm extract} reads fields from each document instead of giving it one code. {opt fields()} names them; after
a name, in parentheses, come the words it may take, or {cmd:number}:

{p 8 12 2}{cmd:fields(actor policy stance(favor against) year(number))}{p_end}

{pstd}
The {opt codebook()} says what to look for. With {opt generate(prefix)} there is one variable {it:prefix}_{it:field}
for each field. With {opt many} a document may hold any number of records, or none, and they go to the frame named
in {opt frame()}, one observation each, with the document's identifier and the record number; {helpb tx discourse}
can read such a frame. Both take {opt dryrun}, {opt cache()} and the options above. Check a sample by hand, as for
codes: a model can miss a statement and can invent one.

{title:Translating and summarising}

{pstd}
A field without a list of words is free text, so the same command translates or summarises: give it a field and say in
the codebook what goes there, for example {it:Translate the text into English and put it in the field english.}

{p 8 12 2}{cmd:. tx llm extract, provider(ollama) model(llama3.1:8b-instruct-q4_0) codebook(translate.txt) fields(english) generate(t)}{p_end}

{pstd}
The translation is in {it:t_english}. A small local model makes mistakes, and may shorten long texts; read a sample
against the originals.

{title:Where the text goes}

{pstd}
With {cmd:anthropic}, {cmd:openai} and {cmd:huggingface} every selected document and the codebook are sent over the internet to that
company, which charges for it. Check first that your data agreements allow this. With {cmd:ollama}, or a server
address on {cmd:localhost}, nothing leaves your computer, unless you choose one of ollama's cloud models. Run {opt dryrun} first.

{title:Hugging Face}

{pstd}
{cmd:provider(huggingface)} uses Inference Providers of huggingface.co, at {cmd:https://router.huggingface.co/v1}, a paid service
with an OpenAI-compatible interface. Hugging Face passes each request on to another company that runs the model, so your texts
reach both. Give {opt model()} as the service names it, {it:organisation}{cmd:/}{it:model}; a suffix such as {cmd::fastest},
{cmd::cheapest} or {cmd::}{it:provider} chooses who runs it. The model and provider must support answers that follow a JSON
schema. The key is a Hugging Face token with the permission to make calls to Inference Providers. These models are not the ones
of {helpb tx setup}, which run on your computer. This provider has not been tried against the real service.

{title:Setting up ollama}

{pstd}
ollama is a free program, not part of Stata, that runs a model on your own computer. Install it from
{cmd:ollama.com/download} and open it. Then, in Terminal and not in Stata, download a model once:

{p 8 12 2}{cmd:ollama pull llama3.1:8b-instruct-q4_0}{p_end}

{pstd}
Give {opt model()} the name as {cmd:ollama ls} shows it. ollama must be running while you code. One caution.
Models with {cmd:cloud} in their names run on ollama's servers, so your texts leave your computer. ollama reads only a
limited amount of each request (often 4,096 tokens) and cuts off the rest without a message, so {cmd:tx} asks it for
a window large enough for the longest document; {opt contextlength(#)} sets the size yourself.

{title:Keys}

{pstd}
The key is read from {cmd:ANTHROPIC_API_KEY}, {cmd:OPENAI_API_KEY} or {cmd:HF_TOKEN}, according to the provider, or from {opt keyfile()}. It is not stored, shown
or kept in Stata macros. A Stata started from the Dock or Finder does not see variables set in a terminal: use
{opt keyfile()} then, and keep that file out of shared folders. With {opt baseurl()} no key is sent unless you give
{opt keyfile()} or {opt keyenv()}. Plain {cmd:http} is accepted for {cmd:localhost} only.

{title:Names in the syntax}{* txnames}

{phang}{cmd:frame(name)} is a name you choose for a new Stata frame, a second dataset in memory, that receives the results; look at it with {cmd:frame} {it:name}{cmd:: list}. Your data stay as they are. {opt replace} overwrites a frame of that name.{p_end}

{title:Description}

{pstd}
Each document is sent on its own with the codebook, and the reply is restricted to one of the categories. Identical
documents are sent once. Empty, refused and failed documents are missing in {it:newvar}. Failures that would affect
every request, such as a wrong key or an unknown model, stop the command.

{pstd}
For Claude models that support it, a request the model refuses may be answered by a fallback model chosen by the
provider. The command reports how often this happened; {opt nofallback} turns it off, which keeps one model for the
whole study.

{pstd}
Models change and do not always give the same answer twice. Keep the {opt cache()} file with your replication files.
The variable records the answering model and the date in the characteristics {cmd:tx_llm_model} and {cmd:tx_llm_date}.

{pstd}
Codes from a model are measurements with errors. Draw a sample with {helpb tx gold}, code it by hand, check agreement
with {helpb tx validate}, and use {helpb tx dsl} or {helpb tx ppi} in regressions.

{title:Stored results}

{p 4 4 2}{cmd:r(N_coded)}, {cmd:r(N_cached)}, {cmd:r(N_empty)}, {cmd:r(N_refused)}, {cmd:r(N_failed)}, {cmd:r(N_fallback)},
{cmd:r(input_tokens)}, {cmd:r(output_tokens)} and {cmd:r(served)}. With {opt dryrun}: {cmd:r(N_to_send)}, {cmd:r(N_cached)},
{cmd:r(N_empty)} and {cmd:r(characters)}. {cmd:tx llm extract} also {cmd:r(N_records)} and {cmd:r(fields)}.


{title:Examples}

{pstd}Click a command to run it. Those that are not underlined need a file, model or package of your own.{p_end}

{p 8 12 2}{stata "tx webuse messages, clear":. tx webuse messages, clear}{p_end}
{p 8 12 2}{cmd:. tx llm code message if _n <= 20, provider(ollama) model(llama3.2) codebook(complaint.txt) categories(complaint other) dryrun}{p_end}
{p 8 12 2}{cmd:. tx llm code message if _n <= 20, provider(ollama) model(llama3.2) codebook(complaint.txt) categories(complaint other) generate(auto) cache(auto.jsonl)}{p_end}
{p 8 12 2}{cmd:. tx llm extract message if _n <= 20, provider(ollama) model(llama3.2) codebook(rules.txt) fields(product problem) generate(x)}{p_end}


{title:Also see}

{pstd}
{helpb tx_gold:tx gold}, {helpb tx_validate:tx validate}, {helpb tx_ppi:tx ppi}, {helpb tx_dsl:tx dsl}; {helpb txtopical:all commands by topic}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
