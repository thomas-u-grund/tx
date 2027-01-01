# Compare tx dtm with quanteda on real texts.
#   Rscript tests/reference/dtm_quanteda.R <repo> <stata binary> <empty work folder>
#
# Expected: words, stop and bigrams identical. stem differs slightly because tx ships Snowball 3.2.1 and
# SnowballC 0.7.1 an older release (25 of 10,013 words here); Snowball 2.2.0 agrees with SnowballC on all.
suppressMessages(library(quanteda))
a <- commandArgs(TRUE); repo <- normalizePath(a[1]); stata <- a[2]; work <- a[3]
dir.create(file.path(work, "docs"), recursive = TRUE, showWarnings = FALSE)
texts <- c(as.character(data_corpus_inaugural), data_char_ukimmig2010)
ids <- names(texts)
for (i in seq_along(texts)) writeBin(charToRaw(enc2utf8(texts[[i]])), file.path(work, "docs", i))
writeLines(ids, file.path(work, "ids.txt"))

configs <- list(
  words = list(options = "", r = function(x) x),
  stop = list(options = "stopwords(english)", r = function(x) tokens_remove(x, stopwords("en"), padding = TRUE)),
  stem = list(options = "stopwords(english) stem",
              r = function(x) tokens_wordstem(tokens_remove(x, stopwords("en"), padding = TRUE), "english")),
  bigrams = list(options = "stopwords(english) ngrams(2)",
                 r = function(x) tokens_ngrams(tokens_remove(x, stopwords("en"), padding = TRUE), 2)))

# tx treats curly and straight apostrophes alike; quanteda's stop word list only knows the straight one,
# so quanteda gets the text with them straightened.
base <- tokens(gsub(intToUtf8(8217), "'", texts), remove_punct = TRUE, remove_symbols = TRUE, split_hyphens = FALSE)
base <- tokens_tolower(base)

run <- c("clear all", "set more off", sprintf('adopath ++ "%s/ado"', repo),
         sprintf('adopath ++ "%s/plugins/macos"', repo),
         sprintf('import delimited using "%s/ids.txt", varnames(nonames) stringcols(1) delimiter(tab) clear', work),
         "rename v1 id", sprintf('gen strL body = fileread("%s/docs/" + string(_n))', work),
         "tx set body, id(id)")
for (n in names(configs))
  run <- c(run, sprintf("tx dtm, name(%s) %s", n, configs[[n]]$options),
           sprintf("tx export, dtm(%s) frame(%s)", n, n),
           sprintf('frame %s: export delimited using "%s/%s.tsv", delimiter(tab) datafmt replace', n, work, n))
writeLines(c(run, "exit, clear STATA"), file.path(work, "run.do"))
old <- setwd(work); system2(stata, c("-b", "do", "run.do")); setwd(old)

curly <- intToUtf8(8217)
for (n in names(configs)) {
  f <- file.path(work, paste0(n, ".tsv"))
  if (!file.exists(f)) stop("Stata did not write ", f, "; see ", file.path(work, "run.log"))
  tx <- read.delim(f, quote = "", colClasses = c("character", "character", "numeric"), encoding = "UTF-8")
  names(tx)[1] <- "id"
  q <- convert(dfm(configs[[n]]$r(base), tolower = FALSE, padding = FALSE), to = "tripletlist")
  q <- data.frame(id = q$document, term = gsub(curly, "'", q$feature), count = q$frequency)
  q <- aggregate(count ~ id + term, q[q$term != "", ], sum)
  m <- merge(tx, q, by = c("id", "term"), all = TRUE, suffixes = c(".tx", ".q"))
  m[is.na(m)] <- 0
  diff <- m[m$count.tx != m$count.q, ]
  cat(sprintf("%-8s tokens tx %d, quanteda %d; terms tx %d, quanteda %d; cells that differ %d of %d; counts off %.4f%%\n",
              n, sum(m$count.tx), sum(m$count.q), length(unique(tx$term)), length(unique(q$term)),
              nrow(diff), nrow(m), 100 * sum(abs(diff$count.tx - diff$count.q)) / sum(m$count.q)))
  write.table(diff, file.path(work, paste0(n, ".diff")), sep = "\t", quote = FALSE, row.names = FALSE)
  if (nrow(diff)) {
    total <- aggregate(cbind(count.tx, count.q) ~ term, diff, sum)
    print(head(total[order(-abs(total$count.tx - total$count.q)), ], 15), row.names = FALSE)
  }
}
