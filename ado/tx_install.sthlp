{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##objects:[TX-4.9] Stored objects and utilities}

{pstd}{* txweb}On the web: {browse "https://txcommands.org/reference/install.html":this command}.{p_end}

{title:Title}

{p 4 8 2}{cmd:tx install} {hline 2} Install or update tx

{title:Syntax}

{p 8 16 2}{cmd:tx install} [{cmd:,} {opt from(string)} {opt lang:uages(list)} {opt nomenu}]

{title:Description}

{pstd}
{cmd:tx install} installs or updates everything that belongs to {cmd:tx}: the commands, the help files, the menu, the
plugins for models, the English tagger, the example data and the {cmd:gleanly} package that
{helpb tx_gleanly:tx gleanly} uses (a package of its own). Run it again to update. What cannot run on your computer is
reported and left out; the rest is still installed. {cmd:tx} itself must be installed once first; see
{helpb txinstall:[TX-2] Installation}.

{pstd}
It also adds the menu {bf:User > Text analysis}, now and at every start of Stata, as
{helpb tx_menu:tx menu, permanently} does: one line ({cmd:capture noisily tx menu}) in the {it:profile.do} that Stata
runs, or in a new one in your PERSONAL folder, added once, with a message naming the file. This happens with
{opt from()} and {opt languages()} too. A menu that is already there is left as it is, because Stata cannot replace one;
what an update changes in the menu shows when Stata is next started.

{pstd}
No {cmd:discard} and no restart are needed afterwards: the programs of {cmd:tx} that Stata holds in memory are dropped
and read again when used (your data and estimation results are not touched). An open dialog box keeps its old form until
you close Stata or type {cmd:discard}; if after an update a command says the plugin in memory does not match, restart
Stata.

{title:Options}

{phang}{opt from(string)} folder or web address of {cmd:tx}; default: where {cmd:tx} was installed from. The example
data are the folder {cmd:txdata} inside it (else one next to it). {cmd:gleanly} is taken from the folder
{cmd:gleanly/stata} beside it; when {opt from()} is a GitHub address of {cmd:tx}, from the same branch of the repository
{cmd:gleanly} of the same owner. If it is not in a local folder beside {cmd:tx}, it is left out.{p_end}

{phang}{opt lang:uages(list)} also the tagger and lemmas of these languages, or {cmd:all}: german french spanish italian
portuguese dutch swedish norwegian danish finnish russian; 3 to 10 MB each. English is always installed, and languages
you installed before are updated.{p_end}

{phang}{opt nomenu} do not add the menu.{p_end}

{title:How to read the output}

{pstd}
Each part is named as it is installed. At the end are the lists of what was installed or updated, what is not available
for your computer, and what failed, with the messages above.

{title:What commonly goes wrong}

{phang}{bf:No source known.} If Stata has no record of where {cmd:tx} came from, give it in {opt from()}.{p_end}
{phang}{bf:A part fails.} Read the message above the summary. The other parts are installed.{p_end}
{phang}{bf:Old plugin in memory.} Restart Stata.{p_end}

{title:Stored results}

{pstd}{cmd:r(installed)}, {cmd:r(failed)}, {cmd:r(unavailable)} (parts without a plugin for this computer, which are
left out), {cmd:r(from)}


{title:Examples}

{pstd}Click a command to run it. Those that are not underlined need a file, model or package of your own.{p_end}

{p 8 12 2}{cmd:. tx install}{p_end}


{title:Also see}

{pstd}
{helpb tx_dir:tx dir}, {helpb tx_describe:tx describe}, {helpb tx_drop:tx drop}, {helpb tx_save:tx save}, {helpb tx_use:tx use}, {helpb tx_version:tx version}, {helpb tx_menu:tx menu}; {helpb txtopical:all commands by topic}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
