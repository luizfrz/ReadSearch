#!/usr/bin/env bash
# Instala o Android SDK (sem Android Studio) e gera o APK. Pode rodar de novo.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
export ANDROID_HOME="$HOME/Android/Sdk"
SDKMANAGER="$ANDROID_HOME/cmdline-tools/latest/bin/sdkmanager"
ZIP=commandlinetools-linux-17093898_latest.zip
SHA1=004febf4fc1c08a429c3a8bb9811ce5b48c69652

for cmd in java node npm curl unzip; do
  command -v "$cmd" >/dev/null || { echo "Falta o comando: $cmd" >&2; exit 1; }
done

if [ ! -x "$SDKMANAGER" ]; then
  echo "==> Baixando as ferramentas de linha de comando"
  TMP="$(mktemp -d)"
  trap 'rm -rf "$TMP"' EXIT
  curl -fL "https://dl.google.com/android/repository/$ZIP" -o "$TMP/$ZIP"
  echo "$SHA1  $TMP/$ZIP" | sha1sum -c -
  unzip -q "$TMP/$ZIP" -d "$TMP"
  mkdir -p "$ANDROID_HOME/cmdline-tools"
  rm -rf "$ANDROID_HOME/cmdline-tools/latest"
  mv "$TMP/cmdline-tools" "$ANDROID_HOME/cmdline-tools/latest"
fi

echo "==> Licenças do Android SDK (leia e responda y para aceitar)"
"$SDKMANAGER" --licenses

echo "==> Instalando o SDK"
"$SDKMANAGER" "platform-tools" "platforms;android-36" "build-tools;36.0.0" \
  "ndk;27.1.12297006" "cmake;3.22.1"

echo "sdk.dir=$ANDROID_HOME" > "$ROOT/android/local.properties"
if ! grep -q 'ANDROID_HOME=' "$HOME/.bashrc"; then
  printf '\n# Android SDK\nexport ANDROID_HOME="$HOME/Android/Sdk"\nexport PATH="$PATH:$ANDROID_HOME/platform-tools"\n' >> "$HOME/.bashrc"
fi

cd "$ROOT"
[ -d node_modules ] || npm ci

echo "==> Gerando o APK (o primeiro build demora)"
cd android
NODE_ENV=production ./gradlew assembleRelease

echo "==> APK pronto: $ROOT/android/app/build/outputs/apk/release/app-release.apk"
