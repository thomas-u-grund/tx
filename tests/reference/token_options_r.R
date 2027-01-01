# Compare skip-grams and character runs of tx token with the tokenizers package.
#   Rscript tests/reference/token_options_r.R <repo> <stata binary> <empty work folder> [R library]
a <- commandArgs(TRUE); if (length(a) > 3) .libPaths(c(a[4], .libPaths()))
suppressMessages({library(quanteda); library(tokenizers)})
repo <- normalizePath(a[1]); stata <- a[2]; work <- a[3]; dir.create(work, recursive = TRUE, showWarnings = FALSE); setwd(work)
toks <- as.list(tokens_tolower(tokens(data_corpus_inaugural, remove_punct = TRUE, remove_symbols = TRUE, remove_numbers = TRUE)))
text <- vapply(lapply(toks, function(t) t[grepl("^[a-z]+$", t)]), paste, "", collapse = " ")
write.csv(data.frame(id = seq_along(text), text = text), "docs.csv", row.names = FALSE)
run <- c("clear all", sprintf('adopath ++ "%s/ado"', repo), sprintf('adopath ++ "%s/plugins/macos"', repo),
  "import delimited using docs.csv, clear varnames(1) stringcols(2) bindquote(strict) maxquotedrows(unlimited)", "tx set text, id(id)")
for (o in list(c("skip", "ngrams(3) skip(0 1)"), c("chars", "characters(4)")))
  run <- c(run, sprintf("tx dtm, name(m) %s replace", o[2]), sprintf("tx export, dtm(m) frame(%s)", o[1]),
           sprintf("frame %s: export delimited using %s.csv, replace", o[1], o[1]))
writeLines(c(run, "exit, clear STATA"), "run.do"); system2(stata, c("-b", "do", "run.do"))
if (!file.exists("chars.csv")) stop("Stata run failed; see ", file.path(work, "run.log"))
check <- function(name, ref) {
  r <- do.call(rbind, lapply(seq_along(ref), function(d) { t <- table(ref[[d]]); data.frame(docid = d, term = names(t), count = as.integer(t)) }))
  x <- read.csv(paste0(name, ".csv"))
  j <- merge(x, r, by = c("docid", "term"), all = TRUE)
  cat(name, ": cells tx", nrow(x), " R", nrow(r), " differing", sum(is.na(j$count.x) | is.na(j$count.y) | j$count.x != j$count.y), "\n")
}
check("skip", lapply(tokenize_skip_ngrams(text, n = 3, n_min = 3, k = 1, simplify = FALSE), function(s) gsub(" ", "_", s)))
check("chars", tokenize_character_shingles(text, n = 4, simplify = FALSE))
