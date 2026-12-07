# Author: Remote Code Hub contributors
# Created 2026-12-07; see the repository LICENSE.md and third-party notices.
[CmdletBinding()]
param(
    [string]$ArtifactsPath,
    [string]$OutputPath
)

# See the repository LICENSE.md and third-party notices for applicable licensing.
$ErrorActionPreference = 'Stop'

function Get-ArtifactDirectory {
    param([string]$Pattern)

    $matches = @(Get-ChildItem -LiteralPath $script:ArtifactsRoot -Directory |
        Where-Object { $_.Name -like $Pattern })
    if ($matches.Count -ne 1) {
        throw "Expected exactly one artifact directory matching '$Pattern' in '$script:ArtifactsRoot'; found $($matches.Count)."
    }

    return $matches[0].FullName
}

function Get-RequiredFiles {
    param(
        [string]$Directory,
        [string]$Filter,
        [string]$Description
    )

    if (-not (Test-Path -LiteralPath $Directory -PathType Container)) {
        throw "Missing $Description directory: '$Directory'."
    }

    $files = @(Get-ChildItem -LiteralPath $Directory -File -Filter $Filter)
    if ($files.Count -eq 0) {
        throw "Missing $Description files matching '$Filter' in '$Directory'."
    }

    return $files
}

function Assert-RequiredFile {
    param([string]$Path, [string]$Description)

    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) {
        throw "Missing $Description file: '$Path'."
    }
}

$repoRoot = Split-Path -Parent $PSScriptRoot
$invocationDirectory = (Get-Location).Path
$script:ArtifactsRoot = if ([string]::IsNullOrWhiteSpace($ArtifactsPath)) {
    Join-Path $repoRoot 'artifacts'
} elseif ([IO.Path]::IsPathRooted($ArtifactsPath)) {
    $ArtifactsPath
} else {
    Join-Path $invocationDirectory $ArtifactsPath
}

if (-not (Test-Path -LiteralPath $script:ArtifactsRoot -PathType Container)) {
    throw "Artifact directory not found: '$script:ArtifactsRoot'. Download or extract the PJSIP build artifacts there first."
}
$script:ArtifactsRoot = (Resolve-Path -LiteralPath $script:ArtifactsRoot).Path

$project = Join-Path $repoRoot 'src/libpjsua2maui/libpjsua2maui.csproj'
if (-not (Test-Path -LiteralPath $project -PathType Leaf)) {
    throw "NuGet project not found: '$project'."
}

$androidArtifacts = @{}
foreach ($abi in @('armeabi-v7a', 'arm64-v8a', 'x86', 'x86_64')) {
    $artifact = Get-ArtifactDirectory "pjsip-*-android-$abi"
    $libDirectory = Join-Path $artifact 'lib'
    $nativeFiles = Get-RequiredFiles $libDirectory '*.so' "Android $abi native library"
    Assert-RequiredFile (Join-Path $libDirectory 'libpjsua2.so') "Android $abi PJSUA2 library"
    $androidArtifacts[$abi] = @{
        Directory = $artifact
        NativeFiles = $nativeFiles
    }
}

$androidSources = $androidArtifacts['x86'].Directory
$javaFiles = Get-RequiredFiles (Join-Path $androidSources 'java') '*.java' 'Android Java binding'
$androidCsFiles = Get-RequiredFiles (Join-Path $androidSources 'csharp') '*.cs' 'Android C# binding'
$androidCppFiles = Get-RequiredFiles (Join-Path $androidSources 'cpp') '*.cpp' 'Android C++ binding'
$androidHeaderFiles = Get-RequiredFiles (Join-Path $androidSources 'cpp') '*.h' 'Android C++ header'

$iosDevice = Get-ArtifactDirectory 'pjsip-*-iPhoneOS*-arm64.sdk'
$iosSimulator = Get-ArtifactDirectory 'pjsip-*-iPhoneSimulator*-arm64s.sdk'
$macCatalyst = Get-ArtifactDirectory 'pjsip-*-MacOSX*-arm64.sdk'
$windowsArm64 = Get-ArtifactDirectory 'pjsip-*-Win-arm64'
$windowsX64 = Get-ArtifactDirectory 'pjsip-*-Win-x64'

Assert-RequiredFile (Join-Path $iosDevice 'lib/libpjsua2.a') 'iOS device PJSUA2 library'
Assert-RequiredFile (Join-Path $iosSimulator 'lib/libpjsua2.a') 'iOS simulator PJSUA2 library'
Assert-RequiredFile (Join-Path $macCatalyst 'lib/libpjsua2.a') 'MacCatalyst PJSUA2 library'
Assert-RequiredFile (Join-Path $windowsArm64 'lib/arm64/pjsua2.dll') 'Windows ARM64 PJSUA2 library'
Assert-RequiredFile (Join-Path $windowsX64 'lib/x64/pjsua2.dll') 'Windows x64 PJSUA2 library'

$iosCsFiles = Get-RequiredFiles (Join-Path $iosSimulator 'cs') '*.cs' 'iOS C# binding'
$iosCppFiles = Get-RequiredFiles (Join-Path $iosSimulator 'cpp') '*.cpp' 'iOS C++ binding'
$iosHeaderFiles = Get-RequiredFiles (Join-Path $iosSimulator 'cpp') '*.h' 'iOS C++ header'
$macCsFiles = Get-RequiredFiles (Join-Path $macCatalyst 'cs') '*.cs' 'MacCatalyst C# binding'
$macCppFiles = Get-RequiredFiles (Join-Path $macCatalyst 'cpp') '*.cpp' 'MacCatalyst C++ binding'
$macHeaderFiles = Get-RequiredFiles (Join-Path $macCatalyst 'cpp') '*.h' 'MacCatalyst C++ header'
$windowsCsFiles = Get-RequiredFiles (Join-Path $windowsX64 'pjsua2') '*.cs' 'Windows C# binding'
$windowsCppFiles = Get-RequiredFiles (Join-Path $windowsX64 'cpp') '*.cpp' 'Windows C++ binding'
$windowsHeaderFiles = Get-RequiredFiles (Join-Path $windowsX64 'cpp') '*.h' 'Windows C++ header'
$windowsArm64Dlls = Get-RequiredFiles (Join-Path $windowsArm64 'lib\arm64') '*.dll' 'Windows ARM64 native library'
$windowsX64Dlls = Get-RequiredFiles (Join-Path $windowsX64 'lib\x64') '*.dll' 'Windows x64 native library'

$projectPlatforms = Join-Path $repoRoot 'src\libpjsua2maui\Platforms'
$copySets = @(
    @{ Files = $javaFiles; Target = 'Android/org/pjsip' },
    @{ Files = $androidCsFiles; Target = 'Android/pjsua2maui/pjsua2' },
    @{ Files = @($androidCppFiles) + @($androidHeaderFiles); Target = 'Android/cpp' },
    @{ Files = $iosCsFiles; Target = 'iOS/pjsua2maui/pjsua2' },
    @{ Files = @($iosCppFiles) + @($iosHeaderFiles); Target = 'iOS/cpp' },
    @{ Files = $macCsFiles; Target = 'MacCatalyst/pjsua2maui/pjsua2' },
    @{ Files = @($macCppFiles) + @($macHeaderFiles); Target = 'MacCatalyst/cpp' },
    @{ Files = $windowsCsFiles; Target = 'Windows/pjsua2maui/pjsua2' },
    @{ Files = @($windowsCppFiles) + @($windowsHeaderFiles); Target = 'Windows/cpp' }
)

$nativeTargets = @{
    'armeabi-v7a' = 'Android/runtimes/android-arm/native'
    'arm64-v8a' = 'Android/runtimes/android-arm64/native'
    'x86' = 'Android/runtimes/android-x86/native'
    'x86_64' = 'Android/runtimes/android-x86_64/native'
}

$iosDeviceFiles = Get-RequiredFiles (Join-Path $iosDevice 'lib') '*.a' 'iOS device static library'
$iosSimulatorFiles = Get-RequiredFiles (Join-Path $iosSimulator 'lib') '*.a' 'iOS simulator static library'
$macCatalystFiles = Get-RequiredFiles (Join-Path $macCatalyst 'lib') '*.a' 'MacCatalyst static library'
$copySets += @(
    @{ Files = $iosDeviceFiles; Target = 'iOS/runtimes/ios-arm64/native' },
    @{ Files = $iosSimulatorFiles; Target = 'iOS/runtimes/iossimulator-arm64/native' },
    @{ Files = $macCatalystFiles; Target = 'MacCatalyst/runtimes/maccatalyst-arm64/native' },
    @{ Files = $windowsArm64Dlls; Target = 'Windows/runtimes/win-arm64/native' },
    @{ Files = $windowsX64Dlls; Target = 'Windows/runtimes/win-x64/native' }
)

$outputDirectory = if ([string]::IsNullOrWhiteSpace($OutputPath)) {
    Join-Path $repoRoot 'nupkg'
} elseif ([IO.Path]::IsPathRooted($OutputPath)) {
    $OutputPath
} else {
    Join-Path $invocationDirectory $OutputPath
}

foreach ($copySet in $copySets) {
    $destination = Join-Path $projectPlatforms $copySet.Target
    New-Item -ItemType Directory -Force -Path $destination | Out-Null
    foreach ($file in $copySet.Files) {
        Copy-Item -LiteralPath $file.FullName -Destination $destination -Force
    }
}

foreach ($abi in $androidArtifacts.Keys) {
    $destination = Join-Path $projectPlatforms $nativeTargets[$abi]
    New-Item -ItemType Directory -Force -Path $destination | Out-Null
    foreach ($file in $androidArtifacts[$abi].NativeFiles) {
        Copy-Item -LiteralPath $file.FullName -Destination $destination -Force
    }
}

New-Item -ItemType Directory -Force -Path $outputDirectory | Out-Null
$outputDirectory = (Resolve-Path -LiteralPath $outputDirectory).Path
$temporaryOutput = Join-Path ([IO.Path]::GetTempPath()) "libpjsua2maui-pack-$([Guid]::NewGuid().ToString('N'))"
New-Item -ItemType Directory -Path $temporaryOutput | Out-Null

try {
    Write-Host "Restoring NuGet dependencies for offline packaging..."
    & dotnet restore $project --ignore-failed-sources
    if ($LASTEXITCODE -ne 0) {
        throw "dotnet restore failed with exit code $LASTEXITCODE."
    }

    Write-Host "Packing Release NuGet and symbol packages..."
    & dotnet pack $project --configuration Release --output $temporaryOutput --no-restore '-p:IsOfficialBuild=true'
    if ($LASTEXITCODE -ne 0) {
        throw "dotnet pack failed with exit code $LASTEXITCODE."
    }

    $packages = @(Get-ChildItem -LiteralPath $temporaryOutput -File -Filter '*.nupkg' |
        Where-Object { $_.Name -notlike '*.snupkg' })
    $symbols = @(Get-ChildItem -LiteralPath $temporaryOutput -File -Filter '*.snupkg')
    if ($packages.Count -eq 0 -or $symbols.Count -eq 0) {
        throw "Packing did not produce both a .nupkg and a .snupkg in '$temporaryOutput'."
    }

    foreach ($package in @($packages) + @($symbols)) {
        Copy-Item -LiteralPath $package.FullName -Destination $outputDirectory -Force
        Write-Host "Created $(Join-Path $outputDirectory $package.Name)"
    }
}
finally {
    if (Test-Path -LiteralPath $temporaryOutput) {
        Remove-Item -LiteralPath $temporaryOutput -Recurse -Force
    }
}
