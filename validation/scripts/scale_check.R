# Wordfish, Wordscores, class affinity: written out in base R, plus recovery of known positions. Rscript scale_check.R repo stata workdir
args <- commandArgs(TRUE); repo <- args[1]; stata <- args[2]; work <- args[3]; dir.create(work, showWarnings = FALSE); setwd(work)
set.seed(21)
D <- 60; V <- 200
theta <- as.vector(scale(rnorm(D))); beta <- rnorm(V, 0, .8); psi <- rnorm(V, 1, 1); alpha <- rnorm(D, 0, .3)
Y <- matrix(rpois(D * V, exp(outer(alpha, psi, "+") + outer(theta, beta))), D, V)
words <- paste0("w", letters[(seq_len(V) - 1) %/% 26 + 1], letters[(seq_len(V) - 1) %% 26 + 1])
text <- apply(Y, 1, function(n) paste(rep(words, n), collapse = " "))
ref <- rep(NA, D); o <- order(theta); ref[o[c(1:4)]] <- 0; ref[o[c(57:60)]] <- 1
writeLines(c("key,ref,text", paste(1:D, ifelse(is.na(ref), "", ref), text, sep = ",")), "docs.csv")
writeLines(c("clear all", sprintf('adopath ++ "%s/ado"', repo), sprintf('adopath ++ "%s/plugins/macos"', repo),
  "import delimited using docs.csv, clear varnames(1) bindquote(strict) maxquotedrows(unlimited)", "tx set text, id(key)", "tx dtm, name(m)",
  "tx scale, dtm(m) generate(wf) se(wfse) direction(1 2) tolerance(1e-13) maxiter(5000)",
  "tx scale, dtm(m) reference(ref) generate(ws) se(wsse)",
  "tx scale, dtm(m) reference(ref) affinity generate(af) se(afse)",
  "format wf* ws* af* %24.17g", "export delimited key wf wfse ws wsse af afse using out.csv, replace datafmt", "exit, clear STATA"), "run.do")
invisible(system2(stata, c("-b", "do", "run.do")))
x <- read.csv("out.csv"); x <- x[order(x$key), ]
colnames(Y) <- words; Y <- Y[, colSums(Y) > 0]

# Wordscores (Laver, Benoit and Garry 2003), equation by equation
tr <- !is.na(ref)
Fwr <- Y[tr, ] / rowSums(Y[tr, ]); seen <- colSums(Fwr) > 0
Pwr <- t(t(Fwr[, seen]) / colSums(Fwr[, seen])); S <- colSums(Pwr * ref[tr])
Fv <- Y[, seen] / rowSums(Y[, seen]); ws <- drop(Fv %*% S)
se <- sqrt(rowSums(Fv * outer(ws, S, "-")^2) / rowSums(Y[, seen]))
cat(sprintf("wordscores vs formulas in base R: score %.1e, se %.1e\n", max(abs(x$ws - ws)), max(abs(x$wsse - se))))
# class affinity (Perry and Benoit 2017): share of class 1 in the two-class word mixture, by optimize()
affinity <- function(sm) { P <- rbind(colSums(Y[which(ref == 0), ]), colSums(Y[which(ref == 1), ])) + sm
  keep <- colSums(P) > 0; P <- P[, keep] / rowSums(P[, keep])
  sapply(1:D, function(i) optimize(function(t) sum(Y[i, keep] * log((1 - t) * P[1, ] + t * P[2, ] + 1e-300)), c(0, 1), maximum = TRUE, tol = 1e-10)$maximum) }
for (sm in c(0, .5, 1)) { a <- affinity(sm)
  cat(sprintf("affinity, own maximum likelihood (class smoothing %.1f): largest difference %.3f, correlation %.4f\n", sm, max(abs(x$af - a)), cor(x$af, a))) }

# Wordfish: penalised Poisson maximum likelihood written here (normal prior sd 1 on positions, sd 3 on beta)
wordfish <- function(Y) {
  D <- nrow(Y); V <- ncol(Y)
  s <- svd(scale(log(Y + .1), scale = FALSE), 1, 1); th <- as.vector(scale(s$u)); al <- log(rowSums(Y) / mean(rowSums(Y))); ps <- log(colMeans(Y)); be <- rep(0, V)
  newton <- function(n, X, off, par, prec) { for (k in 1:25) { mu <- exp(off + drop(X %*% par)); g <- crossprod(X, n - mu) - prec * par
      step <- solve(crossprod(X, X * mu) + diag(prec, length(par)), g); par <- par + drop(step); if (max(abs(step)) < 1e-12) break }; par }
  for (it in 1:3000) { old <- th
    for (j in 1:V) { p <- newton(Y[, j], cbind(1, th), al, c(ps[j], be[j]), c(0, 1 / 9)); ps[j] <- p[1]; be[j] <- p[2] }
    for (i in 1:D) { p <- newton(Y[i, ], cbind(1, be), ps, c(al[i], th[i]), c(0, 1)); al[i] <- p[1]; th[i] <- p[2] }
    m <- mean(th); sdv <- sd(th); th <- (th - m) / sdv; ps <- ps + be * m; be <- be * sdv
    if (max(abs(th - old)) < 1e-11) break }
  list(theta = th, iterations = it)
}
f <- wordfish(Y); if (cor(f$theta, x$wf) < 0) f$theta <- -f$theta
cat(sprintf("wordfish vs own ML in base R: largest difference %.4f, correlation %.6f (%d iterations)\n", max(abs(x$wf - f$theta)), cor(x$wf, f$theta), f$iterations))
cat(sprintf("recovery of the known positions: correlation wordfish %.4f, wordscores %.4f, affinity %.4f\n",
  cor(x$wf, theta), cor(x$ws, theta), cor(x$af, theta)))
cat(sprintf("wordfish 95%% intervals that hold the true position: %d of %d\n", sum(abs(x$wf - sign(cor(x$wf, theta)) * theta) <= 1.96 * x$wfse), D))
