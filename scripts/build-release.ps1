# RepoBar Release Build Script for Windows
# Usage: .\scripts\build-release.ps1 [-Version "1.0.0"]

param(
    [string]$Version = ""
)

$ErrorActionPreference = "Stop"

Write-Host "Building RepoBar for Windows..." -ForegroundColor Cyan

# Get version from RepoBarCore if not provided
if (-not $Version) {
    $versionFile = "Sources\RepoBarCore\RepoBarCore.swift"
    if (Test-Path $versionFile) {
        $content = Get-Content $versionFile -Raw
        if ($content -match 'public let version = "([^"]+)"') {
            $Version = $Matches[1]
        }
    }
    if (-not $Version) {
        $Version = "dev"
    }
}

Write-Host "Version: $Version" -ForegroundColor Green

# Clean build directory
$buildDir = ".build\release"
if (Test-Path $buildDir) {
    Write-Host "Cleaning previous build..."
    Remove-Item -Recurse -Force $buildDir
}

# Build release
Write-Host "Building release binary..."
swift build -c release --product repobar

if ($LASTEXITCODE -ne 0) {
    Write-Host "Build failed!" -ForegroundColor Red
    exit 1
}

# Verify binary exists
$binary = ".build\release\repobar.exe"
if (-not (Test-Path $binary)) {
    Write-Host "Binary not found at $binary" -ForegroundColor Red
    exit 1
}

Write-Host "Binary built successfully at $binary" -ForegroundColor Green

# Create release directory
$releaseDir = "release"
if (Test-Path $releaseDir) {
    Remove-Item -Recurse -Force $releaseDir
}
New-Item -ItemType Directory -Path $releaseDir | Out-Null

# Copy binary
Copy-Item $binary $releaseDir\

# Find Swift toolchain and copy runtime DLLs
Write-Host "Copying Swift runtime DLLs..."
$swiftBin = (Get-Command swift).Source | Split-Path
$swiftRoot = Split-Path (Split-Path (Split-Path (Split-Path $swiftBin)))

# Find runtime directory (Swift installer structure)
$runtimesDir = Join-Path $swiftRoot "Runtimes"
if (Test-Path $runtimesDir) {
    $runtimeVersion = Get-ChildItem $runtimesDir -Directory | Select-Object -First 1
    $runtimeBin = Join-Path $runtimeVersion.FullName "usr\bin"
} else {
    # Fallback to toolchain bin
    $runtimeBin = $swiftBin
}

# Required Swift runtime DLLs
$swiftDlls = @(
    "swiftCore.dll",
    "swiftCRT.dll",
    "swiftWinSDK.dll",
    "swift_Concurrency.dll",
    "swift_StringProcessing.dll",
    "swift_RegexParser.dll",
    "swiftDispatch.dll",
    "dispatch.dll",
    "BlocksRuntime.dll",
    "Foundation.dll",
    "FoundationEssentials.dll",
    "FoundationInternationalization.dll",
    "FoundationNetworking.dll",
    "_FoundationICU.dll",
    "swiftSynchronization.dll",
    "swiftObservation.dll"
)

foreach ($dll in $swiftDlls) {
    $src = Join-Path $runtimeBin $dll
    if (Test-Path $src) {
        Copy-Item $src $releaseDir\
        Write-Host "  Copied: $dll"
    } else {
        $src = Join-Path $swiftBin $dll
        if (Test-Path $src) {
            Copy-Item $src $releaseDir\
            Write-Host "  Copied from toolchain: $dll"
        } else {
            Write-Host "  Warning: $dll not found"
        }
    }
}

# Copy VC++ runtime
$vcDlls = @("vcruntime140.dll", "vcruntime140_1.dll", "msvcp140.dll")
foreach ($dll in $vcDlls) {
    $src = Join-Path $runtimeBin $dll
    if (Test-Path $src) {
        Copy-Item $src $releaseDir\
        Write-Host "  Copied: $dll"
    } else {
        $src = Join-Path $swiftBin $dll
        if (Test-Path $src) {
            Copy-Item $src $releaseDir\
            Write-Host "  Copied from toolchain: $dll"
        }
    }
}

# Create README for the release
$readmeContent = @"
RepoBar for Windows
===================

This folder contains the RepoBar CLI executable and its runtime dependencies.

Files:
- repobar.exe          The main CLI executable
- swift*.dll           Swift runtime libraries (required)
- Foundation*.dll      Swift Foundation framework (required)
- vcruntime*.dll       Microsoft Visual C++ Runtime (required)

All DLL files in this folder are required for repobar.exe to run.
Do not delete or move them.

For more information, visit: https://github.com/your-org/repobar
"@

$readmeContent | Set-Content -Path "$releaseDir\README.txt" -Encoding UTF8

# Get binary info
$binaryInfo = Get-Item "$releaseDir\repobar.exe"
Write-Host "Binary size: $([math]::Round($binaryInfo.Length / 1MB, 2)) MB" -ForegroundColor Cyan

# Create archive
$archiveName = "repobar-windows-x64-$Version.zip"
Write-Host "Creating archive $archiveName..."
Compress-Archive -Path "$releaseDir\*" -DestinationPath $archiveName -Force

$archiveInfo = Get-Item $archiveName
Write-Host "Archive size: $([math]::Round($archiveInfo.Length / 1MB, 2)) MB" -ForegroundColor Cyan

# Generate SHA256 checksum
Write-Host "Generating SHA256 checksum..."
$hash = Get-FileHash $archiveName -Algorithm SHA256
$checksumFile = "$archiveName.sha256"
"$($hash.Hash.ToLower())  $archiveName" | Set-Content $checksumFile -NoNewline
Write-Host "Checksum: $($hash.Hash.ToLower())" -ForegroundColor Cyan

Write-Host ""
Write-Host "Build complete!" -ForegroundColor Green
Write-Host "Binary: $releaseDir\repobar.exe"
Write-Host "Archive: $archiveName"
Write-Host "Checksum: $checksumFile"
