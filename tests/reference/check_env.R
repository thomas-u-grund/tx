# Versions of the reference implementations. Run: Rscript tests/reference/check_env.R
suppressMessages({library(quanteda); library(quanteda.textstats)})
cat("R", as.character(getRversion()), "\n")
for (p in c("quanteda", "quanteda.textstats", "stopwords", "SnowballC"))
  cat(p, as.character(packageVersion(p)), "\n")
toks <- tokens(c(d1 = "The cat sat.", d2 = "The dog sat down!"), remove_punct = TRUE)
stopifnot(ndoc(dfm(toks)) == 2, nfeat(dfm(toks)) == 5)
cat("PASS reference environment\n")
