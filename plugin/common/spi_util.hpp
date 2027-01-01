// Reading and writing through the Stata Plugin Interface, shared by the plugins. Include after stplugin.h, with
// TX_PLUGIN_NAME defined. Everything has internal linkage.
#pragma once

#include <cstdio>
#include <string>
#include <utility>
#include <vector>

#include "tx/utf8.hpp"

namespace {

// SF_macro_save and SF_error take non-const char*.
std::vector<char> buffer(const std::string& s) {
    std::vector<char> out(s.begin(), s.end());
    out.push_back('\0');
    return out;
}

// A leading underscore makes it a local macro of the calling ado program.
ST_retcode set_local(const std::string& name, const std::string& value) {
    auto n = buffer("_" + name);
    auto v = buffer(value);
    return SF_macro_save(n.data(), v.data());
}

void error(const std::string& message) {
    auto m = buffer(std::string(TX_PLUGIN_NAME) + ": " + message + "\n");
    SF_error(m.data());
}

ST_retcode binary_text() {
    error("binary strL values (containing zero bytes) are not text");
    return 109;
}

// Value of a string variable (str# or strL) or, formatted exactly, of a numeric one.
ST_retcode read_value(ST_int var, ST_int obs, std::string& out) {
    if (!SF_var_is_string(var)) {
        double x = 0;
        if (SF_vdata(var, obs, &x)) return 498;
        char text[40];
        std::snprintf(text, sizeof text, "%.17g", x);
        out = text;
    } else if (SF_var_is_strl(var)) {
        const ST_int bytes = SF_sdatalen(var, obs);
        if (bytes < 0) return 498;
        std::vector<char> buf(static_cast<std::size_t>(bytes) + 1);
        if (SF_strldata(var, obs, buf.data(), bytes + 1) < 0) return 498;
        out.assign(buf.data(), static_cast<std::size_t>(bytes));
        // Stata marks anything from fileread() as binary, so look for zero bytes instead of asking.
        if (out.find('\0') != std::string::npos) return binary_text();
    } else {
        char buf[2046];
        if (SF_sdata(var, obs, buf)) return 498;
        out = buf;
    }
    return 0;
}

ST_retcode read_text(ST_int var, ST_int obs, std::string& out) {
    if (ST_retcode rc = read_value(var, obs, out)) return rc;
    if (!tx::valid_utf8(out.data(), out.size())) {
        error("some documents are not valid UTF-8; see help unicode translate");
        return 459;
    }
    return 0;
}

ST_retcode report(const std::vector<std::pair<std::string, std::string>>& results) {
    std::string keys;
    for (const auto& r : results) keys += (keys.empty() ? "" : " ") + r.first;
    ST_retcode rc = set_local("tx_keys", keys);
    for (const auto& r : results)
        if (!rc) rc = set_local("tx_" + r.first, r.second);
    return rc;
}

}  // namespace
