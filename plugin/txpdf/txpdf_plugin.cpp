// The text of a PDF file, through PDFium (BSD 3-clause). Global TX_ARG: the PDF; TX_ARG2: the file to write.
#include <fpdf_text.h>
#include <fpdfview.h>

#include <fstream>
#include <iterator>
#include <string>
#include <vector>

#include "stplugin.h"
#define TX_PLUGIN_NAME "txpdf"
#include "../common/pdf_text.hpp"
#include "../common/spi_util.hpp"

#ifdef _WIN32
#define WIN32_LEAN_AND_MEAN
#define NOMINMAX
#include <windows.h>
#include <delayimp.h>

namespace {

// PDFium lies beside the plugin as txpdfium.dll, where Windows would not look: it is loaded from there by hand
HMODULE load_pdfium() {
    static HMODULE dll = nullptr;
    if (dll) return dll;
    HMODULE self = nullptr;
    if (!GetModuleHandleExW(GET_MODULE_HANDLE_EX_FLAG_FROM_ADDRESS | GET_MODULE_HANDLE_EX_FLAG_UNCHANGED_REFCOUNT,
                            reinterpret_cast<LPCWSTR>(&load_pdfium), &self))
        return nullptr;
    std::wstring path(32768, L'\0');
    path.resize(GetModuleFileNameW(self, &path[0], static_cast<DWORD>(path.size())));
    const auto cut = path.find_last_of(L"\\/");
    if (cut == std::wstring::npos) return nullptr;
    path.replace(cut + 1, std::wstring::npos, L"txpdfium.dll");
    dll = LoadLibraryExW(path.c_str(), nullptr, LOAD_WITH_ALTERED_SEARCH_PATH);
    return dll;
}

FARPROC WINAPI delay_hook(unsigned event, PDelayLoadInfo info) {
    if (event == dliNotePreLoadLibrary && _stricmp(info->szDll, "pdfium.dll") == 0)
        return reinterpret_cast<FARPROC>(load_pdfium());
    return nullptr;
}

}  // namespace

extern "C" const PfnDliHook __pfnDliNotifyHook2 = delay_hook;
#endif

namespace {

std::string macro(const char* name) {
    std::vector<char> buf(1u << 16, 0);
    auto n = buffer(name);
    SF_macro_use(n.data(), buf.data(), static_cast<ST_int>(buf.size() - 1));
    return buf.data();
}

ST_retcode read_pdf() {
    const std::string in = macro("TX_ARG"), to = macro("TX_ARG2");
    std::ifstream file(in, std::ios::binary);
    if (!file) return 601;
    const std::string bytes((std::istreambuf_iterator<char>(file)), std::istreambuf_iterator<char>());
    FPDF_DOCUMENT doc = FPDF_LoadMemDocument64(bytes.data(), bytes.size(), nullptr);
    if (!doc) {
        error(FPDF_GetLastError() == FPDF_ERR_PASSWORD ? "the PDF needs a password" : "not a readable PDF file");
        return 610;
    }
    std::string text;
    const int pages = FPDF_GetPageCount(doc);
    for (int p = 0; p < pages; ++p) {
        SF_poll();
        if (SW_stopflag) {
            FPDF_CloseDocument(doc);
            return 1;
        }
        FPDF_PAGE page = FPDF_LoadPage(doc, p);
        if (!page) continue;
        if (FPDF_TEXTPAGE t = FPDFText_LoadPage(page)) {
            const int n = FPDFText_CountChars(t);
            if (n > 0) {
                std::vector<unsigned short> u(static_cast<std::size_t>(n) + 1, 0);
                FPDFText_GetText(t, 0, n, u.data());
                if (!text.empty() && text.back() != '\n') text += '\n';
                tx_pdf::page_text(u, text);
            }
            FPDFText_ClosePage(t);
        }
        FPDF_ClosePage(page);
    }
    FPDF_CloseDocument(doc);
    std::ofstream out(to, std::ios::binary | std::ios::trunc);
    out << text;
    if (!out.flush()) return 603;
    ST_retcode rc = set_local("tx_keys", "pages");
    if (!rc) rc = set_local("tx_pages", std::to_string(pages));
    return rc;
}

}  // namespace

STDLL stata_call(int, char**) {
    try {
#ifdef _WIN32
        if (!load_pdfium()) {
            error("txpdfium.dll was not found beside the plugin: type tx install again");
            return 601;
        }
#endif
        FPDF_InitLibrary();
        const ST_retcode rc = read_pdf();
        FPDF_DestroyLibrary();
        return rc;
    } catch (const std::exception& e) {
        error(e.what());
        return 920;
    }
}
