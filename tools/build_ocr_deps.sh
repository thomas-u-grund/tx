#!/bin/sh
# Builds Leptonica and Tesseract as static libraries for the txocr plugin, without any image library:
# pictures are decoded in the plugin (stb_image) and PDF pages drawn by PDFium.
#   tools/build_ocr_deps.sh <work folder>      then configure with -DTX_OCR_DEPS=<work folder>/prefix
set -e
work=$1
[ -n "$work" ] || { echo "usage: $0 <work folder>"; exit 1; }
mkdir -p "$work"; work=$(cd "$work" && pwd)
[ -d "$work/leptonica" ] || git clone -q --depth 1 --branch 1.87.0 https://github.com/DanBloomberg/leptonica "$work/leptonica"
[ -d "$work/tesseract" ] || git clone -q --depth 1 --branch 5.5.3 https://github.com/tesseract-ocr/tesseract "$work/tesseract"
common="-DCMAKE_BUILD_TYPE=Release -DBUILD_SHARED_LIBS=OFF -DCMAKE_POSITION_INDEPENDENT_CODE=ON
  -DCMAKE_OSX_ARCHITECTURES=arm64 -DCMAKE_OSX_DEPLOYMENT_TARGET=13.0 -DCMAKE_INSTALL_PREFIX=$work/prefix
  -DCMAKE_PREFIX_PATH=$work/prefix -DCMAKE_IGNORE_PREFIX_PATH=/opt/homebrew;/usr/local"
cmake -S "$work/leptonica" -B "$work/leptonica/build" $common -DSW_BUILD=OFF -DBUILD_PROG=OFF \
  -DENABLE_GIF=OFF -DENABLE_JPEG=OFF -DENABLE_PNG=OFF -DENABLE_TIFF=OFF -DENABLE_WEBP=OFF -DENABLE_OPENJPEG=OFF -DENABLE_ZLIB=OFF
cmake --build "$work/leptonica/build" -j8 --target install
cmake -S "$work/tesseract" -B "$work/tesseract/build" $common -DSW_BUILD=OFF -DBUILD_TRAINING_TOOLS=OFF -DBUILD_TESTS=OFF \
  -DDISABLE_ARCHIVE=ON -DDISABLE_CURL=ON -DDISABLE_TIFF=ON -DGRAPHICS_DISABLED=ON -DDISABLED_LEGACY_ENGINE=ON \
  -DOPENMP_BUILD=OFF -DENABLE_NATIVE=OFF
cmake --build "$work/tesseract/build" -j8 --target install
