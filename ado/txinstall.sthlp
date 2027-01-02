{smcl}
{* *! version 0.9.0  31dec2026}{...}

{phang}
{help tx:TX-5} {hline 2} Installation

{title:Requirements}

{pstd}
Stata 17 or later. A few things need more:

{p2colset 5 32 34 2}{...}
{p2col:{it:For}}{it:Also needs}{p_end}
{p2line}
{p2col:Local AI models}model files ({helpb tx_setup:tx setup}); on a Mac, Apple silicon and macOS 13.3 or later;
also built for Linux and Windows{p_end}
{p2col:Coding with an AI model}macOS, Linux or Windows; Claude or OpenAI (paid) or the free program Ollama
({helpb tx_llm:tx llm}){p_end}
{p2col:PDF files}macOS 13 or later, or Windows; scanned pages: Mac with Apple silicon only{p_end}
{p2col:{cmd:tx view}}a web browser{p_end}
{p2col:{cmd:tx gleanly}}the package {cmd:gleanly}, which {cmd:tx install} takes from its own repository{p_end}
{p2colreset}{...}

{pstd}
{cmd:tx} has been used mainly on macOS. On Windows the tests passed before {cmd:tx view} was added; on Linux (Ubuntu
22.04) the installation and first steps have been checked, and the full tests last passed on the version of
28 December 2026. It has had little practical use on either. The paid AI services have only been imitated in tests.

{title:Installing}

{pstd}
Type in Stata. The compiled plugins come with it, so there is nothing to build.

{p 8 12 2}{cmd:. net install tx, from("https://txcommands.org/net/") replace}{p_end}
{p 8 12 2}{cmd:. tx install}{p_end}

{pstd}
The second line gets everything and adds the menu {bf:User > Text analysis} (see {helpb tx_menu:tx menu};
{cmd:tx install, nomenu} leaves it out). Type it again to update. Taggers and lemmas for other languages come with
{cmd:tx install, languages(german french)} or {cmd:languages(all)}. See {helpb tx_install:tx install}. Then check that
the plugin loads:

{p 8 12 2}{stata "tx version":. tx version}{p_end}

{title:Also see}

{pstd}{helpb txstart:[TX-4] Getting started}, {helpb tx_setup:tx setup},
{browse "https://txcommands.org/install.html":the installation page on the website}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
