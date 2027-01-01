# Compare tx discourse with the same networks computed as matrix products from the definitions (Leifeld 2017).
# This is a second implementation, not a comparison with Discourse Network Analyzer.
#   Rscript tests/reference/discourse_r.R <repo> <stata binary> <empty work folder>
a <- commandArgs(TRUE); repo <- normalizePath(a[1]); stata <- a[2]; work <- a[3]
dir.create(work, recursive = TRUE, showWarnings = FALSE); setwd(work)
set.seed(3)
n <- 3000
d <- data.frame(actor = sprintf("actor%02d", sample(40, n, TRUE, prob = 1 / (1:40))), concept = sprintf("claim%02d", sample(25, n, TRUE)),
                agree = rbinom(n, 1, .6), day = sample(0:364, n, TRUE))
write.csv(d, "s.csv", row.names = FALSE)
runs <- expand.grid(network = c("congruence", "conflict", "subtract"), normalize = c("none", "average", "cosine", "jaccard"), stringsAsFactors = FALSE)
runs <- runs[!(runs$normalize == "jaccard" & runs$network != "congruence"), ]
cmd <- sprintf("tx discourse, actor(actor) concept(concept) agree(agree) network(%s) normalize(%s) frame(x) replace", runs$network, runs$normalize)
extra <- c(concepts = "tx discourse, actor(actor) concept(concept) agree(agree) nodes(concepts) frame(x) replace",
           decay = "tx discourse, actor(actor) concept(concept) agree(agree) time(day) decay(.05) frame(x) replace",
           window = "tx discourse, actor(actor) concept(concept) agree(agree) time(day) window(90) step(30) frame(x) replace")
names(cmd) <- paste(runs$network, runs$normalize, sep = "_"); cmd <- c(cmd, extra)
writeLines(c("clear all", sprintf('adopath ++ "%s/ado"', repo), "import delimited using s.csv, clear varnames(1)",
  unlist(lapply(names(cmd), function(k) c(cmd[[k]], sprintf("frame x: format weight %%24.17g"), sprintf("frame x: export delimited using %s.csv, replace datafmt", k)))),
  "exit, clear STATA"), "run.do")
system2(stata, c("-b", "do", "run.do"))
if (!file.exists("window.csv")) stop("Stata run failed; see ", file.path(work, "run.log"))
affil <- function(d, s) { m <- table(factor(d$actor, A), factor(d$concept, C), factor(d$agree, 0:1))[, , s + 1]; (unclass(m) > 0) * 1 }
A <- sort(unique(d$actor)); C <- sort(unique(d$concept))
networks <- function(d, network, normalize) {
  P <- affil(d, 1); N <- affil(d, 0)
  cong <- tcrossprod(P) + tcrossprod(N); conf <- tcrossprod(P, N) + tcrossprod(N, P)
  w <- switch(network, congruence = cong, conflict = conf, subtract = cong - conf)
  held <- rowSums(P) + rowSums(N); different <- rowSums((P + N) > 0)
  if (normalize == "average") w <- w / (outer(different, different, "+") / 2)
  if (normalize == "cosine") w <- w / sqrt(outer(held, held))
  if (normalize == "jaccard") w <- w / (outer(held, held, "+") - cong)
  dimnames(w) <- list(A, A); w
}
compare <- function(name, ref, x, keys = TRUE) {
  i <- which(upper.tri(ref) & !is.na(ref) & ref != 0, arr.ind = TRUE)
  want <- setNames(ref[i], paste(rownames(ref)[i[, 1]], colnames(ref)[i[, 2]]))
  got <- setNames(x$weight, paste(x$from, x$to)); got <- got[got != 0]
  same <- setequal(names(want), names(got))
  cat(sprintf("%-20s ties %5d  same pairs %s  largest difference %.1e\n", name, length(got), same, if (same) max(abs(got[names(want)] - want)) else NA))
}
for (i in seq_len(nrow(runs))) { k <- paste(runs$network[i], runs$normalize[i], sep = "_")
  compare(k, networks(d, runs$network[i], runs$normalize[i]), read.csv(paste0(k, ".csv"))) }
M <- rbind(t(affil(d, 1)), t(affil(d, 0))); rownames(M) <- c(paste(C, "(+)"), paste(C, "(-)")); M <- M[order(rownames(M), method = "radix"), ]
compare("concepts", tcrossprod(M), read.csv("concepts.csv"))
w <- matrix(0, length(A), length(A), dimnames = list(A, A))
for (p in split(d, paste(d$concept, d$agree))) {
  gap <- outer(seq_along(p$day), seq_along(p$day), function(i, j) abs(p$day[i] - p$day[j]))
  e <- tapply(exp(-.05 * gap), list(factor(p$actor[row(gap)], A), factor(p$actor[col(gap)], A)), max)
  e[is.na(e)] <- 0; w <- w + e }
compare("decay", w, read.csv("decay.csv"))
x <- read.csv("window.csv")
for (start in unique(x$period)) compare(paste("window", start), networks(d[d$day >= start & d$day < start + 90, ], "congruence", "none"), x[x$period == start, ])
