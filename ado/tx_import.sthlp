{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##load:[TX-4.1] Load and prepare text}

{title:Title}

{p 4 8 2}{cmd:tx import} {hline 2} Read documents from files

{title:Syntax}

{p 8 16 2}{cmd:tx import} {cmd:"}{it:folder}{cmd:"} [{cmd:,} {opt pat:tern("*.txt")} {opt rec:ursive} {opt gen:erate(name)} {opt idn:ame(name)} {opt ocr} {opt ocrall} {opt clear}]

{p 8 16 2}{cmd:tx import} {cmd:"}{it:file}{cmd:"} [{cmd:,} {opt record(name)} {opt clear}]

{p 8 16 2}{cmd:tx import} {cmd:"}{it:mail.mbox}{cmd:"}|{cmd:"}{it:message.eml}{cmd:"} [{cmd:,} {opt quot:ed} {opt gen:erate(name)} {opt clear}]

{title:Description}

{pstd}
One file becomes one observation: the text in {opt generate()} (default {cmd:text}), the file name in
{opt idname()} (default {cmd:filename}). Follow with {cmd:tx set text, id(filename)}. Files are expected in UTF-8.
Files of other kinds are turned into plain text, one paragraph to a line, so that {cmd:pattern("*.docx")} reads a folder
of Word documents: {it:.docx} and {it:.odt} (Word and OpenDocument; the main text, without footnotes, comments or deleted
text), {it:.rtf} (Rich Text), {it:.html} and {it:.htm} (web pages: what would be shown, without scripts and styles, menus and
all), and {it:.epub} (books, the chapters in their reading order, one observation per book).

{pstd}
Given a single file ending in {it:.json}, {it:.jsonl}, {it:.ndjson} or {it:.xml}, every record becomes an observation.
JSON may be one array of objects or one object per line; the keys become variables, and nested values stay as JSON
text. In XML every element named {opt record()} is a record, and its attributes and the elements inside it become
variables named by their path; repeated elements are joined with "; ". Without {opt record()} the most frequent
element directly below the root is used.

{pstd}
A variable holds numbers only where every value can be stored as written. Identifiers with more digits than Stata keeps
(more than about 16), values with a leading zero such as {it:007}, and anything else that is not a number stay text.

{pstd}
Files ending in {it:.pdf} are read too (macOS 13 or later, or Windows),
so {cmd:pattern("*.pdf")} reads a folder of them. All pages make one document, and words broken at the end of a line
are put together. Only text that is in the file is read: a scanned page has none (no character recognition), and
headers, footnotes and columns come in the order the file stores them.

{pstd}
Spreadsheets and delimited files are read with Stata's {helpb import excel} and {helpb import delimited}.

{title:E-mail}

{pstd}
A mailbox file ({it:.mbox}, as mail programs and Google Takeout export them) or a single message ({it:.eml}) gives
one observation per message; so does a folder of such files, with {cmd:pattern("*.eml")}, which also adds the file
name in {opt idname()}. The variables are {it:message} (its number in the file), {it:message_id} and {it:in_reply_to},
{it:date} (the day as the sender wrote it) and {it:datetime} (the moment in UTC), {it:from_name}, {it:from_address},
{it:to}, {it:cc}, {it:subject}, {it:text}, {it:attachments} (how many) and {it:attachment_names}. Follow with
{cmd:tx set text, id(filename)}, or for a mailbox {cmd:generate long id = _n} and {cmd:tx set text, id(id)}.

{pstd}
{it:text} is the plain-text part of the message; where there is only a web page, that page as text. Attachments are
counted and named but not read. What is quoted from earlier messages is left out, so that a long exchange is not
counted again with every reply: lines beginning with {cmd:>}, the line announcing them ("On ... wrote:") and whatever
follows Outlook's "Original Message" or "From: / Sent:" block. This is a rule of thumb: mail programs quote in many
ways, so read some messages before you count. {opt quoted} keeps everything. Signatures, disclaimers and forwarded
messages stay. Character sets other than UTF-8, US-ASCII, Latin-1, Latin-9 and Windows-1252 are not converted; a
note says how many messages lost characters.

{pstd}
E-mail holds names and addresses of people who did not write it to be studied. Check what you may do with it, and
remove what you do not need before you share data or send texts to a service (see {helpb tx_llm:tx llm}).

{title:Scanned pages and pictures}

{pstd}
With {opt ocr}, pictures ({it:.png}, {it:.jpg}, {it:.bmp}, {it:.gif}, {it:.pnm}) and the pages of a PDF that carry no
text of their own are read by optical character recognition (Tesseract, English; the package {cmd:txocr}, Apple silicon
for now). {opt ocrall} reads every PDF page that way, also those with text, for files whose text layer is poor. One file
is one document. Recognition takes a few seconds a page and makes mistakes, more of them on faint, skewed or
handwritten pages (handwriting is not supported): read a sample against the originals before counting words. Multi-page
TIFF files are not read.

{title:Stored results}

{p 4 4 2}{cmd:r(N)}, and {cmd:r(N_failed)} when a folder is read; with {opt ocr} or {opt ocrall} also {cmd:r(N_ocr)}; for e-mail only {cmd:r(N)}


{title:Examples}

{pstd}Click a command to run it. Those that are not underlined need a file, model or package of your own.{p_end}

{p 8 12 2}{cmd:. tx import "letters", clear}{p_end}
{p 8 12 2}{cmd:. tx set text, id(filename)}{p_end}


{title:Also see}

{pstd}
{helpb tx_webuse:tx webuse}, {helpb tx_gleanly:tx gleanly}, {helpb tx_set:tx set}, {helpb tx_reshape:tx reshape}, {helpb tx_token:tx token}, {helpb tx_dtm:tx dtm}, {helpb tx_export:tx export}, {helpb tx_language:tx language}, {helpb tx_spell:tx spell}, {helpb tx_normalize:tx normalize}, {helpb tx_exercise:tx exercise}; {helpb txtopical:all commands by topic}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
