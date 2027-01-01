#include <cstdio>
#include <cstring>
#include <fstream>
#include <map>
#include <sstream>
#include <string>
#include <vector>

#include "stplugin.h"
#include "tx/version.hpp"

STDLL stata_call(int argc, char* argv[]);

static std::map<std::string, std::string> macros;
static std::string errors;
ST_retcode stub_macro_save(char* name, char* value) { macros[name] = value; return 0; }
ST_retcode stub_error(char* message) { errors += message; return 0; }

static std::vector<std::string> column;
static bool column_strl = false;
bool stub_is_strl() { return column_strl; }
ST_int stub_nobs() { return static_cast<ST_int>(column.size()); }
ST_int stub_len(ST_int j) { return static_cast<ST_int>(column[j - 1].size()); }
ST_retcode stub_copy(ST_int j, char* out) {
    std::memcpy(out, column[j - 1].c_str(), column[j - 1].size() + 1);
    return 0;
}

static int failed = 0;
static void check(bool ok, const char* what) {
    if (!ok) { std::printf("FAIL: %s\n", what); ++failed; }
}

static std::string slurp(const std::string& path) {
    std::ifstream in(path);
    std::stringstream s;
    s << in.rdbuf();
    return s.str();
}

int main(int argc, char* argv[]) {
    char request[] = "version";
    char* args[] = {request};
    check(stata_call(1, args) == 0, "version request succeeds");
    check(macros["_tx_version"] == tx::kVersion, "version returned");
    check(macros["_tx_keys"] == "version protocol platform threads", "result keys listed");
    check(macros["_tx_protocol"] == std::to_string(tx::kProtocol), "protocol returned");

    char other[] = "nonsense";
    char* bad[] = {other};
    check(stata_call(1, bad) == 198 && !errors.empty(), "unknown request is an error");
    check(stata_call(0, nullptr) == 198, "no request is an error");

    char check_word[] = "check";
    char* check_args[] = {check_word};
    column = {"a speech", "", "  \t", "caf\xE9", std::string(5000, 'x')};
    for (bool strl : {false, true}) {
        column_strl = strl;
        if (!strl) column.pop_back();  // str# values stop at 2045 bytes
        check(stata_call(1, check_args) == 0, "check request succeeds");
        check(macros["_tx_N_empty"] == "2" && macros["_tx_N_badutf8"] == "1", "blank and bad UTF-8 counted");
        check(macros["_tx_N"] == std::to_string(column.size()), "documents counted");
        if (!strl) column.push_back(std::string(5000, 'x'));
    }

    // The ado files must expect the protocol and version the engine reports.
    if (argc > 1) {
        const std::string root = argv[1];
        const std::string loader = slurp(root + "/ado/_tx_core.ado");
        check(loader.find("local expected " + std::to_string(tx::kProtocol)) != std::string::npos,
              "_tx_core.ado protocol matches the engine");
        check(slurp(root + "/ado/tx.ado").find(std::string("*! version ") + tx::kVersion) != std::string::npos,
              "tx.ado version matches the engine");
    }
    if (!failed) std::puts("PASS shim");
    return failed;
}
