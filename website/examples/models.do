*@ setup
tx setup minilm, from(minilm.gguf) replace
tx setup sst2, from(sst2.gguf) replace
*@ embed
import delimited using comments.csv, clear varnames(1) encoding(utf-8)
tx set comment, id(id)
tx embed, model(minilm) name(v) maxlength(256)
*@ embsim
list comment if id == 13, noobs string(80)
tx sim, emb(v) to(13) generate(by_meaning)
tx dtm, name(m) stopwords(english) stem
tx sim, dtm(m) to(13) generate(by_words)
gsort -by_meaning
list id by_meaning by_words comment in 2/5, noobs string(60)
*@ embvars
tx embed, model(minilm) generate(e) maxlength(256)
describe id comment e1 e2 e3 e384
*@ classify
import delimited using reviews.csv, clear varnames(1) encoding(utf-8)
tx set review, id(id)
tx classify, model(sst2) generate(c_)
list stars c_positive c_class review, noobs string(55)
*@ topics
import delimited using residents.csv, clear varnames(1) encoding(utf-8)
tx set comment, id(id)
tx embed, model(minilm) name(r) maxlength(256)
tx topics, emb(r) generate(topic) strength(close) stability(5)
*@ topicsread
gsort topic -close
by topic: list id comment if _n <= 2, noobs string(75)
*@ topicsk
tx topics, emb(r) generate(topic3) k(3)
tabulate topic topic3, nolabel
