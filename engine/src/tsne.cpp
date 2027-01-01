#include "tx/tsne.hpp"

#include <algorithm>
#include <cmath>
#include <system_error>
#include <thread>

namespace tx {
namespace {

// Runs f(part, begin, end) on the rows, the same split for any number of threads.
template <class F>
void rows(std::size_t n, unsigned threads, F f) {
    const std::size_t parts = std::max<std::size_t>(1, std::min<std::size_t>(threads, n / 64 + 1));
    std::vector<std::thread> workers;
    std::size_t started = 1;
    try {
        workers.reserve(parts);
        for (; started < parts; ++started) workers.emplace_back(f, n * started / parts, n * (started + 1) / parts);
    } catch (const std::system_error&) {
    }
    f(0, n / parts);
    for (std::size_t p = started; p < parts; ++p) f(n * p / parts, n * (p + 1) / parts);
    for (auto& w : workers) w.join();
}

std::uint64_t next(std::uint64_t& s) {  // splitmix64
    std::uint64_t z = (s += 0x9E3779B97F4A7C15ULL);
    z = (z ^ (z >> 30)) * 0xBF58476D1CE4E5B9ULL;
    z = (z ^ (z >> 27)) * 0x94D049BB133111EBULL;
    return z ^ (z >> 31);
}

}  // namespace

TsneResult tsne(const std::vector<double>& x, std::size_t n, std::size_t dim, const TsneOptions& options,
                const std::function<bool()>& cancel) {
    TsneResult out;
    std::vector<double> p(n * n, 0);
    const double target = std::log(std::min(options.perplexity, std::max(1.0, (n - 1) / 3.0)));
    // every row: the Gaussian whose entropy is the logarithm of the perplexity, found by bisection on its precision
    rows(n, options.threads, [&](std::size_t from, std::size_t to) {
        std::vector<double> d(n);
        for (std::size_t i = from; i < to; ++i) {
            double smallest = -1;
            for (std::size_t j = 0; j < n; ++j) {
                d[j] = 0;
                for (std::size_t k = 0; k < dim; ++k) d[j] += (x[i * dim + k] - x[j * dim + k]) * (x[i * dim + k] - x[j * dim + k]);
                if (j != i && (smallest < 0 || d[j] < smallest)) smallest = d[j];
            }
            double precision = 1, low = 0, high = -1;
            for (int step = 0; step < 200; ++step) {
                double sum = 0, weighted = 0;
                for (std::size_t j = 0; j < n; ++j) {
                    if (j == i) continue;
                    const double g = std::exp(-precision * (d[j] - smallest));
                    p[i * n + j] = g, sum += g, weighted += g * (d[j] - smallest);
                }
                const double entropy = std::log(sum) + precision * weighted / sum;
                if (std::fabs(entropy - target) < 1e-7 || step == 199) {
                    for (std::size_t j = 0; j < n; ++j) p[i * n + j] /= sum;
                    break;
                }
                if (entropy > target) low = precision, precision = high < 0 ? precision * 2 : (precision + high) / 2;
                else high = precision, precision = (precision + low) / 2;
            }
            p[i * n + i] = 0;
        }
    });
    for (std::size_t i = 0; i < n; ++i)
        for (std::size_t j = i + 1; j < n; ++j) {
            const double v = std::max((p[i * n + j] + p[j * n + i]) / (2.0 * n), 1e-12);
            p[i * n + j] = p[j * n + i] = v;
        }

    std::uint64_t state = options.seed;
    out.y.resize(n * 2);
    for (std::size_t i = 0; i < n * 2; i += 2) {  // Box and Muller, standard deviation 1e-4
        const double u = (next(state) >> 11) * 0x1p-53, v = (next(state) >> 11) * 0x1p-53;
        const double radius = 1e-4 * std::sqrt(-2 * std::log(1 - u));
        out.y[i] = radius * std::cos(6.283185307179586 * v);
        out.y[i + 1] = radius * std::sin(6.283185307179586 * v);
    }
    std::vector<double>& y = out.y;
    std::vector<double> move(n * 2, 0), gain(n * 2, 1), gradient(n * 2), row(n);
    const double exaggeration = 12, rate = std::max(n / exaggeration / 4, 50.0);
    const std::size_t early = std::min<std::size_t>(250, options.iterations / 2);
    auto kernel = [&](std::size_t i, std::size_t j) {
        const double a = y[2 * i] - y[2 * j], b = y[2 * i + 1] - y[2 * j + 1];
        return 1 / (1 + a * a + b * b);
    };
    auto total = [&] {
        rows(n, options.threads, [&](std::size_t from, std::size_t to) {
            for (std::size_t i = from; i < to; ++i) {
                double s = 0;
                for (std::size_t j = 0; j < n; ++j)
                    if (j != i) s += kernel(i, j);
                row[i] = s;
            }
        });
        double z = 0;
        for (double s : row) z += s;
        return z;
    };
    for (std::size_t it = 0; it < options.iterations; ++it) {
        if (it % 20 == 0 && cancel && cancel()) {
            out.y.clear();
            return out;
        }
        const double z = total(), boost = it < early ? exaggeration : 1;
        rows(n, options.threads, [&](std::size_t from, std::size_t to) {
            for (std::size_t i = from; i < to; ++i) {
                double gx = 0, gy = 0;
                for (std::size_t j = 0; j < n; ++j) {
                    if (j == i) continue;
                    const double k = kernel(i, j), f = 4 * (boost * p[i * n + j] - k / z) * k;
                    gx += f * (y[2 * i] - y[2 * j]);
                    gy += f * (y[2 * i + 1] - y[2 * j + 1]);
                }
                gradient[2 * i] = gx, gradient[2 * i + 1] = gy;
            }
        });
        const double momentum = it < early ? 0.5 : 0.8;
        double cx = 0, cy = 0;
        for (std::size_t i = 0; i < n * 2; ++i) {
            gain[i] = std::max(0.01, (gradient[i] > 0) == (move[i] > 0) ? gain[i] * 0.8 : gain[i] + 0.2);
            move[i] = momentum * move[i] - rate * gain[i] * gradient[i];
            y[i] += move[i];
        }
        for (std::size_t i = 0; i < n; ++i) cx += y[2 * i] / n, cy += y[2 * i + 1] / n;
        for (std::size_t i = 0; i < n; ++i) y[2 * i] -= cx, y[2 * i + 1] -= cy;
    }
    const double z = total();
    for (std::size_t i = 0; i < n; ++i)
        for (std::size_t j = 0; j < n; ++j)
            if (j != i) out.divergence += p[i * n + j] * std::log(p[i * n + j] / std::max(kernel(i, j) / z, 1e-300));
    return out;
}

}  // namespace tx
