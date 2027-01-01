*@ setup
tx setup bge_small, download
tx setup nli_en, download
*@ zero
import delimited using residents.csv, clear varnames(1) encoding(utf-8)
tx set comment, id(id)
tx classify, model(nli_en) categories("roads and traffic" "buses" "parks" "libraries") template("This comment is about {}.") generate(z_)
list comment z_class in 1/8, noobs string(70)
tabulate z_class
*@ explain
tx explain in 1, model(nli_en) categories("roads and traffic" "buses" "parks" "libraries") template("This comment is about {}.") frame(why) replace
frame why: gsort -weight
frame why: list word weight in 1/6, noobs
*@ topics
tx embed, model(bge_small) name(r) maxlength(256)
tx topics, emb(r) generate(topic) strength(close) stability(5) seed(1)
*@ topicsread
gsort topic -close
by topic: list comment if _n <= 2, noobs string(75)
*@ finetune
tx webuse messages, clear
tx gold sample, n(400) generate(gold) seed(1)
generate byte hand = truth if gold
label values hand yesno
tx finetune hand, model(bge_small) saving(complaints.gguf) epochs(3) seed(1) generate(part) replace
*@ apply
tx classify message, model(complaints.gguf) generate(ft_)
describe ft_*
tabulate ft_class truth if !gold
*@ places
tx webuse housing_sample, clear
keep in 1/400
tx set text, id(doc)
tx token, name(w) nolower punct
tx annotate, tokens(w) tagger(english) entities(ents) replace
frame ents: keep if kind == "place"
frame change ents
contract name
gsort -_freq name
list in 1/10, noobs
*@ gazetteer
copy "https://download.geonames.org/export/dump/cities15000.zip" cities15000.zip, replace
unzipfile cities15000.zip, replace
*@ geocode
tx geocode name, gazetteer(cities15000.txt) countries(GB)
list name _freq geo_name geo_lat geo_lon geo_n if !missing(geo_lat) in 1/40, noobs sep(0)
*@ map
twoway scatter geo_lat geo_lon if !missing(geo_lat) [fweight=_freq], msymbol(Oh) ytitle("latitude") xtitle("longitude") xlabel(-8(4)2, format(%2.0f)) ylabel(50(2)58, format(%2.0f)) aspectratio(1.5)
graph export t22-map.svg, replace
frame change default
*@ other
clear
input str80 text
"The rent went up agian and nobody answers my emails."
"Die Miete ist wieder gestiegen und niemand antwortet."
"Le loyer a encore augmente et personne ne repond."
"Our goverment must recieve these complaints seperately."
end
generate id = _n
tx set text, id(id)
tx language, generate(lang)
list lang text, noobs string(60)
tx token if lang == "en", name(e)
tx spell, tokens(e) frame(slips)
frame slips: list, noobs
