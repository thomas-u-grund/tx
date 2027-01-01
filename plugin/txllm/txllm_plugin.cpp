// The language model plugin: sends documents to a model service and stores the category each gets.
// The API key is read here, from the environment or a file, so it never passes through Stata.
#include <curl/curl.h>

#include <algorithm>
#include <cctype>
#include <chrono>
#include <cstdlib>
#include <cstring>
#include <deque>
#include <exception>
#include <fstream>
#include <iterator>
#include <map>
#include <memory>
#include <sstream>
#include <stdexcept>
#include <string>
#include <thread>
#include <vector>

#include "stplugin.h"
#define TX_PLUGIN_NAME "txllm"
#include "../common/spi_util.hpp"
#include "tx/llm.hpp"
#include "tx/text.hpp"
#include "tx/version.hpp"
#include "json.hpp"

namespace {

using Clock = std::chrono::steady_clock;

std::string macro(const char* name) {
    std::vector<char> buf(1u << 16, 0);
    auto n = buffer(name);
    SF_macro_use(n.data(), buf.data(), static_cast<ST_int>(buf.size() - 1));
    return buf.data();
}

std::string read_file(const std::string& path, const char* what) {
    std::ifstream in(path, std::ios::binary);
    if (!in) throw std::runtime_error(std::string("cannot read the ") + what + " " + path);
    return std::string(std::istreambuf_iterator<char>(in), std::istreambuf_iterator<char>());
}

std::string trimmed(const std::string& s) {
    const auto from = s.find_first_not_of(" \t\r\n"), to = s.find_last_not_of(" \t\r\n");
    return from == std::string::npos ? std::string() : s.substr(from, to - from + 1);
}

// Without keyfile or keyenv the usual variable of the provider is used, but only for the provider's own address:
// a key must not travel to another server unless the user says so.
std::string find_key(const tx::llm::Task& task) {
    const std::string file = macro("TX_LLM_KEYFILE"), env = macro("TX_LLM_KEYENV");
    std::string key, name = env;
    if (!file.empty()) {
        key = trimmed(read_file(file, "key file"));
        if (key.empty()) throw std::runtime_error("the key file is empty");
    } else {
        const bool own = task.base.empty() || task.base == tx::llm::default_base(task.provider);
        if (name.empty() && own && task.provider == tx::llm::Provider::anthropic) name = "ANTHROPIC_API_KEY";
        if (name.empty() && own && task.provider == tx::llm::Provider::openai) name = "OPENAI_API_KEY";
        if (name.empty() && own && task.provider == tx::llm::Provider::huggingface) name = "HF_TOKEN";
        if (!name.empty()) {
            const char* v = std::getenv(name.c_str());
            if (v) key = trimmed(v);
            if (key.empty())
                throw std::runtime_error("the environment variable " + name +
                                         " is not set in Stata's environment; see keyfile() in help tx llm");
        }
    }
    if (key.find_first_of("\r\n") != std::string::npos) throw std::runtime_error("the key spans several lines");
    return key;
}

tx::llm::Task read_task() {
    tx::llm::Task t;
    const std::string provider = macro("TX_LLM_PROVIDER");
    if (provider == "anthropic") t.provider = tx::llm::Provider::anthropic;
    else if (provider == "openai") t.provider = tx::llm::Provider::openai;
    else if (provider == "huggingface") t.provider = tx::llm::Provider::huggingface;
    else if (provider == "ollama") t.provider = tx::llm::Provider::ollama;
    else throw std::runtime_error("unknown provider " + provider);
    t.model = macro("TX_LLM_MODEL");
    t.base = macro("TX_LLM_BASE");
    t.effort = macro("TX_LLM_EFFORT");
    t.max_tokens = std::atol(macro("TX_LLM_MAXTOKENS").c_str());
    std::istringstream words(macro("TX_LLM_CATEGORIES"));
    for (std::string w; words >> w;) t.categories.push_back(w);
    t.codebook = trimmed(read_file(macro("TX_LLM_CODEBOOK"), "codebook"));
    if (t.codebook.empty()) throw std::runtime_error("the codebook is empty");
    if (!tx::valid_utf8(t.codebook.data(), t.codebook.size())) throw std::runtime_error("the codebook is not UTF-8");
    // name|type|value|value, one field after another, separated by ;
    std::istringstream fields(macro("TX_LLM_FIELDS"));
    for (std::string one; std::getline(fields, one, ';');) {
        std::istringstream parts(one);
        tx::llm::Field f;
        std::string type;
        std::getline(parts, f.name, '|');
        std::getline(parts, type, '|');
        f.number = type == "number";
        for (std::string v; std::getline(parts, v, '|');) f.values.push_back(v);
        if (!f.name.empty()) t.fields.push_back(f);
    }
    t.many = macro("TX_LLM_MANY") == "1";
    t.fallback = t.provider == tx::llm::Provider::anthropic && macro("TX_LLM_NOFALLBACK") != "1" && t.base.empty() &&
                 tx::llm::default_fallback(t.model);
    return t;
}

struct Job {
    std::string text, key;
    std::vector<ST_int> obs;  // identical documents are sent once
    int tries = 0;
    Clock::time_point not_before;
};

struct Transfer {
    CURL* easy = nullptr;
    curl_slist* headers = nullptr;
    Job* job = nullptr;
    tx::llm::Request request;
    std::string body;
    double retry_after = 0;
};

size_t take_body(char* p, size_t size, size_t n, void* into) {
    auto* s = static_cast<std::string*>(into);
    if (s->size() + size * n > (16u << 20)) return 0;
    s->append(p, size * n);
    return size * n;
}

size_t take_header(char* p, size_t size, size_t n, void* into) {
    std::string line(p, size * n);
    for (char& c : line)
        if (c >= 'A' && c <= 'Z') c = static_cast<char>(c - 'A' + 'a');
    if (line.compare(0, 12, "retry-after:") == 0) *static_cast<double*>(into) = std::atof(line.c_str() + 12);
    return size * n;
}

struct Pool {
    CURLM* multi = curl_multi_init();
    std::vector<std::unique_ptr<Transfer>> running;
    void close(Transfer& t) {
        curl_multi_remove_handle(multi, t.easy);
        curl_easy_cleanup(t.easy);
        curl_slist_free_all(t.headers);
    }
    ~Pool() {
        for (auto& t : running) close(*t);
        curl_multi_cleanup(multi);
    }
    void start(const tx::llm::Task& task, const std::string& key, Job* job, long timeout) {
        auto t = std::make_unique<Transfer>();
        t->job = job;
        t->request = tx::llm::build(task, job->text, key);
        t->easy = curl_easy_init();
        if (!t->easy) throw std::runtime_error("cannot start a network request");
        for (const auto& h : t->request.headers) t->headers = curl_slist_append(t->headers, h.c_str());
        curl_easy_setopt(t->easy, CURLOPT_URL, t->request.url.c_str());
        curl_easy_setopt(t->easy, CURLOPT_HTTPHEADER, t->headers);
        curl_easy_setopt(t->easy, CURLOPT_POSTFIELDS, t->request.body.c_str());
        curl_easy_setopt(t->easy, CURLOPT_POSTFIELDSIZE_LARGE, static_cast<curl_off_t>(t->request.body.size()));
        curl_easy_setopt(t->easy, CURLOPT_WRITEFUNCTION, take_body);
        curl_easy_setopt(t->easy, CURLOPT_WRITEDATA, &t->body);
        curl_easy_setopt(t->easy, CURLOPT_HEADERFUNCTION, take_header);
        curl_easy_setopt(t->easy, CURLOPT_HEADERDATA, &t->retry_after);
        curl_easy_setopt(t->easy, CURLOPT_TIMEOUT, timeout);
        curl_easy_setopt(t->easy, CURLOPT_CONNECTTIMEOUT, 30L);
        curl_easy_setopt(t->easy, CURLOPT_NOSIGNAL, 1L);
        curl_easy_setopt(t->easy, CURLOPT_FOLLOWLOCATION, 0L);  // the key goes to the address given, nowhere else
        curl_multi_add_handle(multi, t->easy);
        running.push_back(std::move(t));
    }
};

// A tab or a line break would break the file the records are handed over in.
std::string one_line(std::string s) {
    for (char& c : s)
        if (c == '\t' || c == '\n' || c == '\r') c = ' ';
    return s;
}

// The records of one document, one line per record: observation, record number, fields.
void write_records(std::ofstream& out, ST_int obs, const std::string& records) {
    const auto j = nlohmann::json::parse(records, nullptr, false);
    if (!j.is_array()) return;
    int number = 0;
    for (const auto& row : j) {
        out << obs << '\t' << ++number;
        for (const auto& v : row) out << '\t' << one_line(v.is_string() ? v.get<std::string>() : std::string());
        out << '\n';
    }
}

std::size_t record_count(const std::string& records) {
    const auto j = nlohmann::json::parse(records, nullptr, false);
    return j.is_array() ? j.size() : 0;
}

// code|extract <dryrun 0|1> <parallel> <retries> <timeout> <context>; variables text, result (the category, or the
// number of records). extract writes the records to the file named in TX_LLM_OUT. Text typed by the user is in globals
// TX_LLM_*.
ST_retcode code_request(int argc, char* argv[]) {
    if (argc != 6) return 198;
    const bool extract = std::strcmp(argv[0], "extract") == 0;
    const bool dry = std::strcmp(argv[1], "1") == 0;
    const std::size_t parallel = static_cast<std::size_t>(std::min(32, std::max(1, std::atoi(argv[2]))));
    const int retries = std::max(0, std::atoi(argv[3]));
    const long timeout = std::max(1L, std::atol(argv[4]));

    tx::llm::Task task = read_task();
    if (extract && task.fields.empty()) throw std::runtime_error("no fields to extract");
    if (!extract && task.categories.size() < 2) throw std::runtime_error("at least two categories are needed");
    std::ofstream records;
    if (extract && !dry) {
        records.open(macro("TX_LLM_OUT"), std::ios::binary);
        if (!records) throw std::runtime_error("cannot write a temporary file");
        records << "obs\trecord";
        for (const auto& f : task.fields) records << '\t' << f.name;
        records << '\n';
    }
    std::size_t longest = 0;
    const std::string base = task.base.empty() ? tx::llm::default_base(task.provider) : task.base;
    if (base.compare(0, 8, "https://") != 0 && !tx::llm::local_url(base))
        throw std::runtime_error("plain http is only allowed to this computer (localhost); use https");

    const std::string cache_path = macro("TX_LLM_CACHE");
    const auto cache = cache_path.empty() ? std::map<std::string, tx::llm::Cached>() : tx::llm::read_cache(cache_path);

    std::deque<Job> jobs;
    std::map<std::string, Job*> by_key;
    long long cached = 0, empty = 0, to_send = 0, characters = 0;
    std::map<std::string, long long> served;
    std::string text;
    for (ST_int j = SF_in1(); j <= SF_in2(); ++j) {
        if (!SF_ifobs(j)) continue;
        if (ST_retcode rc = read_text(1, j, text)) return rc;
        if (tx::blank(text.data(), text.size())) {
            ++empty;
            continue;
        }
        const std::string key = tx::llm::cache_key(task, text);
        const auto hit = cache.find(key);
        if (extract && hit != cache.end()) {
            if (!dry) {
                if (SF_vstore(2, j, static_cast<double>(record_count(hit->second.category)))) return 498;
                write_records(records, j, hit->second.category);
            }
            ++cached;
            ++served[hit->second.served];
            continue;
        }
        if (hit != cache.end()) {
            const auto c = std::find(task.categories.begin(), task.categories.end(), hit->second.category);
            if (c != task.categories.end()) {
                if (!dry && SF_vstore(2, j, static_cast<double>(c - task.categories.begin() + 1))) return 498;
                ++cached;
                ++served[hit->second.served];
                continue;
            }
        }
        auto found = by_key.find(key);
        if (found != by_key.end()) {
            found->second->obs.push_back(j);
            continue;
        }
        jobs.push_back({text, key, {j}, 0, Clock::now()});
        by_key[key] = &jobs.back();
        ++to_send;
        characters += static_cast<long long>(text.size() + task.codebook.size());
        longest = std::max(longest, text.size());
    }

    // ollama cuts off what does not fit its context window without saying so: ask for one that holds the longest
    if (task.provider == tx::llm::Provider::ollama) {
        const long asked = std::atol(argv[5]);
        task.context = asked > 0 ? asked : tx::llm::context_for(longest + task.codebook.size() + 1500, task.max_tokens);
    }

    long long coded = 0, refused = 0, failed = 0, fallbacks = 0, input = 0, output = 0;
    std::string first_problem, fatal;
    bool broke = false;
    if (!dry && to_send) {
        const std::string key = find_key(task);
        std::ofstream keep;
        if (!cache_path.empty()) {
            keep.open(cache_path, std::ios::binary | std::ios::app);
            if (!keep) throw std::runtime_error("cannot write the cache file " + cache_path);
        }
        curl_global_init(CURL_GLOBAL_DEFAULT);
        Pool pool;
        std::deque<Job*> waiting;
        for (Job& job : jobs) waiting.push_back(&job);
        int failures_in_a_row = 0;
        auto looked = Clock::now();
        while (fatal.empty() && !broke && (!waiting.empty() || !pool.running.empty())) {
            for (std::size_t i = 0; i < waiting.size() && pool.running.size() < parallel;) {
                if (waiting[i]->not_before > Clock::now()) {
                    ++i;
                    continue;
                }
                Job* job = waiting[i];
                waiting.erase(waiting.begin() + static_cast<std::ptrdiff_t>(i));
                pool.start(task, key, job, timeout);
            }
            int active = 0;
            curl_multi_perform(pool.multi, &active);
            int left = 0;
            while (CURLMsg* m = curl_multi_info_read(pool.multi, &left)) {
                if (m->msg != CURLMSG_DONE) continue;
                const auto at = std::find_if(pool.running.begin(), pool.running.end(),
                                             [&](const std::unique_ptr<Transfer>& t) { return t->easy == m->easy_handle; });
                if (at == pool.running.end()) continue;
                Transfer& t = **at;
                long http = 0;
                const CURLcode result = m->data.result;
                if (result == CURLE_OK) curl_easy_getinfo(t.easy, CURLINFO_RESPONSE_CODE, &http);
                tx::llm::Answer a = tx::llm::parse(task, http, t.body);
                if (result != CURLE_OK) a.message = curl_easy_strerror(result);
                Job* job = t.job;
                const double wait = t.retry_after;
                pool.close(t);
                pool.running.erase(at);
                input += a.input_tokens;
                output += a.output_tokens;
                const long long docs = static_cast<long long>(job->obs.size());
                if (a.status == tx::llm::Status::retry && job->tries < retries) {
                    const double seconds = wait > 0 ? std::min(wait, 120.0) : std::min(30.0, 0.5 * (1 << std::min(job->tries, 6)));
                    ++job->tries;
                    job->not_before = Clock::now() + std::chrono::milliseconds(static_cast<long long>(seconds * 1000));
                    waiting.push_back(job);
                } else if (a.status == tx::llm::Status::coded) {
                    for (ST_int j : job->obs) {
                        const double value = extract ? static_cast<double>(record_count(a.records)) : a.category;
                        if (SF_vstore(2, j, value)) return 498;
                        if (extract) write_records(records, j, a.records);
                    }
                    coded += docs;
                    failures_in_a_row = 0;
                    const std::string by = a.served.empty() ? task.model : a.served;
                    served[by] += docs;
                    if (a.fallback) fallbacks += docs;
                    if (keep.is_open()) {
                        keep << tx::llm::cache_line(
                            job->key, extract ? a.records : task.categories[static_cast<std::size_t>(a.category - 1)], by);
                        keep.flush();
                    }
                } else if (a.status == tx::llm::Status::refused) {
                    refused += docs;
                    failures_in_a_row = 0;
                } else if (a.status == tx::llm::Status::fatal) {
                    fatal = a.message;
                } else {
                    failed += docs;
                    if (first_problem.empty()) first_problem = a.message;
                    if (++failures_in_a_row >= 10 && coded == 0) fatal = a.message;
                }
            }
            if (Clock::now() - looked > std::chrono::milliseconds(250)) {
                looked = Clock::now();
                SF_poll();
                broke = SW_stopflag != 0;
            }
            if (fatal.empty() && !broke && (!pool.running.empty() || !waiting.empty())) {
                int ready = 0;
                curl_multi_wait(pool.multi, nullptr, 0, 50, &ready);
                // with nothing to wait on, curl_multi_wait returns at once
                if (!ready) std::this_thread::sleep_for(std::chrono::milliseconds(10));
            }
        }
    }
    if (!fatal.empty()) {
        error(fatal);
        return 498;
    }
    if (broke) return 1;

    std::string models;
    for (const auto& s : served)
        if (!s.first.empty()) models += (models.empty() ? "" : " ") + s.first;
    return report({{"N_coded", std::to_string(coded)},
                   {"N_cached", std::to_string(cached)},
                   {"N_to_send", std::to_string(to_send)},
                   {"N_empty", std::to_string(empty)},
                   {"N_refused", std::to_string(refused)},
                   {"N_failed", std::to_string(failed)},
                   {"N_fallback", std::to_string(fallbacks)},
                   {"characters", std::to_string(characters)},
                   {"input_tokens", std::to_string(input)},
                   {"output_tokens", std::to_string(output)},
                   {"served", models},
                   {"problem", first_problem},
                   {"context", std::to_string(task.context)},
                   {"address", base}});
}

}  // namespace

STDLL stata_call(int argc, char* argv[]) {
    try {
        if (argc < 1) return 198;
        const std::string request = argv[0];
        if (request == "version") return report({{"protocol", std::to_string(tx::kProtocol)}});
        if (request == "code" || request == "extract") return code_request(argc, argv);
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
