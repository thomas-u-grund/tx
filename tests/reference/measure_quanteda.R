# tx dict and tx sim against quanteda on the inaugural speeches; tx dup against brute force.
#   Rscript tests/reference/measure_quanteda.R <repo> <stata binary> <empty work folder>
suppressMessages({library(quanteda); library(quanteda.textstats)})
a <- commandArgs(TRUE); repo <- normalizePath(a[1]); stata <- a[2]; work <- a[3]
dir.create(file.path(work, "docs"), recursive = TRUE, showWarnings = FALSE)
texts <- gsub(intToUtf8(8217), "'", as.character(data_corpus_inaugural))
# some near copies for the duplicate search
set.seed(1)
change <- function(t, share) { w <- strsplit(t, " ")[[1]]; i <- sample(length(w), round(share * length(w))); w[i] <- "xyzzy"; paste(w, collapse = " ") }
copies <- c(texts[1:10], vapply(texts[11:30], change, "", share = 0.005), vapply(texts[31:40], change, "", share = 0.1))
all <- c(unname(texts), unname(copies))
for (i in seq_along(all)) writeBin(charToRaw(enc2utf8(all[[i]])), file.path(work, "docs", i))
dict <- list(war = c("war", "peace", "arm*", "militar*"), econ = c("econom*", "tax*", "trade", "public debt"),
             god = c("god", "almighty", "providence", "bless*"))
writeLines(c("category,term", unlist(lapply(names(dict), function(k) paste(k, dict[[k]], sep = ",")))),
           file.path(work, "dict.csv"))
save <- function(v, f) sprintf('export delimited %s using "%s/%s", replace datafmt', v, work, f)
run <- c("clear all", "set more off", sprintf('adopath ++ "%s/ado"', repo), sprintf('adopath ++ "%s/plugins/macos"', repo),
  sprintf("set obs %d", length(all)), "gen long id = _n", sprintf('gen strL body = fileread("%s/docs/" + string(_n))', work),
  "tx set body, id(id)", sprintf('tx dict using "%s/dict.csv", generate(d_)', work),
  sprintf("tx dtm if id <= %d, name(m)", length(texts)),
  sprintf("tx sim if id <= %d, dtm(m) to(59) generate(%s", length(texts), c("cos)", "tfidf) weighting(tfidf)", "jac) measure(jaccard)")),
  "tx dup, generate(g) shingle(5) threshold(.8)", "format cos tfidf jac %24.17g",
  save("id d_war d_econ d_god cos tfidf jac g", "out.csv"), "exit, clear STATA")
writeLines(run, file.path(work, "run.do"))
old <- setwd(work); system2(stata, c("-b", "do", "run.do")); setwd(old)
tx <- read.csv(file.path(work, "out.csv"))

toks <- tokens_tolower(tokens(all, remove_punct = TRUE, remove_symbols = TRUE, split_hyphens = FALSE))
look <- convert(dfm(tokens_lookup(toks, dictionary(dict))), to = "data.frame")
for (k in names(dict)) cat(sprintf("dict %-4s documents that differ: %d of %d (total %d vs %d)\n", k,
  sum(tx[[paste0("d_", k)]] != look[[k]]), length(all), sum(tx[[paste0("d_", k)]]), sum(look[[k]])))
d <- dfm(toks[seq_along(texts)])
n <- length(texts)
sims <- list(cos = textstat_simil(d, d[59, ], method = "cosine"),
             tfidf = textstat_simil(dfm_tfidf(d), dfm_tfidf(d)[59, ], method = "cosine"),
             jac = textstat_simil(dfm_weight(d, "boolean"), dfm_weight(d, "boolean")[59, ], method = "jaccard"))
for (s in names(sims)) cat(sprintf("sim  %-5s largest difference %.1e\n", s,
  max(abs(tx[[s]][1:n] - as.numeric(as.matrix(sims[[s]])[, 1])))))

# duplicates: every pair compared
words <- lapply(as.list(toks), function(w) unique(if (length(w) < 5) paste(w, collapse = " ") else
  vapply(seq_len(length(w) - 4), function(i) paste(w[i:(i + 4)], collapse = " "), "")))
group <- seq_along(all)
for (i in seq_along(all)) for (j in seq_len(i - 1)) {
  both <- sum(words[[i]] %in% words[[j]])
  if (both / (length(words[[i]]) + length(words[[j]]) - both) >= 0.8) group[group == group[i]] <- group[j]
}
size <- table(group)[as.character(group)]
want <- ifelse(size > 1, match(group, unique(group[size > 1])), NA)
cat("dup  documents in groups:", sum(!is.na(want)), " tx:", sum(!is.na(tx$g)),
    " groups identical:", identical(as.integer(want), as.integer(tx$g)), "\n")
