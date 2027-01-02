{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##vectors:[TX-4.7] Word vectors and networks}

{title:Title}

{p 4 8 2}{cmd:tx discourse} {hline 2} Discourse networks from coded statements

{title:Syntax}

{p 8 16 2}{cmd:tx discourse} {ifin}{cmd:,} {opt act:or(varname)} {opt con:cept(varname)} {opt frame(name)} [{it:options}]

{p 8 16 2}{cmd:tx discourse code} [{it:textvar}] {cmd:using} {it:file.html} {ifin} [{cmd:,} {opt actor:s(list)} {opt con:cepts(list)} {opt code:book(filename)} {opt show(varlist)} {opt coder(name)} {opt sug:gest(frame)} {opt noopen} {opt replace}]

{p 8 16 2}{cmd:tx discourse import} {cmd:using} {it:file.csv}{cmd:,} {opt frame(name)} [{opt keep(varlist)} {opt replace}]

{p2colset 5 30 32 2}{...}
{p2col:{opt agr:ee(varname)}}1 if the actor agrees with the concept, 0 if not{p_end}
{p2col:{opt time(varname)}}date (or other number) of the statement{p_end}
{p2col:{opt net:work(type)}}{it:congruence} (default), {it:conflict}, {it:subtract} or {it:affiliation}{p_end}
{p2col:{opt nod:es(what)}}{it:actors} (default) or {it:concepts}{p_end}
{p2col:{opt norm:alize(how)}}{it:none} (default), {it:average}, {it:jaccard} or {it:cosine}{p_end}
{p2col:{opt w:indow(#)}}a separate network for every period of this length{p_end}
{p2col:{opt step(#)}}how far the window moves; default its length{p_end}
{p2col:{opt dec:ay(#)}}weigh shared positions down the further apart in time they were voiced{p_end}
{p2col:{opt replace}}replace the frame{p_end}
{p2colreset}{...}

{title:Coding statements}

{pstd}
{cmd:tx discourse code} writes a page that shows one document at a time in your browser. There you enter who says
something, about what, and whether they agree; a passage marked in the text is kept with the statement.
{opt actors()} and {opt concepts()} offer names to pick from, separated by {cmd:;}. {opt suggest(frame)} starts from
statements already found, for instance by {cmd:tx llm extract, many}: the frame needs the identifier, {it:actor},
{it:concept}, and {it:agree} (1 or 0) or {it:stance} (such as favor and against). A suggestion counts only once you
confirm it. {cmd:tx discourse import} reads the saved file into a frame with one observation per statement; {opt keep()}
brings along variables of the documents, such as the date for {opt time()}. Nothing is sent anywhere.

{title:Names in the syntax}{* txnames}

{phang}{cmd:frame(name)} is a name you choose for a new Stata frame, a second dataset in memory, that receives the results; look at it with {cmd:frame} {it:name}{cmd:: list}. Your data stay as they are. {opt replace} overwrites a frame of that name.{p_end}

{title:Description}

{pstd}
The data hold one observation per {it:statement}: an actor (a person or organisation) says something about a concept
(a claim, frame or policy), agreeing or disagreeing. Discourse network analysis (Leifeld 2017) turns such statements
into networks. The statements may be coded by hand, or with help from {helpb tx llm} and checked with
{helpb tx gold} and {helpb tx validate}.

{pstd}
{it:affiliation} ties actors to concepts, with the number of statements agreeing and disagreeing and their
difference as {it:weight}. In {it:congruence} two actors are tied by the number of positions they share (the same
concept with the same stance); in {it:conflict} by the number of concepts on which one agrees and the other does not;
{it:subtract} is congruence minus conflict, and its ties can be negative. With {opt nodes(concepts)}, concepts, each
taken once with agreement (+) and once with disagreement (-), are tied by the number of actors holding both.
Repeating a statement does not add weight.

{pstd}
Active actors tie to many others whatever they think. {opt normalize(average)} divides a tie by the average number
of different concepts the two actors spoke about; {it:cosine} divides by the square root of the product, and
{it:jaccard} by the number of positions either holds. With nodes(concepts) the roles of actors and concepts are
exchanged.

{pstd}
With {opt window(#)}, only statements from the same period make ties, and the frame has a variable {it:period}, the
start of each. The first period starts with the earliest statement. With {opt decay(#)}, each shared position adds
exp(-# x d), where d is the smallest time between a statement of the one and a statement of the other.

{pstd}
The frame holds {it:from}, {it:to} and {it:weight}, ready for {cmd:nwcommands} (installed separately). Actors
without any tie do not appear in it. The data in memory are not changed.

{title:Stored results}

{p 4 4 2}{cmd:r(N_ties)}, {cmd:r(N_statements)}, {cmd:r(N_actors)}, {cmd:r(N_concepts)}. {cmd:tx discourse code} and {cmd:import}: {cmd:r(filename)}, {cmd:r(N)} and {cmd:r(N_none)}

{title:Reference}

{pstd}
Leifeld, P. (2017). Discourse network analysis: policy debates as dynamic networks. In: The Oxford Handbook of
Political Networks, 301-326. Oxford University Press.


{title:Examples}

{pstd}Click a command to run it. Those that are not underlined need a file, model or package of your own.{p_end}

{p 8 12 2}{cmd:. tx discourse code using coding.html, actors(Government; Union) replace}{p_end}
{p 8 12 2}{cmd:. tx discourse import using coding_statements.csv, frame(st)}{p_end}
{p 8 12 2}{stata "tx webuse statements, clear":. tx webuse statements, clear}{p_end}
{p 8 12 2}{stata "tx discourse, actor(actor) concept(claim) agree(agrees) frame(ties) replace":. tx discourse, actor(actor) concept(claim) agree(agrees) frame(ties) replace}{p_end}
{p 8 12 2}{stata "frame ties: list in 1/10":. frame ties: list in 1/10}{p_end}


{title:Also see}

{pstd}
{helpb tx_vectors:tx vectors}, {helpb tx_similar:tx similar}, {helpb tx_compose:tx compose}, {helpb tx_analogy:tx analogy}, {helpb tx_embedreg:tx embedreg}, {helpb tx_network:tx network}, {helpb tx_blockmodel:tx blockmodel}; {helpb txtopical:all commands by topic}

{hline}
{pstd}{it:tx version 0.9.0, 31 December 2026} ({help tx_version:check your installed version}){p_end}{* txfooter}
