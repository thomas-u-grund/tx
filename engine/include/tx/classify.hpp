#pragma once
// Learning a category of documents from their words.
//   nb      naive Bayes, multinomial or Bernoulli (as quanteda.textmodels::textmodel_nb)
//   logit   logistic regression, minimising the summed log loss + lambda/2 |w|^2; the intercept is not penalised
//           (glmnet with alpha 0, standardize FALSE and lambda/n)
//   svm     linear support vector machine, 1/2 (|w|^2 + b^2) + cost * sum max(0, 1 - y f)^2, one class against the
//           rest (LIBLINEAR's L2-regularised L2-loss, bias 1)
//   forest  random forest (Breiman 2001): bootstrap samples, gini splits among mtry words drawn at each node
#include <cstddef>
#include <cstdint>
#include <functional>
#include <string>
#include <vector>

#include "tx/topicmodel.hpp"

namespace tx::classify {

using Corpus = tx::stm::Corpus;
using Cancel = std::function<bool()>;
struct Stopped {};

enum class Method { nb, logit, svm, forest, knn, boost, seeded };
// How counts become features. bns: present or not, times the bi-normal separation of the word (Forman 2003).
enum class Weight { count, prop, binary, logcount, tfidf, bns };
enum class Prior { uniform, docfreq, termfreq };

struct Options {
    Method method = Method::nb;
    Weight weight = Weight::count;
    bool unit = false;  // scale each document to length 1
    Prior prior = Prior::uniform;
    bool bernoulli = false;
    double tune = 1;  // nb: smoothing; logit: lambda; svm: cost; forest: words tried at a node (0: square root);
                      // knn: neighbours; boost: rounds
    double alpha = 0;                      // logit: share of the penalty on absolute values (elastic net)
    bool euclidean = false, near = false;  // knn: distance; weigh votes by nearness
    double eta = 0.3, minweight = 1, shrink = 1;  // boost: step, least hessian in a leaf, L2 on leaf values
    std::size_t trees = 500, leaf = 1, depth = 0;  // forest; depth 0: no limit
    bool bootstrap = true;
    std::uint64_t seed = 1;
    unsigned threads = 1;
};

struct Node {
    std::int32_t word = -1;  // -1: a leaf
    double threshold = 0;    // go left when the feature is <= threshold
    std::int32_t left = 0, right = 0, label = 0;
};

struct Model {
    Options options;
    std::size_t classes = 0, terms = 0;
    std::vector<double> scale;            // per word: idf or bns
    std::vector<double> weight, offset;   // linear: rows x terms and rows; nb: classes x terms and classes
    std::vector<double> absent;           // bernoulli nb: log(1 - p), classes x terms
    std::vector<std::vector<Node>> forest;
    std::vector<double> importance;       // forest: fall in gini impurity by word; boost: total gain
    // knn: the features and classes of the documents learnt from. (boost keeps its trees in forest, the value of a
    // leaf in Node::threshold.)
    std::vector<std::uint64_t> first;
    std::vector<std::uint32_t> col, label;
    std::vector<double> value;
    double oob = 0;                       // forest: out-of-bag accuracy, NaN without bootstrap
};

struct Prediction {
    std::vector<std::uint32_t> label;
    std::vector<double> score;  // docs x classes: probabilities; svm: decision values
};

// y[d] in [0, classes).
Model train(const Corpus& c, const std::vector<std::uint32_t>& y, std::size_t classes, const Options& options,
            const Cancel& cancel);
// Semi-supervised classification from seed words (Watanabe 2018, newsmap; MIT licence): has[d * classes + a] says that
// document d holds a seed word of class a; a document may have several classes. A word's weight for a class is the log
// of its share among the words of those documents over its share among the rest, after adding smooth to the counts. A
// document scores the mean weight of its words.
Model train_seeded(const Corpus& c, const std::vector<char>& has, std::size_t classes, double smooth);
// The words of c are those of the model (same numbering).
Prediction predict(const Model& m, const Corpus& c);

// Cross-validation: each document is predicted by a model that did not see it. Folds are drawn within classes.
std::vector<std::uint32_t> folds(const std::vector<std::uint32_t>& y, std::size_t classes, std::size_t k,
                                 std::uint64_t seed);
std::vector<std::uint32_t> cross_validate(const Corpus& c, const std::vector<std::uint32_t>& y, std::size_t classes,
                                          const std::vector<std::uint32_t>& fold, const Options& options,
                                          const Cancel& cancel);

struct Quality {
    double accuracy = 0, macro_f1 = 0;
};
Quality quality(const std::vector<std::uint32_t>& truth, const std::vector<std::uint32_t>& guess, std::size_t classes);

// A model with what is needed to use it on other documents.
struct Saved {
    Model model;
    std::vector<std::string> words, classes, labels;  // classes: the values as text; labels: value labels or empty
    std::string options;                              // of the dtm
    bool numeric = true;                              // whether the classes are numbers
};
void save(const Saved& s, const std::string& path);
Saved load(const std::string& path);

}  // namespace tx::classify
