# >>> cmatrix >>>
function cmatrix {
    param(
        [int]$Delay = 45,
        [switch]$Ascii
    )
    $e = [char]27
    if ($Ascii) {
        $glyphs = [char[]]'01ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789@#$%&*+=<>'
    } else {
        $glyphs = [char[]](0xFF66..0xFF9D) + [char[]]'0123456789'
    }

    $rand = [System.Random]::new()
    $w = [Console]::WindowWidth
    $h = [Console]::WindowHeight
    $y   = New-Object 'int[]' $w
    $len = New-Object 'int[]' $w
    for ($i = 0; $i -lt $w; $i++) { $y[$i] = -1 }

    $head  = "${e}[38;2;255;215;215m"   # kepala: putih kemerahan
    $c1    = "${e}[38;2;255;107;107m"   # koral
    $c2    = "${e}[38;2;230;57;70m"     # crimson
    $c3    = "${e}[38;2;110;22;32m"     # marun
    $reset = "${e}[0m"
    $steps = @(@(0, $head), @(1, $c1), @(4, $c2), @(9, $c3))

    try {
        [Console]::CursorVisible = $false
        [Console]::Out.Write("${e}[?1049h${e}[2J")
        while (-not [Console]::KeyAvailable) {
            $sb = [System.Text.StringBuilder]::new()
            for ($x = 0; $x -lt $w; $x++) {
                if ($y[$x] -lt 0) {
                    if ($rand.Next(0, 50) -ne 0) { continue }
                    $y[$x] = 1
                    $len[$x] = $rand.Next(6, [Math]::Max(8, $h))
                } else {
                    $y[$x]++
                }
                $r = $y[$x]
                $col = $x + 1
                foreach ($s in $steps) {
                    $row = $r - $s[0]
                    if ($row -ge 1 -and $row -le $h) {
                        $g = $glyphs[$rand.Next($glyphs.Length)]
                        [void]$sb.Append("${e}[${row};${col}H$($s[1])$g")
                    }
                }
                $row = $r - $len[$x]
                if ($row -ge 1 -and $row -le $h) { [void]$sb.Append("${e}[${row};${col}H ") }
                if (($r - $len[$x]) -gt $h) { $y[$x] = -1 }
            }
            [void]$sb.Append($reset)
            [Console]::Out.Write($sb.ToString())
            Start-Sleep -Milliseconds $Delay
        }
        [void][Console]::ReadKey($true)
    } finally {
        [Console]::Out.Write("${e}[0m${e}[?1049l")
        [Console]::CursorVisible = $true
    }
}
# <<< cmatrix <<<

# >>> starship >>>
$env:STARSHIP_CONFIG = "$HOME\.config\starship.toml"
$starshipCmd = Get-Command starship -ErrorAction SilentlyContinue
if (-not $starshipCmd -and (Test-Path "$HOME\scoop\apps\starship\current\starship.exe")) {
    $starshipCmd = "$HOME\scoop\apps\starship\current\starship.exe"
}
if ($starshipCmd) {
    Invoke-Expression (& $starshipCmd init powershell)
}
# <<< starship <<<

# >>> fastfetch >>>
if ($Host.Name -eq 'ConsoleHost' -and -not $env:NO_FASTFETCH -and (Get-Command fastfetch -ErrorAction SilentlyContinue)) {
    fastfetch
}
# <<< fastfetch <<<
