{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##vectors:[TX-4.7] Word vectors and networks}

{pstd}{* txweb}On the web: {browse "https://txcommands.org/reference/blockmodel.html":this command}. Worked examples with results: {browse "https://txcommands.org/tutorial-discourse.html":Tutorial 21, Text networks and discourse networks}.{p_end}

{title:Title}

{p 4 8 2}{cmd:tx blockmodel} {hline 2} Mixed-membership stochastic blockmodel: blocks of nodes from their links

{title:Syntax}

{p 8 16 2}{cmd:tx blockmodel} {it:fromvar} {it:tovar} {ifin}{cmd:,} {opt k(#)} {opt frame(name)} [{opt undir:ected} {opt alpha(#)} {opt pri:or(# #)} {opt maxit:er(#)} {opt start:s(#)} {opt seed(#)} {opt replace}]

{title:Names in the syntax}{* txnames}

{phang}{cmd:frame(name)} is a name you choose for a new Stata frame, a second dataset in memory, that receives the results; look at it with {cmd:frame} {it:name}{cmd:: list}. Your data stay as they are. {opt replace} overwrites a frame of that name.{p_end}

{title:Description}

{pstd}
{cmd:tx blockmodel} answers the question: which nodes of a network play similar roles? The data are a list of links, one
per observation: who is tied to whom. The nodes are the values of the two variables. A blockmodel says that nodes belong
to {it:blocks} and that how likely a tie is depends only on the blocks. In the mixed-membership version used here
(Airoldi, Blei, Fienberg and Xing 2008) a node may belong to several blocks: it takes one side for one partner and
another for the next.

{title:When to use it}

{pstd}
Use it when you have a network, for instance from {helpb tx_discourse:tx discourse} or {helpb tx_network:tx network},
and want groups of nodes defined by their pattern of ties, not only by being close to one another. The links are yes or
no: weights are not used. For other network measures and graphs use {cmd:nwcommands}.

{title:Options}

{phang}{it:fromvar} {it:tovar} the two ends of each link. Links listed twice count once; a link from a node to itself
and rows with a missing end are ignored.{p_end}

{phang}{opt k(#)} number of blocks, 2 to 50, and no more than the number of nodes. Required.{p_end}

{phang}{opt frame(name)} frame with one row per node. Required.{p_end}

{phang}{opt undir:ected} a link has no direction; default: from {it:fromvar} to {it:tovar}.{p_end}

{phang}{opt alpha(#)} prior of a node's shares; default 0.1. Larger values make nodes more mixed.{p_end}

{phang}{opt pri:or(# #)} Beta prior of a link probability, for links and for non-links; default 1 1.{p_end}

{phang}{opt maxit:er(#)} sweeps of the sampler, at least 20; default 500. The second half is averaged.{p_end}

{phang}{opt start:s(#)} runs from different random starts; the best fitting one is kept; default 5.{p_end}

{phang}{opt seed(#)} seed of the random numbers; default 1.{p_end}

{phang}{opt replace} overwrites the frame.{p_end}

{title:How to read the output}

{pstd}
The first line gives the number of nodes, of links and the log likelihood (closer to zero fits better; compare only for
the same data). Then comes a matrix: the probability of a link from a block (row) to a block (column). Without direction
it is symmetric and only one half is printed. Blocks are numbered from the largest down. The frame holds:

{p2colset 5 22 24 2}{...}
{p2col:{it:node}}the node{p_end}
{p2col:{it:block}}the block with the largest share{p_end}
{p2col:{it:outdegree}}number of links from the node; without direction, its number of links{p_end}
{p2col:{it:indegree}}number of links to it{p_end}
{p2col:{it:share1}, ...}how far the node belongs to each block; the shares add up to 1{p_end}
{p2colreset}{...}

{title:A worked example}

{pstd}
The command under {it:Examples} expects your own list of links in variables {cmd:from} and {cmd:to}, such as the frame of
ties that {helpb tx_network:tx network} or {helpb tx_discourse:tx discourse} makes. It asks for three blocks and puts the
nodes into a frame {cmd:nodes}. Run it inside the frame with the links, for instance
{cmd:frame ties: tx blockmodel from to, k(3) frame(nodes) undirected}. Then read the matrix to see which blocks link to
which, and the shares to see who is mixed.

{title:What commonly goes wrong}

{phang}{bf:Weights are forgotten.} Every row is a link, however weak. Keep only the ties you want to count.{p_end}
{phang}{bf:A nearly complete network.} If almost every pair is linked there is no structure to find.{p_end}
{phang}{bf:The number of blocks is chosen for you by no one.} Try several values of {opt k()} and see which gives
groups you can explain.{p_end}
{phang}{bf:Near-equal shares.} A node with shares close to one another is not clearly in one block; do not read its
{it:block} as a finding.{p_end}
{phang}{bf:Large networks.} At most 5,000 nodes are allowed and a few hundred are comfortable.{p_end}

{title:Technical details}

{pstd}
The model is fitted by collapsed Gibbs sampling, which draws the block taken by each side of each pair in turn. Every
pair of nodes is looked at, linked or not, so the time grows with the square of the number of nodes.

{title:Stored results}

{p 4 4 2}{cmd:r(B)}, {cmd:r(N)}, {cmd:r(N_links)}, {cmd:r(loglik)}


{title:Examples}

{pstd}Click the commands in turn to run them.{p_end}

{p 8 12 2}{stata "tx webuse statements, clear":. tx webuse statements, clear}{p_end}
{p 8 12 2}{stata "tx discourse, actor(actor) concept(claim) agree(agrees) frame(ties) replace":. tx discourse, actor(actor) concept(claim) agree(agrees) frame(ties) replace}{p_end}
{p 8 12 2}{stata "frame ties: tx blockmodel from to, k(3) frame(nodes) undirected replace":. frame ties: tx blockmodel from to, k(3) frame(nodes) undirected replace}{p_end}


{title:Also see}

{pstd}
{helpb tx_vectors:tx vectors}, {helpb tx_similar:tx similar}, {helpb tx_compose:tx compose}, {helpb tx_analogy:tx analogy}, {helpb tx_embedreg:tx embedreg}, {helpb tx_network:tx network}, {helpb tx_discourse:tx discourse}; {helpb txtopical:all commands by topic}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
