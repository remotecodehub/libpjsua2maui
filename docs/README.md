# libpjsua2maui - pjsip bindings for .NET MAUI

## Installation

Install the package (on solutions that targets only android and/or ios) with `dotnet add package libpjsua2maui --version 2.17.0.3` for apps targeting Android, iOS, MacCatalyst and Windows.

## On: Android

Here follow some [android](./ANDROID.md) notes; Heres describe the needs when developing for android.

## Main Usage

- 1. [Introduction](./INTRO.md)
- 2. [Overriding SWIG](./SWIG.md)
- 3. [Callback Patterns](./CALLBACKS.md)
- 4. [Video](./VIDEO.md)

## Building Android Dependency Images

The Android Dockerfiles under `res/docker/` build one ABI per image. The
supported ABI values are `armeabi-v7a`, `arm64-v8a`, `x86`, and `x86_64`.
All five Dockerfiles accept these build arguments:

| Argument | Default | Purpose |
| --- | --- | --- |
| `ANDROID_ABI` | Required | ABI to build |
| `ANDROID_MIN_API` | `28` | Minimum Android API used by the native toolchain |
| `ANDROID_TARGET_API` | `28` | Android SDK platform installed in the image |
| `ANDROID_NDK_VERSION` | `r28` (OpenH264 uses `r28b`) | NDK archive version |

The default minimum API remains 28 to preserve the existing native binary
compatibility. The target API selects the SDK platform installed in the image;
it does not replace the minimum API passed to each compiler or toolchain.

Build a single ABI from the repository root:

```sh
docker build \
  --build-arg ANDROID_ABI=arm64-v8a \
  --build-arg ANDROID_MIN_API=28 \
  --build-arg ANDROID_TARGET_API=28 \
  --build-arg ANDROID_NDK_VERSION=r28 \
  -t openssl-builder:arm64-v8a \
  -f res/docker/openssl/Dockerfile \
  res/docker/openssl
```

OpenH264's current Docker configuration uses NDK `r28b`; pass
`--build-arg ANDROID_NDK_VERSION=r28b` when building that image. To build all
ABIs for the selected dependency locally:

```bash
for abi in armeabi-v7a arm64-v8a x86 x86_64; do
  docker build --build-arg "ANDROID_ABI=$abi" \
    --build-arg ANDROID_MIN_API=28 --build-arg ANDROID_TARGET_API=28 \
    --build-arg ANDROID_NDK_VERSION=r28 \
    -t "openssl-builder:$abi" -f res/docker/openssl/Dockerfile res/docker/openssl
done
```

```powershell
$abis = @('armeabi-v7a', 'arm64-v8a', 'x86', 'x86_64')
foreach ($abi in $abis) {
    docker build --build-arg "ANDROID_ABI=$abi" `
      --build-arg ANDROID_MIN_API=28 --build-arg ANDROID_TARGET_API=28 `
      --build-arg ANDROID_NDK_VERSION=r28 `
      -t "openssl-builder:$abi" -f res/docker/openssl/Dockerfile res/docker/openssl
    if ($LASTEXITCODE -ne 0) { throw "Docker build failed for $abi" }
}
```

For OpenH264, change the NDK argument in the loop to `r28b`. Each image writes
only that ABI under `/root/outputs`. bcg729, OpenH264, and OpenSSL use
`/root/outputs/libs/<ABI>/`; Opus and SQLite use `/root/outputs/<ABI>/`.
The SQLite image remains a standalone build because the current CI pipeline
does not consume its output.

## Offline NuGet Package Production

The offline scripts stage PJSIP build artifacts into the existing package
project, restore its .NET dependencies, and run Release `dotnet pack`. They do
not invoke Docker, download build artifacts, or require GitHub credentials.
The .NET 11 SDK, the workloads needed by the package project, and the PJSIP
artifacts must already be available locally. NuGet dependencies must be
available from the local cache or a configured NuGet source.

Obtain all the PJSIP artifacts from one successful workflow run using the
GitHub Actions artifact UI, or use the existing `scripts/download.ps1`
downloader (which requires GitHub CLI authentication). Extract the artifacts
as sibling directories beneath the artifact root; the default root is
`<repository>/artifacts`.

The required artifact structure is:

```text
artifacts/
  pjsip-<version>-android-armeabi-v7a/lib/*.so
  pjsip-<version>-android-arm64-v8a/lib/*.so
  pjsip-<version>-android-x86/lib/*.so, java/*.java, csharp/*.cs, cpp/*.cpp, cpp/*.h
  pjsip-<version>-android-x86_64/lib/*.so
  pjsip-<version>-iPhoneOS<SDK>-arm64.sdk/lib/libpjsua2.a
  pjsip-<version>-iPhoneSimulator<SDK>-arm64s.sdk/lib/libpjsua2.a, cs/*.cs, cpp/*.cpp, cpp/*.h
  pjsip-<version>-MacOSX<SDK>-arm64.sdk/lib/libpjsua2.a, cs/*.cs, cpp/*.cpp, cpp/*.h
  pjsip-<version>-Win-arm64/lib/arm64/pjsua2.dll
  pjsip-<version>-Win-x64/lib/x64/pjsua2.dll, pjsua2/*.cs, cpp/*.cpp, cpp/*.h
```

The scripts validate every required artifact and generated-source directory
before staging any files. They fail on missing or ambiguous artifact
directories and verify that both package formats were produced.

PowerShell (use absolute paths to invoke from any working directory):

```powershell
$repo = 'C:\path\to\libpjsua2maui'
& "$repo\scripts\build-offline.ps1" -ArtifactsPath "$repo\artifacts" -OutputPath "$repo\nupkg"
```

Bash (use absolute paths to invoke from any working directory):

```bash
repo=/path/to/libpjsua2maui
bash "$repo/scripts/build-offline.sh" --artifacts "$repo/artifacts" --output "$repo/nupkg"
```

Relative artifact and output paths are resolved from the directory where the
script is invoked. Run from the repository root to use the short command forms
`.\scripts\build-offline.ps1` and `bash ./scripts/build-offline.sh`. Omit either option to use the repository's `artifacts/`
directory or `nupkg/` output directory. Both scripts produce the `.nupkg` and `.snupkg` in the selected output
directory. Before publishing, inspect the package to confirm the expected
native assets are present:

```bash
unzip -Z1 nupkg/libpjsua2maui.*.nupkg | grep '^runtimes/'
```

```powershell
$package = Get-ChildItem .\nupkg\*.nupkg | Where-Object { $_.Name -notlike '*.snupkg' } | Select-Object -First 1
$temporary = Join-Path $env:TEMP 'libpjsua2maui-package-check'
Expand-Archive -LiteralPath $package.FullName -DestinationPath $temporary -Force
Get-ChildItem (Join-Path $temporary 'runtimes') -Recurse -File
```

The package should contain native files for `android-arm`, `android-arm64`,
`android-x86`, `android-x86_64`, `ios-arm64`, `iossimulator-arm64`,
`maccatalyst-arm64`, `win-arm64`, and `win-x64`.

## Android CI Matrix

The `bcg729-android`, `openh264-android`, `openssl-android`, and
`opus-android` jobs build the four ABIs independently from their respective
Dockerfiles. The cache key includes the dependency version, ABI, Android API
settings, NDK version, and Dockerfile hash. Each job uploads an artifact named
`<dependency>-android-<ABI>`; `pjsip-android` downloads the matching artifact
for its ABI. SQLite is not part of this matrix unless a downstream job starts
consuming its output.

