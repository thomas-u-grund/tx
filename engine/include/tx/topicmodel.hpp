// Word-count topic models.
//
// The structural topic model follows the R package stm 1.3 (Roberts, Stewart and Tingley; MIT licence, see
// ado/tx_thirdparty.txt): spectral start (Arora and others 2013; the recovery step solved exactly, as stm with
// recoverEG = FALSE), variational EM with a Laplace approximation for
// each document, and a variational regression with a half-Cauchy prior for prevalence covariates.
// LDA is variational EM as in Blei, Ng and Jordan (2003), with the symmetric alpha estimated, from the same start.
#pragma once
#include <cstdint>
#include <functional>
#include <string>
#include <vector>

#include "tx/corpus.hpp"

namespace tx {
namespace stm {

// Matrices are by row.
struct Corpus {
    std::size_t terms = 0;
    std::vector<std::uint64_t> first{0};  // words of document d are [first[d], first[d+1])
    std::vector<std::uint32_t> term;
    std::vector<double> count;
    std::size_t docs() const { return first.size() - 1; }
};

struct Options {
    bool lda = false;
    double alpha = 0;  // LDA: hold alpha at this value; 0 estimates it
    std::size_t k = 10, max_iterations = 0;  // 0: 500 (stm) or 1000 (LDA), as the R packages
    double tolerance = 0;                    // 0: 1e-5 (stm) or 1e-4 (LDA)
    unsigned threads = 1;
    // stm with a content covariate: each document's group, from 0; empty for none. The words of a topic then differ
    // by group: stm's default lasso, or its kappa.prior = "Jeffreys".
    std::vector<std::uint32_t> group;
    bool jeffreys = false;
    // stm's other settings: gamma.prior = "L1" (a lasso on the prevalence coefficients in place of the pooled prior),
    // sigma.prior (0 to 1: how far the covariance is pulled towards its diagonal), and init.type "LDA" or "Random"
    // in place of the spectral start (init 1 or 2), which use seed.
    bool gamma_l1 = false;
    double sigma_prior = 0;
    int init = 0;
    std::uint64_t seed = 1;
};

using Cancel = std::function<bool()>;
struct Stopped {};

struct Model {
    std::size_t k = 0, iterations = 0;
    bool converged = false;
    double bound = 0, alpha = 0;  // alpha: LDA
    std::vector<double> beta;     // k x terms, probabilities
    std::vector<double> theta;    // docs x k
    std::vector<double> eta, mu;  // stm: docs x (k-1), the documents and their priors
    std::vector<double> sigma;    // stm: (k-1) x (k-1)
    std::vector<double> prior;    // LDA, for new documents: alpha by topic; empty: all alpha
    // with a content covariate: the words by group, groups x k x terms; beta then is their mean over documents
    std::vector<double> content;
};

// The starting topics: k x terms.
std::vector<double> spectral(const Corpus& c, std::size_t k, unsigned threads, const Cancel& cancel);

// x: docs x p design without the intercept; p = 0 for no covariates.
Model fit(const Corpus& c, const std::vector<double>& x, std::size_t p, const Options& options, const Cancel& cancel);

struct Words {
    std::vector<std::vector<std::uint32_t>> prob, frex, lift, score;  // by topic, best first
    std::vector<double> coherence, exclusivity;                       // by topic, over 10 words
};
Words describe(const Corpus& c, const Model& m, std::size_t top);

// Removes half of the words of a tenth of the documents and returns them, to be scored after fitting.
struct Heldout {
    std::vector<std::size_t> doc;
    Corpus words;
};
Heldout hold_out(Corpus& c, std::uint64_t seed);
double heldout_likelihood(const Heldout& h, const Model& m, const std::vector<std::uint32_t>& group = {});

// Regression of topic proportions on x, carrying the uncertainty about the proportions (method of composition,
// as stm's estimateEffect with global uncertainty). x: docs x p, including any intercept, of full rank.
struct Effects {
    std::vector<double> b;  // topics x p
    std::vector<double> v;  // (topics p) x (topics p)
};
Effects effects(const Model& m, const std::vector<std::size_t>& docs, const std::vector<double>& x, std::size_t p,
                const std::vector<std::size_t>& topics, std::size_t draws, std::uint64_t seed, const Cancel& cancel);

// Topic proportions of documents the model did not learn from, on the model's words. prior: for the structural model
// the mean of the documents' prior means (stm's fitNewDocuments with the average prior), k-1 values; else empty, and
// the symmetric Dirichlet alpha of the model is used (variational inference as for LDA).
std::vector<double> infer(const Corpus& c, const Model& m, const std::vector<double>& prior, unsigned threads,
                          const Cancel& cancel);

// LDA by collapsed Gibbs sampling (Griffiths and Steyvers 2004), with the Dirichlet parameters re-estimated as it
// goes (Minka's fixed point, as in MALLET). With a response, supervised LDA (Blei and McAuliffe 2007): the topic of
// each word also has to explain the document's outcome, a linear function of its topic shares.
struct GibbsOptions {
    std::size_t k = 10, iterations = 1000, burnin = 200, interval = 10;  // interval: how often alpha and eta change
    double alpha = 0, eta = 0.01;  // alpha: the start, 0: 50/k
    bool optimise = true;
    std::uint64_t seed = 1;
    // Guided topics: seeds[j] are the words that define topic j; topics without (at the end) are free. With keyword,
    // the keyword-assisted model of Eshima, Imai and Sasaki (2024); else seeded LDA (Lu and others 2011), which
    // gives every seed word weight x (all tokens) extra counts in its topic.
    std::vector<std::vector<std::uint32_t>> seeds;
    bool keyword = false;
    double weight = 0.01;
    // Covariates of the documents (docs x p, without a constant). With them the prior of a document's topics is
    // exp(x' lambda), the Dirichlet-multinomial regression of Mimno and McCallum (2008), in place of one alpha.
    std::vector<double> x;
    std::size_t p = 0;
    // Sequential LDA (Du and others 2010; Watanabe and Baturo 2023): where follows[d], document d continues the one
    // before, whose topic counts, times gamma, are added to its prior. Empty: none.
    std::vector<char> follows;
    double gamma = 0.5;
    // The dynamic keyword model (Eshima and others 2024): time[d] is the period of document d, numbered from 0 in
    // order, and periods pass through states latent states, one after the other (Chib 1998), each with its own alpha.
    std::vector<std::uint32_t> time;
    std::size_t states = 0;
};
struct Gibbs {
    Model model;
    std::vector<double> alpha;  // one per topic
    double eta = 0;
    std::vector<double> coefficient;  // of the response, one per topic; empty without
    double residual = 0;              // variance
    std::vector<double> fitted;       // per document
    std::vector<double> keyword_share;  // keyword model: how much of each topic comes from its keywords
    std::vector<double> prevalence;     // with covariates: lambda, k x (p + 1), the constant first
    std::vector<std::uint32_t> state;   // dynamic model: the state of each period
    std::vector<double> state_alpha;    // states x k
    std::vector<double> share;          // biterm model: the share of each topic in the corpus
};
Gibbs gibbs(const Corpus& c, const std::vector<double>& response, const GibbsOptions& options, const Cancel& cancel);

// The biterm topic model (Yan and others 2013), for short texts: a topic belongs to a pair of words of one document,
// drawn over the whole corpus. Here a biterm is any two words of a document. theta: the topics of a document's biterms
// averaged (of its word, for a document of one word). alpha 0: 50/k.
Gibbs biterm(const Corpus& c, const GibbsOptions& options, const Cancel& cancel);
// The topics of documents under a biterm model: beta k x terms, share the k topics' shares in the corpus.
std::vector<double> biterm_proportions(const Corpus& c, const std::vector<double>& beta, const std::vector<double>& share);

}  // namespace stm
}  // namespace tx
