# tx scale with seed words against textmodel_lss() of LSX. Run: Rscript lss_r.R repo stata workdir
suppressMessages({library(quanteda); library(LSX)})
args <- commandArgs(TRUE); repo <- args[1]; stata <- args[2]; work <- args[3]
dir.create(work, showWarnings = FALSE, recursive = TRUE); repo <- normalizePath(repo)
run <- function(lines) { writeLines(c("clear all", "set more off", sprintf('adopath ++ "%s/ado"', repo), sprintf('adopath ++ "%s/plugins/macos"', repo), lines, 'file open ok using done.txt, write replace', 'file close ok', "exit, clear STATA"), "run.do"); unlink("done.txt")
  system2(stata, c("-b", "do", "run.do")); if (!file.exists("done.txt")) { writeLines(tail(readLines("run.log"), 30)); quit(status = 1) } }
setwd(work)
d <- as.character(data_corpus_inaugural); split <- strsplit(gsub("[[:space:]]+", " ", d), "(?<=[.!?]) ", perl = TRUE)
clean <- function(x) trimws(gsub(" +", " ", gsub("[^a-z ]", " ", tolower(x))))
sent <- clean(unlist(split)); sent <- sent[nchar(sent) > 0]
write.csv(data.frame(key = seq_along(d), text = clean(d)), "docs.csv", row.names = FALSE)
write.csv(data.frame(key = seq_along(sent), text = sent), "sent.csv", row.names = FALSE)
run(c("import delimited using sent.csv, clear varnames(1) bindquote(strict) maxquotedrows(unlimited)", "tx set text, id(key)", "tx dtm, name(s) stopwords(english) mintermfreq(5)",
  "import delimited using docs.csv, clear varnames(1) bindquote(strict) maxquotedrows(unlimited)", "tx set text, id(key)", "tx dtm, name(m) stopwords(english) mintermfreq(5)",
  "tx scale, dtm(m) learn(s) high(good great peace) low(war danger enemy) dimensions(50) generate(pos)", "format pos %20.12g", "export delimited key pos using out.csv, replace datafmt"))
out <- read.csv("out.csv")
make <- function(x) dfm_trim(dfm(tokens_remove(tokens(x, what = "fasterword"), stopwords("en"))), min_termfreq = 5)
seeds <- c(good = 1, great = 1, peace = 1, war = -1, danger = -1, enemy = -1)
set.seed(1); fit <- textmodel_lss(make(sent), seeds = seeds, k = 50, cache = FALSE)
p <- predict(fit, newdata = make(clean(d)))
cat(sprintf("latent semantic scaling, %d speeches: correlation with LSX %.4f, largest difference of standardised positions %.4f\n",
  nrow(out), cor(out$pos, p), max(abs(scale(out$pos) - scale(p)))))
