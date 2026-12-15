#!/usr/bin/env bash
# PokéHub 3DS: Windows-Build mit MSYS2 UCRT64 (Azahar baut offiziell nur mit MSVC oder MXE).
# Aufruf aus dem Fork-Ordner (Git Bash): scripts/build.sh [ninja-Ziel …]
# Ergebnis: build/bin/Release/PokeHub3DS.exe (danach einmal scripts/deploy-dlls.sh)
#
# Abweichungen vom normalen Azahar-Build, alle wegen MSYS2/MinGW-GCC:
#   ENABLE_FFMPEG=OFF   Video-Aufnahme passt nicht zum FFmpeg aus MSYS2 (AVCodec::pix_fmts entfernt)
#   ENABLE_LTO=OFF      LTO + MinGW-GCC → „defined in discarded section“ (Crypto++) beim Linken
#   -lcrypt32           httplib holt Zertifikate aus dem Windows-Speicher; sonst nur über web_service gelinkt
#   ENABLE_WEB_SERVICE, Übersetzungen, Tests, Room, libusb, Discord aus – brauchen wir nicht
#   CITRA_WARNINGS_AS_ERRORS=OFF  GCC 16 warnt mehr als die Compiler, mit denen Azahar baut
cd "$(dirname "$0")/.." || exit 1
if [ ! -f build/build.ninja ]; then
  scripts/msys.sh "cmake -S . -B build -G Ninja -DCMAKE_BUILD_TYPE=Release \
    -DCITRA_WARNINGS_AS_ERRORS=OFF -DENABLE_FFMPEG=OFF -DENABLE_LTO=OFF \
    -DENABLE_WEB_SERVICE=OFF -DENABLE_QT_TRANSLATION=OFF -DENABLE_TESTS=OFF -DENABLE_ROOM=OFF \
    -DENABLE_LIBUSB=OFF -DENABLE_DISCORD_RPC=OFF \
    '-DCMAKE_CXX_STANDARD_LIBRARIES=-lkernel32 -luser32 -lgdi32 -lwinspool -lshell32 -lole32 -loleaut32 -luuid -lcomdlg32 -ladvapi32 -lcrypt32'" || exit 1
fi
scripts/msys.sh "cmake --build build -j\$(nproc) $*"
