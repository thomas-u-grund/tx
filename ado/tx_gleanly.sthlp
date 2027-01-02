{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##load:[TX-4.1] Load and prepare text}

{pstd}{* txweb}On the web: {browse "https://txcommands.org/reference/gleanly.html":this command}. Worked examples with results: {browse "https://txcommands.org/collect.html":Tutorial 4, Collect texts, sources and keys}; {browse "https://txcommands.org/collect-examples.html":Tutorial 6, Parliaments, news and research}.{p_end}

{title:Title}

{p 4 8 2}{cmd:tx gleanly} {hline 2} Collect posts, comments, reviews, speeches, documents, news and research abstracts

{title:Syntax}

{p 8 16 2}{cmd:tx gleanly} {it:source}{cmd:,} {it:what} [{it:options}]

{p 8 16 2}{cmd:tx gleanly keys}

{title:Description}

{pstd}
{cmd:tx gleanly} collects texts from the web: posts, comments, reviews, speeches, documents, news and research abstracts.
It runs the {cmd:gleanly} package and then {helpb tx_set:tx set}s the text, so the rest of {cmd:tx} applies at once. You
name a {it:source} (where to ask) and {it:what} you want from it, for example an account, a hashtag, a search or the latest
sittings of a parliament. It takes the same sources and options as {cmd:gleanly}: see {helpb gleanly}, which also explains
keys and logins and what to consider before you collect.

{pstd}
{cmd:gleanly} is a package of its own, in a repository beside that of {cmd:tx}; {helpb tx_install:tx install} installs it.

{title:When to use it}

{pstd}
Use it when the texts you want are offered by one of the sources below and you want to analyse them with {cmd:tx} directly.
If you already have the texts as files, use {helpb tx_import:tx import}; for practice texts, {helpb tx_webuse:tx webuse}.
Use {helpb gleanly} itself for long collections that you keep in a folder and update later, or when you do not need
{cmd:tx}.

{pstd}
The sources include: social media and forums (Bluesky, Mastodon, Hacker News, Lemmy, YouTube, GitHub, Stack Exchange,
Wikipedia, Discourse forums, podcast transcripts); reviews and prediction markets (Steam, Manifold); parliaments (for
example the Bundestag, the UK Parliament, the European Parliament and the US Congress); government and politics; news; research
abstracts; company filings and court decisions; Project Gutenberg books; and web pages that you list. {helpb gleanly}
names them all, and {helpb gleanly_sources} describes each one.

{title:Options}

{pstd}
All options are those of {cmd:gleanly}; see {helpb gleanly}. The ones you will meet first are these.

{phang}{opt clear} replaces the data in memory; {opt app:end} adds only the new texts to those already there. Without either,
data in memory are not thrown away.{p_end}

{phang}{opt lim:it(#)} collects at most # texts. The default is 100, with no limit for the Bundestag; a conversation on some
social sources is collected whole.{p_end}

{phang}{opt sin:ce(date)} and {opt unt:il(date)} keep only texts of these days, such as 2026-03-01.{p_end}

{phang}{opt sea:rch(words)}, {opt hash:tag(tag)}, {opt acc:ount(name)}, {opt thr:ead(link)} and {opt lat:est} say what to
collect. Which of them a source takes is listed in {helpb gleanly}; give exactly one.{p_end}

{phang}{opt sitt:ings(#)} says how many of the newest sittings of a parliament to read; default 1.{p_end}

{phang}{opt pseu:donymize} replaces account names by codes and removes names from the texts where it can. It does not make
the data anonymous.{p_end}

{phang}{cmd:tx gleanly keys} makes the file in which you keep keys for services that ask for one, opens it and lists which
entries are filled in. It collects nothing.{p_end}

{title:How to read the output}

{pstd}
{cmd:gleanly} prints a line for each request or page while it works. The texts then are your data, one per observation. The
main variables are {it:platform}, {it:id}, {it:author}, {it:name}, {it:date} (UTC), {it:text}, {it:replyto} (the {it:id} of
the text answered), {it:url}, {it:likes}, {it:reposts}, {it:replies}, {it:language}, {it:rating} (reviews), {it:party}
(parliaments), {it:category} and {it:title}. What a source does not give stays empty. {cmd:tx} declares {it:text} as the
text and {it:id} as the identifier. Commands that collect nothing, such as {cmd:keys}, leave the data and the declaration
as they were.

{title:A worked example}

{pstd}
The commands under {it:Examples} below need the internet, so no results are shown here. The first asks the server
mastodon.social for posts with the hashtag #stata. The second searches Hacker News for stories and comments with the word
"stata", at most 300. The third reads the two newest sittings of the German Bundestag. The last makes the file of keys.
After a collection, look at the texts ({helpb tx_view:tx view}) and count them, and note the day you collected, because the
same request gives other texts later.

{title:What commonly goes wrong}

{phang}{bf:gleanly is not installed.} Type {cmd:tx install}.{p_end}

{phang}{bf:A key is missing.} Some sources need a free key. {cmd:tx gleanly keys} lists them; {helpb gleanly_sources}
explains step by step how to get one.{p_end}

{phang}{bf:Fewer texts than expected.} {opt limit()} may have stopped the collection, which a line then says. Some services
only search the recent past.{p_end}

{phang}{bf:The sample is taken for the whole.} A search, a hashtag or a timeline is a selection that the service makes. Say
so when you report it.{p_end}

{phang}{bf:Personal data.} Texts are written by people who did not ask to be studied. Read the terms of the service and the
rules of your institution, and collect no more than your question needs.{p_end}

{title:Technical details}

{pstd}
{cmd:tx gleanly} passes your command to {cmd:gleanly} unchanged. If texts arrive with the variables {it:text}, {it:id} and
{it:platform}, it then runs {cmd:tx set text, id(id)}. This works on the data in memory, so declare again if you add other
data afterwards.

{title:Stored results}

{pstd}Those of {cmd:gleanly}, among them {cmd:r(N)}, the observations in the data.


{title:Examples}

{pstd}Click a command to run it. Those that are not underlined need a file, model or package of your own.{p_end}

{p 8 12 2}{cmd:. tx gleanly mastodon, hashtag(stata) server(mastodon.social) clear}{p_end}
{p 8 12 2}{cmd:. tx gleanly hackernews, search(stata) limit(300) clear}{p_end}
{p 8 12 2}{cmd:. tx gleanly bundestag, latest sittings(2) clear}{p_end}
{p 8 12 2}{cmd:. tx gleanly keys}{p_end}


{title:Also see}

{pstd}
{helpb tx_webuse:tx webuse}, {helpb tx_import:tx import}, {helpb tx_set:tx set}, {helpb tx_reshape:tx reshape}, {helpb tx_token:tx token}, {helpb tx_dtm:tx dtm}, {helpb tx_export:tx export}, {helpb tx_language:tx language}, {helpb tx_spell:tx spell}, {helpb tx_normalize:tx normalize}, {helpb tx_exercise:tx exercise}; {helpb txtopical:all commands by topic}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
