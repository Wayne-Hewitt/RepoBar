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
