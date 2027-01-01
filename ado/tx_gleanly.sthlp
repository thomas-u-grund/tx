{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##load:[TX-2.1] Load and prepare text}

{title:Title}

{p 4 8 2}{cmd:tx gleanly} {hline 2} Collect posts, comments, reviews, speeches, documents, news and research abstracts

{title:Syntax}

{p 8 16 2}{cmd:tx gleanly} {it:source}{cmd:,} {it:what} [{it:options}]

{p 8 16 2}{cmd:tx gleanly keys}

{title:Description}

{pstd}
{cmd:tx gleanly} collects posts, comments, reviews, speeches, documents, news and research abstracts with the
{cmd:gleanly} package and then {helpb tx_set:tx set}s the text, so the rest of {cmd:tx} applies at once. It takes the
same sources and options as {cmd:gleanly}: see {helpb gleanly}, which also explains keys and logins and what to
consider before you collect.

{pstd}
{cmd:gleanly} is a package of its own, in a repository beside that of {cmd:tx}; {helpb tx_install:tx install} installs it.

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
