*@ ties
tx webuse statements, clear
tx discourse, actor(actor) concept(claim) agree(agrees) network(congruence) frame(ties) replace
frame change ties
list in 1/6, noobs
*@ blocks
* keep the pairs who agree on at least two claims
tx blockmodel from to if weight >= 2, k(2) undirected frame(nodes) replace
*@ nodes
frame nodes: list node block share1 share2, noobs sep(0)
*@ nwsetup
* nwcommands draws the network. To install it once:
*     net install nwcommands, from(https://nwcommands.org/net/) replace
*     nwinstall, everything
capture which nwplot
if _rc {
    foreach p in ado1 ado2 ado3 {
        quietly net install nwcommands-`p', from(https://raw.githubusercontent.com/thomas-u-grund/nwcommands/main) replace
    }
}
*@ plot
* draw the pairs the model used, coloured by block
frame copy ties strong, replace
frame change strong
keep if weight >= 2
nwfromedge from to weight, name(blocks) undirected
frlink 1:1 _nwnode, frame(nodes node)
frget block, from(nodes)
nwplot blocks, lab layout(stress) color(block)
graph export t18-blocks.svg, replace
frame change ties
*@ stable
* other starting points, with the same pairs
forvalues s = 2/4 {
    quietly tx blockmodel from to if weight >= 2, k(2) undirected seed(`s') frame(n`s') replace
    frame n`s': list node block, noobs sep(0)
}
* and with every pair, also those who agree on one claim only
tx blockmodel from to, k(2) undirected frame(all) replace
frame all: list node block share1 share2, noobs sep(0)
*@ nubbi
* invented notes: some about one country, some about two
frame change default
clear
set seed 3
input str8 (a b) str80 words
"north" "" "wheat farm harvest cattle soil tractor"
"south" "" "wheat cattle soil farm harvest tractor"
"east" "" "steel factory engine machine export mill"
"west" "" "engine steel mill factory machine export"
"north" "south" "treaty trade partner aid visit friendship"
"north" "east" "border troops dispute protest warning sanctions"
"east" "west" "treaty partner visit trade friendship aid"
"south" "west" "dispute sanctions troops border warning protest"
end
expand 25
generate int docid = _n
generate str200 text = ""
* each note draws twelve words from what its countries, or their relation, are known for
generate str200 pool = words
forvalues e = 1/4 {
    local c : word `e' of north south east west
    local list = words[`e']
    replace pool = pool + " " + "`list'" if b != "" & (a == "`c'" | b == "`c'")
}
forvalues i = 1/12 {
    replace text = text + " " + word(pool, 1 + int(runiform() * wordcount(pool)))
}
tx set text, id(docid)
tx dtm, name(n) replace
tx nubbi, dtm(n) entities(a b) k(2) frame(countries) pairs(relations)
*@ pairs
frame countries: list entity topic1 topic2, noobs
frame relations: list, noobs
