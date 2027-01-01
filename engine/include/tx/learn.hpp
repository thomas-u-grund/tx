// The parts of fine-tuning that need no model: who is held out, class weights and measures of fit.
#pragma once
#include <cstddef>
#include <cstdint>
#include <vector>

namespace tx {

// Returns 1 for the documents held out for validation, 0 for those learnt from. Without groups, the share is taken
// within every class (label 0 .. classes-1). With groups, whole groups are drawn until the share of documents is
// reached; group is then one number per document. Something is always left to learn from.
std::vector<char> hold_out(const std::vector<int>& label, const std::vector<long long>& group, int classes, double share,
                           std::uint64_t seed);

// One weight per class: all 1, or (balanced) documents / (classes * documents of the class), so that every class
// counts equally. A class with no documents gets 0.
std::vector<double> class_weights(const std::vector<int>& label, int classes, bool balanced);

// The mean over the classes of F1; a class neither observed nor predicted is left out.
double macro_f1(const std::vector<int>& truth, const std::vector<int>& predicted, int classes);

}  // namespace tx
