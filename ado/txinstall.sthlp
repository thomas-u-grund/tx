{smcl}
{* *! version 0.9.0  31dec2026}{...}

{phang}
{help tx:TX-5} {hline 2} Installation

{title:Requirements}

{pstd}
Stata 17 or later. On a Mac, local AI models ({cmd:tx setup}, {cmd:tx embed}, {cmd:tx classify}) need Apple silicon and
macOS 13.3 or later; they are built for Linux and Windows too. Coding with a language model and reading
PDF files work on macOS (PDF: 13 or later) and Windows; language model coding also on Linux. Reading scanned pages needs
macOS on Apple silicon. Collecting texts with {cmd:gleanly} has been used mainly on macOS.
{cmd:tx} has been used mainly on macOS; on Linux and Windows the test suite passes, with less practical use.

{title:Installing}

{pstd}
Type in Stata:

{p 8 12 2}{cmd:. net install tx, from("https://raw.githubusercontent.com/thomas-u-grund/tx/main/") replace}{p_end}
{p 8 12 2}{cmd:. tx install}{p_end}

{pstd}
The second line gets everything and adds the menu (see {helpb tx_menu:tx menu}); type it again to update. See {helpb tx_install:tx install}. Then check that the plugin
loads:

{p 8 12 2}{stata "tx version":. tx version}{p_end}

{title:Also see}

{pstd}{helpb txstart:[TX-4] Getting started}, {helpb tx_setup:tx setup}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
