# How do we know that tx computes the right numbers?

Run on 29 December 2026, Apple M5 Pro (64 GB), macOS, StataNow 19.5 MP. Code checked: commit b1149f0 plus the uncommitted
changes in the working tree at about 02:40 (`results/snapshot.txt`). The code changed during the run; all
agreement checks and Stata tests below were run again on that later state. Benchmarks and two simulations (`spikes` rerun,
speed table) were run on the state of about 01:00.

**Run again on 31 December 2026** on version 0.9.0 (commit 8d35ec1): all the agreement checks give the same numbers,
53 of 53 Stata tests run here pass (3 need the network) and the 10 engine tests pass. `tests/reference/models_r.R` needed
two option names updated (`maxiter()`, `vectors()`) and one result name (`r(sv)`). The test suite also passes on Stata 17 BE.
The tables below are from the first run.

## Summary in plain words

**You can trust the counting and the textbook statistics.** Word matrices, frequencies, keyness, collocations, dictionaries,
similarities, string distances, duplicate detection, lexical diversity, association rules, discourse networks, LSA,
correspondence analysis, naive Bayes, Wordscores, Wordfish, logistic regression and SVM give the same numbers as an independent
implementation (R, scikit-learn, or the formulas written out again) to rounding error or to the tolerance of an optimiser.

**Topic models are checked differently.** A topic model has no single right answer. On artificial texts with known topics tx
recovers the truth as well as scikit-learn does (correlation 0.98). The claim that `tx stm` reproduces the R package `stm` number
by number could **not** be re-run tonight, because `stm` is not installed. The script for it exists (`tests/reference/models_r.R`).

**Corrected estimates (`tx ppi`, `tx dsl`)** agree exactly with a second implementation without `cluster()`. With `cluster()` they
behave well in simulation, but with few clusters the intervals are somewhat too narrow, and `tx ppi` is not number-for-number
the estimator of the paper it cites.

**Language models are not validated by any of this.** Whether an LLM, a zero-shot classifier, a sentiment word list or a tagger
is right about *your* texts is an empirical question for each project. Hand-code a random sample, use `tx validate`, and correct
with `tx ppi` or `tx dsl`.

**Differences from R that are deliberate or explained** (state them in a paper):

| what | size | reason |
|---|---|---|
| stemming | 189 of 37,185 cells (0.49% of counts) | tx ships a newer Snowball than SnowballC 0.7.1 |
| keyness, small counts | 3,587 of 9,563 words get statistic 0 where quanteda does not | tx does not let the Yates correction pass the expected value |
| keyness vs `chisq.test` | 864 words | tx applies Yates only when an expected count is below 5 (documented); with that rule it matches to 2e-16 |
| readability | up to 1.5 points (Flesch, LIX) | syllables and sentences are counted differently; the formulas on tx's own counts match to 1e-14 |
| sentences | 120 of 7,020 on a constructed text | every one follows the word "a.", which tx reads as an initial; on a second constructed text, 200 of 200 documents exact |
| `strdist` qgram, cosine, jaccard | missing where a string is shorter than 2 letters | by design |
| `tx dsl` vs the R package `dsl` | not comparable | tx uses the machine code as it is; `dsl` by default fits a learner with cross-fitting |

**No bug that changes a number was found.** See "Things to look at" for weaker points.

## What "checked" means

- **Exact**: largest difference at most 1e-8 (usually 1e-13 to 1e-16).
- **Optimiser**: both sides solve the same problem iteratively; difference at most 1e-6.
- **Recovery**: artificial data with a known truth; says the method works, not that it equals another program.
- **Internal**: only tx's own tests; they catch changes and crashes, not a wrong formula that was wrong from the start.

## Results by method

| tx command | compared with | result | verdict |
|---|---|---|---|
| dtm (words, stop words, bigrams) | quanteda 4.5.1 | 0 cells differ, 60 documents | exact |
| dtm, stem | quanteda / SnowballC 0.7.1 | 0.49% of counts | explained |
| freq | quanteda.textstats 0.97.2 | 12,531 rows equal | exact |
| keyness chi2, lr | quanteda.textstats; `stats::chisq.test` | rel. diff 3e-15 (chi2), 9e-10 (lr), outside the small-count rule | exact |
| collocations | quanteda.textstats | 4,089 bigrams, z differs 3e-14 | exact |
| similar, dtm() | R `cor` | 2e-16 | exact |
| sim (14 measures and weightings) | quanteda, definitions | at most 2e-13 | exact |
| sim wmd, rwmd | lpSolve 5.6.23 | 3e-8 (vectors read in single precision) | optimiser |
| dict | quanteda | 0 of 100 documents differ | exact |
| dup | brute force over all pairs in R | same groups | exact |
| kwic | quanteda | same number of hits (123); contexts not compared | partial |
| strdist (9 methods) | stringdist 0.9.17, 2,000 pairs | at most 2e-16 | exact |
| stats: TTR family, MTLD, HD-D | quanteda, second implementation | at most 9e-14 | exact |
| stats: readability | quanteda | see above | explained |
| assoc | all itemsets counted in R | 239 of 239 rules, 2e-16 | exact |
| discourse | matrix formulas written again (not Discourse Network Analyzer) | at most 4e-15 | exact (same author of both) |
| lsa | base R `svd` | 3e-14 | exact |
| ca | R package ca 0.72 | 2e-14 (signs ignored) | exact |
| summarize (LexRank) | igraph 2.3.2 PageRank | 2e-11 on the 63 of 100 documents without an isolated sentence | exact, partial |
| coherence | definition written again | 1e-8 | exact |
| train/predict: naive Bayes (4 variants) | scikit-learn 1.9.1 | 3e-14 | exact |
| train: logit, svm | scikit-learn | 4e-7, 6e-8; same classes | optimiser |
| train: tree, forest | scikit-learn | tree: same class 100/100; forest: accuracy 0.84 vs 0.81-0.83 | tree exact, forest plausible |
| scale: Wordscores | formulas written again in R | 1e-15 | exact |
| scale: Wordfish | own maximum likelihood in R; known positions | 1e-4; correlation with truth 0.999; 59 of 60 intervals cover | optimiser + recovery |
| scale: affinity | own maximum likelihood | at most 0.006 (smoothing may differ) | close, not exact |
| lda | scikit-learn LDA; known topics | correlation with truth 0.982 both | recovery |
| lda, method(gibbs) | known topics | cosine 0.998 | recovery |
| lda, response() | known outcome; ridge regression | held-out correlation 0.986 vs 0.985 | recovery |
| stm, newdocs | known topics | correlation 0.980-0.982 | recovery only tonight |
| effect | known group difference | 0.512 and -0.533 vs 0.540 and -0.566 in the data (about 5% toward zero, about 1.2 standard errors) | recovery |
| vectors (GloVe) | known word groups | all nearest neighbours in the right group (an easy task) | recovery, weak |
| embed | sentence-transformers 6.0.1, same model | cosine at least 0.9999999, elements 5e-5, 408 texts | agrees (float32) |
| topics (embeddings) | 4 artificial themes | 9 topics, adjusted Rand index 0.85 | smoke test only |
| map (t-SNE, UMAP) | Rtsne 0.17 | divergence 0.544 vs 0.542-0.548; neighbours kept 0.49 vs 0.49; UMAP 0.41, no reference | t-SNE agrees |
| ppi, dsl without cluster() | second implementation in R; sandwich 3.1.1 | 1e-15 | exact |
| ppi, dsl with cluster() | see below | | |
| validate | scikit-learn metrics are in `correction.py`, not run (needs ppi_py) | tx's own tests only | internal |

The 26 December spike (`spikes/ppi/README.md`) records agreement of the prototype with the real `ppi_py` 0.2.3 to 1e-14. That
package is not installed now. The R code used here (`scripts/infer_check.R`) was written from the published formulas and tx's
documented convention, so it shows that two codings of the same formulas agree, not that a third party confirms them.

## Added 2027-01-01

The full figures are in `results/packages_check.txt`. Where this differs from the text above (written before these
packages were installed), this section is the newer one.

| What | Against | Result |
|---|---|---|
| seeded and keyword topics | `seededlda`, `keyATM` | shares correlate 1.000 and 0.998 (made-up data with a known truth) |
| `tx embedreg` | `conText` | coefficients differ by less than 2e-8 |
| latent semantic scaling | `LSX` | same positions |
| `tx sentiment` | `vaderSentiment` | compound score identical on 5,374 sentences |
| `tx sentiment, lexicon()` | `sentimentr` | 94.8% of sentences equal; the rest mostly hyphenated words |
| English tagger | `udpipe` | 92.7% against 93.7% of test words right |

## Without any independent check

Only tx's own tests (or nothing) stand behind these. "Script exists" means a reference script is in `tests/reference` but its
package is not installed.

| command or claim | missing | note |
|---|---|---|
| stm (exact agreement, content covariate), newdocs, searchk, permtest | R stm | script exists: models_r.R |
| rtm, hlda | R lda | script exists: tree_r.R (known-truth comparison) |
| nubbi, biterm, blockmodel | none written | tests use constructed data with known structure |
| lda with seeds | keyATM, seededlda | help says results agree closely; not re-run |
| embedreg | conText | help compares with conText; not re-run |
| scale: latent semantic scaling | LSX | help says results agree; not re-run |
| scale: affinity (exact values) | quanteda.textmodels | script exists: affinity_r.R |
| summarize, keywords (RAKE) | udpipe | |
| sentiment | vaderSentiment, sentimentr | script exists: sentiment_vader.py |
| token skip-grams, characters(); reshape by(sentence) | tokenizers | scripts exist |
| tagger, annotate, lemma, parser, names | nltk, hunspell, treebanks | scripts exist |
| language, spell | hunspell | |
| classify (zero-shot, fine-tuned) | model files | test_zeroshot skips itself |
| llm code/extract | a language model | tests use a mock server or dry runs |
| dictlearn, compose, reuse, normalize, gold, validate, plots, import, OCR, PDF | none | internal |

## The new cluster() option of tx ppi and tx dsl

**The cited paper exists and says what tx says it says.** arXiv:2610.09601v1, David Broska and Michael Howes, "Cluster-Robust
Prediction-Powered Inference", 7 October 2026. It gives a closed-form cluster-robust variance for PPI++ with partly labelled
clusters and a cluster-aware choice of lambda. It is a new preprint, not peer reviewed.

**What tx does compared with the paper** (read from the PDF, Theorem 2 and appendix A.4):

| | paper | tx ppi |
|---|---|---|
| covariances within clusters, also between labelled and unlabelled | yes | yes |
| Hessian | hand-coded documents only | all documents (as `ppi_py`) |
| lambda | labelled-only Hessian, one step from lambda 1 | pooled Hessian, two steps, slightly different centring |
| small-sample factor | none (the paper names this as a limitation) | G/(G-1), G = clusters with hand codes |
| reference distribution | normal | t with G-1 degrees of freedom |

So numbers differ from the paper's formulas (`results/infer_check.txt`): standard errors by 0 to 10% when hand codes are spread
over documents, and by up to 45% smaller in one data set with only 6 coded clusters of 40; lambda 0.25 vs 0.31 in one case.
Write "following" rather than "as in" the paper where that matters. The authors' own code (a fork of `ppi_py`) was not downloaded.

**The choices hold up.** The Mata code equals an R restatement of its own formulas to 1e-15. Own simulation (linear model,
slope, 2,000 replications, intraclass correlation 0.3, `scripts/mc_cluster_check.R`), coverage of 95% intervals:

| clusters | hand codes drawn as | tx ppi | paper formula | tx dsl | dsl with t(coded-1) |
|---|---|---|---|---|---|
| 20 | documents | .912 | .888 | .925 | .925 |
| 100 | documents | .946 | .945 | .956 | .956 |
| 40 | whole clusters (4) | .943 | .886 | .944 | .994 |
| 100 | whole clusters (10) | .946 | .936 | .952 | .977 |
| 400 | whole clusters (40) | .948 | .953 | .952 | .959 |

- Counting coded clusters for `ppi` and all clusters for `dsl` is supported. Switching `dsl` to coded clusters would overcover.
- The price with 4 coded clusters: tx's root mean squared error is 0.140 against 0.126 for the paper's choice of lambda.
- In the author's simulation file, with 4 coded clusters the `ppi` standard error is on average only 0.75 of the true spread; the
  wide t(3) quantile makes up for it on average. The worst cell there is `dsl` logit, 4 coded of 40: 0.894.
- `dsl` point estimates and clustered standard errors equal an own Newton solution with the sandwich formula (and
  `sandwich::vcovCL` HC0 with G/(G-1) for the linear model) to 1e-15. Stata's `regress, vce(cluster)` would also multiply by
  (N-1)/(N-k), which is negligible here.
- The R packages `dsl` and `ppi` are not installed: no comparison with them.
- The coverage figures in the two help files match `spikes/ppi/mc_cluster_results.csv`. A rerun of one cell (20 clusters,
  300 replications, other seed) gave 0.93-0.96, in line.
- In that results file the `ppi` rows of the `strata` design come from only 9 replications (`ppi` refuses the other 1,991, which
  have unequal probabilities). Do not read them; better remove them.

## Things to look at (nothing was changed)

1. `tx scale` (Wordfish) is slow on large collections: about 8 minutes for 20,000 short documents, against 1 minute for 5,000.
2. Help texts that say "the same as R package X" for packages not re-run tonight should be re-verified before the paper.
3. `tx ppi` help: "chooses lambda with them (as Cluster-Robust PPI++)" is the same idea, not the same number.
4. The note "fewer than about 40 clusters" is right; with under 10 coded clusters, call intervals indicative.
5. `spikes/ppi/README.md` still lists clustering as not covered.
6. The changes of version 1.0.0 have not been run on Linux or Windows (CHANGELOG); nothing here was either.

## Existing evidence, and what was run

- `tests/engine`: 9 C++ test programs, all pass (built from a copy).
- `tests/stata`: 50 of 50 run tests pass. Not run because they need the network: test_webuse, test_tx_install, test_gleanly.
  `test_zeroshot` passes by skipping itself (no model file). `test_setup` was also run with the local model so that its
  download part (from local files) ran; it passes.
- `tests/reference`, run unchanged: dtm, keyness, measure, words, stats, sim, wmd,
  tsne, discourse.
- `tests/reference`, not run for lack of packages or models: affinity, scale, train, models, tree, assoc, annotate,
  token_options, sentences, sentiment_vader, lemma_nltk, tagger_nltk, correction.py, topics_bertopic (would also download data),
  models_transformers (second model missing).
- `spikes`: ppi (above); llama and spi_speed are feasibility experiments, not evidence about numbers.

## Speed and memory

One command per fresh Stata session on contributions from UK Parliament debates on housing (`tx_housing`). Time is that of the
command alone (a word matrix is built first where needed); memory is the peak of the whole session. About 340 MB of it is Stata
with the data loaded. One measurement each, on a machine that was also doing other work: rough figures.

| command | 1,000 docs | 5,000 docs | 20,000 docs |
|---|---|---|---|
| (load data only) | 0.00 s / 340 MB | 0.00 s / 341 MB | 0.00 s / 342 MB |
| tx token | 0.03 s / 364 MB | 0.13 s / 487 MB | 0.47 s / 660 MB |
| tx dtm | 0.03 s / 349 MB | 0.11 s / 397 MB | 0.44 s / 463 MB |
| tx stats (words, sentences, flesch, mtld) | 0.07 s / 346 MB | 0.27 s / 360 MB | 1.06 s / 384 MB |
| tx sentiment | 0.04 s / 348 MB | 0.12 s / 359 MB | 0.44 s / 349 MB |
| tx summarize | 0.34 s / 380 MB | 1.87 s / 544 MB | 7.79 s / 1142 MB |
| tx keyness | 0.02 s / 367 MB | 0.05 s / 404 MB | 0.16 s / 471 MB |
| tx lsa, k(50) | 1.33 s / 380 MB | 4.30 s / 474 MB | 8.29 s / 726 MB |
| tx scale (Wordfish) | 4.59 s / 354 MB | 60 s / 407 MB | 469 s / 558 MB |
| tx train, nb, cv(5) | 0.02 s / 351 MB | 0.11 s / 435 MB | 0.42 s / 633 MB |
| tx train, logit, cv(5) | 0.17 s / 356 MB | 1.63 s / 435 MB | 19 s / 627 MB |
| tx sim, to one document | 0.02 s / 347 MB | 0.05 s / 397 MB | 0.17 s / 481 MB |
| tx dup | 0.09 s / 370 MB | 0.40 s / 517 MB | 1.58 s / 804 MB |
| tx lda, k(20) | 3.34 s / 683 MB | 34 s / 1320 MB | 212 s / 1832 MB |
| tx stm, k(20) | 4.85 s / 683 MB | 12 s / 1330 MB | 49 s / 1849 MB |
| tx ppi with cluster() | 0.04 s / 352 MB | 0.05 s / 389 MB | 0.09 s / 457 MB |
| tx embed (MiniLM) | 2.88 s / 549 MB | 16 s / 558 MB | - |

## Versions

R 4.6.0: quanteda 4.5.1, quanteda.textstats 0.97.2, nsyllable 1.0.1, stringdist 0.9.17, sandwich 3.1.1, ca 0.72, Rtsne 0.17,
igraph 2.3.2, lpSolve 5.6.23. Python 3.13 environment: scikit-learn 1.9.1, sentence-transformers 6.0.1, transformers 5.17.0.
Nothing was installed or downloaded for the checks (the preprint was read from arXiv). The Python environment was an existing one and
was only read.

## To run it again

    PY=<python with scikit-learn and sentence-transformers> sh validation/scripts/run_all.sh <empty folder>    # BENCH=1 adds the speed table

It works on a copy of the repository, takes the shared Stata lock for one run at a time, and overwrites `validation/results`. The script was run once in this form without `BENCH=1`; the speed table was made with the same commands run by hand.
The path of Stata is fixed in `scripts/guard.sh` and `bench.sh`; `STATA_LOCK` sets the lock folder.

## Next steps for the software paper

Install the R packages stm, topicmodels, lda, quanteda.textmodels, arules, tokenizers, LiblineaR,
randomForest, LSX, sentimentr, udpipe, conText, keyATM, seededlda, dsl and ppi (or ppi_py and vaderSentiment in Python), then
run the existing scripts. That closes most of the list of unchecked items.
