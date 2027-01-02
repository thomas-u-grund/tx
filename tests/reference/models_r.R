# Stage F of tx against R. Run: Rscript models_r.R repo stata workdir [R library]
args <- commandArgs(TRUE); repo <- args[1]; stata <- args[2]; work <- args[3]
if (length(args) > 3) .libPaths(c(strsplit(args[4], ":")[[1]], .libPaths()))
suppressMessages({library(stm); library(topicmodels); library(quanteda); library(quanteda.textmodels)
                  library(lsa); library(LSAfun); library(lexRankr); library(text2vec); library(lda)})
dir.create(work, showWarnings = FALSE); setwd(work)

# documents from a known mixture: 4 topics, 60 words, sentences of 8 words
set.seed(3)
vocab <- paste0(rep(c("tax", "care", "school", "crime"), each = 15), letters[1:15])
beta <- t(sapply(1:4, function(k) { p <- rep(.02, 60); p[(k - 1) * 15 + 1:15] <- 15:1; p / sum(p) }))
D <- 500
side <- rbinom(D, 1, .5)
theta <- t(sapply(side, function(s) { g <- rgamma(4, c(.2, .2, .2, .2) + c(1, 0, 0, 0) * s + c(0, 1, 0, 0) * (1 - s)); g / sum(g) }))
docs <- lapply(1:D, function(d) replicate(sample(3:8, 1), paste(sample(vocab, 8, TRUE, theta[d, ] %*% beta), collapse = " ")))
capital <- function(s) paste0(toupper(substr(s, 1, 1)), substring(s, 2))  # so that sentences are told apart
text <- sapply(docs, function(s) paste0(paste(capital(s), collapse = ". "), "."))
y <- as.numeric(theta %*% c(2, -1, 0, 1)) + rnorm(D, 0, .1)
write.csv(data.frame(key = 1:D, text = text, side = side, y = y, train = as.integer(1:D <= 400)), "data.csv", row.names = FALSE)

writeLines(c(
  "args repo", "sysdir set PLUS \"`c(pwd)'/plus\"", "net install tx, from(\"`repo'\") replace",
  "import delimited using data.csv, clear varnames(1) bindquote(strict)", "tx set text, id(key)",
  "tx dtm, name(all)", "tx dtm if train, name(tr)", "format y %24.17g",
  "tx lsa, dtm(all) dim(5) generate(lsa)", "matrix d = r(sv)",
  "tx ca, dtm(all) dim(3) generate(ca)", "matrix sv = r(sv)",
  "tx stm, dtm(tr) k(4) prevalence(i.side) name(s) generate(st)",
  "tx newdocs if !train, model(s) dtm(all) generate(new)",
  "tx stm, dtm(all) k(4) content(side) kappa(jeffreys) generate(ct) frame(cw) top(60)",
  "frame cw: export delimited using content.csv, replace nolabel",
  "tx stm, dtm(tr) k(4) content(side) name(cm) generate(cl) frame(lw) top(60)",
  "frame lw: export delimited using lasso.csv, replace nolabel",
  "tx newdocs if !train, model(cm) dtm(all) generate(cn)",
  "tx lda, dtm(tr) k(4) alpha(.2) name(l) generate(lv)",
  "tx newdocs if !train, model(l) dtm(all) generate(nl)",
  "tx lda, dtm(all) k(4) method(gibbs) generate(gb) frame(gw) top(60) maxiter(1000)",
  "tx lda, dtm(tr) k(4) response(y) fitted(yhat) generate(sl) name(sv) maxiter(1000)",
  "matrix co = r(coefficients)",
  "tx newdocs if !train, model(sv) dtm(all) generate(sn)",
  "generate double ypred = 0",
  "forvalues j = 1/4 {", "    replace ypred = ypred + co[`j',1] * sn`j'", "}",
  "forvalues d = 1/100 {", "    tx summarize if key == `d', sentences(20) frame(sent) threshold(.1)", "    frame sent: format score %24.17g", "    frame sent: export delimited using sent`d'.csv, replace datafmt", "    frame drop sent", "}",
  "tx token, name(t)", "tx vectors, tokens(t) frame(v) method(glove) dim(20) mincount(1) window(5) maxiter(50)",
  "tx vectors, tokens(t) frame(p) dim(10) mincount(0)",
  "tx coherence, vectors(p) generate(coh)",
  "format ct* lsa* ca* st* new* lv* nl* ypred coh yhat %24.17g",
  "export delimited using out.csv, replace datafmt",
  "frame v: export delimited using glove.csv, replace",
  "frame p: format v* %24.17g", "frame p: export delimited using p.csv, replace datafmt",
  "frame gw: export delimited using gibbs.csv, replace",
  "clear", "set obs 1", "foreach m in d sv {", "    matrix list `m', format(%24.17g)", "}"), "run.do")
unlink(list.files(pattern = "[.]log$"))
invisible(system2(stata, c("-b", "do", "run.do", repo), stdout = FALSE))
log <- readLines(list.files(pattern = "[.]log$")[1])
if (any(grepl("^end of do-file", log) & grepl("^r[(]", c(log[-1], "")))) { writeLines(tail(log, 30)); quit(status = 1) }
out <- read.csv("out.csv")
listed <- function(name) { at <- grep(paste0("^", name, "\\[[0-9]+,1\\]"), log); i <- at[length(at)] + 2; v <- c()
  while (grepl("^r[0-9]+ ", log[i])) { v <- c(v, as.numeric(sub("^r[0-9]+ +", "", log[i]))); i <- i + 1 }; v }

words <- strsplit(tolower(gsub("[.]", "", text)), " ")
terms <- sort(unique(unlist(words)))
m <- t(sapply(words, function(w) tabulate(match(w, terms), length(terms))))
colnames(m) <- terms

# LSA: log-entropy weights and the truncated SVD, lsa package
# (the gw_entropy of the lsa package gives weights above 1 for every word; this is the formula of Dumais 1991)
p <- t(t(m) / colSums(m))
w <- t(lw_logtf(t(m))) * rep(1 + colSums(ifelse(p > 0, p * log(p), 0)) / log(nrow(m)), each = nrow(m))
s <- svd(w, 5, 5)
cat(sprintf("lsa: singular values differ by %.1e, document coordinates by %.1e (svd of log-entropy weights)\n",
    max(abs(listed("d") - s$d[1:5])), max(abs(abs(as.matrix(out[paste0("lsa", 1:5)])) - abs(s$u %*% diag(s$d[1:5]))))))

# correspondence analysis, quanteda
q <- textmodel_ca(as.dfm(m), nd = 3)
cat(sprintf("ca: singular values differ by %.1e, document coordinates by %.1e (quanteda)\n",
    max(abs(listed("sv") - q$sv[1:3])), max(abs(abs(as.matrix(out[paste0("ca", 1:3)])) - abs(q$rowcoord[, 1:3])))))

# new documents, structural model (stm)
stmdocs <- function(rows) lapply(rows, function(d) { n <- m[d, ]; i <- which(n > 0); rbind(as.integer(i), as.integer(n[i])) })
fit <- stm(stmdocs(1:400), terms, K = 4, prevalence = ~ factor(side), data = data.frame(side = side[1:400]),
           init.type = "Spectral", verbose = FALSE, control = list(recoverEG = FALSE))
new <- fitNewDocuments(fit, documents = stmdocs(401:500), newData = NULL, prevalencePrior = "Average", verbose = FALSE)
mine <- as.matrix(out[401:500, paste0("new", 1:4)])
cat(sprintf("stm new documents: training proportions differ by %.1e, new by %.1e at most, %.1e on average (stm)\n",
    max(abs(as.matrix(out[1:400, paste0("st", 1:4)]) - fit$theta)), max(abs(mine - new$theta)), mean(abs(mine - new$theta))))

# content covariate, stm with the Jeffreys prior (words differ by group)
fc <- stm(stmdocs(1:D), terms, K = 4, content = ~ side, data = data.frame(side = side), kappa.prior = "Jeffreys",
          init.type = "Spectral", verbose = FALSE, control = list(recoverEG = FALSE))
cw <- read.csv("content.csv")
worst <- max(sapply(1:2, function(g) max(sapply(1:4, function(k) { x <- cw[cw$group == g & cw$topic == k, ]
  max(abs(x$beta - exp(fc$beta$logbeta[[g]])[k, match(x$prob, terms)])) }))))
# stm's optimiser stops early on these ill-conditioned problems: compare also with it run to convergence
shipped <- c(max(abs(as.matrix(out[paste0("ct", 1:4)]) - fc$theta)), worst)
ns <- asNamespace("stm"); f <- get("opt.kappak", ns)
body(f) <- parse(text = gsub("maxit = 1000", "maxit = 100000, factr = 1", paste(deparse(body(f)), collapse = "\n")))[[1]]
assignInNamespace("opt.kappak", f, "stm")
fc <- stm(stmdocs(1:D), terms, K = 4, content = ~ side, data = data.frame(side = side), kappa.prior = "Jeffreys",
          init.type = "Spectral", verbose = FALSE, control = list(recoverEG = FALSE))
worst <- max(sapply(1:2, function(g) max(sapply(1:4, function(k) { x <- cw[cw$group == g & cw$topic == k, ]
  max(abs(x$beta - exp(fc$beta$logbeta[[g]])[k, match(x$prob, terms)])) }))))
cat(sprintf("stm content covariate, optimiser run to convergence: proportions differ by %.1e, word probabilities by %.1e\n",
    max(abs(as.matrix(out[paste0("ct", 1:4)]) - fc$theta)), worst)); worst <- shipped[2]
cat(sprintf("stm content covariate (Jeffreys): proportions differ by %.1e, word probabilities by group by %.1e; iterations %d (stm)\n",
    shipped[1], shipped[2], length(fc$convergence$bound)))

# content covariate, stm's default lasso, and new documents in such a model
fl <- stm(stmdocs(1:400), terms, K = 4, content = ~ side, data = data.frame(side = side[1:400]),
          init.type = "Spectral", verbose = FALSE, control = list(recoverEG = FALSE))
lw <- read.csv("lasso.csv")
worst <- max(sapply(1:2, function(g) max(sapply(1:4, function(k) { x <- lw[lw$group == g & lw$topic == k, ]
  max(abs(x$beta - exp(fl$beta$logbeta[[g]])[k, match(x$prob, terms)])) }))))
cat(sprintf("stm content covariate (lasso, default): proportions differ by %.1e, word probabilities by group by %.1e; iterations %d (stm)\n",
    max(abs(as.matrix(out[1:400, paste0("cl", 1:4)]) - fl$theta)), worst, length(fl$convergence$bound)))
ft <- stm(stmdocs(1:400), terms, K = 4, content = ~ side, data = data.frame(side = side[1:400]),
          init.type = "Spectral", verbose = FALSE, control = list(recoverEG = FALSE, tau.tol = 1e-12, tau.maxit = 1e7))
worst <- max(sapply(1:2, function(g) max(sapply(1:4, function(k) { x <- lw[lw$group == g & lw$topic == k, ]
  max(abs(x$beta - exp(ft$beta$logbeta[[g]])[k, match(x$prob, terms)])) }))))
cat(sprintf("stm content covariate (lasso), stm's solver tolerance 1e-12: proportions differ by %.1e, word probabilities by %.1e\n",
    max(abs(as.matrix(out[1:400, paste0("cl", 1:4)]) - ft$theta)), worst))
nl <- fitNewDocuments(fl, stmdocs(401:500), verbose = FALSE)
d <- abs(as.matrix(out[401:500, paste0("cn", 1:4)]) - nl$theta)
cat(sprintf("stm new documents, content model: differ by %.1e at most, %.1e on average (stm)\n", max(d), mean(d)))

# new documents, LDA (topicmodels, same words and alpha)
dtm <- slam::as.simple_triplet_matrix(m); class(dtm) <- c("DocumentTermMatrix", class(dtm)); attr(dtm, "weighting") <- c("term frequency", "tf")
ldafit <- LDA(dtm[1:400, ], 4, method = "VEM", control = list(alpha = .2, estimate.alpha = FALSE, seed = 1))
matched <- function(a, b) { s <- a %*% t(b) / sqrt(rowSums(a^2) %o% rowSums(b^2)); apply(s, 1, which.max) }
tx_beta_order <- matched(t(as.matrix(out[1:400, paste0("lv", 1:4)])), t(posterior(ldafit)$topics))
post <- posterior(ldafit, dtm[401:500, ])$topics[, tx_beta_order]
mine <- as.matrix(out[401:500, paste0("nl", 1:4)])
cat(sprintf("lda new documents: mean difference %.4f, largest %.4f (topicmodels)\n", mean(abs(mine - post)), max(abs(mine - post))))

# Gibbs sampling: how close each true topic is to the nearest estimated one
gw <- read.csv("gibbs.csv")
est <- t(sapply(1:4, function(k) { x <- gw[gw$topic == k, ]; p <- setNames(x$beta, x$prob)[vocab]; p[is.na(p)] <- 0; p }))
cosine <- function(a, b) a %*% t(b) / sqrt(rowSums(a^2) %o% rowSums(b^2))
g <- LDA(dtm, 4, method = "Gibbs", control = list(seed = 1, iter = 1000, delta = .01))
ref <- posterior(g)$terms[, vocab]
cat(sprintf("gibbs: cosine with the true topics, tx %.4f, topicmodels %.4f\n",
    mean(apply(cosine(beta, est), 1, max)), mean(apply(cosine(beta, ref), 1, max))))

# supervised topics, lda::slda.em
ldadocs <- lapply(1:D, function(d) { n <- m[d, ]; i <- which(n > 0); rbind(as.integer(i - 1), as.integer(n[i])) })
set.seed(1)
sl <- slda.em(ldadocs[1:400], K = 4, vocab = terms, num.e.iterations = 100, num.m.iterations = 20, alpha = .5, eta = .1,
              params = sample(c(-1, 1), 4, TRUE), variance = var(y[1:400]), annotations = y[1:400] - mean(y[1:400]), method = "sLDA")
ps <- slda.predict(ldadocs[401:500], sl$topics, sl$model, alpha = .5, eta = .1) + mean(y[1:400])
cat(sprintf("supervised lda, 100 held-out documents, correlation with y: tx %.3f, lda::slda %.3f\n",
    cor(out$ypred[401:500], y[401:500]), cor(as.numeric(ps), y[401:500])))

# LexRank: the idf-modified cosine of the paper (lexRankr's own has 1 + log instead of log), ranked by lexRankr
rho <- c(); largest <- c()
for (d in 1:100) {
  s <- lapply(strsplit(tolower(text[d]), "[.] *")[[1]], function(x) strsplit(x, " ")[[1]])
  n <- length(s); w <- unique(unlist(s))
  tf <- t(sapply(s, function(x) tabulate(match(x, w), length(w))))
  x <- tf * rep(log(n / colSums(tf > 0)), each = n)
  sim <- x %*% t(x) / sqrt(rowSums(x^2) %o% rowSums(x^2)); sim[is.nan(sim)] <- 0
  pairs <- t(combn(n, 2))
  r <- tryCatch(suppressWarnings(lexRankFromSimil(as.character(pairs[, 1]), as.character(pairs[, 2]), sim[pairs], threshold = .1,
                                         n = n, returnTies = TRUE, usePageRank = TRUE, damping = .85, continuous = FALSE)), error = function(e) NULL)  # no pair above it
  if (is.null(r)) next
  mine <- read.csv(paste0("sent", d, ".csv"))
  # a sentence joined to none is left out by lexRankr: compare the others, as shares
  both <- merge(mine, data.frame(sentence = as.integer(r$sentenceId), value = r$value), by = "sentence")
  if (nrow(both) > 1) largest <- c(largest, max(abs(both$score / sum(both$score) - both$value / sum(both$value))))
}
cat(sprintf("summarize: LexRank scores differ from lexRankr's ranking by %.1e at most over %d documents\n",
    max(largest), length(largest)))

# coherence, LSAfun (idf over the same texts is not used by either)
p <- read.csv("p.csv")
tv <- as.matrix(p[, grep("^v[0-9]+$", names(p))]); rownames(tv) <- p$word
theirs <- sapply(1:200, function(d) LSAfun::coherence(tolower(text[d]), tvectors = tv)$global)
cat(sprintf("coherence: largest difference over 200 documents %.1e (LSAfun)\n", max(abs(theirs - out$coh[1:200]), na.rm = TRUE)))

# GloVe: share of each word's 10 nearest words that belong to its own group of 15
own <- function(v, names) { v <- v / sqrt(rowSums(v^2)); s <- v %*% t(v); diag(s) <- -Inf; grp <- sub(".$", "", names)
  mean(sapply(seq_along(names), function(i) mean(grp[order(-s[i, ])[1:10]] == grp[i]))) }
gv <- read.csv("glove.csv")
it <- itoken(lapply(words, identity), progressbar = FALSE)
vz <- vocab_vectorizer(create_vocabulary(it))
tcm <- create_tcm(itoken(lapply(words, identity), progressbar = FALSE), vz, skip_grams_window = 5)
model <- GlobalVectors$new(rank = 20, x_max = 100)
main <- model$fit_transform(tcm, n_iter = 50, convergence_tol = -1, progressbar = FALSE)
r <- main + t(model$components)
cat(sprintf("glove: neighbours in the word's own group, tx %.3f, text2vec %.3f\n",
    own(as.matrix(gv[, grep("^v", names(gv))]), gv$word), own(r, rownames(r))))
