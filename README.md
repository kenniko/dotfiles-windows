# Crimson Jabami Yumeko

![Windows 11](https://img.shields.io/badge/OS-Windows%2011-990011?style=for-the-badge&logo=windows11&logoColor=white)
![komorebi](https://img.shields.io/badge/WM-komorebi-DC143C?style=for-the-badge)
![PowerShell](https://img.shields.io/badge/Shell-PowerShell%207-FF2A55?style=for-the-badge&logo=powershell&logoColor=white)

Personal configuration for **Windows 11 (Crimson Jabami Yumeko)** managed using `dotfiles.ps1`.

---

## Preview

| Homescreen (komorebi + YASB) |
| :---: |
| ![Homescreen](screenshots/desktop.png) |
| Terminal (fastfetch + cmatrix) |
| ![Terminal](screenshots/terminal.png) |
| Editor Neovim (NvChad) |
| ![Neovim](screenshots/neovim.png) |
| Music (Spicetify) |
| ![Spotify](screenshots/spotify.png) |

---

## Main Components

| Component | Description | Location |
| :--- | :--- | :--- |
| **Window Manager** | komorebi + whkd | `komorebi/` & `whkd/` |
| **Status Bar** | YASB | `yasb/` |
| **System Fetch** | fastfetch (Crimson Jabami Yumeko Sixel) | `fastfetch/` |
| **Terminal & Shell** | Windows Terminal + PowerShell 7 (Crimson) | `terminal/` & `powershell/` |
| **Editor** | Neovim (NvChad) | `nvim/` |
| **Keybindings** | AutoHotkey | `autohotkey/` |
| **Apps & Music** | Spicetify + Vencord | `spicetify/` & `vencord/` |
| **Context Menu** | Nilesoft Shell (Crimson & transparency) | `nilesoft-shell/` & `link-nilesoft.ps1` |

---

## Keybindings

Main shortcuts are handled via AutoHotkey v2 (`app-keybinds.ahk`), alongside `whkdrc` for `komorebi` / `whkd`:

| Shortcut | Action |
| :--- | :--- |
| `Win + /` | Keybind cheat sheet popup |
| `Win + T` / `W` / `Shift + W` / `C` / `E` | Terminal / Chrome / Chrome Incognito / Code / Explorer |
| `Win + D` / `Win + M` | Scratchpad Discord / Spotify (80% centered) |
| `Win + B` | Toggle YASB bar |
| `Win + 1`..`9` (`Win + Alt + 1`..`9`) | Focus workspace (`Move window to workspace`) |
| `Win + Q` / `F` / `V` | Close / Monocle / Float window |
| `Win + Arrow` | Focus window (`+Shift` move, `+Alt` resize) |
| `Win + .` / `,` (`+Shift`) | Cycle monitor (`Move window to monitor`) |
| `Win + Shift + R` | Retile komorebi |

---

## Installation

Run `bootstrap.ps1` in PowerShell on a fresh Windows 11 install to install `Git` (if missing), clone the repository to `~\dotfiles`, and run `dotfiles.ps1 install`:

```powershell
irm https://raw.githubusercontent.com/kenniko/dotfiles-windows/main/bootstrap.ps1 | iex
```

Afterward, open **Spotify** and **Discord** once to sign in, then open a new terminal and apply the configs:

```powershell
cd "$HOME\dotfiles"
powershell -ExecutionPolicy Bypass -File .\dotfiles.ps1 restore
```
To install and link **Nilesoft Shell** (`shell.nss` and `imports`) directly from PowerShell (run as Administrator):

```powershell
.\link-nilesoft.ps1

---

## Credits

- **Inspiration & Layout:** Inspired by [Caelestia Hyprland](https://github.com/caelestia-dots/caelestia)
- **Theme & Character:** Crimson aesthetic inspired by **Jabami Yumeko** (*Kakegurui*)
- **Ecosystem:** [fastfetch](https://github.com/fastfetch-cli/fastfetch), [komorebi](https://github.com/LGUG2Z/komorebi), [whkd](https://github.com/LGUG2Z/whkd), [YASB](https://github.com/amnweb/yasb), [Windows Terminal](https://github.com/microsoft/terminal), [PowerShell](https://github.com/PowerShell/PowerShell), [AutoHotkey](https://www.autohotkey.com/), [Spicetify](https://spicetify.app/), [Vencord](https://vencord.dev/), and [Neovim](https://neovim.io/) ([NvChad](https://nvchad.com/))






