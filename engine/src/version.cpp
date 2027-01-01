#include "tx/version.hpp"

#include <thread>

namespace tx {

std::string platform() {
#if defined(_WIN32)
    std::string os = "windows";
#elif defined(__APPLE__)
    std::string os = "macos";
#else
    std::string os = "linux";
#endif
#if defined(__aarch64__) || defined(_M_ARM64)
    return os + "-arm64";
#else
    return os + "-x86_64";
#endif
}

unsigned hardware_threads() {
    const unsigned n = std::thread::hardware_concurrency();
    return n == 0 ? 1 : n;  // the standard allows 0 for "unknown"
}

}  // namespace tx
