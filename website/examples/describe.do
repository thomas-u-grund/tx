*@ load
tx webuse inaugural, clear
tx set speech, id(docid)
*@ stats
tx stats, words sentences syllables flesch fk ttr mattr(100) generate(s_)
summarize s_words s_sentences s_flesch s_fk s_ttr s_mattr
*@ stats2
tx stats, fog ari mtld hdd yulek entropy generate(t_)
summarize t_*
*@ freq
tx dtm, name(m) stopwords(english)
tx freq, dtm(m) top(10)
*@ freqby
generate byte recent = year >= 1945
label define recent 0 "before 1945" 1 "1945 on"
label values recent recent
tx freq, dtm(m) by(recent) top(5)
*@ kwic
tx token, name(words)
tx kwic "liberty" if year >= 2001, tokens(words) window(6) top(8)
*@ kwicphrase
tx kwic "my fellow *" if year >= 1985, tokens(words) window(3) top(6)
*@ collocations
tx collocations, tokens(words) mincount(20) top(8)
*@ correlate
tx dtm, name(all) stopwords(english)
tx similar union, dtm(all) top(8)
*@ keyness
keep if inlist(party, "Democratic", "Republican") & year >= 1945
tx dtm, name(post) stopwords(english)
tx keyness, dtm(post) by(party) target(Democratic) measure(lr) mincount(20) top(8)
