# tx assoc against arules::apriori. Run: Rscript assoc_r.R repo stata workdir
suppressMessages(library(arules))
args <- commandArgs(TRUE); repo <- args[1]; stata <- args[2]; work <- args[3]
dir.create(work, showWarnings = FALSE); setwd(work)
set.seed(11)
words <- c("apple", "bread", "cheese", "dates", "eggs", "fish", "grapes", "honey", "ice", "jam", "kale", "lime")
items <- lapply(1:300, function(d) {
  s <- words[runif(12) < seq(.55, .1, length.out = 12)]
  if ("bread" %in% s && runif(1) < .8) s <- union(s, "cheese")
  if (!length(s)) s <- "apple"
  s
})
write.csv(data.frame(key = paste0("d", 1:300), text = sapply(items, paste, collapse = " ")), "data.csv", row.names = FALSE)
writeLines(c("args repo", "sysdir set PLUS \"`c(pwd)'/plus\"", "net install tx, from(\"`repo'\") replace",
             "import delimited using data.csv, clear varnames(1)", "tx set text, id(key)", "tx dtm, name(m)",
             "tx assoc, dtm(m) support(.05) confidence(.3) maxlength(4) frame(r)", "frame r: format support confidence lift %24.17g",
             "frame r: export delimited using out.csv, replace datafmt"), "run.do")
invisible(system2(stata, c("-b", "do", "run.do", repo), stdout = FALSE))
tx <- read.csv("out.csv")
r <- apriori(as(items, "transactions"), parameter = list(supp = .05, conf = .3, minlen = 2, maxlen = 4),
             control = list(verbose = FALSE))
q <- quality(r)
key <- function(l, rhs) paste(sapply(l, function(x) paste(sort(x), collapse = " ")), "=>", rhs)
ref <- data.frame(key = key(as(lhs(r), "list"), unlist(as(rhs(r), "list"))), q)
mine <- data.frame(key = key(strsplit(tx$lhs, " "), tx$rhs), tx)
both <- merge(ref, mine, by = "key")
cat(sprintf("rules: tx %d, arules %d, in both %d; largest difference: support %.1e, confidence %.1e, lift %.1e\n",
            nrow(mine), nrow(ref), nrow(both), max(abs(both$support.x - both$support.y)),
            max(abs(both$confidence.x - both$confidence.y)), max(abs(both$lift.x - both$lift.y))))
