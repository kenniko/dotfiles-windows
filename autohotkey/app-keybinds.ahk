#Requires AutoHotkey v2.0
#SingleInstance Force

#t::Run "wt"
#w::Run "chrome"
#+w::Run "chrome --incognito"
#c::Run "code"
#e::Run "explorer"

; --- Komorebi & YASB keybinds (Caelestia style) ---
#1::Run "komorebic focus-workspace 0", , "Hide"
#2::Run "komorebic focus-workspace 1", , "Hide"
#3::Run "komorebic focus-workspace 2", , "Hide"
#4::Run "komorebic focus-workspace 3", , "Hide"
#5::Run "komorebic focus-workspace 4", , "Hide"
#6::Run "komorebic focus-workspace 5", , "Hide"
#7::Run "komorebic focus-workspace 6", , "Hide"
#8::Run "komorebic focus-workspace 7", , "Hide"
#9::Run "komorebic focus-workspace 8", , "Hide"
#!1::Run "komorebic move-to-workspace 0", , "Hide"
#!2::Run "komorebic move-to-workspace 1", , "Hide"
#!3::Run "komorebic move-to-workspace 2", , "Hide"
#!4::Run "komorebic move-to-workspace 3", , "Hide"
#!5::Run "komorebic move-to-workspace 4", , "Hide"
#!6::Run "komorebic move-to-workspace 5", , "Hide"
#!7::Run "komorebic move-to-workspace 6", , "Hide"
#!8::Run "komorebic move-to-workspace 7", , "Hide"
#!9::Run "komorebic move-to-workspace 8", , "Hide"
#q::Run "komorebic close", , "Hide"
#f::Run "komorebic toggle-monocle", , "Hide"
#v::Run "komorebic toggle-float", , "Hide"
#+r::Run "komorebic retile", , "Hide"
#b::Run "@@USERPROFILE@@\scoop\apps\yasb\current\yasbc.exe toggle-bar", , "Hide"

; --- Window keybinds ---
#Left::Run "komorebic focus left", , "Hide"
#Right::Run "komorebic focus right", , "Hide"
#Up::Run "komorebic focus up", , "Hide"
#Down::Run "komorebic focus down", , "Hide"
#+Left::Run "komorebic move left", , "Hide"
#+Right::Run "komorebic move right", , "Hide"
#+Up::Run "komorebic move up", , "Hide"
#+Down::Run "komorebic move down", , "Hide"
#!Left::Run "komorebic resize-axis horizontal decrease", , "Hide"
#!Right::Run "komorebic resize-axis horizontal increase", , "Hide"
#!Up::Run "komorebic resize-axis vertical decrease", , "Hide"
#!Down::Run "komorebic resize-axis vertical increase", , "Hide"
#.::Run "komorebic cycle-monitor next", , "Hide"
#,::Run "komorebic cycle-monitor previous", , "Hide"
#+.::Run "komorebic cycle-move-to-monitor next", , "Hide"
#+,::Run "komorebic cycle-move-to-monitor previous", , "Hide"
#/:: {
    MsgBox(
        "Caelestia Crimson Shortcuts:`n`n"
        "Win         : Flow Launcher`n"
        "Win + T/W/C/E : Terminal / Chrome / Code / Explorer`n"
        "Win + D / M : Scratchpad Discord / Spotify`n"
        "Win + B     : Toggle YASB Bar`n"
        "Win + 1..9  : Focus Workspace (Win+Alt+1..9 Move)`n"
        "Win + Q/F/V : Close / Monocle / Float`n"
        "Win + Arrow : Focus Window (+Shift Move, +Alt Resize)`n"
        "Win + . / , : Focus Monitor (+Shift Move to Monitor)`n"
        "Win + Shift + R : Retile Komorebi",
        "Keybind Cheat Sheet"
    )
}

; --- Scratchpad ---
Scratchpad(exe, launch, ratio := 0) {
    static ruled := Map()
    sel := "ahk_exe " exe

    ; Kecualikan dari tiling komorebi (sekali per sesi)
    if !ruled.Has(exe) {
        try RunWait("komorebic float-rule exe " exe, , "Hide")
        ruled[exe] := true
    }

    hwnd := WinExist(sel)
    if hwnd {
        if WinActive("ahk_id " hwnd)
            WinMinimize "ahk_id " hwnd
        else
            ShowFilled(hwnd, ratio)
    } else {
        Run launch
        hwnd := WaitMainWindow(sel)
        if hwnd
            ShowFilled(hwnd, ratio)
    }
}

; Tunggu jendela utama (bukan splash/loading kecil)
WaitMainWindow(sel, timeout := 30000) {
    endTime := A_TickCount + timeout
    while A_TickCount < endTime {
        for hwnd in WinGetList(sel) {
            WinGetPos(, , &w, &h, "ahk_id " hwnd)
            if (w > 500 && h > 400)
                return hwnd
        }
        Sleep 300
    }
    return 0
}

; ratio 0 = penuhi layar, ratio 0.8 = 80% layar di tengah.
; Ubah gap / barH di bawah sesuai selera.
ShowFilled(hwnd, ratio := 0) {
    gap := 8     ; jarak ke tepi layar (0 = benar-benar penuh)
    barH := 36   ; tinggi bar YASB di atas (0 = abaikan bar)
    id := "ahk_id " hwnd

    Loop 2 {
        if WinGetMinMax(id) != 0
            WinRestore id
        n := MonitorGetPrimary()
        MonitorGet(n, &mL, &mT, &mR, &mB)
        MonitorGetWorkArea(n, &L, &T, &R, &B)
        ; Kalau Windows belum menyisihkan ruang bar, sisihkan manual
        if (T <= mT)
            T := mT + barH
        x := L + gap
        y := T + gap
        w := (R - L) - 2 * gap
        h := (B - T) - 2 * gap
        if (ratio > 0) {
            w := Integer((R - L) * ratio)
            h := Integer((B - T) * ratio)
            x := L + Integer(((R - L) - w) / 2)
            y := T + Integer(((B - T) - h) / 2)
        }
        WinMove x, y, w, h, id
        WinActivate id
        ; Aplikasi sering mengembalikan ukuran lamanya, jadi atur sekali lagi
        if (A_Index = 1)
            Sleep 1200
    }
}

#d::Scratchpad("Discord.exe", "discord:")
#m::Scratchpad("Spotify.exe", "spotify:", 0.8)
; --- end scratchpad ---
