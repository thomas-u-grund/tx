# tx spell against hunspell, tx language on treebank sentences, tx tagger against NLTK's perceptron.
#   Rscript annotate_r.R repo stata workdir ewt-folder languages-folder python-with-nltk
# ewt-folder holds train.conllu and test.conllu of UD English-EWT; languages-folder <code>.conllu files of UD test sets.
suppressMessages(library(hunspell))
args <- commandArgs(TRUE); repo <- args[1]; stata <- args[2]; work <- args[3]; ewt <- args[4]; langs <- args[5]; py <- args[6]
dir.create(work, showWarnings = FALSE); setwd(work)
invisible(file.remove(list.files(pattern = "[.]log$")))

sentences <- function(f) {
  x <- readLines(f, encoding = "UTF-8")
  sub("^# text = ", "", grep("^# text = ", x, value = TRUE))
}
codes <- sub(".conllu$", "", list.files(langs, "conllu$"))
rows <- do.call(rbind, lapply(codes, function(l) {
  s <- sentences(file.path(langs, paste0(l, ".conllu")))
  s <- head(s[lengths(strsplit(s, " ")) >= 5], 300)
  data.frame(truth = l, text = s)
}))
write.csv(data.frame(key = seq_len(nrow(rows)), truth = rows$truth, text = rows$text), "lang.csv", row.names = FALSE,
          fileEncoding = "UTF-8")

# misspellings of common words: one random edit, kept when the result is not itself a word
set.seed(5)
words <- unlist(lapply(sentences(file.path(ewt, "train.conllu")), function(s) tolower(regmatches(s, gregexpr("[A-Za-z]+", s))[[1]])))
common <- names(sort(table(words[nchar(words) >= 6]), decreasing = TRUE))
common <- common[hunspell_check(common)][1:600]
slip <- function(w) {
  i <- sample(2:(nchar(w) - 1), 1); c <- strsplit(w, "")[[1]]
  k <- sample(4, 1)
  if (k == 1) c <- c[-i] else if (k == 2) c <- append(c, sample(letters, 1), i) else if (k == 3) c[i] <- sample(letters, 1) else
    c[c(i, i + 1)] <- c[c(i + 1, i)]
  paste(c, collapse = "")
}
wrong <- sapply(common, slip)
keep <- !hunspell_check(wrong) & !duplicated(wrong)
pairs <- data.frame(right = common[keep], wrong = wrong[keep])
write.csv(data.frame(key = 1, text = paste(pairs$wrong, collapse = " ")), "slips.csv", row.names = FALSE)

writeLines(c("args repo ewt", "sysdir set PLUS \"`c(pwd)'/plus\"", "net install tx, from(\"`repo'\") replace",
  "import delimited using lang.csv, clear varnames(1) encoding(utf-8) bindquote(strict) maxquotedrows(unlimited)",
  "tx set text, id(key)", "tx language, generate(lang)", "export delimited key truth lang using lang_out.csv, replace",
  "import delimited using slips.csv, clear varnames(1)", "tx set text, id(key)", "tx token, name(w)",
  "tx spell, tokens(w) frame(s)", "frame s: export delimited using spell_out.csv, replace",
  "timer on 1", "tx tagger train using `ewt'/train.conllu, saving(ewt.txtagger) replace", "timer off 1", "timer list",
  "tx tagger test using `ewt'/test.conllu, tagger(ewt.txtagger)", "display \"ACCURACY \" r(accuracy)"), "run.do")
invisible(system2(stata, c("-b", "do", "run.do", repo, ewt), stdout = FALSE))
log <- readLines(list.files(pattern = "[.]log$")[1])  # Stata names it after the last argument
if (!any(grepl("^ACCURACY ", log))) stop(paste(tail(log, 30), collapse = "\n"))

out <- read.csv("lang_out.csv")
right <- tapply(out$lang == out$truth, out$truth, mean)
cat("language, share right over sentences of 5 words or more:\n ", paste(names(right), sprintf("%.3f", right), collapse = "  "), "\n")
sp <- read.csv("spell_out.csv")
mine <- sp$suggestion[match(pairs$wrong, sp$word)]
theirs <- sapply(hunspell_suggest(pairs$wrong), function(s) if (length(s)) tolower(s[1]) else "")
cat(sprintf("spelling, %d slips: listed as unknown by tx %d; first suggestion right: tx %.3f, hunspell %.3f\n", nrow(pairs),
            sum(!is.na(mine)), mean(!is.na(mine) & mine == pairs$right), mean(theirs == pairs$right)))
tx <- as.numeric(sub("^ACCURACY ", "", grep("^ACCURACY ", log, value = TRUE)))
nltk <- system2(py, c("-I", shQuote(file.path(repo, "tests/reference/tagger_nltk.py")), shQuote(ewt)), stdout = TRUE)
cat(sprintf("tagger on UD English-EWT test, universal tags: tx %.4f (%s); NLTK perceptron %s\n", tx,
            trimws(grep("^ *1: ", log, value = TRUE)[1]), tail(nltk, 1)))
