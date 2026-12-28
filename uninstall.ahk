#Requires AutoHotkey v2.0
#SingleInstance Force
#NoTrayIcon
; Удаление pomimakro (ярлык «Удалить pomimakro» в меню «Пуск»). Запускается через pomimakro.exe из папки установки.
DST := A_ScriptDir
SetWorkingDir A_Temp                         ; чтобы папку установки ничего не держало
if !(RegExMatch(DST, "i)\\pomimakro$") && FileExist(DST "\pomimakro.exe") && FileExist(DST "\macros.ahk")) {
    MsgBox "Это не папка установки PomiTrap — ничего не удаляю.", "Удаление PomiTrap", "Icon! 0x40000"
    ExitApp
}
if (MsgBox("Удалить PomiTrap с этого компьютера?`n`nБинды и ключ удалятся вместе с ним. Ключ останется у тебя — "
    . "его можно будет ввести снова после установки.", "Удаление PomiTrap", "YesNo Icon? 0x40000") != "Yes")
    ExitApp
me := ProcessExist()
try for p in ComObjGet("winmgmts:").ExecQuery("Select ProcessId, ExecutablePath from Win32_Process where Name='pomimakro.exe' or Name='PomiRec.exe'")
    if (p.ProcessId != me && p.ExecutablePath != "" && InStr(p.ExecutablePath, DST "\") = 1)
        try ProcessClose p.ProcessId
for f in [A_Desktop "\pomimakro.lnk", A_Desktop "\PomiTrap.lnk", A_Startup "\pomimakro.lnk"]
    if FileExist(f) {
        FileGetShortcut f, &target
        if InStr(target, DST "\") = 1                  ; только наши ярлыки
            try FileDelete f
    }
try DirDelete A_Programs "\pomimakro", true
; ссылки «Играть» на сайте Roblox: если их открывал pomimakro (режим «Через: pomimakro») - вернуть тому, кто был до него
for p in ["roblox-player", "roblox"] {
    k := "HKCU\Software\Classes\" p, cur := "", old := ""
    try cur := RegRead(k "\shell\open\command", "")
    if !InStr(cur, DST "\")
        continue
    try old := RegRead("HKCU\Software\pomimakro", "Proto_" p)
    if (RegExMatch(old, '^"([^"]+)"', &m) && FileExist(m[1])) {
        try RegWrite old, "REG_SZ", k "\shell\open\command", ""
    } else {
        try RegDeleteKey k
    }
}
; сама папка: этот pomimakro.exe сейчас работает - удаляем через пару секунд после выхода
Run A_ComSpec ' /c ping -n 3 127.0.0.1 >nul & rmdir /s /q "' DST '"', A_Temp, "Hide"   ; не из этой папки, иначе саму папку не удалить
MsgBox "PomiTrap удалён.", "Удаление PomiTrap", "Iconi 0x40000 T3"
ExitApp
