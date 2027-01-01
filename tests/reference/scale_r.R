# Compare tx scale with quanteda.textmodels on the inaugural speeches.
# 26 Dec 2026: Wordscores equal to 1e-15; Wordfish theta within 0.0005 (quanteda treats 3 as the standard deviation of
# the prior on beta, although its help calls the priors precisions).
#   Rscript tests/reference/scale_r.R <repo> <stata binary> <empty work folder> [R library]
a <- commandArgs(TRUE); if (length(a) > 3) .libPaths(c(a[4], .libPaths()))
suppressMessages({library(quanteda); library(quanteda.textmodels)})
repo <- normalizePath(a[1]); stata <- a[2]; work <- a[3]; dir.create(work, recursive = TRUE, showWarnings = FALSE); setwd(work)
toks <- tokens(data_corpus_inaugural, remove_punct = TRUE, remove_symbols = TRUE, remove_numbers = TRUE)
toks <- tokens_keep(tokens_remove(tokens_tolower(toks), stopwords("en")), "^[a-z]+$", valuetype = "regex")
freq <- docfreq(dfm(toks)); toks <- tokens_keep(toks, names(freq)[freq >= 5])
text <- vapply(as.list(toks), paste, "", collapse = " ")
year <- docvars(data_corpus_inaugural, "Year")
ref <- ifelse(seq_along(text) %% 4 == 0, (year - 1900) / 50, NA)
write.csv(data.frame(id = seq_along(text), text = text, ref = ref), "docs.csv", row.names = FALSE, na = "")
writeLines(c("clear all", "set more off", sprintf('adopath ++ "%s/ado"', repo), sprintf('adopath ++ "%s/plugins/macos"', repo),
  "import delimited using docs.csv, clear varnames(1) stringcols(2) asdouble bindquote(strict) maxquotedrows(unlimited)",
  "tx set text, id(id)", "tx dtm, name(m)",
  "tx scale, dtm(m) generate(theta) se(se) frame(w) tolerance(1e-13) maxiter(5000)",
  "tx scale, dtm(m) reference(ref) generate(ws) se(wsse) rescaled(lbg) frame(ww)",
  "export delimited id theta se ws wsse lbg using out.csv, replace", "frame w: export delimited using words.csv, replace",
  "frame ww: export delimited using scores.csv, replace", "exit, clear STATA"), "run.do")
system2(stata, c("-b", "do", "run.do"))
if (!file.exists("scores.csv")) stop("Stata run failed; see ", file.path(work, "run.log"))
m <- dfm(tokens(text)); mine <- read.csv("out.csv")
cat("documents", ndoc(m), " words", nfeat(m), "\n\n== wordfish\n")
f <- textmodel_wordfish(m, dir = c(1, 2), tol = c(1e-13, 1e-13))
w <- read.csv("words.csv"); i <- match(w$term, f$features)
cat("largest difference: theta", max(abs(mine$theta - f$theta)), " se", max(abs(mine$se - f$se.theta)),
    " beta", max(abs(w$beta - f$beta[i])), " psi", max(abs(w$psi - f$psi[i])), "\n")
cat("correlation of theta", cor(mine$theta, f$theta), "\n")
cat("\n== wordscores\n")
train <- !is.na(ref)
s <- textmodel_wordscores(m[train, ], ref[train])
p <- predict(s, newdata = m, se.fit = TRUE)
l <- predict(s, newdata = m[!train, ], rescaling = "lbg")
sc <- read.csv("scores.csv"); j <- match(sc$term, names(coef(s)))
cat("words: R", length(coef(s)), " tx", nrow(sc), " largest difference", max(abs(sc$score - coef(s)[j])), "\n")
cat("largest difference: score", max(abs(mine$ws - p$fit)), " se", max(abs(mine$wsse - p$se.fit)),
    " rescaled", max(abs(mine$lbg[!train] - l)), "\n")
