{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##measure:[TX-2.3] Measure}

{title:Title}

{p 4 8 2}{cmd:tx geocode} {hline 2} Coordinates for place names

{title:Syntax}

{p 8 16 2}{cmd:tx geocode} {it:namevar} {ifin}{cmd:,} {opt gaz:etteer(file)} [{opt gen:erate(stub)} {opt coun:tries(codes)} {opt replace}]

{p2colset 5 30 32 2}{...}
{p2col:{opt gaz:etteer(file)}}a file of places in the format of GeoNames{p_end}
{p2col:{opt gen:erate(stub)}}what the new variables begin with; default {cmd:geo_}{p_end}
{p2col:{opt coun:tries(codes)}}look only in these countries, given by their two-letter codes, as {cmd:countries(GB IE)}{p_end}
{p2col:{opt replace}}replace the variables if they exist{p_end}
{p2colreset}{...}

{title:Description}

{pstd}
Looks every name up in a gazetteer on this computer and adds {it:geo_lat}, {it:geo_lon}, {it:geo_name} (the gazetteer's
name), {it:geo_country}, {it:geo_pop} (inhabitants) and {it:geo_n} (how many places bear the name; 0 if none does).
Case, a leading "the" and a possessive ending make no difference. The names can be any, for example those
{helpb tx_annotate:tx annotate, entities()} found to be places.

{pstd}
tx does not come with a gazetteer. The files of {browse "https://download.geonames.org/export/dump/":GeoNames}
(licence CC BY 4.0: say where the coordinates come from) have the format read here: download, for example,
{it:cities15000.zip} (towns of 15,000 inhabitants or more) and unzip it. Those files hold towns and cities
{bf:only}: countries, regions and rivers are not found in them, or are taken for a town of the same name. The dump of
one country ({it:GB.zip}) holds everything in it.

{title:Ambiguous names}

{pstd}
Many names belong to several places, and many are also the names of people. {cmd:tx geocode} takes the place with most
inhabitants among those whose own name it is, and only where there is none, among those that have it as another name.
That is often right for a capital and wrong for the village a speaker means: London in Ontario is taken for London in
England, Perth in Scotland for Perth in Australia, and a country such as {it:Jersey} or a person such as
{it:Washington} may end up as a town somewhere else. Restrict {opt countries()} where you can, look at the names with
{it:geo_n} above 1, count how often each name occurs and check the frequent ones, and correct them by hand before
you map or count.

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
