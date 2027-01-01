// Requests to and answers from language model services, without any networking.
#pragma once
#include <map>
#include <string>
#include <vector>

namespace tx {
namespace llm {

enum class Provider { anthropic, openai, ollama, huggingface };

// A field to extract: free text, one of the listed words, or a number.
struct Field {
    std::string name;
    std::vector<std::string> values;
    bool number = false;
};

struct Task {
    Provider provider = Provider::ollama;
    std::string model, base, codebook, effort;
    std::vector<std::string> categories;
    long max_tokens = 0;    // 0: the provider's default (anthropic requires one: 16000)
    bool fallback = false;  // anthropic: let another model answer what this one refuses
    std::vector<Field> fields;  // extraction instead of coding, when not empty
    bool many = false;          // extraction: any number of records per document
    long context = 0;           // ollama: tokens the model may read; 0: the server's default
};

struct Request {
    std::string url, body;
    std::vector<std::string> headers;
};

// The key is only put into the headers of the returned request.
Request build(const Task& task, const std::string& document, const std::string& key);

enum class Status { coded, refused, unusable, retry, fatal };

struct Answer {
    Status status = Status::unusable;
    int category = 0;  // 1-based
    std::string records;  // extraction: a JSON array of records, each an array of strings in the order of the fields
    std::string served, message;
    long long input_tokens = 0, output_tokens = 0;
    bool fallback = false;
};

// http is the status code, 0 if no answer came.
Answer parse(const Task& task, long http, const std::string& body);

// The context window ollama should be given for requests of this many characters; 0 if its default will do.
long context_for(std::size_t characters, long max_tokens);

bool default_fallback(const std::string& model);  // models for which Anthropic advises it
std::string default_base(Provider provider);
bool local_url(const std::string& url);           // plain http is acceptable only here

// Identifies everything that determines an answer; 32 hex digits.
std::string cache_key(const Task& task, const std::string& document);

// One JSON object per line. Unreadable lines are ignored: the file may have been cut off.
struct Cached {
    std::string category, served;
};
std::map<std::string, Cached> read_cache(const std::string& path);
std::string cache_line(const std::string& key, const std::string& category, const std::string& served);

}  // namespace llm
}  // namespace tx
