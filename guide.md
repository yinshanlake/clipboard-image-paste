# Windows Terminal 截图粘贴方案

> 在 Windows Terminal / PowerShell / cmd 中，用 `Ctrl+Shift+V` 一键将剪贴板中的截图保存为文件并输入路径。适用于 Claude Code 等需要图片输入的 CLI 工具。

## 背景

Windows Terminal 是纯文本界面，不支持粘贴图片。当你截图后想发给 Claude Code，需要手动保存图片 → 复制路径 → 粘贴，非常繁琐。

本方案用 AutoHotkey v2 实现一个全局快捷键，把这三步压缩成一步。

## 兼容性

本方案检测 Windows 剪贴板的标准 bitmap 格式，**不绑定任何特定截图工具**。

| 截图方式 | 是否兼容 | 备注 |
|---------|---------|------|
| Win+Shift+S（Windows 自带截图） | ✅ | |
| Snipaste | ✅ | |
| ShareX | ✅ | 需开启 "Copy image to clipboard" |
| QQ / 微信截图 | ✅ | |
| 从浏览器复制图片 | ✅ | 大部分情况可用 |
| Win+PrtSc | ❌ | 直接保存到 `Pictures\Screenshots`，不经过剪贴板 bitmap |
| 从文件管理器复制图片文件 | ❌ | 剪贴板里是文件引用，不是 bitmap |

## 安装步骤

### 1. 安装 AutoHotkey v2

```powershell
winget install AutoHotkey.AutoHotkey
```

> 注意：必须是 **v2**（2.0+），v1 语法不兼容。运行 `AutoHotkey.exe --version` 确认版本。

### 2. 创建脚本

将以下内容保存到 `%USERPROFILE%\.claude\paste-image.ahk`（路径可自定义）：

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
        ; Type the path directly into the active window
        SendText(savePath)
    }
}
```

### 3. 创建图片保存目录

```powershell
mkdir "$env:USERPROFILE\.claude\clips" -Force
```

### 4. 运行

双击 `paste-image.ahk` 即可，系统托盘会出现绿色 "H" 图标。

### 5.（可选）设置开机自启

```powershell
$WshShell = New-Object -ComObject WScript.Shell
$Shortcut = $WshShell.CreateShortcut("$env:APPDATA\Microsoft\Windows\Start Menu\Programs\Startup\paste-image.lnk")
$Shortcut.TargetPath = "$env:USERPROFILE\.claude\paste-image.ahk"
$Shortcut.Save()
```

## 使用方法

1. 用任意方式截图（Win+Shift+S、Snipaste、ShareX 等）
2. 切到 terminal，按 **`Ctrl+Shift+V`**
3. 文件路径自动输入，例如：`C:\Users\yourname\.claude\clips\clip_20260322_165010.png`
4. Claude Code 会识别图片路径并读取内容

如果剪贴板里不是图片（是普通文本），`Ctrl+Shift+V` 会退化为正常的 `Ctrl+V` 粘贴，不影响日常使用。

## 自定义

### 修改快捷键

脚本第二行 `^+v::` 定义了快捷键，AHK v2 符号含义：

| 符号 | 含义 |
|------|------|
| `^` | Ctrl |
| `+` | Shift |
| `!` | Alt |
| `#` | Win |

例如改成 `Win+V`：将 `^+v::` 改为 `#v::`

### 修改保存路径

修改 `clipDir` 变量即可，例如改到桌面：

```ahk
clipDir := EnvGet("USERPROFILE") "\Desktop\clips"
```

### 定期清理旧图片

图片会累积在 clips 目录下，可以定期清理 7 天前的：

```bash
# Git Bash / WSL
find ~/.claude/clips -name "*.png" -mtime +7 -delete
```

```powershell
# PowerShell
Get-ChildItem "$env:USERPROFILE\.claude\clips\*.png" | Where-Object { $_.LastWriteTime -lt (Get-Date).AddDays(-7) } | Remove-Item
```

## 原理

1. `Ctrl+Shift+V` 被 AutoHotkey 全局拦截
2. 调用 Windows API `IsClipboardFormatAvailable` 检测剪贴板中是否有 bitmap（格式 ID = 2）
3. 如果有，调用 PowerShell 的 `System.Windows.Forms.Clipboard.GetImage()` 读取并保存为 PNG
4. 用 `SendText()` 将文件路径作为键盘输入发送到当前活动窗口

## 常见问题

**Q: 按了 Ctrl+Shift+V 没反应？**
- 检查系统托盘是否有 AHK 图标（绿色 H）
- 如果其他软件先拦截了这个快捷键，换一个热键

**Q: 路径出来了但 Claude Code 说读不到图片？**
- 确认文件确实存在（去 clips 目录看看）
- 某些 terminal 会对路径中的反斜杠做转义，可以把路径用引号包裹

**Q: 我用的是 VS Code Terminal，能用吗？**
- 可以。AHK 的 SendText 对所有文本输入框有效，包括 VS Code 内置终端。

**Q: 会和 VS Code 的 Ctrl+Shift+V（Markdown Preview）冲突吗？**
- 只有当剪贴板里有图片时才会拦截，否则会 fallback 到正常 Ctrl+V。但如果你主要在 VS Code 里编辑 Markdown，可以考虑换个热键。
