# Version Bump Script for RepoBar
# Usage: .\scripts\bump-version.ps1 -Version "1.0.0"

param(
    [Parameter(Mandatory=$true)]
    [string]$Version
)

$ErrorActionPreference = "Stop"

# Validate version format
if (-not ($Version -match '^\d+\.\d+\.\d+(-[a-zA-Z0-9.]+)?$')) {
    Write-Host "Invalid version format. Use semver: X.Y.Z or X.Y.Z-beta.1" -ForegroundColor Red
    exit 1
}

Write-Host "Bumping version to $Version" -ForegroundColor Cyan

# Update version in RepoBarCore.swift
$versionFile = "Sources\RepoBarCore\RepoBarCore.swift"
if (Test-Path $versionFile) {
    $content = Get-Content $versionFile -Raw
    $newContent = $content -replace 'public let version = "[^"]+"', "public let version = `"$Version`""
    Set-Content $versionFile $newContent -NoNewline
    Write-Host "Updated $versionFile" -ForegroundColor Green
} else {
    Write-Host "Version file not found: $versionFile" -ForegroundColor Red
    exit 1
}

# Create git tag (optional)
Write-Host ""
Write-Host "Version updated to $Version" -ForegroundColor Green
Write-Host ""
Write-Host "To create a release:"
Write-Host "  git add -A"
Write-Host "  git commit -m `"Bump version to $Version`""
Write-Host "  git tag v$Version"
Write-Host "  git push origin v$Version"
