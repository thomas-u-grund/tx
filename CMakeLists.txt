cmake_minimum_required(VERSION 3.21)

# Must come before project().
set(CMAKE_OSX_ARCHITECTURES "arm64;x86_64" CACHE STRING "macOS architectures")
set(CMAKE_OSX_DEPLOYMENT_TARGET "11.0" CACHE STRING "oldest macOS")

project(tx LANGUAGES C CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_POSITION_INDEPENDENT_CODE ON)
set(CMAKE_MSVC_RUNTIME_LIBRARY "MultiThreaded")  # no runtime DLL to install

option(TX_SANITIZE "Build with address and undefined-behaviour sanitizers" OFF)
if(TX_SANITIZE)
  add_compile_options(-fsanitize=address,undefined -fno-omit-frame-pointer -g)
  add_link_options(-fsanitize=address,undefined)
endif()

if(WIN32)
  set(TX_PLATFORM windows)
  set(TX_SYSTEM STWIN32)
elseif(APPLE)
  set(TX_PLATFORM macos)
  set(TX_SYSTEM APPLEMAC)
else()
  set(TX_PLATFORM linux)
  set(TX_SYSTEM OPUNIX)
endif()

find_package(Threads REQUIRED)

# the word lists make one source file too large for MSVC's default object format
if(MSVC)
  add_compile_options(/bigobj)
endif()

add_library(tx_third_party STATIC
  third_party/utf8proc/utf8proc.c
  third_party/snowball/runtime/api.c
  third_party/snowball/runtime/snowball_runtime.c
  third_party/snowball/src_c/stem_UTF_8_english.c
  third_party/snowball/src_c/stem_UTF_8_german.c
  third_party/snowball/src_c/stem_UTF_8_french.c
  third_party/snowball/src_c/stem_UTF_8_spanish.c
  third_party/snowball/src_c/stem_UTF_8_italian.c
  third_party/snowball/src_c/stem_UTF_8_portuguese.c
  third_party/snowball/src_c/stem_UTF_8_dutch.c
  third_party/snowball/src_c/stem_UTF_8_swedish.c
  third_party/snowball/src_c/stem_UTF_8_norwegian.c
  third_party/snowball/src_c/stem_UTF_8_danish.c
  third_party/snowball/src_c/stem_UTF_8_finnish.c
  third_party/snowball/src_c/stem_UTF_8_russian.c)
target_include_directories(tx_third_party PUBLIC third_party/utf8proc third_party/snowball)
target_compile_definitions(tx_third_party PUBLIC UTF8PROC_STATIC)

add_library(tx_engine STATIC
  engine/src/version.cpp engine/src/utf8.cpp engine/src/text.cpp engine/src/corpus.cpp engine/src/store.cpp engine/src/analysis.cpp engine/src/measure.cpp engine/src/sentiment.cpp engine/src/llm.cpp engine/src/topics.cpp engine/src/network.cpp engine/src/wordvec.cpp engine/src/topicmodel.cpp engine/src/scale.cpp engine/src/convert.cpp engine/src/tsne.cpp engine/src/classify.cpp engine/src/rules.cpp engine/src/lemma.cpp engine/src/language.cpp engine/src/tagger.cpp engine/src/parser.cpp engine/src/names.cpp engine/src/stem.cpp engine/src/hyphen.cpp engine/src/rake.cpp engine/src/decompose.cpp engine/src/topictree.cpp engine/src/embedreg.cpp engine/src/strdist.cpp engine/src/reuse.cpp engine/src/blockmodel.cpp engine/src/normalize.cpp engine/src/udlemma.cpp engine/src/explain.cpp engine/src/learn.cpp engine/src/mail.cpp)
target_include_directories(tx_engine PUBLIC engine/include)
find_package(Threads REQUIRED)
target_include_directories(tx_engine PRIVATE third_party/nlohmann)
target_link_libraries(tx_engine PRIVATE tx_third_party Threads::Threads)

# Regenerates engine/src/syllables_en.inc (see tools/make_syllables.cpp).
add_executable(make_syllables EXCLUDE_FROM_ALL tools/make_syllables.cpp)
target_link_libraries(make_syllables PRIVATE tx_engine)
target_link_libraries(tx_engine PUBLIC Threads::Threads)

add_executable(dump_lemmas EXCLUDE_FROM_ALL tools/dump_lemmas.cpp)
target_link_libraries(dump_lemmas PRIVATE tx_engine)
add_executable(make_tagger EXCLUDE_FROM_ALL tools/make_tagger.cpp)
target_link_libraries(make_tagger PRIVATE tx_engine)
add_executable(make_lemmatizer EXCLUDE_FROM_ALL tools/make_lemmatizer.cpp)
target_link_libraries(make_lemmatizer PRIVATE tx_engine)
add_executable(make_parser EXCLUDE_FROM_ALL tools/make_parser.cpp)
target_link_libraries(make_parser PRIVATE tx_engine)
add_executable(make_names EXCLUDE_FROM_ALL tools/make_names.cpp)
target_link_libraries(make_names PRIVATE tx_engine)

# StataCorp's stplugin.c has to be compiled as C++ under MSVC; do the same everywhere.
set_source_files_properties(plugin/spi/stplugin.c PROPERTIES LANGUAGE CXX)

add_library(txcore MODULE plugin/txcore/txcore_plugin.cpp plugin/spi/stplugin.c)
target_include_directories(txcore PRIVATE plugin/spi)
target_compile_definitions(txcore PRIVATE SYSTEM=${TX_SYSTEM})
target_link_libraries(txcore PRIVATE tx_engine)
# Instrumented plugins must never replace the ones Stata installs from.
if(TX_SANITIZE)
  set(TX_PLUGIN_ROOT ${CMAKE_BINARY_DIR}/plugins)
else()
  set(TX_PLUGIN_ROOT ${CMAKE_SOURCE_DIR}/plugins)
endif()
set_target_properties(txcore PROPERTIES
  PREFIX "" SUFFIX ".plugin"
  # The generator expression stops Visual Studio adding a Release/ folder.
  LIBRARY_OUTPUT_DIRECTORY "$<1:${TX_PLUGIN_ROOT}/${TX_PLATFORM}>")
if(APPLE)
  add_custom_command(TARGET txcore POST_BUILD COMMAND codesign --force -s - $<TARGET_FILE:txcore>)
elseif(UNIX)
  target_link_options(txcore PRIVATE -static-libstdc++ -static-libgcc)
endif()

# The language model plugin, where libcurl is available (it ships with macOS). On Windows only the package that vcpkg
# builds is looked for (see .github/workflows/build-plugins.yml): another curl found by chance would not load in Stata.
if(WIN32)
  find_package(CURL CONFIG QUIET)
else()
  find_package(CURL QUIET)
endif()
if(CURL_FOUND)
  add_library(txllm MODULE plugin/txllm/txllm_plugin.cpp plugin/spi/stplugin.c)
  target_include_directories(txllm PRIVATE plugin/spi third_party/nlohmann)
  target_compile_definitions(txllm PRIVATE SYSTEM=${TX_SYSTEM})
  if(WIN32)
    target_compile_definitions(txllm PRIVATE NOMINMAX WIN32_LEAN_AND_MEAN)
  endif()
  target_link_libraries(txllm PRIVATE tx_engine CURL::libcurl)
  set_target_properties(txllm PROPERTIES
    PREFIX "" SUFFIX ".plugin"
    LIBRARY_OUTPUT_DIRECTORY "$<1:${TX_PLUGIN_ROOT}/${TX_PLATFORM}>")
  if(APPLE)
    add_custom_command(TARGET txllm POST_BUILD COMMAND codesign --force -s - $<TARGET_FILE:txllm>)
  elseif(UNIX)
    target_link_options(txllm PRIVATE -static-libstdc++ -static-libgcc)
  endif()
endif()

# The PDF plugin, where an unpacked PDFium build is given: -DTX_PDFIUM=<folder with include/ and lib/>.
set(TX_PDFIUM "" CACHE PATH "PDFium, for txpdf")
# a folder that has gone since it was configured must not stop the rest of the build
if(TX_PDFIUM AND NOT EXISTS "${TX_PDFIUM}/include/fpdfview.h")
  message(WARNING "TX_PDFIUM (${TX_PDFIUM}) holds no PDFium: txpdf and txocr are not built. See README or .github/workflows/build-plugins.yml.")
  set(TX_PDFIUM_FOUND OFF)
elseif(TX_PDFIUM)
  set(TX_PDFIUM_FOUND ON)
endif()
if(TX_PDFIUM_FOUND)
  add_library(txpdf MODULE plugin/txpdf/txpdf_plugin.cpp plugin/spi/stplugin.c)
  target_include_directories(txpdf PRIVATE plugin/spi ${TX_PDFIUM}/include)
  target_link_libraries(txpdf PRIVATE tx_engine)
  target_compile_definitions(txpdf PRIVATE SYSTEM=${TX_SYSTEM})
  set_target_properties(txpdf PROPERTIES PREFIX "" SUFFIX ".plugin" OSX_DEPLOYMENT_TARGET 13.0
    LIBRARY_OUTPUT_DIRECTORY "$<1:${TX_PLUGIN_ROOT}/${TX_PLATFORM}>")
  # net install puts files into folders by their first letter: the library is renamed to sit beside the plugin
  if(WIN32)
    target_link_libraries(txpdf PRIVATE ${TX_PDFIUM}/lib/pdfium.dll.lib delayimp)
    target_compile_definitions(txpdf PRIVATE NOMINMAX WIN32_LEAN_AND_MEAN)
    target_link_options(txpdf PRIVATE /DELAYLOAD:pdfium.dll)
    add_custom_command(TARGET txpdf POST_BUILD
      COMMAND ${CMAKE_COMMAND} -E copy ${TX_PDFIUM}/bin/pdfium.dll ${TX_PLUGIN_ROOT}/${TX_PLATFORM}/txpdfium.dll)
  elseif(APPLE)
    set(TX_PDF_LIBRARY "${TX_PLUGIN_ROOT}/${TX_PLATFORM}/txpdfium.dylib")
    target_link_libraries(txpdf PRIVATE ${TX_PDFIUM}/lib/libpdfium.dylib)
    add_custom_command(TARGET txpdf POST_BUILD
      COMMAND ${CMAKE_COMMAND} -E copy ${TX_PDFIUM}/lib/libpdfium.dylib ${TX_PDF_LIBRARY}
      COMMAND install_name_tool -id @loader_path/txpdfium.dylib ${TX_PDF_LIBRARY}
      COMMAND install_name_tool -change @rpath/libpdfium.dylib @loader_path/txpdfium.dylib $<TARGET_FILE:txpdf>
      COMMAND codesign --force -s - ${TX_PDF_LIBRARY}
      COMMAND codesign --force -s - $<TARGET_FILE:txpdf>)
  endif()
endif()

# The OCR plugin, where Leptonica and Tesseract have been built (tools/build_ocr_deps.sh) and PDFium is given.
set(TX_OCR_DEPS "" CACHE PATH "prefix holding static Leptonica and Tesseract, for txocr")
if(TX_OCR_DEPS AND NOT EXISTS "${TX_OCR_DEPS}/lib/libtesseract.a")
  message(WARNING "TX_OCR_DEPS (${TX_OCR_DEPS}) holds no Tesseract: txocr is not built. See tools/build_ocr_deps.sh.")
elseif(TX_OCR_DEPS AND TX_PDFIUM_FOUND AND APPLE)
  add_library(txocr MODULE plugin/txocr/txocr_plugin.cpp plugin/spi/stplugin.c)
  target_include_directories(txocr PRIVATE plugin/spi third_party/stb ${TX_PDFIUM}/include ${TX_OCR_DEPS}/include)
  target_compile_definitions(txocr PRIVATE SYSTEM=${TX_SYSTEM})
  target_link_libraries(txocr PRIVATE tx_engine ${TX_OCR_DEPS}/lib/libtesseract.a ${TX_OCR_DEPS}/lib/libleptonica.a
                        ${TX_PDFIUM}/lib/libpdfium.dylib Threads::Threads "-framework Accelerate")
  set_target_properties(txocr PROPERTIES PREFIX "" SUFFIX ".plugin" OSX_DEPLOYMENT_TARGET 13.0
    LIBRARY_OUTPUT_DIRECTORY "$<1:${TX_PLUGIN_ROOT}/${TX_PLATFORM}>")
  # the PDFium library is the one txpdf installs, beside the plugin
  add_custom_command(TARGET txocr POST_BUILD
    COMMAND install_name_tool -change @rpath/libpdfium.dylib @loader_path/txpdfium.dylib $<TARGET_FILE:txocr>
    COMMAND codesign --force -s - $<TARGET_FILE:txocr>)
endif()

# The model plugin. Off by default: it builds llama.cpp. On macOS configure with -DCMAKE_OSX_ARCHITECTURES=arm64.
option(TX_NN "Build the model plugin txnn" OFF)
if(TX_NN)
  include(FetchContent)
  set(BUILD_SHARED_LIBS OFF)
  set(GGML_NATIVE OFF CACHE BOOL "")       # the binary must run on other machines
  set(GGML_OPENMP OFF CACHE BOOL "")       # no runtime library to install
  # BLAS (Accelerate) doubles CPU speed; it needs macOS 13.3, the minimum for txnn.
  if(APPLE AND CMAKE_OSX_DEPLOYMENT_TARGET VERSION_LESS 13.3)
    message(FATAL_ERROR "with TX_NN configure with -DCMAKE_OSX_DEPLOYMENT_TARGET=13.3")
  endif()
  set(GGML_METAL_EMBED_LIBRARY ON CACHE BOOL "")
  set(LLAMA_BUILD_COMMON OFF CACHE BOOL "")
  set(LLAMA_BUILD_TESTS OFF CACHE BOOL "")
  set(LLAMA_BUILD_EXAMPLES OFF CACHE BOOL "")
  set(LLAMA_BUILD_TOOLS OFF CACHE BOOL "")
  set(LLAMA_BUILD_SERVER OFF CACHE BOOL "")
  FetchContent_Declare(llama
    GIT_REPOSITORY https://github.com/ggml-org/llama.cpp
    GIT_TAG 525dba5653262812d0a607e9ef1d81a9c74a2fee
    PATCH_COMMAND ${CMAKE_COMMAND} -DPATCH=${CMAKE_SOURCE_DIR}/plugin/txnn/bert.patch
                  -P ${CMAKE_SOURCE_DIR}/plugin/txnn/apply-patch.cmake
    EXCLUDE_FROM_ALL)
  FetchContent_MakeAvailable(llama)

  add_library(txnn MODULE plugin/txnn/txnn_plugin.cpp plugin/spi/stplugin.c)
  target_include_directories(txnn PRIVATE plugin/spi)
  target_compile_definitions(txnn PRIVATE SYSTEM=${TX_SYSTEM})
  target_link_libraries(txnn PRIVATE tx_engine llama)
  if(NOT MSVC)
    target_compile_options(txnn PRIVATE -Wno-deprecated-declarations)  # the pinned llama.cpp is mid-rename
  endif()
  set_target_properties(txnn PROPERTIES
    PREFIX "" SUFFIX ".plugin"
    LIBRARY_OUTPUT_DIRECTORY "$<1:${TX_PLUGIN_ROOT}/${TX_PLATFORM}>")
  if(APPLE)
    add_custom_command(TARGET txnn POST_BUILD COMMAND codesign --force -s - $<TARGET_FILE:txnn>)
  elseif(UNIX)
    target_link_options(txnn PRIVATE -static-libstdc++ -static-libgcc)
  endif()
endif()

enable_testing()

add_executable(test_engine tests/engine/test_engine.cpp)
target_link_libraries(test_engine PRIVATE tx_engine)
add_test(NAME engine COMMAND test_engine)
add_executable(test_text tests/engine/test_text.cpp)
target_link_libraries(test_text PRIVATE tx_engine)
add_test(NAME text COMMAND test_text "${CMAKE_SOURCE_DIR}")

add_executable(test_measure tests/engine/test_measure.cpp)
target_link_libraries(test_measure PRIVATE tx_engine)
add_test(NAME measure COMMAND test_measure)

# The shim against a stand-in for Stata's header: stub/ must be the only stplugin.h on the path.
add_executable(test_topics tests/engine/test_topics.cpp)
target_link_libraries(test_topics PRIVATE tx_engine)
add_test(NAME topics COMMAND test_topics)

add_executable(test_vectors tests/engine/test_vectors.cpp)
target_link_libraries(test_vectors PRIVATE tx_engine)
add_test(NAME vectors COMMAND test_vectors)

add_executable(test_topicmodel tests/engine/test_topicmodel.cpp)
target_link_libraries(test_topicmodel PRIVATE tx_engine)
add_test(NAME topicmodel COMMAND test_topicmodel)

add_executable(test_shim tests/plugin/test_shim.cpp plugin/txcore/txcore_plugin.cpp)
target_include_directories(test_shim PRIVATE tests/plugin/stub)
target_link_libraries(test_shim PRIVATE tx_engine)
add_executable(test_scale tests/engine/test_scale.cpp)
target_link_libraries(test_scale PRIVATE tx_engine)
add_test(NAME scale COMMAND test_scale)
add_executable(test_explain tests/engine/test_explain.cpp)
target_link_libraries(test_explain PRIVATE tx_engine)
add_test(NAME explain COMMAND test_explain)
add_executable(test_models tests/engine/test_models.cpp)
target_link_libraries(test_models PRIVATE tx_engine)
add_test(NAME models COMMAND test_models)
add_test(NAME shim COMMAND test_shim "${CMAKE_SOURCE_DIR}")
