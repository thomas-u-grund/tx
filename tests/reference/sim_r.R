# Compare the measures and weightings of tx sim with quanteda, and with the definitions where quanteda has none.
#   Rscript tests/reference/sim_r.R <repo> <stata binary> <empty work folder> [R library]
a <- commandArgs(TRUE); if (length(a) > 3) .libPaths(c(a[4], .libPaths()))
suppressMessages({library(quanteda); library(quanteda.textstats)})
repo <- normalizePath(a[1]); stata <- a[2]; work <- a[3]; dir.create(work, recursive = TRUE, showWarnings = FALSE); setwd(work)
toks <- as.list(tokens_tolower(tokens(data_corpus_inaugural, remove_punct = TRUE, remove_symbols = TRUE, remove_numbers = TRUE)))
text <- vapply(lapply(toks, function(t) t[grepl("^[a-z]+$", t)]), paste, "", collapse = " ")
write.csv(data.frame(id = seq_along(text), text = text), "docs.csv", row.names = FALSE)
measures <- c("cosine","correlation","jaccard","dice","euclidean","manhattan","hellinger","jensenshannon")
schemes <- c("prop","binary","log","augmented","tfidf","bm25")
writeLines(c("clear all", sprintf('adopath ++ "%s/ado"', repo), sprintf('adopath ++ "%s/plugins/macos"', repo),
  "import delimited using docs.csv, clear varnames(1) stringcols(2) bindquote(strict) maxquotedrows(unlimited)", "tx set text, id(id)",
  "tx dtm, name(m)",
  sprintf("tx sim, dtm(m) to(1) generate(m_%s) measure(%s)", measures, measures),
  sprintf("tx sim, dtm(m) to(1) generate(w_%s) weighting(%s)", schemes, schemes),
  "format m_* w_* %24.17g", "export delimited id m_* w_* using out.csv, replace datafmt",
  "tx sim, dtm(m) frame(n) top(3) measure(manhattan)", "frame n: export delimited using near.csv, replace", "exit, clear STATA"), "run.do")
system2(stata, c("-b", "do", "run.do"))
if (!file.exists("near.csv")) stop("Stata run failed; see ", file.path(work, "run.log"))
x <- read.csv("out.csv")
d <- dfm(tokens(text)); m <- as.matrix(d); p <- m / rowSums(m)
show <- function(name, got, ref) cat(sprintf("%-16s largest difference %.2e\n", name, max(abs(got - ref))))
for (s in c("cosine","correlation","jaccard","dice"))
  show(s, x[[paste0("m_", s)]], as.matrix(textstat_simil(d, d[1, ], method = s))[, 1])
for (s in c("euclidean","manhattan")) show(s, x[[paste0("m_", s)]], as.matrix(textstat_dist(d, d[1, ], method = s))[, 1])
show("hellinger", x$m_hellinger, apply(p, 1, function(r) sqrt(sum((sqrt(r) - sqrt(p[1, ]))^2) / 2)))
kl <- function(a, b) sum(ifelse(a > 0, a * log(a / b), 0))
show("jensenshannon", x$m_jensenshannon, apply(p, 1, function(r) (kl(r, (r + p[1, ]) / 2) + kl(p[1, ], (r + p[1, ]) / 2)) / 2))
cosine <- function(w) as.vector(w %*% w[1, ]) / sqrt(rowSums(w^2) * sum(w[1, ]^2))
show("prop", x$w_prop, cosine(p))
show("binary", x$w_binary, cosine((m > 0) * 1))
show("log", x$w_log, cosine(as.matrix(dfm_weight(d, "logcount"))))
show("augmented", x$w_augmented, cosine(as.matrix(dfm_weight(d, "augmented"))))
show("tfidf", x$w_tfidf, cosine(as.matrix(dfm_tfidf(d))))
n <- nrow(m); df <- colSums(m > 0); idf <- log((n - df + .5) / (df + .5) + 1)
show("bm25", x$w_bm25, cosine(t(idf * t(m * 2.2 / (m + 1.2 * (.25 + .75 * rowSums(m) / mean(rowSums(m))))))))
near <- read.csv("near.csv"); D <- as.matrix(textstat_dist(d, method = "manhattan")); diag(D) <- Inf
want <- unlist(lapply(1:n, function(i) sort(D[i, ])[1:3]))
show("nearest", near$distance, want)
