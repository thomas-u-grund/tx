# tx embedreg against conText: the same words, vectors and window. Run: Rscript context_r.R repo stata workdir
suppressMessages({library(quanteda); library(conText)})
args <- commandArgs(TRUE); repo <- args[1]; stata <- args[2]; work <- args[3]
dir.create(work, showWarnings = FALSE, recursive = TRUE); repo <- normalizePath(repo)
run <- function(lines) { writeLines(c("clear all", "set more off", sprintf('adopath ++ "%s/ado"', repo), sprintf('adopath ++ "%s/plugins/macos"', repo), lines, 'file open ok using done.txt, write replace', 'file close ok', "exit, clear STATA"), "run.do"); unlink("done.txt")
  system2(stata, c("-b", "do", "run.do")); if (!file.exists("done.txt")) { writeLines(tail(readLines("run.log"), 30)); quit(status = 1) } }
data <- file.path(repo, "txdata", "tx_inaugural.txdta")
setwd(work)
# sentences of the inaugural addresses, in plain lower-case words so that both split them alike
d <- as.character(data_corpus_inaugural)
s <- unlist(strsplit(d, "(?<=[.!?])\\s+", perl = TRUE)); year <- rep(docvars(data_corpus_inaugural, "Year"), lengths(strsplit(d, "(?<=[.!?])\\s+", perl = TRUE)))
s <- trimws(gsub(" +", " ", gsub("[^a-z ]", " ", tolower(s))))
keep <- nchar(s) > 0; s <- s[keep]; late <- as.integer(year[keep] > 1900)
write.csv(data.frame(key = seq_along(s), text = s, late = late), "data.csv", row.names = FALSE)
run(c("import delimited using data.csv, clear varnames(1)", "tx set text, id(key)", "tx token, name(t)",
  "tx vectors, tokens(t) frame(v) method(glove) dim(30) window(6) mincount(5) maxiter(30)", "frame v: format v* %24.17g", "frame v: export delimited using vec.csv, replace datafmt",
  "tx embedreg government, tokens(t) vectors(v) by(late) notransform permutations(0) occurrences", "matrix b = r(b)", "preserve", "clear", "svmat double b", "export delimited using plain.csv, replace datafmt", "restore",
  "tx embedreg government, tokens(t) vectors(v) by(late) permutations(0) occurrences", "matrix b = r(b)", "preserve", "clear", "svmat double b", "export delimited using mapped.csv, replace datafmt", "restore"))
v <- read.csv("vec.csv"); V <- as.matrix(v[, grep("^v[0-9]+$", names(v))]); rownames(V) <- v$word
toks <- tokens(corpus(s, docvars = data.frame(late = late)), what = "fasterword")
ctx <- tokens_context(toks, pattern = "government", window = 6L, hard_cut = FALSE, verbose = FALSE)
one <- function(file, transform, A) {
  e <- dem(dfm(ctx), pre_trained = V, transform = transform, transform_matrix = A, verbose = FALSE)
  g <- docvars(ctx, "late")[match(rownames(e), docnames(ctx))]; e <- as.matrix(e)
  theirs <- rbind(colMeans(e[g == 1, ]) - colMeans(e[g == 0, ]), colMeans(e[g == 0, ]))
  tx <- as.matrix(read.csv(file))
  cat(sprintf("%-22s occurrences %d: largest difference of a coefficient %.1e (largest coefficient %.2f), correlation %.6f\n",
    if (transform) "with the estimated map" else "plain means", nrow(e), max(abs(tx - theirs)), max(abs(theirs)), cor(c(tx), c(theirs))))
}
one("plain.csv", FALSE, NULL)
cooc <- fcm(toks, context = "window", window = 6, tri = FALSE, count = "frequency")
A <- compute_transform(cooc, pre_trained = V, weighting = "log")
one("mapped.csv", TRUE, A)
