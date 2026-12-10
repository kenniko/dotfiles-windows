# dotfiles.ps1 - back up, install, and restore this Windows desktop setup
#
# Usage (from the repo folder):
#   powershell -ExecutionPolicy Bypass -File .\dotfiles.ps1 backup    # PC   -> repo
#   powershell -ExecutionPolicy Bypass -File .\dotfiles.ps1 install   # install apps with winget
#   powershell -ExecutionPolicy Bypass -File .\dotfiles.ps1 restore   # repo -> PC
#
# Options:
#   -IncludeWallpaperFiles   also copy wallpaper image files into the repo
#                            (off by default: wallpapers are usually third-party artwork)
#
# Safe to publish: on backup, your user profile path is replaced with a token
# and values that look like API keys / tokens / passwords are replaced with REDACTED.
# Your real files on the PC are never modified by "backup".
param(
    [Parameter(Position = 0)]
    [ValidateSet("backup", "restore", "install")]
    [string]$Action,
    [switch]$IncludeWallpaperFiles
)

$repo  = $PSScriptRoot
$H     = $env:USERPROFILE
$docs  = [Environment]::GetFolderPath('MyDocuments')
$wtDir = Join-Path $env:LOCALAPPDATA 'Packages\Microsoft.WindowsTerminal_8wekyb3d8bbwe\LocalState'

# Name, location on the PC, location in the repo
$items = @(
    @{ Name = 'komorebi.json';         Pc = "$H\komorebi.json";                    Repo = 'komorebi\komorebi.json' },
    @{ Name = 'komorebi.bar.json';     Pc = "$H\komorebi.bar.json";                Repo = 'komorebi\komorebi.bar.json' },
    @{ Name = 'komorebi applications'; Pc = "$H\applications.json";                Repo = 'komorebi\applications.json' },
    @{ Name = 'whkdrc';                Pc = "$H\.config\whkdrc";                   Repo = 'whkd\whkdrc' },
    @{ Name = 'AutoHotkey keybinds';   Pc = "$H\.config\app-keybinds.ahk";         Repo = 'autohotkey\app-keybinds.ahk' },
    @{ Name = 'YASB';                  Pc = "$H\.config\yasb";                     Repo = 'yasb' },
    @{ Name = 'fastfetch';             Pc = "$H\.config\fastfetch";                Repo = 'fastfetch' },
    @{ Name = 'Windows Terminal';      Pc = "$wtDir\settings.json";                Repo = 'terminal\settings.json' },
    @{ Name = 'Spicetify TUI theme';   Pc = "$env:APPDATA\spicetify\Themes\TUI";   Repo = 'spicetify\Themes\TUI' },
    @{ Name = 'PowerShell 7 profile';  Pc = "$docs\PowerShell\Microsoft.PowerShell_profile.ps1"; Repo = 'powershell\Microsoft.PowerShell_profile.ps1' },
    @{ Name = "Neovim (NvChad)";       Pc = "$env:LOCALAPPDATA\nvim";              Repo = "nvim" }
)

# Discord theme folder depends on the client in use
$discordDirs = [ordered]@{
    BetterDiscord = "$env:APPDATA\BetterDiscord\themes"
    Vencord       = "$env:APPDATA\Vencord\themes"
    Vesktop       = "$env:APPDATA\vesktop\themes"
}

# ----------------------------------------------------------- helpers
function Update-SessionPath {
    $machine = [Environment]::GetEnvironmentVariable('Path', 'Machine')
    $user    = [Environment]::GetEnvironmentVariable('Path', 'User')
    $env:Path = "$machine;$user"
}

# The user profile path appears in configs in 3 spellings: C:\Users\x, C:\\Users\\x (JSON), C:/Users/x
$script:PathVariants = @(
    @{ Token = '@@USERPROFILE_ESC@@'; Real = $H.Replace('\', '\\') },
    @{ Token = '@@USERPROFILE_FS@@';  Real = $H.Replace('\', '/') },
    @{ Token = '@@USERPROFILE@@';     Real = $H }
)
$script:SecretPattern = '(?i)((?:api[_-]?key|apikey|access[_-]?token|auth[_-]?token|token|secret|passw(?:or)?d)["'']?\s*[:=]\s*["'']?)([A-Za-z0-9_\-\./+=]{8,})'
$script:TextExt = @('.json', '.yaml', '.yml', '.css', '.ini', '.ahk', '.ps1', '.txt', '.toml', '.conf', '.lua')
$script:RedactCount = 0

function Test-TextFile($f) {
    return ($script:TextExt -contains $f.Extension.ToLower()) -or ($f.Name -eq 'whkdrc')
}

# tokenize: user path -> token, secrets -> REDACTED   (used by backup)
# expand:   token -> real user path                   (used by restore)
function Convert-Text([string]$text, [string]$mode) {
    if ($mode -eq 'tokenize') {
        foreach ($v in $script:PathVariants) {
            if ($v.Real) { $text = [regex]::Replace($text, [regex]::Escape($v.Real), $v.Token, 'IgnoreCase') }
        }
        $eval = [System.Text.RegularExpressions.MatchEvaluator]{
            param($m)
            if ($m.Groups[2].Value -ne 'REDACTED') { $script:RedactCount++ }
            return $m.Groups[1].Value + 'REDACTED'
        }
        $text = [regex]::Replace($text, $script:SecretPattern, $eval)
    } else {
        foreach ($v in $script:PathVariants) {
            if ($v.Real) { $text = $text.Replace($v.Token, $v.Real) }
        }
    }
    return $text
}

# Apply Convert-Text to a file or every text file in a folder. Returns files where secrets were redacted.
function Convert-Tree([string]$path, [string]$mode) {
    $redactedIn = @()
    if (-not (Test-Path $path)) { return $redactedIn }
    if (Test-Path $path -PathType Container) { $files = Get-ChildItem $path -Recurse -File } else { $files = @(Get-Item $path) }
    foreach ($f in $files) {
        if (-not (Test-TextFile $f)) { continue }
        try { $old = [System.IO.File]::ReadAllText($f.FullName) } catch { continue }
        $before = $script:RedactCount
        $new = Convert-Text $old $mode
        if ($script:RedactCount -gt $before) { $redactedIn += $f.FullName }
        if ($new -ne $old) {
            [System.IO.File]::WriteAllText($f.FullName, $new, (New-Object System.Text.UTF8Encoding $false))
        }
    }
    return $redactedIn
}

# Prompt user to fill in any REDACTED values in restored config files
function Restore-Secrets([string]$path) {
    if (-not (Test-Path $path)) { return }
    if (Test-Path $path -PathType Container) { $files = Get-ChildItem $path -Recurse -File } else { $files = @(Get-Item $path) }
    $lineRx = '(?i)^(\s*["'']?((?:api[_-]?key|apikey|access[_-]?token|auth[_-]?token|token|secret|passw(?:or)?d)[A-Za-z0-9_\-]*)["'']?\s*[:=]\s*["'']?)REDACTED(["'']?\s*(?:#.*)?)$'
    foreach ($f in $files) {
        if (-not (Test-TextFile $f)) { continue }
        try { $lines = [System.IO.File]::ReadAllLines($f.FullName) } catch { continue }
        $changed = $false
        for ($idx = 0; $idx -lt $lines.Count; $idx++) {
            $m = [regex]::Match($lines[$idx], $lineRx)
            if ($m.Success) {
                $keyName = $m.Groups[2].Value
                $val = Read-Host "  ? Enter '$keyName' for $($f.Name) (or press Enter to skip)"
                if (-not [string]::IsNullOrWhiteSpace($val)) {
                    $lines[$idx] = $m.Groups[1].Value + $val.Trim() + $m.Groups[3].Value
                    $changed = $true
                }
            }
        }
        if ($changed) {
            [System.IO.File]::WriteAllLines($f.FullName, $lines, (New-Object System.Text.UTF8Encoding $false))
        }
    }
}

function Copy-Smart($src, $dst) {
    New-Item -ItemType Directory -Force -Path (Split-Path $dst) | Out-Null
    if (Test-Path $src -PathType Container) {
        if (Test-Path $dst) { Remove-Item $dst -Recurse -Force }
        Copy-Item $src $dst -Recurse -Force
        $g = "$dst\.git"
        if (Test-Path $g) { Remove-Item $g -Recurse -Force }
        Get-ChildItem $dst -Recurse -File -Filter *.bak -ErrorAction SilentlyContinue | Remove-Item -Force
    } else {
        Copy-Item $src $dst -Force
    }
}

function Install-NerdFont([string]$face) {
    if (-not $face) { return }
    $clean = ($face -replace '\s*(Nerd\s*Font|NFM|NFP|NF|Mono)\s*', '').Trim()
    $map = @{
        'CaskaydiaCove' = 'CascadiaCode'
        'CaskaydiaMono' = 'CascadiaMono'
        'SauceCodePro'  = 'SourceCodePro'
        'BlexMono'      = 'IBMPlexMono'
        'ShureTechMono' = 'ShareTechMono'
        'MesloLGS'      = 'Meslo'
        'MesloLGM'      = 'Meslo'
        'MesloLGL'      = 'Meslo'
    }
    $slug = if ($map.ContainsKey($clean)) { $map[$clean] } else { $clean -replace '\s+', '' }

    if (Get-Command oh-my-posh -ErrorAction SilentlyContinue) {
        Write-Host "== Installing Nerd Font ($slug) via oh-my-posh =="
        oh-my-posh font install $slug
        if ($LASTEXITCODE -eq 0) { return }
    }

    Write-Host "== Downloading Nerd Font ($slug) from GitHub =="
    $zip     = Join-Path $env:TEMP "$slug-NerdFont.zip"
    $extract = Join-Path $env:TEMP "$slug-NerdFont"
    $fontDir = Join-Path $env:LOCALAPPDATA 'Microsoft\Windows\Fonts'
    $regPath = 'HKCU:\Software\Microsoft\Windows NT\CurrentVersion\Fonts'
    try {
        Invoke-WebRequest -Uri "https://github.com/ryanoasis/nerd-fonts/releases/latest/download/$slug.zip" -OutFile $zip -UseBasicParsing -ErrorAction Stop
        if (Test-Path $extract) { Remove-Item $extract -Recurse -Force }
        Expand-Archive -Path $zip -DestinationPath $extract -Force
        New-Item -ItemType Directory -Force -Path $fontDir | Out-Null
        $fonts = Get-ChildItem $extract -Recurse -File | Where-Object { $_.Extension -in '.ttf', '.otf' }
        foreach ($f in $fonts) {
            $dst = Join-Path $fontDir $f.Name
            Copy-Item $f.FullName $dst -Force
            $type = if ($f.Extension -eq '.otf') { 'OpenType' } else { 'TrueType' }
            New-ItemProperty -Path $regPath -Name "$($f.BaseName) ($type)" -Value $dst -PropertyType String -Force | Out-Null
        }
        Remove-Item $zip, $extract -Recurse -Force -ErrorAction SilentlyContinue
        Write-Host "  + Installed $($fonts.Count) font file(s) for $face"
    } catch {
        Write-Host "  - Could not auto-install '$face'. Install it manually from https://www.nerdfonts.com/font-downloads"
    }
}

function Set-WindowsAppearance {
    # Enable Dark Mode (system + apps) and Acrylic transparency effects
    $themeKey = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize'
    if (Test-Path $themeKey) {
        Set-ItemProperty -Path $themeKey -Name 'AppsUseLightTheme'    -Value 0 -Type DWord -Force
        Set-ItemProperty -Path $themeKey -Name 'SystemUsesLightTheme' -Value 0 -Type DWord -Force
        Set-ItemProperty -Path $themeKey -Name 'EnableTransparency'   -Value 1 -Type DWord -Force
        Write-Host "  + Windows Dark Mode & transparency enabled"
    }

    # Auto-hide the Windows taskbar so YASB replaces it cleanly
    $stuckKey = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\StuckRects3'
    if (Test-Path $stuckKey) {
        $sr = Get-ItemProperty -Path $stuckKey -Name 'Settings' -ErrorAction SilentlyContinue
        if ($sr -and $sr.Settings -and $sr.Settings.Length -ge 9 -and $sr.Settings[8] -ne 3) {
            $bytes = [byte[]]$sr.Settings
            $bytes[8] = 3
            Set-ItemProperty -Path $stuckKey -Name 'Settings' -Value $bytes -Force
            Stop-Process -Name explorer -Force -ErrorAction SilentlyContinue
            Write-Host "  + Windows taskbar set to auto-hide"
        }
    }
}

function Get-Wallhaven([string]$name, [string]$dest) {
    if ($name -match '^wallhaven-([a-z0-9]{6})\.(jpg|jpeg|png)$') {
        $id  = $Matches[1]
        $url = "https://w.wallhaven.cc/full/$($id.Substring(0, 2))/$name"
        try {
            Invoke-WebRequest -Uri $url -OutFile $dest -UseBasicParsing -ErrorAction Stop
            Write-Host "  + Wallpaper downloaded from wallhaven: $name"
            return $true
        } catch {
            Write-Host "  - Could not download $name. Get it from https://wallhaven.cc/w/$id and save it to:"
            Write-Host "      $dest"
        }
    } else {
        Write-Host "  - Wallpaper $name is not in the repo. Put your own image at:"
        Write-Host "      $dest"
    }
    return $false
}

# ---------------------------------------------------------------- BACKUP
function Do-Backup {
    Write-Host "== Backing up configs to $repo =="
    $redacted = @()

    foreach ($i in $items) {
        if (Test-Path $i.Pc) {
            $target = Join-Path $repo $i.Repo
            Copy-Smart $i.Pc $target
            $redacted += Convert-Tree $target 'tokenize'
            Write-Host "  + $($i.Name)"
        } else {
            Write-Host "  - skipped (not found on this PC): $($i.Name)"
        }
    }

    # Discord themes
    foreach ($k in $discordDirs.Keys) {
        $dir = $discordDirs[$k]
        if (Test-Path $dir) {
            $files = Get-ChildItem $dir -File -Filter *.css -ErrorAction SilentlyContinue
            if ($files) {
                $dest = Join-Path $repo "discord\$k"
                if (Test-Path $dest) { Remove-Item $dest -Recurse -Force }
                New-Item -ItemType Directory -Force -Path $dest | Out-Null
                $files | Copy-Item -Destination $dest -Force
                $redacted += Convert-Tree $dest 'tokenize'
                Write-Host "  + Discord theme ($k): $($files.Count) file(s)"
            }
        }
    }

    # Wallpapers (terminal + desktop): paths always, image files only with -IncludeWallpaperFiles
    $wallDest = Join-Path $repo 'wallpapers'
    $entries = @()
    $wt = Join-Path $wtDir 'settings.json'
    if (Test-Path $wt) {
        $raw = Get-Content $wt -Raw
        foreach ($m in [regex]::Matches($raw, '"backgroundImage"\s*:\s*"([^"]+)"')) {
            $p = [Environment]::ExpandEnvironmentVariables(($m.Groups[1].Value -replace '\\\\', '\'))
            if (Test-Path $p -PathType Leaf) { $entries += [pscustomobject]@{ Path = $p; Kind = 'terminal' } }
        }
    }
    try {
        $dw = (Get-ItemProperty 'HKCU:\Control Panel\Desktop').WallPaper
        if ($dw -and (Test-Path $dw -PathType Leaf)) { $entries += [pscustomobject]@{ Path = $dw; Kind = 'desktop' } }
    } catch {}
    if (Test-Path $wallDest) { Remove-Item $wallDest -Recurse -Force }
    if ($entries.Count -gt 0) {
        New-Item -ItemType Directory -Force -Path $wallDest | Out-Null
        $lines = @()
        foreach ($e in ($entries | Sort-Object Path, Kind -Unique)) {
            $name = Split-Path $e.Path -Leaf
            $lines += "$name|$(Convert-Text $e.Path 'tokenize')|$($e.Kind)"
            if ($IncludeWallpaperFiles) { Copy-Item $e.Path (Join-Path $wallDest $name) -Force }
            Write-Host "  + Wallpaper ($($e.Kind)): $name"
        }
        Set-Content -Path (Join-Path $wallDest 'paths.txt') -Value $lines -Encoding UTF8
    }

    $gi = Join-Path $repo '.gitignore'
    if (-not (Test-Path $gi)) {
        Set-Content -Path $gi -Value @('*.bak', '*.pre-restore', '*.log', '__pycache__/') -Encoding UTF8
    }

    Write-Host ""
    Write-Host "== Privacy check =="
    if ($redacted.Count -gt 0) {
        Write-Host "Redacted $script:RedactCount secret-looking value(s) in the repo copy (your real files are untouched):"
        foreach ($r in ($redacted | Sort-Object -Unique)) { Write-Host "  $($r.Substring($repo.Length + 1))" }
        Write-Host "After a restore, fill those values in again."
    } else {
        Write-Host "No secret-looking values found."
    }
    $pattern = '(api[_-]?key|apikey|token|secret|passw(or)?d)["'']?\s*[:=]\s*["'']?[A-Za-z0-9_\-]{8,}'
    $left = Get-ChildItem $repo -Recurse -File -Force |
        Where-Object { $_.FullName -notmatch '\\(\.git|wallpapers|screenshots)\\' -and (Test-TextFile $_) } |
        Select-String -Pattern $pattern -ErrorAction SilentlyContinue |
        Where-Object { $_.Line -notmatch 'REDACTED' }
    if ($left) {
        Write-Host "WARNING: these lines still look like secrets. Check them before pushing:"
        foreach ($h in $left) { Write-Host ("  {0}:{1}" -f $h.Path.Substring($repo.Length + 1), $h.LineNumber) }
    }
    Write-Host ""
    Write-Host "Done. Next: git add -A ; git commit -m `"Crimson Jabami Yumeko`" ; git push"
}

# --------------------------------------------------------------- INSTALL
function Do-Install {
    if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
        Write-Host "winget was not found. Install 'App Installer' from the Microsoft Store first."
        exit 1
    }
    $pkgs = @(
        'Microsoft.PowerShell', 'Microsoft.WindowsTerminal', 'Git.Git',
        'LGUG2Z.komorebi', 'LGUG2Z.whkd', 'AutoHotkey.AutoHotkey', 'AmN.yasb',
        'Google.Chrome', 'Microsoft.VisualStudioCode', 'Neovim.Neovim', 'Discord.Discord',
        'Spotify.Spotify', 'Spicetify.Spicetify'
    )
    # Prompt used by the PowerShell profile
    $prof = Join-Path $repo 'powershell\Microsoft.PowerShell_profile.ps1'
    if (Test-Path $prof) {
        $txt = Get-Content $prof -Raw
        if ($txt -match 'oh-my-posh') { $pkgs += 'JanDeDobbeleer.OhMyPosh' }
        if ($txt -match 'starship')   { $pkgs += 'Starship.Starship' }
    }
    $failed = @()
    foreach ($id in $pkgs) {
        Write-Host "== $id =="
        winget install --id $id -e --accept-package-agreements --accept-source-agreements
        if ($LASTEXITCODE -ne 0) { $failed += $id }
    }
    Update-SessionPath
    Write-Host ""
    if ($failed.Count -gt 0) {
        Write-Host "Failed or already installed: $($failed -join ', ')"
        Write-Host "Check a package name with: winget search <name>"
    }

    # Install fastfetch via winget
    if (-not (Get-Command fastfetch -ErrorAction SilentlyContinue)) {
        Write-Host "== Installing fastfetch =="
        try {
            Install-PackageProvider -Name NuGet -Force -Scope CurrentUser -ErrorAction SilentlyContinue | Out-Null
            winget install --id Fastfetch-cli.Fastfetch -e --accept-package-agreements --accept-source-agreements
            Write-Host "  + fastfetch installed"
        } catch {
            Write-Host "  - Could not auto-install fastfetch. Run manually: winget install Fastfetch-cli.Fastfetch"
        }
    }

    $wtFile = Join-Path $repo 'terminal\settings.json'
    if (Test-Path $wtFile) {
        $m = [regex]::Match((Get-Content $wtFile -Raw), '"face"\s*:\s*"([^"]+)"')
        if ($m.Success) { Install-NerdFont $m.Groups[1].Value }
    }
    Write-Host "Done. Open Spotify and Discord once (sign in), then run: restore"
}

# --------------------------------------------------------------- RESTORE
function Do-Restore {
    Update-SessionPath
    Write-Host "== Restoring configs from $repo =="
    foreach ($i in $items) {
        $src = Join-Path $repo $i.Repo
        if (-not (Test-Path $src)) {
            Write-Host "  - skipped (not in repo): $($i.Name)"
            continue
        }
        if ($i.Name -eq 'Windows Terminal' -and -not (Test-Path (Split-Path $wtDir))) {
            Write-Host "  - skipped: Windows Terminal is not installed"
            continue
        }
        if (Test-Path $i.Pc) {
            $bak = "$($i.Pc).pre-restore"
            if (Test-Path $bak) { Remove-Item $bak -Recurse -Force }
            Copy-Item $i.Pc $bak -Recurse -Force
        }
        Copy-Smart $src $i.Pc
        [void](Convert-Tree $i.Pc 'expand')
        Restore-Secrets $i.Pc
        Write-Host "  + $($i.Name)"
    }

    if ((Test-Path "$env:LOCALAPPDATA\nvim\init.lua") -and
        (Get-Command nvim -ErrorAction SilentlyContinue)) {
        nvim --headless "+Lazy! sync" "+lua require('base46').load_all_highlights()" +qa
    }
    # Discord: auto-install Vencord if needed, then copy themes
    foreach ($k in $discordDirs.Keys) {
        $src = Join-Path $repo "discord\$k"
        if (-not (Test-Path $src)) { continue }
        $dir = $discordDirs[$k]
        if ($k -eq 'Vencord' -and -not (Test-Path (Split-Path $dir)) -and (Test-Path "$env:LOCALAPPDATA\Discord")) {
            Write-Host "  * Installing Vencord into Discord..."
            $vcCli = Join-Path $env:TEMP 'VencordInstallerCli.exe'
            try {
                Invoke-WebRequest -Uri 'https://github.com/Vendicated/VencordInstaller/releases/latest/download/VencordInstallerCli.exe' -OutFile $vcCli -UseBasicParsing -ErrorAction Stop
                Get-Process Discord -ErrorAction SilentlyContinue | Stop-Process -Force
                & $vcCli -install -branch stable | Out-Null
                Remove-Item $vcCli -Force -ErrorAction SilentlyContinue
            } catch {
                Write-Host "  - Vencord auto-install failed. Install it manually from https://vencord.dev"
            }
        }
        if (Test-Path (Split-Path $dir)) {
            New-Item -ItemType Directory -Force -Path $dir | Out-Null
            Copy-Item (Join-Path $src '*') $dir -Force
            Write-Host "  + Discord theme ($k)"
        } else {
            Write-Host "  - $k is not installed. Install it, then run restore again."
        }
    }

    # Wallpapers: use the repo copy if present, otherwise try wallhaven
    $pf = Join-Path $repo 'wallpapers\paths.txt'
    if (Test-Path $pf) {
        foreach ($line in (Get-Content $pf)) {
            $parts = $line -split '\|'
            if ($parts.Count -lt 3) { continue }
            $name = $parts[0]
            $dest = Convert-Text $parts[1] 'expand'
            $src  = Join-Path $repo "wallpapers\$name"
            New-Item -ItemType Directory -Force -Path (Split-Path $dest) | Out-Null
            if (Test-Path $src) {
                Copy-Item $src $dest -Force
            } elseif (-not (Test-Path $dest)) {
                [void](Get-Wallhaven $name $dest)
            }
            if ((Test-Path $dest) -and $parts[2] -eq 'desktop') {
                Add-Type -TypeDefinition @"
using System.Runtime.InteropServices;
public class DotfilesWallpaper {
    [DllImport("user32.dll", CharSet = CharSet.Auto)]
    public static extern int SystemParametersInfo(int uAction, int uParam, string lpvParam, int fuWinIni);
}
"@ -ErrorAction SilentlyContinue
                [void][DotfilesWallpaper]::SystemParametersInfo(20, 0, $dest, 3)
                Write-Host "  + Desktop wallpaper set: $name"
            }
        }
    }

    # Apply Dark Mode, transparency, and taskbar auto-hide
    Set-WindowsAppearance

    $startup = [Environment]::GetFolderPath('Startup')
    $ws = New-Object -ComObject WScript.Shell

    # AutoHotkey: autostart + launch
    $ahk = Join-Path $H '.config\app-keybinds.ahk'
    $ffCfg = Join-Path $H '.config\fastfetch\config.jsonc'
    if (Test-Path $ffCfg) {
        $ffImg = ($H -replace '\\', '/') + '/.config/fastfetch/jabami-yumeko.png'
        ((Get-Content $ffCfg -Raw) -replace '"source"\s*:\s*"[^"]*"', "`"source`": `"$ffImg`"") | Set-Content $ffCfg -Encoding UTF8
    }
    if (Test-Path $ahk) {
        $sc = $ws.CreateShortcut((Join-Path $startup 'app-keybinds.lnk'))
        $ahkExe = "$env:ProgramFiles\AutoHotkey\v2\AutoHotkey64.exe"
        if (Test-Path $ahkExe) {
            $sc.TargetPath = $ahkExe
            $sc.Arguments  = "`"$ahk`""
        } else {
            $sc.TargetPath = $ahk
        }
        $sc.Save()
        Write-Host "  + AutoHotkey autostart created"
        Get-Process | Where-Object { $_.ProcessName -like 'AutoHotkey*' } | Stop-Process -Force -ErrorAction SilentlyContinue
        Start-Process $ahk
    }

    # YASB: autostart + launch
    $yasbCmd = Get-Command yasb -ErrorAction SilentlyContinue
    $yasbExe = if ($yasbCmd) {
        $yasbCmd.Source
    } elseif (Test-Path "$env:ProgramFiles\YASB\yasb.exe") {
        "$env:ProgramFiles\YASB\yasb.exe"
    } elseif (Test-Path "$env:LOCALAPPDATA\Programs\YASB\yasb.exe") {
        "$env:LOCALAPPDATA\Programs\YASB\yasb.exe"
    } else {
        $null
    }
    if ($yasbExe) {
        $scYasb = $ws.CreateShortcut((Join-Path $startup 'YASB.lnk'))
        $scYasb.TargetPath = $yasbExe
        $scYasb.Save()
        Get-Process yasb -ErrorAction SilentlyContinue | Stop-Process -Force
        Start-Process $yasbExe
        Write-Host "  + YASB autostart created and launched"
    }

    # komorebi: autostart together with whkd
    if (Get-Command komorebic -ErrorAction SilentlyContinue) {
        komorebic enable-autostart --whkd | Out-Null
        Write-Host "  + komorebi + whkd autostart enabled"
    }

    # Spicetify: apply theme if Spotify has been initialized
    if (Get-Command spicetify -ErrorAction SilentlyContinue) {
        if (Test-Path "$env:APPDATA\Spotify\prefs") {
            spicetify config current_theme TUI color_scheme Crimson inject_css 1 replace_colors 1 | Out-Null
            spicetify backup apply | Out-Null
            Write-Host "  + Spicetify TUI (Crimson) applied"
        } else {
            Write-Host "  - Spicetify skipped: open Spotify and sign in once, then run restore again"
        }
    }

    # Nilesoft Shell: install (via winget if missing) + symlink config + start
    $linkNilesoft = Join-Path $repo 'link-nilesoft.ps1'
    if (Test-Path $linkNilesoft) {
        Write-Host "== Setting up Nilesoft Shell =="
        try {
            & $linkNilesoft -DotfilesDir (Join-Path $repo 'nilesoft-shell')
        } catch {
            Write-Host "  - Nilesoft Shell setup failed (run PowerShell as Administrator): $($_.Exception.Message)"
        }
    }

    Write-Host ""
    Write-Host "Done. Remaining manual steps:"
    Write-Host "  1. Discord: open Settings -> Vencord -> Themes and enable 'system24-crimson'"
    Write-Host "  2. Sign out or restart Windows so all fonts and startup items take effect"
}

# Dot-sourcing (for tests) only loads the functions
if ($MyInvocation.InvocationName -eq '.') { return }

if (-not $Action) {
    Write-Host "Usage: .\dotfiles.ps1 backup | install | restore"
    exit 1
}
switch ($Action) {
    'backup'  { Do-Backup }
    'install' { Do-Install }
    'restore' { Do-Restore }
}
