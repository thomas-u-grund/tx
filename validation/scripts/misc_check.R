# keyness against stats::chisq.test, sentence counts against a known truth, string distances against stringdist
args <- commandArgs(TRUE); repo <- args[1]; stata <- args[2]; work <- args[3]; dir.create(file.path(work, "docs"), recursive = TRUE, showWarnings = FALSE)
suppressMessages({library(quanteda); library(stringdist)}); setwd(work)
texts <- as.character(data_corpus_inaugural); late <- as.integer(docvars(data_corpus_inaugural, "Year") > 1945)
for (i in seq_along(texts)) writeBin(charToRaw(enc2utf8(texts[[i]])), file.path("docs", i))
write.csv(data.frame(id = names(texts), late = late), "docs.csv", row.names = FALSE)
# 200 documents whose sentences are known
set.seed(4)
w <- c("policy", "school", "tax", "care", "vote", "house", "people", "money", "law", "work")
ns <- sample(1:12, 200, TRUE)
st <- sapply(ns, function(n) paste(replicate(n, { s <- paste(sample(w, sample(4:15, 1), TRUE), collapse = " "); paste0(toupper(substr(s, 1, 1)), substring(s, 2), sample(c(".", "?", "!"), 1)) }), collapse = " "))
write.csv(data.frame(id = 1:200, truth = ns, text = st), "sent.csv", row.names = FALSE)
# string pairs, with two accented letters
alphabet <- c(letters[1:6], " ", intToUtf8(233), intToUtf8(252))
r <- function() paste(sample(alphabet, sample(1:12, 1), TRUE), collapse = "")
pr <- data.frame(a = trimws(replicate(2000, r())), b = trimws(replicate(2000, r())))
pr <- pr[pr$a != "" & pr$b != "", ]; write.csv(pr, "pairs.csv", row.names = FALSE, fileEncoding = "UTF-8")
m <- c(lv = "lv", osa = "osa", dl = "dl", hamming = "hamming", lcs = "lcs", jw = "jw", qgram = "qgram", cosine = "cosine", jaccard = "jaccard")
writeLines(c("clear all", sprintf('adopath ++ "%s/ado"', repo), sprintf('adopath ++ "%s/plugins/macos"', repo),
  "import delimited using docs.csv, clear varnames(1) stringcols(1)", sprintf('gen strL body = fileread("%s/docs/" + string(_n))', work),
  "tx set body, id(id)", "tx dtm, name(m)", "tx keyness, dtm(m) by(late) target(1) measure(chi2) frame(k)",
  "frame k: format stat p %24.17g", "frame k: export delimited using chi.csv, replace datafmt",
  "import delimited using sent.csv, clear varnames(1) bindquote(strict)", "tx set text, id(id)", "tx stats, sentences words",
  "export delimited id truth tx_sentences tx_words using sent_out.csv, replace",
  "import delimited using pairs.csv, clear varnames(1) encoding(utf-8) stringcols(_all)",
  sprintf("tx strdist a b, method(%s) generate(%s)", m, names(m)), "format lv-jaccard %24.17g",
  "export delimited using dist.csv, replace datafmt", "exit, clear STATA"), "run.do")
invisible(system2(stata, c("-b", "do", "run.do")))
k <- read.csv("chi.csv", encoding = "UTF-8")
Nt <- sum(k$n_target); Nr <- sum(k$n_reference)
# tx corrects (Yates) only when an expected count is below 5, as its help says
ref <- t(mapply(function(a, b) { t2 <- matrix(c(a, b, Nt - a, Nr - b), 2); low <- min(outer(rowSums(t2), colSums(t2)) / sum(t2)) < 5
  x <- suppressWarnings(chisq.test(t2, correct = low)); c(x$statistic, x$p.value) }, k$n_target, k$n_reference))
cat(sprintf("keyness chi2 vs stats::chisq.test, %d terms: |statistic| %.1e (relative to max(stat,1)), p %.1e\n",
  nrow(k), max(abs(abs(k$stat) - ref[, 1]) / pmax(ref[, 1], 1)), max(abs(k$p - ref[, 2]))))
s <- read.csv("sent_out.csv")
cat(sprintf("sentences: tx equals the known number in %d of %d documents (total %d, truth %d)\n", sum(s$tx_sentences == s$truth), nrow(s), sum(s$tx_sentences), sum(s$truth)))
d <- read.csv("dist.csv", encoding = "UTF-8", colClasses = c("character", "character", rep("numeric", length(m))))
for (i in names(m)) {
  args <- list(d$a, d$b, method = m[[i]]); if (i %in% c("qgram", "cosine", "jaccard")) args$q <- 2; if (i == "jw") args$p <- 0.1
  y <- do.call(stringdist, args); y[is.infinite(y) | is.nan(y)] <- NA
  x <- d[[i]]; both <- !is.na(x) & !is.na(y)
  cat(sprintf("strdist %-8s pairs %d, largest difference %.1e, missing on one side only: %d\n", i, sum(both), if (any(both)) max(abs(x[both] - y[both])) else NA, sum(is.na(x) != is.na(y))))
}
