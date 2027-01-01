// Text of scanned pages and pictures, through Tesseract (Apache 2.0). Pictures are read with stb_image (public domain),
// PDF pages drawn by PDFium. Globals TX_ARG: the file; TX_ARG2: the file to write; TX_ARG3: the folder of the model.
// Arguments: <model name> <dpi> <every page 0|1>.
#include <fpdf_text.h>
#include <fpdfview.h>
#include <leptonica/allheaders.h>
#include <tesseract/baseapi.h>

#define STB_IMAGE_IMPLEMENTATION
#define STBI_NO_HDR
#define STBI_NO_LINEAR
#include "stb_image.h"

#include <algorithm>
#include <cstdlib>
#include <cstring>
#include <fstream>
#include <iterator>
#include <memory>
#include <string>
#include <vector>

#include "stplugin.h"
#define TX_PLUGIN_NAME "txocr"
#include "../common/pdf_text.hpp"
#include "../common/spi_util.hpp"

namespace {

std::string macro(const char* name) {
    std::vector<char> buf(1u << 16, 0);
    auto n = buffer(name);
    SF_macro_use(n.data(), buf.data(), static_cast<ST_int>(buf.size() - 1));
    return buf.data();
}

// The text Tesseract finds in a grey picture, one byte per pixel.
void recognise(tesseract::TessBaseAPI& api, const unsigned char* grey, int width, int height, int stride, int dpi,
               std::string& out) {
    api.SetImage(grey, width, height, 1, stride);
    api.SetSourceResolution(dpi);
    const std::unique_ptr<char[]> found(api.GetUTF8Text());
    if (!found) return;
    if (!out.empty() && out.back() != '\n') out += '\n';
    out += found.get();
}

// The text a page already carries, if any.
std::string layer(FPDF_PAGE page) {
    std::string out;
    if (FPDF_TEXTPAGE t = FPDFText_LoadPage(page)) {
        const int n = FPDFText_CountChars(t);
        if (n > 0) {
            std::vector<unsigned short> u(static_cast<std::size_t>(n) + 1, 0);
            FPDFText_GetText(t, 0, n, u.data());
            tx_pdf::page_text(u, out);
        }
        FPDFText_ClosePage(t);
    }
    return out;
}

ST_retcode read(int argc, char* argv[]) {
    if (argc != 3) return 198;
    const std::string in = macro("TX_ARG"), to = macro("TX_ARG2"), folder = macro("TX_ARG3");
    const int dpi = std::max(72, std::min(1200, std::atoi(argv[1])));
    const bool every = std::strcmp(argv[2], "1") == 0;
    std::ifstream file(in, std::ios::binary);
    if (!file) return 601;
    const std::string bytes((std::istreambuf_iterator<char>(file)), std::istreambuf_iterator<char>());

    setMsgSeverity(L_SEVERITY_NONE);  // the image library otherwise talks on the console
    tesseract::TessBaseAPI api;
    api.SetVariable("debug_file", "/dev/null");
    if (api.Init(folder.c_str(), argv[0], tesseract::OEM_LSTM_ONLY)) {
        error("the OCR model " + folder + "/" + argv[0] + ".traineddata cannot be read");
        return 610;
    }
    api.SetPageSegMode(tesseract::PSM_AUTO);

    std::string text;
    int pages = 1, recognised = 0;
    if (bytes.compare(0, 5, "%PDF-") == 0) {
        FPDF_InitLibrary();
        FPDF_DOCUMENT doc = FPDF_LoadMemDocument64(bytes.data(), bytes.size(), nullptr);
        if (!doc) {
            error(FPDF_GetLastError() == FPDF_ERR_PASSWORD ? "the PDF needs a password" : "not a readable PDF file");
            FPDF_DestroyLibrary();
            return 610;
        }
        pages = FPDF_GetPageCount(doc);
        ST_retcode rc = 0;
        for (int p = 0; p < pages && !rc; ++p) {
            SF_poll();
            if (SW_stopflag) rc = 1;
            FPDF_PAGE page = rc ? nullptr : FPDF_LoadPage(doc, p);
            if (!page) continue;
            const std::string carried = every ? std::string() : layer(page);
            // a page with next to no text of its own is taken to be a scan
            if (std::count_if(carried.begin(), carried.end(), [](unsigned char c) { return c > ' '; }) >= 20) {
                if (!text.empty() && text.back() != '\n') text += '\n';
                text += carried;
            } else {
                const double wide = FPDF_GetPageWidthF(page) / 72.0, high = FPDF_GetPageHeightF(page) / 72.0;
                // no larger than an A3 sheet at 300 dots an inch: pages of odd sizes would otherwise be blown up
                const double use = std::min<double>(dpi, 5000.0 / std::max(wide, high));
                const int width = static_cast<int>(wide * use), height = static_cast<int>(high * use);
                if (width > 0 && height > 0) {
                    FPDF_BITMAP bitmap = FPDFBitmap_CreateEx(width, height, FPDFBitmap_Gray, nullptr, 0);
                    if (bitmap) {
                        FPDFBitmap_FillRect(bitmap, 0, 0, width, height, 0xFFFFFFFF);
                        FPDF_RenderPageBitmap(bitmap, page, 0, 0, width, height, 0, FPDF_ANNOT | FPDF_GRAYSCALE);
                        recognise(api, static_cast<const unsigned char*>(FPDFBitmap_GetBuffer(bitmap)), width, height,
                                  FPDFBitmap_GetStride(bitmap), static_cast<int>(use), text);
                        ++recognised;
                        FPDFBitmap_Destroy(bitmap);
                    }
                }
            }
            FPDF_ClosePage(page);
        }
        FPDF_CloseDocument(doc);
        FPDF_DestroyLibrary();
        if (rc) return rc;
    } else {
        int width = 0, height = 0, channels = 0;
        std::unique_ptr<unsigned char, void (*)(void*)> grey(
            stbi_load_from_memory(reinterpret_cast<const unsigned char*>(bytes.data()), static_cast<int>(bytes.size()),
                                  &width, &height, &channels, 1),
            stbi_image_free);
        if (!grey) {
            error("not a picture that can be read (PNG, JPEG, BMP, GIF or PNM)");
            return 610;
        }
        recognise(api, grey.get(), width, height, width, dpi, text);
        recognised = 1;
    }
    std::ofstream out(to, std::ios::binary | std::ios::trunc);
    out << text;
    if (!out.flush()) return 603;
    ST_retcode rc = set_local("tx_keys", "pages ocr");
    if (!rc) rc = set_local("tx_pages", std::to_string(pages));
    if (!rc) rc = set_local("tx_ocr", std::to_string(recognised));
    return rc;
}

}  // namespace

STDLL stata_call(int argc, char* argv[]) {
    try {
        return read(argc, argv);
    } catch (const std::exception& e) {
        error(e.what());
        return 920;
    }
}
