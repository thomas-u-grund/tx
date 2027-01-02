{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##objects:[TX-4.9] Stored objects and utilities}

{title:Title}

{p 4 8 2}{cmd:tx menu} {hline 2} Menu and dialog boxes

{title:Syntax}

{p 8 16 2}{cmd:tx menu} [{cmd:,} {opt perm:anently} {opt replace}]

{p2colset 5 30 32 2}{...}
{p2col:{opt perm:anently}}also add the menu at every start of Stata{p_end}
{p2col:{opt replace}}add the menu again, after {cmd:window menu clear}; without clearing first, everything is listed twice{p_end}
{p2colreset}{...}

{title:Description}

{pstd}
{cmd:tx menu} adds {bf:User > Text analysis} to Stata's menu bar, with an entry for every {cmd:tx} command. Each entry
opens a dialog box. Fields marked * must be filled in; the Submit button runs the command and leaves the box open, so
you can change something and run it again. The command appears in the Results window, ready to copy into a do-file.

{pstd}
A dialog box can also be opened by name, such as {cmd:db tx_freq}. With {cmd:nwcommands} installed, its menu
{bf:Network Analysis} stands next to this one.

{pstd}
{opt permanently} adds one line, {cmd:capture noisily tx menu}, to {it:profile.do}, which Stata runs when it starts; {helpb tx_install:tx install}
does this too. Stata runs only the first {it:profile.do} it finds, so the line is appended to yours if you have one (in Stata's own
folder, {it:Documents/Stata}, {it:SITE}, {it:PERSONAL} or {it:PLUS}), and nothing in it is changed; otherwise one is made in
your {it:PERSONAL} folder. The line is added once. Delete it to stop.


{title:Examples}

{pstd}Click a command to run it. Those that are not underlined need a file, model or package of your own.{p_end}

{p 8 12 2}{cmd:. tx menu}{p_end}
{p 8 12 2}{cmd:. db tx_freq}{p_end}


{title:Also see}

{pstd}
{helpb tx_dir:tx dir}, {helpb tx_describe:tx describe}, {helpb tx_drop:tx drop}, {helpb tx_save:tx save}, {helpb tx_use:tx use}, {helpb tx_version:tx version}, {helpb tx_install:tx install}; {helpb txtopical:all commands by topic}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
