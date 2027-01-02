{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##objects:[TX-4.9] Stored objects and utilities}

{pstd}{* txweb}On the web: {browse "https://txcommands.org/reference/version.html":this command}.{p_end}

{title:Title}

{p 4 8 2}{cmd:tx version} {hline 2} Report the version and check that the plugin loads

{title:Syntax}

{p 8 16 2}{cmd:tx version}

{title:Description}

{pstd}
{cmd:tx version} shows which version of {cmd:tx} is installed. The number comes from the plugin, the compiled program
that does the computing, so the command also checks that the plugin loads. Run it after installing, and quote the version
when you report results or a problem. To update, see {helpb tx_install:tx install}.

{title:How to read the output}

{pstd}
One line gives the version, the platform (operating system and processor) and the number of threads the machine reports,
for example {cmd:tx 0.9.0 (macos-arm64, 18 threads)}.

{title:Stored results}

{pstd}{cmd:tx version} stores the following in {cmd:r()}:

{p2colset 5 22 24 2}{...}
{p2col:{cmd:r(version)}}version of the plugin{p_end}
{p2col:{cmd:r(platform)}}operating system and processor{p_end}
{p2col:{cmd:r(protocol)}}interface number shared by ado files and plugin{p_end}
{p2col:{cmd:r(threads)}}threads the machine reports{p_end}
{p2colreset}{...}


{title:Examples}

{pstd}Click the commands in turn to run them.{p_end}

{p 8 12 2}{stata "tx version":. tx version}{p_end}


{title:Also see}

{pstd}
{helpb tx_dir:tx dir}, {helpb tx_describe:tx describe}, {helpb tx_drop:tx drop}, {helpb tx_save:tx save}, {helpb tx_use:tx use}, {helpb tx_install:tx install}, {helpb tx_menu:tx menu}; {helpb txtopical:all commands by topic}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
