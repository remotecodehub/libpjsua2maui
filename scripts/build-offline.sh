#!/usr/bin/env bash
# Author: Remote Code Hub contributors
# Created 2026-12-07; see the repository LICENSE.md and third-party notices.
set -euo pipefail

usage() {
  printf 'Usage: %s [--artifacts PATH] [--output PATH]\n' "$0" >&2
}

ARTIFACTS_ARG=''
OUTPUT_ARG=''
while (($#)); do
  case "$1" in
    --artifacts)
      (($# >= 2)) || { usage; exit 2; }
      ARTIFACTS_ARG=$2
      shift 2
      ;;
    --output)
      (($# >= 2)) || { usage; exit 2; }
      OUTPUT_ARG=$2
      shift 2
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      printf 'Unknown argument: %s\n' "$1" >&2
      usage
      exit 2
      ;;
  esac
done

SCRIPT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)
REPO_ROOT=$(cd -- "$SCRIPT_DIR/.." && pwd -P)
CALLER_DIR=$PWD
PROJECT="$REPO_ROOT/src/libpjsua2maui/libpjsua2maui.csproj"
ARTIFACTS_ROOT=${ARTIFACTS_ARG:-"$REPO_ROOT/artifacts"}
OUTPUT_DIR=${OUTPUT_ARG:-"$REPO_ROOT/nupkg"}

if [[ "$ARTIFACTS_ROOT" != /* ]]; then
  ARTIFACTS_ROOT="$CALLER_DIR/$ARTIFACTS_ROOT"
fi
if [[ ! -d "$ARTIFACTS_ROOT" ]]; then
  printf "Artifact directory not found: '%s'. Download or extract the PJSIP build artifacts there first.\n" "$ARTIFACTS_ROOT" >&2
  exit 1
fi
ARTIFACTS_ROOT=$(cd -- "$ARTIFACTS_ROOT" && pwd -P)

if [[ ! -f "$PROJECT" ]]; then
  printf "NuGet project not found: '%s'.\n" "$PROJECT" >&2
  exit 1
fi

shopt -s nullglob
find_artifact() {
  local pattern=$1
  local matches=("$ARTIFACTS_ROOT"/$pattern)
  if ((${#matches[@]} != 1)) || [[ ! -d "${matches[0]}" ]]; then
    printf "Expected exactly one artifact directory matching '%s' in '%s'; found %d.\n" \
      "$pattern" "$ARTIFACTS_ROOT" "${#matches[@]}" >&2
    return 1
  fi
  printf '%s\n' "${matches[0]}"
}

require_files() {
  local directory=$1
  local pattern=$2
  local description=$3
  local files=("$directory"/$pattern)
  if [[ ! -d "$directory" ]] || ((${#files[@]} == 0)); then
    printf "Missing %s files matching '%s' in '%s'.\n" "$description" "$pattern" "$directory" >&2
    return 1
  fi
  local file
  for file in "${files[@]}"; do
    [[ -f "$file" ]] || {
      printf "Missing %s file: '%s'.\n" "$description" "$file" >&2
      return 1
    }
  done
}

assert_file() {
  [[ -f "$1" ]] || {
    printf "Missing %s file: '%s'.\n" "$2" "$1" >&2
    return 1
  }
}

ANDROID_ABIS=(armeabi-v7a arm64-v8a x86 x86_64)
ANDROID_ARTIFACTS=()
for abi in "${ANDROID_ABIS[@]}"; do
  artifact=$(find_artifact "pjsip-*-android-$abi")
  require_files "$artifact/lib" '*.so' "Android $abi native library"
  assert_file "$artifact/lib/libpjsua2.so" "Android $abi PJSUA2 library"
  ANDROID_ARTIFACTS+=("$artifact")
done

ANDROID_SOURCES=$(find_artifact 'pjsip-*-android-x86')
require_files "$ANDROID_SOURCES/java" '*.java' 'Android Java binding'
require_files "$ANDROID_SOURCES/csharp" '*.cs' 'Android C# binding'
require_files "$ANDROID_SOURCES/cpp" '*.cpp' 'Android C++ binding'
require_files "$ANDROID_SOURCES/cpp" '*.h' 'Android C++ header'

IOS_DEVICE=$(find_artifact 'pjsip-*-iPhoneOS*-arm64.sdk')
IOS_SIMULATOR=$(find_artifact 'pjsip-*-iPhoneSimulator*-arm64s.sdk')
MACCATALYST=$(find_artifact 'pjsip-*-MacOSX*-arm64.sdk')
WINDOWS_ARM64=$(find_artifact 'pjsip-*-Win-arm64')
WINDOWS_X64=$(find_artifact 'pjsip-*-Win-x64')

assert_file "$IOS_DEVICE/lib/libpjsua2.a" 'iOS device PJSUA2 library'
assert_file "$IOS_SIMULATOR/lib/libpjsua2.a" 'iOS simulator PJSUA2 library'
assert_file "$MACCATALYST/lib/libpjsua2.a" 'MacCatalyst PJSUA2 library'
assert_file "$WINDOWS_ARM64/lib/arm64/pjsua2.dll" 'Windows ARM64 PJSUA2 library'
assert_file "$WINDOWS_X64/lib/x64/pjsua2.dll" 'Windows x64 PJSUA2 library'

require_files "$IOS_SIMULATOR/cs" '*.cs' 'iOS C# binding'
require_files "$IOS_SIMULATOR/cpp" '*.cpp' 'iOS C++ binding'
require_files "$IOS_SIMULATOR/cpp" '*.h' 'iOS C++ header'
require_files "$MACCATALYST/cs" '*.cs' 'MacCatalyst C# binding'
require_files "$MACCATALYST/cpp" '*.cpp' 'MacCatalyst C++ binding'
require_files "$MACCATALYST/cpp" '*.h' 'MacCatalyst C++ header'
require_files "$WINDOWS_X64/pjsua2" '*.cs' 'Windows C# binding'
require_files "$WINDOWS_X64/cpp" '*.cpp' 'Windows C++ binding'
require_files "$WINDOWS_X64/cpp" '*.h' 'Windows C++ header'
require_files "$WINDOWS_ARM64/lib/arm64" '*.dll' 'Windows ARM64 native library'
require_files "$WINDOWS_X64/lib/x64" '*.dll' 'Windows x64 native library'
require_files "$IOS_DEVICE/lib" '*.a' 'iOS device static library'
require_files "$IOS_SIMULATOR/lib" '*.a' 'iOS simulator static library'
require_files "$MACCATALYST/lib" '*.a' 'MacCatalyst static library'

PLATFORMS="$REPO_ROOT/src/libpjsua2maui/Platforms"
copy_files() {
  local source=$1
  local pattern=$2
  local destination=$3
  mkdir -p "$destination"
  cp -f "$source"/$pattern "$destination/"
}

# All artifacts are validated before any project files are staged.
copy_files "$ANDROID_SOURCES/java" '*.java' "$PLATFORMS/Android/org/pjsip"
copy_files "$ANDROID_SOURCES/csharp" '*.cs' "$PLATFORMS/Android/pjsua2maui/pjsua2"
copy_files "$ANDROID_SOURCES/cpp" '*.cpp' "$PLATFORMS/Android/cpp"
copy_files "$ANDROID_SOURCES/cpp" '*.h' "$PLATFORMS/Android/cpp"
copy_files "$IOS_SIMULATOR/cs" '*.cs' "$PLATFORMS/iOS/pjsua2maui/pjsua2"
copy_files "$IOS_SIMULATOR/cpp" '*.cpp' "$PLATFORMS/iOS/cpp"
copy_files "$IOS_SIMULATOR/cpp" '*.h' "$PLATFORMS/iOS/cpp"
copy_files "$MACCATALYST/cs" '*.cs' "$PLATFORMS/MacCatalyst/pjsua2maui/pjsua2"
copy_files "$MACCATALYST/cpp" '*.cpp' "$PLATFORMS/MacCatalyst/cpp"
copy_files "$MACCATALYST/cpp" '*.h' "$PLATFORMS/MacCatalyst/cpp"
copy_files "$WINDOWS_X64/pjsua2" '*.cs' "$PLATFORMS/Windows/pjsua2maui/pjsua2"
copy_files "$WINDOWS_X64/cpp" '*.cpp' "$PLATFORMS/Windows/cpp"
copy_files "$WINDOWS_X64/cpp" '*.h' "$PLATFORMS/Windows/cpp"
copy_files "$IOS_DEVICE/lib" '*.a' "$PLATFORMS/iOS/runtimes/ios-arm64/native"
copy_files "$IOS_SIMULATOR/lib" '*.a' "$PLATFORMS/iOS/runtimes/iossimulator-arm64/native"
copy_files "$MACCATALYST/lib" '*.a' "$PLATFORMS/MacCatalyst/runtimes/maccatalyst-arm64/native"
copy_files "$WINDOWS_ARM64/lib/arm64" '*.dll' "$PLATFORMS/Windows/runtimes/win-arm64/native"
copy_files "$WINDOWS_X64/lib/x64" '*.dll' "$PLATFORMS/Windows/runtimes/win-x64/native"

for index in "${!ANDROID_ABIS[@]}"; do
  case "${ANDROID_ABIS[$index]}" in
    armeabi-v7a) runtime=android-arm ;;
    arm64-v8a) runtime=android-arm64 ;;
    x86) runtime=android-x86 ;;
    x86_64) runtime=android-x86_64 ;;
  esac
  copy_files "${ANDROID_ARTIFACTS[$index]}/lib" '*.so' "$PLATFORMS/Android/runtimes/$runtime/native"
done

if [[ "$OUTPUT_DIR" != /* ]]; then
  OUTPUT_DIR="$CALLER_DIR/$OUTPUT_DIR"
fi
mkdir -p "$OUTPUT_DIR"
OUTPUT_DIR=$(cd -- "$OUTPUT_DIR" && pwd -P)
TEMP_OUTPUT=$(mktemp -d "${TMPDIR:-/tmp}/libpjsua2maui-pack.XXXXXX")
trap 'rm -rf -- "$TEMP_OUTPUT"' EXIT

printf 'Restoring NuGet dependencies for offline packaging...\n'
dotnet restore "$PROJECT" --ignore-failed-sources

printf 'Packing Release NuGet and symbol packages...\n'
dotnet pack "$PROJECT" --configuration Release --output "$TEMP_OUTPUT" --no-restore -p:IsOfficialBuild=true

packages=("$TEMP_OUTPUT"/*.nupkg)
symbols=("$TEMP_OUTPUT"/*.snupkg)
if ((${#packages[@]} == 0)) || ((${#symbols[@]} == 0)); then
  printf "Packing did not produce both a .nupkg and a .snupkg in '%s'.\n" "$TEMP_OUTPUT" >&2
  exit 1
fi

for package in "${packages[@]}" "${symbols[@]}"; do
  cp -f "$package" "$OUTPUT_DIR/"
  printf 'Created %s\n' "$OUTPUT_DIR/$(basename "$package")"
done
