// Throwaway: llama.cpp inside a Stata plugin. Not product code.
#include <chrono>
#include <cmath>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <string>
#include <vector>

#include "llama.h"
#include "stplugin.h"

static llama_model* model = nullptr;
static llama_context* ctx = nullptr;
static bool rank_pooling = false;
static int kBatch = 1024;  // tokens per forward pass

static void quiet(ggml_log_level, const char*, void*) {}
static double now() {
    return std::chrono::duration<double>(std::chrono::steady_clock::now().time_since_epoch()).count();
}
static void put(const char* name, double value) {
    char n[64], v[64];
    std::snprintf(n, sizeof n, "_%s", name);
    std::snprintf(v, sizeof v, "%.10g", value);
    SF_macro_save(n, v);
}
static void release() {
    if (ctx) llama_free(ctx);
    if (model) llama_model_free(model);
    ctx = nullptr;
    model = nullptr;
}

static bool read_text(ST_int j, std::string& out) {
    if (SF_var_is_strl(1)) {
        const ST_int len = SF_sdatalen(1, j);
        if (len < 0) return false;
        std::vector<char> buf(static_cast<size_t>(len) + 1);
        if (SF_strldata(1, j, buf.data(), len + 1) < 0) return false;
        out.assign(buf.data(), static_cast<size_t>(len));
    } else {
        char buf[2046];
        if (SF_sdata(1, j, buf)) return false;
        out = buf;
    }
    return true;
}

// load <gpu 0|1> <rank 0|1> <threads> ; the path is the second argument
static int load(int argc, char* argv[]) {
    if (argc < 5) return 198;
    release();
    kBatch = argc > 5 ? std::atoi(argv[5]) : 1024;
    llama_log_set(quiet, nullptr);
    llama_backend_init();
    llama_model_params mp = llama_model_default_params();
    const bool gpu = std::strcmp(argv[2], "1") == 0;
    mp.n_gpu_layers = gpu ? -1 : 0;
    model = llama_model_load_from_file(argv[1], mp);
    if (!model) return 601;
    rank_pooling = std::strcmp(argv[3], "1") == 0;
    llama_context_params cp = llama_context_default_params();
    cp.n_ctx = cp.n_batch = cp.n_ubatch = kBatch;
    cp.n_seq_max = 64;
    cp.kv_unified = true;
    cp.embeddings = true;
    cp.pooling_type = rank_pooling ? LLAMA_POOLING_TYPE_RANK : LLAMA_POOLING_TYPE_MEAN;
    cp.n_threads = cp.n_threads_batch = std::atoi(argv[4]);
    cp.offload_kqv = gpu;
    cp.op_offload = gpu;
    ctx = llama_init_from_model(model, cp);
    if (!ctx) return 498;
    // Stata unloads plugins (clear all, program drop, exit). ggml's Metal cleanup aborts, taking Stata
    // with it, if a model is still loaded. A handler registered after ggml's own statics runs before them.
    static bool registered = false;
    if (!registered) registered = std::atexit(release) == 0;
    put("n_embd", llama_model_n_embd(model));
    put("n_cls", llama_model_n_cls_out(model));
    return 0;
}

// run <maxlen> : variable 1 = text, 2 = token count, 3... = embedding or class probabilities
static int run(int argc, char* argv[]) {
    if (!ctx || argc < 2) return 498;
    const int maxlen = std::atoi(argv[1]);
    const llama_vocab* vocab = llama_model_get_vocab(model);
    const int dim = rank_pooling ? static_cast<int>(llama_model_n_cls_out(model)) : llama_model_n_embd(model);
    llama_batch batch = llama_batch_init(kBatch, 0, 1);
    std::vector<ST_int> rows;
    batch.n_tokens = 0;
    std::vector<llama_token> tok(32768);
    std::string text;
    double tokens = 0;

    auto flush = [&]() -> int {
        if (rows.empty()) return 0;
        if (llama_encode(ctx, batch)) return 498;
        for (size_t s = 0; s < rows.size(); ++s) {
            const float* e = llama_get_embeddings_seq(ctx, static_cast<llama_seq_id>(s));
            if (!e) return 498;
            double norm = 0;
            if (rank_pooling) {  // softmax of the class logits
                double top = e[0];
                for (int k = 1; k < dim; ++k) top = e[k] > top ? e[k] : top;
                for (int k = 0; k < dim; ++k) norm += std::exp(e[k] - top);
                for (int k = 0; k < dim; ++k)
                    if (SF_vstore(3 + k, rows[s], std::exp(e[k] - top) / norm)) return 498;
            } else {  // unit length
                for (int k = 0; k < dim; ++k) norm += static_cast<double>(e[k]) * e[k];
                norm = std::sqrt(norm);
                for (int k = 0; k < dim; ++k)
                    if (SF_vstore(3 + k, rows[s], e[k] / norm)) return 498;
            }
        }
        rows.clear();
        batch.n_tokens = 0;
        return 0;
    };

    int rc = 0;
    const double t0 = now();
    for (ST_int j = SF_in1(); j <= SF_in2() && !rc; ++j) {
        if (!read_text(j, text)) { rc = 498; break; }
        int n = llama_tokenize(vocab, text.data(), static_cast<int>(text.size()), tok.data(),
                               static_cast<int>(tok.size()), true, false);
        if (n <= 0) { rc = 498; break; }
        if (n > maxlen) { tok[maxlen - 1] = tok[n - 1]; n = maxlen; }  // keep the closing token
        if (batch.n_tokens + n > kBatch || rows.size() == 64) rc = flush();
        if (rc) break;
        const llama_seq_id seq = static_cast<llama_seq_id>(rows.size());
        for (int i = 0; i < n; ++i) {
            const int at = batch.n_tokens++;
            batch.token[at] = tok[i];
            batch.pos[at] = i;
            batch.n_seq_id[at] = 1;
            batch.seq_id[at][0] = seq;
            batch.logits[at] = 1;
        }
        rows.push_back(j);
        tokens += n;
        if (SF_vstore(2, j, n)) rc = 498;
    }
    if (!rc) rc = flush();
    llama_batch_free(batch);
    put("secs", now() - t0);
    put("tokens", tokens);
    return rc;
}

STDLL stata_call(int argc, char* argv[]) {
    try {
        if (argc < 1) return 198;
        if (std::strcmp(argv[0], "load") == 0) return load(argc, argv);
        if (std::strcmp(argv[0], "run") == 0) return run(argc, argv);
        if (std::strcmp(argv[0], "free") == 0) { release(); return 0; }
        return 198;
    } catch (const std::exception& e) {
        char m[512];
        std::snprintf(m, sizeof m, "spike: %s\n", e.what());
        SF_error(m);
        return 498;
    }
}
