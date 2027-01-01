# Compare tx collocations with quanteda.textstats and tx similar, dtm() with cor().
#   Rscript tests/reference/words_r.R <repo> <stata binary> <empty work folder> [R library]
a <- commandArgs(TRUE); if (length(a) > 3) .libPaths(c(a[4], .libPaths()))
suppressMessages({library(quanteda); library(quanteda.textstats)})
repo <- normalizePath(a[1]); stata <- a[2]; work <- a[3]; dir.create(work, recursive = TRUE, showWarnings = FALSE); setwd(work)
toks <- as.list(tokens_tolower(tokens(data_corpus_inaugural, remove_punct = TRUE, remove_symbols = TRUE, remove_numbers = TRUE)))
text <- vapply(lapply(toks, function(t) t[grepl("^[a-z]+$", t)]), paste, "", collapse = " ")
write.csv(data.frame(id = seq_along(text), text = text), "docs.csv", row.names = FALSE)
writeLines(c("clear all", sprintf('adopath ++ "%s/ado"', repo), sprintf('adopath ++ "%s/plugins/macos"', repo),
  "import delimited using docs.csv, clear varnames(1) stringcols(2) bindquote(strict) maxquotedrows(unlimited)", "tx set text, id(id)",
  "tx token, name(w)", "tx collocations, tokens(w) mincount(5) frame(c)", "frame c: export delimited using coll.csv, replace",
  "tx dtm, name(m) tokens(w)", "tx similar america, dtm(m) top(20)", "matrix S = r(similarity)", "local w `\"`r(words)'\"'",
  "file open f using sim.csv, write replace", 'file write f "word,r" _n', "forvalues i = 1/20 {", "  local x : word `i' of `w'",
  '  file write f "`x\'," %20.17f (S[`i\',1]) _n', "}", "file close f", "exit, clear STATA"), "run.do")
system2(stata, c("-b", "do", "run.do"))
if (!file.exists("sim.csv")) stop("Stata run failed; see ", file.path(work, "run.log"))
q <- textstat_collocations(tokens(text), size = 2, min_count = 5)
x <- read.csv("coll.csv"); j <- match(x$term, q$collocation)
cat("collocations: tx", nrow(x), " R", nrow(q), " unmatched", sum(is.na(j)), "\n")
cat("largest difference: count", max(abs(x$count - q$count[j])), " lambda", max(abs(x$lambda - q$lambda[j])), " z", max(abs(x$z - q$z[j])), "\n")
# phi and delta P from R's own count of the pairs: phi from chisq.test() without correction
big <- do.call(rbind, lapply(strsplit(text, " +"), function(w) { w <- w[w != ""]; if (length(w) > 1) cbind(head(w, -1), tail(w, -1)) }))
N <- nrow(big); f1 <- table(big[, 1]); f2 <- table(big[, 2]); f12 <- table(paste(big[, 1], big[, 2]))
ref <- t(sapply(x$term, function(term) {
  w <- strsplit(term, " ")[[1]]; n11 <- f12[[term]]; n10 <- f1[[w[1]]] - n11; n01 <- f2[[w[2]]] - n11
  tab <- matrix(c(n11, n01, n10, N - n11 - n10 - n01), 2)  # rows: first word yes, no; columns: second word yes, no
  p <- suppressWarnings(chisq.test(tab, correct = FALSE))$statistic
  c(phi = unname(sign(n11 * N - sum(tab[1, ]) * sum(tab[, 1])) * sqrt(p / N)),
    forward = prop.table(tab, 1)[1, 1] - prop.table(tab, 1)[2, 1], backward = prop.table(tab, 2)[1, 1] - prop.table(tab, 2)[1, 2])
}))
cat("phi and delta P: largest difference", max(abs(x$phi - ref[, "phi"])), max(abs(x$dpforward - ref[, "forward"])),
    max(abs(x$dpbackward - ref[, "backward"])), "\n")
m <- as.matrix(dfm(tokens(text)))
r <- cor(m, m[, "america"])[, 1]; s <- read.csv("sim.csv")
cat("correlations: largest difference", max(abs(s$r - r[s$word])), " same top 20", setequal(s$word, names(sort(r[names(r) != "america"], decreasing = TRUE))[1:20]), "\n")
