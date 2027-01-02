#!/usr/bin/env bash
# Signs every APK in a folder with the release key and checks the result.
#
#   KEYSTORE=key.p12 KEY_ALIAS=spacon KEYSTORE_PASSWORD=... sign.sh <apks> <version> <out>
#
# The build signs with Android's debug key, which anyone has: apksigner
# replaces that signature, and a debug key is refused here.
set -euo pipefail

apks=$1 version=$2 out=$3
: "${KEYSTORE:?}" "${KEY_ALIAS:?}" "${KEYSTORE_PASSWORD:?}"
export KEYSTORE_PASSWORD

apksigner=$(ls -d "${ANDROID_HOME:?}"/build-tools/*/apksigner | sort -V | tail -n 1)
mkdir -p "$out"

for abi in arm64-v8a armeabi-v7a x86_64; do
  signed="$out/spacon-$version-$abi.apk"
  "$apksigner" sign --ks "$KEYSTORE" --ks-key-alias "$KEY_ALIAS" \
    --ks-pass env:KEYSTORE_PASSWORD --v4-signing-enabled false \
    --out "$signed" "$apks/app-$abi-release.apk"
  certificates=$("$apksigner" verify --print-certs "$signed")
  echo "$abi"
  echo "$certificates"
  if grep -q 'CN=Android Debug' <<<"$certificates"; then
    echo "Signed with Android's debug key: not publishable." >&2
    rm -f "$signed"
    exit 1
  fi
done

(cd "$out" && sha256sum ./*.apk | sed 's|\./||' | tee SHA256SUMS)
