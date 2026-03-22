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
