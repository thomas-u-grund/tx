// The model plugin: text in, vectors or class probabilities out. llama.cpp does the computing, except in fine-tuning
// (finetune.inc), where the encoder is trained with ggml.
// A model is loaded and freed within each call, so nothing of it is left behind when Stata unloads the plugin.
#include <algorithm>
#include <cctype>
#include <chrono>
#include <cmath>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <exception>
#include <functional>
#include <map>
#include <memory>
#include <random>
#include <stdexcept>
#include <string>
#include <unordered_map>
#include <vector>

#include "stplugin.h"
#define TX_PLUGIN_NAME "txnn"
#include "../common/spi_util.hpp"
#include "ggml.h"
#include "ggml-alloc.h"
#include "ggml-backend.h"
#include "ggml-cpu.h"
#include "gguf.h"
#include "llama.h"
#include "tx/corpus.hpp"
#include "tx/explain.hpp"
#include "tx/learn.hpp"
#include "tx/store.hpp"
#include "tx/text.hpp"
#include "tx/version.hpp"

namespace {

constexpr int kSequences = 64;

struct Free {
    void operator()(llama_model* m) const { llama_model_free(m); }
    void operator()(llama_context* c) const { llama_free(c); }
};

void quiet(ggml_log_level, const char*, void*) {}

struct Model {
    std::unique_ptr<llama_model, Free> model;
    std::unique_ptr<llama_context, Free> context;
    int max_length = 0;  // tokens the model accepts
    int batch = 0;       // tokens in one forward pass
};

std::unique_ptr<llama_model, Free> load_model(const char* path, bool gpu, bool vocabulary_only) {
    static bool started = false;
    if (!started) {
        llama_backend_init();
        started = true;
    }
    llama_model_params p = llama_model_default_params();
    p.n_gpu_layers = gpu ? -1 : 0;
    p.vocab_only = vocabulary_only;
    std::unique_ptr<llama_model, Free> model(llama_model_load_from_file(path, p));
    if (!model) throw std::runtime_error(std::string("cannot load the model in ") + path);
    return model;
}

// Encoder models of the BERT family: the only kind tried so far.
void require_encoder(const llama_model* model) {
    char arch[64] = {0};
    llama_model_meta_val_str(model, "general.architecture", arch, sizeof arch);
    if (std::string(arch).find("bert") == std::string::npos)
        throw std::runtime_error(std::string("models of architecture ") + arch +
                                 " are not supported yet; use a BERT-family model");
}

Model open(const char* path, bool gpu, int threads, int max_length, enum llama_pooling_type pooling) {
    Model m;
    m.model = load_model(path, gpu, false);
    require_encoder(m.model.get());
    m.max_length = llama_model_n_ctx_train(m.model.get());
    if (max_length > 2) m.max_length = std::min(m.max_length, max_length);
    m.max_length = std::min(m.max_length, 8192);
    m.batch = std::max(1024, m.max_length);
    llama_context_params c = llama_context_default_params();
    c.n_ctx = c.n_batch = c.n_ubatch = static_cast<uint32_t>(m.batch);
    c.n_seq_max = kSequences;
    c.kv_unified = true;
    c.embeddings = true;
    c.pooling_type = pooling;
    c.n_threads = c.n_threads_batch = threads;
    c.offload_kqv = gpu;
    c.op_offload = gpu;
    m.context.reset(llama_init_from_model(m.model.get(), c));
    if (!m.context) throw std::runtime_error("cannot start the model (not enough memory?)");
    if (pooling == LLAMA_POOLING_TYPE_UNSPECIFIED && llama_pooling_type(m.context.get()) == LLAMA_POOLING_TYPE_NONE) {
        c.pooling_type = LLAMA_POOLING_TYPE_MEAN;
        m.context.reset(llama_init_from_model(m.model.get(), c));
        if (!m.context) throw std::runtime_error("cannot start the model (not enough memory?)");
    }
    return m;
}

// The class names of a classifier, made fit for variable names.
std::vector<std::string> labels(const llama_model* model) {
    const uint32_t n = llama_model_n_cls_out(model);
    std::vector<std::string> out;
    for (uint32_t k = 0; k < n; ++k) {
        const char* label = llama_model_cls_label(model, k);
        std::string s;
        for (const char* p = label; p && *p; ++p) {
            const unsigned char c = static_cast<unsigned char>(*p);
            s += c < 128 && std::isalnum(c) ? static_cast<char>(std::tolower(c)) : '_';
        }
        if (s.empty() || s.size() > 20 || s == "class" || std::find(out.begin(), out.end(), s) != out.end())
            s = "c" + std::to_string(k + 1);
        out.push_back(s);
    }
    return out;
}

// info <model>
ST_retcode info_request(int argc, char* argv[]) {
    if (argc != 2) return 198;
    const auto model = load_model(argv[1], false, false);
    require_encoder(model.get());
    std::string names;
    for (const auto& s : labels(model.get())) names += (names.empty() ? "" : " ") + s;
    return report({{"n_embd", std::to_string(llama_model_n_embd(model.get()))},
                   {"n_cls", std::to_string(llama_model_n_cls_out(model.get()))},
                   {"max_length", std::to_string(llama_model_n_ctx_train(model.get()))},
                   {"labels", names}});
}

// Tokenises each text, fills batches, runs them and hands each document's output to take. Returns 1 if the user
// pressed Break. fetch(item, text) gives the text of an item (an observation, or a changed copy of one);
// encode(text, sequences) makes one token sequence or several for a text (and says whether the text was cut);
// take(item, number of the sequence, output) receives what the model says about each.
template <class Fetch, class Encode, class Take>
ST_retcode run_sequences(Model& m, const std::vector<ST_int>& items, long long& tokens_used, long long& truncated,
                         Fetch fetch, Encode encode, Take take) {
    llama_batch batch = llama_batch_init(m.batch, 0, 1);
    struct Guard {
        llama_batch& b;
        ~Guard() { llama_batch_free(b); }
    } guard{batch};
    batch.n_tokens = 0;
    std::vector<std::pair<ST_int, int>> rows;
    std::vector<std::vector<llama_token>> sequences;
    std::string text;
    auto looked = std::chrono::steady_clock::now();

    auto flush = [&]() -> ST_retcode {
        if (rows.empty()) return 0;
        if (llama_encode(m.context.get(), batch)) throw std::runtime_error("the model failed on a batch");
        for (std::size_t s = 0; s < rows.size(); ++s) {
            const float* out = llama_get_embeddings_seq(m.context.get(), static_cast<llama_seq_id>(s));
            if (!out) throw std::runtime_error("the model returned nothing");
            if (ST_retcode rc = take(rows[s].first, rows[s].second, out)) return rc;
        }
        rows.clear();
        batch.n_tokens = 0;
        // Look for Break a few times a second: each look costs time.
        const auto now = std::chrono::steady_clock::now();
        if (now - looked < std::chrono::milliseconds(250)) return 0;
        looked = now;
        SF_poll();
        return SW_stopflag ? 1 : 0;
    };

    for (ST_int j : items) {
        if (ST_retcode rc = fetch(j, text)) return rc;
        sequences.clear();
        if (encode(text, sequences)) ++truncated;
        for (std::size_t q = 0; q < sequences.size(); ++q) {
            const std::vector<llama_token>& tokens = sequences[q];
            const int n = static_cast<int>(tokens.size());
            if (batch.n_tokens + n > m.batch || rows.size() == kSequences)
                if (ST_retcode rc = flush()) return rc;
            const auto sequence = static_cast<llama_seq_id>(rows.size());
            for (int i = 0; i < n; ++i) {
                const int at = batch.n_tokens++;
                batch.token[at] = tokens[static_cast<std::size_t>(i)];
                batch.pos[at] = i;
                batch.n_seq_id[at] = 1;
                batch.seq_id[at][0] = sequence;
                batch.logits[at] = 1;
            }
            rows.push_back({j, static_cast<int>(q)});
            tokens_used += n;
        }
    }
    return flush();
}

// The tokens of a text, without the tokens that open and close a sequence.
std::vector<llama_token> pieces(const llama_vocab* vocab, const std::string& text, std::size_t bytes, bool special) {
    std::vector<llama_token> tokens(1024);
    int n = llama_tokenize(vocab, text.data(), static_cast<int>(bytes), tokens.data(), static_cast<int>(tokens.size()), special,
                           false);
    if (n < 0) {
        tokens.resize(static_cast<std::size_t>(-n));
        n = llama_tokenize(vocab, text.data(), static_cast<int>(bytes), tokens.data(), static_cast<int>(tokens.size()), special,
                           false);
    }
    if (n < 0) throw std::runtime_error("could not split a text into tokens");
    tokens.resize(static_cast<std::size_t>(n));
    return tokens;
}

// A text beyond this many bytes would be cut anyway; tokenising all of it would only cost time.
std::size_t useful_bytes(const Model& m, const std::string& text) {
    std::size_t bytes = std::min(text.size(), static_cast<std::size_t>(m.max_length) * 32);
    while (bytes < text.size() && bytes > 0 && (static_cast<unsigned char>(text[bytes]) & 0xC0) == 0x80) --bytes;
    return bytes;
}

// the text of an observation, from the first variable
ST_retcode from_data(ST_int j, std::string& text) { return read_text(1, j, text); }

template <class Take>
ST_retcode run(Model& m, const std::vector<ST_int>& obs, long long& tokens_used, long long& truncated, Take take) {
    const llama_vocab* vocab = llama_model_get_vocab(m.model.get());
    return run_sequences(
        m, obs, tokens_used, truncated, from_data,
        [&](const std::string& text, std::vector<std::vector<llama_token>>& out) {
            const std::size_t bytes = useful_bytes(m, text);
            std::vector<llama_token> tokens = pieces(vocab, text, bytes, true);
            if (tokens.empty()) throw std::runtime_error("could not split a text into tokens");
            const bool cut = static_cast<int>(tokens.size()) > m.max_length || bytes < text.size();
            if (static_cast<int>(tokens.size()) > m.max_length) {
                tokens[static_cast<std::size_t>(m.max_length) - 1] = tokens.back();  // keep the closing token
                tokens.resize(static_cast<std::size_t>(m.max_length));
            }
            out.push_back(std::move(tokens));
            return cut;
        },
        [&](ST_int j, int, const float* out) { return take(j, out); });
}

std::vector<ST_int> selected() {
    std::vector<ST_int> obs;
    for (ST_int j = SF_in1(); j <= SF_in2(); ++j)
        if (SF_ifobs(j)) obs.push_back(j);
    return obs;
}

// embed <model> <file> <gpu 0|1> <threads> <max length> <split 0|1> <options word>...; variables text, id.
// With split a document longer than the model reads is cut into pieces that it can read, one after the other, and its
// vector is the average of the pieces' vectors, each weighted by its number of tokens. A document that fits is one
// piece and gets the same vector as without split.
ST_retcode embed_request(int argc, char* argv[]) {
    if (argc < 7) return 198;
    Model m = open(argv[1], std::strcmp(argv[3], "1") == 0, std::max(1, std::atoi(argv[4])), std::atoi(argv[5]),
                   LLAMA_POOLING_TYPE_UNSPECIFIED);
    const bool split = std::strcmp(argv[6], "1") == 0;
    tx::Embeddings e;
    for (int i = 7; i < argc; ++i) e.options += (e.options.empty() ? "" : " ") + std::string(argv[i]);
    e.dim = static_cast<uint32_t>(llama_model_n_embd(m.model.get()));
    const std::vector<ST_int> obs = selected();
    std::string text, id;
    for (ST_int j : obs) {
        ST_retcode rc = read_text(1, j, text);
        if (!rc) rc = read_value(2, j, id);
        if (rc) return rc;
        e.docs.ids.push_back(id);
        e.docs.hashes.push_back(tx::hash(text));
    }
    e.value.reserve(obs.size() * e.dim);

    const llama_vocab* vocab = llama_model_get_vocab(m.model.get());
    const bool bos = llama_vocab_get_add_bos(vocab), eos = llama_vocab_get_add_eos(vocab);
    const std::size_t ends = static_cast<std::size_t>(bos) + static_cast<std::size_t>(eos);
    if (split && m.max_length <= static_cast<int>(ends)) throw std::runtime_error("maxlength() is too small to split at");
    std::map<ST_int, std::vector<double>> weights;  // of the pieces of the documents not yet finished
    std::vector<double> sum(e.dim, 0);
    long long tokens = 0, truncated = 0, divided = 0;
    ST_int current = 0;  // the document being cut up
    const ST_retcode rc = run_sequences(
        m, obs, tokens, truncated,
        [&](ST_int j, std::string& t) {
            current = j;
            return from_data(j, t);
        },
        [&](const std::string& t, std::vector<std::vector<llama_token>>& out) {
            const std::size_t bytes = split ? t.size() : useful_bytes(m, t);
            std::vector<llama_token> all = pieces(vocab, t, bytes, true);
            if (all.empty()) throw std::runtime_error("could not split a text into tokens");
            const auto limit = static_cast<std::size_t>(m.max_length);
            const bool longer = all.size() > limit;
            if (!longer) {
                weights[current] = {1};
                out.push_back(std::move(all));
                return bytes < t.size();
            }
            if (!split) {
                all[limit - 1] = all.back();  // keep the closing token
                all.resize(limit);
                weights[current] = {1};
                out.push_back(std::move(all));
                return true;
            }
            const std::size_t first = bos ? 1 : 0, last = all.size() - (eos ? 1 : 0), room = limit - ends;
            for (std::size_t from = first; from < last; from += room) {
                std::vector<llama_token> s;
                if (bos) s.push_back(all.front());
                s.insert(s.end(), all.begin() + static_cast<std::ptrdiff_t>(from),
                         all.begin() + static_cast<std::ptrdiff_t>(std::min(last, from + room)));
                if (eos) s.push_back(all.back());
                weights[current].push_back(static_cast<double>(s.size() - ends));
                out.push_back(std::move(s));
            }
            ++divided;
            return false;
        },
        [&](ST_int j, int q, const float* out) -> ST_retcode {
            // weights[j] was filled when the document was cut up
            const std::vector<double>& w = weights.at(j);
            double norm = 0;
            for (uint32_t k = 0; k < e.dim; ++k) norm += static_cast<double>(out[k]) * out[k];
            norm = std::sqrt(norm);
            if (w.size() == 1) {
                for (uint32_t k = 0; k < e.dim; ++k)
                    e.value.push_back(norm > 0 ? static_cast<float>(out[k] / norm) : 0.f);
                weights.erase(j);
                return 0;
            }
            for (uint32_t k = 0; k < e.dim; ++k)
                sum[k] += norm > 0 ? w[static_cast<std::size_t>(q)] * out[k] / norm : 0;
            if (static_cast<std::size_t>(q) + 1 < w.size()) return 0;
            double length = 0;
            for (double v : sum) length += v * v;
            length = std::sqrt(length);
            for (double& v : sum) e.value.push_back(length > 0 ? static_cast<float>(v / length) : 0.f), v = 0;
            weights.erase(j);
            return 0;
        });
    if (rc) return rc;
    tx::save(e, argv[2]);
    return report({{"N_docs", std::to_string(obs.size())},
                   {"N_dim", std::to_string(e.dim)},
                   {"N_tokens", std::to_string(tokens)},
                   {"N_truncated", std::to_string(truncated)},
                   {"N_split", std::to_string(divided)}});
}

// From a text to the probabilities of the classes: with the model's own classes one token sequence, and with
// categories of your own (zero-shot, Yin, Hay and Roth 2019) one for every category, in which a natural language
// inference model says whether the sentence about the category follows from the text.
class Judge {
public:
    // hypotheses: empty for a classifier with classes of its own
    Judge(Model& m, const std::vector<std::string>& sentences, bool several)
        : m_(m), vocab_(llama_model_get_vocab(m.model.get())), zero_(!sentences.empty()), several_(several) {
        classes_ = static_cast<int>(llama_model_n_cls_out(m.model.get()));
        if (!zero_) {
            if (classes_ < 2) throw std::runtime_error("this model is not a classifier");
            k_ = classes_;
            return;
        }
        const std::vector<std::string> names = labels(m.model.get());
        const auto find = [&](const char* name) {
            const auto it = std::find(names.begin(), names.end(), name);
            return it == names.end() ? -1 : static_cast<int>(it - names.begin());
        };
        yes_ = find("entailment");
        no_ = find("contradiction");
        if (yes_ < 0) throw std::runtime_error("this model cannot take categories(): it needs a class named entailment");
        classes_ = static_cast<int>(names.size());
        std::size_t longest = 0;
        for (const std::string& h : sentences) {
            hypotheses_.push_back(pieces(vocab_, h, h.size(), false));
            longest = std::max(longest, hypotheses_.back().size());
        }
        room_ = m.max_length - static_cast<int>(longest) - 4;
        if (room_ < 16) throw std::runtime_error("the categories are too long for this model");
        k_ = static_cast<int>(sentences.size());
        support_.resize(sentences.size());
        against_.resize(sentences.size());
    }

    int classes() const { return k_; }

    // How many tokens a text may take, counted as fits() counts them.
    int room() const { return zero_ ? room_ : m_.max_length; }
    std::size_t count(const std::string& text, std::size_t bytes) const {
        return pieces(vocab_, text, bytes, !zero_).size();
    }

    // Returns true if the text was cut.
    bool encode(const std::string& text, std::vector<std::vector<llama_token>>& out) const {
        const std::size_t bytes = useful_bytes(m_, text);
        std::vector<llama_token> tokens = pieces(vocab_, text, bytes, !zero_);
        const bool cut = static_cast<int>(tokens.size()) > room() || bytes < text.size();
        if (!zero_) {
            if (tokens.empty()) throw std::runtime_error("could not split a text into tokens");
            if (static_cast<int>(tokens.size()) > m_.max_length) {
                tokens[static_cast<std::size_t>(m_.max_length) - 1] = tokens.back();  // keep the closing token
                tokens.resize(static_cast<std::size_t>(m_.max_length));
            }
            out.push_back(std::move(tokens));
            return cut;
        }
        const bool bos = llama_vocab_get_add_bos(vocab_), eos = llama_vocab_get_add_eos(vocab_),
                   sep = llama_vocab_get_add_sep(vocab_);
        if (static_cast<int>(tokens.size()) > room_) tokens.resize(static_cast<std::size_t>(room_));
        for (const auto& h : hypotheses_) {
            std::vector<llama_token> s;
            if (bos) s.push_back(llama_vocab_bos(vocab_));
            s.insert(s.end(), tokens.begin(), tokens.end());
            if (eos) s.push_back(llama_vocab_eos(vocab_));
            if (sep) s.push_back(llama_vocab_sep(vocab_));
            s.insert(s.end(), h.begin(), h.end());
            if (eos) s.push_back(llama_vocab_eos(vocab_));
            else if (sep) s.push_back(llama_vocab_sep(vocab_));
            out.push_back(std::move(s));
        }
        return cut;
    }

    // What the model said about sequence q of a text; true once p holds the text's probabilities.
    bool take(int q, const float* out, std::vector<double>& p) {
        p.resize(static_cast<std::size_t>(k_));
        if (!zero_) {
            const double top = *std::max_element(out, out + k_);
            double sum = 0;
            for (int c = 0; c < k_; ++c) sum += p[static_cast<std::size_t>(c)] = std::exp(out[c] - top);
            for (double& v : p) v /= sum;
            return true;
        }
        support_[static_cast<std::size_t>(q)] = out[yes_];
        // against it: the contradiction class if there is one, else all the other classes together
        double other = 0;
        if (no_ >= 0) {
            other = out[no_];
        } else {
            const double top = *std::max_element(out, out + classes_);
            double sum = 0;
            for (int c = 0; c < classes_; ++c)
                if (c != yes_) sum += std::exp(out[c] - top);
            other = top + std::log(sum);
        }
        against_[static_cast<std::size_t>(q)] = other;
        if (q != k_ - 1) return false;  // wait for all the categories of this text
        const double top = *std::max_element(support_.begin(), support_.end());
        double sum = 0;
        for (double v : support_) sum += std::exp(v - top);
        for (std::size_t c = 0; c < p.size(); ++c)
            p[c] = several_ ? 1 / (1 + std::exp(against_[c] - support_[c])) : std::exp(support_[c] - top) / sum;
        return true;
    }

private:
    Model& m_;
    const llama_vocab* vocab_;
    bool zero_, several_;
    int classes_ = 0, k_ = 0, yes_ = -1, no_ = -1, room_ = 0;
    std::vector<std::vector<llama_token>> hypotheses_;
    std::vector<double> support_, against_;
};

// Probabilities and the most probable class of every selected observation, into variables 2 to k + 2.
ST_retcode judge_data(Model& m, Judge& judge) {
    const std::vector<ST_int> obs = selected();
    long long tokens = 0, truncated = 0;
    std::vector<double> p;
    const ST_retcode rc = run_sequences(
        m, obs, tokens, truncated, from_data,
        [&](const std::string& text, std::vector<std::vector<llama_token>>& out) { return judge.encode(text, out); },
        [&](ST_int j, int q, const float* out) -> ST_retcode {
            if (!judge.take(q, out, p)) return 0;
            const int k = judge.classes();
            int best = 0;
            for (int c = 0; c < k; ++c) {
                if (p[static_cast<std::size_t>(c)] > p[static_cast<std::size_t>(best)]) best = c;
                if (SF_vstore(c + 2, j, p[static_cast<std::size_t>(c)])) return 498;
            }
            return SF_vstore(k + 2, j, best + 1) ? 498 : 0;
        });
    if (rc) return rc;
    return report({{"N", std::to_string(obs.size())},
                   {"N_tokens", std::to_string(tokens)},
                   {"N_truncated", std::to_string(truncated)}});
}

// classify <model> <gpu 0|1> <threads> <max length>; variables text, one probability per class, class.
ST_retcode classify_request(int argc, char* argv[]) {
    if (argc != 5) return 198;
    Model m = open(argv[1], std::strcmp(argv[2], "1") == 0, std::max(1, std::atoi(argv[3])), std::atoi(argv[4]),
                   LLAMA_POOLING_TYPE_RANK);
    Judge judge(m, {}, false);
    return judge_data(m, judge);
}

// zeroshot <model> <gpu 0|1> <threads> <max length> <several 0|1> <hypothesis>...
// Variables: text, one probability per hypothesis, the number of the most probable one.
ST_retcode zeroshot_request(int argc, char* argv[]) {
    if (argc < 7) return 198;  // one hypothesis is enough: with multiple each stands alone
    Model m = open(argv[1], std::strcmp(argv[2], "1") == 0, std::max(1, std::atoi(argv[3])), std::atoi(argv[4]),
                   LLAMA_POOLING_TYPE_RANK);
    Judge judge(m, std::vector<std::string>(argv + 6, argv + argc), std::strcmp(argv[5], "1") == 0);
    return judge_data(m, judge);
}

std::string global_text(const char* name) {
    std::vector<char> buf(1u << 16, 0);
    auto n = buffer(name);
    SF_macro_use(n.data(), buf.data(), static_cast<ST_int>(buf.size() - 1));
    return buf.data();
}

// explain <model> <gpu 0|1> <threads> <max length> <method> <samples> <seed> <class, 0: the predicted one>
// <several 0|1> <hypothesis>...; variable text. Global TX_ARG: the file for one line per word.
ST_retcode explain_request(int argc, char* argv[]) {
    if (argc < 10) return 198;
    Model m = open(argv[1], std::strcmp(argv[2], "1") == 0, std::max(1, std::atoi(argv[3])), std::atoi(argv[4]),
                   LLAMA_POOLING_TYPE_RANK);
    const std::string method = argv[5];
    const auto samples = static_cast<std::size_t>(std::strtoull(argv[6], nullptr, 10));
    const std::uint64_t seed = std::strtoull(argv[7], nullptr, 10);
    const int chosen = std::atoi(argv[8]);
    Judge judge(m, std::vector<std::string>(argv + 10, argv + argc), std::strcmp(argv[9], "1") == 0);
    if (chosen < 0 || chosen > judge.classes()) return 198;

    std::FILE* file = std::fopen(global_text("TX_ARG").c_str(), "wb");
    if (!file) throw std::runtime_error("cannot write a temporary file");
    std::unique_ptr<std::FILE, int (*)(std::FILE*)> closer(file, std::fclose);
    std::fprintf(file, "obs\tposition\tword\tweight\tclass\tp\tbaseline\tr2\n");
    const auto number = [](double x) {
        char text[32] = ".";
        if (std::isfinite(x)) std::snprintf(text, sizeof text, "%.10g", x);
        return std::string(text);
    };

    const std::vector<ST_int> obs = selected();
    long long tokens = 0, truncated = 0, words = 0, unused = 0, documents = 0;
    std::size_t evaluations = 0;
    std::string text;
    std::vector<tx::Piece> split;
    for (ST_int j : obs) {
        if (ST_retcode rc = read_text(1, j, text)) return rc;
        // the words of the document: what is taken out, one by one; punctuation stays
        tx::split(text, true, split);
        std::vector<tx::Piece> units;
        for (const tx::Piece& x : split)
            if (x.kind != tx::Kind::punct) units.push_back(x);
        // only the words the model can read: the text ends after the last of them
        const auto end_of = [&](std::size_t n) { return static_cast<std::size_t>(units[n - 1].start) + units[n - 1].length; };
        const bool whole = useful_bytes(m, text) == text.size() &&
                           judge.count(text, text.size()) <= static_cast<std::size_t>(judge.room());
        if (!whole) {
            ++truncated;
            std::size_t low = 0, high = units.size();
            while (low < high) {
                const std::size_t mid = (low + high + 1) / 2;
                const std::size_t end = end_of(mid);
                if (end <= useful_bytes(m, text) && judge.count(text, end) <= static_cast<std::size_t>(judge.room()))
                    low = mid;
                else
                    high = mid - 1;
            }
            units.resize(low);
            text.resize(low ? end_of(low) : 0);
        }
        words += static_cast<long long>(units.size());
        if (units.empty()) {
            ++unused;
            continue;
        }

        // the probabilities of the copies of the text described by the masks
        std::vector<std::vector<double>> answers;
        std::vector<std::string> copies;
        const auto score = [&](const std::vector<tx::Mask>& masks, std::vector<std::vector<double>>& out) {
            copies.clear();
            std::vector<ST_int> items;
            for (const tx::Mask& mask : masks) {
                std::string copy;
                std::size_t at = 0;
                for (std::size_t i = 0; i < units.size(); ++i) {
                    if (mask[i]) continue;
                    std::size_t from = units[i].start;
                    const std::size_t to = from + units[i].length;
                    if (from > at && text[from - 1] == ' ') --from;  // and the blank before it
                    copy.append(text, at, from - at);
                    at = to;
                }
                copy.append(text, at, std::string::npos);
                items.push_back(static_cast<ST_int>(copies.size()));
                copies.push_back(std::move(copy));
            }
            out.assign(masks.size(), {});
            std::vector<double> p;
            long long cut = 0;
            const ST_retcode rc = run_sequences(
                m, items, tokens, cut,
                [&](ST_int i, std::string& t) -> ST_retcode {
                    t = copies[static_cast<std::size_t>(i)];
                    return 0;
                },
                [&](const std::string& t, std::vector<std::vector<llama_token>>& s) { return judge.encode(t, s); },
                [&](ST_int i, int q, const float* o) -> ST_retcode {
                    if (judge.take(q, o, p)) out[static_cast<std::size_t>(i)] = p;
                    return 0;
                });
            return rc;
        };
        // the class explained: the one asked for, or the most probable with every word
        std::vector<std::vector<double>> full;
        if (ST_retcode rc = score({tx::Mask(units.size(), 1)}, full)) return rc;
        const int target = chosen ? chosen - 1
                                  : static_cast<int>(std::max_element(full[0].begin(), full[0].end()) - full[0].begin());
        struct Stopped {};
        const tx::MaskScore one = [&](const std::vector<tx::Mask>& masks) {
            if (score(masks, answers)) throw Stopped{};
            std::vector<double> p;
            for (const auto& a : answers) p.push_back(a[static_cast<std::size_t>(target)]);
            return p;
        };
        tx::Attribution found;
        try {
            // a seed of its own for every document, so that leaving others out changes nothing
            const std::uint64_t own = seed ^ tx::hash(text);
            if (method == "occlusion") found = tx::occlusion(units.size(), one, 64);
            else if (method == "lime") found = tx::lime(units.size(), samples, own, one, 64);
            else found = tx::shapley(units.size(), samples, own, one, 64);
        } catch (const Stopped&) {
            return 1;
        }
        evaluations += found.evaluations;
        ++documents;
        for (std::size_t i = 0; i < units.size(); ++i)
            std::fprintf(file, "%d\t%zu\t%.*s\t%.10g\t%d\t%.10g\t%s\t%s\n", static_cast<int>(j), i + 1,
                         static_cast<int>(units[i].length), text.data() + units[i].start, found.weight[i], target + 1,
                         found.full, number(found.none).c_str(), number(found.r2).c_str());
    }
    return report({{"N", std::to_string(documents)},
                   {"N_words", std::to_string(words)},
                   {"N_truncated", std::to_string(truncated)},
                   {"N_empty", std::to_string(unused)},
                   {"N_evaluations", std::to_string(evaluations)}});
}

#include "finetune.inc"

}  // namespace

STDLL stata_call(int argc, char* argv[]) {
    try {
        if (argc < 1) return 198;
        const std::string request = argv[0];
        llama_log_set(quiet, nullptr);  // before anything that touches the GPU
        ggml_log_set(quiet, nullptr);
        if (request == "version")
            return report({{"protocol", std::to_string(tx::kProtocol)}});
        if (request == "info") return info_request(argc, argv);
        if (request == "embed") return embed_request(argc, argv);
        if (request == "classify") return classify_request(argc, argv);
        if (request == "zeroshot") return zeroshot_request(argc, argv);
        if (request == "explain") return explain_request(argc, argv);
        if (request == "finetune") return finetune_request(argc, argv);
        error("unknown request " + request);
        return 198;
    } catch (const std::exception& e) {
        error(e.what());
        return 498;
    } catch (...) {
        error("unknown failure");
        return 498;
    }
}
