#include "tx/topics.hpp"

#include <algorithm>
#include <cmath>
#include <limits>
#include <map>
#include <numeric>
#include <stdexcept>
#include <system_error>
#include <thread>

namespace tx {
namespace topics {
namespace {

// Small, seeded and the same on every platform, unlike the distributions of <random>.
struct Random {
    std::uint64_t state;
    std::uint64_t next() {
        state += 0x9E3779B97F4A7C15ULL;
        std::uint64_t z = state;
        z = (z ^ (z >> 30)) * 0xBF58476D1CE4E5B9ULL;
        z = (z ^ (z >> 27)) * 0x94D049BB133111EBULL;
        return z ^ (z >> 31);
    }
    double uniform() { return static_cast<double>(next() >> 11) * 0x1.0p-53; }
    std::size_t below(std::size_t n) { return static_cast<std::size_t>(uniform() * static_cast<double>(n)); }
};

void check(const Cancel& cancel) {
    if (cancel && cancel()) throw Stopped();
}

float dot(const float* a, const float* b, std::size_t dim) {
    float sum[8] = {0};
    std::size_t k = 0;
    for (; k + 8 <= dim; k += 8)
        for (std::size_t j = 0; j < 8; ++j) sum[j] += a[k + j] * b[k + j];
    for (; k < dim; ++k) sum[0] += a[k] * b[k];
    return sum[0] + sum[1] + sum[2] + sum[3] + sum[4] + sum[5] + sum[6] + sum[7];
}

// work(from, to) over [0, n) in several threads, in blocks so the caller can cancel between them.
template <class Work>
void parallel(std::size_t n, unsigned threads, const Cancel& cancel, Work work) {
    const std::size_t block = std::max<std::size_t>(256, 64 * threads);
    for (std::size_t from = 0; from < n; from += block) {
        check(cancel);
        const std::size_t to = std::min(n, from + block), size = to - from;
        const std::size_t parts = std::max<std::size_t>(1, std::min<std::size_t>(threads, size / 16 + 1));
        std::vector<std::thread> workers;
        std::size_t started = 1;
        try {
            workers.reserve(parts);
            for (; started < parts; ++started)
                workers.emplace_back(work, from + size * started / parts, from + size * (started + 1) / parts);
        } catch (const std::system_error&) {
        }
        work(from, from + size / parts);
        for (std::size_t p = started; p < parts; ++p) work(from + size * p / parts, from + size * (p + 1) / parts);
        for (auto& w : workers) w.join();
    }
}

}  // namespace

Neighbours nearest_neighbours(const Points& x, std::size_t k, unsigned threads, const Cancel& cancel) {
    Neighbours out;
    out.k = std::min(k, x.n ? x.n - 1 : 0);
    out.index.resize(x.n * out.k);
    out.distance.resize(x.n * out.k);
    if (!out.k) return out;
    parallel(x.n, threads, cancel, [&](std::size_t from, std::size_t to) {
        // a heap of the best so far, farthest on top; no allocation inside the loop
        std::vector<std::pair<float, std::uint32_t>> best(out.k);
        for (std::size_t i = from; i < to; ++i) {
            std::size_t filled = 0;
            for (std::size_t j = 0; j < x.n; ++j) {
                if (j == i) continue;
                const float d = std::max(0.0f, 1.0f - dot(&x.value[i * x.dim], &x.value[j * x.dim], x.dim));
                const std::pair<float, std::uint32_t> entry{d, static_cast<std::uint32_t>(j)};
                if (filled < out.k) {
                    best[filled++] = entry;
                    if (filled == out.k) std::make_heap(best.begin(), best.end());
                } else if (entry < best.front()) {
                    std::pop_heap(best.begin(), best.end());
                    best.back() = entry;
                    std::push_heap(best.begin(), best.end());
                }
            }
            std::sort(best.begin(), best.end());
            for (std::size_t r = 0; r < out.k; ++r) {
                out.distance[i * out.k + r] = best[r].first;
                out.index[i * out.k + r] = best[r].second;
            }
        }
    });
    return out;
}

namespace {

// The best entries seen so far for one point: a max-heap on distance, so the worst is at the front.
struct Entry {
    float distance;
    std::uint32_t index;
    bool fresh;
};

bool offer_neighbour(Entry* heap, std::size_t size, float distance, std::uint32_t index) {
    if (!(distance < heap[0].distance)) return false;
    for (std::size_t j = 0; j < size; ++j)
        if (heap[j].index == index) return false;
    std::size_t i = 0;
    for (;;) {
        std::size_t child = 2 * i + 1;
        if (child >= size) break;
        if (child + 1 < size && heap[child + 1].distance > heap[child].distance) ++child;
        if (!(heap[child].distance > distance)) break;
        heap[i] = heap[child];
        i = child;
    }
    heap[i] = {distance, index, true};
    return true;
}

// Splits the points by random hyperplanes until no part has more than leaf points.
void tree_leaves(const Points& x, std::size_t leaf, Random& random, std::vector<std::vector<std::uint32_t>>& leaves) {
    struct Part {
        std::vector<std::uint32_t> points;
        int depth;
    };
    std::vector<Part> todo(1);
    todo[0].points.resize(x.n);
    std::iota(todo[0].points.begin(), todo[0].points.end(), 0u);
    std::vector<float> normal(x.dim);
    std::vector<std::uint32_t> left, right;
    while (!todo.empty()) {
        Part part = std::move(todo.back());
        todo.pop_back();
        if (part.points.size() <= leaf || part.depth >= 200) {
            leaves.push_back(std::move(part.points));
            continue;
        }
        const std::size_t a = random.below(part.points.size());
        std::size_t b = random.below(part.points.size() - 1);
        b += b >= a;
        const float* p = &x.value[part.points[a] * x.dim];
        const float* q = &x.value[part.points[b] * x.dim];
        for (std::size_t d = 0; d < x.dim; ++d) normal[d] = p[d] - q[d];  // the points have length 1
        left.clear();
        right.clear();
        for (std::uint32_t i : part.points) {
            const float margin = dot(normal.data(), &x.value[i * x.dim], x.dim);
            const bool to_left = std::fabs(margin) < 1e-8f ? random.below(2) == 0 : margin > 0;
            (to_left ? left : right).push_back(i);
        }
        if (left.empty() || right.empty()) {
            left.clear();
            right.clear();
            for (std::uint32_t i : part.points) (random.below(2) == 0 ? left : right).push_back(i);
        }
        if (left.empty() || right.empty()) {
            leaves.push_back(std::move(part.points));
            continue;
        }
        todo.push_back({left, part.depth + 1});
        todo.push_back({right, part.depth + 1});
    }
}

}  // namespace

Neighbours approximate_neighbours(const Points& x, std::size_t k, std::uint64_t seed, unsigned threads,
                                  const Cancel& cancel) {
    const std::size_t n = x.n;
    Neighbours out;
    out.k = std::min(k, n ? n - 1 : 0);
    out.index.resize(n * out.k);
    out.distance.resize(n * out.k);
    if (!out.k) return out;
    const std::size_t size = out.k + 1;  // each list holds the point itself too
    const std::size_t candidates = 60, block = 4096;
    Random random{seed * 0x2545F4914F6CDD1DULL + 11};
    const std::uint32_t none = std::numeric_limits<std::uint32_t>::max();
    std::vector<Entry> heap(n * size, Entry{std::numeric_limits<float>::infinity(), none, false});
    auto apart = [&](std::size_t i, std::size_t j) {
        return std::max(0.0f, 1.0f - dot(&x.value[i * x.dim], &x.value[j * x.dim], x.dim));
    };
    auto push = [&](std::size_t i, std::size_t j, float d) {
        return offer_neighbour(&heap[i * size], size, d, static_cast<std::uint32_t>(j));
    };
    for (std::size_t i = 0; i < n; ++i) push(i, i, 0.0f);

    // start: points that share a leaf of a random projection tree
    const std::size_t trees =
        std::min<std::size_t>(64, 5 + static_cast<std::size_t>(std::nearbyint(std::sqrt(static_cast<double>(n)) / 20)));
    const std::size_t leaf = std::max<std::size_t>(60, std::min<std::size_t>(256, 5 * size));
    std::vector<std::vector<std::uint32_t>> leaves;
    for (std::size_t t = 0; t < trees; ++t) {
        check(cancel);
        leaves.clear();
        tree_leaves(x, leaf, random, leaves);
        // every point is in one leaf of a tree, so leaves can be joined side by side
        parallel(leaves.size(), threads, cancel, [&](std::size_t from, std::size_t to) {
            for (std::size_t l = from; l < to; ++l) {
                const auto& points = leaves[l];
                for (std::size_t i = 0; i < points.size(); ++i)
                    for (std::size_t j = i + 1; j < points.size(); ++j) {
                        const float d = apart(points[i], points[j]);
                        push(points[i], points[j], d);
                        push(points[j], points[i], d);
                    }
            }
        });
    }
    for (std::size_t i = 0; i < n; ++i) {
        std::size_t filled = 0;
        for (std::size_t r = 0; r < size; ++r) filled += heap[i * size + r].index != none;
        for (std::size_t r = filled; r < size; ++r) {
            std::size_t j = random.below(n - 1);
            j += j >= i;
            push(i, j, apart(i, j));
        }
    }

    // neighbour descent: the neighbours of a neighbour are likely neighbours
    struct Candidate {
        double priority;
        std::uint32_t index;
    };
    std::vector<Candidate> fresh(n * candidates), old(n * candidates);
    std::vector<std::uint32_t> fresh_count(n), old_count(n);
    auto by_priority = [](const Candidate& a, const Candidate& b) { return a.priority < b.priority; };
    // keeps a random sample of at most `candidates` different points
    auto propose = [&](std::vector<Candidate>& list, std::uint32_t& count, std::size_t at, std::uint32_t index,
                       double priority) {
        Candidate* c = &list[at * candidates];
        if (count == candidates && !(priority < c[0].priority)) return;
        for (std::uint32_t j = 0; j < count; ++j)
            if (c[j].index == index) return;
        if (count == candidates) {
            std::pop_heap(c, c + count, by_priority);
            --count;
        }
        c[count++] = {priority, index};
        std::push_heap(c, c + count, by_priority);
    };
    struct Update {
        std::uint32_t a, b;
        float distance;
    };
    const int rounds = std::max(5, static_cast<int>(std::nearbyint(std::log2(static_cast<double>(n)))));
    for (int round = 0; round < rounds; ++round) {
        check(cancel);
        std::fill(fresh_count.begin(), fresh_count.end(), 0u);
        std::fill(old_count.begin(), old_count.end(), 0u);
        for (std::size_t i = 0; i < n; ++i)
            for (std::size_t r = 0; r < size; ++r) {
                const Entry& e = heap[i * size + r];
                if (e.index == none) continue;
                const double priority = random.uniform();
                auto& list = e.fresh ? fresh : old;
                auto& count = e.fresh ? fresh_count : old_count;
                propose(list, count[i], i, e.index, priority);
                propose(list, count[e.index], e.index, static_cast<std::uint32_t>(i), priority);
            }
        // entries that are now candidates have been looked at
        for (std::size_t i = 0; i < n; ++i)
            for (std::size_t r = 0; r < size; ++r) {
                Entry& e = heap[i * size + r];
                for (std::uint32_t j = 0; e.fresh && j < fresh_count[i]; ++j)
                    if (fresh[i * candidates + j].index == e.index) e.fresh = false;
            }

        std::size_t changes = 0;
        for (std::size_t start = 0; start < n; start += block) {
            const std::size_t end = std::min(n, start + block);
            // one list per point, so the order of the updates does not depend on the threads
            std::vector<std::vector<Update>> found(end - start);
            parallel(end - start, threads, cancel, [&](std::size_t from, std::size_t to) {
                for (std::size_t o = from; o < to; ++o) {
                    const std::size_t i = start + o;
                    auto compare = [&](std::uint32_t p, std::uint32_t q) {
                        if (p == q) return;
                        const float d = apart(p, q);
                        if (d < heap[p * size].distance || d < heap[q * size].distance) found[o].push_back({p, q, d});
                    };
                    for (std::uint32_t a = 0; a < fresh_count[i]; ++a) {
                        const std::uint32_t p = fresh[i * candidates + a].index;
                        for (std::uint32_t b = a + 1; b < fresh_count[i]; ++b) compare(p, fresh[i * candidates + b].index);
                        for (std::uint32_t b = 0; b < old_count[i]; ++b) compare(p, old[i * candidates + b].index);
                    }
                }
            });
            for (const auto& list : found)
                for (const Update& u : list) changes += push(u.a, u.b, u.distance) + push(u.b, u.a, u.distance);
        }
        if (static_cast<double>(changes) <= 0.001 * static_cast<double>(size * n)) break;
    }

    std::vector<std::pair<float, std::uint32_t>> sorted;
    for (std::size_t i = 0; i < n; ++i) {
        sorted.clear();
        for (std::size_t r = 0; r < size; ++r) {
            const Entry& e = heap[i * size + r];
            if (e.index != i && e.index != none) sorted.push_back({e.distance, e.index});
        }
        std::sort(sorted.begin(), sorted.end());
        for (std::size_t r = 0; r < out.k; ++r) {
            const auto& s = sorted[std::min(r, sorted.size() - 1)];
            out.distance[i * out.k + r] = s.first;
            out.index[i * out.k + r] = s.second;
        }
    }
    return out;
}

Neighbours umap_neighbours(const Points& x, const Options& options, std::uint64_t seed, const Cancel& cancel) {
    const std::size_t k = std::max<std::size_t>(2, options.neighbors) - 1;
    return x.n < approximate_from ? nearest_neighbours(x, k, options.threads, cancel)
                                  : approximate_neighbours(x, k, seed, options.threads, cancel);
}

namespace {

// Starting positions for UMAP: the leading principal components, scaled to the range -10 to 10, with a little noise.
Points principal_start(const Points& x, std::size_t components, Random& random, const Cancel& cancel) {
    std::vector<double> mean(x.dim, 0);
    for (std::size_t i = 0; i < x.n; ++i)
        for (std::size_t k = 0; k < x.dim; ++k) mean[k] += x.value[i * x.dim + k];
    for (double& m : mean) m /= static_cast<double>(x.n);

    std::vector<std::vector<double>> axis(components, std::vector<double>(x.dim));
    for (auto& a : axis)
        for (double& v : a) v = random.uniform() - 0.5;
    std::vector<double> score(x.n * components);
    auto orthonormal = [&]() {
        for (std::size_t c = 0; c < components; ++c) {
            for (std::size_t p = 0; p < c; ++p) {
                double s = 0;
                for (std::size_t k = 0; k < x.dim; ++k) s += axis[c][k] * axis[p][k];
                for (std::size_t k = 0; k < x.dim; ++k) axis[c][k] -= s * axis[p][k];
            }
            double norm = 0;
            for (double v : axis[c]) norm += v * v;
            norm = std::sqrt(norm);
            for (double& v : axis[c]) v = norm > 1e-12 ? v / norm : 0;
        }
    };
    auto project = [&]() {
        for (std::size_t i = 0; i < x.n; ++i)
            for (std::size_t c = 0; c < components; ++c) {
                double s = 0;
                for (std::size_t k = 0; k < x.dim; ++k) s += (x.value[i * x.dim + k] - mean[k]) * axis[c][k];
                score[i * components + c] = s;
            }
    };
    orthonormal();
    for (int step = 0; step < 30; ++step) {  // orthogonal iteration
        check(cancel);
        project();
        for (auto& a : axis) std::fill(a.begin(), a.end(), 0.0);
        for (std::size_t i = 0; i < x.n; ++i)
            for (std::size_t c = 0; c < components; ++c) {
                const double s = score[i * components + c];
                for (std::size_t k = 0; k < x.dim; ++k) axis[c][k] += s * (x.value[i * x.dim + k] - mean[k]);
            }
        orthonormal();
    }
    project();
    double largest = 0;
    for (double s : score) largest = std::max(largest, std::fabs(s));
    Points out;
    out.n = x.n;
    out.dim = components;
    out.value.resize(x.n * components);
    for (std::size_t i = 0; i < score.size(); ++i)
        out.value[i] = static_cast<float>((largest > 0 ? 10.0 * score[i] / largest : 0.0) + 1e-3 * (random.uniform() - 0.5));
    return out;
}

}  // namespace

Points umap(const Points& x, const Neighbours& graph, const Options& options, const Cancel& cancel) {
    const std::size_t n = x.n, k = graph.k, dim = std::max<std::size_t>(1, std::min(options.components, x.dim));
    Random random{options.seed * 0x2545F4914F6CDD1DULL + 1};
    Points y = principal_start(x, dim, random, cancel);
    if (!k) return y;

    // How strongly each point is tied to each neighbour (McInnes and others, section 3).
    std::vector<double> weight(n * k);
    const double target = std::log2(static_cast<double>(k + 1));
    for (std::size_t i = 0; i < n; ++i) {
        const float* d = &graph.distance[i * k];
        double rho = 0;
        for (std::size_t r = 0; r < k; ++r)
            if (d[r] > 0) {
                rho = d[r];
                break;
            }
        double low = 0, high = std::numeric_limits<double>::infinity(), sigma = 1;
        for (int step = 0; step < 64; ++step) {
            double sum = 0;
            for (std::size_t r = 0; r < k; ++r) sum += d[r] > rho ? std::exp(-(d[r] - rho) / sigma) : 1.0;
            if (std::fabs(sum - target) < 1e-5) break;
            if (sum > target) {
                high = sigma;
                sigma = (low + high) / 2;
            } else {
                low = sigma;
                sigma = std::isinf(high) ? sigma * 2 : (low + high) / 2;
            }
        }
        sigma = std::max(sigma, 1e-3);
        for (std::size_t r = 0; r < k; ++r) weight[i * k + r] = d[r] > rho ? std::exp(-(d[r] - rho) / sigma) : 1.0;
    }
    // the two directions of a tie are combined as w1 + w2 - w1 w2
    std::map<std::pair<std::uint32_t, std::uint32_t>, std::pair<double, double>> pairs;
    for (std::size_t i = 0; i < n; ++i)
        for (std::size_t r = 0; r < k; ++r) {
            const auto a = static_cast<std::uint32_t>(i), b = graph.index[i * k + r];
            auto& both = pairs[{std::min(a, b), std::max(a, b)}];
            (a < b ? both.first : both.second) = weight[i * k + r];
        }
    struct Edge {
        std::uint32_t from, to;
        double weight, every, next;
    };
    const int epochs = n <= 10000 ? 500 : 200;
    double largest = 0;
    for (const auto& p : pairs)
        largest = std::max(largest, p.second.first + p.second.second - p.second.first * p.second.second);
    std::vector<Edge> edges;
    for (const auto& p : pairs) {
        const double w = p.second.first + p.second.second - p.second.first * p.second.second;
        if (w < largest / epochs) continue;
        edges.push_back({p.first.first, p.first.second, w, largest / w, largest / w});
        edges.push_back({p.first.second, p.first.first, w, largest / w, largest / w});
    }

    // as umap-learn: each starting coordinate runs from 0 to 10, and edges are visited point by point
    for (std::size_t c = 0; c < dim; ++c) {
        float low = y.value[c], high = y.value[c];
        for (std::size_t i = 0; i < n; ++i) {
            low = std::min(low, y.value[i * dim + c]);
            high = std::max(high, y.value[i * dim + c]);
        }
        for (std::size_t i = 0; i < n; ++i)
            y.value[i * dim + c] = high > low ? 10.0f * (y.value[i * dim + c] - low) / (high - low) : 0.0f;
    }
    std::sort(edges.begin(), edges.end(),
              [](const Edge& p, const Edge& q) { return p.from != q.from ? p.from < q.from : p.to < q.to; });

    // Stochastic gradient descent; a and b are UMAP's curve for min_dist = 0 and spread = 1.
    const double a = 1.932, b = 0.7905;
    std::vector<double> step(dim);
    auto squared = [&](const float* p, const float* q) {
        double s = 0;
        for (std::size_t c = 0; c < dim; ++c) {
            step[c] = static_cast<double>(p[c]) - q[c];
            s += step[c] * step[c];
        }
        return s;
    };
    auto clip = [](double g) { return std::max(-4.0, std::min(4.0, g)); };
    for (int epoch = 0; epoch < epochs; ++epoch) {
        check(cancel);
        const double rate = 1.0 - static_cast<double>(epoch) / epochs;
        for (Edge& e : edges) {
            if (e.next > epoch) continue;
            e.next += e.every;
            float* p = &y.value[e.from * dim];
            float* q = &y.value[e.to * dim];
            double d2 = squared(p, q);
            if (d2 > 0) {
                const double g = -2 * a * b * std::pow(d2, b - 1) / (1 + a * std::pow(d2, b));
                for (std::size_t c = 0; c < dim; ++c) {
                    const float move = static_cast<float>(rate * clip(g * step[c]));
                    p[c] += move;
                    q[c] -= move;
                }
            }
            for (int s = 0; s < 5; ++s) {  // push away from points taken at random
                const std::size_t other = random.below(n);
                if (other == e.from) continue;
                d2 = squared(p, &y.value[other * dim]);
                const double g = 2 * b / ((0.001 + d2) * (1 + a * std::pow(d2, b)));
                for (std::size_t c = 0; c < dim; ++c) p[c] += static_cast<float>(rate * clip(g * step[c]));
            }
        }
    }
    return y;
}

std::vector<int> hdbscan(const Points& x, std::size_t min_size, unsigned threads, const Cancel& cancel) {
    const std::size_t n = x.n;
    std::vector<int> label(n, -1);
    min_size = std::max<std::size_t>(2, min_size);
    if (n < 2 * min_size) return label;

    auto distance = [&](std::size_t i, std::size_t j) {
        double s = 0;
        for (std::size_t c = 0; c < x.dim; ++c) {
            const double d = static_cast<double>(x.value[i * x.dim + c]) - x.value[j * x.dim + c];
            s += d * d;
        }
        return std::sqrt(s);
    };
    // core distance: to the min_size-th nearest other point, as the hdbscan package (and so BERTopic) counts
    std::vector<double> core(n);
    parallel(n, threads, cancel, [&](std::size_t from, std::size_t to) {
        std::vector<double> d(n);
        for (std::size_t i = from; i < to; ++i) {
            for (std::size_t j = 0; j < n; ++j) d[j] = distance(i, j);
            std::nth_element(d.begin(), d.begin() + static_cast<std::ptrdiff_t>(min_size), d.end());
            core[i] = d[min_size];
        }
    });
    // minimum spanning tree of the mutual reachability distances (Prim)
    struct Link {
        double length;
        std::uint32_t a, b;
    };
    std::vector<Link> tree;
    tree.reserve(n - 1);
    std::vector<double> best(n, std::numeric_limits<double>::infinity());
    std::vector<std::uint32_t> via(n, 0);
    std::vector<char> in(n, 0);
    std::size_t at = 0;
    for (std::size_t added = 1; added < n; ++added) {
        if (added % 256 == 1) check(cancel);
        in[at] = 1;
        std::size_t next = n;
        for (std::size_t j = 0; j < n; ++j) {
            if (in[j]) continue;
            if (core[at] < best[j]) {  // otherwise at cannot be closer than what j has
                const double d = std::max({distance(at, j), core[at], core[j]});
                if (d < best[j]) {
                    best[j] = d;
                    via[j] = static_cast<std::uint32_t>(at);
                }
            }
            if (next == n || best[j] < best[next]) next = j;
        }
        tree.push_back({best[next], via[next], static_cast<std::uint32_t>(next)});
        at = next;
    }
    std::stable_sort(tree.begin(), tree.end(), [](const Link& p, const Link& q) { return p.length < q.length; });

    // single linkage: node n + i joins left[i] and right[i]
    std::vector<std::size_t> parent(2 * n - 1), left(n - 1), right(n - 1), count(2 * n - 1, 1);
    std::iota(parent.begin(), parent.end(), std::size_t{0});
    auto root_of = [&](std::size_t v) {
        while (parent[v] != v) v = parent[v] = parent[parent[v]];
        return v;
    };
    for (std::size_t i = 0; i + 1 < n; ++i) {
        const std::size_t p = root_of(tree[i].a), q = root_of(tree[i].b), node = n + i;
        left[i] = p;
        right[i] = q;
        parent[p] = parent[q] = node;
        count[node] = count[p] + count[q];
    }

    // the condensed tree: follow splits from the top, keeping only branches of at least min_size points
    struct Cluster {
        std::size_t parent;
        double birth, stability;
        std::vector<std::size_t> children;
    };
    std::vector<Cluster> clusters{{0, 0, 0, {}}};
    std::vector<std::size_t> home(n, 0);  // the smallest condensed cluster each point was in
    std::vector<std::pair<std::size_t, std::size_t>> todo{{2 * n - 2, 0}};  // node, cluster
    std::vector<std::size_t> leaves, walk;
    while (!todo.empty()) {
        const std::size_t node = todo.back().first, c = todo.back().second;
        todo.pop_back();
        if (node < n) {
            home[node] = c;
            continue;
        }
        const double length = tree[node - n].length;
        const double lambda = 1.0 / std::max(length, 1e-10);
        const std::size_t child[2] = {left[node - n], right[node - n]};
        const bool big[2] = {count[child[0]] >= min_size, count[child[1]] >= min_size};
        for (int s = 0; s < 2; ++s) {
            if (big[s] && big[1 - s]) {  // a true split: two new clusters
                clusters[c].stability += static_cast<double>(count[child[s]]) * (lambda - clusters[c].birth);
                clusters[c].children.push_back(clusters.size());
                todo.push_back({child[s], clusters.size()});
                clusters.push_back({c, lambda, 0, {}});
            } else if (big[s]) {  // the cluster goes on
                todo.push_back({child[s], c});
            } else {  // these points fall out of the cluster here
                walk.assign(1, child[s]);
                while (!walk.empty()) {
                    const std::size_t v = walk.back();
                    walk.pop_back();
                    if (v < n) {
                        home[v] = c;
                        clusters[c].stability += lambda - clusters[c].birth;
                    } else {
                        walk.push_back(left[v - n]);
                        walk.push_back(right[v - n]);
                    }
                }
            }
        }
    }
    // excess of mass: a cluster is kept if it is more stable than the best choice among its descendants;
    // children come after their parents, so going backwards visits them first. The whole set is never a cluster.
    std::vector<char> chosen(clusters.size(), 0);
    std::vector<double> value(clusters.size(), 0);
    for (std::size_t c = clusters.size(); c-- > 1;) {
        double below = 0;
        for (std::size_t child : clusters[c].children) below += value[child];
        if (clusters[c].children.empty() || clusters[c].stability >= below) {
            chosen[c] = 1;
            value[c] = clusters[c].stability;
        } else {
            value[c] = below;
        }
    }
    std::vector<int> number(clusters.size(), -1);
    int next = 0;
    for (std::size_t c = 1; c < clusters.size(); ++c) {
        if (number[clusters[c].parent] >= 0) number[c] = number[clusters[c].parent];  // inside a chosen cluster
        else if (chosen[c]) number[c] = next++;
    }
    for (std::size_t i = 0; i < n; ++i) label[i] = number[home[i]];
    return label;
}

std::vector<int> kmeans(const Points& x, std::size_t k, std::uint64_t seed, const Cancel& cancel) {
    const std::size_t n = x.n, dim = x.dim;
    k = std::max<std::size_t>(1, std::min(k, n));
    std::vector<int> best(n, 0), label(n);
    if (!n) return best;
    Random random{seed * 0x2545F4914F6CDD1DULL + 7};
    double best_fit = -std::numeric_limits<double>::infinity();
    std::vector<double> centre(k * dim);
    std::vector<float> unit(k * dim);
    std::vector<double> gap(n);
    for (int start = 0; start < 10; ++start) {
        // k-means++ starting centres
        std::size_t pick = random.below(n);
        std::fill(gap.begin(), gap.end(), std::numeric_limits<double>::infinity());
        for (std::size_t c = 0; c < k; ++c) {
            check(cancel);
            std::copy(&x.value[pick * dim], &x.value[pick * dim] + dim, &unit[c * dim]);
            double total = 0;
            for (std::size_t i = 0; i < n; ++i) {
                gap[i] = std::min(gap[i], std::max(0.0, 1.0 - dot(&x.value[i * dim], &unit[c * dim], dim)));
                total += gap[i];
            }
            double want = random.uniform() * total;
            pick = n - 1;
            for (std::size_t i = 0; i < n; ++i)
                if ((want -= gap[i]) <= 0) {
                    pick = i;
                    break;
                }
        }
        double fit = 0;
        std::fill(label.begin(), label.end(), -1);
        for (int step = 0; step < 100; ++step) {
            check(cancel);
            bool changed = false;
            fit = 0;
            for (std::size_t i = 0; i < n; ++i) {
                int nearest = 0;
                float high = -2;
                for (std::size_t c = 0; c < k; ++c) {
                    const float s = dot(&x.value[i * dim], &unit[c * dim], dim);
                    if (s > high) {
                        high = s;
                        nearest = static_cast<int>(c);
                    }
                }
                changed |= nearest != label[i];
                label[i] = nearest;
                fit += high;
            }
            if (!changed) break;
            std::fill(centre.begin(), centre.end(), 0.0);
            for (std::size_t i = 0; i < n; ++i)
                for (std::size_t d = 0; d < dim; ++d) centre[static_cast<std::size_t>(label[i]) * dim + d] += x.value[i * dim + d];
            for (std::size_t c = 0; c < k; ++c) {
                double norm = 0;
                for (std::size_t d = 0; d < dim; ++d) norm += centre[c * dim + d] * centre[c * dim + d];
                norm = std::sqrt(norm);
                if (norm > 0)  // an empty cluster keeps its centre
                    for (std::size_t d = 0; d < dim; ++d) unit[c * dim + d] = static_cast<float>(centre[c * dim + d] / norm);
            }
        }
        if (fit > best_fit) {
            best_fit = fit;
            best = label;
        }
    }
    return best;
}

double adjusted_rand(const std::vector<int>& a, const std::vector<int>& b) {
    if (a.size() != b.size()) throw std::invalid_argument("groupings of different length");
    std::map<std::pair<int, int>, double> cell;
    std::map<int, double> row, column;
    for (std::size_t i = 0; i < a.size(); ++i) {
        ++cell[{a[i], b[i]}];
        ++row[a[i]];
        ++column[b[i]];
    }
    auto pairs = [](double m) { return m * (m - 1) / 2; };
    double both = 0, first = 0, second = 0;
    for (const auto& c : cell) both += pairs(c.second);
    for (const auto& r : row) first += pairs(r.second);
    for (const auto& c : column) second += pairs(c.second);
    const double total = pairs(static_cast<double>(a.size()));
    const double expected = total > 0 ? first * second / total : 0;
    const double most = (first + second) / 2;
    return most - expected != 0 ? (both - expected) / (most - expected) : 1.0;
}

Result fit(const Points& x, const Options& options, std::size_t repeats, const Cancel& cancel) {
    // exact neighbours do not depend on the seed and are found once; approximate ones are part of each run
    Neighbours graph;
    if (!options.k && x.n < approximate_from) graph = umap_neighbours(x, options, options.seed, cancel);
    auto run = [&](std::uint64_t seed) {
        if (options.k) return kmeans(x, options.k, seed, cancel);
        Options o = options;
        o.seed = seed;
        if (x.n >= approximate_from) graph = umap_neighbours(x, o, seed, cancel);
        return hdbscan(umap(x, graph, o, cancel), o.min_size, o.threads, cancel);
    };
    std::vector<int> label = run(options.seed);
    Result out;
    out.stability = repeats ? 0 : std::numeric_limits<double>::quiet_NaN();
    for (std::size_t r = 1; r <= repeats; ++r)
        out.stability += adjusted_rand(label, run(options.seed + r)) / static_cast<double>(repeats);

    // number the topics by size; equal sizes in order of first member
    std::map<int, std::pair<std::size_t, std::size_t>> seen;  // label -> size, first member
    for (std::size_t i = 0; i < label.size(); ++i) {
        if (label[i] < 0) continue;
        auto it = seen.emplace(label[i], std::make_pair(std::size_t{0}, i)).first;
        ++it->second.first;
    }
    std::vector<std::pair<int, std::pair<std::size_t, std::size_t>>> order(seen.begin(), seen.end());
    std::sort(order.begin(), order.end(), [](const auto& p, const auto& q) {
        return p.second.first != q.second.first ? p.second.first > q.second.first : p.second.second < q.second.second;
    });
    std::map<int, int> number;
    for (std::size_t t = 0; t < order.size(); ++t) {
        number[order[t].first] = static_cast<int>(t);
        out.size.push_back(order[t].second.first);
    }
    std::vector<double> centre(order.size() * x.dim, 0);
    out.topic.assign(x.n, -1);
    for (std::size_t i = 0; i < x.n; ++i) {
        if (label[i] < 0) continue;
        out.topic[i] = number[label[i]];
        for (std::size_t d = 0; d < x.dim; ++d) centre[static_cast<std::size_t>(out.topic[i]) * x.dim + d] += x.value[i * x.dim + d];
    }
    out.strength.assign(x.n, std::numeric_limits<double>::quiet_NaN());
    for (std::size_t i = 0; i < x.n; ++i) {
        if (out.topic[i] < 0) continue;
        const double* c = &centre[static_cast<std::size_t>(out.topic[i]) * x.dim];
        double s = 0, norm = 0;
        for (std::size_t d = 0; d < x.dim; ++d) {
            s += c[d] * x.value[i * x.dim + d];
            norm += c[d] * c[d];
        }
        if (norm > 0) out.strength[i] = s / std::sqrt(norm);
    }
    return out;
}

std::vector<std::vector<Keyword>> keywords(const Dtm& m, const std::vector<int>& topic, std::size_t topics,
                                           std::size_t top) {
    const std::size_t terms = m.terms.size(), classes = topics + 1;  // the last one: no topic
    std::vector<double> count(classes * terms, 0), words(classes, 0), total(terms, 0);
    bool outliers = false;
    for (std::size_t d = 0; d < topic.size(); ++d) {
        const std::size_t c = topic[d] < 0 ? topics : static_cast<std::size_t>(topic[d]);
        outliers |= topic[d] < 0;
        for (std::uint64_t i = m.first[d]; i < m.first[d + 1]; ++i) {
            count[c * terms + m.term[i]] += m.count[i];
            words[c] += m.count[i];
            total[m.term[i]] += m.count[i];
        }
    }
    const double used = static_cast<double>(topics + (outliers ? 1 : 0));
    const double average = used > 0 ? std::accumulate(words.begin(), words.end(), 0.0) / used : 0;
    std::vector<std::vector<Keyword>> out(topics);
    std::vector<std::pair<double, std::size_t>> scored;
    for (std::size_t c = 0; c < topics; ++c) {
        scored.clear();
        for (std::size_t t = 0; t < terms; ++t)
            if (count[c * terms + t] > 0)
                scored.push_back({count[c * terms + t] / words[c] * std::log(1 + average / total[t]), t});
        const std::size_t keep = std::min(top, scored.size());
        std::partial_sort(scored.begin(), scored.begin() + static_cast<std::ptrdiff_t>(keep), scored.end(),
                          [&](const std::pair<double, std::size_t>& a, const std::pair<double, std::size_t>& b) {
                              return a.first != b.first ? a.first > b.first : m.terms[a.second] < m.terms[b.second];
                          });
        for (std::size_t r = 0; r < keep; ++r) out[c].push_back({m.terms[scored[r].second], scored[r].first});
    }
    return out;
}

}  // namespace topics
}  // namespace tx
