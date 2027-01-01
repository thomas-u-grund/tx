# Readability differs from quanteda by up to 1.5 points because sentences and syllables are counted differently; the
# formulas on tx's own counts agree to 1e-14.
# Compare tx stats with quanteda.textstats, and MTLD and HD-D with a second implementation of their definitions.
#   Rscript tests/reference/stats_r.R <repo> <stata binary> <empty work folder> [R library]
a <- commandArgs(TRUE); if (length(a) > 3) .libPaths(c(a[4], .libPaths()))
suppressMessages({library(quanteda); library(quanteda.textstats); library(nsyllable)})
repo <- normalizePath(a[1]); stata <- a[2]; work <- a[3]; dir.create(work, recursive = TRUE, showWarnings = FALSE); setwd(work)
toks <- as.list(tokens_tolower(tokens(data_corpus_inaugural, remove_punct = TRUE, remove_symbols = TRUE, remove_numbers = TRUE)))
toks <- lapply(toks, function(t) t[grepl("^[a-z]+$", t)])
# the same words on both sides, in sentences of 20
text <- vapply(toks, function(t) paste(vapply(split(t, (seq_along(t) - 1) %/% 20), function(s)
  paste0(toupper(substr(s[1], 1, 1)), substring(paste(s, collapse = " "), 2), "."), ""), collapse = " "), "")
write.csv(data.frame(id = seq_along(text), text = text), "docs.csv", row.names = FALSE)
m <- c("words","sentences","syllables","ttr","cttr","herdan","guiraud","maas","yulek","simpson","fog","smog","ari","coleman","lix","rix","forcast","flesch","fk","mtld","hdd")
writeLines(c("clear all", sprintf('adopath ++ "%s/ado"', repo), sprintf('adopath ++ "%s/plugins/macos"', repo),
  "import delimited using docs.csv, clear varnames(1) stringcols(2) bindquote(strict) maxquotedrows(unlimited)", "tx set text, id(id)",
  paste("tx stats,", paste(m, collapse = " ")), paste("format tx_* %21.0g"), "export delimited id tx_* using out.csv, replace",
  "exit, clear STATA"), "run.do")
system2(stata, c("-b", "do", "run.do"))
if (!file.exists("out.csv")) stop("Stata run failed; see ", file.path(work, "run.log"))
x <- read.csv("out.csv")
q <- tokens(text, remove_punct = TRUE)
qs <- nsentence(text); qw <- ntoken(q); qy <- sapply(as.list(q), function(t) sum(nsyllable(t)))
cat("counts that differ: words", sum(x$tx_words != qw), " sentences", sum(x$tx_sentences != qs), "(total", sum(x$tx_sentences), "vs", sum(qs), ") syllables", sum(x$tx_syllables != qy), "(total", sum(x$tx_syllables), "vs", sum(qy, na.rm = TRUE), ")\n")
# the formulas on tx's counts, where no syllables of single words are needed
cat("lix from tx counts: largest difference", max(abs(x$tx_lix - (x$tx_words / x$tx_sentences + 100 * sapply(toks, function(t) sum(nchar(t) > 6)) / x$tx_words))), "\n")
cat("flesch from tx counts: largest difference", max(abs(x$tx_flesch - (206.835 - 1.015 * x$tx_words / x$tx_sentences - 84.6 * x$tx_syllables / x$tx_words))), "\n")
cat("ari from tx counts: largest difference", max(abs(x$tx_ari - (0.5 * x$tx_words / x$tx_sentences + 4.71 * sapply(toks, function(t) sum(nchar(t))) / x$tx_words - 21.43))), "\n")
ld <- textstat_lexdiv(q, c("TTR","CTTR","C","R","Maas","K","D"))
rd <- textstat_readability(corpus(text), c("FOG","SMOG","ARI","Coleman.Liau.short","LIW","RIX","FORCAST","Flesch","Flesch.Kincaid"))
show <- function(name, ref) cat(sprintf("%-8s largest difference %.2e  mean %.2e  correlation %.5f\n", name, max(abs(x[[paste0("tx_", name)]] - ref)), mean(abs(x[[paste0("tx_", name)]] - ref)), cor(x[[paste0("tx_", name)]], ref)))
for (i in 1:7) show(c("ttr","cttr","herdan","guiraud","maas","yulek","simpson")[i], ld[[c("TTR","CTTR","C","R","Maas","K","D")[i]]])
for (i in 1:9) show(c("fog","smog","ari","coleman","lix","rix","forcast","flesch","fk")[i], rd[[i + 1]])
one <- function(t) { f <- 0; seen <- character(); n <- 0
  for (w in t) { n <- n + 1; if (!(w %in% seen)) seen <- c(seen, w); if (length(seen) / n < .72) { f <- f + 1; seen <- character(); n <- 0 } }
  if (n) f <- f + (1 - length(seen) / n) / .28; length(t) / f }
show("mtld", sapply(toks, function(t) (one(t) + one(rev(t))) / 2))
show("hdd", sapply(toks, function(t) { f <- as.vector(table(t)); N <- length(t); sum(1 - phyper(0, f, N - f, 42)) / 42 }))
