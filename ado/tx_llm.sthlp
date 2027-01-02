{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##coding:[TX-4.6] Coding and validation}

{pstd}{* txweb}On the web: {browse "https://txcommands.org/reference/llm.html":this command}. Worked examples with results: {browse "https://txcommands.org/llm.html":Tutorial 18, Coding with AI models}; {browse "https://txcommands.org/workflows.html":Tutorial 23, Workflows, start to finish}.{p_end}

{title:Title}

{p 4 8 2}{cmd:tx llm code} {hline 2} Code documents with an AI model

{title:Syntax}

{p 8 16 2}{cmd:tx llm extract} [{it:textvar}] {ifin}{cmd:,} {opt prov:ider(name)} {opt mod:el(id)} {opt code:book(filename)} {opt field:s(list)} {opt gen:erate(prefix)} [{it:options}]

{p 8 16 2}{cmd:tx llm extract} [{it:textvar}] {ifin}{cmd:,} {opt prov:ider(name)} {opt mod:el(id)} {opt code:book(filename)} {opt field:s(list)} {opt many} {opt frame(name)} [{it:options}]

{p 8 16 2}{cmd:tx llm code} [{it:textvar}] {ifin}{cmd:,} {opt prov:ider(name)} {opt mod:el(id)} {opt code:book(filename)} {opt cat:egories(words)} {opt gen:erate(newvar)} [{it:options}]

{title:Names in the syntax}{* txnames}

{phang}{cmd:frame(name)} is a name you choose for a new Stata frame, a second dataset in memory, that receives the results; look at it with {cmd:frame} {it:name}{cmd:: list}. Your data stay as they are. {opt replace} overwrites a frame of that name.{p_end}

{title:Description}

{pstd}
{cmd:tx llm} answers the question: can an AI model code or read your documents by rules you write? You write the rules in
a text file, the {it:codebook}. Each document is sent with it, on its own, to a model that you choose, on your computer or
at a company. There are two subcommands.

{phang}{cmd:tx llm code} gives each document one category from {opt categories()}. The reply is restricted to these. The
result is a numeric variable with value labels.{p_end}
{phang}{cmd:tx llm extract} reads several {opt fields()} from each document, as separate variables, or with {opt many} as
any number of records in a frame.{p_end}

{pstd}
Identical documents are sent once. Empty, refused and failed documents are missing. Failures that would affect every
request, such as a wrong key or an unknown model, stop the command. The text is {it:textvar}, or the one declared with
{helpb tx_set:tx set}.

{title:When to use it}

{pstd}
Use it when the category needs judgement that word lists and {helpb tx_train:tx train} cannot give, and you can describe
it in words, or to pull facts such as names and numbers out of texts. It is slower than the other methods, results can
change from one model to another, and online services cost money. For a model that runs inside {cmd:tx}, see
{helpb tx_classify:tx classify}. Codes from a model are measurements with errors. Draw a sample with
{helpb tx_gold:tx gold}, code it by hand, check agreement with {helpb tx_validate:tx validate}, and use
{helpb tx_dsl:tx dsl} or {helpb tx_ppi:tx ppi} in regressions.

{title:Options}

{pstd}
{bf:Required}

{phang}{opt prov:ider(name)} {cmd:anthropic}, {cmd:openai} (also compatible servers), {cmd:huggingface} or
{cmd:ollama}.{p_end}

{phang}{opt mod:el(id)} the model, as the provider names it.{p_end}

{phang}{opt code:book(filename)} a text file that describes the categories or fields and how to decide.{p_end}

{phang}{opt cat:egories(words)} ({cmd:code}) the codes the model may give, at least two, of letters, digits, _ or -.{p_end}

{phang}{opt field:s(list)} ({cmd:extract}) the fields to read; see {it:Extracting several things}.{p_end}

{phang}{opt gen:erate(newvar)} ({cmd:code}) the codes, numbered in the order of {opt categories()} with value labels.
({cmd:extract}) the prefix of the variables, {it:prefix}_{it:field}. Not needed with {opt dryrun}.{p_end}

{phang}{opt many} ({cmd:extract}) a document may hold any number of records, or none; they go to the frame of
{opt frame()} instead of variables.{p_end}

{phang}{opt frame(name)} ({cmd:extract, many}) the frame of records.{p_end}

{pstd}
{bf:Safety and repetition}

{phang}{opt dry:run} send nothing; report what would be sent. Do this first.{p_end}

{phang}{opt cache(filename)} keep every answer in this file and do not ask for it again. A run that stops can be
repeated at no extra cost for the answers already there. Keep the file with your replication files.{p_end}

{phang}{opt replace} overwrite variables or the frame.{p_end}

{pstd}
{bf:Connection}

{phang}{opt keyf:ile(filename)} read the API key from a file.{p_end}

{phang}{opt keye:nv(name)} read the key from this environment variable.{p_end}

{phang}{opt base:url(url)} another server address. The default is the provider's own; for {cmd:ollama} it is
{cmd:http://localhost:11434}.{p_end}

{phang}{opt par:allel(#)} requests at once; default 4. Lower it if the service refuses for too many requests.{p_end}

{phang}{opt ret:ries(#)} retries of a request that fails for a passing reason; default 5.{p_end}

{phang}{opt time:out(#)} seconds to wait for one answer; default 600.{p_end}

{pstd}
{bf:The model's behaviour}

{phang}{opt eff:ort(level)} how much a reasoning model may think; passed on as given. Not allowed with {cmd:ollama}.{p_end}

{phang}{opt maxt:okens(#)} limit on the length of an answer. By default {cmd:tx} sets 16,000 for {cmd:anthropic} and
leaves it to the provider otherwise.{p_end}

{phang}{opt context:length(#)} {cmd:ollama}: the number of tokens the model may read; by default set from the longest
document.{p_end}

{phang}{opt nofall:back} {cmd:anthropic}: no other model may answer what this one refuses.{p_end}

{title:Extracting several things}

{pstd}
{cmd:tx llm extract} reads fields from each document instead of giving it one code. {opt fields()} names them; after a
name, in parentheses, come the words it may take, or {cmd:number}:

{p 8 12 2}{cmd:fields(actor policy stance(favor against) year(number))}{p_end}

{pstd}
The {opt codebook()} says what to look for. With {opt generate(prefix)} there is one variable {it:prefix}_{it:field} for
each field. With {opt many} a document may hold any number of records, or none, and they go to the frame named in
{opt frame()}, one observation each, with the document's identifier and the record number;
{helpb tx_discourse:tx discourse} can read such a frame. A field with listed words becomes a numeric variable with value
labels, a {cmd:number} field a number, and any other a string. Check a sample by hand, as for codes: a model can miss a
statement and can invent one.

{title:Translating and summarising}

{pstd}
A field without a list of words is free text, so the same command translates or summarises: give it a field and say in the
codebook what goes there, for example {it:Translate the text into English and put it in the field english.}

{p 8 12 2}{cmd:. tx llm extract, provider(ollama) model(llama3.1:8b-instruct-q4_0) codebook(translate.txt) fields(english) generate(t)}{p_end}

{pstd}
The translation is in {it:t_english}. A small local model makes mistakes, and may shorten long texts; read a sample
against the originals.

{title:Where the text goes}

{pstd}
With {cmd:anthropic}, {cmd:openai} and {cmd:huggingface} every selected document and the codebook are sent over the
internet to that company, which charges for it. Check first that your data agreements allow this. With {cmd:ollama}, or a
server address on {cmd:localhost}, nothing leaves your computer, unless you choose one of ollama's cloud models. Run
{opt dryrun} first.

{title:Hugging Face}

{pstd}
{cmd:provider(huggingface)} uses Inference Providers of huggingface.co, at {cmd:https://router.huggingface.co/v1}, a paid
service with an OpenAI-compatible interface. Hugging Face passes each request on to another company that runs the model,
so your texts reach both. Give {opt model()} as the service names it, {it:organisation}{cmd:/}{it:model}; a suffix such as
{cmd::fastest}, {cmd::cheapest} or {cmd::}{it:provider} chooses who runs it. The model and provider must support answers
that follow a JSON schema. The key is a Hugging Face token with the permission to make calls to Inference Providers. These
models are not the ones of {helpb tx_setup:tx setup}, which run on your computer. This provider has not been tried against
the real service.

{title:Setting up ollama}

{pstd}
ollama is a free program, not part of Stata, that runs a model on your own computer. Install it from
{cmd:ollama.com/download} and open it. Then, in Terminal and not in Stata, download a model once:

{p 8 12 2}{cmd:ollama pull llama3.1:8b-instruct-q4_0}{p_end}

{pstd}
Give {opt model()} the name as {cmd:ollama ls} shows it. ollama must be running while you code. One caution. Models with
{cmd:cloud} in their names run on ollama's servers, so your texts leave your computer. ollama reads only a limited amount
of each request (often 4,096 tokens) and cuts off the rest without a message, so {cmd:tx} asks it for a window large
enough for the longest document; {opt contextlength(#)} sets the size yourself.

{title:Keys}

{pstd}
The key is read from {cmd:ANTHROPIC_API_KEY}, {cmd:OPENAI_API_KEY} or {cmd:HF_TOKEN}, according to the provider, or from
{opt keyfile()}. It is not stored, shown or kept in Stata macros. A Stata started from the Dock or Finder does not see
variables set in a terminal: use {opt keyfile()} then, and keep that file out of shared folders. With {opt baseurl()} no
key is sent unless you give {opt keyfile()} or {opt keyenv()}. Plain {cmd:http} is accepted for {cmd:localhost} only.

{title:How to read the output}

{pstd}
With {opt dryrun} you see how many documents would be sent, to which address, and how many characters, with a rough count
of input tokens for {cmd:code} (characters divided by 4). After a run you see how many documents were coded now, taken
from the cache or empty, how many were refused or failed (with the first problem), and the tokens used. The variable
records the answering model and the date in the characteristics {cmd:tx_llm_model} and {cmd:tx_llm_date}; see
{helpb char}.

{pstd}
For Claude models that support it, a request the model refuses may be answered by a fallback model chosen by the provider.
The command reports how often this happened; {opt nofallback} turns it off, which keeps one model for the whole study.

{title:A worked example}

{pstd}
The lines under {it:Examples} code the first 20 of the invented customer messages with a model in ollama. You first write
{cmd:complaint.txt}, the codebook, for example one line saying what a complaint is and one saying that anything else is
{it:other}. With {opt dryrun} nothing is sent: the command reports 20 documents to {cmd:http://localhost:11434} and, with
such a two-line codebook, about 2,700 characters, roughly 660 input tokens. Without {opt dryrun} it codes them into
{it:auto}, and keeps the answers in {cmd:auto.jsonl}. The last line asks for two fields, the product and the problem, by
the rules in {cmd:rules.txt}.

{title:What commonly goes wrong}

{phang}{bf:A vague codebook.} The model cannot ask you. Define every category, say what to do in doubtful cases and give
examples.{p_end}
{phang}{bf:No answer from ollama.} The program must be open, and {opt model()} must be a name that {cmd:ollama ls}
shows.{p_end}
{phang}{bf:No key found.} See {it:Keys} above.{p_end}
{phang}{bf:Costs and privacy.} Run {opt dryrun} first, and a small number of documents next.{p_end}
{phang}{bf:Models change.} A model does not always give the same answer twice. Keep the {opt cache()} file and report the
model's name.{p_end}
{phang}{bf:Trusting without checking.} Compare with hand codes before you use the codes.{p_end}

{title:Stored results}

{p 4 4 2}{cmd:r(N_coded)}, {cmd:r(N_cached)}, {cmd:r(N_empty)}, {cmd:r(N_refused)}, {cmd:r(N_failed)},
{cmd:r(N_fallback)}, {cmd:r(input_tokens)}, {cmd:r(output_tokens)} and {cmd:r(served)}. With {opt dryrun}:
{cmd:r(N_to_send)}, {cmd:r(N_cached)}, {cmd:r(N_empty)}, and for {cmd:tx llm code} also {cmd:r(characters)}.
{cmd:tx llm extract} also {cmd:r(N_records)} and {cmd:r(fields)}.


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
