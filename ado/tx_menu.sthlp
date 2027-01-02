{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##objects:[TX-4.9] Stored objects and utilities}

{pstd}{* txweb}On the web: {browse "https://txcommands.org/reference/menu.html":this command}.{p_end}

{title:Title}

{p 4 8 2}{cmd:tx menu} {hline 2} Menu and dialog boxes

{title:Syntax}

{p 8 16 2}{cmd:tx menu} [{cmd:,} {opt perm:anently} {opt replace}]

{title:Description}

{pstd}
{cmd:tx menu} adds {bf:User > Text analysis} to Stata's menu bar, for work with the mouse. Its submenus hold entries for
the {cmd:tx} commands, from loading texts to topic models, pictures and coding, and for the help pages
{helpb txstart} and {helpb txtopical}. Each command entry opens a dialog box. Fields marked * must be filled in; the
Submit button runs the command and leaves the box open, so you can change something and run it again. The command appears
in the Results window, ready to copy into a do-file.

{pstd}
A dialog box can also be opened by name, such as {cmd:db tx_freq}. With {cmd:nwcommands} installed, its menu
{bf:Network Analysis} stands next to this one. {helpb tx_install:tx install} adds the menu for you.

{title:Options}

{phang}{opt perm:anently} also add the menu at every start of Stata. One line, {cmd:capture noisily tx menu}, is added to
{it:profile.do}, which Stata runs when it starts. Stata runs only the first {it:profile.do} it finds, so the line is
appended to yours if you have one (in Stata's own folder, {it:Documents/Stata}, {it:SITE}, {it:PERSONAL} or {it:PLUS}),
and nothing in it is changed; otherwise one is made in your {it:PERSONAL} folder. The line is added once. Delete it to
stop.{p_end}

{phang}{opt replace} add the menu again, after {cmd:window menu clear}; without clearing first, everything is listed
twice.{p_end}

{title:What commonly goes wrong}

{phang}{bf:No menu appears.} Menus exist only in windowed Stata, not in the console or in batch mode.{p_end}
{phang}{bf:The menu did not change after an update.} Stata cannot replace a menu entry. Start Stata again.{p_end}


{title:Examples}

{pstd}Click a command to run it. Those that are not underlined need a file, model or package of your own.{p_end}

{p 8 12 2}{cmd:. tx menu}{p_end}
{p 8 12 2}{cmd:. db tx_freq}{p_end}


{title:Also see}

{pstd}
{helpb tx_dir:tx dir}, {helpb tx_describe:tx describe}, {helpb tx_drop:tx drop}, {helpb tx_save:tx save}, {helpb tx_use:tx use}, {helpb tx_version:tx version}, {helpb tx_install:tx install}; {helpb txtopical:all commands by topic}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
