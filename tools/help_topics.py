"""The topics of the help system and the website, and the examples of every command.
An example line starting with "!" needs something a fresh installation lacks (a model file, a server, another package,
your own file): it is shown but not run by the tests."""

# The tutorials of the website that show each command at work, the best first (page names as in website/build.py).
ON_WEB = {c: p.split(",") for c, p in (x.split(":") for x in """
webuse:tutorial-first-session  import:tutorial-your-texts  gleanly:collect,collect-examples
set:tutorial-your-texts,tutorial-first-session  reshape:tutorial-your-texts,tutorial-topics-over-time
token:tutorial-words  dtm:tutorial-words  export:tutorial-words  language:annotate  spell:annotate
normalize:collect-social  exercise:tutorial-exercises  freq:tutorial-counting  kwic:tutorial-kwic,tutorial-counting
find:tutorial-petitions  keyness:tutorial-counting,tutorial-study  collocations:tutorial-kwic
stats:tutorial-counting,tutorial-your-texts  summarize:tutorial-kwic  dict:tutorial-dictionaries
dictlearn:tutorial-classify  sentiment:tutorial-dictionaries  sim:tutorial-similar-texts  strdist:tutorial-similar-texts
reuse:tutorial-similar-texts  dup:tutorial-similar-texts  annotate:annotate  geocode:tutorial-local-models
tagger:annotate  assoc:tutorial-classify  lda:tutorial-topics,tutorial-topics-over-time
stm:tutorial-topics,tutorial-topics-over-time  effect:tutorial-topics,tutorial-study  searchk:tutorial-topics
newdocs:tutorial-topics-over-time  permtest:tutorial-topics-over-time  rtm:tutorial-topics-over-time
hlda:tutorial-topics-over-time  nubbi:tutorial-discourse  lsa:tutorial-similar-texts,tutorial-scaling
ca:tutorial-scaling,tutorial-similar-texts  topics:models  scale:tutorial-scaling  train:tutorial-classify
predict:tutorial-classify  setup:models,tutorial-local-models  embed:models  classify:models,tutorial-local-models
explain:tutorial-local-models,models  finetune:models,tutorial-local-models  gold:tutorial-classify,tutorial-trust
llm:llm,workflows  validate:tutorial-trust,tutorial-classify  ppi:tutorial-trust  dsl:tutorial-trust,workflows
vectors:tutorial-vectors  similar:tutorial-vectors  compose:tutorial-vectors  analogy:tutorial-vectors
embedreg:tutorial-vectors  network:tutorial-discourse  blockmodel:tutorial-discourse  discourse:tutorial-discourse
plot:tutorial-counting,tutorial-topics  map:tutorial-similar-texts,tutorial-topics  dir:tutorial-words
describe:tutorial-words  drop:tutorial-words  save:tutorial-your-texts  use:tutorial-your-texts
""".split())}

TOPICS = [
    ("load", "Load and prepare text", ["webuse", "import", "gleanly", "set", "reshape", "token", "dtm", "export", "language", "spell", "normalize", "exercise"]),
    ("describe", "Describe", ["view", "freq", "kwic", "find", "keyness", "collocations", "stats", "summarize", "coherence"]),
    ("measure", "Measure", ["dict", "dictlearn", "sentiment", "sim", "strdist", "reuse", "dup", "annotate", "geocode", "tagger", "assoc"]),
    ("topicmodels", "Topic models", ["lda", "stm", "effect", "searchk", "newdocs", "permtest", "rtm", "nubbi", "hlda", "lsa", "ca", "topics"]),
    ("predict", "Scale, classify and predict", ["scale", "train", "predict", "setup", "embed", "classify", "explain", "finetune"]),
    ("coding", "Coding and validation", ["gold", "llm", "validate", "ppi", "dsl"]),
    ("vectors", "Word vectors and networks", ["vectors", "similar", "compose", "analogy", "embedreg", "network", "blockmodel", "discourse"]),
    ("pictures", "Pictures", ["plot", "map"]),
    ("objects", "Stored objects and utilities", ["dir", "describe", "drop", "save", "use", "version", "install", "menu"]),
]

SPEECH = "tx webuse inaugural, clear"
WORDS = [SPEECH, "tx token, name(w) replace"]
MATRIX = [SPEECH, "tx dtm, name(m) stopwords(english) numbers(drop) stem replace"]
CODED = ["tx webuse messages, clear", "tx dtm, name(m) stopwords(english) stem replace"]
VECTORS = [SPEECH, "tx token, name(w) stopwords(english) replace", "tx vectors, tokens(w) frame(v) replace"]
MACHINE = ["tx webuse messages, clear", "tx gold sample, n(300) generate(gold) seed(1)",
           "generate hand = truth if gold", "generate auto = strpos(lower(message), \"refund\") > 0 | strpos(lower(message), \"broken\") > 0"]

EXAMPLES = {
    "menu": ["!tx menu", "!db tx_freq"],
    "webuse": ["tx webuse", "tx webuse inaugural, clear"],
    "import": ['!tx import "letters", clear', "!tx set text, id(filename)"],
    "set": [SPEECH, "tx set speech, id(docid)", "tx set"],
    "exercise": [SPEECH, "tx reshape, unit(paragraph) frame(parts) replace",
                 "frame parts: tx exercise speech in 2, type(ctest) generate(test) key(answers)", "frame parts: list test answers in 2"],
    "gleanly": ["!tx gleanly mastodon, hashtag(stata) server(mastodon.social) clear", "!tx gleanly hackernews, search(stata) limit(300) clear",
                "!tx gleanly bundestag, latest sittings(2) clear", "!tx gleanly keys"],
    "compose": [SPEECH, "tx token, name(w) stopwords(english) replace", "tx vectors, tokens(w) frame(v) replace",
                "tx compose american people, vectors(v)", "tx compose american people, vectors(v) method(predication)"],
    "blockmodel": ["tx webuse statements, clear", "tx discourse, actor(actor) concept(claim) agree(agrees) frame(ties) replace",
                   "frame ties: tx blockmodel from to, k(3) frame(nodes) undirected replace"],
    "nubbi": ["!tx nubbi, dtm(m) entities(country other) k(10) frame(countries) pairs(relations)"],
    "geocode": ["!tx geocode name, gazetteer(cities15000.txt)", "!tx plot map geo_lon geo_lat if geo_n > 0, label(name)"],
    "normalize": ["clear", "set obs 2", 'generate str80 text = cond(_n == 1, "sooooo good :) #win", "OMG that was bad :( lol")',
                  "tx normalize text, generate(clean) replace", "list text clean"],
    "reshape": [SPEECH, "tx reshape, unit(sentence) frame(s) replace", "frame s: describe"],
    "token": [SPEECH, "tx token, name(words) stopwords(english) stem replace"],
    "dtm": [SPEECH, "tx dtm, name(m) stopwords(english) numbers(drop) stem replace", "tx dtm, name(rare) mindocfreq(5) maxdocprop(.8) replace"],
    "export": MATRIX + ["tx export, dtm(m) frame(cells) replace", "frame cells: list in 1/10",
                        "tx token, name(w) stopwords(english) replace", "tx export, tokens(w) generate(clean) replace",
                        "tx dtm, name(few) stopwords(english) maxterms(20) replace", "tx export, dtm(few) variables(n_) replace"],
    "language": [SPEECH, "tx language, generate(lang) share(sh) replace", "tabulate lang"],
    "spell": WORDS + ["tx spell, tokens(w) frame(spell) maxcount(2) replace", "frame spell: list in 1/10"],
    "freq": MATRIX + ["tx freq, dtm(m) top(20)", "tx freq, dtm(m) by(party) top(5)"],
    "find": [SPEECH, 'tx find "freedom" "liberty", generate(f)', 'tx find "nuclear *", frame(m) replace', "frame m: list docid match in 1/8"],
    "view": ["tx webuse inaugural, clear", "tx view speech, show(year president)"],
    "kwic": WORDS + ['tx kwic "freedom", tokens(w) top(10)'],
    "keyness": MATRIX + ['tx keyness, dtm(m) by(party) target("Democratic") reference("Republican") frame(k) replace',
                          "tx plot keyness, frame(k)", "tx token, name(w) replace", 'tx kwic "democracy", tokens(w) top(5)'],
    "collocations": WORDS + ["tx collocations, tokens(w) mincount(20) top(15)"],
    "stats": [SPEECH, "tx stats, words sentences flesch replace", "list president year tx_words tx_sentences tx_flesch in -5/l"],
    "summarize": [SPEECH, "tx summarize, sentences(2) generate(short) replace", "list president year short in -2/l"],
    "coherence": VECTORS + ["tx coherence, vectors(v) generate(coh) replace", "list president year coh in -5/l"],
    "dict": [SPEECH, "!tx dict using moral.csv, generate(mf_) proportion"],
    "dictlearn": CODED + ["tx dictlearn truth, dtm(m) logit saving(complaint_words.tsv) replace",
                          "tx dict using complaint_words.tsv, generate(d_) proportion replace",
                          "!tx dictlearn, tokens(w) seedwords(seeds.csv) saving(more.tsv)"],
    "sentiment": ["tx webuse reviews, clear", "tx sentiment, replace", "list stars sent_compound review in 1/5"],
    "sim": MATRIX + ['tx sim, dtm(m) to("2021-Biden") weighting(tfidf) generate(like) replace', "gsort -like", "list docid like in 1/5",
                     "tx sim, dtm(m) frame(near) top(3) weighting(tfidf) replace"],
    "dup": ["tx webuse comments, clear", "tx dup, generate(copy) threshold(.7) replace", "list copy comment, sepby(copy)"],
    "annotate": [SPEECH, "!tx token, name(w) nolower punct replace", "!tx annotate, tokens(w) tagger(english) frame(ann) replace",
                 "!frame ann: tabulate tag",
                 "!tx annotate, tokens(w) tagger(english) nounphrases(np) replace", "!frame np: contract phrase", "!frame np: gsort -_freq",
                 "!frame np: list in 1/10",
                 "!tx annotate, tokens(w) parse frame(dep) replace", "!frame dep: list position token head relation in 1/12",
                 "!tx annotate, tokens(w) entities(who) replace", "!frame who: contract name kind, freq(n)", "!frame who: gsort -n"],
    "tagger": ["!tx tagger train using en_ewt-ud-train.conllu, saving(ewt.txtagger)", "!tx tagger test using en_ewt-ud-test.conllu, tagger(ewt.txtagger)"],
    "assoc": ["tx webuse residents, clear", "tx dtm, name(m) stopwords(english) replace",
              "tx assoc, dtm(m) support(.05) confidence(.6) frame(rules) replace", "frame rules: list in 1/10"],
    "lda": MATRIX + ["tx lda, dtm(m) k(6) frame(words) replace", "frame words: list if rank <= 5, sepby(topic)",
            "!tx lda, dtm(m) seedwords(themes.csv) residual(3) replace"],
    "stm": MATRIX + ["tx stm, dtm(m) k(5) prevalence(c.year) name(s) frame(words) replace", "frame words: list if rank <= 5, sepby(topic)"],
    "effect": MATRIX + ["tx stm, dtm(m) k(5) prevalence(c.year) name(s) replace", "tx effect c.year, model(s)"],
    "searchk": MATRIX + ["tx searchk, dtm(m) k(3 5 7) frame(fits) replace", "tx plot searchk, frame(fits)"],
    "newdocs": MATRIX + ["tx stm if year < 1990, dtm(m) k(5) name(s) replace", "tx newdocs if year >= 1990, model(s) dtm(m) generate(new) replace"],
    "permtest": MATRIX + ["generate after1945 = year >= 1945", "tx permtest after1945, dtm(m) k(4) reps(20)"],
    "rtm": ["!tx rtm, dtm(m) k(10) links(cites) suggest(s)"],
    "hlda": ["tx webuse residents, clear", "tx dtm, name(m) stopwords(english) replace",
             "tx hlda, dtm(m) frame(tree) depth(3) replace", "frame tree: list in 1/15, sepby(level)"],
    "lsa": MATRIX + ["tx lsa, dtm(m) dim(10) frame(words) replace"],
    "ca": MATRIX + ["tx ca, dtm(m) frame(words) replace", "tx plot ca, frame(words) label(president)"],
    "topics": ["tx webuse residents, clear", "!tx setup minilm, from(minilm.gguf)", "!tx topics, model(minilm) generate(topic)"],
    "scale": [SPEECH, "tx dtm, name(m) stopwords(english) numbers(drop) mindocfreq(5) replace",
              "tx scale if year >= 1945, dtm(m) generate(pos) se(pos_se) replace", "tx plot scale pos if year >= 1945, se(pos_se) label(docid)",
              "tx scale, dtm(m) high(good great prosperity) low(bad war danger) dim(50) generate(tone) replace"],
    "train": CODED + ["generate hand = truth if _n <= 500", "tx train hand, dtm(m) name(c) method(logit) cv(5) replace"],
    "predict": CODED + ["generate hand = truth if _n <= 500", "tx train hand, dtm(m) name(c) replace",
                        "tx predict auto, model(c) dtm(m)", "tabulate auto truth"],
    "setup": ["!tx setup", "!tx setup granite_en, download", "!tx setup minilm, from(minilm.gguf)"],
    "embed": ["!tx embed, model(minilm) name(v)", "!tx sim, emb(v) frame(near) top(5)"],
    "explain": ['!tx explain message, model(complaints.gguf) frame(words)',
                '!tx explain message in 1/3, model(zeroshot) categories("a refund" "a delivery") method(shapley) class("a refund")'],
    "finetune": ["!tx webuse messages, clear", "!tx finetune truth, model(minilm) saving(complaints.gguf) generate(used)",
                 "!tx classify message, model(complaints.gguf) generate(ft_)"],
    "classify": ["!tx classify, model(sst2) generate(s_)",
                 '!tx classify, model(zeroshot) generate(z_) categories("the economy" "war and peace")'],
    "vectors": VECTORS + ["tx similar freedom, vectors(v) top(8)"],
    "similar": VECTORS + ["tx similar government, vectors(v) top(8) mincount(50)", "tx similar peace - war, vectors(v) mincount(50)"],
    "strdist": [SPEECH, "tx strdist president party, method(lv) generate(d)",
               "tx strdist president, to(Washingten) generate(s) similarity", "list president d s in 1/5"],
    "reuse": [SPEECH, "tx token, name(t) replace", "tx reuse, tokens(t) frame(same) minimum(10) replace",
              "frame same: list id1 id2 matched passage1 in 1/5"],
    "embedreg": VECTORS + ["generate modern = year >= 1945", "tx embedreg government, tokens(w) vectors(v) by(modern) frame(near) replace",
                           "frame near: list, sepby(at)"],
    "analogy": ["!tx analogy using questions-words.txt, vectors(v)"],
    "network": MATRIX + ["tx network, dtm(m) frame(ties) replace", "frame ties: list in 1/10", "!frame change ties",
                         "!nwfromedge from to weight, undirected"],
    "discourse": ["!tx discourse code using coding.html, actors(Government; Union) replace", "!tx discourse import using coding_statements.csv, frame(st)", "tx webuse statements, clear", "tx discourse, actor(actor) concept(claim) agree(agrees) frame(ties) replace",
                  "frame ties: list in 1/10"],
    "plot": MATRIX + ["tx plot cloud, dtm(m) top(80) vertical(30)", "generate era = year < 1900", "tx plot cloud, dtm(m) by(era) top(90)", "tx plot zipf, dtm(m)", "tx token, name(w) replace",
                      'tx plot dispersion "war" "peace" if year >= 1945, tokens(w)', 'tx plot wordtree "we must", tokens(w) depth(5)'],
    "map": MATRIX + ["tx lsa, dtm(m) dim(10) generate(d) replace", "tx map d1-d10, generate(x y) method(tsne) perplexity(10) replace",
                     "tx plot map x y, over(party)"],
    "gold": ["tx webuse messages, clear", "tx gold sample, n(100) generate(gold) seed(1) replace",
             "!tx gold code using coding.html if gold, categories(complaint other)",
             "!tx gold import using coding_codes.csv, generate(hand)"],
    "llm": ["tx webuse messages, clear", "!tx llm code message if _n <= 20, provider(ollama) model(llama3.2) codebook(complaint.txt) categories(complaint other) dryrun",
            "!tx llm code message if _n <= 20, provider(ollama) model(llama3.2) codebook(complaint.txt) categories(complaint other) generate(auto) cache(auto.jsonl)",
            "!tx llm extract message if _n <= 20, provider(ollama) model(llama3.2) codebook(rules.txt) fields(product problem) generate(x)"],
    "validate": MACHINE + ["tx validate auto hand if gold, probability(gold_p)"],
    "ppi": MACHINE + ["tx ppi regress auto premium months, gold(hand)"],
    "dsl": MACHINE + ["tx dsl regress auto premium months, gold(hand)"],
    "dir": MATRIX + ["tx dir"],
    "describe": MATRIX + ["tx describe m"],
    "drop": MATRIX + ["tx drop m"],
    "save": MATRIX + ["tx save mywork, data replace"],
    "use": MATRIX + ["tx save mywork, data replace", "tx drop _all", "tx use mywork, clear"],
    "version": ["tx version"],
    "install": ["!tx install"],
}
