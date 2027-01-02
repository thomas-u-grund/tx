{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##objects:[TX-4.9] Stored objects and utilities}

{title:Title}

{p 4 8 2}{cmd:tx install} {hline 2} Install or update tx

{title:Syntax}

{p 8 16 2}{cmd:tx install} [{cmd:,} {opt from(string)} {opt lang:uages(list)} {opt nomenu}]

{p2colset 5 30 32 2}{...}
{p2col:{opt from(string)}}folder or web address of {cmd:tx}; by default where {cmd:tx} was installed from{p_end}
{p2col:{opt lang:uages(list)}}also the tagger and lemmas of these languages, or {cmd:all}: german french spanish italian
portuguese dutch swedish norwegian danish finnish russian; 3 to 10 MB each. English is always installed{p_end}
{p2col:{opt nomenu}}do not add the menu; see below{p_end}
{p2colreset}{...}

{title:Description}

{pstd}
{cmd:tx install} installs or updates everything that belongs to {cmd:tx}: the commands, the help files, the models'
plugins, the example data and the {cmd:gleanly} package that {helpb tx_gleanly:tx gleanly} uses (a package of its own). Run it again to update. What cannot run on your computer is reported and left out; the
rest is still installed. The example data are the folder {cmd:txdata} inside that of {cmd:tx} (else one next to it). {cmd:gleanly} is taken from
the folder {cmd:gleanly/stata} beside that of {cmd:tx}; when {opt from()} is a GitHub address of {cmd:tx}, from the same branch of the repository
{cmd:gleanly} of the same owner.
{pstd}
It also adds the menu {bf:User > Text analysis}, now and at every start of Stata, as {helpb tx_menu:tx menu, permanently} does:
one line ({cmd:capture noisily tx menu}) in the {it:profile.do} of your PERSONAL folder, or in the one Stata runs, added
once, with a message naming the file. This happens with {opt from()} and {opt languages()} too. {opt nomenu} skips it. A menu that is already there is left as it is,
because Stata cannot replace one; what an update changes in the menu shows when Stata is next started.

{pstd}
No {cmd:discard} and no restart are needed afterwards: the programs of {cmd:tx} that Stata holds in memory are dropped and read
again when used (your data and estimation results are not touched). An open dialog box keeps its old form until you close Stata
or type {cmd:discard}; if after an update a command says the plugin in memory does not match, restart Stata.

{pstd}
{cmd:tx} itself must be installed once first; see {helpb txinstall:[TX-2] Installation}.

{title:Stored results}

{pstd}{cmd:r(installed)}, {cmd:r(failed)}, {cmd:r(unavailable)} (parts without a plugin for this computer, which are left out), {cmd:r(from)}


{title:Examples}

{pstd}Click a command to run it. Those that are not underlined need a file, model or package of your own.{p_end}

{p 8 12 2}{cmd:. tx install}{p_end}


{title:Also see}

{pstd}
{helpb tx_dir:tx dir}, {helpb tx_describe:tx describe}, {helpb tx_drop:tx drop}, {helpb tx_save:tx save}, {helpb tx_use:tx use}, {helpb tx_version:tx version}, {helpb tx_menu:tx menu}; {helpb txtopical:all commands by topic}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
