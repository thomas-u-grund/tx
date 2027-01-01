# Independent recomputation of tx ppi / tx dsl (run infer_check.do first, in the work folder).
#   dsl: glm on the design-based pseudo-outcome; variance from sandwich (vcovHC HC0 / vcovCL HC0 with G/(G-1))
#   ppi: written here from Angelopoulos et al. (2311.01453) and Broska & Howes (2610.09601, Theorem 2)
suppressMessages(library(sandwich))
tx <- read.csv("tx.csv")
inv <- solve
point <- function(X, y, yh, lab, lam, logit) {
  L <- X[lab, ]; U <- X[!lab, ]; n <- nrow(L); N <- nrow(U)
  if (!logit) return(solve(crossprod(U), crossprod(U, lam * yh[!lab])) + solve(crossprod(L), crossprod(L, y[lab] - lam * yh[lab])))
  b <- c(0, 0)
  for (i in 1:100) {
    mu <- plogis(L %*% b); muu <- plogis(U %*% b)
    g <- lam * crossprod(U, muu - yh[!lab]) / N - lam * crossprod(L, mu - yh[lab]) / n + crossprod(L, mu - y[lab]) / n
    H <- lam * crossprod(U, U * drop(muu * (1 - muu))) / N + (1 - lam) * crossprod(L, L * drop(mu * (1 - mu))) / n
    step <- solve(H, g); b <- b - step
    if (max(abs(step)) < 1e-12) break
  }
  b
}
parts <- function(X, y, yh, lab, b, logit) {
  mu <- drop(if (logit) plogis(X %*% b) else X %*% b)
  w <- if (logit) mu * (1 - mu) else rep(1, nrow(X))
  list(g = X[lab, ] * (mu - y)[lab], gf = X * (mu - yh), w = w)
}
# "tx": the clustered formulas of ado/_tx_infer.ado restated (checks the Mata code, not the method)
pairs <- function(A, B, id) crossprod(rowsum(A, id), rowsum(B, id)) - crossprod(A, B)
ppi_tx <- function(X, y, yh, lab, logit, cl) {
  n <- sum(lab); N <- sum(!lab); id <- c(cl[lab], cl[!lab])
  scores <- function(b) { p <- parts(X, y, yh, lab, b, logit)
    list(g = p$g, gh = p$gf[lab, ], gu = p$gf[!lab, ], A = solve(crossprod(X, X * p$w) / nrow(X))) }
  lambda <- function(b) {
    s <- scores(b); m <- colMeans(rbind(s$gh, s$gu))
    cr <- (crossprod(scale(s$g, scale = FALSE), scale(s$gh, scale = FALSE))) / n; cr <- cr + t(cr)
    A <- rbind(scale(s$g, scale = FALSE) / n, matrix(0, N, 2))
    B <- rbind(sweep(s$gh, 2, m) / n, sweep(s$gu, 2, m) / (-N))
    pr <- pairs(A, B, id)
    one <- cr / (2 * n) + (pr + t(pr)) / 2
    two <- var(rbind(s$gh, s$gu)) * (1 / n + 1 / N) + pairs(B, B, id)
    v <- sum(diag(s$A %*% one %*% s$A)) / sum(diag(s$A %*% two %*% s$A))
    min(max(v, 0), 1)
  }
  lam <- lambda(point(X, y, yh, lab, 1, logit))
  lam <- lambda(point(X, y, yh, lab, lam, logit))
  b <- point(X, y, yh, lab, lam, logit); s <- scores(b)
  middle <- (n / N * var(lam * s$gu) + var(s$g - lam * s$gh)) / n
  psi <- rbind(scale(s$g - lam * s$gh, scale = FALSE) / n, scale(lam * s$gu, scale = FALSE) / N)
  middle <- middle + pairs(psi, psi, id)
  G <- length(unique(cl[lab]))
  V <- G / (G - 1) * s$A %*% middle %*% s$A
  list(b = drop(b), se = sqrt(diag(V)), lam = lam, G = G)
}
# convention "ppi_py": Hessian pooled over all documents, sample variances; "paper": Theorem 2 as printed
ppi <- function(X, y, yh, lab, logit, cl, convention) {
  n <- sum(lab); N <- sum(!lab)
  lambda <- function(b) {
    p <- parts(X, y, yh, lab, b, logit); gh <- p$gf[lab, ]; gu <- p$gf[!lab, ]
    if (convention == "ppi_py") {
      A <- inv(crossprod(X, X * p$w) / nrow(X))
      cg <- scale(p$g, scale = FALSE); ch <- scale(gh, scale = FALSE)
      cr <- (crossprod(cg, ch) + crossprod(ch, cg)) / n
      v <- sum(diag(A %*% cr %*% A)) / (2 * (1 + n / N) * sum(diag(A %*% var(rbind(gh, gu)) %*% A)))
    } else {
      A <- inv(crossprod(X[lab, ], X[lab, ] * p$w[lab]) / n)
      mf <- colMeans(p$gf)
      e <- matrix(0, nrow(X), 2); e[lab, ] <- p$g
      Z <- sweep(p$gf, 2, mf) * ifelse(lab, 1, -n / N)
      ge <- rowsum(e, cl); gz <- rowsum(Z, cl)
      v <- sum(diag(A %*% crossprod(ge, gz) %*% A)) / sum(diag(A %*% crossprod(gz) %*% A))
    }
    min(max(v, 0), 1)
  }
  lam <- lambda(point(X, y, yh, lab, 1, logit))
  if (convention == "ppi_py") lam <- lambda(point(X, y, yh, lab, lam, logit))
  b <- point(X, y, yh, lab, lam, logit)
  p <- parts(X, y, yh, lab, b, logit); gh <- p$gf[lab, ]; gu <- p$gf[!lab, ]
  if (convention == "ppi_py") {
    A <- inv(crossprod(X, X * p$w) / nrow(X))
    middle <- (n / N * var(lam * gu) + var(p$g - lam * gh)) / n
    V <- A %*% middle %*% A
  } else {
    A <- inv(crossprod(X[lab, ], X[lab, ] * p$w[lab]) / n)
    mf <- colMeans(p$gf)
    u <- matrix(0, nrow(X), 2); u[lab, ] <- p$g
    u <- u - lam * sweep(p$gf, 2, mf) * ifelse(lab, 1, -n / N)
    V <- A %*% crossprod(rowsum(u, cl)) %*% A / n^2
  }
  list(b = drop(b), se = sqrt(diag(V)), lam = lam)
}
out <- NULL
for (k in 1:4) {
  d <- read.csv(paste0("data", k, ".csv")); X <- cbind(d$x, 1); lab <- d$s == 1
  for (model in c("regress", "logit")) {
    logit <- model == "logit"
    y <- if (logit) d$hz else d$hh; yh <- if (logit) d$mz else d$m
    y[!lab] <- 0
    pr <- sum(lab) / nrow(d)
    d$pseudo <- yh + lab / pr * (y - yh)
    # the logit pseudo-outcome leaves [0, 1], which glm() refuses: Newton steps and the sandwich by hand
    fit <- function(cl) {
      b <- c(0, 0)
      for (i in 1:100) {
        mu <- drop(if (logit) plogis(X %*% b) else X %*% b); w <- if (logit) mu * (1 - mu) else rep(1, nrow(X))
        step <- solve(crossprod(X, X * w), crossprod(X, d$pseudo - mu)); b <- b + drop(step)
        if (max(abs(step)) < 1e-12) break
      }
      s <- X * (d$pseudo - mu); A <- solve(crossprod(X, X * w))
      meat <- if (cl) crossprod(rowsum(s, d$g)) * (length(unique(d$g)) / (length(unique(d$g)) - 1)) else crossprod(s)
      list(b = b, V = A %*% meat %*% A)
    }
    for (cl in 0:1) {
      f <- fit(cl)
      if (!logit) {   # and sandwich itself for the linear model
        m <- lm(pseudo ~ x, data = d)
        S <- if (cl) vcovCL(m, cluster = d$g, type = "HC0", cadjust = TRUE) else vcovHC(m, type = "HC0")
        stopifnot(max(abs(sqrt(diag(S))[c(2, 1)] / sqrt(diag(f$V)) - 1)) < 1e-8)
      }
      t1 <- tx[tx$data == k & tx$method == "dsl" & tx$model == model & tx$clustered == cl, ]
      out <- rbind(out, data.frame(data = k, method = "dsl", model, clustered = cl, ref = "sandwich", term = c("x", "cons"),
        db = abs(t1$b - f$b), se_ratio = t1$se / sqrt(diag(f$V)), lam_tx = NA, lam_ref = NA))
      t1 <- tx[tx$data == k & tx$method == "ppi" & tx$model == model & tx$clustered == cl, ]
      clid <- if (cl) d$g else d$id
      for (conv in c("ppi_py", "tx", "paper")) {
        if ((conv == "ppi_py" && cl) || (conv == "tx" && !cl)) next
        r <- if (conv == "tx") ppi_tx(X, y, yh, lab, logit, clid) else ppi(X, y, yh, lab, logit, clid, conv)
        out <- rbind(out, data.frame(data = k, method = "ppi", model, clustered = cl, ref = conv, term = c("x", "cons"),
          db = abs(t1$b - r$b), se_ratio = t1$se / r$se, lam_tx = t1$lambda, lam_ref = r$lam))
      }
    }
  }
}
rownames(out) <- NULL
write.csv(out, "infer_compare.csv", row.names = FALSE)
options(width = 150)
a <- aggregate(cbind(db, se_min = se_ratio, se_max = se_ratio) ~ method + clustered + ref + data, out, max)
a$se_min <- aggregate(se_ratio ~ method + clustered + ref + data, out, min)$se_ratio
print(format(a, digits = 6))
cat("\nlambda, tx and reference:\n")
print(unique(out[out$method == "ppi" & out$term == "x", c("data", "model", "clustered", "ref", "lam_tx", "lam_ref")]), row.names = FALSE)
