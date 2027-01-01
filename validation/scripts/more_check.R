# tx kwic against quanteda, tx assoc against brute force, tx effect against a known difference
args <- commandArgs(TRUE); repo <- args[1]; stata <- args[2]; work <- args[3]; dir.create(file.path(work, "docs"), recursive = TRUE, showWarnings = FALSE)
suppressMessages(library(quanteda)); setwd(work)
texts <- as.character(data_corpus_inaugural)
for (i in seq_along(texts)) writeBin(charToRaw(enc2utf8(texts[[i]])), file.path("docs", i))
write.csv(data.frame(id = names(texts)), "docs.csv", row.names = FALSE)
set.seed(11)
words <- c("apple", "bread", "cheese", "dates", "eggs", "fish", "grapes", "honey", "ice", "jam", "kale", "lime")
items <- lapply(1:300, function(d) { s <- words[runif(12) < seq(.55, .1, length.out = 12)]
  if ("bread" %in% s && runif(1) < .8) s <- union(s, "cheese"); if (!length(s)) s <- "apple"; s })
write.csv(data.frame(key = paste0("d", 1:300), text = sapply(items, paste, collapse = " ")), "assoc.csv", row.names = FALSE)
# 500 documents whose topic shares differ between two groups by a known amount
vocab <- paste0(rep(c("tax", "care", "school", "crime"), each = 15), letters[1:15])
beta <- t(sapply(1:4, function(k) { p <- rep(.02, 60); p[(k - 1) * 15 + 1:15] <- 15:1; p / sum(p) }))
side <- rbinom(500, 1, .5)
theta <- t(sapply(side, function(s) { g <- rgamma(4, c(.2, .2, .2, .2) + c(1, 0, 0, 0) * s + c(0, 1, 0, 0) * (1 - s)); g / sum(g) }))
tt <- sapply(1:500, function(d) paste(sample(vocab, 60, TRUE, theta[d, ] %*% beta), collapse = " "))
write.csv(data.frame(key = 1:500, side = side, text = tt), "stm.csv", row.names = FALSE)
writeLines(c("clear all", sprintf('adopath ++ "%s/ado"', repo), sprintf('adopath ++ "%s/plugins/macos"', repo),
  "import delimited using docs.csv, clear varnames(1) stringcols(1)", sprintf('gen strL body = fileread("%s/docs/" + string(_n))', work),
  "tx set body, id(id)", "tx token, name(w)", "tx kwic liberty, tokens(w) window(5) frame(k)", "frame k: export delimited using kwic.csv, replace",
  "import delimited using assoc.csv, clear varnames(1)", "tx set text, id(key)", "tx dtm, name(m)",
  "tx assoc, dtm(m) support(.05) confidence(.3) maxlength(4) frame(r)", "frame r: format support confidence lift %24.17g",
  "frame r: export delimited using rules.csv, replace datafmt",
  "import delimited using stm.csv, clear varnames(1)", "tx set text, id(key)", "tx dtm, name(s2)",
  "tx stm, dtm(s2) k(4) prevalence(i.side) name(mod) generate(t)", "tx effect i.side, model(mod) draws(100)",
  "matrix b = e(b)", "matrix V = e(V)",
  "export delimited key t1 t2 t3 t4 using theta.csv, replace", "local names : colfullnames b", "local n = colsof(b)", "clear", "set obs `n'", "generate str80 eq = word(\"`names'\", _n)",
  "generate double b = b[1, _n]", "generate double se = sqrt(V[_n, _n])", "format b se %20.12g", "export delimited using eff.csv, replace datafmt",
  "exit, clear STATA"), "run.do")
invisible(system2(stata, c("-b", "do", "run.do")))
k <- read.csv("kwic.csv", encoding = "UTF-8")
q <- kwic(tokens(texts, remove_punct = TRUE), "liberty", window = 5)
cat("kwic: matches tx", nrow(k), " quanteda", nrow(q), "; frame variables:", paste(names(k), collapse = " "), "\n")
tx <- read.csv("rules.csv")
has <- sapply(words, function(w) sapply(items, function(s) w %in% s))
ref <- character(); val <- list()
for (size in 2:4) for (set in combn(12, size, simplify = FALSE)) { all <- rowSums(has[, set]) == size; if (mean(all) < .05) next
  for (r in set) { l <- setdiff(set, r); left <- rowSums(has[, l, drop = FALSE]) == length(l); conf <- sum(all) / sum(left)
    if (conf >= .3) { key <- paste(paste(sort(words[l]), collapse = " "), words[r], sep = "=>"); val[[key]] <- c(mean(all), conf, conf / mean(has[, r])) } } }
key <- paste(sapply(strsplit(tx$lhs, " "), function(x) paste(sort(x), collapse = " ")), tx$rhs, sep = "=>")
R <- do.call(rbind, val[key])
cat(sprintf("assoc vs brute force over all itemsets: rules tx %d, brute force %d, all found: %s; largest difference %.1e\n",
  nrow(tx), length(val), setequal(key, names(val)), max(abs(R - as.matrix(tx[, c("support", "confidence", "lift")])))))
e <- read.csv("eff.csv"); e <- e[grep("1.side", e$eq, fixed = TRUE), ]; th <- as.matrix(read.csv("theta.csv")[, -1])
perms <- function(v) if (length(v) == 1) list(v) else do.call(c, lapply(v, function(i) lapply(perms(setdiff(v, i)), function(r) c(i, r))))
o <- perms(1:4)[[which.max(sapply(perms(1:4), function(o) mean(diag(cor(th[, o], theta)))))]]
d <- colMeans(theta[side == 1, ]) - colMeans(theta[side == 0, ])
for (j in 1:4) cat(sprintf("effect, true topic %d: difference in the data %.4f, tx effect %.4f (se %.4f)\n", j, d[j], e$b[o[j]], e$se[o[j]]))
