suppressMessages({library(quanteda); library(quanteda.textstats)})
quanteda_options(threads = 8)
d <- read.csv("bench.csv", encoding = "UTF-8")
x <- setNames(d$body, d$docid)
for (r in 1:3) cat("TIME dtm_fasterword", system.time(dfm(tokens(x, what = "fasterword", remove_punct = TRUE, remove_symbols = TRUE)))["elapsed"], "\n")
m <- dfm(tokens(x, remove_punct = TRUE, remove_symbols = TRUE))
cat("DIM quanteda", ndoc(m), nfeat(m), sum(m), "\n")
s <- merge(read.csv("tx_sent.csv"), read.csv("r_sent.csv"), by = "docid")
cat("SENT", nrow(s), cor(s$sent_compound, s$compound), mean(abs(s$sent_compound - s$compound) < 0.001), "\n")
a <- read.csv(commandArgs(TRUE)[1], encoding = "UTF-8")
f <- textstat_readability(a$speech, c("Flesch"))$Flesch
tx <- read.csv("tx_flesch.csv")$tx_flesch
cat("FLESCH", cor(f, tx), mean(abs(f - tx)), "\n")
