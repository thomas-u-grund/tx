# Spike: llama.cpp inside a Stata plugin

Throwaway code. Run 2026-12-26 on an Apple M5 Pro, on battery, StataNow 19.5 MP and Stata 17 BE.
llama.cpp commit `525dba5653262812d0a607e9ef1d81a9c74a2fee` (MIT), linked statically. Plugin size 12.8 MB, arm64 only,
depends on macOS system libraries only.

Models (both marked Apache 2.0 on Hugging Face), converted to 32-bit GGUF:
`sentence-transformers/all-MiniLM-L6-v2` and `distilbert/distilbert-base-uncased-finetuned-sst-2-english`.

## Correctness against Python (53 texts, same result on CPU and GPU)
| | Result |
|---|---|
| Token counts | identical |
| Embeddings | cosine at least 0.99999, largest element difference 0.0008 |
| Class probabilities | largest difference 0.003, all labels agree (after the patch) |

## Speed, documents per second (2,000 documents of about 150 tokens; one run per setting)
| | llama.cpp CPU | PyTorch CPU | llama.cpp GPU | PyTorch GPU |
|---|---|---|---|---|
| Embeddings (MiniLM) | 238 | 329 | 1,093 | 1,314 |
| Classifier (DistilBERT) | 98 | 108 | 565 | 439 |

Best setting tried for each. Batch size matters: 1,024 tokens was good throughout, 256 much slower.

## Two problems found
1. **Crash on unload.** With a model loaded, `clear all` killed Stata (exit 134): ggml's Metal cleanup aborts when
   the plugin is unloaded. Fixed by releasing the model in an `atexit` handler; `clear all`, reload and exit then pass.
2. **Wrong DistilBERT probabilities** (up to 0.05 off). llama.cpp has no `relu` classifier activation and applies
   `tanh`. `distilbert-relu.patch` adds it to llama.cpp and its converter. The model file must be converted with it.

## Not covered
Windows, Linux, Intel Macs, other model families, local LLM text generation, the Break key, quantised models,
damaged model files.

## Run
Build llama.cpp statically (`GGML_OPENMP=OFF`, `GGML_METAL_EMBED_LIBRARY=ON`), apply the patch, link `spike.cpp`
with `plugin/spi/stplugin.c`. `spike.do` takes: plugin, model folder, reference folder, output folder.
