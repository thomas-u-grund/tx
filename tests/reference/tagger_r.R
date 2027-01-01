# tx's English tagger and udpipe on the same hand-tagged test text (UD English-EWT, test part).
# Run: Rscript tagger_r.R repo stata workdir en_ewt-ud-test.conllu
suppressMessages(library(udpipe))
args <- commandArgs(TRUE); repo <- args[1]; stata <- args[2]; work <- args[3]
dir.create(work, showWarnings = FALSE, recursive = TRUE); repo <- normalizePath(repo)
run <- function(lines) { writeLines(c("clear all", "set more off", sprintf('adopath ++ "%s/ado"', repo), sprintf('adopath ++ "%s/plugins/macos"', repo), lines, 'file open ok using done.txt, write replace', 'file close ok', "exit, clear STATA"), "run.do"); unlink("done.txt")
  system2(stata, c("-b", "do", "run.do")); if (!file.exists("done.txt")) { writeLines(tail(readLines("run.log"), 30)); quit(status = 1) } }
gold <- normalizePath(args[4]); tagger <- file.path(repo, "..", "tx-dist", "models", "tx_en_ewt.txtagger")
if (!file.exists(tagger)) stop("tagger not found: ", tagger); tagger <- normalizePath(tagger)
setwd(work)
run(c(sprintf("tx tagger test using \"%s\", tagger(%s)", gold, tagger), "file open f using acc.txt, write replace", "file write f (string(r(accuracy), \"%12.0g\"))", "file close f"))
tx <- as.numeric(readLines("acc.txt", warn = FALSE)); if (tx > 1) tx <- tx / 100
x <- readLines(gold, encoding = "UTF-8"); words <- grepl("^[0-9]+\t", x); f <- strsplit(x[words], "\t")
upos <- vapply(f, `[`, "", 4); form <- vapply(f, `[`, "", 2)
sent <- cumsum(x == "")[words]
info <- udpipe_download_model("english-ewt", model_dir = ".")
m <- udpipe_load_model(info$file_model)
a <- as.data.frame(udpipe_annotate(m, x = vapply(split(form, sent), paste, "", collapse = "\n"), tokenizer = "vertical", parser = "none"))
stopifnot(nrow(a) == length(upos))
cat(sprintf("%d words: right part of speech tx %.1f%%, udpipe %.1f%% (model %s)\n", length(upos), 100 * tx, 100 * mean(a$upos == upos), basename(info$file_model)))
