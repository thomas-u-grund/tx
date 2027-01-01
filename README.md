<p align="center"><a href="https://txcommands.org/"><img src="website/jekyll/assets/logo.svg" alt="tx" width="140" height="140"></a></p>

# tx: text analysis for Stata

Website: <https://txcommands.org/>

Cite: [doi:10.5281/zenodo.25881315](https://doi.org/10.5281/zenodo.25881315)

Install in Stata 17 or later:

```
net install tx, from("https://txcommands.org/net/") replace
tx install
```

**A beta, experimental:** syntax and results may still change, so check results before you rely on them. Licence: GPL-3 or later, with a linking permission for Stata (`LICENSE`, `COPYING.exception`). Version 0.9.0, a beta (31 December 2026), covers reading and preparing text, description, dictionaries, sentiment, similarity, duplicates, hand coding, validation and
corrected regression, topic models, topics from embeddings, word vectors and text networks (embeddings, classifiers and language model coding are separate packages,
`txnn` and `txllm`). Used mainly on macOS, where the tests pass. Before `tx view` was added they also passed on Windows; on Linux (Ubuntu 22.04) the installation and first steps were checked, and the full tests last passed on the version of 28 December 2026. PDF import needs macOS or Windows, OCR import macOS. The package `gleanly` (collecting texts) has its own repository, `thomas-u-grund/gleanly`; `tx install` installs it from there.


## Website
Jekyll with the theme Just the Docs, in `website/`: pages in `pages/`, tutorials in `tutorials/` (their code in `examples/t*.do`), real Stata output in `output/`, the command reference
made from the help files. `python3 website/build.py --serve` shows it at http://127.0.0.1:4000 (`build.py --help` for the rest).
It is published only by starting the workflow "Deploy website" by hand.

## Help files
`tools/make_help.py` gives every help file the same layout and writes `help txtopical`, `help txalphabetical` and
`tests/stata/test_examples.do` from `tools/help_topics.py`. Run it after adding a command or changing an example.

## Layout
```
ado/       commands and help files
engine/    C++ library, no Stata code
plugin/    Stata Plugin Interface shim
tests/     engine/ plugin/ stata/ reference/
```

## Build and test
Needs CMake 3.21 or later and a C++17 compiler.
```
cmake -S . -B build -DCMAKE_BUILD_TYPE=Release
cmake --build build --config Release
ctest --test-dir build -C Release --output-on-failure
```
The plugin lands in `plugins/<platform>/`. The committed binaries there come from the GitHub build; do not commit local ones.

### Model plugin (optional)
```
cmake -S . -B build-nn -DCMAKE_BUILD_TYPE=Release -DTX_NN=ON -DCMAKE_OSX_ARCHITECTURES=arm64 -DCMAKE_OSX_DEPLOYMENT_TARGET=13.3
cmake --build build-nn --target txnn
```
The first build downloads llama.cpp. Model files are GGUF, made with llama.cpp's `convert_hf_to_gguf.py --outtype f32`
from the patched checkout in `build-nn/_deps/llama-src` (DistilBERT classifiers need the patch). They are installed
in Stata with `tx setup name, from(file.gguf)`. `tests/reference/models_transformers.py` checks them against Python.

Stata test, from an empty scratch folder (your own ado folders are not touched):
```
stata-mp -b do <repo>/tests/stata/run.do <repo> test_install
stata-mp -b do <repo>/tests/stata/run.do <repo> test_set
stata-mp -b do <repo>/tests/stata/run.do <repo> test_token
stata-mp -b do <repo>/tests/stata/run.do <repo> test_commands
stata-mp -b do <repo>/tests/stata/run.do <repo> test_infer
stata-mp -b do <repo>/tests/stata/run.do <repo> test_measure
stata-mp -b do <repo>/tests/stata/run.do <repo> test_names
stata-mp -b do <repo>/tests/stata/run.do <repo> test_topics    # set TX_TEST_MODEL to a MiniLM GGUF file for all checks
stata-mp -b do <repo>/tests/stata/run.do <repo> test_vectors
stata-mp -b do <repo>/tests/stata/run.do <repo> test_stm
stata-mp -b do <repo>/tests/stata/run.do <repo> test_models    # and test_scale, test_reshape, test_options, test_words, test_import,
                                                              # test_mail, test_geocode, test_explain (set TX_FINETUNE_GGUF, TX_ZEROSHOT_GGUF),
                                                              # test_discourse, test_map, test_plot, test_train, test_webuse, test_annotate, test_pdf (needs -DTX_PDFIUM),
                                                              # test_gold, test_tx_install, test_examples and test_site (need the folder txdata)
```
Reference environment: `Rscript tests/reference/check_env.R`. The comparisons with other software are in
`tests/reference/`; each file says how to run it.

Generated files: `tools/make_syllables.cpp` (CMake target `make_syllables`), `tools/make_vader.py`, `tools/make_lemmas.py`, `tools/make_wordlists.R`
and `tools/make_spelling.py`.
