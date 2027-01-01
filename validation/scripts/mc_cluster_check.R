# Independent Monte Carlo (R, linear model, slope) of the cluster() choices: Rscript mc_cluster_check.R <scripts folder>
here <- commandArgs(TRUE)[1]
src <- readLines(file.path(here, "infer_check.R"))
eval(parse(text = src[(grep("^inv <- solve", src)):(grep("^out <- NULL", src) - 1)]))
one <- function(G, design, N = 4000, n = 400, icc = .3) {
  g <- ceiling(seq_len(N) * G / N); tau <- sqrt(icc / (1 - icc))
  xg <- rnorm(G); u <- rnorm(G); v <- rnorm(G)
  x <- sqrt(.5) * xg[g] + sqrt(.5) * rnorm(N)
  y <- 1 + .5 * x + tau * u[g] + rnorm(N)
  m <- .8 * y + .2 * x + .5 * tau * v[g] + .6 * rnorm(N)
  if (design == "whole") { lab <- g %in% sample(G, round(.1 * G)) } else { lab <- seq_len(N) %in% sample(N, n) }
  X <- cbind(x, 1); yy <- ifelse(lab, y, 0); pr <- sum(lab) / N
  a <- ppi_tx(X, yy, m, lab, FALSE, g); b <- ppi(X, yy, m, lab, FALSE, g, "paper")
  pseudo <- m + lab / pr * (yy - m)
  A <- solve(crossprod(X)); bd <- A %*% crossprod(X, pseudo); s <- X * drop(pseudo - X %*% bd)
  sed <- sqrt(diag(A %*% crossprod(rowsum(s, g)) %*% A) * G / (G - 1))[1]
  hit <- function(est, se, crit) abs(est - .5) <= crit * se
  c(ppi_tx = hit(a$b[1], a$se[1], qt(.975, a$G - 1)), ppi_paper = hit(b$b[1], b$se[1], qnorm(.975)),
    dsl_tx_dfall = hit(bd[1], sed, qt(.975, G - 1)), dsl_dfcoded = hit(bd[1], sed, qt(.975, length(unique(g[lab])) - 1)),
    width_ppi_tx = 2 * qt(.975, a$G - 1) * a$se[1], width_ppi_paper = 2 * qnorm(.975) * b$se[1],
    est_ppi_tx = a$b[1], est_ppi_paper = b$b[1])
}
set.seed(20261229)
res <- NULL
for (s in list(list(20, "documents"), list(100, "documents"), list(40, "whole"), list(100, "whole"), list(400, "whole"))) {
  r <- sapply(1:2000, function(i) one(s[[1]], s[[2]]))
  m <- rowMeans(r)
  res <- rbind(res, data.frame(G = s[[1]], coded = s[[2]], t(round(m[1:6], 3)),
    rmse_ppi_tx = round(sqrt(mean((r["est_ppi_tx.x", ] - .5)^2)), 4), rmse_ppi_paper = round(sqrt(mean((r["est_ppi_paper.x", ] - .5)^2)), 4),
    check.names = FALSE))
  print(res[nrow(res), ], row.names = FALSE); flush.console()
}
write.csv(res, "mc_cluster_check.csv", row.names = FALSE)
