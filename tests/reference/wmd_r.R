# Compare tx sim, measure(wmd|rwmd) with the transportation problem solved by lpSolve.
#   Rscript tests/reference/wmd_r.R <repo> <stata binary> <empty work folder> [R library]
a <- commandArgs(TRUE); if (length(a) > 3) .libPaths(c(a[4], .libPaths()))
suppressMessages(library(lpSolve))
repo <- normalizePath(a[1]); stata <- a[2]; work <- a[3]; dir.create(work, recursive = TRUE, showWarnings = FALSE); setwd(work)
set.seed(7)
vocab <- paste0("w", letters[1:26], letters[26:1]); V <- matrix(round(rnorm(26 * 5), 3), 26, 5, dimnames = list(vocab, NULL))
docs <- lapply(1:60, function(i) sample(vocab, sample(2:30, 1), replace = TRUE))
write.csv(data.frame(id = seq_along(docs), text = sapply(docs, paste, collapse = " ")), "docs.csv", row.names = FALSE)
write.csv(data.frame(word = vocab, setNames(as.data.frame(V), paste0("v", 1:5))), "vectors.csv", row.names = FALSE)
writeLines(c("clear all", sprintf('adopath ++ "%s/ado"', repo), sprintf('adopath ++ "%s/plugins/macos"', repo),
  "import delimited using vectors.csv, clear varnames(1) asdouble", "frame copy default vec",
  "import delimited using docs.csv, clear varnames(1)", "tx set text, id(id)", "tx dtm, name(m)",
  "tx sim, dtm(m) to(1) generate(w) measure(wmd) vectors(vec)", "tx sim, dtm(m) to(1) generate(r) measure(rwmd) vectors(vec)",
  "format w r %24.17g", "export delimited id w r using out.csv, replace datafmt", "exit, clear STATA"), "run.do")
system2(stata, c("-b", "do", "run.do"))
if (!file.exists("out.csv")) stop("Stata run failed; see ", file.path(work, "run.log"))
x <- read.csv("out.csv")
one <- function(d, e) {
  p <- table(d) / length(d); q <- table(e) / length(e)
  C <- outer(names(p), names(q), Vectorize(function(i, j) sqrt(sum((V[i, ] - V[j, ])^2))))
  c(lp.transport(C, "min", rep("=", length(p)), as.vector(p) * length(d) * length(e), rep("=", length(q)), as.vector(q) * length(d) * length(e))$objval / (length(d) * length(e)),
    max(sum(p * apply(C, 1, min)), sum(q * apply(C, 2, min))))
}
ref <- t(sapply(docs, one, docs[[1]]))
cat("wmd: largest difference", max(abs(x$w - ref[, 1])), "\nrwmd: largest difference", max(abs(x$r - ref[, 2])), "\n")
