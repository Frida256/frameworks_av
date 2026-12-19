# Dolby frozen V3 audio conversion compatibility

This vendor-only arm64 library provides the historical AOSP audio conversion API
required by Motorola's software Dolby AIDL effect (`libswdapaidl.so`).
Its unique module name and SONAME are
`libaudio_aidl_conversion_common_ndk_dolby` and
`libaudio_aidl_conversion_common_ndk_dolby.so`, respectively.

## Source baseline

The conversion implementation and local headers originate from
`android-15.0.0_r1`, which selects V3 for both
`android.media.audio.common.types` and `android.hardware.audio.common`.
See `SOURCE_REVISION.txt` for the exact upstream revisions.
The generated frozen V3 AIDL interfaces are built from the current Android tree;
no proprietary conversion binary or replacement AIDL definitions are required.

The imported sources are deliberately isolated from the platform's current
conversion library so that Dolby does not change the platform's default AIDL
versions. Explicit cases for newer legacy audio enums preserve the original
BAD_VALUE fallback rather than inventing unsupported V3 conversions.

## Build and maintenance

From a configured Android build tree:

    m libaudio_aidl_conversion_common_ndk_dolby

The import script is for establishing or reproducing the upstream source
baseline, not for running on every build. It refuses to overwrite an existing
import. Do not rerun it over the maintained sources.

When updating firmware or the Android platform, recheck the consumer's
DT_NEEDED entries, required dynamic symbols, frozen AIDL dependencies,
SONAME and 16 KiB ELF alignment. Repeat playback, Bluetooth, audio routing,
call and stability tests before replacing the working implementation.
A symbol-name match alone is not a guarantee of runtime ABI compatibility.
