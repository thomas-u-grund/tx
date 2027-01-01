// Fine-tuning a BERT-type encoder on the user's own codes: included by txnn_plugin.cpp, which has the headers.
//
// llama.cpp computes a model; it cannot train a classifier (its training loop predicts the next token). So the
// encoder is written out here in ggml operations that have derivatives, read from and written back to the same GGUF
// tensors, with a new classification head, and trained by AdamW on the CPU. One document is one graph, so nothing is
// padded and memory does not grow with the number of documents. Outside training the graph computes what llama.cpp
// computes, so the accuracy reported here is what tx classify gives with the saved model.

struct Gguf {
    void operator()(gguf_context* c) const { gguf_free(c); }
    void operator()(ggml_context* c) const { ggml_free(c); }
    void operator()(ggml_backend_buffer* b) const { ggml_backend_buffer_free(b); }
    void operator()(ggml_backend_sched* s) const { ggml_backend_sched_free(s); }
    void operator()(ggml_backend* b) const { ggml_backend_free(b); }
};

// The numbers of one tensor: the value, and what AdamW remembers of it.
struct Weight {
    std::vector<float> value, grad, m, v;
    int64_t ne0 = 0, ne1 = 1;
    bool trained = false;
    bool decay = false;  // weight matrices, not biases and norms
    bool head = false;   // the new layer on top, with its own learning rate
    ggml_tensor* node = nullptr;
};

struct Source {
    std::unique_ptr<ggml_context, Gguf> data;
    std::unique_ptr<gguf_context, Gguf> file;

    explicit Source(const char* path) {
        ggml_context* c = nullptr;
        gguf_init_params p = {false, &c};
        file.reset(gguf_init_from_file(path, p));
        data.reset(c);
        if (!file || !data) throw std::runtime_error(std::string("cannot read the model in ") + path);
    }
    int64_t key(const std::string& name) const { return gguf_find_key(file.get(), name.c_str()); }
    uint32_t number(const std::string& name) const {
        const int64_t k = key(name);
        if (k < 0) throw std::runtime_error("the model does not say its " + name);
        return gguf_get_val_u32(file.get(), k);
    }
    ggml_tensor* tensor(const std::string& name) const { return ggml_get_tensor(data.get(), name.c_str()); }
    // the values as 32-bit floats, whatever they are stored as
    std::vector<float> floats(const ggml_tensor* t) const {
        std::vector<float> out(static_cast<std::size_t>(ggml_nelements(t)));
        if (t->type == GGML_TYPE_F32) {
            std::memcpy(out.data(), t->data, out.size() * sizeof(float));
        } else {
            const ggml_type_traits* traits = ggml_get_type_traits(t->type);
            if (!traits->to_float) throw std::runtime_error("the model's numbers are stored in a way tx cannot read");
            traits->to_float(t->data, out.data(), ggml_nelements(t));
        }
        return out;
    }
};

struct Settings {
    int threads = 1, max_length = 0, epochs = 4, batch = 16, layers = 9999;
    double rate = 5e-5, head_rate = 1e-3, share = .2, decay = .01, dropout = .1;
    bool balance = false;
    std::uint64_t seed = 1;
};

class Encoder {
public:
    Encoder(const Source& src, int classes, const Settings& s) : src_(src), k_(classes) {
        const int64_t arch = src.key("general.architecture");
        if (arch < 0 || std::string(gguf_get_val_str(src.file.get(), arch)) != "bert")
            throw std::runtime_error("only models of architecture bert (BERT, MiniLM, RoBERTa and DistilBERT converted "
                                     "to it) can be fine-tuned");
        d_ = src.number("bert.embedding_length");
        layers_ = static_cast<int>(src.number("bert.block_count"));
        heads_ = static_cast<int>(src.number("bert.attention.head_count"));
        length_ = static_cast<int>(src.number("bert.context_length"));
        const int64_t eps = src.key("bert.attention.layer_norm_epsilon");
        eps_ = eps >= 0 ? gguf_get_val_f32(src.file.get(), eps) : 1e-12f;
        const int64_t pooling = src.key("bert.pooling_type");
        mean_ = pooling >= 0 && gguf_get_val_u32(src.file.get(), pooling) == LLAMA_POOLING_TYPE_MEAN;
        top_ = std::max(0, std::min(s.layers, layers_));
        const bool embeddings = top_ == layers_ && top_ > 0;

        const ggml_tensor* words = src.tensor("token_embd.weight");
        if (!words || words->ne[0] != d_) throw std::runtime_error("the model has no word embeddings");
        vocabulary_ = words->ne[1];
        words_ = src.floats(words);
        words_trained_ = embeddings;

        add("position_embd.weight", embeddings, false);
        add("token_embd_norm.weight", embeddings, false);
        add("token_embd_norm.bias", embeddings, false);
        if (const ggml_tensor* types = src.tensor("token_types.weight")) {
            const std::vector<float> all = src.floats(types);
            type_.assign(all.begin(), all.begin() + d_);  // every token belongs to the first text
        }
        static const char* const matrices[] = {"attn_q", "attn_k", "attn_v", "attn_output", "ffn_up", "ffn_down"};
        for (int l = 0; l < layers_; ++l) {
            const bool train = l >= layers_ - top_;
            const std::string at = "blk." + std::to_string(l) + ".";
            for (const char* name : matrices) {
                add(at + name + ".weight", train, true);
                add(at + name + ".bias", train, false, src.tensor(at + name + ".bias") == nullptr);
            }
            for (const char* name : {"attn_output_norm", "layer_output_norm"}) {
                add(at + name + ".weight", train, false);
                add(at + name + ".bias", train, false);
            }
        }
        // a new head, as BertForSequenceClassification has: a layer with tanh, then one value for each class
        std::mt19937_64 rng(s.seed);
        head("cls.weight", d_, d_, rng);
        head("cls.bias", d_, 1, rng);
        head("cls.output.weight", d_, k_, rng);
        head("cls.output.bias", k_, 1, rng);
        place();

        backends();
    }

    int length() const { return length_; }
    int64_t vocabulary() const { return vocabulary_; }

    // The class probabilities of one document. With a target, also the gradient of -weight * log p(target).
    std::vector<double> pass(const std::vector<llama_token>& tokens, int target, double weight, const Settings& s,
                             std::mt19937_64* dropout) {
        const bool train = target >= 0;
        const int64_t n = static_cast<int64_t>(tokens.size());
        const std::size_t size = 16384;
        const std::size_t memory = 4 * size * ggml_tensor_overhead() + 2 * ggml_graph_overhead_custom(size, true);
        std::unique_ptr<ggml_context, Gguf> ctx(ggml_init({memory, nullptr, true}));
        ggml_context* c = ctx.get();

        ggml_tensor* words = ggml_new_tensor_2d(c, GGML_TYPE_F32, d_, n);
        ggml_set_input(words);
        if (train && words_trained_) ggml_set_param(words);
        ggml_tensor* type = ggml_new_tensor_1d(c, GGML_TYPE_F32, d_);
        ggml_set_input(type);

        ggml_tensor* x = ggml_add(c, words, ggml_view_2d(c, at("position_embd.weight"), d_, n, d_ * sizeof(float), 0));
        x = ggml_add(c, x, ggml_repeat(c, type, x));
        x = norm(c, x, "token_embd_norm");

        const int64_t h = d_ / heads_;
        const float scale = 1.f / std::sqrt(static_cast<float>(h));
        const auto split = [&](ggml_tensor* t) {  // (d, n) -> (h, n, heads)
            return ggml_cont(c, ggml_permute(c, ggml_reshape_3d(c, t, h, heads_, n), 0, 2, 1, 3));
        };
        for (int l = 0; l < layers_; ++l) {
            const std::string name = "blk." + std::to_string(l) + ".";
            ggml_tensor* q = split(linear(c, x, name + "attn_q"));
            ggml_tensor* k = split(linear(c, x, name + "attn_k"));
            // the values are laid out in one step, (n, h, heads): ggml cannot take the derivative of a copy of a copy
            ggml_tensor* v = ggml_cont(c, ggml_permute(c, ggml_reshape_3d(c, linear(c, x, name + "attn_v"), h, heads_, n),
                                                        1, 2, 0, 3));
            ggml_tensor* share = ggml_soft_max(c, ggml_scale(c, ggml_mul_mat(c, k, q), scale));  // (n keys, n, heads)
            ggml_tensor* out = ggml_mul_mat(c, v, share);                                        // (h, n, heads)
            // ggml's derivatives want contiguous input; a reshape, which makes it so, goes before every permutation
            out = ggml_permute(c, ggml_reshape_3d(c, out, h, n, heads_), 0, 2, 1, 3);
            out = ggml_reshape_2d(c, ggml_cont(c, out), d_, n);
            x = norm(c, ggml_add(c, linear(c, out, name + "attn_output"), x), name + "attn_output_norm");
            ggml_tensor* up = linear(c, x, name + "ffn_up");
            up = train ? gelu_tanh(c, up) : ggml_gelu_erf(c, up);
            x = norm(c, ggml_add(c, linear(c, up, name + "ffn_down"), x), name + "layer_output_norm");
        }

        // one vector for the document: the first token, or the average if the model is one that averages
        ggml_tensor* pooled;
        if (mean_) {
            pooled = ggml_transpose(c, ggml_reshape_2d(c, x, d_, n));  // the reshape: as above
            pooled = ggml_mean(c, ggml_cont(c, pooled));              // (1, d)
            pooled = ggml_reshape_2d(c, pooled, d_, 1);
        } else {
            pooled = ggml_cont(c, ggml_view_2d(c, x, d_, 1, x->nb[1], 0));
        }
        ggml_tensor* mask = nullptr;
        if (train && s.dropout > 0) {
            mask = ggml_new_tensor_2d(c, GGML_TYPE_F32, d_, 1);
            ggml_set_input(mask);
            pooled = ggml_mul(c, pooled, mask);
        }
        ggml_tensor* dense = ggml_add(c, ggml_mul_mat(c, at("cls.weight"), pooled), at("cls.bias"));
        dense = ggml_tanh(c, dense);
        ggml_tensor* logits = ggml_add(c, ggml_mul_mat(c, at("cls.output.weight"), dense), at("cls.output.bias"));
        ggml_set_output(logits);

        ggml_cgraph* graph = ggml_new_graph_custom(c, size, train);
        ggml_tensor* wanted = nullptr;
        if (train) {
            wanted = ggml_new_tensor_2d(c, GGML_TYPE_F32, k_, 1);
            ggml_set_input(wanted);
            ggml_tensor* p = ggml_soft_max(c, logits);
            ggml_tensor* log = ggml_log(c, ggml_scale_bias(c, p, 1.f, 1e-12f));
            ggml_tensor* loss = ggml_neg(c, ggml_sum(c, ggml_mul(c, log, wanted)));
            ggml_set_loss(loss);
            ggml_set_output(loss);
            ggml_build_forward_expand(graph, loss);
            ggml_build_backward_expand(c, graph, nullptr);
            for (auto& w : weights_)
                if (w.second.trained)
                    if (ggml_tensor* g = ggml_graph_get_grad(graph, w.second.node)) ggml_set_output(g);
            if (words_trained_)
                if (ggml_tensor* g = ggml_graph_get_grad(graph, words)) ggml_set_output(g);
        } else {
            ggml_build_forward_expand(graph, logits);
        }

        ggml_backend_sched_reset(sched_.get());
        if (!ggml_backend_sched_alloc_graph(sched_.get(), graph))
            throw std::runtime_error("not enough memory to train on a document; set a smaller maxlength()");
        if (train) ggml_graph_reset(graph);

        std::vector<float> embedded(static_cast<std::size_t>(d_ * n));
        for (int64_t i = 0; i < n; ++i) {
            const llama_token t = tokens[static_cast<std::size_t>(i)];
            if (t < 0 || t >= vocabulary_) throw std::runtime_error("a token outside the model's vocabulary");
            std::memcpy(&embedded[static_cast<std::size_t>(i * d_)], &words_[static_cast<std::size_t>(t * d_)],
                        static_cast<std::size_t>(d_) * sizeof(float));
        }
        ggml_backend_tensor_set(words, embedded.data(), 0, embedded.size() * sizeof(float));
        std::vector<float> zero(static_cast<std::size_t>(d_), 0.f);
        ggml_backend_tensor_set(type, type_.empty() ? zero.data() : type_.data(), 0, zero.size() * sizeof(float));
        if (mask) {
            std::vector<float> keep(static_cast<std::size_t>(d_));
            const float up = static_cast<float>(1 / (1 - s.dropout));
            for (float& v : keep) v = static_cast<double>((*dropout)() >> 11) * 0x1.0p-53 < s.dropout ? 0.f : up;
            ggml_backend_tensor_set(mask, keep.data(), 0, keep.size() * sizeof(float));
        }
        if (wanted) {
            std::vector<float> one(static_cast<std::size_t>(k_), 0.f);
            one[static_cast<std::size_t>(target)] = static_cast<float>(weight);
            ggml_backend_tensor_set(wanted, one.data(), 0, one.size() * sizeof(float));
        }
        if (ggml_backend_sched_graph_compute(sched_.get(), graph) != GGML_STATUS_SUCCESS)
            throw std::runtime_error("the computation failed");

        std::vector<float> z(static_cast<std::size_t>(k_));
        ggml_backend_tensor_get(logits, z.data(), 0, z.size() * sizeof(float));
        const float top = *std::max_element(z.begin(), z.end());
        std::vector<double> p(z.size());
        double sum = 0;
        for (std::size_t i = 0; i < z.size(); ++i) sum += p[i] = std::exp(static_cast<double>(z[i] - top));
        for (double& v : p) v /= sum;

        if (train) {
            for (auto& entry : weights_) {
                Weight& w = entry.second;
                if (!w.trained) continue;
                if (const ggml_tensor* g = ggml_graph_get_grad(graph, w.node)) {
                    std::vector<float> got(w.value.size());
                    ggml_backend_tensor_get(g, got.data(), 0, got.size() * sizeof(float));
                    for (std::size_t i = 0; i < got.size(); ++i) w.grad[i] += got[i];
                }
            }
            if (words_trained_) {
                if (const ggml_tensor* g = ggml_graph_get_grad(graph, words)) {
                    std::vector<float> got(embedded.size());
                    ggml_backend_tensor_get(g, got.data(), 0, got.size() * sizeof(float));
                    for (int64_t i = 0; i < n; ++i) {
                        Row& row = rows_[tokens[static_cast<std::size_t>(i)]];
                        if (row.grad.empty()) row.resize(static_cast<std::size_t>(d_));
                        for (int64_t j = 0; j < d_; ++j)
                            row.grad[static_cast<std::size_t>(j)] += got[static_cast<std::size_t>(i * d_ + j)];
                        row.used = true;
                    }
                }
            }
        }
        return p;
    }

    // One step of AdamW on the gradients gathered, divided by the weight of the documents they came from.
    // factor scales the learning rates (warm-up and decline).
    void step(double total, double factor, const Settings& s) {
        if (!(total > 0)) return;
        double squares = 0;
        for (const auto& entry : weights_)
            if (entry.second.trained)
                for (float g : entry.second.grad) squares += static_cast<double>(g) * g;
        for (const auto& entry : rows_)
            if (entry.second.used)
                for (float g : entry.second.grad) squares += static_cast<double>(g) * g;
        const double norm = std::sqrt(squares) / total;
        const double clip = norm > 1 ? 1 / norm : 1;  // no step follows a gradient longer than 1
        const double by = clip / total;
        ++steps_;
        const double first = 1 - std::pow(.9, steps_), second = 1 - std::pow(.999, steps_);
        const auto update = [&](float& value, float& gradient, float& m, float& v, double rate, double decay) {
            const double g = gradient * by;
            gradient = 0;
            m = static_cast<float>(.9 * m + .1 * g);
            v = static_cast<float>(.999 * v + .001 * g * g);
            value = static_cast<float>(value - rate * ((m / first) / (std::sqrt(v / second) + 1e-8) + decay * value));
        };
        for (auto& entry : weights_) {
            Weight& w = entry.second;
            if (!w.trained) continue;
            const double rate = factor * (w.head ? s.head_rate : s.rate);
            for (std::size_t i = 0; i < w.value.size(); ++i)
                update(w.value[i], w.grad[i], w.m[i], w.v[i], rate, w.decay ? s.decay : 0);
        }
        // only the words of this batch move
        for (auto& entry : rows_) {
            Row& row = entry.second;
            if (!row.used) continue;
            float* value = &words_[static_cast<std::size_t>(entry.first) * static_cast<std::size_t>(d_)];
            for (std::size_t j = 0; j < row.grad.size(); ++j)
                update(value[j], row.grad[j], row.m[j], row.v[j], factor * s.rate, s.decay);
            row.used = false;
        }
    }

    void keep_best() {
        best_.clear();
        for (const auto& entry : weights_)
            if (entry.second.trained) best_[entry.first] = entry.second.value;
        if (words_trained_) best_["token_embd.weight"] = words_;
    }
    void restore_best() {
        for (auto& entry : weights_)
            if (entry.second.trained) entry.second.value = best_.at(entry.first);  // in place: the tensors point here
        if (words_trained_) words_ = best_.at("token_embd.weight");
    }

    // The base model with the trained weights, the new head and the names of the classes.
    void save(const std::string& path, const std::vector<std::string>& labels, const std::string& note) {
        std::unique_ptr<gguf_context, Gguf> out(gguf_init_empty());
        gguf_set_kv(out.get(), src_.file.get());
        std::vector<const char*> names;
        for (const auto& l : labels) names.push_back(l.c_str());
        gguf_set_arr_str(out.get(), "bert.classifier.output_labels", names.data(), names.size());
        gguf_set_val_str(out.get(), "bert.classifier.activation", "tanh");
        gguf_set_val_u32(out.get(), "bert.classifier.pooling_type",
                         mean_ ? LLAMA_POOLING_TYPE_MEAN : LLAMA_POOLING_TYPE_CLS);
        gguf_set_val_str(out.get(), "tx.finetune", note.c_str());

        std::size_t count = static_cast<std::size_t>(gguf_get_n_tensors(src_.file.get())) + 8;
        std::unique_ptr<ggml_context, Gguf> ctx(ggml_init({count * ggml_tensor_overhead(), nullptr, true}));
        const auto put = [&](const char* name, int dims, int64_t ne0, int64_t ne1, float* data) {
            ggml_tensor* t = dims == 1 ? ggml_new_tensor_1d(ctx.get(), GGML_TYPE_F32, ne0 * ne1)
                                       : ggml_new_tensor_2d(ctx.get(), GGML_TYPE_F32, ne0, ne1);
            ggml_set_name(t, name);
            t->data = data;
            gguf_add_tensor(out.get(), t);
        };
        for (int64_t i = 0; i < gguf_get_n_tensors(src_.file.get()); ++i) {
            const std::string name = gguf_get_tensor_name(src_.file.get(), i);
            if (name.rfind("cls.", 0) == 0) continue;  // a head the base model had
            const ggml_tensor* from = src_.tensor(name);
            const auto it = weights_.find(name);
            if (name == "token_embd.weight" && words_trained_) {
                put(name.c_str(), 2, d_, vocabulary_, words_.data());
            } else if (it != weights_.end() && it->second.trained) {
                put(name.c_str(), ggml_n_dims(from), from->ne[0], from->ne[1], it->second.value.data());
            } else {
                gguf_add_tensor(out.get(), from);
            }
        }
        for (const char* name : {"cls.weight", "cls.bias", "cls.output.weight", "cls.output.bias"}) {
            Weight& w = weights_.at(name);
            put(name, w.ne1 > 1 ? 2 : 1, w.ne0, w.ne1, w.value.data());
        }
        // written beside the target and renamed, so that a failure leaves no half a model
        const std::string part = path + ".part";
        if (!gguf_write_to_file(out.get(), part.c_str(), false))
            throw std::runtime_error("cannot write " + path);
        std::remove(path.c_str());
        if (std::rename(part.c_str(), path.c_str())) throw std::runtime_error("cannot write " + path);
    }

private:
    struct Row {
        std::vector<float> grad, m, v;
        bool used = false;
        void resize(std::size_t n) { grad.assign(n, 0.f), m.assign(n, 0.f), v.assign(n, 0.f); }
    };

    void add(const std::string& name, bool train, bool decay, bool optional = false) {
        const ggml_tensor* t = src_.tensor(name);
        if (!t) {
            if (optional) return;
            throw std::runtime_error("the model lacks the weights " + name);
        }
        Weight& w = weights_[name];
        w.value = src_.floats(t);
        w.ne0 = t->ne[0];
        w.ne1 = t->ne[1];
        w.trained = train;
        w.decay = decay;
    }
    void head(const std::string& name, int64_t ne0, int64_t ne1, std::mt19937_64& rng) {
        Weight& w = weights_[name];
        w.ne0 = ne0;
        w.ne1 = ne1;
        w.value.assign(static_cast<std::size_t>(ne0 * ne1), 0.f);
        w.trained = w.head = true;
        w.decay = name.find("weight") != std::string::npos;
        if (!w.decay) return;
        // normal draws with standard deviation 0.02 (Box and Muller), the same on every system
        const auto uniform = [&] { return (static_cast<double>(rng() >> 11) + .5) * 0x1.0p-53; };
        for (float& v : w.value)
            v = static_cast<float>(.02 * std::sqrt(-2 * std::log(uniform())) * std::cos(6.283185307179586 * uniform()));
    }
    // one tensor for every set of weights, its data the vector held here
    void place() {
        const std::size_t memory = (weights_.size() + 8) * ggml_tensor_overhead();
        fixed_.reset(ggml_init({memory, nullptr, true}));
        for (auto& entry : weights_) {
            Weight& w = entry.second;
            w.node = w.ne1 > 1 ? ggml_new_tensor_2d(fixed_.get(), GGML_TYPE_F32, w.ne0, w.ne1)
                               : ggml_new_tensor_1d(fixed_.get(), GGML_TYPE_F32, w.ne0);
            if (w.trained) {
                ggml_set_param(w.node);
                w.grad.assign(w.value.size(), 0.f);
                w.m.assign(w.value.size(), 0.f);
                w.v.assign(w.value.size(), 0.f);
            }
        }
    }
    void backends() {
        // the weights stay in the computer's memory; a BLAS library does the large products where there is one
        buffer_.reset();
        cpu_.reset(ggml_backend_cpu_init());
        if (!cpu_) throw std::runtime_error("cannot start the computation");
        ggml_backend_cpu_set_n_threads(cpu_.get(), threads_);
        if (ggml_backend_dev_t d = ggml_backend_dev_by_type(GGML_BACKEND_DEVICE_TYPE_ACCEL))
            blas_.reset(ggml_backend_dev_init(d, nullptr));
        buffer_.reset(ggml_backend_alloc_ctx_tensors(fixed_.get(), cpu_.get()));
        if (!buffer_) throw std::runtime_error("not enough memory for the model");
        for (auto& entry : weights_)
            ggml_backend_tensor_set(entry.second.node, entry.second.value.data(), 0,
                                    entry.second.value.size() * sizeof(float));
        std::vector<ggml_backend_t> list;
        if (blas_) list.push_back(blas_.get());
        list.push_back(cpu_.get());
        sched_.reset(ggml_backend_sched_new(list.data(), nullptr, static_cast<int>(list.size()), 16384, false, true));
        if (!sched_) throw std::runtime_error("cannot start the computation");
    }

public:
    // after step() or restore_best(): copy the values into the tensors the graphs read
    void refresh() {
        for (auto& entry : weights_)
            if (entry.second.trained)
                ggml_backend_tensor_set(entry.second.node, entry.second.value.data(), 0,
                                        entry.second.value.size() * sizeof(float));
    }
    void threads(int n) { ggml_backend_cpu_set_n_threads(cpu_.get(), n); }

private:
    ggml_tensor* at(const std::string& name) const { return weights_.at(name).node; }
    ggml_tensor* linear(ggml_context* c, ggml_tensor* x, const std::string& name) const {
        ggml_tensor* y = ggml_mul_mat(c, at(name + ".weight"), x);
        const auto bias = weights_.find(name + ".bias");
        return bias == weights_.end() ? y : ggml_add(c, y, bias->second.node);
    }
    // layer normalisation from operations with derivatives: subtract the mean, divide by the root mean square
    ggml_tensor* norm(ggml_context* c, ggml_tensor* x, const std::string& name) const {
        ggml_tensor* centred = ggml_sub(c, x, ggml_repeat(c, ggml_mean(c, x), x));
        return ggml_add(c, ggml_mul(c, ggml_rms_norm(c, centred, eps_), at(name + ".weight")), at(name + ".bias"));
    }
    // ggml has no derivative of the exact GELU: in training its tanh form stands in (they differ by under 0.001)
    static ggml_tensor* gelu_tanh(ggml_context* c, ggml_tensor* x) {
        ggml_tensor* cube = ggml_mul(c, x, ggml_sqr(c, x));
        ggml_tensor* in = ggml_scale(c, ggml_add(c, x, ggml_scale(c, cube, 0.044715f)), 0.7978845608f);
        return ggml_scale(c, ggml_add(c, x, ggml_mul(c, x, ggml_tanh(c, in))), .5f);
    }
    const Source& src_;
    int k_;
    int64_t d_ = 0, vocabulary_ = 0;
    int layers_ = 0, heads_ = 1, length_ = 0, top_ = 0, threads_ = 1;
    float eps_ = 1e-12f;
    bool mean_ = false, words_trained_ = false;
    std::vector<float> words_, type_;
    std::map<std::string, Weight> weights_;
    std::map<std::string, std::vector<float>> best_;
    std::unordered_map<llama_token, Row> rows_;
    std::unique_ptr<ggml_context, Gguf> fixed_;
    std::unique_ptr<ggml_backend, Gguf> cpu_, blas_;
    std::unique_ptr<ggml_backend_buffer, Gguf> buffer_;
    std::unique_ptr<ggml_backend_sched, Gguf> sched_;
    int steps_ = 0;
};

void say(const std::string& line) {
    auto text = buffer(line + "\n");
    SF_display(text.data());
    SF_poll();
}

bool pressed_break() {
    SF_poll();
    return SW_stopflag != 0;
}

// finetune <base> <saved model> <threads> <max length> <epochs> <batch> <rate> <head rate> <layers> <share held out>
// <balance 0|1> <seed> <class name>...; variables text, class 1..K, group (missing: none), sample (1 learnt from,
// 2 held out; written). Global TX_ARG: the file for one line per epoch.
ST_retcode finetune_request(int argc, char* argv[]) {
    if (argc < 15) return 198;
    const std::string base = argv[1], saved = argv[2], history = global_text("TX_ARG");
    Settings s;
    s.threads = std::max(1, std::atoi(argv[3]));
    s.max_length = std::atoi(argv[4]);
    s.epochs = std::max(1, std::atoi(argv[5]));
    s.batch = std::max(1, std::atoi(argv[6]));
    s.rate = std::atof(argv[7]);
    s.head_rate = std::atof(argv[8]);
    s.layers = std::atoi(argv[9]);
    s.share = std::atof(argv[10]);
    s.balance = std::strcmp(argv[11], "1") == 0;
    s.seed = std::strtoull(argv[12], nullptr, 10);
    const std::vector<std::string> names(argv + 13, argv + argc);
    const int k = static_cast<int>(names.size());

    // the tokens of every document, read once
    const auto tokenizer = load_model(base.c_str(), false, true);
    require_encoder(tokenizer.get());
    const llama_vocab* vocab = llama_model_get_vocab(tokenizer.get());
    const Source source(base.c_str());
    Encoder encoder(source, k, s);
    encoder.threads(s.threads);
    const int room = s.max_length > 2 ? std::min(s.max_length, encoder.length()) : std::min(encoder.length(), 8192);

    const std::vector<ST_int> obs = selected();
    const std::size_t n = obs.size();
    std::vector<std::vector<llama_token>> docs(n);
    std::vector<int> label(n);
    std::vector<long long> group;
    long long truncated = 0;
    std::string text;
    for (std::size_t i = 0; i < n; ++i) {
        if (ST_retcode rc = read_text(1, obs[i], text)) return rc;
        const std::size_t bytes = std::min(text.size(), static_cast<std::size_t>(room) * 32);
        std::size_t end = bytes;
        while (end < text.size() && end > 0 && (static_cast<unsigned char>(text[end]) & 0xC0) == 0x80) --end;
        std::vector<llama_token> t = pieces(vocab, text, end, true);
        if (t.empty()) throw std::runtime_error("could not split a text into tokens");
        if (static_cast<int>(t.size()) > room || end < text.size()) ++truncated;
        if (static_cast<int>(t.size()) > room) {
            t[static_cast<std::size_t>(room) - 1] = t.back();
            t.resize(static_cast<std::size_t>(room));
        }
        docs[i] = std::move(t);
        double y = 0, g = 0;
        if (SF_vdata(2, obs[i], &y) || SF_vdata(3, obs[i], &g)) return 498;
        label[i] = static_cast<int>(y) - 1;
        if (label[i] < 0 || label[i] >= k) return 198;
        if (!SF_is_missing(g)) group.push_back(static_cast<long long>(g));
    }
    if (!group.empty() && group.size() != n) return 198;

    const std::vector<char> held = tx::hold_out(label, group, k, s.share, s.seed);
    std::vector<std::size_t> learn, check;
    std::vector<int> learnt;
    for (std::size_t i = 0; i < n; ++i) {
        (held[i] ? check : learn).push_back(i);
        if (!held[i]) learnt.push_back(label[i]);
    }
    for (int c = 0; c < k; ++c)
        if (std::find(learnt.begin(), learnt.end(), c) == learnt.end())
            throw std::runtime_error("no document of class " + names[static_cast<std::size_t>(c)] +
                                     " is left to learn from");
    const std::vector<double> weight = tx::class_weights(learnt, k, s.balance);

    struct Fit {
        double loss = 0, accuracy = 0, f1 = 0;
    };
    std::mt19937_64 order(s.seed + 1), dropout(s.seed + 2);
    const auto evaluate = [&](Fit& fit) {
        std::vector<int> truth, guess;
        double loss = 0, total = 0, right = 0;
        for (std::size_t i : check) {
            const std::vector<double> p = encoder.pass(docs[i], -1, 0, s, nullptr);
            const int best = static_cast<int>(std::max_element(p.begin(), p.end()) - p.begin());
            const double w = weight[static_cast<std::size_t>(label[i])];
            loss -= w * std::log(std::max(p[static_cast<std::size_t>(label[i])], 1e-12));
            total += w;
            right += best == label[i];
            truth.push_back(label[i]);
            guess.push_back(best);
            if (pressed_break()) return false;
        }
        fit.loss = loss / total;
        fit.accuracy = right / static_cast<double>(check.size());
        fit.f1 = tx::macro_f1(truth, guess, k);
        return true;
    };

    std::FILE* out = std::fopen(history.c_str(), "wb");
    if (!out) throw std::runtime_error("cannot write a temporary file");
    std::unique_ptr<std::FILE, int (*)(std::FILE*)> closer(out, std::fclose);
    std::fprintf(out, "epoch\ttrain_loss\tvalid_loss\taccuracy\tf1\n");

    const std::size_t per_epoch = (learn.size() + static_cast<std::size_t>(s.batch) - 1) / static_cast<std::size_t>(s.batch);
    const double steps = static_cast<double>(per_epoch) * s.epochs;
    const double warm = std::max(1.0, std::floor(steps / 10));
    double step = 0;
    Fit best;
    int best_epoch = 0;
    for (int epoch = 1; epoch <= s.epochs; ++epoch) {
        for (std::size_t i = learn.size(); i > 1; --i) std::swap(learn[i - 1], learn[static_cast<std::size_t>(order() % i)]);
        double loss = 0, seen = 0, total = 0;
        std::size_t in_batch = 0;
        for (std::size_t at = 0; at < learn.size(); ++at) {
            const std::size_t i = learn[at];
            const double w = weight[static_cast<std::size_t>(label[i])];
            const std::vector<double> p = encoder.pass(docs[i], label[i], w, s, &dropout);
            loss -= w * std::log(std::max(p[static_cast<std::size_t>(label[i])], 1e-12));
            seen += w;
            total += w;
            if (++in_batch == static_cast<std::size_t>(s.batch) || at + 1 == learn.size()) {
                ++step;
                // rises over the first tenth of the steps, then falls in a straight line
                const double factor = step <= warm ? step / warm : std::max(0.0, (steps - step + 1) / (steps - warm + 1));
                encoder.step(total, factor, s);
                encoder.refresh();
                total = 0;
                in_batch = 0;
            }
            if (pressed_break()) return 1;
        }
        Fit fit;
        if (!check.empty() && !evaluate(fit)) return 1;
        const bool better = check.empty() || best_epoch == 0 || fit.loss < best.loss;
        if (better) best = fit, best_epoch = epoch, encoder.keep_best();
        if (check.empty()) {
            std::fprintf(out, "%d\t%.10g\t.\t.\t.\n", epoch, loss / seen);
        } else {
            std::fprintf(out, "%d\t%.10g\t%.10g\t%.10g\t%.10g\n", epoch, loss / seen, fit.loss, fit.accuracy, fit.f1);
        }
        char line[160];
        if (check.empty())
            std::snprintf(line, sizeof line, "epoch %3d   loss %7.4f", epoch, loss / seen);
        else
            std::snprintf(line, sizeof line, "epoch %3d   loss %7.4f   held out: loss %7.4f, share right %5.3f, macro F1 %5.3f",
                          epoch, loss / seen, fit.loss, fit.accuracy, fit.f1);
        say(line);
    }
    encoder.restore_best();
    encoder.refresh();
    encoder.save(saved, names,
                 "layers=" + std::to_string(s.layers) + " epochs=" + std::to_string(s.epochs) +
                     " best=" + std::to_string(best_epoch) + " batch=" + std::to_string(s.batch) +
                     " lrate=" + std::to_string(s.rate) + " headrate=" + std::to_string(s.head_rate) +
                     " validation=" + std::to_string(s.share) + " balance=" + std::to_string(s.balance) +
                     " seed=" + std::to_string(s.seed));
    for (std::size_t i = 0; i < n; ++i)
        if (SF_vstore(4, obs[i], held[i] ? 2 : 1)) return 498;
    std::vector<std::pair<std::string, std::string>> results = {
        {"N", std::to_string(n)},           {"N_train", std::to_string(learn.size())},
        {"N_valid", std::to_string(check.size())}, {"N_truncated", std::to_string(truncated)},
        {"best_epoch", std::to_string(best_epoch)}};
    if (!check.empty()) {
        results.push_back({"loss", std::to_string(best.loss)});
        results.push_back({"accuracy", std::to_string(best.accuracy)});
        results.push_back({"f1", std::to_string(best.f1)});
    }
    return report(results);
}
