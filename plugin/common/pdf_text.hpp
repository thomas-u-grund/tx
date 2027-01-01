// The text of PDF pages as PDFium gives it, turned into UTF-8. Shared by txpdf and txocr.
#pragma once
#include <string>
#include <vector>

namespace tx_pdf {

void append(std::string& out, unsigned long c) {
    if (c < 0x80) out += static_cast<char>(c);
    else if (c < 0x800) out += static_cast<char>(0xC0 | (c >> 6)), out += static_cast<char>(0x80 | (c & 63));
    else if (c < 0x10000)
        out += static_cast<char>(0xE0 | (c >> 12)), out += static_cast<char>(0x80 | ((c >> 6) & 63)),
            out += static_cast<char>(0x80 | (c & 63));
    else
        out += static_cast<char>(0xF0 | (c >> 18)), out += static_cast<char>(0x80 | ((c >> 12) & 63)),
            out += static_cast<char>(0x80 | ((c >> 6) & 63)), out += static_cast<char>(0x80 | (c & 63));
}

// One page as UTF-8. A word broken at the end of a line is put together again.
void page_text(const std::vector<unsigned short>& u, std::string& out) {
    bool joining = false;
    for (std::size_t i = 0; i < u.size(); ++i) {
        unsigned long c = u[i];
        if (!c) break;
        if (c == 0x02 || c == 0xFFFE || c == 0x00AD) {  // PDFium's marks of a hyphen that only breaks a line
            joining = true;
            continue;
        }
        if (c == '\r' || c == '\n') {
            if (!joining && c == '\n') out += '\n';
            continue;
        }
        joining = false;
        if (c >= 0xD800 && c < 0xDC00 && i + 1 < u.size() && u[i + 1] >= 0xDC00 && u[i + 1] < 0xE000)
            c = 0x10000 + ((c - 0xD800) << 10) + (u[++i] - 0xDC00);
        else if (c >= 0xD800 && c < 0xE000)
            continue;
        if (c < 0x20 && c != '\t') continue;
        append(out, c);
    }
}

}  // namespace tx_pdf
