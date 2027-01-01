#!/bin/sh
# Runs every check of VALIDATION.md on a copy of the repository and writes validation/results/.
#   sh validation/scripts/run_all.sh <empty work folder>
# Environment: PY = a Python with numpy, scikit-learn and sentence-transformers; GGUF = all-MiniLM-L6-v2 as gguf.
# Nothing is installed or downloaded. Benchmarks are only run with BENCH=1.
set -u
V=$(cd "$(dirname "$0")/.." && pwd); R=$(dirname "$V"); S="$V/scripts"; O="$V/results"
W=$(mkdir -p "$1" && cd "$1" && pwd); SNAP="$W/snap"
PY=${PY:-python3}; GGUF=${GGUF:-$R/../tx-dist/test-models/minilm.gguf}
mkdir -p "$SNAP" "$O"
(cd "$R" && rsync -a --exclude __pycache__ ado plugins models txdata tests spikes engine plugin third_party tools CMakeLists.txt VERSION stata.toc *.pkg "$SNAP/")
(cd "$R" && git rev-parse HEAD; git status --short; shasum ado/_tx_infer.ado plugins/macos/*; date) > "$O/snapshot.txt"

# existing comparisons with R
for s in dtm_quanteda keyness_quanteda measure_quanteda words_r stats_r sim_r wmd_r tsne_r discourse_r; do
  (cd "$W" && Rscript "$SNAP/tests/reference/$s.R" "$SNAP" "$S/stata.sh" "$W/$s" > "$O/$s.txt" 2>&1; echo "[exit $?]" >> "$O/$s.txt")
done
# new comparisons
(cd "$W" && Rscript "$S/models_check.R" "$SNAP" "$S/stata.sh" "$W/models" > "$O/models_check.txt" 2>&1
  "$PY" -I -B "$S/lda_sklearn.py" "$W/models" 2>/dev/null >> "$O/models_check.txt")
for s in scale_check misc_check more_check; do
  (cd "$W" && Rscript "$S/$s.R" "$SNAP" "$S/stata.sh" "$W/$s" > "$O/$s.txt" 2>&1; echo "[exit $?]" >> "$O/$s.txt")
done
mkdir -p "$W/train" "$W/embed" "$W/infer"
"$PY" -I -B -W ignore "$S/train_check.py" "$SNAP" "$S/stata.sh" "$W/train" > "$O/train_check.txt" 2>/dev/null
HF_HUB_OFFLINE=1 "$PY" -I -B -W ignore "$S/embed_check.py" "$SNAP" "$S/stata.sh" "$W/embed" "$GGUF" > "$O/embed_check.txt" 2>/dev/null
(cd "$W/infer" && "$S/stata.sh" -b do "$S/infer_check.do" "$SNAP" >/dev/null && Rscript "$S/infer_check.R" > "$O/infer_check.txt" 2>&1; cp infer_compare.csv "$O/")
(cd "$W/infer" && Rscript "$S/mc_cluster_check.R" "$S" > "$O/mc_cluster_check.txt" 2>&1; cp mc_cluster_check.csv "$O/")

# the Stata tests (those that need the network are left out)
: > "$O/stata_tests.txt"
for f in "$SNAP"/tests/stata/test_*.do; do
  t=$(basename "$f" .do)
  case $t in test_webuse|test_tx_install|test_gleanly) echo "$t: skipped (network or gleanly repository)" >> "$O/stata_tests.txt"; continue;; esac
  mkdir -p "$W/t/$t"; cp "$S/run_test.do" "$W/t/$t/"
  (cd "$W/t/$t" && "$S/stata.sh" -b do run_test.do "$SNAP" "$t" > guard.out)
  r=$(cat "$W/t/$t"/*.log | grep -E '^VALIDATION-(PASS|FAIL)' | head -1)
  echo "$t: ${r:-no result (killed or crashed)}" >> "$O/stata_tests.txt"
done

# engine tests, built from the copy (this rebuilds the plugin inside the copy only, so it comes last)
(cmake -S "$SNAP" -B "$W/ebuild" -DFETCHCONTENT_FULLY_DISCONNECTED=ON -DCMAKE_OSX_ARCHITECTURES=arm64 > "$W/cm.log" 2>&1 &&
  cmake --build "$W/ebuild" -j 8 > "$W/cb.log" 2>&1 && cd "$W/ebuild" && ctest) > "$O/engine_ctest.txt" 2>&1

if [ "${BENCH:-0}" = 1 ]; then
  mkdir -p "$W/bench/data"; unzip -o -q "$SNAP/txdata/tx_housing.zip" -d "$W/bench/data"
  : > "$O/benchmarks.txt"
  for n in 1000 5000 20000; do
    for w in load token dtm stats sentiment summarize keyness lsa scale nb logit sim dup lda stm ppi embed; do
      [ $w = embed ] && [ $n = 20000 ] && continue
      mkdir -p "$W/bench/${w}_$n"
      (cd "$W/bench/${w}_$n" && "$S/bench.sh" "$SNAP" "$W/bench/data/tx_housing.txdta" $n $w "$GGUF") >> "$O/benchmarks.txt"
    done
  done
fi
echo done
