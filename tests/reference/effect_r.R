# tx effect against estimateEffect() of stm. Run: Rscript effect_r.R repo stata workdir data.csv (the data.csv models_r.R makes)
args <- commandArgs(TRUE); repo <- args[1]; stata <- args[2]; work <- args[3]; data <- args[4]
suppressMessages(library(stm)); dir.create(work, showWarnings = FALSE); d <- read.csv(data); setwd(work); write.csv(d, "data.csv", row.names = FALSE)
writeLines(c("args repo", "sysdir set PLUS \"`c(pwd)'/plus\"", "net install tx, from(\"`repo'\") replace",
  "import delimited using data.csv, clear varnames(1) bindquote(strict)", "tx set text, id(key)", "tx dtm, name(all)",
  "tx stm, dtm(all) k(4) prevalence(i.side c.y) name(s) generate(st)",
  "tx effect i.side c.y, model(s) draws(2000) seed(1)",
  "matrix b = e(b)", "matrix V = e(V)", "clear", "svmat double b", "export delimited using b.csv, replace datafmt",
  "clear", "matrix s = vecdiag(V)", "svmat double s", "export delimited using v.csv, replace datafmt"), "run.do")
invisible(system2(stata, c("-b", "do", "run.do", repo), stdout = FALSE))
if (!file.exists("v.csv")) { writeLines(tail(readLines("run.log"), 30)); quit(status = 1) }
words <- strsplit(tolower(gsub("[.]", "", d$text)), " "); terms <- sort(unique(unlist(words)))
docs <- lapply(words, function(w) { n <- tabulate(match(w, terms), length(terms)); i <- which(n > 0); rbind(as.integer(i), as.integer(n[i])) })
fit <- stm(docs, terms, K = 4, prevalence = ~ factor(side) + y, data = d, init.type = "Spectral", verbose = FALSE, control = list(recoverEG = FALSE))
set.seed(1); e <- estimateEffect(1:4 ~ factor(side) + y, fit, metadata = d, uncertainty = "Global", nsims = 2000)
s <- summary(e)$tables
rb <- unlist(lapply(s, function(x) x[c(2, 3, 1), 1])); rse <- unlist(lapply(s, function(x) x[c(2, 3, 1), 2]))
b <- as.numeric(read.csv("b.csv")[1, ]); se <- sqrt(as.numeric(read.csv("v.csv")[1, ]))
cat("tx coefficients:", length(b), " stm:", length(rb), "\n")
b <- b[se > 0]; se <- se[se > 0]
print(round(cbind(tx = b, stm = rb, tx_se = se, stm_se = rse), 5))
cat(sprintf("coefficients differ by at most %.1e; standard errors by at most %.1f%%\n", max(abs(b - rb)), 100 * max(abs(se / rse - 1))))
