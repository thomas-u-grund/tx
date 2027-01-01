# US inaugural addresses (public domain texts), taken from the quanteda package
library(quanteda)
out <- commandArgs(TRUE)[1]
d <- data.frame(docid = docnames(data_corpus_inaugural), year = docvars(data_corpus_inaugural, "Year"),
                president = docvars(data_corpus_inaugural, "President"),
                party = as.character(docvars(data_corpus_inaugural, "Party")),
                speech = as.character(data_corpus_inaugural))
write.csv(d, file.path(out, "inaugural.csv"), row.names = FALSE)
# the same speeches cut into paragraphs
p <- corpus_reshape(data_corpus_inaugural, to = "paragraphs")
write.csv(data.frame(docid = docnames(p), year = docvars(p, "Year"), party = as.character(docvars(p, "Party")),
                     paragraph = as.character(p)), file.path(out, "paragraphs.csv"), row.names = FALSE)
