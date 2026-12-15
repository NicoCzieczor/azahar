#!/usr/bin/env bash
# PokéHub 3DS: führt einen Befehl in MSYS2 UCRT64 im aktuellen Ordner aus.
# Beispiel (aus dem Fork-Ordner): scripts/msys.sh "cmake --build build -j\$(nproc)"
# Der Login-Shell von MSYS2 springt sonst ins Home-Verzeichnis
# (CHERE_INVOKING kommt aus Git Bash nicht an), daher explizites cd.
WINPWD="$(pwd -W)"
MSYSTEM=UCRT64 /c/msys64/usr/bin/bash.exe -lc "cd \"\$(cygpath -u '$WINPWD')\" && $*"
