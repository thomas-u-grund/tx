#!/usr/bin/env python3
"""make_dialogs.py: writes the dialog boxes (ado/tx_*.dlg) and the menu (ado/tx_menu.ado) from the tables below.

A field is "label|option|type". option is empty for what stands before the comma. A type ending in * must be filled in.
  types  t text      q text passed in quotes   n number      ck checkbox       c:a,b list of choices
         v variable  vl several variables      vn new variable name            frame new frame name
         dtm tok emb stm clf  a stored object of that kind
         fo file to open      fs file to save  dir folder
"""
import csv
import os

HERE = os.path.dirname(os.path.abspath(__file__))
ADO = os.path.join(HERE, "..", "ado")

TEXTVAR = "Text variable (empty: as set by tx set)||v"
REPLACE = "Replace what already has that name|replace|ck"
FRAME = "New frame for the results|frame|frame*"
FRAME_ = "New frame for the results (optional)|frame|frame"
DTM = "Word matrix (from tx dtm)|dtm|dtm*"
TOK = "Tokens (from tx token)|tokens|tok*"
SEED = "Random number seed|seed|n"
TOP = "How many to show|top|n"
TOKEN_OPTIONS = [
    "Keep capital letters|nolower|ck", "Keep punctuation|punct|ck", "Numbers|numbers|c:keep,drop", "Web addresses|urls|c:keep,drop",
    "Hyphenated words|hyphens|c:keep,split", "Stopwords (language, file or none)|stopwords|c:none,english,german,french,spanish,italian,portuguese,dutch,swedish,norwegian,danish,finnish,russian",
    "Language of the texts|language|c:english,german,french,spanish,italian,portuguese,dutch,swedish,norwegian,danish,finnish,russian",
    "Reduce words to stems|stem|ck", "Dictionary form of words|lemma|ck", "n-grams, such as 1 2|ngrams|t", "Skipped words, such as 0 1|skip|t",
    "Runs of # characters instead of words|characters|n", "Shortest word|minlength|n", "Longest word|maxlength|n",
    "Keep only words matching|keep|t", "Drop words matching|drop|t", "File of phrases|phrases|fo", "File of words to replace|substitute|fo",
]

# the models tx setup can download: the same file the command reads
with open(os.path.join(ADO, "tx_models.csv"), encoding="utf-8") as _f:
    MODELS = list(csv.DictReader(_f))

# (dialog, menu label, command, help, if/in, fields, further fields)
D = []


def d(name, label, fields, more=(), command=None, help_=None, ifin=True, notes=()):
    D.append(dict(name=name, label=label, fields=list(fields), more=list(more), ifin=ifin, notes=list(notes),
                  command=command or "tx " + name.replace("_", " "), help=help_ or "tx_" + name.split("_")[0]))


# load and prepare
d("webuse", "Example datasets", ["Dataset||c:inaugural,reviews,comments,messages,residents,statements,housing,housing_sample*", "Replace the data in memory|clear|ck"], ifin=False)
d("import", "Import a folder of files", ["Folder||dir*", "File pattern, such as *.txt|pattern|t", "Also read subfolders|recursive|ck",
  "Replace the data in memory|clear|ck"], ["New variable for the text|generate|vn", "New variable for the file name|idname|vn",
  "One row per record: how records start|record|q", "Read scanned PDF pages (OCR)|ocr|ck", "OCR every PDF page|ocrall|ck", "E-mail: keep quoted replies|quoted|ck"], ifin=False)
d("set", "Declare the text", ["Text variable||v*", "Variable that identifies documents|id|v", "Remove the settings|clear|ck"], ifin=False)
d("reshape", "Split or join documents", [TEXTVAR, FRAME, "Split into (empty: join instead)|unit|c:sentence,paragraph,chunk", "Or join: variables that define a group|by|vl",
  "Size of a piece in words|size|n", "Words shared by neighbouring pieces|overlap|n", REPLACE])
d("token", "Cut into words (tokens)", [TEXTVAR, "Name for the tokens|name|t*", REPLACE], TOKEN_OPTIONS)
d("dtm", "Word matrix", [TEXTVAR, "Name for the matrix|name|t*", "Tokens (empty: cut the text now)|tokens|tok",
  "Drop terms used fewer than # times|mintermfreq|n", "Drop terms in fewer than # documents|mindocfreq|n",
  "Drop terms in more than this share|maxdocprop|n", "Keep the # most frequent terms|maxterms|n", "At most # columns (hashing)|hash|n",
  REPLACE], TOKEN_OPTIONS)
d("export", "Export tokens or a matrix", ["Word matrix|dtm|dtm", "Tokens|tokens|tok", FRAME_, "New variable for the tokens|generate|vn",
  "Prefix of new variables|variables|t", "tf-idf weights|tfidf|ck", REPLACE], ifin=False)
d("language", "Detect the language", [TEXTVAR, "New variable|generate|vn*", "New variable for the shares|share|vn",
  "Smallest share to count|minshare|n", REPLACE])
d("spell", "Spelling suggestions", [TOK, FRAME, "Only words used at most # times|maxcount|n", "Largest edit distance|distance|n",
  "Suggestions per word|suggestions|n", REPLACE], ifin=False)
d("normalize", "Clean social media text", [TEXTVAR, "New variable|generate|vn*", "Emoji to words|emoji|ck", "Emoticons to words|emoticons|ck",
  "Write out slang|slang|ck", "Write out contractions|contractions|ck", "Shorten drawn-out words|elongation|ck", "Split hashtags|hashtags|ck",
  "Remove web addresses|urls|ck", "Remove mentions|mentions|ck", "Drop instead of replace|drop|ck", "Own file of replacements|words|fo", REPLACE])
d("exercise", "Language exercises", [TEXTVAR, "New variable|generate|vn*", "Kind|type|c:cloze,ctest,jumble", "Gap every # words|every|n",
  "First gap at word|offset|n", "New variable for the answers|key|vn", "What a gap looks like|gap|q", SEED, REPLACE])
# describe
d("freq", "Term frequencies", [DTM, FRAME, "Separately by|by|v", TOP, "Sort by|sort|c:count,docfreq", REPLACE], ifin=False)
d("view", "Read texts in the browser", [TEXTVAR, "Variables to show|show|vl", "Words to mark|highlight|t", "Dictionary|dictionary|fo",
  "Mark sentiment|sentiment|ck", "Underline names|names|ck", "Group variable for keyness|keyness|v", "Page to keep (.html)|using|fs", REPLACE],
  ["Colour word types|grammar|ck", "Topic frame|topics|t", "Topic variable stub|topicvars|t", "Frame of coded passages|codes|t",
   "Codes that can be given|categories|t", "Name of the coder|coder|t", "Do not open the browser|noopen|ck"])
d("kwic", "Keywords in context", ["Word or phrase||q*", TOK, "Words on each side|window|n", "Read the pattern as a regular expression|regex|ck",
  FRAME_, "Lines to show|top|n", REPLACE])
d("find", "Find patterns", ["Patterns||t*", "Text variable|text|v", "New variable: found or not|generate|vn", FRAME_,
  "Regular expressions|regex|ck", "Not if also|without|t", "All patterns must occur|all|ck", "Match capital letters|case|ck",
  "Keep the positions|positions|ck", REPLACE])
d("keyness", "Keyness: what sets a group apart", [DTM, "Group variable|by|v*", "Target group|target|t*", "Reference group (empty: all others)|reference|t",
  FRAME, "Measure|measure|c:chi2,lr", "Fewest occurrences|mincount|n", TOP, REPLACE], ifin=False)
d("collocations", "Collocations", [TOK, "Fewest occurrences|mincount|n", TOP, FRAME_, REPLACE], ifin=False)
d("stats", "Text statistics and readability", [TEXTVAR, "Tokens (optional)|tokens|tok", "Count words|words|ck", "Count sentences|sentences|ck",
  "Flesch reading ease|flesch|ck", "Flesch-Kincaid grade|fk|ck", "Type-token ratio|ttr|ck", "Further measures, by name|measures|t",
  "Prefix of new variables|generate|t", REPLACE], ["Syllables|syllables|ck", "Fog|fog|ck", "SMOG|smog|ck", "ARI|ari|ck", "Coleman-Liau|coleman|ck",
  "LIX|lix|ck", "Hapax legomena|hapax|ck", "Entropy|entropy|ck", "MTLD|mtld|ck", "HD-D|hdd|ck", "Moving-average TTR, window|mattr|n",
  "RIX|rix|ck", "FORCAST|forcast|ck", "Corrected TTR|cttr|ck", "Herdan's C|herdan|ck", "Guiraud's R|guiraud|ck", "Maas' a|maas|ck",
  "Yule's K|yulek|ck", "Simpson's D|simpson|ck", "Mean segmental TTR, segment|msttr|n", "File of familiar words|familiar|fo"])
d("summarize", "Summaries and keywords", [TEXTVAR, "Sentences to keep|sentences|n", "New variable for the summary|generate|vn", FRAME_,
  "Keywords instead of sentences|keywords|ck", "Longest keyword in words|maxwords|n", "Fewest occurrences|mincount|n",
  "Language|language|t", REPLACE], ["Similarity threshold|threshold|n", "Damping|damping|n"])
d("coherence", "Topic coherence", [TEXTVAR, "Frame of word vectors|vectors|t*", "New variable|generate|vn*", REPLACE])
# dictionaries, sentiment, similarity
d("dict", "Apply a dictionary", [TEXTVAR, "Dictionary file|using|fo*", "Prefix of new variables|generate|t*", "Tokens (optional)|tokens|tok",
  "Share of all words|proportion|ck", "Levels of a nested dictionary|levels|n", REPLACE], TOKEN_OPTIONS)
d("dictlearn", "Build a dictionary", ["Coded outcome (numeric)||v", "File to save the dictionary|saving|fs*", "Word matrix|dtm|dtm",
  "Tokens|tokens|tok", "Seed words|seedwords|t", "Name of the category|category|t", "Words per category|top|n", FRAME_, REPLACE],
  ["Window|window|n", "Fewest occurrences|mincount|n", "Fewest pairs|minpairs|n", "Counts instead of shares|counts|ck", "Logit|logit|ck", "Selection of the logit|selection|t", SEED])
d("sentiment", "Sentiment", [TEXTVAR, "New variable|generate|vn", "One score for the whole document|whole|ck", "Own lexicon file|lexicon|fo",
  "Own file of valence shifters|shifters|fo", FRAME_, REPLACE], ["Words before|before|n", "Words after|after|n", "Weight of amplifiers|amplifier|n",
  "Weight after but|adversative|n"])
d("sim", "Similar documents", [DTM.replace("|dtm*", "|dtm"), "Document vectors (from tx embed)|emb|emb", "Compare all with document|to|t",
  "New variable|generate|vn", FRAME_, "Matches per document|top|n", "Weighting|weighting|c:count,prop,binary,log,augmented,tfidf,bm25",
  "Measure|measure|c:cosine,jaccard,dice,correlation,euclidean,manhattan,hellinger,jensenshannon,wmd,rwmd", REPLACE],
  ["At least this similar|min|t", "At most this far|max|t", "Frame of word vectors (for wmd)|vectors|t", "More than 20,000 documents|force|ck"])
d("strdist", "String distance", ["One or two string variables||vl*", "New variable|generate|vn*", "Method|method|c:lv,osa,dl,hamming,lcs,qgram,cosine,jaccard,jw,soundex",
  "Compare with this text|to|q", FRAME_, "New variable for the best match|match|vn", "n-grams of length|q|n", "Prefix weight|p|n",
  "Similarity instead of distance|similarity|ck", "Ignore capital letters|lower|ck", "Identifier variable|idvar|v", REPLACE])
d("reuse", "Reused passages", [TOK, FRAME, "Words that must match in a row|ngram|n", "Shortest passage|minimum|n", "Passages to show|passages|n",
  "Ignore phrases in more than # documents|common|n", REPLACE],
  ["List passages in at least # documents, no pairs|frequent|n", "Leave out the text of the passages|notext|ck",
   "Positions of the passages|positions|ck",
   "Score for the same word|match|n", "Score for a different word|mismatch|n", "Score for a word left out|gap|n"])
d("dup", "Duplicates and near-duplicates", [TEXTVAR, "New variable: group of duplicates|generate|vn*", "Similarity threshold|threshold|n",
  "Length of word runs|shingle|n", REPLACE])
d("annotate", "Parts of speech, lemmas, names", [TOK, FRAME_, "New variable: noun phrases|nounphrases|vn", "Own tagger file|tagger|fo",
  "Parse the sentences|parse|ck", "Names of people, places, organisations|entities|vn", "Syllables|hyphenate|ck", REPLACE], ifin=False)
d("geocode", "Coordinates for place names", ["Variable with the names||v*", "Gazetteer file of GeoNames|gazetteer|fo*", "Countries, such as GB IE|countries|t",
  "Beginning of the new variables|generate|t", "Replace them if they exist|replace|ck"])
d("tagger_train", "Train a tagger", ["Training file||using*", "File to save the tagger|saving|fs*", "Own starting tagger|tagger|fo",
  "Column of the words|wordcolumn|n", "Column of the tags|tagcolumn|n", "Most iterations|maxiter|n", SEED, REPLACE], ifin=False, help_="tx_tagger")
d("tagger_test", "Test a tagger", ["Test file||using*", "Tagger file|tagger|fo*", "Column of the words|wordcolumn|n",
  "Column of the tags|tagcolumn|n"], ifin=False, help_="tx_tagger")
d("assoc", "Association rules", [DTM, FRAME, "Smallest support|support|n", "Smallest confidence|confidence|n", "Longest rule|maxlength|n", REPLACE], ifin=False)
# topic models
TOPICVARS = "Prefix of the topic proportions|generate|t"
NAME = "Name to keep the model under|name|t"
d("lda", "Topic model (LDA)", [DTM, "Number of topics|k|n", "Method|method|c:vem,gibbs,biterm,seeded,keyword", TOPICVARS,
  "Frame with the top words|frame|frame", NAME, "Words per topic|top|n", SEED, REPLACE],
  ["alpha|alpha|n", "eta|eta|n", "Most iterations|maxiter|n", "Tolerance|tolerance|n", "Hold out words to check fit|heldout|ck",
   "Burn-in (gibbs)|burnin|n", "Repeat to check stability|stability|n", "Outcome variable (supervised)|response|v",
   "New variable: fitted outcome|fitted|vn", "Seed word file (seeded)|seedwords|fo", "Extra topics without seeds|residual|n",
   "Covariates of topic use|prevalence|vl", "Order of sentences|sequence|v", "Time|time|v", "Number of states|states|n",
   "Pull of the sentence before (0 to 1)|gamma|n"])
d("stm", "Structural topic model", [DTM, "Number of topics|k|n*", "Covariates of topic use|prevalence|vl", "Covariate of topic words|content|v",
  TOPICVARS, "Frame with the top words|frame|frame", NAME, "Words per topic|top|n", SEED, REPLACE],
  ["Prior on coefficients|gammaprior|c:pooled,l1", "Prior on covariance (0 to 1)|sigmaprior|n", "Start|init|c:spectral,lda,random",
   "Words by group|kappa|c:l1,jeffreys", "Most iterations|maxiter|n", "Tolerance|tolerance|n", "Hold out words to check fit|heldout|ck"])
d("effect", "Effects on topic use", ["Covariates||vl*", "Model (from tx stm, name())|model|stm*", "Topics, such as 1 2|topics|t",
  "Draws|draws|n", SEED, "Confidence level|level|n"])
d("searchk", "How many topics?", [DTM, "Numbers of topics to try, such as 5 10 15|k|t*", "Covariates of topic use|prevalence|vl",
  "Use LDA instead of STM|lda|ck", FRAME_, "Most iterations|maxiter|n", SEED, "alpha|alpha|n", "Method|method|t", REPLACE])
d("newdocs", "Topics of new documents", ["Model|model|stm*", "Word matrix of the new documents|dtm|dtm*", TOPICVARS, REPLACE])
d("permtest", "Permutation test", ["Treatment variable (0/1)||v*", DTM, "Number of topics|k|n*", "Control variables|controls|vl",
  "Repetitions|reps|n", SEED, "Most iterations|maxiter|n"])
d("rtm", "Relational topic model", [DTM, "Number of topics|k|n*", "Frame of links|links|t*", "Variable: from|from|t", "Variable: to|to|t",
  TOPICVARS, "Frame of suggested links|suggest|frame", "Suggestions per document|top|n", REPLACE],
  ["Most iterations|maxiter|n", "alpha|alpha|n", "eta|eta|n", "Weight of absent links|negatives|n", SEED])
d("nubbi", "Topics of relations", [DTM, "Two variables naming who is involved|entities|vl*", "Number of topics|k|n*", FRAME,
  "Frame of pairs|pairs|frame*", "Topics of pairs|kpair|n", REPLACE], ["Most iterations|maxiter|n", "alpha|alpha|n", "eta|eta|n", "xi|xi|n", SEED])
d("hlda", "Hierarchical topics", [DTM, FRAME, "Depth of the tree|depth|n", "Prefix of new variables|generate|t", "Words per topic|top|n",
  SEED, REPLACE], ["Most iterations|maxiter|n", "alpha|alpha|n", "gamma|gamma|n", "eta|eta|n"])
d("lsa", "Latent semantic analysis", [DTM, "Number of dimensions|dim|n", "Prefix of new variables|generate|t", FRAME_,
  "Weighting|weighting|c:logentropy,count,tfidf", REPLACE])
d("ca", "Correspondence analysis", [DTM, "Number of dimensions|dim|n", "Prefix of new variables|generate|t", FRAME_,
  "Principal coordinates|principal|ck", REPLACE])
d("topics", "Topics from embeddings", [TEXTVAR, "New variable: topic|generate|vn*", "Document vectors (from tx embed)|emb|emb",
  "or a model to make them now|model|t", "Number of topics (empty: found)|k|n", "Smallest topic|minsize|n", FRAME_, "Words per topic|top|n", SEED,
  REPLACE], ["Neighbours|neighbors|n", "Components|components|n", "Check stability with # seeds|stability|n",
  "New variable: closeness to topic|strength|vn", "Longest text in model tokens|maxlength|n", "Longer documents than that|truncation|c:warn,error,allow,split", "Do not use the graphics processor|cpu|ck",
  "More than 100,000 documents|force|ck", "Stopwords|stopwords|c:english,none,german,french,spanish,italian,portuguese,dutch,swedish,norwegian,danish,finnish,russian", "Reduce words to stems|stem|ck",
  "Language of the texts|language|c:english,german,french,spanish,italian,portuguese,dutch,swedish,norwegian,danish,finnish,russian", "Numbers|numbers|c:keep,drop"])
# scale, classify, predict
d("scale", "Place documents on a scale", [DTM, "New variable: position|generate|vn*", "Variable with known positions|reference|v",
  "Standard errors|se|vn", "Rescaled positions|rescaled|vn", "Two documents that fix the direction|direction|t",
  "High end is|high|t", "Low end is|low|t", FRAME_, REPLACE], ["Affinity scaling|affinity|ck", "Smoothing|smooth|n",
  "Most iterations|maxiter|n", "Tolerance|tolerance|n", "Keep the model as|learn|t", "Dimensions|dim|n"])
d("train", "Train a classifier", ["Coded variable||v", DTM, "Name of the classifier|name|t*",
  "Method|method|c:nb,logit,svm,forest,knn,boost", "Cross-validation folds|cv|n", "Variable: cross-validated predictions|cvpredict|vn",
  FRAME_, SEED, REPLACE], ["Weighting|weighting|c:count,prop,binary,log,tfidf,bns", "lambda|lambda|t", "alpha|alpha|n", "Cost (svm)|cost|t",
  "Trees (forest)|trees|n", "Neighbours (knn)|k|t", "Rounds (boost)|rounds|t", "Smoothing (nb)|smooth|t", "Bernoulli (nb)|bernoulli|ck",
  "Priors (nb)|prior|t", "Scale every document to length 1|unit|ck", "Variables tried per split (forest)|mtry|t",
  "Smallest leaf (forest)|leaf|n", "Deepest tree (forest, boost)|maxdepth|n", "Every tree on all documents (forest)|nobootstrap|ck",
  "Distance (knn)|distance|t", "Nearer neighbours count more (knn)|distweight|ck", "Learning rate (boost)|eta|n",
  "Smallest weight in a leaf (boost)|minweight|n", "Seed word file, no coded variable|seedwords|fo"])
d("predict", "Classify new documents", ["New variable||vn*", "Classifier (from tx train)|model|clf*", "Word matrix|dtm|dtm*",
  "New variable: probability|probability|vn", REPLACE])
d("setup", "Download or install a model", ["Model (pick one, or type a name)||c:" + ",".join(m["name"] for m in MODELS), "Download it from Hugging Face|download|ck",
  "Or install a model file (GGUF)|from|fo", "Remove this model|remove|ck", REPLACE], ifin=False,
  notes=["%s: %s; %s; %d MB; %s" % (m["name"], m["task"], m["languages"].split(" (")[0], round(int(m["size"]) / 1e6), m["licence"]) for m in MODELS])
d("embed", "Document vectors (embeddings)", [TEXTVAR, "Model|model|t*", "Name for the vectors|name|t", "Prefix of new variables|generate|t",
  "Longest text in model tokens|maxlength|n", "Longer documents than that|truncation|c:warn,error,allow,split", "Do not use the graphics processor|cpu|ck", REPLACE])
d("classify", "Classify with a model", [TEXTVAR, "Model (installed name or file)|model|t*", "Prefix of new variables|generate|t*",
  "Own categories, each in quotes|categories|t", "Sentence around a category|template|q", "Several categories may apply|multiple|ck",
  "Longest text in model tokens|maxlength|n", "Longer documents than that|truncation|c:warn,error,allow", "Do not use the graphics processor|cpu|ck", REPLACE])
d("explain", "Which words drove a classification", [TEXTVAR, "Model (installed name or file)|model|t*", "Method|method|c:occlusion,lime,shapley",
  "Class to explain (empty: the predicted one)|class|t", "Own categories, each in quotes|categories|t", "Sentence around a category|template|q",
  "Several categories may apply|multiple|ck", "Changed texts (lime) or orders (shapley)|samples|n", SEED, TOP, FRAME_,
  "Longest text in model tokens|maxlength|n", "Do not use the graphics processor|cpu|ck", REPLACE])
d("finetune", "Fine-tune a model on hand codes", ["Coded variable||v*", "Model to start from (name or file)|model|t*", "Save the new model as|saving|fs*",
  "Text variable (empty: as set by tx set)|text|v", "Share held out|validation|n", "Keep groups together|cluster|v",
  "Weight rare classes up|balance|ck", "Variable: learnt from or held out|generate|vn", FRAME_, SEED, REPLACE],
  ["Times through the documents|epochs|n", "Documents per step|batch|n", "Learning rate|lrate|n", "Learning rate of the new layer|headrate|n",
   "Encoder layers to change (empty: all)|layers|n", "Longest text in model tokens|maxlength|n"])
# word vectors and networks
d("vectors", "Word vectors", [TOK, FRAME, "Dimensions|dim|n", "Window|window|n", "Fewest occurrences|mincount|n", "Method|method|t",
  "Name for document vectors|docvectors|t", "Map the words|map|ck", SEED, REPLACE],
  ["Most iterations|maxiter|n", "Negative samples|negative|n", "Learning rate|rate|n", "Sampling of frequent words|sample|n"], ifin=False)
d("similar", "Similar words", ["Word||t*", "Frame of word vectors|vectors|t", "or a word matrix|dtm|dtm", TOP, "Dot product|dot|ck", "Fewest occurrences of a listed word|mincount|n"], ifin=False)
d("compose", "Phrase meaning", ["Words||q*", "Frame of word vectors|vectors|t*", "Method|method|t", "Words to show|top|n",
  "Compare with|with|q", "Choices|choices|t", "One-way similarity|asymmetric|ck", FRAME_, REPLACE], ["Weights|weights|t", "lambda|lambda|n",
  "Activation|activate|n", "k|k|n", "z-score|zscore|n", "Threshold|threshold|n"], ifin=False)
d("analogy", "Analogies", ["File of questions||using*", "Frame of word vectors|vectors|t*", "Variable for the details|detail|t", REPLACE], ifin=False)
d("embedreg", "Regression on word meaning", ["Words||t*", TOK, "Frame of word vectors|vectors|t*", "Covariates|by|vl", "Window|window|n",
  "Fewest occurrences|mincount|n", "Permutations|permutations|n", "Nearest words|nearest|n", FRAME_, REPLACE],
  ["No transformation matrix|notransform|ck", "Confidence level|level|n", SEED,
   "Permute by cluster (empty: document)|cluster|v", "Permute single occurrences|occurrences|ck",
   "Drop levels with fewer than # documents|mindocs|n", "List neighbours only for these variables|nearvars|t",
   "Listed words occur at least # times|nearmin|n", "Cosines for these words instead|compare|t"])
d("network", "Text network", [DTM, FRAME, "Network of words instead of documents|words|ck", "More than the usual limit|force|ck", REPLACE], ifin=False)
d("blockmodel", "Blockmodel of a network", ["Two variables: from and to||vl*", "Number of blocks|k|n*", FRAME, "Undirected|undirected|ck",
  SEED, "Starts|starts|n", "Most iterations|maxiter|n", "alpha|alpha|n", "Prior|prior|t", REPLACE])
d("discourse", "Discourse network", ["Actor|actor|v*", "Concept|concept|v*", FRAME, "Agrees (1) or not (0)|agree|v", "Time|time|v",
  "Network|network|c:congruence,conflict,subtract,affiliation", "Nodes|nodes|c:actors,concepts",
  "Normalize|normalize|c:none,average,jaccard,cosine", "Length of time windows|window|n", REPLACE], ["Step of the window|step|n",
  "Decay over time|decay|n"])
d("discourse_code", "Code statements by hand", [TEXTVAR, "Page to write (.html)|using|fs*", "Actors to offer, separated by ;|actors|t",
  "Concepts to offer, separated by ;|concepts|t", "Coding rules (text file)|codebook|fo", "Variables to show|show|vl", "Name of the coder|coder|t",
  "Frame of suggestions|suggest|t", "Do not open the browser|noopen|ck", REPLACE], help_="tx_discourse")
d("discourse_import", "Read coded statements", ["File the page saved (.csv)|using|fo*", FRAME, "Variables to bring along|keep|vl", REPLACE],
  ifin=False, help_="tx_discourse")
# pictures
PLOT = dict(help_="tx_plot")
d("plot_cloud", "Word cloud", [DTM, "Separately by|by|v", "Words shared by the groups|common|ck", TOP, "Share of words placed vertically|vertical|n",
  "Colours|colors|t", "Smallest and largest size|sizes|t", "Fewest occurrences|mincount|n"], ifin=False, **PLOT)
d("plot_wordtree", "Word tree", ["Word or phrase, in quotes||t*", TOK, "Branches that go|side|c:right,left,both", "Words followed|depth|n", "Branches from each word|branches|n",
    "Least occurrences of a branch|mincount|n", "Read the pattern as a regular expression|regex|ck", "Keep the branches as a frame|frame|t", REPLACE], **PLOT)
d("plot_keyness", "Keyness plot", ["Frame from tx keyness|frame|t*", TOP], ifin=False, **PLOT)
d("plot_zipf", "Zipf plot", [DTM], ifin=False, **PLOT)
d("plot_dispersion", "Where words occur", ["Words, each in quotes||t*", TOK, TOP], **PLOT)
d("plot_scale", "Positions on a scale", ["Variable with the positions||v*", "Labels|label|v*", "Standard errors|se|v", "Confidence level|level|n"], **PLOT)
d("plot_topics", "Topic words", ["Frame of topic words|frame|t*", TOP], ifin=False, **PLOT)
d("plot_effects", "Effects on topics", ["Topics, such as 1 2|topic|t", "Confidence level|level|n"], ifin=False, **PLOT)
TREE = ["Word matrix|dtm|dtm", "or document vectors|emb|emb", "Labels|label|v"]
d("plot_dendrogram", "Dendrogram", TREE + ["Linkage|linkage|t", "Measure|measure|t", "Weighting|weighting|t"], ifin=False, **PLOT)
d("plot_heatmap", "Heat map of similarities", TREE + ["Measure|measure|t", "Weighting|weighting|t"], ifin=False, **PLOT)
d("plot_browser", "Browse topics in a web page", ["Page to write (.html)|using|fs*", "Frame of topic words|frame|t*",
  "Prefix of the topic proportions|theta|t*", "Labels|label|v", "Documents to show|documents|n", REPLACE], ifin=False, **PLOT)
d("plot_searchk", "Plot of numbers of topics", ["Frame from tx searchk|frame|t*"], ifin=False, **PLOT)
d("plot_map", "Map of documents", ["The two coordinates||vl*", "Colour by|over|v", "Labels|label|v"], **PLOT)
d("plot_ca", "Correspondence analysis map", ["Frame from tx ca|frame|t*", "Prefix of the document variables|generate|t", "Labels|label|v", TOP], **PLOT)
d("map", "Map documents", ["Numeric variables to map (or vectors below)||vl", "Document vectors|emb|emb", "Two new variables: x y|generate|t*",
  "Method|method|c:umap,tsne", "Neighbours|neighbors|n", "Perplexity|perplexity|n", "Most iterations|maxiter|n", SEED, REPLACE])
# coding and validation
d("gold_sample", "Draw a sample to code", ["How many documents|n|n*", "New variable: drawn or not|generate|vn*", "Same number from each|by|v", SEED, REPLACE], help_="tx_gold")
d("gold_code", "Code by hand", [TEXTVAR, "Page to write (.html)|using|fs*", "Codes, such as yes no unclear|categories|t*", "Coding rules (text file)|codebook|fo",
  "Variables to show|show|vl", "Name of the coder|coder|t", "Do not open the browser|noopen|ck", "Mark passages, not whole texts|passages|ck", REPLACE], help_="tx_gold")
d("gold_import", "Read the codes", ["File the page saved (.csv)|using|fo*", "New variable for the codes|generate|vn", "Or, for passages, a new frame|frame|t", REPLACE], ifin=False, help_="tx_gold")
d("gold_words", "Passages, word by word", ["Frames of passages, one per coder||t*", "New frame|frame|t*", REPLACE], ifin=False, help_="tx_gold")
LLM = ["Provider|provider|c:ollama,anthropic,openai,huggingface*", "Model|model|t*", "Codebook (text file)|codebook|fo*"]
LLM_MORE = ["Keep every answer in this file|cache|fs", "Send nothing, only report|dryrun|ck", "File with the API key|keyfile|fo",
  "Environment variable with the key|keyenv|t", "Other server address|baseurl|t", "Effort|effort|t", "Longest answer in tokens|maxtokens|n",
  "Requests at once|parallel|n", "Retries|retries|n", "Seconds to wait|timeout|n", "No fallback model|nofallback|ck",
  "Tokens ollama may read|contextlength|n"]
d("llm_code", "Code with a language model", [TEXTVAR] + LLM + ["Codes the model may give|categories|t*", "New variable|generate|vn*", REPLACE], LLM_MORE, help_="tx_llm")
d("llm_extract", "Extract information with a model", [TEXTVAR] + LLM + ["Fields, such as actor year(number)|fields|t*", "Prefix of new variables|generate|t",
  "Any number of records per document|many|ck", "Frame for the records|frame|frame", REPLACE], LLM_MORE, help_="tx_llm")
d("validate", "Compare machine and hand codes", ["Machine codes, then hand codes||vl*", "Sampling probability|probability|v", "Scores, not categories|continuous|ck"])
REG = ["Model, outcome and regressors, such as regress yhat x1||t*", "Hand-coded outcome|gold|v*", "Drawn for coding (1/0)|sample|v",
       "Sampling probability|probability|v", "Clusters, such as the speaker|cluster|v", "No constant|noconstant|ck", "Confidence level|level|n", "No comparison|nocompare|ck"]
d("ppi", "Regression with machine codes (PPI)", REG[:4] + ["Weight on the machine codes|lambda|n"] + REG[4:])
d("dsl", "Regression with machine codes (DSL)", REG)
# stored objects
d("dir", "List stored objects", [], ifin=False)
d("describe", "Describe an object", ["Name of the object||t*"], ifin=False)
d("drop", "Drop objects", ["Names, or _all||t*"], ifin=False)
d("save", "Save objects to a file", ["File (.txdta)||fs*", "Objects (empty: all)|objects|t", "Also the data in memory|data|ck", REPLACE], ifin=False)
d("use", "Use saved objects", ["File (.txdta)||fo*", "Replace objects with the same name|replace|ck", "Replace the data in memory|clear|ck"], ifin=False)
d("install", "Install or update tx", ["From (empty: where tx came from)|from|q", "Languages, or all|languages|t", "Do not add the menu|nomenu|ck"], ifin=False)

MENU = [
    ("Load and prepare", ["webuse", "import", "gleanly", "set", "reshape", "token", "dtm", "export", "language", "spell", "normalize", "exercise"]),
    ("Describe", ["view", "freq", "kwic", "find", "keyness", "collocations", "stats", "summarize", "coherence"]),
    ("Dictionaries and similarity", ["dict", "dictlearn", "sentiment", "sim", "strdist", "reuse", "dup", "assoc"]),
    ("Language analysis", ["annotate", "geocode", "tagger_train", "tagger_test"]),
    ("Topic models", ["lda", "stm", "effect", "searchk", "newdocs", "permtest", "rtm", "nubbi", "hlda", "lsa", "ca", "topics"]),
    ("Scale, classify, predict", ["scale", "train", "predict", "setup", "embed", "classify", "explain", "finetune"]),
    ("Word vectors", ["vectors", "similar", "compose", "analogy", "embedreg"]),
    ("Networks", ["network", "blockmodel", "discourse", "discourse_code", "discourse_import"]),
    ("Pictures", ["plot_cloud", "plot_wordtree", "plot_keyness", "plot_zipf", "plot_dispersion", "plot_scale", "plot_topics", "plot_effects", "plot_dendrogram",
                  "plot_heatmap", "plot_browser", "plot_searchk", "plot_map", "plot_ca", "map"]),
    ("Coding and validation", ["gold_sample", "gold_code", "gold_import", "gold_words", "llm_code", "llm_extract", "validate", "ppi", "dsl"]),
    ("Stored objects", ["dir", "describe", "drop", "save", "use", "install"]),
]
OBJECTS = {"dtm": "dtms", "tok": "toks", "emb": "embs", "stm": "stms", "clf": "clfs"}
ROW, PERTAB = 26, 14
# a compound quote, as the dialog language writes it
CQ, CQE = '`"""\'', '`"""\''


def parse(spec):
    label, option, kind = spec.split("|")
    need = kind.endswith("*")
    return label, option, kind.rstrip("*"), need


def quote(s):
    return '"' + s + '"'


def dialog(x):
    fields = [parse(f) for f in x["fields"]]
    more = [parse(f) for f in x["more"]]
    tabs = []
    for group, title in ((fields, "Main"), (more, "Options")):
        for i in range(0, len(group), PERTAB):
            tabs.append((title if i == 0 else title + " (more)", group[i:i + PERTAB]))
    if not tabs:
        tabs = [("Main", [])]
    rows = max([len(t[1]) for t in tabs] + [3])
    lists, controls, output = [], [], []
    body = []
    for n, (title, group) in enumerate(tabs):
        tab = "main" if n == 0 else "t%d" % n
        head = 'DIALOG %s, %s' % (tab, ('title(%s) tabtitle(%s)' % (quote(x["command"] + " - " + x["label"]), quote(title))) if n == 0
                                   else 'tabtitle(%s)' % quote(title))
        body += [head, "BEGIN"]
        if not group:
            body.append('  TEXT tx_none 20 20 540 ., label("Nothing to fill in: press OK.")')
        for i, (label, option, kind, need) in enumerate(group):
            y = 14 + i * ROW
            k = "%d_%d" % (n, i)
            label_ = label + (" *" if need else "")
            opt = " option(%s)" % option if option else ""
            if kind == "ck":
                body.append('  CHECKBOX ck_%s 270 %d 310 ., label(%s)%s' % (k, y, quote(label), opt))
                controls.append((tab + ".ck_" + k, option, kind, need, label))
                continue
            body.append('  TEXT tx_%s 20 %d 245 ., label(%s)' % (k, y + 3, quote(label_)))
            if kind == "v":
                name, line = "vn_" + k, 'VARNAME vn_%s 270 %d 310 ., %s' % (k, y, "label(%s)%s" % (quote(label), opt))
            elif kind == "vl":
                name, line = "vl_" + k, 'VARLIST vl_%s 270 %d 310 ., %s' % (k, y, "label(%s)%s" % (quote(label), opt))
            elif kind.startswith("c:"):
                lst = "list_" + k
                lists.append((lst, kind[2:].split(",")))
                name, line = "cb_" + k, 'COMBOBOX cb_%s 270 %d 310 ., dropdown contents(%s)%s' % (k, y, lst, opt)
            elif kind in OBJECTS:
                name, line = "cb_" + k, 'COMBOBOX cb_%s 270 %d 310 ., dropdown contents(%s)%s' % (k, y, OBJECTS[kind], opt)
            elif kind in ("fo", "fs", "dir", "using"):
                extra = {"fs": " save", "dir": " directory"}.get(kind, "")
                button = "Save as..." if kind == "fs" else "Browse..."
                name, line = "fi_" + k, 'FILE fi_%s 270 %d 310 ., label(%s)%s%s' % (k, y, quote(button), extra, opt)
            else:
                name, line = "ed_" + k, 'EDIT ed_%s 270 %d 310 .%s' % (k, y, "," + opt if opt else "")
            body.append("  " + line)
            controls.append((tab + "." + name, option, kind, need, label))
        if n == 0:
            for j, note in enumerate(x["notes"]):
                body.append('  TEXT tx_note%d 20 %d 560 ., label(%s)' % (j, 17 + (len(group) + j) * ROW, quote(note)))
        body.append("END")
        body.append("")
    if x["ifin"]:
        body += ['DIALOG cond, tabtitle("if/in")', "BEGIN",
                 '  TEXT tx_if 20 20 540 ., label("if: keep observations for which this holds")', "  EDIT ed_if 20 44 540 .",
                 '  TEXT tx_in 20 84 540 ., label("in: a range of observations, such as 1/100")', "  EDIT ed_in 20 108 200 .", "END", ""]
    height = max(max(rows, len(tabs[0][1]) + len(x["notes"])) * ROW + 40, 170)
    out = ["// %s - %s (written by tools/make_dialogs.py: change that file)" % (x["name"], x["label"]), "VERSION 17", "INCLUDE _std_small",
           'HELP hlp1, view("help %s")' % x["help"], 'OK ok1, label("OK")', 'CANCEL can1, label("Cancel")', 'SUBMIT sub1, label("Submit")',
           "RESET res1", "POSITION . . 600 %d" % height, ""]
    objects = sorted({OBJECTS[c[2]] for c in controls if c[2] in OBJECTS})
    if objects:
        out += ["SCRIPT PREINIT", "BEGIN", "  program initialize", "END", ""]
    out += body
    for lst, values in lists:
        out += ["LIST %s" % lst, "BEGIN"] + ['  ""'] + ["  %s" % v for v in values] + ["END", ""]
    for lst in objects:
        out += ["LIST %s" % lst, "BEGIN", '  ""', "END", ""]
    if objects:
        out += ["PROGRAM initialize", "BEGIN", '  put "_tx_dialog tx_%s"' % x["name"], "  stata hidden immediate", "END", ""]

    # what goes before the comma, then the options
    before = [c for c in controls if not c[1]]
    using = [c for c in controls if c[1] == "using"]
    options = [c for c in controls if c[1] and c[1] != "using"]
    run = ["PROGRAM command", "BEGIN"]
    for obj, _, kind, need, label in controls:
        if need:
            run.append("  require " + obj)
    command = x["command"]
    run.append('  put "%s"' % command)
    for obj, _, kind, _, _ in before:
        run.append("  if !%s.iseq(\"\") {" % obj)
        run.append('    put " "')
        if kind in ("fo", "fs", "dir"):
            run.append("    put /smartquote " + obj)
        elif kind == "q":
            run += ["    put " + CQ, "    put " + obj, "    put " + CQE]
        elif kind == "using":
            run.append('    put "using "')
            run.append("    put /smartquote %s" % obj)
        else:
            run.append("    put " + obj)
        run.append("  }")
    for obj, _, kind, _, _ in using:
        run.append("  if !%s.iseq(\"\") {" % obj)
        run.append('    put " using "')
        run.append("    put /smartquote %s" % obj)
        run.append("  }")
    if x["ifin"]:
        run += ['  if !cond.ed_if.iseq("") {', '    put " if "', "    put cond.ed_if", "  }",
                '  if !cond.ed_in.iseq("") {', '    put " in "', "    put cond.ed_in", "  }"]
    if options:
        run.append("  beginoptions")
        for obj, _, kind, _, _ in options:
            if kind == "ck":
                run.append("    option " + obj)
            elif kind in ("fo", "fs", "dir", "q"):
                run.append("    optionarg /quoted " + obj)
            else:
                run.append("    optionarg " + obj)
        run.append("  endoptions")
    run += ["END", ""]
    return "\n".join(out + run)


def collect_dialog():
    """tx gleanly: a source, what to get, and a few options."""
    sources = ("bluesky,mastodon,hackernews,lemmy,youtube,github,stackexchange,wikipedia,steam,bundestag,hansard,riksdag,"
               "manifold,europarl,congress,canada,austria,switzerland,norway,finland,parlamint,regulations,federalregister,ungd,"
               "manifesto,centralbanks,petitions,gdelt,rss,openalex,crossref,arxiv,pubmed,discourse,podcast,sec,courtlistener").split(",")
    what = ("search,latest,account,thread,hashtag,public,home,frontpage,community,repository,history,product,movie,tv,sitting,party,"
            "folder,feed,company,followers,following,reposters,likers").split(",")
    out = ["// gleanly - collect texts (written by tools/make_dialogs.py: change that file)", "VERSION 17", "INCLUDE _std_small",
           'HELP hlp1, view("help tx_gleanly")', 'OK ok1, label("OK")', 'CANCEL can1, label("Cancel")', 'SUBMIT sub1, label("Submit")',
           "RESET res1", "POSITION . . 600 330", "",
           'DIALOG main, title("tx gleanly - Collect texts from the web")', "BEGIN",
           '  TEXT tx_s 20 17 245 ., label("Source *")', "  COMBOBOX cb_s 270 14 310 ., dropdownlist contents(sources)",
           '  TEXT tx_w 20 43 245 ., label("What to get *")', "  COMBOBOX cb_w 270 40 310 ., dropdownlist contents(what)",
           '  TEXT tx_v 20 69 245 ., label("Name, words or link (if needed)")', "  EDIT ed_v 270 66 310 .",
           '  TEXT tx_l 20 95 245 ., label("At most this many")', "  EDIT ed_l 270 92 310 ., option(limit)",
           '  TEXT tx_a 20 121 245 ., label("From day, such as 2026-03-01")', "  EDIT ed_a 270 118 310 ., option(since)",
           '  TEXT tx_b 20 147 245 ., label("Until day")', "  EDIT ed_b 270 144 310 ., option(until)",
           '  TEXT tx_h 20 173 245 ., label("Server (Mastodon, Lemmy, Discourse)")', "  EDIT ed_h 270 170 310 ., option(server)",
           '  CHECKBOX ck_p 270 196 310 ., label("Hide account names") option(pseudonymize)',
           '  CHECKBOX ck_c 270 222 310 ., label("Replace the data in memory") option(clear)',
           '  CHECKBOX ck_ap 270 248 310 ., label("Add to the data in memory") option(append)', "END", "",
           "LIST sources", "BEGIN"] + ["  " + s for s in sources] + ["END", "", "LIST what", "BEGIN"] + ["  " + s for s in what] + ["END", "",
           "PROGRAM command", "BEGIN", "  require main.cb_s", "  require main.cb_w", '  put "tx gleanly "', "  put main.cb_s",
           "  beginoptions", "    put \" \"", "    put main.cb_w", '    if !main.ed_v.iseq("") {', '      put "("', "      put main.ed_v", '      put ")"',
           "    }", "    optionarg main.ed_l", "    optionarg main.ed_a", "    optionarg main.ed_b", "    optionarg main.ed_h",
           "    option main.ck_p", "    option main.ck_c", "    option main.ck_ap", "  endoptions", "END", ""]
    return "\n".join(out)


def menu():
    names = {x["name"]: x["label"] for x in D}
    names["gleanly"] = "Collect texts from the web"
    lines = HEAD.split("\n")
    for n, (title, entries) in enumerate(MENU):
        lines.append('    window menu append submenu "Text analysis" "%s"' % title)
        for e in entries:
            lines.append('    window menu append item "%s" "%s" "db tx_%s"' % (title, names[e], e))
    return "\n".join(lines) + TAIL


HEAD = r'''*! version 0.9.0
* Adds User > Text analysis to Stata's menu (written by tools/make_dialogs.py: change that file).
program define tx_menu
    version 17.0
    syntax [, PERManently REPLACE]
    if "`permanently'" != "" _tx_menu_profile
    if "$TX_MENU" != "" & "`replace'" == "" {
        display as text "the menu is there already: User > Text analysis"
        exit
    }
    capture window menu append submenu "stUser" "Text analysis"
    if _rc {
        display as text "menus are only in the windowed Stata: nothing added here"
        exit
    }'''

TAIL = r'''
    window menu append separator "Text analysis"
    window menu append item "Text analysis" "Getting started" "help txstart"
    window menu append item "Text analysis" "All commands" "help txtopical"
    window menu refresh
    global TX_MENU "1"
    display as text "added: User > Text analysis"
end

* the line that adds the menu at every start of Stata. Stata runs only the first profile.do it finds, so the line goes
* into the one there is (whatever is in it stays); only without any is one made, in the PERSONAL folder.
* The global TX_PROFILE names the file instead, for tests.
program _tx_menu_profile
    local line "capture noisily tx menu"
    local file `"$TX_PROFILE"'
    if `"`file'"' == "" {
        local home : environment HOME
        if c(os) == "Windows" local home : environment USERPROFILE
        foreach dir in `"`c(sysdir_stata)'"' `"`home'/Documents/Stata/"' `"`c(sysdir_site)'"' `"`c(sysdir_personal)'"' `"`c(sysdir_plus)'"' {
            capture confirm file `"`dir'profile.do"'
            if !_rc & `"`file'"' == "" local file `"`dir'profile.do"'
        }
        if `"`file'"' == "" {
            capture mkdir `"`c(sysdir_personal)'"'
            local file `"`c(sysdir_personal)'profile.do"'
        }
    }
    local found 0
    capture confirm file `"`file'"'
    local new = _rc != 0
    if !`new' mata: st_local("found", strofreal(anyof(strtrim(cat(st_local("file"))), st_local("line"))))
    if `found' {
        display as text "the menu is already added at every start, by " as result `"`file'"'
        exit
    }
    tempname fh
    capture file open `fh' using `"`file'"', write text append
    if _rc {
        display as error `"cannot write to `file': add the line {bf:`line'} to it yourself"'
        exit
    }
    file write `fh' _n "`line'" _n
    file close `fh'
    if `new' display as text "made " as result `"`file'"' as text " with the line " as result "`line'"
    else display as text "added the line " as result "`line'" as text " at the end of " as result `"`file'"'
    display as text "so the menu is there at every start of Stata; delete the line to stop"
end
'''


def main():
    files = {"tx_%s.dlg" % x["name"]: dialog(x) for x in D}
    files["tx_gleanly.dlg"] = collect_dialog()
    files["tx_menu.ado"] = menu()
    for name, text in files.items():
        open(os.path.join(ADO, name), "w", encoding="utf-8").write(text)
    listed = [e for _, entries in MENU for e in entries]
    assert sorted(listed) == sorted([x["name"] for x in D] + ["gleanly"]), set(listed) ^ set([x["name"] for x in D] + ["gleanly"])
    print(len(files) - 1, "dialogs")


if __name__ == "__main__":
    main()
