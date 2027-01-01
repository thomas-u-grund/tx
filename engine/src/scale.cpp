#include "tx/scale.hpp"

#include <algorithm>
#include <cmath>
#include <limits>
#include <thread>

namespace tx::scale {
namespace {

// A normal prior on beta with standard deviation 3 (as Slapin and Proksch, and quanteda's default), and on theta with 1.
constexpr double kBetaPrecision = 1. / 9, kThetaPrecision = 1;

template <class F>
void spread(std::size_t n, unsigned threads, F f) {
    threads = static_cast<unsigned>(std::max<std::size_t>(1, std::min<std::size_t>(threads, n / 16)));
    std::vector<std::thread> pool;
    for (unsigned t = 1; t < threads; ++t) pool.emplace_back([&, t] { for (std::size_t i = n * t / threads; i < n * (t + 1) / threads; ++i) f(i); });
    for (std::size_t i = 0; i < n / threads; ++i) f(i);
    for (auto& t : pool) t.join();
}

// Newton's method, with halved steps, for the two parameters of one document or one word: counts y with
// log mean a + offset[i] + b x[i], and a normal prior of the given precision on b. seen_sum and seen_x are the sums of
// y and of y x. Returns the variance of b.
double solve(double& a, double& b, const std::vector<double>& offset, const std::vector<double>& x, double seen_sum,
             double seen_x, double precision) {
    const std::size_t n = x.size();
    double haa = 0, hab = 0, hbb = 0, ga = 0, gb = 0;
    auto value = [&](double a_, double b_, bool slopes) {
        double total = 0, s1 = 0, s2 = 0;
        for (std::size_t i = 0; i < n; ++i) {
            const double mean = std::exp(a_ + offset[i] + b_ * x[i]);
            total += mean;
            if (slopes) s1 += mean * x[i], s2 += mean * x[i] * x[i];
        }
        if (slopes) ga = seen_sum - total, gb = seen_x - s1 - precision * b_, haa = total, hab = s1, hbb = s2 + precision;
        return a_ * seen_sum + b_ * seen_x - total - .5 * precision * b_ * b_;
    };
    double now = value(a, b, true);
    for (int step = 0; step < 100; ++step) {
        const double det = haa * hbb - hab * hab;
        if (!(det > 0)) break;
        double da = (hbb * ga - hab * gb) / det, db = (haa * gb - hab * ga) / det;
        if (std::fabs(da) < 1e-10 && std::fabs(db) < 1e-10) break;
        double size = 1, next = 0;
        for (; size > 1e-3; size /= 2) {
            next = value(a + size * da, b + size * db, false);
            if (std::isfinite(next) && next >= now) break;
        }
        if (size <= 1e-3) break;
        a += size * da, b += size * db;
        now = value(a, b, true);
    }
    const double det = haa * hbb - hab * hab;
    return det > 0 ? haa / det : std::numeric_limits<double>::quiet_NaN();
}

void standardise(std::vector<double>& theta, std::vector<double>& alpha, std::vector<double>& beta, std::vector<double>& psi) {
    const double n = static_cast<double>(theta.size());
    double mean = 0, ss = 0;
    for (double t : theta) mean += t / n;
    for (double t : theta) ss += (t - mean) * (t - mean);
    const double sd = std::sqrt(ss / (n - 1));
    if (!(sd > 0)) return;
    for (double& t : theta) t = (t - mean) / sd;
    for (std::size_t w = 0; w < beta.size(); ++w) psi[w] += beta[w] * mean, beta[w] *= sd;
    // A constant added to every beta can be taken up by the document effects, so only the prior places it: centre beta.
    double level = 0;
    for (double b : beta) level += b / static_cast<double>(beta.size());
    for (double& b : beta) b -= level;
    for (std::size_t d = 0; d < theta.size(); ++d) alpha[d] += level * theta[d];
    // the first document carries no fixed effect of its own
    const double first = alpha[0];
    for (double& a : alpha) a -= first;
    for (double& p : psi) p += first;
}

}  // namespace

Wordfish wordfish(const Corpus& c, std::size_t low, std::size_t high, std::size_t max_iterations, double tolerance,
                  unsigned threads, const Cancel& cancel) {
    const std::size_t docs = c.docs(), words = c.terms;
    Wordfish m;
    m.theta.assign(docs, 0), m.alpha.assign(docs, 0), m.se.assign(docs, 0);
    m.beta.assign(words, 0), m.psi.assign(words, 0);
    std::vector<double> length(docs, 0), frequency(words, 0);
    double total = 0;
    // the same counts by word
    std::vector<std::size_t> start(words + 1, 0);
    for (std::size_t d = 0; d < docs; ++d)
        for (std::uint64_t i = c.first[d]; i < c.first[d + 1]; ++i) {
            length[d] += c.count[i], frequency[c.term[i]] += c.count[i], total += c.count[i];
            ++start[c.term[i] + 1];
        }
    for (std::size_t w = 0; w < words; ++w) start[w + 1] += start[w];
    std::vector<std::uint32_t> in(c.term.size());
    std::vector<double> held(c.term.size());
    std::vector<std::size_t> next(start.begin(), start.end() - 1);
    for (std::size_t d = 0; d < docs; ++d)
        for (std::uint64_t i = c.first[d]; i < c.first[d + 1]; ++i)
            in[next[c.term[i]]] = static_cast<std::uint32_t>(d), held[next[c.term[i]]++] = c.count[i];

    // start: the first dimension of a correspondence analysis, by power iteration on the standardised residuals
    std::vector<double> u(docs), v(words);
    for (std::size_t d = 0; d < docs; ++d) u[d] = std::sin(1.0 + d * 2.3999632);
    for (int step = 0; step < 300; ++step) {
        double along = 0;
        for (std::size_t d = 0; d < docs; ++d) along += u[d] * std::sqrt(length[d] / total);
        for (std::size_t d = 0; d < docs; ++d) u[d] -= along * std::sqrt(length[d] / total);
        std::fill(v.begin(), v.end(), 0);
        for (std::size_t d = 0; d < docs; ++d)
            for (std::uint64_t i = c.first[d]; i < c.first[d + 1]; ++i)
                v[c.term[i]] += c.count[i] / std::sqrt(length[d] * frequency[c.term[i]]) * u[d];
        std::vector<double> out(docs, 0);
        for (std::size_t d = 0; d < docs; ++d)
            for (std::uint64_t i = c.first[d]; i < c.first[d + 1]; ++i)
                out[d] += c.count[i] / std::sqrt(length[d] * frequency[c.term[i]]) * v[c.term[i]];
        double norm = 0;
        for (double x : out) norm += x * x;
        if (!(norm > 0)) break;
        for (std::size_t d = 0; d < docs; ++d) u[d] = out[d] / std::sqrt(norm);
    }
    for (std::size_t d = 0; d < docs; ++d) {
        m.theta[d] = u[d] / std::sqrt(length[d] / total);
        m.alpha[d] = std::log(length[d] / length[0]);
    }
    for (std::size_t w = 0; w < words; ++w) m.psi[w] = std::log(frequency[w] / total * length[0]);
    standardise(m.theta, m.alpha, m.beta, m.psi);

    const auto word_step = [&] {
        spread(words, threads, [&](std::size_t w) {
            double seen_x = 0;
            for (std::size_t i = start[w]; i < start[w + 1]; ++i) seen_x += held[i] * m.theta[in[i]];
            solve(m.psi[w], m.beta[w], m.alpha, m.theta, frequency[w], seen_x, kBetaPrecision);
        });
    };
    double before = -std::numeric_limits<double>::infinity();
    std::vector<double> previous(docs, 0);
    for (std::size_t iteration = 1; iteration <= max_iterations; ++iteration) {
        if (cancel && cancel()) throw Stopped{};
        word_step();
        spread(docs, threads, [&](std::size_t d) {
            double seen_x = 0;
            for (std::uint64_t i = c.first[d]; i < c.first[d + 1]; ++i) seen_x += c.count[i] * m.beta[c.term[i]];
            const double variance = solve(m.alpha[d], m.theta[d], m.psi, m.beta, length[d], seen_x, kThetaPrecision);
            m.se[d] = std::sqrt(variance);
        });
        standardise(m.theta, m.alpha, m.beta, m.psi);
        std::vector<double> part(docs, 0);
        spread(docs, threads, [&](std::size_t d) {
            double s = 0;
            for (std::size_t w = 0; w < words; ++w) s -= std::exp(m.alpha[d] + m.psi[w] + m.beta[w] * m.theta[d]);
            for (std::uint64_t i = c.first[d]; i < c.first[d + 1]; ++i)
                s += c.count[i] * (m.alpha[d] + m.psi[c.term[i]] + m.beta[c.term[i]] * m.theta[d]);
            part[d] = s;
        });
        double loglik = 0, prior = 0, moved = 0;
        for (double s : part) loglik += s;
        for (double b : m.beta) prior += .5 * kBetaPrecision * b * b;
        for (std::size_t d = 0; d < docs; ++d) moved = std::max(moved, std::fabs(m.theta[d] - previous[d]));
        previous = m.theta;
        m.loglik = loglik;
        m.iterations = iteration;
        const double value = loglik - prior;
        if (std::fabs(value - before) <= tolerance * std::fabs(value) && moved < std::sqrt(tolerance) / 10) {
            m.converged = true;
            break;
        }
        before = value;
    }
    // the word parameters for the final positions: the last rescaling of theta came after them
    word_step();
    double level = 0;
    for (double b : m.beta) level += b / static_cast<double>(words);
    for (double& b : m.beta) b -= level;
    for (std::size_t d = 0; d < docs; ++d) m.alpha[d] += level * m.theta[d];
    if (m.theta[low] > m.theta[high]) {
        for (double& t : m.theta) t = -t;
        for (double& b : m.beta) b = -b;
    }
    return m;
}

Affinity affinity(const Corpus& c, const std::vector<int>& group) {
    constexpr double kPrior = 0.5;
    const std::size_t docs = c.docs(), words = c.terms;
    const double none = std::numeric_limits<double>::quiet_NaN();
    Affinity m;
    std::vector<double> counts[2] = {std::vector<double>(words, 0), std::vector<double>(words, 0)};
    double total[2] = {0, 0};
    for (std::size_t d = 0; d < docs; ++d) {
        if (group[d] < 0) continue;
        ++m.references;
        for (std::uint64_t i = c.first[d]; i < c.first[d + 1]; ++i)
            counts[group[d]][c.term[i]] += c.count[i], total[group[d]] += c.count[i];
    }
    std::size_t used = 0;
    for (std::size_t w = 0; w < words; ++w) used += counts[0][w] + counts[1][w] > 0;
    m.first.assign(words, none), m.second.assign(words, none);
    for (std::size_t w = 0; w < words; ++w)
        if (counts[0][w] + counts[1][w] > 0) {
            m.first[w] = (counts[0][w] + kPrior) / (total[0] + kPrior * used);
            m.second[w] = (counts[1][w] + kPrior) / (total[1] + kPrior * used);
        }
    m.theta.assign(docs, none), m.se.assign(docs, none);
    for (std::size_t d = 0; d < docs; ++d) {
        bool any = false;
        for (std::uint64_t i = c.first[d]; i < c.first[d + 1]; ++i) any = any || !std::isnan(m.first[c.term[i]]);
        if (!any) continue;
        // the derivative of the penalised log likelihood falls from +infinity to -infinity: halve to its zero
        double low = 0, high = 1;
        for (int step = 0; step < 100; ++step) {
            const double t = (low + high) / 2;
            if (t <= low || t >= high) break;
            double slope = kPrior / t - kPrior / (1 - t);
            for (std::uint64_t i = c.first[d]; i < c.first[d + 1]; ++i) {
                const std::uint32_t w = c.term[i];
                if (!std::isnan(m.first[w]))
                    slope += c.count[i] * (m.second[w] - m.first[w]) / ((1 - t) * m.first[w] + t * m.second[w]);
            }
            (slope > 0 ? low : high) = t;
        }
        const double t = (low + high) / 2;
        double information = kPrior / (t * t) + kPrior / ((1 - t) * (1 - t));
        for (std::uint64_t i = c.first[d]; i < c.first[d + 1]; ++i) {
            const std::uint32_t w = c.term[i];
            if (std::isnan(m.first[w])) continue;
            const double r = (m.second[w] - m.first[w]) / ((1 - t) * m.first[w] + t * m.second[w]);
            information += c.count[i] * r * r;
        }
        m.theta[d] = t, m.se[d] = std::sqrt(1 / information);
    }
    return m;
}

Wordscores wordscores(const Corpus& c, const std::vector<double>& reference, double smooth) {
    const std::size_t docs = c.docs(), words = c.terms;
    const double none = std::numeric_limits<double>::quiet_NaN();
    Wordscores m;
    // P(reference r | word w), from the relative frequencies of w in the reference documents
    std::vector<double> sum(words, 0), weighted(words, 0), seen(words, 0);
    for (std::size_t d = 0; d < docs; ++d) {
        if (std::isnan(reference[d])) continue;
        ++m.references;
        double length = smooth * words;
        for (std::uint64_t i = c.first[d]; i < c.first[d + 1]; ++i) length += c.count[i];
        if (smooth > 0)
            for (std::size_t w = 0; w < words; ++w) sum[w] += smooth / length, weighted[w] += smooth / length * reference[d];
        for (std::uint64_t i = c.first[d]; i < c.first[d + 1]; ++i) {
            sum[c.term[i]] += c.count[i] / length, weighted[c.term[i]] += c.count[i] / length * reference[d];
            seen[c.term[i]] += c.count[i];
        }
    }
    m.word.assign(words, none);
    for (std::size_t w = 0; w < words; ++w)
        if (seen[w] > 0 || (smooth > 0 && sum[w] > 0)) m.word[w] = weighted[w] / sum[w];
    m.score.assign(docs, none), m.se.assign(docs, none), m.rescaled.assign(docs, none);
    for (std::size_t d = 0; d < docs; ++d) {
        double length = 0, total = 0, spread_ = 0;
        for (std::uint64_t i = c.first[d]; i < c.first[d + 1]; ++i)
            if (!std::isnan(m.word[c.term[i]])) length += c.count[i], total += c.count[i] * m.word[c.term[i]];
        if (length == 0) continue;
        m.score[d] = total / length;
        for (std::uint64_t i = c.first[d]; i < c.first[d + 1]; ++i)
            if (!std::isnan(m.word[c.term[i]]))
                spread_ += c.count[i] / length * (m.word[c.term[i]] - m.score[d]) * (m.word[c.term[i]] - m.score[d]);
        m.se[d] = std::sqrt(spread_ / length);
    }
    // Laver, Benoit and Garry's rescaling: give the other documents the spread of the reference scores
    auto moments = [&](bool of_reference, const std::vector<double>& x, double& mean, double& sd) {
        double n = 0, s = 0, ss = 0;
        for (std::size_t d = 0; d < docs; ++d)
            if (std::isnan(reference[d]) != of_reference && !std::isnan(x[d])) ++n, s += x[d];
        mean = s / n;
        for (std::size_t d = 0; d < docs; ++d)
            if (std::isnan(reference[d]) != of_reference && !std::isnan(x[d])) ss += (x[d] - mean) * (x[d] - mean);
        sd = std::sqrt(ss / (n - 1));
    };
    double mean_ref, sd_ref, mean_new, sd_new;
    moments(true, reference, mean_ref, sd_ref);
    moments(false, m.score, mean_new, sd_new);
    for (std::size_t d = 0; d < docs; ++d)
        if (std::isnan(reference[d]) && !std::isnan(m.score[d]) && sd_new > 0)
            m.rescaled[d] = (m.score[d] - mean_new) * sd_ref / sd_new + mean_new;
    return m;
}

}  // namespace tx::scale
