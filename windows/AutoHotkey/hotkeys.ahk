#Requires AutoHotkey v2.0
#SingleInstance Force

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

; Win+E opens EdenExplorer instead of Explorer
#e:: {
    if WinExist("ahk_exe EdenExplorer.exe")
        WinActivate()
    else
        Run("C:\Users\sergi\AppData\Local\Programs\EdenExplorer\EdenExplorer.exe")
}

; Keep PgDn working on its own when used as a prefix key.
PgDn::Send("{PgDn}")

; Print Screen, PgDn+End and Win+Shift+S open Bloodshot.
$PrintScreen::
PgDn & End::
$#+s:: { ; Use the keyboard hook to override the Snipping Tool shortcut.
    Run("C:\Users\sergi\AppData\Local\Programs\Bloodshot\Bloodshot.exe")
}

; Win+T opens WezTerm
#t:: {
    if WinExist("ahk_exe wezterm-gui.exe")
        WinActivate()
    else
        Run("C:\Program Files\WezTerm\wezterm-gui.exe")
}
