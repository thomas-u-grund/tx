# tx dsl beside the dsl package, which also cross-fits a prediction model: close, not equal. Run in the work folder of infer_check.do.
suppressMessages(library(dsl)); tx <- read.csv("tx.csv")
for (k in 1:4) { d <- read.csv(paste0("data", k, ".csv"))
  for (model in c("regress", "logit")) {
    e <- data.frame(x = d$x, y = if (model == "logit") d$hz else d$hh, yh = if (model == "logit") d$mz else d$m)
    set.seed(1)
    f <- dsl(model = if (model == "logit") "logit" else "lm", formula = y ~ x, predicted_var = "y", prediction = "yh", data = e, seed = 1)
    t <- tx[tx$data == k & tx$method == "dsl" & tx$model == model & tx$clustered == 0, ]
    rb <- f$coefficients[c(2, 1)]; rs <- f$standard_errors[c(2, 1)]
    cat(sprintf("data %d %-8s x: tx %.4f (%.4f), dsl %.4f (%.4f); constant: tx %.4f (%.4f), dsl %.4f (%.4f)\n", k, model, t$b[1], t$se[1], rb[1], rs[1], t$b[2], t$se[2], rb[2], rs[2]))
  }
}
