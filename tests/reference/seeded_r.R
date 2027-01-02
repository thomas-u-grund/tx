# tx lda with seedwords() against seededlda and keyATM. The samplers draw differently, so the topics are compared, not the digits.
# Run: Rscript seeded_r.R repo stata workdir
suppressMessages({library(quanteda); library(seededlda); library(keyATM)})
args <- commandArgs(TRUE); repo <- args[1]; stata <- args[2]; work <- args[3]
dir.create(work, showWarnings = FALSE, recursive = TRUE); repo <- normalizePath(repo)
run <- function(lines) { writeLines(c("clear all", "set more off", sprintf('adopath ++ "%s/ado"', repo), sprintf('adopath ++ "%s/plugins/macos"', repo), lines, 'file open ok using done.txt, write replace', 'file close ok', "exit, clear STATA"), "run.do"); unlink("done.txt")
  system2(stata, c("-b", "do", "run.do")); if (!file.exists("done.txt")) { writeLines(tail(readLines("run.log"), 30)); quit(status = 1) } }
setwd(work)
set.seed(3)
groups <- c("tax", "care", "school", "crime")
vocab <- paste0(rep(groups, each = 15), letters[1:15])
beta <- t(sapply(1:4, function(k) { p <- rep(.02, 60); p[(k - 1) * 15 + 1:15] <- 15:1; p / sum(p) }))
D <- 500
theta <- t(sapply(1:D, function(d) { g <- rgamma(4, .25); g / sum(g) }))
text <- sapply(1:D, function(d) paste(sample(vocab, sample(30:70, 1), TRUE, theta[d, ] %*% beta), collapse = " "))
write.csv(data.frame(key = 1:D, text = text), "data.csv", row.names = FALSE)
seeds <- setNames(lapply(groups, function(g) paste0(g, c("a", "b"))), groups)
writeLines(unlist(lapply(groups, function(g) paste0(g, ",", seeds[[g]]))), "seeds.csv")
run(c("import delimited using data.csv, clear varnames(1)", "tx set text, id(key)", "tx dtm, name(m)",
  "tx lda, dtm(m) seedwords(seeds.csv) method(seeded) generate(s) seed(1)",
  "tx lda, dtm(m) seedwords(seeds.csv) method(keyword) generate(k) seed(1) maxiter(1500)",
  "format s* k* %20.12g", "export delimited using out.csv, replace datafmt"))
out <- read.csv("out.csv")
m <- dfm(tokens(text))
set.seed(1); sl <- textmodel_seededlda(m, dictionary(seeds), max_iter = 2000)
invisible(capture.output(km <- keyATM(docs = keyATM_read(m), model = "base", no_keyword_topics = 0, keywords = seeds, options = list(seed = 1, iterations = 1500, verbose = FALSE))))
show <- function(name, tx, theirs, pkg) cat(sprintf("%-8s tx against %s: shares correlate %.3f, mean difference %.3f, same main topic %.1f%%; against the truth: tx %.3f, %s %.3f\n",
  name, pkg, cor(c(tx), c(theirs)), mean(abs(tx - theirs)), 100 * mean(max.col(tx) == max.col(theirs)), cor(c(tx), c(theta)), pkg, cor(c(theirs), c(theta))))
show("seeded", as.matrix(out[paste0("s", 1:4)]), as.matrix(sl$theta[, groups]), "seededlda")
show("keyword", as.matrix(out[paste0("k", 1:4)]), unname(as.matrix(km$theta[, 1:4])), "keyATM")
