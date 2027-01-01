// E-mail to CSV (RFC 5322 messages, MIME parts, RFC 2047 words in headers, mbox mailboxes).
#include <algorithm>
#include <cctype>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <fstream>
#include <map>
#include <stdexcept>

#include "tx/convert.hpp"
#include "tx/utf8.hpp"

namespace tx {
namespace {

std::string lower(std::string s) {
    for (char& c : s)
        if (c >= 'A' && c <= 'Z') c = static_cast<char>(c - 'A' + 'a');
    return s;
}
std::string trim(const std::string& s) {
    const std::size_t a = s.find_first_not_of(" \t\r\n");
    if (a == std::string::npos) return "";
    return s.substr(a, s.find_last_not_of(" \t\r\n") - a + 1);
}
bool starts(const std::string& s, const char* with) { return s.compare(0, std::strlen(with), with) == 0; }

void append_utf8(std::string& s, unsigned long cp) {
    if (cp < 0x80) s += static_cast<char>(cp);
    else if (cp < 0x800) s += static_cast<char>(0xC0 | (cp >> 6)), s += static_cast<char>(0x80 | (cp & 63));
    else
        s += static_cast<char>(0xE0 | (cp >> 12)), s += static_cast<char>(0x80 | ((cp >> 6) & 63)),
            s += static_cast<char>(0x80 | (cp & 63));
}

// Bytes in the character set named, as UTF-8. Sets unknown when the set is not one of those handled and the bytes are
// not UTF-8 already; what cannot be read becomes U+FFFD.
std::string to_utf8(const std::string& s, const std::string& charset, bool& unknown) {
    const std::string set = lower(charset);
    const bool latin9 = set == "iso-8859-15";
    const bool western = latin9 || set == "iso-8859-1" || set == "windows-1252" || set == "cp1252";
    const bool valid = valid_utf8(s.data(), s.size());
    // text declared Latin but holding well-formed UTF-8 is UTF-8 wrongly declared
    if (valid) return s;
    if (!western && set != "" && set != "utf-8" && set != "utf8" && set != "us-ascii") unknown = true;
    static const unsigned short high[32] = {0x20AC, 0xFFFD, 0x201A, 0x0192, 0x201E, 0x2026, 0x2020, 0x2021,
                                            0x02C6, 0x2030, 0x0160, 0x2039, 0x0152, 0xFFFD, 0x017D, 0xFFFD,
                                            0xFFFD, 0x2018, 0x2019, 0x201C, 0x201D, 0x2022, 0x2013, 0x2014,
                                            0x02DC, 0x2122, 0x0161, 0x203A, 0x0153, 0xFFFD, 0x017E, 0x0178};
    std::string out;
    const bool map = western || set == "" || set == "us-ascii";
    for (std::size_t i = 0; i < s.size(); ++i) {
        const auto c = static_cast<unsigned char>(s[i]);
        if (c < 0x80) out += s[i];
        else if (!map) {  // UTF-8 with a damaged place, or a set not handled: keep the sequences that are well formed
            const std::size_t n = c >= 0xF0 ? 4 : c >= 0xE0 ? 3 : c >= 0xC0 ? 2 : 1;
            if (n > 1 && i + n <= s.size() && valid_utf8(s.data() + i, n)) out.append(s, i, n), i += n - 1;
            else append_utf8(out, 0xFFFD);
        } else {
            unsigned long cp = c < 0xA0 ? high[c - 0x80] : c;
            if (latin9) {
                if (c == 0xA4) cp = 0x20AC;
                else if (c == 0xA6) cp = 0x0160;
                else if (c == 0xA8) cp = 0x0161;
                else if (c == 0xB4) cp = 0x017D;
                else if (c == 0xB8) cp = 0x017E;
                else if (c == 0xBC) cp = 0x0152;
                else if (c == 0xBD) cp = 0x0153;
                else if (c == 0xBE) cp = 0x0178;
            }
            append_utf8(out, cp);
        }
    }
    return out;
}

int hex(char c) {
    return c >= '0' && c <= '9' ? c - '0' : c >= 'A' && c <= 'F' ? c - 'A' + 10 : c >= 'a' && c <= 'f' ? c - 'a' + 10 : -1;
}

std::string base64(const std::string& s) {
    std::string out;
    unsigned value = 0;
    int bits = 0;
    for (char ch : s) {
        const int v = ch >= 'A' && ch <= 'Z' ? ch - 'A' : ch >= 'a' && ch <= 'z' ? ch - 'a' + 26
                      : ch >= '0' && ch <= '9' ? ch - '0' + 52 : ch == '+' ? 62 : ch == '/' ? 63 : -1;
        if (ch == '=') break;
        if (v < 0) continue;
        value = (value << 6) | static_cast<unsigned>(v);
        bits += 6;
        if (bits >= 8) bits -= 8, out += static_cast<char>((value >> bits) & 0xFF);
    }
    return out;
}

// Quoted-printable; in the words of headers "_" stands for a blank.
std::string quoted_printable(const std::string& s, bool header) {
    std::string out;
    for (std::size_t i = 0; i < s.size(); ++i) {
        if (s[i] == '=') {
            if (i + 1 < s.size() && s[i + 1] == '\n') {  // a line broken for transport
                ++i;
                continue;
            }
            if (i + 2 < s.size() && hex(s[i + 1]) >= 0 && hex(s[i + 2]) >= 0) {
                out += static_cast<char>(hex(s[i + 1]) * 16 + hex(s[i + 2]));
                i += 2;
                continue;
            }
        }
        out += header && s[i] == '_' ? ' ' : s[i];
    }
    return out;
}

// A header value with its =?charset?B|Q?...?= words decoded; blanks between two such words go.
std::string words(const std::string& s, bool& unknown) {
    std::string out, plain;
    std::string held, held_set;  // bytes of adjacent words of one character set, converted together
    auto flush = [&] {
        if (!held.empty()) out += to_utf8(held, held_set, unknown), held.clear();
    };
    std::size_t i = 0;
    bool after_word = false;
    while (i < s.size()) {
        if (s.compare(i, 2, "=?") == 0) {
            const std::size_t a = s.find('?', i + 2), b = a == std::string::npos ? a : s.find('?', a + 1);
            const std::size_t e = b == std::string::npos ? b : s.find("?=", b + 1);
            if (e != std::string::npos && b == a + 2) {
                std::string set = s.substr(i + 2, a - i - 2);
                set = set.substr(0, set.find('*'));
                const char how = static_cast<char>(std::toupper(static_cast<unsigned char>(s[a + 1])));
                const std::string body = s.substr(b + 1, e - b - 1);
                if (!after_word || !trim(plain).empty()) flush(), out += to_utf8(plain, "", unknown);
                plain.clear();
                if (set != held_set) flush();
                held_set = set;
                held += how == 'B' ? base64(body) : quoted_printable(body, true);
                after_word = true;
                i = e + 2;
                continue;
            }
        }
        plain += s[i++];
    }
    flush();
    out += to_utf8(plain, "", unknown);
    return out;
}

using Headers = std::multimap<std::string, std::string>;

// Splits a message or part into its headers (names lowercased, folded lines joined) and body.
void split(const std::string& s, Headers& headers, std::string& body) {
    std::size_t at = 0;
    std::string name, value;
    auto close = [&] {
        if (!name.empty()) headers.emplace(name, trim(value));
        name.clear();
        value.clear();
    };
    while (at < s.size()) {
        std::size_t end = s.find('\n', at);
        if (end == std::string::npos) end = s.size();
        const std::string line = s.substr(at, end - at);
        if (line.empty()) {
            at = end + 1;
            break;
        }
        if (line[0] == ' ' || line[0] == '\t') value += " " + trim(line);
        else {
            const std::size_t colon = line.find(':');
            if (colon == std::string::npos || line.find_first_of(" \t") < colon) break;  // no header: the body begins
            close();
            name = lower(line.substr(0, colon));
            value = line.substr(colon + 1);
        }
        at = end + 1;
    }
    close();
    body = at < s.size() ? s.substr(at) : "";
}

std::string header(const Headers& h, const char* name) {
    const auto it = h.find(name);
    return it == h.end() ? "" : it->second;
}

// The value of a parameter of a header such as Content-Type: text/plain; charset="utf-8". Also the extended forms
// name*=charset''percent-encoded and name*0=, name*1= (RFC 2231).
std::string parameter(const std::string& value, const std::string& name, bool& unknown) {
    std::map<std::string, std::string> all;
    std::size_t i = value.find(';');
    while (i != std::string::npos && i < value.size()) {
        const std::size_t eq = value.find('=', i + 1);
        if (eq == std::string::npos) break;
        const std::string key = lower(trim(value.substr(i + 1, eq - i - 1)));
        std::size_t j = eq + 1;
        while (j < value.size() && value[j] == ' ') ++j;
        std::string v;
        if (j < value.size() && value[j] == '"') {
            for (++j; j < value.size() && value[j] != '"'; ++j) {
                if (value[j] == '\\' && j + 1 < value.size()) ++j;
                v += value[j];
            }
            i = value.find(';', j);
        } else {
            i = value.find(';', j);
            v = trim(value.substr(j, i == std::string::npos ? i : i - j));
        }
        all[key] = v;
    }
    if (all.count(name)) return words(all[name], unknown);
    std::string joined;
    bool encoded = false;
    if (all.count(name + "*")) joined = all[name + "*"], encoded = true;
    else
        for (int k = 0; k < 100; ++k) {
            const std::string key = name + "*" + std::to_string(k);
            if (all.count(key)) joined += all[key];
            else if (all.count(key + "*")) joined += all[key + "*"], encoded = true;
            else break;
        }
    if (!encoded) return joined;
    std::string set;
    const std::size_t a = joined.find('\''), b = a == std::string::npos ? a : joined.find('\'', a + 1);
    if (b != std::string::npos) set = joined.substr(0, a), joined = joined.substr(b + 1);
    std::string bytes;
    for (std::size_t k = 0; k < joined.size(); ++k) {
        if (joined[k] == '%' && k + 2 < joined.size() && hex(joined[k + 1]) >= 0 && hex(joined[k + 2]) >= 0)
            bytes += static_cast<char>(hex(joined[k + 1]) * 16 + hex(joined[k + 2])), k += 2;
        else bytes += joined[k];
    }
    return to_utf8(bytes, set, unknown);
}

struct Body {
    std::string plain, html;
    std::vector<std::string> attachments;
    bool unknown = false;
};

void part(const Headers& h, const std::string& body, Body& out, int depth) {
    const std::string type = header(h, "content-type"), disposition = header(h, "content-disposition");
    const std::string mime = lower(trim(type.substr(0, type.find(';'))));
    bool ignored = false;
    std::string file = parameter(disposition, "filename", ignored);
    if (file.empty()) file = parameter(type, "name", ignored);
    if (starts(mime, "multipart/") && depth < 20) {
        const std::string boundary = parameter(type, "boundary", ignored);
        if (boundary.empty()) return;
        const std::string mark = "--" + boundary;
        std::size_t at = 0, from = std::string::npos;
        while (at <= body.size()) {
            std::size_t end = body.find('\n', at);
            if (end == std::string::npos) end = body.size();
            const std::string line = body.substr(at, end - at);
            const bool delimiter = starts(line, mark.c_str()) &&
                                   (trim(line.substr(mark.size())).empty() || trim(line.substr(mark.size())) == "--");
            if (delimiter || end == body.size()) {
                if (from != std::string::npos) {
                    const std::size_t to = delimiter ? (at ? at - 1 : 0) : body.size();
                    Headers inner;
                    std::string text;
                    split(body.substr(from, to > from ? to - from : 0), inner, text);
                    part(inner, text, out, depth + 1);
                }
                if (delimiter && trim(line.substr(mark.size())) == "--") return;
                from = end + 1;
                if (!delimiter) return;
            }
            at = end + 1;
        }
        return;
    }
    const bool attached = lower(trim(disposition.substr(0, disposition.find(';')))) == "attachment";
    const bool text = mime.empty() || mime == "text/plain", html = mime == "text/html";
    if (attached || (!text && !html)) {
        // the signature of a signed message is not something the writer attached
        if (mime != "application/pgp-signature" && mime != "application/pkcs7-signature" &&
            (attached || !file.empty() || mime == "message/rfc822"))
            out.attachments.push_back(file.empty() ? mime : file);
        return;
    }
    const std::string how = lower(trim(header(h, "content-transfer-encoding")));
    const std::string bytes = how == "base64" ? base64(body) : how == "quoted-printable" ? quoted_printable(body, false) : body;
    std::string decoded = to_utf8(bytes, parameter(type, "charset", ignored), out.unknown);
    decoded.erase(std::remove(decoded.begin(), decoded.end(), '\r'), decoded.end());
    std::string& into = text ? out.plain : out.html;
    if (!into.empty()) into += "\n";
    into += decoded;
}

// The lines of a text without what is quoted from earlier messages: lines beginning with ">", the line that announces
// them ("On ... wrote:", which mail programs may break in two), and all that follows an Outlook separator.
std::string unquoted(const std::string& s) {
    std::vector<std::string> lines;
    for (std::size_t at = 0; at <= s.size();) {
        std::size_t end = s.find('\n', at);
        if (end == std::string::npos) end = s.size();
        lines.push_back(s.substr(at, end - at));
        at = end + 1;
    }
    auto quote = [&](std::size_t i) { return i < lines.size() && !lines[i].empty() && trim(lines[i])[0] == '>'; };
    auto wrote = [](const std::string& t) {
        for (const char* end : {"wrote:", "schrieb:", "a \xC3\xA9\x63rit :", "a \xC3\xA9\x63rit:", "escribi\xC3\xB3:", "ha scritto:"}) {
            const std::size_t n = std::strlen(end);
            if (t.size() >= n && t.compare(t.size() - n, n, end) == 0) return true;
        }
        return false;
    };
    // the next line that is not blank is quoted
    auto before_quote = [&](std::size_t i) {
        while (i < lines.size() && trim(lines[i]).empty()) ++i;
        return quote(i);
    };
    std::vector<std::string> kept;
    for (std::size_t i = 0; i < lines.size(); ++i) {
        const std::string t = trim(lines[i]);
        if (quote(i)) continue;
        if (wrote(t) && before_quote(i + 1)) {
            // the first half of the announcement, if it was broken
            if (!kept.empty() && (starts(trim(kept.back()), "On ") || starts(trim(kept.back()), "Am ")) && !starts(t, "On "))
                kept.pop_back();
            continue;
        }
        if (starts(t, "-----Original Message-----") || starts(t, "-----Urspr\xC3\xBCngliche Nachricht-----")) break;
        if (starts(t, "From: ") && i + 1 < lines.size() &&
            (starts(trim(lines[i + 1]), "Sent: ") || (i + 2 < lines.size() && starts(trim(lines[i + 2]), "Sent: ")))) {
            if (!kept.empty() && starts(trim(kept.back()), "________")) kept.pop_back();
            break;
        }
        // "On ... wrote:" followed by a message quoted without ">", to the end
        if (wrote(t) && starts(t, "On ") && !before_quote(i + 1)) {
            std::size_t j = i + 1;
            while (j < lines.size() && trim(lines[j]).empty()) ++j;
            if (j == lines.size()) break;
        }
        kept.push_back(lines[i]);
    }
    std::string out;
    for (const auto& l : kept) out += l + "\n";
    return trim(out);
}

// "Ann Example <ann@example.org>", "ann@example.org (Ann Example)" or the address alone.
void address(const std::string& from, std::string& name, std::string& mail) {
    const std::size_t open = from.rfind('<'), close = from.rfind('>');
    if (open != std::string::npos && close != std::string::npos && close > open) {
        mail = trim(from.substr(open + 1, close - open - 1));
        name = trim(from.substr(0, open));
    } else {
        const std::size_t paren = from.find('(');
        mail = trim(from.substr(0, paren));
        name = paren == std::string::npos ? "" : trim(from.substr(paren + 1, from.rfind(')') - paren - 1));
    }
    if (name.size() > 1 && name.front() == '"' && name.back() == '"') name = name.substr(1, name.size() - 2);
}

// Days since 1970-01-01 and back (proleptic Gregorian calendar).
long long days_of(int y, int m, int d) {
    y -= m <= 2;
    const long long era = (y >= 0 ? y : y - 399) / 400, yoe = y - era * 400;
    const long long doy = (153 * (m + (m > 2 ? -3 : 9)) + 2) / 5 + d - 1;
    return era * 146097 + yoe * 365 + yoe / 4 - yoe / 100 + doy - 719468;
}
std::string day_text(long long z) {
    z += 719468;
    const long long era = (z >= 0 ? z : z - 146096) / 146097, doe = z - era * 146097;
    const long long yoe = (doe - doe / 1460 + doe / 36524 - doe / 146096) / 365;
    const long long doy = doe - (365 * yoe + yoe / 4 - yoe / 100), mp = (5 * doy + 2) / 153;
    const long long d = doy - (153 * mp + 2) / 5 + 1, m = mp < 10 ? mp + 3 : mp - 9;
    char out[16];
    std::snprintf(out, sizeof out, "%04d-%02d-%02d", static_cast<int>(yoe + era * 400 + (m <= 2)), static_cast<int>(m),
                  static_cast<int>(d));
    return out;
}

// "Tue, 3 Mar 2026 14:05:00 +0100 (CET)": the day as the sender wrote it, and the moment in UTC.
void date_of(std::string s, std::string& date, std::string& datetime) {
    const std::size_t comma = s.find(',');
    if (comma != std::string::npos) s = s.substr(comma + 1);
    char month[4] = "", zone[8] = "";
    int d = 0, y = 0, hh = 0, mm = 0, ss = 0;
    int got = std::sscanf(s.c_str(), " %d %3s %d %d:%d:%d %7s", &d, month, &y, &hh, &mm, &ss, zone);
    if (got < 6) {
        ss = 0;
        got = std::sscanf(s.c_str(), " %d %3s %d %d:%d %7s", &d, month, &y, &hh, &mm, zone);
        if (got < 5) return;
    }
    static const char* months[] = {"jan", "feb", "mar", "apr", "may", "jun", "jul", "aug", "sep", "oct", "nov", "dec"};
    int m = 0;
    for (int i = 0; i < 12; ++i)
        if (lower(month) == months[i]) m = i + 1;
    if (y < 50) y += 2000;
    else if (y < 1000) y += 1900;
    if (!m || d < 1 || d > 31 || y > 9999 || hh < 0 || hh > 23 || mm < 0 || mm > 59 || ss < 0 || ss > 60) return;
    int offset = 0;
    if ((zone[0] == '+' || zone[0] == '-') && std::strlen(zone) >= 5) {
        const int v = std::atoi(zone + 1);
        offset = (v / 100) * 60 + v % 100;
        if (zone[0] == '-') offset = -offset;
    } else {
        static const std::pair<const char*, int> named[] = {{"EST", -300}, {"EDT", -240}, {"CST", -360}, {"CDT", -300},
                                                            {"MST", -420}, {"MDT", -360}, {"PST", -480}, {"PDT", -420}};
        for (const auto& z : named)
            if (std::strcmp(zone, z.first) == 0) offset = z.second;
    }
    const long long day = days_of(y, m, d);
    date = day_text(day);
    long long minutes = day * 1440 + hh * 60 + mm - offset;
    const long long utc_day = (minutes >= 0 ? minutes : minutes - 1439) / 1440;
    minutes -= utc_day * 1440;
    char clock[12];
    std::snprintf(clock, sizeof clock, " %02d:%02d:%02d", static_cast<int>(minutes / 60), static_cast<int>(minutes % 60),
                  std::min(ss, 59));
    datetime = day_text(utc_day) + clock;
}

// "From sender Tue Mar 03 14:05:00 2026": a line that only begins with "From " is part of a message.
bool separator(const std::string& line) {
    if (!starts(line, "From ")) return false;
    bool clock = false, year = false;
    for (std::size_t i = 5; i < line.size(); ++i) {
        auto digit = [&](std::size_t k) { return k < line.size() && std::isdigit(static_cast<unsigned char>(line[k])); };
        if (line[i] == ':' && digit(i - 1) && digit(i + 1) && digit(i + 2)) clock = true;
        if (line[i - 1] == ' ' && digit(i) && digit(i + 1) && digit(i + 2) && digit(i + 3) && !digit(i + 4)) year = true;
    }
    return clock && year;
}

}  // namespace

MailCounts mail_to_csv(const std::vector<std::pair<std::string, std::string>>& files, const std::string& out,
                       bool keep_quoted) {
    std::ofstream csv(out, std::ios::binary | std::ios::trunc);
    csv << "file,message,message_id,in_reply_to,date,datetime,from_name,from_address,to,cc,subject,text,attachments,"
           "attachment_names\n";
    MailCounts counts;
    for (const auto& file : files) {
        std::ifstream in(file.first, std::ios::binary);
        if (!in) throw std::runtime_error("cannot read " + file.first);
        std::string message, line;
        bool blank = true, mbox = false, first = true;
        std::size_t number = 0;
        auto close = [&] {
            if (trim(message).empty()) return;
            Headers h;
            std::string body;
            split(message, h, body);
            message.clear();
            if (h.empty()) throw std::runtime_error(file.second + " does not look like e-mail: it has no headers");
            Body b;
            part(h, body, b, 0);
            std::string text = !trim(b.plain).empty() || b.html.empty() ? b.plain : html_fragment(b.html);
            text = keep_quoted ? trim(text) : unquoted(text);
            bool unknown = b.unknown;
            std::string name, from, date, datetime, names;
            address(words(header(h, "from"), unknown), name, from);
            date_of(header(h, "date"), date, datetime);
            for (const auto& a : b.attachments) names += (names.empty() ? "" : "; ") + a;
            const std::string fields[] = {file.second, std::to_string(++number), header(h, "message-id"),
                                          header(h, "in-reply-to"), date, datetime, name, from,
                                          words(header(h, "to"), unknown), words(header(h, "cc"), unknown),
                                          words(header(h, "subject"), unknown), text,
                                          std::to_string(b.attachments.size()), names};
            bool comma = false;
            for (const auto& f : fields) {
                bool ignored = false;
                csv << (comma ? "," : "") << csv_quoted(to_utf8(f, "", ignored));
                comma = true;
            }
            csv << '\n';
            ++counts.messages;
            if (unknown) ++counts.charsets;
        };
        // a mailbox begins each message with a line "From sender date" after an empty one; in the text, lines that
        // begin with "From " are written ">From " (not every program does)
        while (std::getline(in, line)) {
            if (!line.empty() && line.back() == '\r') line.pop_back();
            if (first) {
                if (line.compare(0, 3, "\xEF\xBB\xBF") == 0) line.erase(0, 3);
                mbox = separator(line);
                first = false;
                if (mbox) continue;
            }
            if (mbox) {
                if (blank && separator(line)) {
                    close();
                    blank = false;
                    continue;
                }
                const std::size_t marks = line.find_first_not_of('>');
                if (marks && marks != std::string::npos && line.compare(marks, 5, "From ") == 0) line.erase(0, 1);
            }
            blank = line.empty();
            message += line;
            message += '\n';
        }
        close();
    }
    if (!csv) throw std::runtime_error("could not write the messages");
    return counts;
}

}  // namespace tx
