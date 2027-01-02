{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##load:[TX-4.1] Load and prepare text}

{pstd}{* txweb}On the web: {browse "https://txcommands.org/reference/normalize.html":this command}. Worked examples with results: {browse "https://txcommands.org/collect-social.html":Tutorial 5, Social media and reviews}.{p_end}

{title:Title}

{p 4 8 2}{cmd:tx normalize} {hline 2} Emoji, emoticons, slang and drawn-out words turned into ordinary text

{title:Syntax}

{p 8 16 2}{cmd:tx normalize} [{it:varname}] {ifin}{cmd:,} {opt gen:erate(name)} [{opt emoji} {opt emot:icons} {opt sl:ang} {opt contr:actions} {opt elong:ation} {opt hash:tags} {opt url:s} {opt ment:ions} {opt drop} {opt words(file)} {opt replace}]

{title:Description}

{pstd}
Text from social media, chats and reviews carries meaning in signs that a word count misses or splits. {cmd:tx normalize}
writes a new variable with these signs turned into words, so that dictionaries, sentiment and models see them. The original
text stays as it is.

{title:When to use it}

{pstd}
Use it before counting words in informal writing. It is not needed for edited prose such as speeches or newspaper articles.
{helpb tx sentiment} reads emoticons, many emoji and drawn-out words by itself; with its option {opt lexicon()} it does not,
and there write them out first with {opt emoji} {opt elongation} and score the new variable.

{title:Options}

{pstd}With no option naming what to change, it does {opt emoji}, {opt emoticons}, {opt slang}, {opt contractions} and
{opt elongation}. If you name any, or give {opt words()}, only what you name is done. Addresses, mentions and hashtags are only
changed when asked for.

{phang}{opt gen:erate(name)} is required: the new variable. It may be the text variable itself, together with
{opt replace}.{p_end}

{phang}{opt emoji} writes emoji as their names: a thumb becomes {it:thumbs up}.{p_end}

{phang}{opt emot:icons} writes {it::)} as {it:smile} and {it::(} as {it:frown}.{p_end}

{phang}{opt sl:ang} writes out internet and texting abbreviations: {it:idk} becomes {it:i do not know}.{p_end}

{phang}{opt contr:actions} writes {it:can't} as {it:cannot} and {it:we're} as {it:we are}.{p_end}

{phang}{opt elong:ation} turns {it:sooooo} into {it:so}: letters three or more times become two or one, whichever gives a word.
Roman numerals and web addresses stay.{p_end}

{phang}{opt hash:tags} splits {it:#MakeItCount} into {it:Make It Count}.{p_end}

{phang}{opt url:s} takes web addresses out.{p_end}

{phang}{opt ment:ions} takes {it:@names} out.{p_end}

{phang}{opt drop} takes emoji and emoticons out instead of naming them.{p_end}

{phang}{opt words(file)} applies your own replacements: each line a word, a tab and what to put instead.{p_end}

{phang}{opt replace} replaces an existing variable.{p_end}

{pstd}Without {it:varname}, the variable declared by {helpb tx_set:tx set} is used.

{title:How to read the output}

{pstd}
A line says how many texts were changed, followed by how many replacements of each kind were made. Kinds with none are not
listed. The new variable is a {cmd:strL}.

{title:A worked example}

{pstd}
The commands under {it:Examples} below apply the command to the 2,000 invented customer messages. It reports 0 texts changed:
these messages contain none of the signs. That is a useful check in itself.

{pstd}
On a text with signs the effect is visible. The line "omg this is sooooo good!!! :) #MakeItCount @anna https://example.com"
becomes "oh my god this is so good!!! smile #MakeItCount @anna https://example.com" with the default settings; the hashtag, the
mention and the address stay. With {cmd:hashtags urls mentions} only these three are changed, and the result is "omg this is
sooooo good!!! :) Make It Count".

{title:What commonly goes wrong}

{phang}{bf:Only what you name.} Giving {opt hashtags} alone turns off the default steps. Name them too if you want both.{p_end}

{phang}{bf:Wrong expansions.} Abbreviations and {it:'d} or {it:'s} can have more than one meaning. Read a sample of changed
texts.{p_end}

{phang}{bf:Other languages.} All steps except {opt urls}, {opt mentions} and {opt words()} are for English.{p_end}

{phang}{bf:Analysing the old variable.} Later commands use the variable declared by {cmd:tx set}. Declare the new one, or name
it in the command.{p_end}

{title:Technical details}

{pstd}
Emoji names are those of the Unicode Consortium. Emoticons and single-letter abbreviations such as {it:u} are changed only
where they stand alone; ambiguous abbreviations are left as they are.

{title:Stored results}

{p 4 4 2}{cmd:r(N_changed)}, {cmd:r(N_emoji)}, {cmd:r(N_emoticons)}, {cmd:r(N_slang)}, {cmd:r(N_contractions)},
{cmd:r(N_elongation)}, {cmd:r(N_hashtags)}, {cmd:r(N_urls)}, {cmd:r(N_mentions)}, {cmd:r(N_words)}


{title:Examples}

{pstd}Click the commands in turn to run them.{p_end}

{p 8 12 2}{stata "clear":. clear}{p_end}
{p 8 12 2}{stata "set obs 2":. set obs 2}{p_end}
{p 8 12 2}{stata `"generate str80 text = cond(_n == 1, "sooooo good :) #win", "OMG that was bad :( lol")"':. generate str80 text = cond(_n == 1, "sooooo good :) #win", "OMG that was bad :( lol")}{p_end}
{p 8 12 2}{stata "tx normalize text, generate(clean) replace":. tx normalize text, generate(clean) replace}{p_end}
{p 8 12 2}{stata "list text clean":. list text clean}{p_end}


{title:Also see}

{pstd}
{helpb tx_webuse:tx webuse}, {helpb tx_import:tx import}, {helpb tx_gleanly:tx gleanly}, {helpb tx_set:tx set}, {helpb tx_reshape:tx reshape}, {helpb tx_token:tx token}, {helpb tx_dtm:tx dtm}, {helpb tx_export:tx export}, {helpb tx_language:tx language}, {helpb tx_spell:tx spell}, {helpb tx_exercise:tx exercise}; {helpb txtopical:all commands by topic}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
