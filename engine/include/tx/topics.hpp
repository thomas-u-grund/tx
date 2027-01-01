// Topics from document embeddings, after BERTopic (Grootendorst 2022): reduce the vectors with UMAP
// (McInnes and others 2018), cluster them with HDBSCAN (Campello and others 2013), and describe each cluster
// by class-based TF-IDF. With a number of topics given, spherical k-means on the vectors instead.
#pragma once
#include <cstdint>
#include <functional>
#include <string>
#include <vector>

#include "tx/corpus.hpp"

namespace tx {
namespace topics {

// n points of dim coordinates, by point.
struct Points {
    std::size_t n = 0, dim = 0;
    std::vector<float> value;
};

struct Options {
    std::size_t k = 0;           // 0: HDBSCAN finds the number; otherwise k-means with k topics
    std::size_t min_size = 10;   // smallest HDBSCAN cluster, and its min_samples
    std::size_t neighbors = 15;  // UMAP
    std::size_t components = 5;  // UMAP
    std::uint64_t seed = 1;
    unsigned threads = 1;
};

// Asked now and then from the calling thread; true stops the work with a Stopped exception.
using Cancel = std::function<bool()>;
struct Stopped {};

struct Neighbours {
    std::size_t k = 0;  // per point, not counting itself
    std::vector<std::uint32_t> index;
    std::vector<float> distance;  // cosine distance, ascending
};

Neighbours nearest_neighbours(const Points& x, std::size_t k, unsigned threads, const Cancel& cancel);
// Nearly the k nearest, by random projection trees and neighbour descent (Dong and others 2011) with the settings of
// pynndescent. The same result for any number of threads.
Neighbours approximate_neighbours(const Points& x, std::size_t k, std::uint64_t seed, unsigned threads,
                                  const Cancel& cancel);
// What fit() gives to UMAP: exact below approximate_from documents, approximate from there on, as umap-learn does.
constexpr std::size_t approximate_from = 4096;
Neighbours umap_neighbours(const Points& x, const Options& options, std::uint64_t seed, const Cancel& cancel);
Points umap(const Points& x, const Neighbours& graph, const Options& options, const Cancel& cancel);
// Cluster of each point from 0, or -1 for points in no cluster.
std::vector<int> hdbscan(const Points& x, std::size_t min_size, unsigned threads, const Cancel& cancel);
std::vector<int> kmeans(const Points& x, std::size_t k, std::uint64_t seed, const Cancel& cancel);

struct Result {
    std::vector<int> topic;        // from 0, numbered by size; -1: no topic
    std::vector<double> strength;  // cosine to the centre of the topic; NaN without one
    std::vector<std::size_t> size;
    double stability = 0;  // mean adjusted Rand index of repeated runs with other seeds
};

// x: unit vectors. repeats: further runs for the stability figure (0: none, stability is NaN).
Result fit(const Points& x, const Options& options, std::size_t repeats, const Cancel& cancel);

struct Keyword {
    std::string term;
    double score;
};

// The top words of each topic. Row d of m belongs to topic[d]; documents without a topic count towards the word
// totals as one more class, as in BERTopic.
std::vector<std::vector<Keyword>> keywords(const Dtm& m, const std::vector<int>& topic, std::size_t topics,
                                           std::size_t top);

// Agreement of two groupings of the same items: 1 identical, about 0 unrelated.
double adjusted_rand(const std::vector<int>& a, const std::vector<int>& b);

}  // namespace topics
}  // namespace tx
