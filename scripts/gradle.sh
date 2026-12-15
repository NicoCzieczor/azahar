#!/usr/bin/env bash
# PokéHub 3DS: Gradle für den Android-Teil (src/android) starten.
# Aufruf aus Git Bash:  scripts/gradle.sh assembleVanillaRelWithDebInfo -Pandroid.injected.build.abi=x86_64
# Azahar nutzt Gradle 8.14 → läuft nicht mit dem Java 25 aus Android Studio, daher das JDK 23
# (oder JAVA_HOME selbst setzen).
set -e
cd "$(dirname "$0")/../src/android"
if [ -z "$JAVA_HOME" ]; then
  JDK="/c/Program Files/Java/jdk-23"
  [ -x "$JDK/bin/java.exe" ] || { echo "JDK nicht gefunden: $JDK (JAVA_HOME setzen)" >&2; exit 1; }
  export JAVA_HOME="$(cygpath -w "$JDK")"
fi
exec ./gradlew.bat "$@"
