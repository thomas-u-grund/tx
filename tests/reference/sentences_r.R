# How often tx reshape, by(sentence) splits like tokenizers and quanteda. No two splitters agree on everything.
#   Rscript tests/reference/sentences_r.R <repo> <stata binary> <empty work folder> [R library]
a <- commandArgs(TRUE); if (length(a) > 3) .libPaths(c(a[4], .libPaths()))
suppressMessages({library(quanteda); library(tokenizers)})
repo <- normalizePath(a[1]); stata <- a[2]; work <- a[3]; dir.create(work, recursive = TRUE, showWarnings = FALSE); setwd(work)
text <- gsub("[[:space:]]+", " ", as.character(data_corpus_inaugural))
write.csv(data.frame(id = seq_along(text), text = text), "docs.csv", row.names = FALSE)
writeLines(c("clear all", sprintf('adopath ++ "%s/ado"', repo), sprintf('adopath ++ "%s/plugins/macos"', repo),
  "import delimited using docs.csv, clear varnames(1) stringcols(2) bindquote(strict) maxquotedrows(unlimited)", "tx set text, id(id)",
  "tx reshape, unit(sentence) frame(s)", "frame s: export delimited id part text using out.csv, replace", "exit, clear STATA"), "run.do")
system2(stata, c("-b", "do", "run.do"))
if (!file.exists("out.csv")) stop("Stata run failed; see ", file.path(work, "run.log"))
x <- read.csv("out.csv")
ours <- split(trimws(x$text), x$id)
for (name in c("tokenizers", "quanteda")) {
  theirs <- if (name == "tokenizers") tokenize_sentences(text) else lapply(as.list(tokens(text, what = "sentence")), trimws)
  same <- sum(mapply(function(a, b) length(intersect(a, b)), ours, theirs))
  cat(sprintf("%-10s tx %d sentences, %s %d, identical %d (%.1f%% of tx)\n", name, nrow(x), name, sum(lengths(theirs)), same, 100 * same / nrow(x)))
}
