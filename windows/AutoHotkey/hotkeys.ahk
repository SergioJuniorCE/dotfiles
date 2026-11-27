#Requires AutoHotkey v2.0

; Simple autoclicker toggled with Shift+F8
isClicking := false
clickIntervalMs := 1 ; Adjust the click speed in milliseconds

+F8:: {
    global isClicking, clickIntervalMs
    isClicking := !isClicking
    if (isClicking) {
        SetTimer(LeftClickOnce, clickIntervalMs)
    } else {
        SetTimer(LeftClickOnce, 0)
    }
}

F8:: {
    global isClicking, clickIntervalMs
    isClicking := !isClicking
    if (isClicking) {
        SetTimer(RightClickOnce, clickIntervalMs)
    } else {
        SetTimer(RightClickOnce, 0)
    }
}

RightClickOnce() {
    MouseClick("Right")
}

LeftClickOnce() {
    MouseClick("Left")
}

; Alt + Left/Right to move to the beginning/end of the line, with Shift support for selection
+!Left:: {
    Send("+{Home}")
}
!Left:: {
    Send("{Home}")
}

+!Right:: {
    Send("+{End}")
}
!Right:: {
    Send("{End}")
}

; Win+E opens File Pilot instead of Explorer
#e:: {
    if WinExist("ahk_exe FPilot.exe")
        WinActivate()
    else
        Run("C:\Users\sergi\AppData\Local\Voidstar\FilePilot\FPilot.exe")
}

; Win+Shift+S opens Flameshot instead of Snipping Tool
$#+s:: { ; $ = keyboard hook, so it wins over the Snipping Tool shortcut
    ; screen --edit = region select on the monitor under the cursor, skips Flameshot's monitor picker
    Run('"C:\Program Files\Flameshot\bin\flameshot.exe" screen --edit')
}

; Win+T opens WezTerm
#t:: {
    if WinExist("ahk_exe wezterm-gui.exe")
        WinActivate()
    else
        Run("C:\Program Files\WezTerm\wezterm-gui.exe")
}
