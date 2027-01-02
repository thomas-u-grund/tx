{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##load:[TX-4.1] Load and prepare text}

{pstd}{* txweb}On the web: {browse "https://txcommands.org/reference/import.html":this command}. Worked examples with results: {browse "https://txcommands.org/tutorial-your-texts.html":Tutorial 2, Bring in your own texts}.{p_end}

{title:Title}

{p 4 8 2}{cmd:tx import} {hline 2} Read documents from files

{title:Syntax}

{p 8 16 2}{cmd:tx import} {cmd:"}{it:folder}{cmd:"} [{cmd:,} {opt pat:tern("*.txt")} {opt rec:ursive} {opt gen:erate(name)} {opt idn:ame(name)} {opt ocr} {opt ocrall} {opt clear}]

{p 8 16 2}{cmd:tx import} {cmd:"}{it:file}{cmd:"} [{cmd:,} {opt record(name)} {opt clear}]

{p 8 16 2}{cmd:tx import} {cmd:"}{it:mail.mbox}{cmd:"}|{cmd:"}{it:message.eml}{cmd:"} [{cmd:,} {opt quot:ed} {opt gen:erate(name)} {opt clear}]

{title:Description}

{pstd}
{cmd:tx import} reads texts that you have as files into Stata, so that you can analyse them. As a rule one file becomes
one observation, that is, one document: the text goes into one variable and the file name into another. Files of records
(JSON, XML) give one observation per record, and e-mail files one per message.

{pstd}
After importing, declare the text and the identifier with {helpb tx_set:tx set}, for a folder of files
{cmd:tx set text, id(filename)}.

{title:When to use it}

{pstd}
Use it when your texts are a folder of documents (interview transcripts, letters, reports, articles, scanned pages), a
mailbox, or an export from a database in JSON or XML. If your texts are already in a Stata dataset, you only need
{helpb tx_set:tx set}. Spreadsheets and delimited files (such as CSV) are read with Stata's {helpb import excel} and
{helpb import delimited}. To fetch texts from the web, use {helpb tx_gleanly:tx gleanly}.

{title:Files that can be read}

{pstd}
Files are expected in UTF-8, the usual encoding of text today. {it:.docx} and {it:.odt} (Word and OpenDocument; the main
text, without footnotes, comments or deleted text), {it:.rtf} (Rich Text), {it:.html} and {it:.htm} (web pages: what would
be shown, without scripts and styles, menus and all) and {it:.epub} (books, the chapters in their reading order, one
observation per book) are turned into plain text, one paragraph to a line. So {cmd:pattern("*.docx")} reads a folder of
Word documents. Any other file that is not listed in this help file is read as it is, as plain text.

{pstd}
Files ending in {it:.pdf} are read too (macOS 13 or later, or Windows), so {cmd:pattern("*.pdf")} reads a folder of them.
All pages make one document, and words broken at the end of a line are put together. Only text that is in the file is read:
a scanned page has none unless you ask for recognition (see below), and headers, footnotes and columns come in the order
the file stores them.

{pstd}
Given a single file ending in {it:.json}, {it:.jsonl}, {it:.ndjson} or {it:.xml}, every record becomes an observation. JSON
may be one array of objects or one object per line; the keys become variables, and nested values stay as JSON text. In XML
every element named {opt record()} is a record, and its attributes and the elements inside it become variables named by
their path; repeated elements are joined with "; ". Without {opt record()} the most frequent element directly below the
root is used.

{title:Options}

{pstd}For a folder:

{phang}{opt pat:tern("*.txt")} says which file names to read; {it:*} stands for any run of characters. The default is
{cmd:*.txt}. Change it for other kinds of files.{p_end}

{phang}{opt rec:ursive} also reads the files in folders inside the folder. The file name then includes the path below the
folder you named.{p_end}

{phang}{opt gen:erate(name)} names the variable that receives the text. The default is {cmd:text}.{p_end}

{phang}{opt idn:ame(name)} names the variable that receives the file name. The default is {cmd:filename}.{p_end}

{phang}{opt ocr} reads pictures ({it:.png}, {it:.jpg}, {it:.bmp}, {it:.gif}, {it:.pnm}) and the pages of a PDF that carry no
text of their own by optical character recognition, that is, by reading the letters from the image. See below.{p_end}

{phang}{opt ocrall} reads every PDF page that way, also those with text, for files whose text layer is poor.{p_end}

{phang}{opt clear} replaces the data in memory. It is needed whenever there are data.{p_end}

{pstd}For a file of records:

{phang}{opt record(name)} names the XML element that is one record.{p_end}

{pstd}For e-mail:

{phang}{opt quot:ed} keeps the text quoted from earlier messages.{p_end}

{phang}{opt gen:erate(name)} names the text variable; the default is {cmd:text}.{p_end}

{title:E-mail}

{pstd}
A mailbox file ({it:.mbox}, as mail programs and Google Takeout export them) or a single message ({it:.eml}) gives one
observation per message; so does a folder of such files, with {cmd:pattern("*.eml")}, which also adds the file name in the
variable named by {opt idname()}. E-mail files cannot be mixed with other files in one call.

{pstd}
{it:text} is the plain-text part of the message; where there is only a web page, that page as text. Attachments are counted
and named but not read. What is quoted from earlier messages is left out, so that a long exchange is not counted again with
every reply: lines beginning with {cmd:>}, the line announcing them ("On ... wrote:") and whatever follows Outlook's
"Original Message" or "From: / Sent:" block. This is a rule of thumb: mail programs quote in many ways, so read some
messages before you count. {opt quoted} keeps everything. Signatures, disclaimers and forwarded messages stay. Character
sets other than UTF-8, US-ASCII, Latin-1, Latin-9 and Windows-1252 are not converted; a note says how many messages lost
characters.

{pstd}
E-mail holds names and addresses of people who did not write it to be studied. Check what you may do with it, and remove
what you do not need before you share data or send texts to a service (see {helpb tx_llm:tx llm}).

{title:Scanned pages and pictures}

{pstd}
Recognition uses Tesseract for English. It is in the package {cmd:txocr}, installed by {helpb tx_install:tx install}, for
now only for Macs with Apple silicon. One file is one document. It takes a few seconds a page and makes mistakes, more of
them on faint, skewed or handwritten pages (handwriting is not supported): read a sample against the originals before
counting words. Multi-page TIFF files are not read.

{title:How to read the output}

{pstd}
For a folder, a line says how many files were imported and into which variables. Two notes may follow: files that could
not be read (their text is empty), and PDF files that carry no text (probably scans; add {opt ocr}). With {opt ocr}, a line
says how many pages were read by recognition.

{pstd}
The data then hold one observation per file, sorted by file name: {it:text} and {it:filename} (or the names you chose). For
records, there is one variable per key or element. A variable holds numbers only where every value can be stored as
written. Identifiers with more digits than Stata keeps (more than about 16), values with a leading zero such as {it:007},
and anything else that is not a number stay text.

{pstd}
For e-mail the variables are {it:message} (its number in the file), {it:message_id} and {it:in_reply_to}, {it:date} (the day
as the sender wrote it) and {it:datetime} (the moment in UTC), {it:from_name}, {it:from_address}, {it:to}, {it:cc},
{it:subject}, {it:text}, {it:attachments} (how many) and {it:attachment_names}. Follow with {cmd:tx set text, id(filename)}
for a folder of messages, or for a mailbox {cmd:generate long id = _n} and {cmd:tx set text, id(id)}.

{title:A worked example}

{pstd}
The commands under {it:Examples} below need a folder of your own called {it:letters}, holding text files, so they cannot be
run from here. The first reads every {it:.txt} file in it: each letter becomes one observation, with the letter's words in
{it:text} and its file name in {it:filename}. The second declares these two variables, and all other {cmd:tx} commands can
then be used. Look at a few observations with {cmd:list} or {helpb tx_view:tx view} before you analyse them.

{title:What commonly goes wrong}

{phang}{bf:No files found.} The default only reads {it:.txt} files. For others give {opt pattern()}, such as
{cmd:pattern("*.docx")}.{p_end}

{phang}{bf:A single Word or PDF file.} Apart from e-mail, JSON and XML files, you name a folder, not a file. Put the file in
a folder and choose it with {opt pattern()}.{p_end}

{phang}{bf:Odd characters.} The file is probably not in UTF-8. {helpb tx_set:tx set} reports how many documents are not;
see {help unicode translate}.{p_end}

{phang}{bf:Empty texts.} A scanned PDF has no text until you add {opt ocr}. Count the empty texts before you go on.{p_end}

{phang}{bf:Headers counted as text.} Page headers, footnotes, signatures and web page menus are words too. Read some
documents and remove what is not part of them.{p_end}

{title:Stored results}

{p 4 4 2}{cmd:r(N)}, and {cmd:r(N_failed)} when a folder is read; with {opt ocr} or {opt ocrall} also {cmd:r(N_ocr)}; for
e-mail and for files of records only {cmd:r(N)}


{title:Examples}

{pstd}Click a command to run it. Those that are not underlined need a file, model or package of your own.{p_end}

{p 8 12 2}{cmd:. tx import "letters", clear}{p_end}
{p 8 12 2}{cmd:. tx set text, id(filename)}{p_end}


{title:Also see}

{pstd}
{helpb tx_webuse:tx webuse}, {helpb tx_gleanly:tx gleanly}, {helpb tx_set:tx set}, {helpb tx_reshape:tx reshape}, {helpb tx_token:tx token}, {helpb tx_dtm:tx dtm}, {helpb tx_export:tx export}, {helpb tx_language:tx language}, {helpb tx_spell:tx spell}, {helpb tx_normalize:tx normalize}, {helpb tx_exercise:tx exercise}; {helpb txtopical:all commands by topic}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
