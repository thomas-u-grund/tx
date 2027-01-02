{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##load:[TX-4.1] Load and prepare text}

{title:Title}

{p 4 8 2}{cmd:tx normalize} {hline 2} Emoji, emoticons, slang and drawn-out words turned into ordinary text

{title:Syntax}

{p 8 16 2}{cmd:tx normalize} [{it:varname}] {ifin}{cmd:,} {opt gen:erate(name)} [{opt emoji} {opt emot:icons} {opt sl:ang} {opt contr:actions} {opt elong:ation} {opt hash:tags} {opt url:s} {opt ment:ions} {opt drop} {opt words(file)} {opt replace}]

{p2colset 5 30 32 2}{...}
{p2col:{opt emoji}}emoji to their names: a thumb to {it:thumbs up}{p_end}
{p2col:{opt emot:icons}}{it::)} to {it:smile}, {it::(} to {it:frown}{p_end}
{p2col:{opt sl:ang}}internet and texting abbreviations: {it:idk} to {it:i do not know}{p_end}
{p2col:{opt contr:actions}}{it:can't} to {it:cannot}, {it:we're} to {it:we are}{p_end}
{p2col:{opt elong:ation}}{it:sooooo} to {it:so}: letters three or more times become two or one, whichever gives a word; Roman numerals and web addresses stay{p_end}
{p2col:{opt hash:tags}}{it:#MakeItCount} to {it:Make It Count}{p_end}
{p2col:{opt url:s}}take web addresses out{p_end}
{p2col:{opt ment:ions}}take {it:@names} out{p_end}
{p2col:{opt drop}}take emoji and emoticons out instead of naming them{p_end}
{p2col:{opt words(file)}}your own replacements: each line a word, a tab and what to put instead{p_end}
{p2colreset}{...}

{title:Description}

{pstd}
Text from social media, chats and reviews carries meaning in signs that a word count misses or splits. This command
writes a new variable with them turned into words, so that dictionaries, sentiment and models see them. With no
option naming what to change, it does {opt emoji}, {opt emoticons}, {opt slang}, {opt contractions} and
{opt elongation}; addresses, mentions and hashtags are only changed when asked for. English only, apart from
{opt urls}, {opt mentions} and {opt words()}. Emoji names are those of the Unicode Consortium.

{pstd}
{helpb tx sentiment} reads emoticons, many emoji and drawn-out words by itself; with its option {opt lexicon()} it does not, and there write them out first with {opt emoji} {opt elongation} and score the new variable.

{title:Stored results}

{p 4 4 2}{cmd:r(N_changed)}, {cmd:r(N_emoji)}, {cmd:r(N_emoticons)}, {cmd:r(N_slang)}, {cmd:r(N_contractions)},
{cmd:r(N_elongation)}, {cmd:r(N_hashtags)}, {cmd:r(N_urls)}, {cmd:r(N_mentions)}, {cmd:r(N_words)}


{title:Examples}

{pstd}Click the commands in turn to run them.{p_end}

{p 8 12 2}{stata "tx webuse messages, clear":. tx webuse messages, clear}{p_end}
{p 8 12 2}{stata "tx normalize message, generate(clean) replace":. tx normalize message, generate(clean) replace}{p_end}


{title:Also see}

{pstd}
{helpb tx_webuse:tx webuse}, {helpb tx_import:tx import}, {helpb tx_gleanly:tx gleanly}, {helpb tx_set:tx set}, {helpb tx_reshape:tx reshape}, {helpb tx_token:tx token}, {helpb tx_dtm:tx dtm}, {helpb tx_export:tx export}, {helpb tx_language:tx language}, {helpb tx_spell:tx spell}, {helpb tx_exercise:tx exercise}; {helpb txtopical:all commands by topic}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
