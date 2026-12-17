#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
platform=${1:-all}
case "$platform" in
  android|ios|all) ;;
  *) echo "Usage: $0 [android|ios|all]" >&2; exit 2 ;;
esac

mkdir -p artifacts
tmp=$(mktemp -d artifacts/.release.XXXXXX)
trap 'rm -rf "$tmp"' EXIT
flutter pub get

# Flutter may return success for an archive even if IPA export failed.
publish() {
  local name=$1
  shift
  if [[ $# != 1 || ! -s "$1" || ( "$name" == *.ipa && ! "$1" -nt "$tmp/start" ) ]]; then
    echo "Expected one fresh $name. Check the build and signing logs." >&2
    exit 1
  fi
  cp "$1" "$tmp/$name"
  mv -f "$tmp/$name" "artifacts/$name"
  echo "$PWD/artifacts/$name"
}

if [[ "$platform" != ios ]]; then
  test -s android/key.properties || { echo "Missing android/key.properties" >&2; exit 1; }
  flutter build appbundle --flavor prod --release --no-pub
  publish imdaesomun.aab build/app/outputs/bundle/prodRelease/app-prod-release.aab
fi
if [[ "$platform" != android ]]; then
  touch "$tmp/start"
  flutter build ipa --flavor prod --release --no-pub --export-options-plist=ios/ExportOptions.plist
  publish imdaesomun.ipa build/ios/ipa/*.ipa
fi
