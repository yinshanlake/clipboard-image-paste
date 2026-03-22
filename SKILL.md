---
name: clipboard-image-paste
description: Set up Ctrl+Shift+V to paste clipboard images as file paths in Windows Terminal. Uses AutoHotkey v2 + PowerShell. Covers install, script creation, startup config, and troubleshooting.
---

# Clipboard Image Paste for Windows Terminal

Windows Terminal doesn't support pasting images directly. This skill sets up a global hotkey (`Ctrl+Shift+V`) that saves a clipboard image to disk and types the file path into the terminal — enabling seamless image input for Claude Code.

## Problem

- Snipaste / Win+Shift+S puts images in the clipboard
- Windows Terminal only accepts text paste — images are silently dropped
- Manually saving → copying the path is too many steps

## Solution

An **AutoHotkey v2** script that listens for `Ctrl+Shift+V`:
1. Checks if the clipboard contains an image
2. If yes: saves it to `~/.claude/clips/clip_<timestamp>.png` via PowerShell
3. Types the file path into the active terminal window
4. If no image: falls back to normal `Ctrl+V` paste

## Files

### `~/.claude/paste-image.ahk` (AutoHotkey v2 script)

```ahk
; Ctrl+Shift+V: Save clipboard image and type the path into terminal
^+v:: {
    if !DllCall("IsClipboardFormatAvailable", "uint", 2)  ; CF_BITMAP = 2
    {
        ; No image in clipboard, fallback to normal paste
        Send "^v"
        return
    }

    ; Generate timestamped filename
    timestamp := FormatTime(, "yyyyMMdd_HHmmss")
    clipDir := EnvGet("USERPROFILE") "\.claude\clips"
    savePath := clipDir "\clip_" timestamp ".png"

    ; Ensure directory exists
    DirCreate(clipDir)

    ; Use PowerShell to save clipboard image
    psCmd := "Add-Type -AssemblyName System.Windows.Forms; $img = [System.Windows.Forms.Clipboard]::GetImage(); if($img){$img.Save('" savePath "', [System.Drawing.Imaging.ImageFormat]::Png)}"
    RunWait('powershell -NoProfile -Command "' psCmd '"', , "Hide")

    if FileExist(savePath) {
        ; Type the path directly into the terminal
        SendText(savePath)
    }
}
```

## Setup Instructions

### 1. Install AutoHotkey v2

```bash
winget install AutoHotkey.AutoHotkey
```

### 2. Create the script

Write the AHK script above to `~/.claude/paste-image.ahk`.

### 3. Create clips directory

```bash
mkdir -p ~/.claude/clips
```

### 4. Launch

```bash
start "" "$USERPROFILE/.claude/paste-image.ahk"
```

### 5. Set up auto-start on login

Create a shortcut in the Windows Startup folder:

```powershell
$WshShell = New-Object -ComObject WScript.Shell
$Shortcut = $WshShell.CreateShortcut("$env:APPDATA\Microsoft\Windows\Start Menu\Programs\Startup\paste-image.lnk")
$Shortcut.TargetPath = "$env:USERPROFILE\.claude\paste-image.ahk"
$Shortcut.Save()
```

## Usage

1. Take a screenshot with Snipaste / `Win+Shift+S` / any tool that puts an image in clipboard
2. In the terminal, press **`Ctrl+Shift+V`**
3. The file path (e.g. `C:\Users\kefanzhang\.claude\clips\clip_20260322_165010.png`) is typed into the terminal
4. Claude Code can then read the image via its Read tool

## Troubleshooting

### Script error on launch
- Ensure AutoHotkey **v2** is installed (not v1). AHK v1 and v2 have incompatible syntax.
- Common v2 pitfall: string concatenation with single quotes — variables cannot be embedded in single-quoted strings.

### Ctrl+Shift+V does nothing
- Check that the AHK script is running (system tray icon should show green "H")
- If another app intercepts `Ctrl+Shift+V` first, change the hotkey in the script (e.g. `#v::` for `Win+V`)

### Path appears but file is empty / 0 bytes
- The clipboard may not contain a bitmap. Some apps copy images as file references, not as bitmaps.
- Snipaste's clipboard output is bitmap-compatible and works reliably.

### Cleanup
Images accumulate in `~/.claude/clips/`. Periodically clean up:
```bash
find ~/.claude/clips -name "*.png" -mtime +7 -delete
```
