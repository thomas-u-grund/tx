// Lets topics_bertopic.py call single steps of the engine:  topics_tool hdbscan|umap <n> <dim> <points> <out>
#include <cstdio>
#include <cstdlib>
#include <fstream>
#include <string>

#include "tx/topics.hpp"

int main(int argc, char* argv[]) {
    if (argc != 6 && argc != 7) return 2;  // the last one: seed
    using namespace tx::topics;
    Points x;
    x.n = std::strtoull(argv[2], nullptr, 10);
    x.dim = std::strtoull(argv[3], nullptr, 10);
    x.value.resize(x.n * x.dim);
    std::ifstream(argv[4], std::ios::binary)
        .read(reinterpret_cast<char*>(x.value.data()), static_cast<std::streamsize>(x.value.size() * sizeof(float)));
    std::ofstream out(argv[5], std::ios::binary);
    Options o;
    o.threads = 8;
    if (argc == 7) o.seed = std::strtoull(argv[6], nullptr, 10);
    if (std::string(argv[1]) == "hdbscan") {
        const auto label = hdbscan(x, o.min_size, o.threads, {});
        out.write(reinterpret_cast<const char*>(label.data()), static_cast<std::streamsize>(label.size() * sizeof(int)));
    } else {
        const Points y = umap(x, umap_neighbours(x, o, o.seed, {}), o, {});
        out.write(reinterpret_cast<const char*>(y.value.data()), static_cast<std::streamsize>(y.value.size() * sizeof(float)));
    }
    return 0;
}
