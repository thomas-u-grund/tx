// Dictionaries, similarity, duplicates, sentiment and the embeddings file, including damaged ones.
#include <cmath>
#include <cstdio>
#include <fstream>
#include <iterator>
#include <string>
#include <vector>

#include "tx/corpus.hpp"
#include "tx/llm.hpp"
#include "tx/measure.hpp"
#include "tx/sentiment.hpp"
#include "tx/store.hpp"

static int failed = 0;
static void expect(bool ok, const char* what) {
    if (!ok) {
        std::printf("FAIL: %s\n", what);
        ++failed;
    }
}

static void write_file(const std::string& path, const std::string& content) {
    std::ofstream(path, std::ios::binary) << content;
}

template <class F>
static bool throws(F f) {
    try {
        f();
    } catch (const std::exception&) {
        return true;
    }
    return false;
}

int main() {
    tx::TokenOptions o;
    tx::Builder builder(o, 2, true);
    std::vector<std::string> ids = {"1", "2", "3", "4"};
    builder.add({"lower taxes help the free market", "lower taxes help the free markets", "more public spending", ""}, ids);
    tx::Tokens t = builder.tokens();
    t.options = "lower=1 ngrams=1";

    write_file("dict.csv", "category,term,weight\ntax,tax*\ntax,taxes\nmarket,free market\nmarket,market\npublic,public spending,2\n");
    const tx::Dictionary d = tx::read_dictionary("dict.csv");
    expect(d.categories.size() == 3 && d.entries.size() == 5, "dictionary read");
    std::vector<double> tokens;
    const auto counts = tx::lookup(t, d, tokens);
    expect(tokens[0] == 6 && tokens[3] == 0, "token counts");
    expect(counts[0] == 1 && counts[1] == 1 && counts[2 * 3 + 2] == 2, "dictionary counts");
    write_file("bad.csv", "nocomma\n");
    expect(throws([] { tx::read_dictionary("bad.csv"); }), "bad dictionary");
    write_file("bad.csv", "a,b,heavy\n");
    expect(throws([] { tx::read_dictionary("bad.csv"); }), "bad weight");

    const auto group = tx::duplicate_groups(t, 3, 0.6);  // 3 of 5 runs shared
    expect(group[0] == 1 && group[1] == 1 && group[2] == 0 && group[3] == 0, "near duplicates");

    tx::Embeddings e;
    e.options = "model=m textvar=body";
    e.dim = 2;
    e.docs.ids = {"a", "b", "c"};
    e.docs.hashes = {1, 2, 3};
    e.value = {1, 0, 0, 1, 0, 0};
    tx::save(e, "e.emb");
    tx::Embeddings back;
    tx::load(back, "e.emb");
    expect(back.value == e.value && back.docs.ids == e.docs.ids && tx::kind_of("e.emb") == "emb" &&
               tx::options_of("e.emb") == e.options,
           "embeddings file");
    const auto s = tx::similarity_to(back, 0);
    expect(s[0] == 1 && s[1] == 0 && std::isnan(s[2]), "embedding similarity");
    const auto near = tx::neighbours(back, 2, -1.0, 2);
    expect(near.size() == 2 && near[0].doc == 0 && near[0].other == 1, "embedding neighbours");

    // every truncation and every changed byte must give an exception or a sound object, never a crash
    std::ifstream in("e.emb", std::ios::binary);
    const std::string whole((std::istreambuf_iterator<char>(in)), std::istreambuf_iterator<char>());
    for (std::size_t n = 0; n < whole.size(); ++n) {
        write_file("cut.emb", whole.substr(0, n));
        expect(throws([] { tx::Embeddings x; tx::load(x, "cut.emb"); }), "truncated embeddings accepted");
        std::string changed = whole;
        changed[n] = static_cast<char>(changed[n] ^ 0xFF);
        write_file("cut.emb", changed);
        try {
            tx::Embeddings x;
            tx::load(x, "cut.emb");
        } catch (const std::exception&) {
        }
    }

    tx::pack({{"emb", "v", "e.emb"}}, "b.txb");
    const auto entries = tx::list("b.txb");
    expect(entries.size() == 1 && entries[0].kind == "emb", "bundle");
    tx::unpack("b.txb", {"out.emb"});
    tx::load(back, "out.emb");
    expect(back.value == e.value, "bundle round trip");

    const auto good = tx::sentiment("The film was great!", true), bad = tx::sentiment("The film was not great.", true);
    expect(good.compound > 0 && bad.compound < 0, "sentiment signs");
    const auto one = [](const char* t) { return tx::sentiment(t, true).compound; };
    expect(one("baaaad") == one("bad") && one("goooood") == one("good"), "sentiment of drawn-out words");
    expect(one("\xF0\x9F\x91\x8D") > 0 && one("\xF0\x9F\x92\x94") < 0, "sentiment of emoji");
    expect(!tx::sentiment("", true).scored && !tx::sentiment("   ", false).scored, "nothing to score");

    // answers from language model services, including nonsense
    using namespace tx::llm;
    Task task;
    task.model = "m";
    task.codebook = "book";
    task.categories = {"yes", "no"};
    for (Provider p : {Provider::anthropic, Provider::openai, Provider::ollama, Provider::huggingface}) {
        task.provider = p;
        const Request r = build(task, "text \xC3\xA9 \"quoted\"", "KEY");
        expect(r.body.find("KEY") == std::string::npos, "key in a request body");
        expect(cache_key(task, "a") != cache_key(task, "b") && cache_key(task, "a").size() == 32, "cache keys");
        for (const char* body : {"", "{", "[]", "null", "{}", "{\"content\":3,\"choices\":{},\"message\":7}",
                                 "{\"usage\":\"x\",\"choices\":[5]}", "{\"error\":null}", "{\"error\":{\"message\":4}}"}) {
            for (long http : {0L, 200L, 400L, 429L, 500L}) expect(parse(task, http, body).status != Status::coded, "nonsense coded");
        }
    }
    // Hugging Face: the OpenAI format at another address
    task.provider = Provider::huggingface;
    task.max_tokens = 50;
    const Request hf = build(task, "a", "KEY");
    expect(hf.url == "https://router.huggingface.co/v1/chat/completions", "Hugging Face address");
    expect(hf.body.find("\"max_tokens\":50") != std::string::npos && hf.body.find("json_schema") != std::string::npos,
           "Hugging Face body");
    bool bearer = false;
    for (const auto& h : hf.headers) bearer = bearer || h == "authorization: Bearer KEY";
    expect(bearer, "Hugging Face key header");
    expect(parse(task, 200, "{\"choices\":[{\"message\":{\"content\":\"{\\\"category\\\":\\\"yes\\\"}\"}}]}").category == 1,
           "Hugging Face reply read");
    task.provider = Provider::ollama;
    task.max_tokens = 0;
    expect(local_url("http://localhost:1/x") && local_url("http://127.0.0.1") && !local_url("http://localhost.example.com") &&
               !local_url("http://example.com"),
           "local addresses");
    expect(parse(task, 200, "{\"message\":{\"content\":\"{\\\"category\\\":\\\"NO\\\"}\"}}").category == 2, "reply read");
    write_file("c.jsonl", cache_line("k", "yes", "m") + "{\"key\":\"cut");
    expect(read_cache("c.jsonl").size() == 1, "cache with a cut line");

    if (!failed) std::puts("PASS measure");
    return failed;
}
