{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##measure:[TX-4.3] Measure}

{pstd}{* txweb}On the web: {browse "https://txcommands.org/reference/geocode.html":this command}. Worked examples with results: {browse "https://txcommands.org/tutorial-local-models.html":Tutorial 17, Local AI models, step by step}.{p_end}

{title:Title}

{p 4 8 2}{cmd:tx geocode} {hline 2} Coordinates for place names

{title:Syntax}

{p 8 16 2}{cmd:tx geocode} {it:namevar} {ifin}{cmd:,} {opt gaz:etteer(file)} [{opt gen:erate(stub)} {opt coun:tries(codes)} {opt replace}]

{title:Description}

{pstd}
{cmd:tx geocode} answers the question: where are the places my texts name? You give it a variable of place names and a
gazetteer, a file listing places with their coordinates, and it adds latitude, longitude and a few facts about each
place. Everything happens on your computer.

{title:When to use it}

{pstd}
Use it to put the places in your texts, or in a survey or register, on a map ({helpb tx_plot:tx plot}) or to add
information by location. The names can be any, for example those {helpb tx_annotate:tx annotate, entities()} found to be
places. It matches names exactly; for misspelt names clean them first, for instance with
{helpb tx_strdist:tx strdist}.

{title:The gazetteer}

{pstd}
tx does not come with a gazetteer. The files of {browse "https://download.geonames.org/export/dump/":GeoNames}
(licence CC BY 4.0: say where the coordinates come from) have the format read here: download, for example,
{it:cities15000.zip} (towns of 15,000 inhabitants or more) and unzip it. Those files hold towns and cities
{bf:only}: countries, regions and rivers are not found in them, or are taken for a town of the same name. The dump of
one country ({it:GB.zip}) holds everything in it.

{title:Options}

{phang}{it:namevar} is the string variable with the names.{p_end}

{phang}{opt gazetteer(file)} is required: a file of places in the format of GeoNames, 19 columns separated by tabs.{p_end}

{phang}{opt generate(stub)} what the new variables begin with; default {cmd:geo_}.{p_end}

{phang}{opt countries(codes)} look only in these countries, given by their two-letter codes, as {cmd:countries(GB IE)}.
Use it whenever you know where your places are: it removes most mistakes.{p_end}

{phang}{opt replace} replaces the variables if they exist.{p_end}

{title:Ambiguous names}

{pstd}
Many names belong to several places, and many are also the names of people. {cmd:tx geocode} takes the place with most
inhabitants among those whose own name it is, and only where there is none, among those that have it as another name.
That is often right for a capital and wrong for the village a speaker means: London in Ontario is taken for London in
England, Perth in Scotland for Perth in Australia, and a country such as {it:Jersey} or a person such as
{it:Washington} may end up as a town somewhere else. Restrict {opt countries()} where you can, look at the names with
{it:geo_n} above 1, count how often each name occurs and check the frequent ones, and correct them by hand before
you map or count.

{title:How to read the output}

{pstd}
The screen says how many names were looked up, found and not found, and warns if some names belong to more than one
place. The new variables are:

{p2colset 5 24 26 2}{...}
{p2col:{it:geo_lat}, {it:geo_lon}}latitude and longitude{p_end}
{p2col:{it:geo_name}}the name in the gazetteer{p_end}
{p2col:{it:geo_country}}the two-letter country code{p_end}
{p2col:{it:geo_pop}}inhabitants{p_end}
{p2col:{it:geo_n}}how many places bear the name; 0 if none does{p_end}
{p2colreset}{...}

{pstd}
Observations without a name, or left out by {it:if} or {it:in}, are missing. Case, a leading "the" and a possessive
ending make no difference.

{title:A worked example}

{pstd}
The commands under {it:Examples} below need a GeoNames file of your own, so you have to download it first. The first
looks the names in the variable {cmd:name} up and adds the variables above; the second draws a map of the places found,
labelled with their names. As an illustration we took the names that {cmd:tx annotate, entities()} found in the
inaugural addresses and kept those of kind place: 720 mentions, of which 104 were found with a copy of
{it:cities15000.txt}, and 41 of those names belong to more than one place. The frequent ones, {it:America},
{it:United States} and {it:Europe}, are not towns and are not found, as they should be. {it:Washington} is found, but
as one of 5 places of that name. Results with a newer file may differ a little.

{title:What commonly goes wrong}

{phang}{bf:Countries and regions missing.} The city files hold no countries. Use another file or code them by hand.{p_end}
{phang}{bf:The wrong namesake.} See above; check {it:geo_n}.{p_end}
{phang}{bf:People taken for places.} A surname may also be a town.{p_end}
{phang}{bf:Forgetting the credit.} GeoNames asks to be named as the source.{p_end}

{title:Technical details}

{pstd}
A name is matched to the gazetteer's name and its plain ASCII form first, and only if no place has it as its own name,
to the alternative names.

{title:Stored results}

{p 4 4 2}{cmd:r(N)} (names looked up), {cmd:r(N_found)} and {cmd:r(N_ambiguous)}


{title:Examples}

{pstd}Click a command to run it. Those that are not underlined need a file, model or package of your own.{p_end}

{p 8 12 2}{cmd:. tx geocode name, gazetteer(cities15000.txt)}{p_end}
{p 8 12 2}{cmd:. tx plot map geo_lon geo_lat if geo_n > 0, label(name)}{p_end}


{title:Also see}

{pstd}
{helpb tx_dict:tx dict}, {helpb tx_dictlearn:tx dictlearn}, {helpb tx_sentiment:tx sentiment}, {helpb tx_sim:tx sim}, {helpb tx_strdist:tx strdist}, {helpb tx_reuse:tx reuse}, {helpb tx_dup:tx dup}, {helpb tx_annotate:tx annotate}, {helpb tx_tagger:tx tagger}, {helpb tx_assoc:tx assoc}; {helpb txtopical:all commands by topic}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
