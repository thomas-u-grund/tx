# Compare tx scale, affinity with textmodel_affinity() of quanteda.textmodels.
#   Rscript tests/reference/affinity_r.R <repo> <stata binary> <empty work folder> [R library]
a <- commandArgs(TRUE); if (length(a) > 3) .libPaths(c(a[4], .libPaths()))
suppressMessages({library(quanteda); library(quanteda.textmodels)})
repo <- normalizePath(a[1]); stata <- a[2]; work <- a[3]; dir.create(work, recursive = TRUE, showWarnings = FALSE); setwd(work)
toks <- as.list(tokens_tolower(tokens(data_corpus_inaugural, remove_punct = TRUE, remove_symbols = TRUE, remove_numbers = TRUE)))
text <- vapply(lapply(toks, function(t) t[grepl("^[a-z]+$", t)]), paste, "", collapse = " ")
n <- length(text); ref <- rep(NA, n); ref[c(10, 20, 30)] <- 0; ref[c(40, 50)] <- 1
write.csv(data.frame(id = seq_len(n), text = text, ref = ref), "docs.csv", row.names = FALSE, na = "")
writeLines(c("clear all", sprintf('adopath ++ "%s/ado"', repo), sprintf('adopath ++ "%s/plugins/macos"', repo),
  "import delimited using docs.csv, clear varnames(1) stringcols(2) bindquote(strict) maxquotedrows(unlimited)", "tx set text, id(id)",
  "tx dtm, name(m)", "tx scale, dtm(m) reference(ref) affinity generate(theta) se(se)", "format theta se %24.17g",
  "export delimited id theta se using out.csv, replace datafmt", "exit, clear STATA"), "run.do")
system2(stata, c("-b", "do", "run.do"))
if (!file.exists("out.csv")) stop("Stata run failed; see ", file.path(work, "run.log"))
x <- read.csv("out.csv")
d <- dfm(tokens(text))
m <- textmodel_affinity(d, factor(ref, levels = c(0, 1)))
p <- predict(m, newdata = d)
cat("affinity: largest difference theta", max(abs(x$theta - p$coefficients[, 2])), " se", max(abs(x$se - p$se[, 2])), "\n")
