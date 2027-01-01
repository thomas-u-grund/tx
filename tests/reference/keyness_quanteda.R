# Compare tx keyness and tx freq with quanteda.textstats on the inaugural speeches.
#   Rscript tests/reference/keyness_quanteda.R <repo> <stata binary> <empty work folder>
suppressMessages({library(quanteda); library(quanteda.textstats)})
a <- commandArgs(TRUE); repo <- normalizePath(a[1]); stata <- a[2]; work <- a[3]
dir.create(file.path(work, "docs"), recursive = TRUE, showWarnings = FALSE)
texts <- as.character(data_corpus_inaugural)
late <- as.integer(docvars(data_corpus_inaugural, "Year") > 1945)
for (i in seq_along(texts)) writeBin(charToRaw(enc2utf8(texts[[i]])), file.path(work, "docs", i))
write.csv(data.frame(id = names(texts), late = late), file.path(work, "docs.csv"), row.names = FALSE)

export <- function(frame, file)
  sprintf('frame %s: export delimited using "%s/%s", replace datafmt', frame, work, file)
run <- c("clear all", "set more off", sprintf('adopath ++ "%s/ado"', repo), sprintf('adopath ++ "%s/plugins/macos"', repo),
         sprintf('import delimited using "%s/docs.csv", varnames(1) stringcols(1) clear', work),
         sprintf('gen strL body = fileread("%s/docs/" + string(_n))', work),
         "tx set body, id(id)", "tx dtm, name(m)")
for (m in c("chi2", "lr"))
  run <- c(run, sprintf("tx keyness, dtm(m) by(late) target(1) measure(%s) frame(%s)", m, m),
           sprintf("frame %s: format stat p logratio %%24.17g", m), export(m, paste0(m, ".csv")))
run <- c(run, "tx freq, dtm(m) by(late) frame(f)", export("f", "freq.csv"), "exit, clear STATA")
writeLines(run, file.path(work, "run.do"))
old <- setwd(work); system2(stata, c("-b", "do", "run.do")); setwd(old)

d <- dfm(tokens_tolower(tokens(gsub(intToUtf8(8217), "'", texts), remove_punct = TRUE, remove_symbols = TRUE,
                               split_hyphens = FALSE)), tolower = FALSE)
rel <- function(x, y) max(abs(x - y) / pmax(abs(y), 1e-8))
for (m in c("chi2", "lr")) {
  tx <- read.csv(file.path(work, paste0(m, ".csv")), encoding = "UTF-8")
  q <- textstat_keyness(d, target = late == 1, measure = m)
  i <- match(tx$term, q$feature)
  stat <- q[[2]][i]
  if (m == "lr") {
    # quanteda computes log(O/E + 1e-9); remove that before comparing (it adds 2 N 1e-9 to the statistic)
    stat <- stat - sign(stat) * 2 * sum(d) * 1e-9
  }
  off <- abs(tx$stat - stat) / pmax(abs(stat), 1)
  # Where a small-count correction would carry a count past its expectation, tx stops there (statistic 0);
  # quanteda moves the full half count. Those terms are counted apart.
  A <- tx$n_target; B <- tx$n_reference; Nt <- sum(d[late == 1, ]); Nr <- sum(d[late == 0, ]); N <- Nt + Nr
  lowest <- pmin((A + B) * Nt, (A + B) * Nr, (N - A - B) * Nt, (N - A - B) * Nr) / N
  overshoot <- lowest < 5 & abs(A - (A + B) * Nt / N) < 0.5
  cat(sprintf("     terms within half a count of expectation, where tx gives 0: %d\n", sum(overshoot)))
  off[overshoot] <- 0
  cat(sprintf("%-4s terms %d / %d, unmatched %d; statistic: largest relative difference %.1e, above 1e-8: %d\n",
              m, nrow(tx), nrow(q), sum(is.na(i)), max(off), sum(off > 1e-8)))
  cat("     n_target and n_reference equal:", all(tx$n_target == q$n_target[i] & tx$n_reference == q$n_reference[i]),
      "  largest p difference:", format(max(abs(tx$p - q$p[i])), digits = 2), "\n")
  if (any(off > 1e-8))
    print(head(data.frame(term = tx$term, tx = tx$stat, quanteda = stat, a = tx$n_target, b = tx$n_reference)[off > 1e-8, ], 12))
}
tx <- read.csv(file.path(work, "freq.csv"), encoding = "UTF-8")
q <- textstat_frequency(d, groups = late)
j <- merge(tx, q, by.x = c("group", "term"), by.y = c("group", "feature"), all = TRUE)
cat("freq rows", nrow(tx), "/", nrow(q), " counts equal:", isTRUE(all(j$count == j$frequency)),
    " document counts equal:", isTRUE(all(j$docfreq.x == j$docfreq.y)), "\n")
