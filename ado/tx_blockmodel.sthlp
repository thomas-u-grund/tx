{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##vectors:[TX-4.7] Word vectors and networks}

{title:Title}

{p 4 8 2}{cmd:tx blockmodel} {hline 2} Mixed-membership stochastic blockmodel: blocks of nodes from their links

{title:Syntax}

{p 8 16 2}{cmd:tx blockmodel} {it:fromvar} {it:tovar} {ifin}{cmd:,} {opt k(#)} {opt frame(name)} [{opt undir:ected} {opt alpha(#)} {opt pri:or(# #)} {opt maxit:er(#)} {opt start:s(#)} {opt seed(#)} {opt replace}]

{p2colset 5 30 32 2}{...}
{p2col:{opt k(#)}}number of blocks, 2 to 50{p_end}
{p2col:{opt frame(name)}}frame with one row per node: its block, degrees and shares of the blocks{p_end}
{p2col:{opt undir:ected}}a link has no direction; default: from {it:fromvar} to {it:tovar}{p_end}
{p2col:{opt alpha(#)}}prior of a node's shares; default 0.1. Larger values make nodes more mixed{p_end}
{p2col:{opt pri:or(# #)}}Beta prior of a link probability: links, non-links; default 1 1{p_end}
{p2col:{opt maxit:er(#)}}sweeps of the sampler; default 500. The second half is averaged{p_end}
{p2col:{opt start:s(#)}}runs from different starts; the best fitting is kept; default 5{p_end}
{p2col:{opt seed(#)}}seed; default 1{p_end}
{p2colreset}{...}

{title:Names in the syntax}{* txnames}

{phang}{cmd:frame(name)} is a name you choose for a new Stata frame, a second dataset in memory, that receives the results; look at it with {cmd:frame} {it:name}{cmd:: list}. Your data stay as they are. {opt replace} overwrites a frame of that name.{p_end}

{title:Description}

{pstd}
The data are a list of links, one per observation: who is tied to whom. The nodes are the values of the two
variables. A blockmodel says that nodes belong to blocks and that how likely a tie is depends only on the blocks. In
the mixed-membership version (Airoldi, Blei, Fienberg and Xing 2008) a node may belong to several blocks: it takes one
side for one partner and another for the next. It is fitted by collapsed Gibbs sampling. {cmd:r(B)} holds the
probability of a link from each block to each block.

{pstd}
Every pair of nodes is looked at, linked or not, so the time grows with the square of the number of nodes; at most
5,000 nodes are allowed, and a few hundred are comfortable. For other network measures and graphs use
{cmd:nwcommands}.

{title:Stored results}

{p 4 4 2}{cmd:r(B)}, {cmd:r(N)}, {cmd:r(N_links)}, {cmd:r(loglik)}


{title:Examples}

{pstd}Click a command to run it. Those that are not underlined need a file, model or package of your own.{p_end}

{p 8 12 2}{cmd:. tx blockmodel from to, k(3) frame(nodes)}{p_end}


{title:Also see}

{pstd}
{helpb tx_vectors:tx vectors}, {helpb tx_similar:tx similar}, {helpb tx_compose:tx compose}, {helpb tx_analogy:tx analogy}, {helpb tx_embedreg:tx embedreg}, {helpb tx_network:tx network}, {helpb tx_discourse:tx discourse}; {helpb txtopical:all commands by topic}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
