# Link Nilesoft Shell configuration files from dotfiles to the installation directory

param (
    [string]$DotfilesDir = "$PSScriptRoot\nilesoft-shell",
    [string]$InstallDir  = "C:\Program Files\Nilesoft Shell"
)

$ErrorActionPreference = "Stop"

$srcShell   = Join-Path $DotfilesDir "shell.nss"
$srcImports = Join-Path $DotfilesDir "imports"
$dstShell   = Join-Path $InstallDir "shell.nss"
$dstImports = Join-Path $InstallDir "imports"

if (-not (Test-Path $srcShell) -or -not (Test-Path $srcImports)) {
    throw "Incomplete dotfiles source: make sure '$DotfilesDir' contains shell.nss and the imports directory."
}

if (-not (Test-Path $InstallDir)) {
    throw "Installation directory '$InstallDir' was not found."
}

# Stop running shell.exe instance before replacing or linking config files
Stop-Process -Name "shell" -Force -ErrorAction SilentlyContinue

$backupDir = Join-Path $InstallDir ("backup_" + (Get-Date -Format "yyyyMMdd_HHmmss"))

foreach ($item in @(
    @{ Path = $dstShell;   Name = "shell.nss" },
    @{ Path = $dstImports; Name = "imports" }
)) {
    if (Test-Path $item.Path) {
        $existing = Get-Item $item.Path -Force
        if ($existing.LinkType -eq "SymbolicLink") {
            Remove-Item $item.Path -Force -Recurse
        } else {
            New-Item -ItemType Directory -Path $backupDir -Force | Out-Null
            Move-Item $item.Path -Destination (Join-Path $backupDir $item.Name) -Force
        }
    }
}

# Create symbolic links pointing back to the dotfiles repository
New-Item -ItemType SymbolicLink -Path $dstShell -Target $srcShell | Out-Null
New-Item -ItemType SymbolicLink -Path $dstImports -Target $srcImports | Out-Null

# Restart Nilesoft Shell so the linked configuration is loaded
$shellExe = Join-Path $InstallDir "shell.exe"
if (Test-Path $shellExe) {
    Start-Process $shellExe
}

Write-Host "Done: shell.nss and imports are now linked to dotfiles." -ForegroundColor Green
