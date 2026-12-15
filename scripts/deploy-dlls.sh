#!/usr/bin/env bash
# PokéHub 3DS: kopiert alle DLLs aus MSYS2 neben build/bin/Release/PokeHub3DS.exe.
# Danach startet die .exe auch ohne MSYS2 (Doppelklick, an die Taskleiste anheften).
# Neu laufen lassen nach jedem MSYS2-Update (pacman -Syu) und bei neuen Qt-Modulen/Bibliotheken.
# Aufruf aus dem Fork-Ordner (Git Bash): scripts/deploy-dlls.sh
#
# Außerdem: build/bin/Release/user → C:\dev\pokehub\testspiel\oras\user (Verknüpfung).
# Liegt ein Ordner „user“ neben der .exe, nimmt Azahar ihn statt %APPDATA%\Azahar (portabler Modus).
# So arbeitet der Test-Build nur mit Kopien und nie mit Nicos echtem Spielstand.
cd "$(dirname "$0")/.." || exit 1
BIN=build/bin/Release
TESTUSER='C:\dev\pokehub\testspiel\oras\user'
if [ ! -e "$BIN/user" ] && [ -d "$(cygpath -u "$TESTUSER")" ]; then
  # MSYS_NO_PATHCONV: sonst macht Git Bash aus „/J“ einen Pfad
  MSYS_NO_PATHCONV=1 cmd /c mklink /J "$(cygpath -aw "$BIN/user")" "$TESTUSER" >/dev/null && echo "Test-Benutzerordner verknüpft"
fi
scripts/msys.sh '
set -e
BIN=build/bin/Release
EXE=$BIN/PokeHub3DS.exe
# Qt: DLLs, Plugins (Plattform, Stile, Bilder, Multimedia …) und die QML-Module der PokéHub-Seiten
windeployqt6 --qmldir src/nuzlocke/desktop/qml --no-translations --no-system-d3d-compiler --no-opengl-sw "$EXE" >/dev/null
printf "[Paths]\nPrefix = .\nPlugins = .\nQmlImports = qml\n" > $BIN/qt.conf
# Alles andere aus MSYS2 (FFmpeg, OpenSSL, Compiler-Laufzeit …), auch was die Plugins brauchen – bis nichts mehr fehlt
for round in 1 2 3 4 5; do
  new=0
  for f in $(find $BIN -maxdepth 3 -path "$BIN/user" -prune -o \( -name "*.exe" -o -name "*.dll" \) -print); do
    for dep in $(ldd "$f" 2>/dev/null | awk "/\/ucrt64\// {print \$3}"); do
      name=$(basename "$dep")
      if [ ! -f "$BIN/$name" ]; then cp "$dep" $BIN/; new=$((new+1)); fi
    done
  done
  echo "Runde $round: $new DLLs kopiert"
  [ "$new" = 0 ] && break
done
'
