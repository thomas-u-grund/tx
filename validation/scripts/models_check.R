# LSA, CA, LexRank, coherence, LDA, STM, supervised LDA, word vectors: without the R packages of tests/reference/models_r.R
# Data and Stata run are those of models_r.R (seed 3; 500 documents from 4 known topics). Rscript models_check.R repo stata workdir
args <- commandArgs(TRUE); repo <- args[1]; stata <- args[2]; work <- args[3]
src <- readLines(file.path(repo, "tests/reference/models_r.R"))
eval(parse(text = src[(grep("^dir.create", src)):(grep("^out <- read.csv", src))]))
suppressMessages({library(ca); library(igraph)})
listed <- function(name) { at <- grep(paste0("^", name, "\\[[0-9]+,1\\]"), log); i <- at[length(at)] + 2; v <- c()
  while (grepl("^r[0-9]+ ", log[i])) { v <- c(v, as.numeric(sub("^r[0-9]+ +", "", log[i]))); i <- i + 1 }; v }
words <- strsplit(tolower(gsub("[.]", "", text)), " ")
terms <- sort(unique(unlist(words)))
m <- t(sapply(words, function(w) tabulate(match(w, terms), length(terms)))); colnames(m) <- terms

p <- t(t(m) / colSums(m))
w <- log1p(m) * rep(1 + colSums(ifelse(p > 0, p * log(p), 0)) / log(nrow(m)), each = nrow(m))
s <- svd(w, 5, 5)
cat(sprintf("lsa vs base svd of log-entropy weights: singular values %.1e, |document coordinates| %.1e\n",
  max(abs(listed("d") - s$d[1:5])), max(abs(abs(as.matrix(out[paste0("lsa", 1:5)])) - abs(s$u %*% diag(s$d[1:5]))))))
q <- ca(m, nd = 3)
cat(sprintf("ca vs package ca: singular values %.1e, |standard document coordinates| %.1e\n",
  max(abs(listed("sv") - q$sv[1:3])), max(abs(abs(as.matrix(out[paste0("ca", 1:3)])) - abs(q$rowcoord[, 1:3])))))

largest <- c()
for (d in 1:100) {
  st <- lapply(strsplit(tolower(text[d]), "[.] *")[[1]], function(x) strsplit(x, " ")[[1]])
  n <- length(st); v <- unique(unlist(st))
  tf <- t(sapply(st, function(x) tabulate(match(x, v), length(v))))
  x <- tf * rep(log(n / colSums(tf > 0)), each = n)
  sim <- x %*% t(x) / sqrt(rowSums(x^2) %o% rowSums(x^2)); sim[is.nan(sim)] <- 0
  A <- (sim > .1) * 1; diag(A) <- 0
  if (any(rowSums(A) == 0)) next   # tx and igraph treat unconnected sentences alike only up to scaling
  pr <- page_rank(graph_from_adjacency_matrix(A, mode = "undirected"), damping = .85)$vector
  mine <- read.csv(paste0("sent", d, ".csv")); mine <- mine[order(mine$sentence), ]
  if (nrow(mine) == n) largest <- c(largest, max(abs(mine$score / sum(mine$score) - pr / sum(pr))))
}
cat(sprintf("summarize (LexRank) vs igraph::page_rank: largest difference of shares %.1e over %d documents\n", max(largest), length(largest)))

pv <- read.csv("p.csv"); tv <- as.matrix(pv[, grep("^v[0-9]+$", names(pv))]); rownames(tv) <- pv$word
coh <- sapply(1:500, function(d) {
  st <- strsplit(tolower(text[d]), "[.] *")[[1]]
  V <- t(sapply(st, function(x) { k <- intersect(strsplit(x, " ")[[1]], rownames(tv)); colSums(tv[strsplit(x, " ")[[1]], , drop = FALSE]) }))
  mean(sapply(2:nrow(V), function(i) sum(V[i, ] * V[i - 1, ]) / sqrt(sum(V[i, ]^2) * sum(V[i - 1, ]^2)))) })
cat(sprintf("coherence vs the definition written out: largest difference %.1e over 500 documents\n", max(abs(coh - out$coh))))

perms <- function(v) if (length(v) == 1) list(v) else do.call(c, lapply(v, function(i) lapply(perms(setdiff(v, i)), function(r) c(i, r))))
fit <- function(est, rows) { best <- max(sapply(perms(1:4), function(o) mean(diag(cor(est[, o], theta[rows, ])))))
  o <- perms(1:4)[[which.max(sapply(perms(1:4), function(o) mean(diag(cor(est[, o], theta[rows, ])))))]]
  c(cor = best, mae = mean(abs(est[, o] - theta[rows, ]))) }
show <- function(name, cols, rows) { f <- fit(as.matrix(out[rows, paste0(cols, 1:4)]), rows)
  cat(sprintf("%-32s correlation with true proportions %.3f, mean absolute error %.3f\n", name, f[1], f[2])) }
show("tx lda (variational), 400 docs", "lv", 1:400)
show("tx stm (prevalence), 400 docs", "st", 1:400)
show("tx newdocs from lda, 100 new", "nl", 401:500)
show("tx newdocs from stm, 100 new", "new", 401:500)
write.csv(m, "counts.csv", row.names = FALSE); write.csv(theta, "theta.csv", row.names = FALSE)
write.csv(rbind(beta), "beta.csv", row.names = FALSE); write.csv(data.frame(y = y, pred = out$ypred), "y.csv", row.names = FALSE)
colnames(beta) <- vocab
gw <- read.csv("gibbs.csv")
est <- t(sapply(1:4, function(k) { x <- gw[gw$topic == k, ]; z <- setNames(x$beta, x$prob)[vocab]; z[is.na(z)] <- 0; z }))
cs <- function(a, b) a %*% t(b) / sqrt(rowSums(a^2) %o% rowSums(b^2))
cat(sprintf("tx lda method(gibbs): mean cosine of the true topics with the nearest estimated one %.4f\n", mean(apply(cs(beta, est), 1, max))))
gv <- read.csv("glove.csv"); v <- as.matrix(gv[, grep("^v", names(gv))]); v <- v / sqrt(rowSums(v^2)); S <- v %*% t(v); diag(S) <- -Inf
grp <- sub(".$", "", gv$word)
cat(sprintf("glove: share of 10 nearest words in the word's own group %.3f (chance 0.24)\n", mean(sapply(seq_along(grp), function(i) mean(grp[order(-S[i, ])[1:10]] == grp[i])))))
