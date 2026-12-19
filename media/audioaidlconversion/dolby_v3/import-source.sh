#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0
# Run from the Android source root. Imports only the matching V3 conversion sources.
set -euo pipefail

ROOT="$(cd "${1:-.}" && pwd)"
TAG="${2:-android-15.0.0_r1}"
DEST="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

AV="$ROOT/frameworks/av"
HW="$ROOT/hardware/interfaces"
MEDIA="$ROOT/system/hardware/interfaces"

for repo in "$AV" "$HW" "$MEDIA"; do
    if ! git -C "$repo" rev-parse --verify --quiet "$TAG^{commit}" >/dev/null; then
        printf 'Missing source tag %s in %s\n' "$TAG" "$repo" >&2
        exit 1
    fi
done

# Verify before copying anything: both interface definitions must select V3.
hw_bp="$(git -C "$HW" show "$TAG:audio/aidl/Android.bp")"
media_bp="$(git -C "$MEDIA" show "$TAG:media/Android.bp")"

if ! grep -Eq '^[[:space:]]*latest_android_hardware_audio_common[[:space:]]*=[[:space:]]*"android\.hardware\.audio\.common-V3"' <<< "$hw_bp" ||
   ! grep -Eq '^[[:space:]]*latest_android_media_audio_common_types[[:space:]]*=[[:space:]]*"android\.media\.audio\.common\.types-V3"' <<< "$media_bp"; then
    printf 'Refusing import: %s does not select V3 for both interfaces.\n' "$TAG" >&2
    printf '%s\n' "$hw_bp" | grep -E '^latest_android_hardware_audio_common[[:space:]]*=' || true
    printf '%s\n' "$media_bp" | grep -E '^latest_android_media_audio_common_types[[:space:]]*=' || true
    exit 1
fi

for path in AidlConversionCppNdk.cpp AidlConversionNdk.cpp include audio_common_include SOURCE_REVISION.txt; do
    if [[ -e "$DEST/$path" || -L "$DEST/$path" ]]; then
        printf 'Refusing to overwrite existing %s\n' "$DEST/$path" >&2
        exit 1
    fi
done

TMP="$(mktemp -d)"
trap 'rm -rf -- "$TMP"' EXIT

git -C "$AV" archive "$TAG" \
    media/audioaidlconversion/AidlConversionCppNdk.cpp \
    media/audioaidlconversion/AidlConversionNdk.cpp \
    media/audioaidlconversion/include | tar -x -C "$TMP"

git -C "$HW" archive "$TAG" audio/aidl/common/include | tar -x -C "$TMP"

test -f "$TMP/audio/aidl/common/include/Utils.h"
test -d "$TMP/media/audioaidlconversion/include/media"

cp -a "$TMP/media/audioaidlconversion/AidlConversionCppNdk.cpp" \
    "$TMP/media/audioaidlconversion/AidlConversionNdk.cpp" \
    "$TMP/media/audioaidlconversion/include" "$DEST/"
cp -a "$TMP/audio/aidl/common/include" "$DEST/audio_common_include"

{
    printf 'AOSP tag: %s\n' "$TAG"
    printf 'frameworks/av: %s\n' "$(git -C "$AV" rev-parse "$TAG^{commit}")"
    printf 'hardware/interfaces: %s\n' "$(git -C "$HW" rev-parse "$TAG^{commit}")"
    printf 'system/hardware/interfaces: %s\n' "$(git -C "$MEDIA" rev-parse "$TAG^{commit}")"
    printf 'Both frozen AIDL interface versions: V3\n'
} > "$DEST/SOURCE_REVISION.txt"

printf 'Imported matching V3 sources and headers.\n'
cat "$DEST/SOURCE_REVISION.txt"
