*@ look
tx webuse statements, clear
list in 1/6, noobs
*@ congruence
tx discourse, actor(actor) concept(claim) agree(agrees) network(subtract) frame(ties) replace
frame ties: gsort -weight
frame ties: list, noobs sep(0)
*@ affiliation
tx discourse, actor(actor) concept(claim) agree(agrees) network(affiliation) frame(two) replace
frame two: list in 1/10, noobs sep(0)
*@ nwsetup
* nwcommands draws the networks. To install it once:
*     net install nwcommands, from(https://nwcommands.org/net/) replace
*     nwinstall, everything
capture which nwplot
if _rc {
    foreach p in ado1 ado2 ado3 {
        quietly net install nwcommands-`p', from(https://raw.githubusercontent.com/thomas-u-grund/nwcommands/main) replace
    }
}
*@ camps
frame change ties
nwfromedge from to weight, name(camps) undirected
nwplot camps, lab layout(stress)
graph export t13-camps.svg, replace
frame change default
*@ positions
frame change two
nwfromedge from to weight, name(positions) twomode
nwplot positions, lab layout(bipartite, vertical) plotregion(margin(r+18))
graph export t13-positions.svg, replace
frame change default
