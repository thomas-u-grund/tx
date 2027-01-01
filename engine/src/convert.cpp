#include "tx/convert.hpp"
#include "tx/xml.hpp"

#include <cstdlib>
#include <fstream>
#include <iterator>
#include <stdexcept>
#include <algorithm>
#include <cctype>
#include <unordered_map>
#include <unordered_set>
#include <vector>

#include "json.hpp"
#include "tx/utf8.hpp"

namespace tx {
namespace {

using Json = nlohmann::ordered_json;

std::string slurp(const std::string& path) {
    std::ifstream in(path, std::ios::binary);
    if (!in) throw std::runtime_error("cannot read " + path);
    std::string s((std::istreambuf_iterator<char>(in)), std::istreambuf_iterator<char>());
    if (s.compare(0, 3, "\xEF\xBB\xBF") == 0) s.erase(0, 3);
    return s;
}

// Stata's CSV reader does not reliably undouble quotes, so they travel as the unit separator and tx import puts them back.
std::string quoted(const std::string& s) {
    std::string out = "\"";
    for (char c : s) {
        if (c == '"') out += '\x1F';
        else if (c != '\0' && c != '\x1F') out += c;
    }
    return out + "\"";
}

std::string utf8(unsigned long cp) {
    std::string s;
    if (cp < 0x80) s += static_cast<char>(cp);
    else if (cp < 0x800) s += static_cast<char>(0xC0 | (cp >> 6)), s += static_cast<char>(0x80 | (cp & 63));
    else if (cp < 0x10000)
        s += static_cast<char>(0xE0 | (cp >> 12)), s += static_cast<char>(0x80 | ((cp >> 6) & 63)),
            s += static_cast<char>(0x80 | (cp & 63));
    else
        s += static_cast<char>(0xF0 | ((cp >> 18) & 7)), s += static_cast<char>(0x80 | ((cp >> 12) & 63)),
            s += static_cast<char>(0x80 | ((cp >> 6) & 63)), s += static_cast<char>(0x80 | (cp & 63));
    return s;
}

// Character data with its entities replaced.
std::string decoded(const std::string& s) {
    std::string out;
    for (std::size_t i = 0; i < s.size(); ++i) {
        const std::size_t end = s[i] == '&' ? s.find(';', i) : std::string::npos;
        if (end == std::string::npos || end - i > 10) {
            out += s[i];
            continue;
        }
        const std::string name = s.substr(i + 1, end - i - 1);
        if (name == "amp") out += '&';
        else if (name == "lt") out += '<';
        else if (name == "gt") out += '>';
        else if (name == "quot") out += '"';
        else if (name == "apos") out += '\'';
        else if (name.size() > 1 && name[0] == '#')
            out += utf8(name[1] == 'x' ? std::strtoul(name.c_str() + 2, nullptr, 16) : std::strtoul(name.c_str() + 1, nullptr, 10));
        else out += s.substr(i, end - i + 1);
        i = end;
    }
    return out;
}

void write_csv(const std::vector<Json>& records, const std::string& in, const std::string& out) {
    std::vector<std::string> keys;
    std::unordered_map<std::string, std::size_t> column;
    for (const Json& r : records) {
        if (!r.is_object()) throw std::runtime_error("every record must be a JSON object");
        for (const auto& item : r.items())
            if (column.emplace(item.key(), keys.size()).second) keys.push_back(item.key());
    }
    if (keys.empty()) throw std::runtime_error("no records in " + in);
    std::ofstream o(out, std::ios::binary);
    for (std::size_t k = 0; k < keys.size(); ++k) o << (k ? "," : "") << quoted(keys[k]);
    o << "\n";
    for (const Json& r : records) {
        for (std::size_t k = 0; k < keys.size(); ++k) {
            if (k) o << ",";
            const auto it = r.find(keys[k]);
            if (it == r.end() || it->is_null()) continue;
            if (it->is_string()) o << quoted(it->template get<std::string>());
            else if (it->is_boolean()) o << (it->template get<bool>() ? "1" : "0");
            else if (it->is_number()) o << it->dump();
            else o << quoted(it->dump());
        }
        o << "\n";
    }
    if (!o.flush()) throw std::runtime_error("cannot write " + out);
}

}  // namespace

std::size_t json_to_csv(const std::string& in, const std::string& out) {
    const std::string text = slurp(in);
    std::vector<Json> records;
    const std::size_t start = text.find_first_not_of(" \t\r\n");
    try {
        if (start != std::string::npos && text[start] == '[') {
            for (auto& r : Json::parse(text)) records.push_back(std::move(r));
        } else {
            std::size_t line = 0;
            for (std::size_t p = 0; p < text.size();) {
                std::size_t q = text.find('\n', p);
                if (q == std::string::npos) q = text.size();
                ++line;
                const std::string one = text.substr(p, q - p);
                if (one.find_first_not_of(" \t\r") != std::string::npos) {
                    try {
                        records.push_back(Json::parse(one));
                    } catch (const Json::exception&) {
                        throw std::runtime_error("line " + std::to_string(line) + " of " + in + " is not JSON");
                    }
                }
                p = q + 1;
            }
        }
    } catch (const Json::exception&) {
        throw std::runtime_error(in + " is not valid JSON");
    }
    write_csv(records, in, out);
    return records.size();
}

namespace {

using Node = XmlNode;

std::string trimmed(const std::string& s) {
    const std::size_t a = s.find_first_not_of(" \t\r\n");
    return a == std::string::npos ? "" : s.substr(a, s.find_last_not_of(" \t\r\n") - a + 1);
}

// A non-validating reader: elements, attributes, character data and CDATA; comments, declarations and processing
// instructions are skipped.
Node parse_xml(const std::string& s, const std::string& path) {
    const auto bad = [&] { return std::runtime_error(path + " is not well-formed XML"); };
    std::vector<Node> open(1);
    for (std::size_t i = 0; i < s.size();) {
        if (s[i] != '<') {
            std::size_t next = s.find('<', i);
            if (next == std::string::npos) next = s.size();
            open.back().text += decoded(s.substr(i, next - i));
            i = next;
        } else if (s.compare(i, 4, "<!--") == 0) {
            const std::size_t end = s.find("-->", i + 4);
            if (end == std::string::npos) throw bad();
            i = end + 3;
        } else if (s.compare(i, 9, "<![CDATA[") == 0) {
            const std::size_t end = s.find("]]>", i + 9);
            if (end == std::string::npos) throw bad();
            open.back().text += s.substr(i + 9, end - i - 9);
            i = end + 3;
        } else {
            std::size_t end = i + 1;
            char quote = 0;
            for (; end < s.size() && (quote || s[end] != '>'); ++end) {
                if (quote) quote = s[end] == quote ? 0 : quote;
                else if (s[end] == '"' || s[end] == '\'') quote = s[end];
            }
            if (end == s.size()) throw bad();
            std::string tag = s.substr(i + 1, end - i - 1);
            i = end + 1;
            if (tag.empty() || tag[0] == '?' || tag[0] == '!') continue;
            if (tag[0] == '/') {
                if (open.size() < 2 || trimmed(tag.substr(1)) != open.back().name) throw bad();
                Node done = std::move(open.back());
                open.pop_back();
                open.back().children.push_back(std::move(done));
                continue;
            }
            const bool empty = tag.back() == '/';
            if (empty) tag.pop_back();
            Node node;
            std::size_t p = tag.find_first_of(" \t\r\n");
            node.name = tag.substr(0, p);
            while (p < tag.size()) {
                const std::size_t a = tag.find_first_not_of(" \t\r\n", p);
                const std::size_t eq = a == std::string::npos ? a : tag.find('=', a);
                const std::size_t q = eq == std::string::npos ? eq : tag.find_first_of("\"'", eq);
                const std::size_t z = q == std::string::npos ? q : tag.find(tag[q], q + 1);
                if (z == std::string::npos) break;
                node.attributes.emplace_back(trimmed(tag.substr(a, eq - a)), decoded(tag.substr(q + 1, z - q - 1)));
                p = z + 1;
            }
            if (empty) open.back().children.push_back(std::move(node));
            else {
                if (open.size() > 200) throw std::runtime_error(path + " is nested too deeply");
                open.push_back(std::move(node));
            }
        }
    }
    if (open.size() != 1 || open[0].children.size() != 1) throw bad();
    return std::move(open[0].children[0]);
}

void flatten(const Node& node, const std::string& prefix, Json& row) {
    const auto add = [&](const std::string& key, const std::string& value) {
        if (value.empty()) return;
        if (!row.contains(key)) row[key] = value;
        else row[key] = row[key].template get<std::string>() + "; " + value;
    };
    for (const auto& a : node.attributes) add(prefix + "@" + a.first, a.second);
    add(prefix.empty() ? "text" : prefix.substr(0, prefix.size() - 1), trimmed(node.text));
    for (const Node& c : node.children) flatten(c, prefix + c.name + ".", row);
}

void collect(const Node& node, const std::string& name, std::vector<const Node*>& found) {
    if (node.name == name) {
        found.push_back(&node);
        return;
    }
    for (const Node& c : node.children) collect(c, name, found);
}

}  // namespace

std::size_t xml_to_csv(const std::string& in, const std::string& out, const std::string& record) {
    const Node root = parse_xml(slurp(in), in);
    std::string name = record;
    if (name.empty()) {
        std::unordered_map<std::string, std::size_t> seen;
        std::size_t best = 0;
        for (const Node& c : root.children)
            if (++seen[c.name] > best) best = seen[c.name], name = c.name;
    }
    std::vector<const Node*> found;
    collect(root, name, found);
    if (found.empty()) throw std::runtime_error("no element " + name + " in " + in);
    std::vector<Json> records;
    for (const Node* n : found) {
        Json row = Json::object();
        flatten(*n, "", row);
        records.push_back(std::move(row));
    }
    write_csv(records, in, out);
    return records.size();
}

void docx_to_text(const std::string& xml, const std::string& out) {
    const std::string s = slurp(xml);
    std::string text;
    bool in_text = false;
    for (std::size_t i = 0; i < s.size();) {
        if (s[i] != '<') {
            std::size_t next = s.find('<', i);
            if (next == std::string::npos) next = s.size();
            if (in_text) text += decoded(s.substr(i, next - i));
            i = next;
            continue;
        }
        const std::size_t end = s.find('>', i);
        if (end == std::string::npos) break;
        const std::string tag = s.substr(i + 1, end - i - 1);
        const std::size_t cut = tag.find_first_of(" /\t\r\n", 1);
        const std::string name = tag.substr(0, cut);
        if (name == "w:t") in_text = tag.back() != '/';
        else if (name == "/w:t") in_text = false;
        else if (name == "w:tab" && tag.find("w:pos") == std::string::npos) text += '\t';  // not a tab stop setting
        else if (name == "w:br" || name == "w:cr") text += '\n';
        else if (name == "/w:p" || (name == "w:p" && tag.back() == '/')) text += '\n';
        i = end + 1;
    }
    while (!text.empty() && text.back() == '\n') text.pop_back();
    std::ofstream o(out, std::ios::binary);
    o << text;
    if (!o.flush()) throw std::runtime_error("cannot write " + out);
}

namespace {

// Text in another encoding is taken to be Windows-1252, the usual case for old files.
const unsigned short kHigh[32] = {0x20AC, 0x81,   0x201A, 0x192,  0x201E, 0x2026, 0x2020, 0x2021, 0x2C6,  0x2030, 0x160,
                                  0x2039, 0x152,  0x8D,   0x17D,  0x8F,   0x90,   0x2018, 0x2019, 0x201C, 0x201D, 0x2022,
                                  0x2013, 0x2014, 0x2DC,  0x2122, 0x161,  0x203A, 0x153,  0x9D,   0x17E,  0x178};
unsigned long cp1252(unsigned char c) { return c >= 0x80 && c < 0xA0 ? kHigh[c - 0x80] : c; }

std::string as_utf8(const std::string& s) {
    if (valid_utf8(s.data(), s.size())) return s;
    std::string out;
    for (unsigned char c : s) out += utf8(cp1252(c));
    return out;
}

void save_text(std::string text, const std::string& out) {
    // no space at the ends of lines, at most one empty line between paragraphs
    std::string kept;
    std::size_t breaks = 0;
    for (char c : text) {
        if (c == '\r' || c == '\0') continue;
        if (c == '\n') {
            while (!kept.empty() && (kept.back() == ' ' || kept.back() == '\t')) kept.pop_back();
            if (++breaks > 2 || kept.empty()) continue;
        } else if (breaks && (c == ' ' || c == '\t')) {
            continue;
        } else
            breaks = 0;
        kept += c;
    }
    while (!kept.empty() && (kept.back() == '\n' || kept.back() == ' ')) kept.pop_back();
    std::ofstream o(out, std::ios::binary);
    o << kept;
    if (!o.flush()) throw std::runtime_error("cannot write " + out);
}

std::string lower_ascii(std::string s) {
    for (char& c : s)
        if (c >= 'A' && c <= 'Z') c += 32;
    return s;
}

std::string html_text(const std::string& raw) {
    static const std::unordered_map<std::string, unsigned long> named = {
        {"nbsp", 32},    {"amp", '&'},    {"lt", '<'},     {"gt", '>'},     {"quot", '"'},   {"apos", '\''},
        {"mdash", 8212}, {"ndash", 8211}, {"hellip", 8230}, {"lsquo", 8216}, {"rsquo", 8217}, {"ldquo", 8220},
        {"rdquo", 8221}, {"sbquo", 8218}, {"bdquo", 8222}, {"laquo", 171},  {"raquo", 187},  {"bull", 8226},
        {"middot", 183}, {"copy", 169},   {"reg", 174},    {"trade", 8482}, {"deg", 176},    {"euro", 8364},
        {"pound", 163},  {"yen", 165},    {"cent", 162},   {"sect", 167},   {"para", 182},   {"plusmn", 177},
        {"times", 215},  {"divide", 247}, {"frac12", 189}, {"frac14", 188}, {"eacute", 233}, {"egrave", 232},
        {"ecirc", 234},  {"agrave", 224}, {"aacute", 225}, {"acirc", 226},  {"auml", 228},   {"ouml", 246},
        {"uuml", 252},   {"Auml", 196},   {"Ouml", 214},   {"Uuml", 220},   {"szlig", 223},  {"ccedil", 231},
        {"ntilde", 241}, {"iacute", 237}, {"oacute", 243}, {"uacute", 250}, {"iuml", 239},   {"icirc", 238},
        {"ocirc", 244},  {"ugrave", 249}, {"ucirc", 251},  {"euml", 235},   {"oslash", 248}, {"aring", 229},
        {"aelig", 230},  {"Eacute", 201}, {"prime", 8242}, {"shy", 0},      {"ensp", 32},    {"emsp", 32},
        {"thinsp", 32},  {"zwnj", 0},     {"zwj", 0}};
    static const std::unordered_set<std::string> block = {
        "address", "article", "aside", "blockquote", "br",     "caption", "dd",      "div",    "dl",   "dt",
        "figcaption", "figure", "footer", "h1",      "h2",     "h3",      "h4",      "h5",     "h6",   "header",
        "hr",      "li",      "main",  "nav",        "ol",     "p",       "pre",     "section", "table", "tr",
        "ul",      "body",    "title"};
    static const std::unordered_set<std::string> unread = {"script", "style", "template", "noscript", "svg", "math", "iframe", "select"};
    const std::string s = as_utf8(raw);
    std::string text;
    int pre = 0;
    bool space = false;
    auto put = [&](const std::string& piece) {
        if (space && !text.empty() && text.back() != '\n' && text.back() != '\t') text += ' ';
        space = false;
        text += piece;
    };
    for (std::size_t i = 0; i < s.size();) {
        const char c = s[i];
        if (c == '<' && i + 1 < s.size() &&
            (std::isalpha(static_cast<unsigned char>(s[i + 1])) || s[i + 1] == '/' || s[i + 1] == '!' || s[i + 1] == '?')) {
            if (s.compare(i, 4, "<!--") == 0) {
                const std::size_t end = s.find("-->", i + 4);
                i = end == std::string::npos ? s.size() : end + 3;
                continue;
            }
            std::size_t end = i + 1;
            char quote = 0, before = 0;
            for (; end < s.size() && (quote || s[end] != '>'); ++end) {
                if (quote) quote = s[end] == quote ? 0 : quote;
                else if ((s[end] == '"' || s[end] == '\'') && before == '=') quote = s[end];
                if (s[end] != ' ') before = s[end];
            }
            const bool closing = s[i + 1] == '/';
            std::size_t from = i + (closing ? 2 : 1), to = from;
            while (to < end && std::isalnum(static_cast<unsigned char>(s[to]))) ++to;
            const std::string name = lower_ascii(s.substr(from, to - from));
            const bool empty = end > i && end <= s.size() && s[end - 1] == '/';
            i = end + 1;
            if (!closing && !empty && unread.count(name)) {  // leave out what is inside
                std::size_t at = i;
                for (;;) {
                    at = s.find("</", at);
                    if (at == std::string::npos || lower_ascii(s.substr(at + 2, name.size())) == name) break;
                    at += 2;
                }
                const std::size_t after = at == std::string::npos ? at : s.find('>', at);
                i = after == std::string::npos ? s.size() : after + 1;
                continue;
            }
            if (name == "pre") pre += closing ? -1 : 1;
            if (block.count(name)) {
                space = false;
                if (!text.empty()) {
                    if (text.back() != '\n' || name == "br") text += '\n';
                    if ((name == "p" || (name.size() == 2 && name[0] == 'h')) && closing) text += '\n';
                }
            } else if (closing && (name == "td" || name == "th")) {
                text += '\t';
                space = false;
            }
        } else if (c == '&') {
            const std::size_t end = s.find(';', i);
            unsigned long cp = 0;
            bool known = false;
            if (end != std::string::npos && end - i > 1 && end - i <= 10) {
                const std::string name = s.substr(i + 1, end - i - 1);
                if (name[0] == '#' && name.size() > 1) {
                    const bool hex = name[1] == 'x' || name[1] == 'X';
                    cp = std::strtoul(name.c_str() + (hex ? 2 : 1), nullptr, hex ? 16 : 10);
                    if (cp >= 0x80 && cp < 0xA0) cp = cp1252(static_cast<unsigned char>(cp));
                    known = cp > 0 && cp <= 0x10FFFF && (cp < 0xD800 || cp > 0xDFFF);
                } else {
                    const auto it = named.find(name);
                    if (it != named.end()) cp = it->second, known = true;
                }
            }
            if (!known) {
                put("&");
                ++i;
                continue;
            }
            if (cp == 32 || cp == 10 || cp == 9) space = true;
            else if (cp) put(utf8(cp));
            i = end + 1;
        } else if (!pre && (c == ' ' || c == '\n' || c == '\t' || c == '\r' || c == '\f')) {
            space = true;
            ++i;
        } else {
            put(std::string(1, c));
            ++i;
        }
    }
    return text;
}

}  // namespace

std::string html_fragment(const std::string& html) { return html_text(html); }
std::string csv_quoted(const std::string& value) { return quoted(value); }

XmlNode parse_xml_document(const std::string& s, const std::string& path) { return parse_xml(s, path); }

void html_to_text(const std::string& in, const std::string& out) { save_text(html_text(slurp(in)), out); }

void rtf_to_text(const std::string& in, const std::string& out) {
    const std::string s = slurp(in);
    if (s.compare(0, 5, "{\\rtf") != 0) throw std::runtime_error(in + " is not a Rich Text file");
    static const std::unordered_set<std::string> unread = {
        "fonttbl", "colortbl", "stylesheet", "info",    "pict",    "object",  "header",   "footer",  "headerl",
        "headerr", "footerl",  "footerr",    "footnote", "fldinst", "filetbl", "listtable", "revtbl", "themedata",
        "datastore", "latentstyles", "annotation", "listoverridetable", "rsidtbl", "generator", "xmlnstbl"};
    struct Group {
        bool skip = false;
        int uc = 1;
    };
    std::vector<Group> groups(1);
    std::string text;
    int pending = 0;  // characters that stand in for the Unicode one just read
    unsigned long high = 0;
    auto put = [&](unsigned long cp) {
        if (pending > 0) {
            --pending;
            return;
        }
        if (!groups.back().skip) text += utf8(cp);
    };
    for (std::size_t i = 0; i < s.size(); ++i) {
        const char c = s[i];
        if (c == '{') {
            if (groups.size() > 500) throw std::runtime_error(in + " is nested too deeply");
            groups.push_back(groups.back());
            pending = 0;
        } else if (c == '}') {
            if (groups.size() > 1) groups.pop_back();
            pending = 0;
        } else if (c == '\r' || c == '\n') {
        } else if (c != '\\') {
            put(cp1252(static_cast<unsigned char>(c)));
        } else {
            if (++i >= s.size()) break;
            const char d = s[i];
            if (std::isalpha(static_cast<unsigned char>(d))) {
                std::size_t j = i;
                while (j < s.size() && std::isalpha(static_cast<unsigned char>(s[j]))) ++j;
                const std::string word = s.substr(i, j - i);
                std::size_t k = j;
                if (k < s.size() && s[k] == '-') ++k;
                while (k < s.size() && std::isdigit(static_cast<unsigned char>(s[k]))) ++k;
                const long number = k > j ? std::strtol(s.substr(j, k - j).c_str(), nullptr, 10) : 0;
                i = k < s.size() && s[k] == ' ' ? k : k - 1;
                if (word == "bin") {
                    i += static_cast<std::size_t>(std::max(0L, number));
                } else if (unread.count(word)) {
                    groups.back().skip = true;
                } else if (word == "uc") {
                    groups.back().uc = static_cast<int>(std::max(0L, number));
                } else if (word == "u") {
                    unsigned long cp = static_cast<unsigned long>(number < 0 ? number + 65536 : number);
                    pending = 0;
                    if (cp >= 0xD800 && cp < 0xDC00) high = cp;
                    else {
                        if (cp >= 0xDC00 && cp < 0xE000) cp = high ? 0x10000 + ((high - 0xD800) << 10) + (cp - 0xDC00) : 0xFFFD;
                        high = 0;
                        put(cp);
                    }
                    pending = groups.back().uc;
                } else if (word == "par" || word == "line" || word == "sect" || word == "page" || word == "row") {
                    put('\n');
                } else if (word == "tab" || word == "cell") {
                    put('\t');
                } else if (word == "emdash") put(8212);
                else if (word == "endash") put(8211);
                else if (word == "lquote") put(8216);
                else if (word == "rquote") put(8217);
                else if (word == "ldblquote") put(8220);
                else if (word == "rdblquote") put(8221);
                else if (word == "bullet") put(8226);
            } else if (d == '\'') {
                if (i + 2 < s.size()) put(cp1252(static_cast<unsigned char>(std::strtoul(s.substr(i + 1, 2).c_str(), nullptr, 16))));
                i += 2;
            } else if (d == '*') {
                groups.back().skip = true;
            } else if (d == '~') {
                put(' ');
            } else if (d == '_') {
                put('-');
            } else if (d == '\n' || d == '\r') {
                put('\n');
            } else if (d == '\\' || d == '{' || d == '}') {
                put(static_cast<unsigned char>(d));
            }
        }
    }
    save_text(text, out);
}

void odt_to_text(const std::string& content_xml, const std::string& out) {
    const std::string s = slurp(content_xml);
    std::string text;
    int paragraph = 0, skip = 0;
    for (std::size_t i = 0; i < s.size();) {
        if (s[i] != '<') {
            std::size_t next = s.find('<', i);
            if (next == std::string::npos) next = s.size();
            if (paragraph > 0 && !skip) text += decoded(s.substr(i, next - i));
            i = next;
            continue;
        }
        const std::size_t end = s.find('>', i);
        if (end == std::string::npos) break;
        const std::string tag = s.substr(i + 1, end - i - 1);
        const std::size_t cut = tag.find_first_of(" /\t\r\n", 1);
        const std::string name = tag.substr(0, cut);
        const bool empty = !tag.empty() && tag.back() == '/';
        // left out: deleted text of tracked changes, comments and footnotes
        if (name == "text:tracked-changes" || name == "office:annotation" || name == "text:note") skip += !empty;
        else if (name == "/text:tracked-changes" || name == "/office:annotation" || name == "/text:note") --skip;
        else if (name == "text:p" || name == "text:h") {
            if (empty) text += skip ? "" : "\n";
            else ++paragraph;
        } else if (name == "/text:p" || name == "/text:h") {
            --paragraph;
            if (!skip) text += '\n';
        } else if (!skip && name == "text:tab") text += '\t';
        else if (!skip && name == "text:line-break") text += '\n';
        else if (!skip && name == "text:s") {
            const std::size_t at = tag.find("text:c=\"");
            const unsigned long n = at == std::string::npos ? 1 : std::strtoul(tag.c_str() + at + 8, nullptr, 10);
            text.append(std::min(n, 1000UL), ' ');
        }
        i = end + 1;
    }
    save_text(text, out);
}

void epub_to_text(const std::string& folder, const std::string& out) {
    // every path must stay inside the folder of the unpacked book
    auto inside = [](const std::string& path) {
        return !path.empty() && path[0] != '/' && path.find("..") == std::string::npos && path.find(':') == std::string::npos;
    };
    std::vector<const Node*> found;
    const Node container = parse_xml(slurp(folder + "/META-INF/container.xml"), "container.xml");
    collect(container, "rootfile", found);
    std::string package;
    if (!found.empty())
        for (const auto& a : found[0]->attributes)
            if (a.first == "full-path") package = a.second;
    if (!inside(package)) throw std::runtime_error("not an EPUB book");
    const Node opf = parse_xml(slurp(folder + "/" + package), package);
    const std::string base = package.find('/') == std::string::npos ? "" : package.substr(0, package.rfind('/') + 1);
    auto local = [](const std::string& name) { return name.substr(name.find(':') == std::string::npos ? 0 : name.find(':') + 1); };
    std::unordered_map<std::string, std::string> items;
    std::vector<std::string> order;
    for (const Node& part : opf.children)
        for (const Node& entry : part.children) {
            std::string id, href, ref;
            for (const auto& a : entry.attributes) {
                if (a.first == "id") id = a.second;
                if (a.first == "href") href = a.second;
                if (a.first == "idref") ref = a.second;
            }
            if (local(part.name) == "manifest" && local(entry.name) == "item") items[id] = href;
            if (local(part.name) == "spine" && local(entry.name) == "itemref") order.push_back(ref);
        }
    std::string text;
    for (const std::string& ref : order) {
        std::string href = items[ref], path;
        href = href.substr(0, href.find('#'));
        for (std::size_t i = 0; i < href.size(); ++i) {  // %20 and the like
            if (href[i] == '%' && i + 2 < href.size())
                path += static_cast<char>(std::strtoul(href.substr(i + 1, 2).c_str(), nullptr, 16)), i += 2;
            else
                path += href[i];
        }
        if (!inside(path)) continue;
        const std::string part = html_text(slurp(folder + "/" + base + path));
        if (!part.empty()) text += part + "\n\n";
    }
    if (order.empty()) throw std::runtime_error("the book lists no chapters");
    save_text(text, out);
}

}  // namespace tx
