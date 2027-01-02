# Changelog

## [0.9.0] - 2026-12-31
A beta: syntax and results may still change. (Test copies before this date called themselves 1.0.0.) The Stata tests pass on macOS. Before `tx view` was added they also passed on Windows; on Linux the installation and first steps were checked, and the full tests last passed there on the version of 28 December. `tx view` has been tried on macOS only.

Since 2 January 2027 (commands that used the old forms need changing):

- Changed: `seeds()` of `tx lda` and `tx train` is now `seedwords()`, as in `tx dictlearn`.
- Changed: options that did nothing are now errors: `q()` and `p()` of `tx strdist`, `sentences()`, `threshold()` and `damping()` with `tx summarize, keywords`, `lambda()`, `activate()` and `k()` of `tx compose`, `gap()` of `tx exercise` without cloze, `top()` of `tx sim` without `frame()`, and `tolerance()` with sampling;
  `effort()` with `provider(ollama)`, `contextlength()` with other providers and `nofallback` with providers other than
  `anthropic` in `tx llm`; `seed()` of `tx explain` with occlusion; `replace` with `tx setup, remove`.
- Changed: the number of dimensions is `dim()` in `tx ca` and `tx lsa` (was `k()`) and in `tx scale` (was `dimensions()`), as in
  `tx vectors`; `tx kwic` takes `top()` (was `n()`).
- New: `if` and `in` in `tx collocations`, `spell`, `assoc`, `network`, `vectors`, `export` and `annotate`.
- Fixed: `tx permtest` compared topics of different fits by their number only; they are now matched.
- Fixed: one very long word no longer makes large result tables take gigabytes, and `tx exercise` no longer takes hours on a long run of full stops.

- New: `tx view` opens the texts in the browser, marks search words, dictionary categories, sentiment, names, keyness and topics, and lets you code passages by hand; codes come back with `tx gold import`, and the page exports REFI-QDA projects (`.qdpx`) for MAXQDA, NVivo and ATLAS.ti.
- New: install from `https://txcommands.org/net/`.
- New: `tx llm` and PDF import (package `txpdf`) are built for Windows too (`txpdf.pkg` installs `txpdfium.dll` there).
- Fixed: on Windows `tx strdist` with `frame()` could give wrong distances, because of the line endings of a temporary file.

- New: `tx collocations` also gives `phi` and delta P in both directions (`dpforward`, `dpbackward`).
- New: `truncation(split)` in `tx embed` and `tx topics, model()` reads the whole of a long document, in pieces whose vectors are averaged by length (`r(N_split)`); a document that fits gets the same vector as before.
- Fixed: the English tagger often tagged the noun "housing" as a verb; it now also learns from short sentences of our own (46), and the parser is retrained with it. Other tags can differ from those of earlier builds (under 2 words in 100 on parliamentary speeches).
- Fixed: `tx annotate, entities()` took the "Bill" of draft laws (`this Bill`, `the Finance Bill`) for a person; in 2,620 parliamentary speeches that was a quarter of all people it reported.
- Fixed: `tx annotate, entities()` left the possessive ending on organisations (`SNP's`); it is now taken off after an abbreviation or when the name is also found without it, and kept in names spelled with it (`McDonald's`).
- New: `tx plot wordtree` draws what follows (or goes before) a word or phrase as a tree, with branches sized by how often they occur.
- New: `tx import` reads e-mail (`.mbox`, `.eml`): one message one observation, with sender, date, subject and body; quoted replies are left out unless `quoted`.
- New: `tx geocode` gives place names (such as those of `tx annotate, entities()`) latitude and longitude from a GeoNames file of your own, and says how many places share each name.
- New: hand coding of passages: `tx gold code, passages`, `tx gold import, frame()`, and `tx gold words` for agreement word by word with `tx validate`.
- New: `tx explain` shows which words drove a language model's classification (`method(occlusion|lime|shapley)`), for classifiers and for categories of your own.
- New: `tx finetune` fine-tunes a BERT-type model on hand codes, without Python (on the processor), with a held-out share or whole groups (`cluster()`), and saves a model that `tx classify` uses. `tx ppi` and `tx dsl` refuse its codes where the hand codes played a part.
- New: `tx embedreg` takes `mindocs()`, `nearvars()`, `nearmin()` and `compare()`, and returns the coefficient vectors in `r(b)`. `tx similar` takes `mincount()`. `tx reuse` takes `frequent()` (passages found in many documents, without pairs), `notext` and `positions`.
- Fixed: `tx embedreg, by()` stopped with "collinear" when a factor level had no document with the word; such levels are now left out, with a note. A level with a single document had a standard error and interval computed as if the jackknife could leave it out; they are now missing. Very small norms, standard errors and intervals were shown as 0.0000.
- Changed: `tx reuse` holds only the candidate pairs at hand, uses several processors, reports progress on long runs and warns of very large results; the results are the same. `tx embedreg` keeps the map between calls.

- New: every stored object records how it was made: command and effective options, source objects, a signature of the documents, counts of documents left out, missing, empty and cut short, model file and checksum, stop word lists and other files, seed, date, tx version, Stata version and platform. `tx describe` shows it (now also for models and classifiers) and returns it in `r()`; `tx save` and `tx use` carry it. Older objects and `.txdta` files load as before; an older tx cannot load files saved by this one.
- Changed, without synonyms for the old forms (tx has not been released): `tx reshape` splits with `unit(sentence|paragraph|chunk)` and joins with `by(varlist)` (before `by()` and `join()`); word vectors are given in `vectors()` in `tx similar`, `tx analogy` and `tx coherence`, as in the other commands (before `frame()`); `maxiter()` replaces `iterations()` in `tx map`, `tx vectors` and `tx tagger`; `tx effect` stores `e(cmd)` as `tx_effect`, and `e(cmdline)`.
- Changed: one name for each stored result: `r(N_ties)` (`tx network`, `tx discourse`), `r(N_collocations)`, `r(N_questions)` (`tx analogy`), `r(N_dim)` (`tx vectors`, `tx embedreg`), matrix `r(sv)` (`tx lsa`); `r(N_docs)` stays in `tx token` and `tx dtm`.
- New: `if`/`in` in `tx freq` and `tx keyness`; shortest abbreviations of `neighbors()`, `window()`, `alpha()`, `probability()` everywhere; `r(N_missing)` in `tx freq`.
- Fixed: `tx topics, language()` now removes the stop words of that language, not the English ones; `eta()`, `burnin()` and `seedweight()` that would be ignored are now errors; `tx gold import` no longer overwrites a `_note` variable without `replace`; `tx similar` finds a capitalised word in lower-cased vectors; `stopwords(English)` is the language, not a file; `tx save` and `tx use` work with many objects; exit codes 459 (no text variable) and 109 (not a string) are the same everywhere.
- New: `tx ppi` and `tx dsl` take `cluster()`, for documents that are alike within a speaker or other group: cluster-robust variances (and, for `tx ppi`, lambda chosen with them), t statistics, `e(N_clust)`, `e(N_clust_gold)`. Results without `cluster()` are unchanged.
- New: `tx embed`, `tx classify` and `tx topics, model()` take `truncation(error|warn|allow)`. The default `warn` now shows a warning, not a note, when documents are cut.
- Changed: `tx gold sample` with `if` or `in` gives 0, not missing, to the documents outside, so that `if` on the new variable selects the sample. Their probability is missing; `tx ppi` and `tx dsl` leave them out, as before.
- Changed: `tx ppi` and `tx dsl` warn visibly when no sampling design is known.
- Changed: `tx install` also adds the menu (as `tx menu, permanently`; `nomenu` skips it) and drops the programs of tx held in memory, so that no `discard` is needed.
- Changed: the example datasets live in the folder `txdata/` of the tx repository and arrive declared with `tx set` (`statements` gained an `id`). New: `tx webuse housing` and `housing_sample` (UK Parliament, Open Parliament Licence v3.0).
- New: `tx predict` takes `generate()` and `replace`, as the other commands that create variables.
- Changed: `gleanly` has its own repository, `thomas-u-grund/gleanly` (the Stata package in `stata/`, an R package in `r/`). `tx install` takes it from `gleanly/stata` beside the folder of `tx`, or from the same branch of that repository when `from()` is a GitHub address of `tx`. `tx` and `gleanly` are under GPL-3 or later with a linking permission for Stata.
- Fixed: `tx import` says at once that OCR is not installed.
- Changed: `tx embedreg, by()` permutes and jackknifes whole documents, or clusters given in the new `cluster()`; before, single occurrences were treated as independent and p-values rejected far too often. `occurrences` gives the old results. New `r(N_clust)`.
- Fixed: words with an apostrophe garbled the lists of `tx compose` and `tx similar, dtm()`; `tx topics` refused the token options its help lists; `tx classify` with one category and `multiple` failed without a message; `tx reshape` ran out of memory when joining large groups; the warning about lost seed words had no topic name under `quietly`; `tx save` left out fitted topic models; `tx gold code, coder()` printed an import command without the coder in the file name.
- Fixed: `txnn` had no plugin lines for Linux and Windows and `txllm` none for Linux; `tx install` now leaves out, and names, the parts that have no plugin for the computer (`r(unavailable)`).
- Fixed (gleanly): `limit()` kept the whole last page.

- New: `tx setup` lists a curated set of models and `tx setup name, download` fetches one from Hugging Face, stating source, size and licence, checking the checksum and continuing an interrupted download. The list is `ado/tx_models.csv`; the dialog box and the website table come from it. Of the real downloads only `bge_small` has been tried.
- New: `tx llm code` and `extract` take `provider(huggingface)`; the key is read from `HF_TOKEN` or `keyfile()`. Not tried against the real service.


- `tx sentiment` reads drawn-out words (`baaaad` as `bad`) when the word as written is not in the list, gives a value of its own to emoji whose names say nothing or point the wrong way (a thumb up counted as nothing, a broken heart as praise), reads emoji with a variation selector or skin tone like the plain ones, and reads eight more emoticons. Other text scores exactly as before. With `lexicon()` nothing changes.

- Fixed: `tx lda, method(keyword)` now follows the R package `keyATM` in three places where it differed: the alphas are sampled with Gamma priors (before, they were estimated without a prior and could drift until all topics looked alike), also in each state with `time()`, the coefficients of `prevalence()` are sampled rather than maximised, and the words are weighted as `keyATM` weights them. Results of this method change. On planted data they agree closely with `keyATM`.
- New: `tx lda` with `seeds()` warns when a topic has none of its seed words among its ten most probable words (`r(lost)`) or when one topic takes over 70% of the words. On the inaugural speeches the keyword model is not reliable (`keyATM` is not either): the help says so.

- Fixed (gleanly): a Hacker News `search()` returned texts without the words looked for (the service matched spelling variants such as "state" for "stata", word beginnings, author names and web addresses), and dropped the body of stories it found. It now keeps only stories and comments whose headline or text holds every word as typed.
- Fixed (gleanly): `title` was empty for GitHub, Hacker News, Lemmy, Stack Exchange and Wikipedia posts, and `urls` missed the links in GitHub texts. Comments of a GitHub thread and of a Hacker News search carry the headline of what they answer.
- Fixed (gleanly): `until()` was not sent to the Federal Register, so that a search of an old period could find nothing.
- Changed (gleanly): `party` held the document type (Federal Register), journal, agency, subject class, court or country of several sources. These are now in a new variable `category`, and `party` is empty for them.

- Fixed: option values holding `$` or a backtick were expanded again on their way to the subcommand, so that `tx find`, `tx kwic`, `tx keyness`, `tx exercise`, `tx strdist` and others could silently look for something else; `tx find` now refuses an empty pattern, which matched everywhere, and the plots no longer break on quotes in labels.

- Fixed: unintelligible errors with nothing to work on: `tx annotate` without a single noun phrase or name, `tx gold sample`, `tx dictlearn`, `tx export`, `tx plot heatmap` and `dendrogram` with one document; categories holding `$` or a backtick (`tx gold code`, `tx llm code`).

- Fixed: very long texts made `tx exercise`, `tx kwic` and `tx export` run for minutes or forever, and `tx annotate` and frames with wide text columns take gigabytes. `tx summarize` now refuses a document of more than 10,000 sentences and `tx strdist` (`lv`, `osa`, `lcs`, `jw`) a pair of texts too long to compare.

- Fixed: very long words stopped `tx lda`, `tx stm` and `tx searchk` with "line that is too long" (lists of top words now shorten them), and saved models holding them were called damaged.

- Changed: `tx rtm` and `tx topics` refuse more topics than documents.
- Fixed: `tx validate` did not use the sampling probabilities of `tx gold sample` unless `probability()` was given.

- Help: warnings on small collections and instability for `tx lda`, `tx stm`, `tx effect` and `tx vectors`; `tx network` no longer says tx has no part-of-speech tagger.

- Fixed: with `prevalence()`, `tx lda, seeds()` headed the coefficients `b` as if they were the prior `exp(x'b)`.

- Fixed: `tx sim, to()` did not find a document with a `float` identifier such as 1.1.
- Changed: `qgram`, `cosine` and `jaccard` of `tx strdist` are missing when one of two different strings is shorter than `q()`; before, `qgram` could call `"a"` and `"b"` identical.
- `tx dict` notes entries that contain a removed stop word and so can never match, and returns `r(N_nomatch)`.

- Fixed: with `replace`, commands could overwrite the variable that identifies the documents (`tx llm code` and `extract`, `tx language`, `tx strdist`, `tx normalize`, `tx exercise`); `tx normalize` and `tx exercise` could drop a variable whose name the new one abbreviates, such as the text variable `body` for `generate(b)`.

- Fixed: several dialog boxes offered values their command rejects or left out valid ones (`tx reshape`, `tx train`, `tx lsa`, `tx lda`, `tx keyness`, `tx freq`, `tx exercise`, `tx strdist`, `tx sim`, `tx webuse`, and the languages of the tokenising options). `tools/check_dialogs.py` now checks the values.

- Changed: topic models refuse more topics than documents (`tx lda`, `tx stm`, `tx nubbi`) and `tx blockmodel` more blocks than nodes; Wordscores refuses reference documents that all have the same score; `tx scale` notes that positions from seed words say nothing when only two documents are scored.

- Fixed: `tx sim` with `max(0)` returned no pairs, also for identical documents.
- Fixed: the measure `invcl` of `tx compose, asymmetric` used the inclusion of the first word twice; it now uses the reverse inclusion, as published, and differs from LSAfun.

- Fixed: `tx stats` stopped with "too many options" when some 45 or more statistics were asked for.

- Fixed: `tx normalize` turned III into II and www into w; Roman numerals and web addresses are left alone.

- Fixed: `tx stats` gave syllable counts and readability scores for text in other scripts (Cyrillic reached 119 on the Flesch scale); they are now missing, with a note. They are meant for English.

- Fixed: the invisible characters that follow many emoji (variation selector, zero-width joiner) were counted as words.
- Fixed: a sentence ending in "no." ("He said no.") now ends; "no. 5" still does not.

- Fixed: the scoring command suggested by `tx dictlearn` left out the matrix's stemming, stop words and other options; it is now complete and kept in `r(score)`. Documents not in the matrix entered the lasso as texts without words; they are left out. Matrices with `ngrams()` or `characters()` are refused.
- Fixed: `tx export` with `variables()` or `generate()` accepted texts changed since the matrix or tokens were made.

- Fixed: `tx import` of JSON and XML files changed long identifiers (they were rounded) and dropped leading zeros; such variables are now strings.

- Fixed: `tx lda` with `method(gibbs)` and `method(keyword)` re-estimated alpha but went on sampling with the starting value. Results of these methods change (topic shares are recovered much better).
- Fixed: `tx newdocs` after `tx lda, method(biterm)` gave nearly equal shares to every document. Fit biterm models again before using them.

- Fixed: `tx ppi` and `tx dsl` without `sample()` gave every document the same probability, also after a stratified `tx gold sample`; they now use the stored probabilities, and stop if no drawn sample matches the hand codes.
- Changed: `tx ppi` and `tx dsl` refuse machine codes of a `tx train` classifier that learnt from the hand codes (the intervals were far too narrow); use `cv() cvpredict()` for the coded documents.

- Changed: `tx install` also installs `gleanly`.
- Changed: `tx plot dendrogram` takes up to 2,000 documents (above 100 it shows the upper branches).
- Fixed: `tx plot heatmap` used many gigabytes of memory, enough to crash the computer.
- New: the menu User > Text analysis (`tx menu`) and a dialog box for every command (package `txmenu`, installed by `tx install`).
- Changed: the collecting behind `tx gleanly` is now the separate package `gleanly` (GPL-3); `tx gleanly` calls it and runs `tx set`. Keys are kept in `~/.gleanly/keys.txt`.
- New: `tx gleanly` collects public posts from Bluesky, Mastodon, Hacker News and Lemmy (no login).
- New: `tx gleanly` also collects YouTube comments, Steam reviews, speeches of the Bundestag, the UK Parliament and the Riksdag, and Manifold comments; Bluesky search and Mastodon timelines with a login (`tx gleanly keys`).
- New: `tx gleanly` also reads the European Parliament, US Congress, Canada, Austria, Switzerland, Norway, Finland and ParlaMint; regulations.gov, the Federal Register, UN General Debate, the Manifesto Project, central bank speeches and petitions; GDELT and RSS; OpenAlex, Crossref, arXiv and PubMed; Wikipedia, Stack Exchange, GitHub, Discourse and podcast transcripts; SEC filings and CourtListener.
- New: `tx compose` (phrase vectors, neighbourhood density, one-way similarity), `tx blockmodel`, `tx nubbi`, `tx normalize` (emoji, emoticons, slang, contractions, drawn-out words).
- New: taggers and lemmas for German, French, Spanish, Italian, Portuguese, Dutch, Swedish, Norwegian, Danish, Finnish and Russian (packages `txde` ... `txru`; `tx install, languages()`).
- New: `tx stm` options `gammaprior()`, `sigmaprior()`, `init()`; `tx lda` options `sequence()`, `time()`, `states()`.
- Fixed: comparison clouds cut long group names at 20 characters.
- New: `tx plot cloud, colors()` sets the colours of the words.

- `tx embed`, `tx llm code` and the other commands using local or language models stopped with "plugin does not match these ado files": the two loaders expected the previous plugin protocol.

## [0.0.1] - 2026-12-26
Development version, not released.

### Added
- `tx` commands for reading and preparing text, description, dictionaries, sentiment, similarity, validation, topic models, word vectors, scaling, networks and plots.
- English part-of-speech tagger (`txen`), PDF reading (`txpdf`), local models (`txnn`), language model coding (`txllm`).
- Example datasets (repository `txdata`) and `tx webuse`; `tx save, data` keeps data and objects in one `.txdta` file.
- Hand coding in the browser: `tx gold code` writes a coding page, `tx gold import` reads the codes back.
- Help overview pages (`help tx`, `txintro`, `txtopical`, `txalphabetical`, `txstart`, `txinstall`), with examples in every command's help.
- Website with a command reference made from the help files, 13 tutorials, exercises in the browser and teaching materials.
- `tx install` installs or updates all packages with one command.
