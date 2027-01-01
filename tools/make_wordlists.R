# Writes engine/src/stopwords_lang.inc (the Snowball stop word lists, via the R package stopwords, BSD 3-clause). Run: Rscript make_wordlists.R <repository>
repo <- commandArgs(TRUE)[1]
head <- function(what) c(paste0("// Made by tools/make_wordlists.R from ", what, ". Do not edit."))
languages <- c("da", "de", "en", "es", "fi", "fr", "hu", "it", "nl", "no", "pt", "ro", "ru", "sv")
con <- file(file.path(repo, "engine/src/stopwords_lang.inc"), "w", encoding = "UTF-8")
writeLines(head("the Snowball stop word lists (BSD 3-clause)"), con, useBytes = TRUE)
writeLines("static const std::pair<const char*, const char*> kLanguageWords[] = {", con)
for (l in languages) {
  s <- sort(unique(tolower(stopwords::stopwords(l, source = "snowball"))), method = "radix")
  writeLines(sprintf("{\"%s\", \"%s\"},", l, paste(enc2utf8(s), collapse = " ")), con, useBytes = TRUE)
}
writeLines("};", con)
close(con)
