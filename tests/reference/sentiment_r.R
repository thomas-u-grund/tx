# tx sentiment against sentimentr (own word list) and vaderSentiment (built-in scorer).
# Run: Rscript sentiment_r.R repo stata workdir python-with-vaderSentiment compare.py
suppressMessages({library(quanteda); library(sentimentr); library(lexicon)})
args <- commandArgs(TRUE); repo <- args[1]; stata <- args[2]; work <- args[3]
dir.create(work, showWarnings = FALSE, recursive = TRUE); repo <- normalizePath(repo)
run <- function(lines) { writeLines(c("clear all", "set more off", sprintf('adopath ++ "%s/ado"', repo), sprintf('adopath ++ "%s/plugins/macos"', repo), lines, 'file open ok using done.txt, write replace', 'file close ok', "exit, clear STATA"), "run.do"); unlink("done.txt")
  system2(stata, c("-b", "do", "run.do")); if (!file.exists("done.txt")) { writeLines(tail(readLines("run.log"), 30)); quit(status = 1) } }
py <- args[4]; cmp <- normalizePath(args[5])
setwd(work)
d <- as.character(data_corpus_inaugural); s <- unlist(strsplit(gsub("[[:space:]]+", " ", d), "(?<=[.!?]) ", perl = TRUE)); s <- trimws(s[nchar(s) > 2])
write.csv(data.frame(key = seq_along(s), text = s), "data.csv", row.names = FALSE)
key <- hash_sentiment_jockers_rinker; shift <- hash_valence_shifters
write.table(data.frame(key$x, key$y), "lex.csv", sep = ",", row.names = FALSE, col.names = FALSE, quote = FALSE)
write.table(data.frame(shift$x, c("negator", "amplifier", "deamplifier", "adversative")[as.integer(as.character(shift$y))]), "shift.csv", sep = ",", row.names = FALSE, col.names = FALSE, quote = FALSE)
run(c("import delimited using data.csv, clear varnames(1) bindquote(strict) maxquotedrows(unlimited)", "tx set text, id(key)",
  "tx sentiment text, whole", "format sent_* %20.12g", "export delimited using vader.csv, replace datafmt", "drop sent_*",
  "tx sentiment text, lexicon(lex.csv) shifters(shift.csv) generate(own_) frame(se)", "format own_* %20.12g", "export delimited using own.csv, replace datafmt"))
system2(py, c("-I", cmp))
own <- read.csv("own.csv")
r <- sentiment(get_sentences(s), polarity_dt = key, valence_shifters_dt = shift, n.before = 5, n.after = 2, amplifier.weight = .8, adversative.weight = .25, neutral.nonverb.like = FALSE)
r <- as.data.frame(r); n <- table(r$element_id); one <- as.integer(names(n)[n == 1])
x <- own[[grep("^own_(score|compound)", names(own))[1]]][one]; y <- r$sentiment[match(one, r$element_id)]
cat(sprintf("sentimentr: %d texts that it reads as one sentence: same to 0.001 in %.1f%%, mean difference %.4f, largest %.3f, correlation %.4f\n",
  length(one), 100 * mean(abs(x - y) < .001), mean(abs(x - y)), max(abs(x - y)), cor(x, y)))
