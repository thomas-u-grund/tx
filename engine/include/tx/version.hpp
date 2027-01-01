#pragma once
#include <string>

// Engine API. No Stata headers anywhere under engine/.
namespace tx {

// Raise when the request or result layout between ado files and plugin changes.
constexpr int kProtocol = 16;
constexpr const char* kVersion = "0.9.0";

std::string platform();
unsigned hardware_threads();

}  // namespace tx
