#!/usr/bin/env bash
# Publica a versão do pubspec como release no GitHub. Antes: subir o número em pubspec.yaml e commitar.
# Uso: tool/release.sh "o que mudou"
set -euo pipefail
cd "$(dirname "$0")/.."
export JAVA_HOME="${JAVA_HOME:-D:\\dev\\jdk-17.0.21.1+2}" ANDROID_HOME="${ANDROID_HOME:-D:\\dev\\android}" PATH="/d/dev/flutter/bin:$PATH"
flutter build apk --release
# sem esse construtor o app fecha ao abrir (ver android/app/proguard-rules.pro)
"$(cygpath "$ANDROID_HOME")/cmdline-tools/latest/bin/apkanalyzer.bat" dex packages --defined-only build/app/outputs/flutter-apk/app-release.apk 2>/dev/null |
  grep "WorkDatabase_Impl <init>" >/dev/null || { echo "APK quebrado: WorkDatabase_Impl sem construtor"; exit 1; }
v=$(sed -n 's/^version: *\([0-9.]*\).*/\1/p' pubspec.yaml)
git push origin main
# branch temporário só com o APK; o workflow cria a release e apaga o branch
export GIT_INDEX_FILE=.git/release-index
rm -f "$GIT_INDEX_FILE"
add() { git update-index --add --cacheinfo "100644,$(git hash-object -w "$1"),$2"; }
echo "$v" > .git/VERSION
echo "${1:-Zupt $v}" > .git/NOTES.md
add build/app/outputs/flutter-apk/app-release.apk zupt.apk
add .git/VERSION VERSION
add .git/NOTES.md NOTES.md
add tool/release.yml .github/workflows/release.yml
git push -f origin "$(git commit-tree "$(git write-tree)" -m "apk $v"):refs/heads/apk"
rm -f "$GIT_INDEX_FILE"
