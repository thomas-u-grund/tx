# Compare tx map, method(tsne) with Rtsne (exact, theta = 0): the divergence reached and how well neighbours are kept.
# The maps themselves differ, as t-SNE starts at random.
#   Rscript tests/reference/tsne_r.R <repo> <stata binary> <empty work folder> [R library]
a <- commandArgs(TRUE); if (length(a) > 3) .libPaths(c(a[4], .libPaths()))
suppressMessages(library(Rtsne))
repo <- normalizePath(a[1]); stata <- a[2]; work <- a[3]; dir.create(work, recursive = TRUE, showWarnings = FALSE); setwd(work)
set.seed(11)
n <- 600; centres <- matrix(rnorm(8 * 20), 8, 20); g <- sample(8, n, TRUE)
X <- centres[g, ] + matrix(rnorm(n * 20, sd = .6), n, 20); X <- X / sqrt(rowSums(X^2))
write.csv(as.data.frame(X), "x.csv", row.names = FALSE)
writeLines(c("clear all", sprintf('adopath ++ "%s/ado"', repo), sprintf('adopath ++ "%s/plugins/macos"', repo),
  "import delimited using x.csv, clear varnames(1) asdouble", "tx map v1-v20, generate(x y) method(tsne)",
  "file open f using kl.txt, write replace", "file write f %20.17g (r(divergence))", "file close f",
  "tx map v1-v20, generate(ux uy)", "export delimited x y ux uy using out.csv, replace datafmt", "exit, clear STATA"), "run.do")
system2(stata, c("-b", "do", "run.do"))
if (!file.exists("out.csv")) stop("Stata run failed; see ", file.path(work, "run.log"))
m <- read.csv("out.csv")
kept <- function(Y, k = 15) { a <- as.matrix(dist(X)); b <- as.matrix(dist(Y)); diag(a) <- diag(b) <- Inf
  mean(sapply(1:n, function(i) length(intersect(order(a[i, ])[1:k], order(b[i, ])[1:k])) / k)) }
r <- lapply(1:3, function(s) { set.seed(s); Rtsne(X, theta = 0, pca = FALSE, normalize = FALSE, perplexity = 30) })
cat(sprintf("divergence: tx %.4f  Rtsne %s\n", scan("kl.txt", quiet = TRUE), paste(sprintf("%.4f", sapply(r, function(z) sum(z$costs))), collapse = " ")))
cat(sprintf("share of 15 neighbours kept: tx tsne %.3f  Rtsne %s  tx umap %.3f\n", kept(cbind(m$x, m$y)), paste(sprintf("%.3f", sapply(r, function(z) kept(z$Y))), collapse = " "), kept(cbind(m$ux, m$uy))))
