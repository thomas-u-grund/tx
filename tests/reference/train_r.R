# tx train against R: naive Bayes (quanteda.textmodels), logistic regression (glmnet), linear SVM (LiblineaR),
# a single tree (rpart) and random forests (randomForest, accuracy only). Run: Rscript train_r.R repo stata workdir
suppressMessages({library(quanteda); library(quanteda.textmodels); library(glmnet); library(LiblineaR)
                  library(rpart); library(randomForest)})
args <- commandArgs(TRUE); repo <- args[1]; stata <- args[2]; work <- args[3]
dir.create(work, showWarnings = FALSE); setwd(work)
set.seed(7)
n <- 400; V <- 150; K <- 3
base <- rexp(V); topic <- sapply(1:K, function(k) { p <- base; i <- sample(V, 20); p[i] <- p[i] * 3; p / sum(p) })
y <- sample(K, n, TRUE, c(.5, .3, .2))
words <- paste0("w", sapply(1:V, function(i) paste(letters[c((i - 1) %/% 26 + 1, (i - 1) %% 26 + 1)], collapse = "")))
text <- sapply(1:n, function(d) paste(sample(words, rpois(1, 25) + 5, TRUE, topic[, y[d]]), collapse = " "))
write.csv(data.frame(key = paste0("d", 1:n), text = text, y = y, two = as.integer(y == 1), learn = as.integer(1:n <= 300)),
          "data.csv", row.names = FALSE)
do <- c("args repo", "sysdir set PLUS \"`c(pwd)'/plus\"", "net install tx, from(\"`repo'\") replace",
        "import delimited using data.csv, clear varnames(1)", "tx set text, id(key)",
        "tx dtm if learn, name(a)", "tx dtm if !learn, name(b)")
runs <- list(nb = "y, method(nb)", nbdoc = "y, method(nb) prior(docfreq) smooth(.5)", nbber = "y, method(nb) bernoulli",
             nbtf = "y, method(nb) weighting(tfidf)",
             logit2 = "two, method(logit) lambda(2)", logit3 = "y, method(logit) lambda(2) weighting(tfidf)",
             svm2 = "two, method(svm) cost(.05)", svm3 = "y, method(svm) cost(.05) weighting(prop) unit",
             tree = "y, method(forest) trees(1) nobootstrap mtry(1000000) leaf(7)", forest = "y, method(forest)")
for (r in names(runs)) {
  parts <- strsplit(runs[[r]], ", ")[[1]]
  do <- c(do, sprintf("tx train %s if learn, dtm(a) name(%s) %s", parts[1], r, parts[2]),
          sprintf("tx predict g_%s if !learn, model(%s) dtm(b) probability(p_%s_)", r, r, r))
}
do <- c(do, "format p_* %24.17g", "export delimited key g_* p_* using out.csv if !learn, replace datafmt")
writeLines(do, "run.do")
invisible(system2(stata, c("-b", "do", "run.do", repo), stdout = FALSE))
if (!file.exists("out.csv")) stop(paste(tail(readLines("run.log"), 30), collapse = "\n"))
tx <- read.csv("out.csv")

docs <- tokens(text)
all <- dfm(docs)
learn <- 1:300; test <- 301:400
a <- dfm_trim(all[learn, ], min_termfreq = 1); b <- dfm_match(all[test, ], featnames(a))
tf <- dfm_tfidf(a); idf <- log10(length(learn) / docfreq(a))
scaled <- function(m, w) sweep(as.matrix(m), 2, w, "*")
gap <- function(name, ref) max(abs(as.matrix(tx[, paste0("p_", name, "_", 1:ncol(ref))]) - ref))
report <- function(name, ref, refclass, classes) {
  cat(sprintf("%-8s largest difference %.2e   same class %d of %d   share right: tx %.2f, R %.2f\n", name, gap(name, ref),
              sum(classes[tx[[paste0("g_", name)]]] == classes[refclass]), length(test),
              mean(tx[[paste0("g_", name)]] == classes[as.integer(factor(y[test]))]), NA))
}
nbref <- function(m, x, ...) {
  fit <- textmodel_nb(m, y[learn], ...)
  list(p = predict(fit, newdata = x, type = "probability"), g = as.integer(predict(fit, newdata = x, type = "class")))
}
for (s in list(list("nb", a, b, list()), list("nbdoc", a, b, list(prior = "docfreq", smooth = .5)),
               list("nbber", a, b, list(distribution = "Bernoulli")),
               list("nbtf", tf, as.dfm(scaled(b, idf)), list()))) {
  r <- do.call(nbref, c(list(s[[2]], s[[3]]), s[[4]]))
  cat(sprintf("%-8s probabilities differ by at most %.2e, classes differ in %d\n", s[[1]], gap(s[[1]], r$p),
              sum(r$g != tx[[paste0("g_", s[[1]])]])))
}
x <- as.matrix(a); xb <- as.matrix(b); two <- as.integer(y == 1)
g <- glmnet(x, two[learn], family = "binomial", alpha = 0, lambda = 2 / 300, standardize = FALSE, thresh = 1e-20, maxit = 1e7)
p <- predict(g, xb, type = "response")[, 1]
cat(sprintf("logit2   probabilities differ by at most %.2e\n", max(abs(tx$p_logit2_2 - p))))
g <- glmnet(as.matrix(tf), factor(y[learn]), family = "multinomial", alpha = 0, lambda = 2 / 300, standardize = FALSE,
            thresh = 1e-20, maxit = 1e7)
p <- predict(g, scaled(b, idf), type = "response")[, , 1]
cat(sprintf("logit3   probabilities differ by at most %.2e, classes differ in %d\n", gap("logit3", p),
            sum(max.col(p) != tx$g_logit3)))
f <- LiblineaR(x, factor(two[learn], levels = c(1, 0)), type = 2, cost = .05, bias = 1, epsilon = 1e-10)
# with two classes LIBLINEAR has one decision value, for the class it met first
first <- f$ClassNames[1]
d <- predict(f, xb, decisionValues = TRUE)$decisionValues[, 1]
cat(sprintf("svm2     decision values differ by at most %.2e\n", max(abs(tx[[paste0("p_svm2_", as.integer(as.character(first)) + 1)]] - d))))
unit <- function(m) { m <- m / rowSums(m); m / sqrt(rowSums(m^2)) }
f <- LiblineaR(unit(x), factor(y[learn]), type = 2, cost = .05, bias = 1, epsilon = 1e-10)
d <- predict(f, unit(xb), decisionValues = TRUE)$decisionValues[, as.character(1:3)]
cat(sprintf("svm3     decision values differ by at most %.2e, classes differ in %d\n", gap("svm3", d),
            sum(max.col(d) != tx$g_svm3)))
train <- data.frame(y = factor(y[learn]), x, check.names = FALSE)
t <- rpart(y ~ ., train, method = "class", parms = list(split = "gini"),
           control = rpart.control(cp = -1, minsplit = 14, minbucket = 7, maxcompete = 0, maxsurrogate = 0, xval = 0, maxdepth = 30))
r <- as.integer(predict(t, data.frame(xb, check.names = FALSE), type = "class"))
cat(sprintf("tree     same class as rpart for %d of %d; share right: tx %.2f, rpart %.2f\n", sum(r == tx$g_tree), length(test),
            mean(tx$g_tree == y[test]), mean(r == y[test])))
acc <- sapply(1:5, function(s) { set.seed(s); mean(predict(randomForest(x, factor(y[learn]), ntree = 500), xb) == y[test]) })
cat(sprintf("forest   share right: tx %.2f, randomForest %.2f to %.2f over five seeds\n", mean(tx$g_forest == y[test]),
            min(acc), max(acc)))
