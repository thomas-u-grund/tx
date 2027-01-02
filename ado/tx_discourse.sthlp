{smcl}
{* *! version 0.9.0  31dec2026}{...}
{helpb txtopical##vectors:[TX-4.7] Word vectors and networks}

{pstd}{* txweb}On the web: {browse "https://txcommands.org/reference/discourse.html":this command}. Worked examples with results: {browse "https://txcommands.org/tutorial-discourse.html":Tutorial 21, Text networks and discourse networks}.{p_end}

{title:Title}

{p 4 8 2}{cmd:tx discourse} {hline 2} Discourse networks from coded statements

{title:Syntax}

{p 8 16 2}{cmd:tx discourse} {ifin}{cmd:,} {opt act:or(varname)} {opt con:cept(varname)} {opt frame(name)} [{it:options}]

{p 8 16 2}{cmd:tx discourse code} [{it:textvar}] {cmd:using} {it:file.html} {ifin} [{cmd:,} {opt actor:s(list)} {opt con:cepts(list)} {opt code:book(filename)} {opt show(varlist)} {opt coder(name)} {opt sug:gest(frame)} {opt noopen} {opt replace}]

{p 8 16 2}{cmd:tx discourse import} {cmd:using} {it:file.csv}{cmd:,} {opt frame(name)} [{opt keep(varlist)} {opt replace}]

{title:Names in the syntax}{* txnames}

{phang}{cmd:frame(name)} is a name you choose for a new Stata frame, a second dataset in memory, that receives the results; look at it with {cmd:frame} {it:name}{cmd:: list}. Your data stay as they are. {opt replace} overwrites a frame of that name.{p_end}

{title:Description}

{pstd}
{cmd:tx discourse} answers the question: who agrees with whom, and on what? The data hold one observation per
{it:statement}: an actor (a person or organisation) says something about a concept (a claim, frame or policy), agreeing
or disagreeing. Discourse network analysis (Leifeld 2017) turns such statements into networks. There are three forms:

{phang}{cmd:tx discourse code} writes a page on which you code statements by hand in your browser.{p_end}
{phang}{cmd:tx discourse import} reads the saved codes into a frame.{p_end}
{phang}{cmd:tx discourse} without a subcommand makes a network from statements.{p_end}

{pstd}
The data in memory are not changed by any of them.

{title:When to use it}

{pstd}
Use it for debates: newspaper coverage, hearings, party statements, where the question is which actors share positions
and form camps. The statements may be coded by hand, or with help from {helpb tx_llm:tx llm} and checked with
{helpb tx_gold:tx gold} and {helpb tx_validate:tx validate}. For networks of texts or words by what they share, use
{helpb tx_network:tx network}.

{title:Coding statements}

{pstd}
{cmd:tx discourse code} writes a page that shows one document at a time. There you enter who says something, about what,
and whether they agree; a passage marked in the text is kept with the statement. In windowed Stata the page opens by
itself. Press {it:Save statements} when you are done. {cmd:tx discourse import} reads the saved file into a frame with
one observation per statement. Nothing is sent anywhere. The page holds the texts, so keep it as you keep them. The
documents must be declared with {helpb tx_set:tx set}; at most 5,000 fit on one page.

{title:Options}

{pstd}{it:For} {cmd:tx discourse code}

{phang}{it:textvar} the text to show; default: the declared text.{p_end}

{phang}{cmd:using} {it:file.html} the page to write; {cmd:.html} is added if you give no extension.{p_end}

{phang}{opt actor:s(list)} names to pick from, separated by {cmd:;}.{p_end}

{phang}{opt con:cepts(list)} concepts to pick from, separated by {cmd:;}.{p_end}

{phang}{opt code:book(filename)} a text file with your coding rules, shown on the page.{p_end}

{phang}{opt show(varlist)} variables to show with each document.{p_end}

{phang}{opt coder(name)} name of the coder, kept with the statements.{p_end}

{phang}{opt sug:gest(frame)} statements already found, for instance by {cmd:tx llm extract}: the frame needs the
identifier, {it:actor}, {it:concept}, and {it:agree} (1 or 0) or {it:stance} (such as favor and against). A suggestion
counts only once you confirm it.{p_end}

{phang}{opt noopen} do not open the page.{p_end}

{phang}{opt replace} overwrite the page.{p_end}

{pstd}{it:For} {cmd:tx discourse import}

{phang}{cmd:using} {it:file.csv} the file saved by the page; if it is not in the working folder, the Downloads folder is
searched.{p_end}

{phang}{opt frame(name)} the new frame of statements. Required.{p_end}

{phang}{opt keep(varlist)} variables of the documents to bring along, such as the date for {opt time()}.{p_end}

{phang}{opt replace} overwrite the frame.{p_end}

{pstd}{it:For the networks}

{phang}{opt act:or(varname)} who spoke. Required.{p_end}

{phang}{opt con:cept(varname)} about what. Required.{p_end}

{phang}{opt frame(name)} the new frame of ties. Required.{p_end}

{phang}{opt agr:ee(varname)} 1 if the actor agrees with the concept, 0 if not. Without it every statement counts as
agreeing.{p_end}

{phang}{opt time(varname)} date or other number of the statement.{p_end}

{phang}{opt net:work(type)} {it:congruence} (default), {it:conflict}, {it:subtract} or {it:affiliation}, see below.
{it:conflict} and {it:subtract} need {opt agree()}.{p_end}

{phang}{opt nod:es(what)} {it:actors} (default) or {it:concepts}; with {it:concepts} only {it:congruence}.{p_end}

{phang}{opt norm:alize(how)} {it:none} (default), {it:average}, {it:jaccard} (congruence only) or {it:cosine}. Not for
affiliation.{p_end}

{phang}{opt w:indow(#)} a separate network for every period of this length, in the units of {opt time()}.{p_end}

{phang}{opt step(#)} how far the window moves; default its length, so that periods do not overlap.{p_end}

{phang}{opt dec:ay(#)} weigh shared positions down the further apart in time they were voiced. Needs {opt time()}.{p_end}

{phang}{opt replace} overwrite the frame.{p_end}

{title:How to read the output}

{pstd}
On screen are the number of ties, the network, and the counts of statements, actors and concepts. The frame holds
{it:from}, {it:to} and {it:weight}, ready for {cmd:nwcommands} (installed separately). Actors without any tie do not
appear in it. The four networks are:

{p2colset 5 22 24 2}{...}
{p2col:{it:congruence}}two actors are tied by the number of positions they share (the same concept with the same
stance){p_end}
{p2col:{it:conflict}}by opposite statements on the same concept, one agreeing and the other disagreeing. A concept
counts twice if each of the two has done both (as in Leifeld 2017, where both directions are added){p_end}
{p2col:{it:subtract}}congruence minus conflict; ties can be negative{p_end}
{p2col:{it:affiliation}}ties actors to concepts; the frame also has {it:agree} and {it:disagree}, and {it:weight} is
their difference{p_end}
{p2colreset}{...}

{pstd}
With {opt nodes(concepts)}, concepts, each taken once with agreement (+) and once with disagreement (-), are tied by the
number of actors holding both. With {opt window()} the frame also has {it:period}, the start of each period. In the
one-mode networks, repeating a statement does not add weight; affiliation counts every statement.

{pstd}
{cmd:tx discourse import} gives a frame with the identifier, {it:actor}, {it:concept}, {it:agree}, {it:quote},
{it:coder} and the variables of {opt keep()}, and says how many documents were read and held no statement.

{title:A worked example}

{pstd}
The first two commands under {it:Examples} write a coding page with two actors offered, and read what you saved; they
need a dataset of documents and your own coding. The other three use invented claims in an energy debate: 90 statements
by 6 actors on 3 concepts. The congruence network has 11 ties. The Climate Alliance and the Greens share 3 positions,
as do the Coal Lobby and the Miners' Union.

{pstd}
Adding {cmd:network(subtract) normalize(average)} gives 15 ties, one for every pair of actors. The weight is -1 for the
Climate Alliance and the Coal Lobby, who oppose each other on all three claims, and 1 for the Climate Alliance and the
Greens, who agree on all three. With
{cmd:network(affiliation)} there are 18 ties; the Climate Alliance rejects {it:coal jobs first} in 9 statements and
never agrees, so the weight is -9.

{title:What commonly goes wrong}

{phang}{bf:Active actors look central.} Those who say much tie to many others whatever they think. Use
{opt normalize()}.{p_end}
{phang}{bf:Disagreement is invisible.} Congruence shows only what is shared. Look at {it:conflict} or {it:subtract}
too.{p_end}
{phang}{bf:Spellings.} {it:Greens} and {it:The Greens} are two actors. Clean the names first.{p_end}
{phang}{bf:Too long a period.} Pooling many years ties actors who never answered one another. Use {opt window()} or
{opt decay()}.{p_end}
{phang}{bf:Changed texts.} {cmd:import} stops if the text of a coded document has changed since the page was made.{p_end}

{title:Technical details}

{pstd}
{opt normalize(average)} divides a tie by the average number of different concepts the two actors spoke about;
{it:cosine} divides by the square root of the product of the numbers of positions they hold, and {it:jaccard} by the
number of positions either holds. With {opt nodes(concepts)} the roles of actors and concepts are exchanged. With
{opt window(#)}, only statements from the same period make ties, and the first period starts with the earliest
statement. With {opt decay(#)}, each shared position adds exp(-# x d), where d is the smallest time between a statement
of the one and a statement of the other. Statements with a missing actor, concept, stance or time are left out.

{title:Stored results}

{p 4 4 2}For networks {cmd:r(N_ties)}, {cmd:r(N_statements)}, {cmd:r(N_actors)}, {cmd:r(N_concepts)}.
{cmd:tx discourse code}: {cmd:r(N)} documents and {cmd:r(filename)}. {cmd:tx discourse import}: {cmd:r(N)} statements
and {cmd:r(N_none)}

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
