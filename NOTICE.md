# Third-party code

| Files | Source | Terms |
|---|---|---|
| `third_party/utf8proc/` | utf8proc v2.12.0, github.com/JuliaStrings/utf8proc (79cdd5ab) | MIT; data under the Unicode licence (LICENSE.md) |
| `third_party/snowball/` | Snowball v3.2.1, github.com/snowballstem/snowball (dfa0d182), Hyphenation patterns hyph-en-us from hyphenation/tex-hyphen (Kuiken; free to copy and change with the notice kept; `tools/make_hyphens.py`). UTF-8 stemmers for 12 languages generated with `make dist_libstemmer_c`; stop word lists as in the R package stopwords (`tools/make_stopwords.R`) | BSD 3-clause (COPYING) |
| `third_party/cmudict/`, `engine/src/syllables_en.inc` | CMU Pronouncing Dictionary, github.com/cmusphinx/cmudict (74790861); the .inc holds the syllable counts the spelling rule gets wrong | BSD 2-clause (LICENSE) |
| `third_party/vader/`, `engine/src/vader_en.inc`, `engine/src/sentiment.cpp` | VADER 3.3.2, github.com/cjhutto/vaderSentiment (44fc044c): lexicons copied, scoring rules ported to C++ | MIT (LICENSE.txt) |
| fetched at build time, not in the repository | llama.cpp with ggml, github.com/ggml-org/llama.cpp (525dba56), linked into `txnn.plugin`; `plugin/txnn/bert.patch` changes it (ReLU for DistilBERT heads, the exact GELU for BERT-type layers) | MIT (`ado/tx_thirdparty_nn.txt`) |
| `third_party/nlohmann/` | JSON for Modern C++ 3.12.0, github.com/nlohmann/json, copied from the llama.cpp checkout; linked into `txllm.plugin` | MIT (LICENSE; `ado/tx_thirdparty_llm.txt`) |
| not shipped | libcurl of the operating system, used by `txllm.plugin` | curl licence (MIT-style) |
| `ado/tx_thirdparty.txt` | The licence texts above, installed with the package | |
| `engine/src/explain.cpp`, `learn.cpp`, `plugin/txnn/finetune.inc` (own code) | Written from the published methods (LIME, Ribeiro et al. 2016; sampled Shapley values, Castro et al. 2009; BERT fine-tuning, Devlin et al. 2019); the encoder of `finetune.inc` computes what llama.cpp (MIT) computes | own |
| `engine/src/mail.cpp`, `ado/tx_geocode.ado` (own code) | Written from RFC 5322, 2045-2047 and 2231 and the mbox convention; `tx geocode` reads GeoNames files (CC BY 4.0) that the user downloads, none is shipped | own |
| `engine/src/topics.cpp` (own code) | UMAP and HDBSCAN written from the published methods; behaviour checked against umap-learn 0.6.1 (BSD 3-clause), BERTopic 0.17.4 (MIT) and hdbscan (BSD 3-clause), none of them shipped or copied | own |
| `engine/src/topics.cpp`, approximate neighbour search | written after pynndescent 0.8.2, github.com/lmcinnes/pynndescent: same settings and structure | BSD 2-clause (`ado/tx_thirdparty.txt`) |
| `engine/src/topicmodel.cpp` (structural topic model) | stm 1.3.10, github.com/bstewart/stm: spectral start, variational EM, labels and effects ported to C++ | MIT, Copyright (c) 2017 Roberts, Stewart and Tingley (`ado/tx_thirdparty.txt`) |
| `engine/src/topicmodel.cpp` (LDA), `network.cpp`, `wordvec.cpp` (own code) | Written from the published methods; compared with topicmodels (GPL-2), textnets, tidytext, widyr and irlba, none of them shipped or copied | own |
| `engine/src/scale.cpp`, `measure.cpp`, `analysis.cpp`, `convert.cpp` (own code) | Written from the published methods and definitions; compared with quanteda, quanteda.textstats, quanteda.textmodels, koRpus (GPL), tokenizers (MIT) and lpSolve (LGPL), none of them shipped or copied | own |
| `engine/src/classify.cpp`, `rules.cpp`, `tsne.cpp` (own code) | Written from the published methods; compared with quanteda.textmodels, LiblineaR (BSD 3-clause), glmnet, rpart, randomForest, arules and Rtsne (GPL), none of them shipped or copied | own |
| `third_party/wordnet/`, `engine/src/wordnet_en.inc`, `engine/src/lemma.cpp` | Lemmas, exception lists and counts of Princeton WordNet 3.0 (wordnet.princeton.edu); the rules of its morphy, written from the documentation and compared with NLTK (Apache 2.0, not shipped) | WordNet licence (LICENSE, `ado/tx_thirdparty.txt`) |
| `third_party/scowl/`, `engine/src/words_en.inc` | SCOWL 2020.12.07, wordlist.aspell.net: words up to size 60 | SCOWL permissive licence, sale allowed (Copyright, `ado/tx_thirdparty.txt`) |
| `engine/src/stopwords_lang.inc` | Snowball stop word lists of 14 languages, via the R package `stopwords` | BSD 3-clause |
| `engine/src/language.cpp`, `tagger.cpp` (own code) | Stop-word language guess, edit distance, averaged perceptron, written from the published methods; compared with NLTK (Apache 2.0) and hunspell, not shipped | own |
| `engine/src/decompose.cpp`, `topictree.cpp`, GloVe in `wordvec.cpp`, Gibbs and supervised LDA in `topicmodel.cpp` (own code) | Written from the published methods; compared with lsa, quanteda, lda, lexRankr, text2vec, LSAfun, topicmodels, none of them shipped or copied | own |
| `txdata/tx_housing.zip`, `tx_housing_sample.txdta` | UK Parliament, Hansard: contributions that mention "housing", 2019-2026, with party from the Members API. Contains Parliamentary information licensed under the Open Parliament Licence v3.0. Names members; the licence does not cover personal data | Open Parliament Licence v3.0 |
| `txdata/tx_inaugural.txdta` | US presidents' inaugural addresses, public domain texts, with year, president and party, as collected in the R package quanteda (GPL). The other example datasets are invented for tx. To confirm with a lawyer before sale, or replace with a copy taken from a government source | texts public domain |
| `engine/src/topicmodel.cpp` (content covariate, new documents) | follows `jeffreysKappa` and `fitNewDocuments` of stm (MIT) | MIT, as above |
| `models/tx_en_ewt.txtagger`, `models/tx_en_ewt.txparser` (package `txen`) | Weights trained by `tools/make_tagger.cpp` and `tools/make_parser.cpp` on UD English-EWT (commit 491be069; the tagger also on `tools/tagger_extra_en.conllu`, our own sentences), annotations © The Board of Trustees of The Leland Stanford Junior University | treebank CC BY-SA 4.0; model treated as not adapted material, to be confirmed by a lawyer (`models/tx_en_ewt_credit.txt`) |
| `plugins/macos/txpdfium.dylib` (package `txpdf`) | PDFium, prebuilt by github.com/bblanchon/pdfium-binaries (chromium/8230) | BSD 3-clause and other permissive licences, all in `ado/tx_thirdparty_pdf.txt`; build scripts MIT |
| `models/tx_de.*` | UD German-GSD, commit f223fbc3; see `models/tx_de_credit.txt` | CC BY-SA 4.0 |
| `models/tx_fr.*` | UD French-GSD, commit 7110d466; see `models/tx_fr_credit.txt` | CC BY-SA 4.0 |
| `models/tx_es.*` | UD Spanish-AnCora, commit 3ea1f747; see `models/tx_es_credit.txt` | CC BY 4.0 |
| `models/tx_it.*` | UD Italian-MarkIT, commit 40d33300; see `models/tx_it_credit.txt` | CC BY 4.0 |
| `models/tx_pt.*` | UD Portuguese-Porttinari, commit 36e089fd; see `models/tx_pt_credit.txt` | CC BY 4.0 |
| `models/tx_nl.*` | UD Dutch-Alpino, commit cc9c460a; see `models/tx_nl_credit.txt` | CC BY-SA 4.0 |
| `models/tx_sv.*` | UD Swedish-Talbanken, commit 0185ae1f; see `models/tx_sv_credit.txt` | CC BY-SA 4.0 |
| `models/tx_no.*` | UD Norwegian-Bokmaal, commit 3e6c989e; see `models/tx_no_credit.txt` | CC BY-SA 4.0 |
| `models/tx_da.*` | UD Danish-DDT, commit 179e9ae3; see `models/tx_da_credit.txt` | CC BY-SA 4.0 |
| `models/tx_fi.*` | UD Finnish-TDT, commit 32b508c0; see `models/tx_fi_credit.txt` | CC BY-SA 4.0 |
| `models/tx_ru.*` | UD Russian-GSD, commit 71b92ce4; see `models/tx_ru_credit.txt` | CC BY-SA 4.0 |
| `models/tx_en_names.txnames` (package `txen`) | Weights trained by `tools/make_names.cpp` on Universal NER (UNER_English-EWT) and Few-NERD; lists of names from Few-NERD and GeoNames | UNER and Few-NERD CC BY-SA 4.0, GeoNames CC BY 4.0 (attribution); model treated as not adapted material, but it holds name lists taken from these sources: to be confirmed by a lawyer (`models/tx_en_names_credit.txt`) |
| `plugins/macos/txocr.plugin`, `models/tx_eng.traineddata` (package `txocr`) | Tesseract 5.5.3 and its English model (tessdata_fast 4.1.0), Leptonica 1.87.0, stb_image | Apache 2.0, BSD 2-clause, public domain/MIT; texts in `ado/tx_thirdparty_ocr.txt` |
| lasso content model in `engine/src/topicmodel.cpp` (own code) | Friedman, Hastie and Tibshirani 2010; follows `mnreg` of stm (MIT); compared with glmnet (GPL-2), not shipped or copied | own |
| `engine/src/emoji_en.inc` | Emoji names from Unicode `emoji-test.txt` 18.0 (`tools/make_emoji.py`); notice in `ado/tx_thirdparty.txt` | Unicode License v3 |
| `engine/src/stopwords_en.inc` | Snowball English stop word list, via the R package `stopwords` 2.3 | BSD 3-clause |
| `plugin/spi/stplugin.h`, `stplugin.c` | StataCorp, Stata Plugin Interface 3.0, https://www.stata.com/plugins/ | StataCorp copyright, unchanged |
