# bootstrap.ps1 - set up this desktop on a fresh Windows install
#
# Run in PowerShell (read the script first if you like):
#   irm https://raw.githubusercontent.com/kenniko/dotfiles-windows/main/bootstrap.ps1 | iex
#
# It installs Git (if missing), clones the repo to ~\dotfiles, and installs the apps.
# Afterwards open Spotify and Discord once, then run the restore step it prints.

$repoUrl = 'https://github.com/kenniko/dotfiles-windows.git'
$dest    = Join-Path $env:USERPROFILE 'dotfiles'

if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
    Write-Host "winget was not found. Install 'App Installer' from the Microsoft Store, then run this again."
    return
}

if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
    Write-Host "== Installing Git =="
    winget install --id Git.Git -e --accept-package-agreements --accept-source-agreements
    # Pick up the new PATH in this session
    $env:Path = [Environment]::GetEnvironmentVariable('Path', 'Machine') + ';' + [Environment]::GetEnvironmentVariable('Path', 'User')
}

if (Test-Path (Join-Path $dest '.git')) {
    Write-Host "== Updating $dest =="
    git -C $dest pull
} else {
    Write-Host "== Cloning to $dest =="
    git clone $repoUrl $dest
}

Set-Location $dest
Write-Host "== Installing apps =="
powershell -ExecutionPolicy Bypass -File .\dotfiles.ps1 install

Write-Host ""
Write-Host "Next:"
Write-Host "  1. Open Spotify and Discord once and sign in."
Write-Host "  2. Open a NEW terminal and run:"
Write-Host "       cd $dest"
Write-Host "       powershell -ExecutionPolicy Bypass -File .\dotfiles.ps1 restore"
