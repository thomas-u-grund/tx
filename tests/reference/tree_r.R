# tx rtm and tx hlda on data with a known answer. Run: Rscript tree_r.R repo stata workdir [R library]
args <- commandArgs(TRUE); repo <- args[1]; stata <- args[2]; work <- args[3]
if (length(args) > 3) .libPaths(c(strsplit(args[4], ":")[[1]], .libPaths()))
suppressMessages(library(lda))
dir.create(work, showWarnings = FALSE); setwd(work)
set.seed(9)
words <- function(stem, n = 12) paste0(stem, letters[1:n])

# linked documents: 4 topics, links likelier the more topics two documents share; a fifth of the links held back
vocab <- unlist(lapply(c("tax", "care", "school", "crime"), words))
D <- 400; K <- 4
theta <- t(replicate(D, { g <- rgamma(K, .15); g / sum(g) }))
beta <- t(sapply(1:K, function(k) { p <- rep(.01, 48); p[(k - 1) * 12 + 1:12] <- 12:1; p / sum(p) }))
rtext <- sapply(1:D, function(d) paste(sample(vocab, 30, TRUE, theta[d, ] %*% beta), collapse = " "))
pairs <- t(combn(D, 2)); p <- exp(8 * rowSums(theta[pairs[, 1], ] * theta[pairs[, 2], ]) - 9)
links <- pairs[runif(nrow(pairs)) < p, ]
held <- sample(nrow(links), nrow(links) %/% 5)
train <- links[-held, ]
write.csv(data.frame(key = 1:D, text = rtext), "linked.csv", row.names = FALSE)
write.csv(data.frame(from = train[, 1], to = train[, 2]), "links.csv", row.names = FALSE)

# a tree: words common to all, two subjects, two sides of each
leaf <- sample(1:4, D, TRUE); subject <- ceiling(leaf / 2)
levels <- list(words("common", 8), words("econ"), words("health"), words("econleft"), words("econright"), words("carepublic"), words("careprivate"))
htext <- sapply(1:D, function(d) paste(c(sample(levels[[1]], 10, TRUE), sample(levels[[1 + subject[d]]], 10, TRUE), sample(levels[[3 + leaf[d]]], 10, TRUE)), collapse = " "))
write.csv(data.frame(key = 1:D, text = htext), "tree.csv", row.names = FALSE)

writeLines(c(
  "args repo", "sysdir set PLUS \"`c(pwd)'/plus\"", "net install tx, from(\"`repo'\") replace",
  "import delimited using links.csv, clear varnames(1)", "frame copy default cites",
  "import delimited using linked.csv, clear varnames(1)", "tx set text, id(key)", "tx dtm, name(m)",
  "tx rtm, dtm(m) k(4) links(cites)", "matrix w = r(weight)", "local nu = r(intercept)",
  "forvalues j = 1/4 {", "    generate double weight`j' = w[`j',1]", "}",
  "generate double nu = `nu'", "format topic* weight* nu %24.17g", "export delimited using rtm.csv, replace datafmt",
  "import delimited using tree.csv, clear varnames(1)", "tx set text, id(key)", "tx dtm, name(h)",
  "tx hlda, dtm(h) frame(t) depth(3) maxiter(500)", "export delimited using hlda.csv, replace"), "run.do")
unlink(list.files(pattern = "[.]log$"))
invisible(system2(stata, c("-b", "do", "run.do", repo), stdout = FALSE))
log <- readLines(list.files(pattern = "[.]log$")[1])
if (any(grepl("^end of do-file", log) & grepl("^r[(]", c(log[-1], "")))) { writeLines(tail(log, 30)); quit(status = 1) }

auc <- function(score) {  # held-back links against as many unlinked pairs
  key <- function(a, b) paste(pmin(a, b), pmax(a, b))
  free <- pairs[!key(pairs[, 1], pairs[, 2]) %in% key(links[, 1], links[, 2]), ]
  yes <- score(links[held, 1], links[held, 2]); set.seed(1); no <- free[sample(nrow(free), 5000), ]
  r <- rank(c(yes, score(no[, 1], no[, 2])))
  (sum(r[seq_along(yes)]) - length(yes) * (length(yes) + 1) / 2) / (length(yes) * 5000)
}
out <- read.csv("rtm.csv")
th <- as.matrix(out[paste0("topic", 1:4)]); w <- unlist(out[1, paste0("weight", 1:4)])
mine <- auc(function(a, b) as.numeric((th[a, ] * th[b, ]) %*% w))
docs <- lexicalize(rtext, vocab = vocab)
nb <- lapply(1:D, function(d) as.integer(c(train[train[, 1] == d, 2], train[train[, 2] == d, 1]) - 1))
set.seed(1)
fit <- rtm.collapsed.gibbs.sampler(docs, nb, 4, vocab, 1000, .1, .01, rep(3, 4))
ref <- sweep(t(fit$document_sums), 1, colSums(fit$document_sums), "/")
theirs <- auc(function(a, b) rowSums(ref[a, ] * ref[b, ]))
truth <- auc(function(a, b) rowSums(theta[a, ] * theta[b, ]))
cat(sprintf("relational model, %d links, %d held back: AUC tx %.3f, lda::rtm %.3f, the true proportions %.3f\n",
    nrow(links), length(held), mine, theirs, truth))

h <- read.csv("hlda.csv")
agree <- function(a, b) { same <- outer(a, a, "=="); found <- outer(b, b, "=="); mean(same[upper.tri(same)] == found[upper.tri(found)]) }
cat(sprintf("hierarchy: document pairs grouped as in the true tree, level 2 %.3f, level 3 %.3f; topics at levels 2 and 3 used by 20+ documents: %d and %d (truth 2 and 4)\n",
    agree(subject, h$node2), agree(leaf, h$node3), sum(table(h$node2) >= 20), sum(table(h$node3) >= 20)))
