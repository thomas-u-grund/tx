* Collecting social media data: the commands of the tutorial. Needs tx.
* The sources change, so your results will differ. Read the notes on terms of
* use in the tutorial first, and run one block at a time.

* --- bluesky
tx gleanly bluesky, thread(at://bsky.app/app.bsky.feed.post/3n25midjy722x) pseudonymize clear
count
list id date author likes text in 1/6, string(52) abbreviate(10)

* --- mastodon
tx gleanly mastodon, thread(https://mastodon.social/@Mastodon/116929144390213579) pseudonymize clear
count
list id date author likes text in 1/6, string(52) abbreviate(10)

* --- hn
tx gleanly hackernews, thread(https://news.ycombinator.com/item?id=51079983) pseudonymize clear
count
list id date author likes replies text in 1/6, string(44) abbreviate(10)

* --- lemmy
tx gleanly lemmy, thread(https://programming.dev/post/61310370) limit(100) maxtime(0.5) pseudonymize clear
count
list id date author likes text in 1/6, string(52) abbreviate(10)

* --- discourse
tx gleanly discourse, thread(https://meta.discourse.org/t/try-the-experimental-mobile-footer-navigation/417307) limit(200) pseudonymize clear
count
list id date author likes text in 1/6, string(52) abbreviate(10)

* --- github
tx gleanly github, thread(https://github.com/quanteda/quanteda/issues/2458) pseudonymize clear
count
list id date author likes text in 1/6, string(52) abbreviate(10)

* --- se
tx gleanly stackexchange, thread(https://stackoverflow.com/questions/78375764) limit(100) maxtime(0.5) pseudonymize clear
count
list id date author likes replyto text, string(45) abbreviate(10)

* --- wiki
tx gleanly wikipedia, thread(Stata) pseudonymize clear
count
list id date author likes text in 1/6, string(52) abbreviate(10)

* --- steam
tx gleanly steam, product(949230) limit(20) pseudonymize clear
list id date author rating likes text in 1/5, string(45) abbreviate(10)

* --- manifold
tx gleanly manifold, thread(https://manifold.markets/Tyler31/will-us-inflation-be-3-or-more-in-2) pseudonymize clear
count
list id date author likes text in 1/6, string(52) abbreviate(10)

* --- first
tx gleanly mastodon, hashtag(stata) server(mastodon.social) limit(40) saving(stata_posts) pseudonymize clear
count

* --- resume
tx gleanly mastodon, hashtag(stata) server(mastodon.social) limit(120) saving(stata_posts) resume pseudonymize clear
count
tx gleanly status stata_posts
tx gleanly read stata_posts, pseudonymize clear
count

* --- since
tx gleanly mastodon, hashtag(stata) server(mastodon.social) since(2026-10-01) until(2026-10-31) limit(200) pseudonymize clear
count
summarize date, format

* --- steam2000
tx gleanly steam, product(949230) limit(2000) pseudonymize clear
count

* --- an1
generate day = dofc(date)
format day %td
summarize day, format
tabulate rating
generate words = ustrwordcount(text)
tabstat words, by(rating) statistics(n median mean)

* --- an2
tx language text, generate(lang)
tabulate lang, sort
keep if lang == "en"
tx dtm, name(m) stopwords(english) numbers(drop) mindocfreq(5) replace
tx keyness, dtm(m) by(rating) target(0) mincount(20) top(15)

* --- an6
generate clean = ustrregexra(text, "\[/?[a-z0-9*=]+\]", " ")
count if clean != text
tx dtm clean, name(m2) stopwords(english) numbers(drop) mindocfreq(5) replace
tx keyness, dtm(m2) by(rating) target(0) mincount(20) top(15)

* --- an3
foreach pair in "performance perform|fps|lag|optimi|stutter|crash" "traffic traffic|road" "money money|price|refund|dlc" {
  gettoken name rx : pair
  generate byte `name' = ustrregexm(text, "\b(" + trim("`rx'") + ")", 1)
}
tabstat performance traffic money, by(rating) statistics(mean n) format(%5.3f)

* --- an4
set seed 1
generate r = runiform()
sort r
list rating text if performance & !rating in 1/60, string(95)

* --- an5
generate month = mofd(dofc(date))
format month %tm
tabulate month rating, row nofreq

* --- an7
generate byte ai = ustrregexm(clean, "\bai\b", 1)
generate byte paradox = ustrregexm(clean, "\bparadox", 1)
tabulate month ai if !rating, row
tx token clean, name(w) replace
set seed 1
tx kwic "ai", tokens(w) top(8)
