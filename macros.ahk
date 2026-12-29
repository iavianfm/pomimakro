#Requires AutoHotkey v2.0
#SingleInstance Force
#MaxThreadsPerHotkey 2      ; чтобы вторым нажатием можно было выключить спам/автоклик

; pomimakro: три комбо скиллов + спам клавиши + автокликер.
; Панель (с 12 дек новая, тёмная): вкладки "Бинды" (карточки строк: тумблер, клавиши, скорости, режим),
; "Монитор" (нажатия в секунду, график за минуту, счётчики) и "Настройки" (размер, клавиши, цвет, фон, снег).
; Большая кнопка вверху (и клавиша F4) - включить/выключить весь макрос. Всё сохраняется в macros.ini рядом со скриптом.
; По умолчанию:
;   передняя боковушка (XButton2) -> Z, потом X
;   задняя боковушка  (XButton1) -> X, потом Z
;   3 комбо (C+V)               -> кнопка не назначена
;   Tab                         -> вкл/выкл спам R
;   колёсико (держать)          -> автоклик ПКМ 120 раз в секунду
; Клик по клавише в карточке - назначить, правый клик по кнопке запуска - убрать бинд.
; Тумблер в карточке выключает строку: её клавиша работает как обычно, пока не включишь обратно.
; Крестик панели только прячет её, скрипт продолжает работать. Открыть снова: клик по иконке в трее.
; F7 - спрятать/показать панель, F8 - закрыть всё (обе меняются в настройках). Ctrl+Alt+X - закрыть всё всегда.

; ============ НАСТРОЙКИ ============
; скорость спама, автовыключение и режим спама теперь в настройках (Binds: sps / sx / sm)
global SPS_LIST := [10, 20, 30, 50, 100]    ; варианты скорости спама (нажатий в секунду; 1000/с игра не тянула)
global SX_LIST  := [3, 5, 10, 30, 0]        ; через сколько секунд спам выключается сам (0 = не выключать)
global KEYDOWN  := 0        ; сколько держать клавишу спама, мс (0 = мгновенное нажатие)
; сколько держать первый скилл - у каждого бинда своё, в настройках (Binds: m1h..m3h)
global XH_LIST  := [10, 20, 30, 40, 50, 60, 70]    ; держать 1-й скилл, мс (если игра не ловит - больше)
global Z_TRY    := 1500     ; сколько мс после первого скилла пытаться прожать второй (пока идёт анимация, игра его не берёт)
global Z_EVERY  := 40       ; как часто тыкать второй скилл в это время, мс
global COMBOS   := 3        ; сколько строк комбо на панели
global CPS_LIST := [10, 20, 50, 100, 120]   ; варианты скорости автоклика (кликов в секунду)
; ===================================

global INI := A_ScriptDir "\macros.ini"

; ---------- версия и обновления (сам модуль - внизу, "обновления") ----------
global APP_VER    := 90 ; номер версии: при каждом выкладывании обновления +1
global UPDATE_URL := "https://raw.githubusercontent.com/iavianfm/pomimakro/main/pomimakro-version.txt"    ; где лежит pomimakro-version.txt ("" - обновления не проверяются)

; ---------- доступ по ключу ----------
; На компьютере владельца запускается без ключа. У остальных при первом запуске - окно "введи ключ":
; верный ключ запоминается в macros.ini ([Access]) для этого компьютера и больше не спрашивается.
; Перенесут macros.ini на другой ПК - спросит снова. Ключи делает генератор pomimakro-keygen.ahk.
; Ключ = номер + подпись ECDSA P-256. Подписывает генератор закрытым ключом (он только там, никому не давать),
; здесь - только открытый: им можно проверить ключ, но нельзя сделать новый. Поэтому этот файл можно выкладывать.
; PUB_KEY между версиями НЕ МЕНЯТЬ: обновление заменяет этот файл, а ключ из macros.ini проверяется им -
; с другим открытым ключом у всех после обновления снова спросит ключ.
global PUB_KEY := "4543533120000000D0E5A60CACB2D65B89131BB8F514EDB1A05021F52FAFD0132013D0865EC8E08E670AF53F00C289855A3339B850C8AE7E716F85AE33D09B05D97F935DDA1575B5"
; отпечаток ПК владельца: SHA-256 от MachineGuid + имени компьютера + имени пользователя.
; Все три должны совпасть - иначе (другой ПК, даже со склонированной Windows) спросит ключ.
global OWNER_PC := "2304516EB9033953"
; ---------- продажа: где купить ключ, пробный режим ----------
global BUY_URL    := ""          ; ссылка, где купить ключ (телеграм/тикток продавца); "" - кнопки "Купить" нет
global BUY_PRICE  := "300 ₽"
global TRIAL_MIN  := 15          ; пробный запуск без ключа, минут
global TRIAL_RUNS := 2           ; сколько пробных запусков на одном ПК
global LIC := "", LIC_ID := ""   ; owner (ПК автора) / key / trial; номер ключа (8 hex)
global TRIAL := false, TRIAL_END := 0
OwnerPrint() => SubStr(Sha256Hex(MachineId() "|" StrLower(A_ComputerName) "|" StrLower(A_UserName)), 1, 16)

; pomimakro как лаунчер Roblox (ссылка «Играть» на сайте, кнопка «Играть» во «Флагах»): скачать/обновить Roblox,
; положить флаги, запустить - и выйти. Без ключа: иначе с закончившимся ключом не открыть даже сам Roblox. Код - у «Флагов».
if (A_Args.Length && A_Args[1] = "--strap") {
    Strap(A_Args.Length > 1 ? A_Args[2] : "")
    ExitApp
}

Sha256Hex(str) {
    n := StrPut(str, "UTF-8") - 1
    buf := Buffer(n + 1)
    StrPut(str, buf, "UTF-8")
    return Sha256Buf(buf, n)
}

; SHA-256 файла (для обновлений: скачанный файл сверяется с pomimakro-version.txt); "" - не прочитался
FileSha256(path) {
    try buf := FileRead(path, "RAW")
    catch
        return ""
    return Sha256Buf(buf, buf.Size)
}

Sha256Buf(buf, n) {
    static alg := 0
    if !alg
        DllCall("bcrypt\BCryptOpenAlgorithmProvider", "Ptr*", &alg, "WStr", "SHA256", "Ptr", 0, "UInt", 0)
    out := Buffer(32)
    DllCall("bcrypt\BCryptHash", "Ptr", alg, "Ptr", 0, "UInt", 0, "Ptr", buf, "UInt", n, "Ptr", out, "UInt", 32)
    hex := ""
    Loop 32
        hex .= Format("{:02X}", NumGet(out, A_Index - 1, "UChar"))
    return hex
}

MachineId() {
    SetRegView 64                               ; MachineGuid есть только в 64-битной ветке реестра
    try id := RegRead("HKLM\SOFTWARE\Microsoft\Cryptography", "MachineGuid")
    catch
        id := A_ComputerName
    SetRegView "Default"
    return StrLower(id)
}

; ключ: "PM-" + base64url(4 байта номера + 64 байта подписи ECDSA P-256 от "pomimakro-key|<номер hex>")
KeyNorm(k) => RegExReplace(RegExReplace(k, "\s"), "i)^PM-")
KeyFmt(k) => "PM-" KeyNorm(k)
KeyOk(k) {
    raw := B64UrlDecode(KeyNorm(k))
    if (!raw || raw.Size != 68)
        return false
    id := ""
    Loop 4
        id .= Format("{:02X}", NumGet(raw, A_Index - 1, "UChar"))
    sig := Buffer(64)
    DllCall("RtlMoveMemory", "Ptr", sig, "Ptr", raw.Ptr + 4, "UPtr", 64)
    return EcdsaVerify("pomimakro-key|" id, sig)
}
; ключ из того, что вставили: если вставили несколько раз подряд или с лишним текстом - берём первый верный
FindKey(s) {
    s := RegExReplace(s, "\s")
    if KeyOk(s)
        return KeyFmt(s)
    p := 0
    while (p := InStr(s, "PM-", false, p + 1))
        if KeyOk(k := SubStr(s, p, 94))
            return KeyFmt(k)
    return ""
}
KeyId(k) {                                     ; номер ключа (первые 4 байта) - для отзыва и «О pomimakro»
    raw := B64UrlDecode(KeyNorm(k)), id := ""
    if (raw && raw.Size >= 4)
        Loop 4
            id .= Format("{:02X}", NumGet(raw, A_Index - 1, "UChar"))
    return id
}
ActCode(k) => SubStr(Sha256Hex("pomimakro-act|" KeyNorm(k) "|" MachineId()), 1, 16)   ; привязка к этому ПК

HexToBuf(hex) {
    buf := Buffer(StrLen(hex) // 2)
    Loop buf.Size
        NumPut("UChar", Integer("0x" SubStr(hex, 2 * A_Index - 1, 2)), buf, A_Index - 1)
    return buf
}

; base64url без "=" -> Buffer (0 - если это не base64)
B64UrlDecode(s) {
    if (s = "" || RegExMatch(s, "[^A-Za-z0-9_-]"))
        return 0
    s := StrReplace(StrReplace(s, "-", "+"), "_", "/")
    while Mod(StrLen(s), 4)
        s .= "="
    n := 0
    if !DllCall("crypt32\CryptStringToBinaryW", "Str", s, "UInt", 0, "UInt", 1, "Ptr", 0, "UInt*", &n, "Ptr", 0, "Ptr", 0)
        return 0
    buf := Buffer(n)
    if !DllCall("crypt32\CryptStringToBinaryW", "Str", s, "UInt", 0, "UInt", 1, "Ptr", buf, "UInt*", &n, "Ptr", 0, "Ptr", 0)
        return 0
    return buf
}

; проверка подписи открытым ключом PUB_KEY (BCRYPT_ECCPUBLIC_BLOB)
EcdsaVerify(msg, sig) {
    static alg := 0, key := 0
    if !alg {
        DllCall("bcrypt\BCryptOpenAlgorithmProvider", "Ptr*", &alg, "WStr", "ECDSA_P256", "Ptr", 0, "UInt", 0)
        blob := HexToBuf(PUB_KEY)
        DllCall("bcrypt\BCryptImportKeyPair", "Ptr", alg, "Ptr", 0, "WStr", "ECCPUBLICBLOB", "Ptr*", &key
            , "Ptr", blob, "UInt", blob.Size, "UInt", 0)
    }
    if !key
        return false
    hash := HexToBuf(Sha256Hex(msg))
    return DllCall("bcrypt\BCryptVerifySignature", "Ptr", key, "Ptr", 0, "Ptr", hash, "UInt", 32
        , "Ptr", sig, "UInt", sig.Size, "UInt", 0, "UInt") = 0
}

CheckAccess() {
    global LIC, LIC_ID
    guest := false
    for a in A_Args
        if (a = "--as-guest")                   ; проверить окно ключа на своём ПК
            guest := true
    ; автор - только в своей рабочей папке (рядом лежит файл .owner, его нет ни в обновлениях, ни в установщике).
    ; Скачанная/установленная копия даже на ПК автора спрашивает ключ, как у всех.
    if (!guest && OwnerPrint() == OWNER_PC && FileExist(A_ScriptDir "\.owner")) {
        LIC := "owner"
        return
    }
    k := IniRead(INI, "Access", "Key", ""), act := IniRead(INI, "Access", "Act", "")
    if (k != "" && KeyOk(k) && act == ActCode(k) && !KeyBanned(KeyId(k))) {
        LIC := "key", LIC_ID := KeyId(k)
        return
    }
    AskKey()
}

; отозванные ключи, о которых этот ПК уже знает (реестр) - такой ключ не примется и без интернета
KeyBanned(id) {
    s := ""
    try s := RegRead("HKCU\Software\pomimakro", "Revoked")
    return (id != "" && InStr("," s ",", "," id ","))
}
BanKey(id) {
    if (id = "" || KeyBanned(id))
        return
    s := ""
    try s := RegRead("HKCU\Software\pomimakro", "Revoked")
    try RegWrite Trim(s "," id, ","), "REG_SZ", "HKCU\Software\pomimakro", "Revoked"
}

; сколько пробных запусков осталось на этом ПК
TrialLeft() {
    used := 0
    try used := RegRead("HKCU\Software\pomimakro", "TrialUsed")
    return Max(0, TRIAL_RUNS - (IsInteger(used) ? Integer(used) : 0))
}

; Окно входа. mode: "" - первый запуск (можно попробовать бесплатно), "expired" - пробное время вышло,
; "upgrade" - ввести ключ посреди пробы (закрыл - пробуешь дальше). Без ключа (кроме upgrade) закрыть = выход.
AskKey(mode := "") {
    static brush := 0, closer := 0
    if closer                                    ; окно ключа уже открыто - второе не нужно
        closer()
    if !brush
        brush := DllCall("gdi32\CreateSolidBrush", "UInt", 0x351D25, "Ptr")    ; 251D35 (в BGR)
    W := 320
    try TraySetIcon(A_ScriptDir "\pomimakro.ico", , true)   ; до Gui - тогда и у окна входа своя иконка
    kg := Gui("-MinimizeBox -MaximizeBox +AlwaysOnTop", "PomiTrap — вход")
    kg.BackColor := "15111D"                     ; в тон тёмной панели
    try DllCall("dwmapi\DwmSetWindowAttribute", "Ptr", kg.Hwnd, "UInt", 20, "Int*", 1, "UInt", 4)   ; тёмный заголовок окна
    kg.MarginX := 24, kg.MarginY := 20
    av := 0
    if FileExist(A_ScriptDir "\pomimakro.ico")
        try av := kg.AddPicture("x" (24 + (W - 76) // 2) " w76 h76", A_ScriptDir "\pomimakro.ico")
    kg.SetFont("s20 bold cF4F1FA", "Segoe UI")
    kg.AddText("xm w" W " Center y+8", "PomiTrap")
    kg.SetFont("s9 norm c9C93B0")
    kg.AddText("xm w" W " Center y+0", "комбо скиллов · спам клавиш · автокликер")
    kg.SetFont("s11 bold cC4B5FD")
    kg.AddText("xm w" W " y+20", (mode = "expired") ? "Пробные " TRIAL_MIN " минут закончились" : "Ключ доступа")
    kg.SetFont("s9 norm cB3ABC6")
    kg.AddText("xm w" W " y+4", (mode = "expired")
        ? "Вставь ключ, чтобы пользоваться дальше. Твои бинды и настройки сохранены."
        : "Вводится один раз на этом компьютере. Ключ длинный, начинается с PM- — вставь его целиком (Ctrl+V).")
    fr := kg.AddText("xm w" W " h40 y+12 +0x4000000 Background251D35")   ; не layered: иначе рамка рисуется поверх поля и вставленный ключ не видно
    kg.SetFont("s10 norm cF4F1FA", "Consolas")
    ed := kg.AddEdit("xp+12 yp+11 w" (W - 24) " h20 -E0x200 r1 Limit2000")
    ed.OnEvent("Change", EdFix)
    kg.SetFont("s9 norm cFF8A8D", "Segoe UI")
    err := kg.AddText("xm w" W " y+14 h16", "")
    kg.SetFont("s11 bold cFFFFFF")
    btn := kg.AddText("xm w" W " h42 y+4 Center 0x200 +E0x80000 Background8B5CF6", "Войти")
    btn.OnEvent("Click", Submit)
    rounded := [[fr, 12], [btn, 14]]
    if (mode = "") {
        left := TrialLeft()
        kg.SetFont("s10 norm " (left ? "cC4B5FD" : "c6E6680"))
        tr := kg.AddText("xm w" W " h38 y+8 Center 0x200 +E0x80000 Background251D35"
            , left ? "Попробовать бесплатно · " TRIAL_MIN " мин  (осталось " left ")" : "Пробные запуски закончились")
        if left
            tr.OnEvent("Click", StartTrial)
        rounded.Push([tr, 14])
    }
    if (BUY_URL != "") {
        kg.SetFont("s10 bold cF0ABFC")
        kg.AddText("xm w" W " y+14 Center", "Купить ключ — " BUY_PRICE "  →").OnEvent("Click", (*) => Run(BUY_URL))
    }
    kg.SetFont("s8 norm c6E6680")
    kg.AddText("xm w" W " y+14 Center", "ключ привязывается к этому компьютеру")
    kg.AddButton("x-300 y-300 w10 h10 Default", "ok").OnEvent("Click", Submit)    ; Enter = «Войти»
    kg.OnEvent("Close", Quit)
    kg.OnEvent("Escape", Quit)
    OnMessage(0x133, EdColor)                    ; тёмное поле ввода
    closer := Done
    kg.Show()
    if av
        RoundCtl(av, 76)                         ; аватарка - кружком
    for r in rounded {
        DllCall("user32\SetLayeredWindowAttributes", "Ptr", r[1].Hwnd, "UInt", 0, "UChar", 255, "UInt", 2)
        RoundCtl(r[1], r[2])
    }
    ed.Focus()
    WinWaitClose("ahk_id " kg.Hwnd)              ; дальше скрипт идёт только с верным ключом (или в пробе)

    EdColor(wParam, lParam, *) {
        if (lParam != ed.Hwnd)
            return
        DllCall("gdi32\SetTextColor", "Ptr", wParam, "UInt", 0xFAF1F4)
        DllCall("gdi32\SetBkColor", "Ptr", wParam, "UInt", 0x351D25)
        return brush
    }
    EdFix(*) {                                   ; вставили ключ поверх старого - оставляем только его
        if (StrLen(ed.Value) > 94 && (k := FindKey(ed.Value)) != "") {
            ed.Value := k
            SendMessage(0xB1, 94, 94, ed)        ; курсор в конец
        }
        err.Value := ""
    }
    Submit(*) {
        global LIC, LIC_ID, TRIAL
        if ((k := FindKey(ed.Value)) != "")
            ed.Value := k
        if (KeyOk(ed.Value) && KeyBanned(KeyId(ed.Value))) {
            err.Value := "Этот ключ отозван — напиши продавцу за новым"
            ed.Focus()
        } else if KeyOk(ed.Value) {
            try {
                IniWrite KeyFmt(ed.Value), INI, "Access", "Key"
                IniWrite ActCode(ed.Value), INI, "Access", "Act"
            } catch {    ; папка только для чтения (Program Files и т.п.)
                MsgBox "Ключ верный, но запомнить его не получилось: в папку макроса нельзя записывать.`n"
                    . "Перенеси папку PomiTrap, например, на рабочий стол - иначе ключ спросит при каждом запуске."
                    , "PomiTrap", "Icon! Owner" kg.Hwnd
            }
            LIC := "key", LIC_ID := KeyId(ed.Value), TRIAL := false
            Done()
        } else {
            err.Value := "Неверный ключ — проверь, что скопирован целиком"
            ed.Focus()
        }
    }
    StartTrial(*) {
        global LIC, TRIAL, TRIAL_END
        try RegWrite TRIAL_RUNS - TrialLeft() + 1, "REG_DWORD", "HKCU\Software\pomimakro", "TrialUsed"
        LIC := "trial", TRIAL := true, TRIAL_END := A_TickCount + TRIAL_MIN * 60000
        Done()
    }
    Quit(*) {
        if (mode = "upgrade")
            return Done()
        ExitApp
    }
    Done() {
        closer := 0
        OnMessage(0x133, EdColor, 0)
        kg.Destroy()
    }
}
global capturing := ""                             ; хоткеи мыши смотрят на неё уже сейчас, пока открыто окно ключа
CheckAccess()

; бинды по умолчанию. Клавиши хранятся скан-кодами (scXXX) - работают на любой раскладке.
; Мышь: XButton2 = передняя боковушка, XButton1 = задняя, MButton = колёсико. "" = не назначено.
; *n - как показывать клавишу на панели.
global DEFAULTS := Map(
    "m1t", "XButton2", "m1tn", "",
    "m1a", "sc02C",    "m1an", "Z",
    "m1b", "sc02D",    "m1bn", "X",
    "m2t", "XButton1", "m2tn", "",
    "m2a", "sc02D",    "m2an", "X",
    "m2b", "sc02C",    "m2bn", "Z",
    "m3t", "",         "m3tn", "",
    "m3a", "sc02E",    "m3an", "C",
    "m3b", "sc02F",    "m3bn", "V",
    "st",  "sc00F",    "stn",  "Tab",
    "ht",  "sc041",    "htn",  "F7",         ; спрятать/показать панель
    "xt",  "sc042",    "xtn",  "F8",         ; закрыть всё
    "mt",  "sc03E",    "mtn",  "F4",         ; вкл/выкл весь макрос (большая кнопка вверху панели)
    "rt",  "sc043",    "rtn",  "F9",         ; запись экрана: начать / остановить
    "pt",  "",         "ptn",  "",           ; сменить профиль биндов (1 -> 2 -> 3 -> 1)
    "sk",  "sc013",    "skn",  "R",
    "m1h", "30", "m2h", "30", "m3h", "30",   ; комбо: держать 1-й скилл, мс (у каждого бинда своё)
    "sps", "50",                         ; спам: нажатий в секунду
    "sx",  "5",                          ; спам сам выключается через столько секунд (0 = не выключать)
    "sm",  "toggle",                     ; спам: toggle - нажал вкл, нажал выкл; hold - спамит, пока держишь
    "ct",  "MButton",  "ctn",  "",       ; автокликер: кнопка запуска
    "cb",  "RButton",                    ; чем кликать: RButton (ПКМ) / LButton (ЛКМ)
    "cps", "120",                        ; кликов в секунду
    "cm",  "hold")                       ; hold - кликает, пока держишь; toggle - нажал вкл, нажал выкл
global MOUSE_NAMES := Map("XButton2", "Передняя боковушка", "XButton1", "Задняя боковушка", "MButton", "Колёсико")
global TRIGGERS := ["m1t", "m2t", "m3t", "st", "ct", "ht", "xt", "mt", "pt", "rt"]
; общие для всех профилей (остальные бинды у каждого профиля свои)
global PROF_GLOBAL := ["mt", "mtn", "ht", "htn", "xt", "xtn", "pt", "ptn", "rt", "rtn"]
global MOUSE_SHORT := Map("XButton2", "перед. бок.", "XButton1", "задн. бок.", "MButton", "колёсико")   ; для подписей на кнопках

global B := Map()
for k, v in DEFAULTS
    B[k] := IniRead(INI, "Binds", k, v)
FixB()
if (IniRead(INI, "Binds", "rt", "-") = "-")            ; F9 у человека уже занята своим биндом - запись остаётся без клавиши
    for t in TRIGGERS
        if (t != "rt" && B[t] = B["rt"])
            B["rt"] := "", B["rtn"] := ""
; кривые значения (правили ini руками, старый профиль) - на значения по умолчанию
FixB() {
if (B["cb"] != "LButton" && B["cb"] != "RButton")
    B["cb"] := "RButton"
if (B["cm"] != "hold" && B["cm"] != "toggle")
    B["cm"] := "hold"
if !InList(CPS_LIST, B["cps"])
    B["cps"] := "120"
if !InList(SPS_LIST, B["sps"])
    B["sps"] := "50"
Loop COMBOS
    if !InList(XH_LIST, B["m" A_Index "h"])
        B["m" A_Index "h"] := "30"
if !InList(SX_LIST, B["sx"])
    B["sx"] := "5"
if (B["sm"] != "hold" && B["sm"] != "toggle")
    B["sm"] := "toggle"
}

; отключённые строки (третья кнопка "Отключить" на панели): их кнопка запуска не перехватывается вообще,
; клавиша работает как обычно. m1..m3 - комбо, s - спам, c - автоклик. Хранится в macros.ini, [Off].
global OFF := Map()
Loop COMBOS
    OFF["m" A_Index] := (IniRead(INI, "Off", "m" A_Index, 0) = "1")
for r in ["s", "c"]
    OFF[r] := (IniRead(INI, "Off", r, 0) = "1")

; большая кнопка вверху панели: выключено - ни одна строка не срабатывает (кроме спрятать/закрыть/самой кнопки)
global MASTER := (IniRead(INI, "Main", "Master", 1) != "0")
; профили биндов 1-3: у каждого свои комбо/спам/автоклик (сохраняются в [Profile1..3], рабочий - в [Binds])
global PROF := IniInt("Main", "Profile", 1)
; только в Roblox: строки срабатывают, только когда активно окно Roblox; спам/автоклик встают, если ушёл из игры
global ONLY_RB := (IniRead(INI, "Main", "OnlyRoblox", 0) = "1")
global SOUNDS := (IniRead(INI, "Main", "Sounds", 1) != "0")   ; тихие звуки вкл/выкл
global rowHk := Map()                                          ; хоткеи строк (для "только в Roblox")
; для вкладки "Монитор": сколько всего нажато за сеанс и по секундам за последнюю минуту
global statSpam := 0, statClick := 0, statCombo := []
Loop COMBOS
    statCombo.Push(0)

InList(arr, val) {
    for v in arr
        if (v = val)
            return true
    return false
}

if (PROF < 1 || PROF > 3)
    PROF := 1
global SND_COMBO := (IniRead(INI, "Main", "SoundCombo", 1) != "0")   ; щелчок на каждое комбо (боковушки)
global SND_VOLS := [10, 25, 50, 75, 100]
global SND_VOL := IniInt("Main", "SoundVol", 50)                ; громкость звуков, % (только у макроса, не всей Windows)
if !InList(SND_VOLS, SND_VOL)
    SND_VOL := 50
global TOASTS := (IniRead(INI, "Main", "Toasts", 1) != "0")     ; плашки вверху экрана вместо подсказки у курсора
; пауза в чате: в Roblox нажал "/" - строки молчат (иначе Tab/комбо срабатывают посреди текста), Enter/Esc/клик - снова
global CHATP := (IniRead(INI, "Main", "ChatPause", 1) != "0"), inChat := false
; анти-АФК: Roblox кикает через 20 мин без движения - после AFK_SEC секунд простоя макрос прыгает (пробел)
global AFK := (IniRead(INI, "Main", "AntiAfk", 0) = "1"), afkLast := 0, afkCount := 0
global AFK_SEC := IniInt("Main", "AfkSec", 900)                ; скрытая настройка (для проверки), по умолчанию 15 мин
global RB_EXE := IniRead(INI, "Main", "RbExe", "RobloxPlayerBeta.exe")   ; скрытая настройка (для проверки на другом окне)
global STARTUP_LNK := A_Startup "\pomimakro.lnk"
RenameLinks()                                     ; v48: макрос теперь называется PomiTrap - ярлыки тоже
RenameLinks() {                                   ; папка, exe и автозапуск - прежние (pomimakro), меняются только имена ярлыков
    ours(f) {
        try {
            FileGetShortcut f, &tg
            return InStr(tg, A_ScriptDir "\") = 1
        }
        return false
    }
    sm := A_Programs "\pomimakro"
    if (FileExist(A_Desktop "\pomimakro.lnk") && !FileExist(A_Desktop "\PomiTrap.lnk") && ours(A_Desktop "\pomimakro.lnk"))
        try FileMove A_Desktop "\pomimakro.lnk", A_Desktop "\PomiTrap.lnk"
    if (DirExist(sm) && !DirExist(A_Programs "\PomiTrap") && ours(sm "\pomimakro.lnk")) {
        try FileMove sm "\pomimakro.lnk", sm "\PomiTrap.lnk"
        try FileMove sm "\Удалить pomimakro.lnk", sm "\Удалить PomiTrap.lnk"
        try DirMove sm, A_Programs "\PomiTrap"
    }
    ; ава на ярлыках: Windows запоминает картинку по пути к файлу и после смены pomimakro.ico показывает старую.
    ; Поэтому у ярлыков - копия под другим именем (PomiTrap.ico); сменили аву - копия обновится, ярлыки перерисуются.
    src := A_ScriptDir "\pomimakro.ico", ico := A_ScriptDir "\PomiTrap.ico", fresh := false
    try if (FileExist(src) && (!FileExist(ico) || FileMd5(ico) != FileMd5(src))) {
        FileCopy src, ico, 1
        fresh := true
    }
    if !FileExist(ico)
        return
    for lk in [A_Desktop "\PomiTrap.lnk", A_Programs "\PomiTrap\PomiTrap.lnk", A_Programs "\PomiTrap\Удалить PomiTrap.lnk"]
        try if FileExist(lk) {
            FileGetShortcut lk, &tg, &wd, &args, &desc, &icf
            if (InStr(tg, A_ScriptDir "\") = 1 && (fresh || icf != ico)) {
                FileDelete lk                      ; заново - иначе проводник держит старую картинку
                FileCreateShortcut tg, lk, wd, args, desc, ico
                fresh := true
            }
        }
    if fresh
        DllCall("shell32\SHChangeNotify", "Int", 0x08000000, "UInt", 0, "Ptr", 0, "Ptr", 0)   ; проводнику: перерисуй значки
}
global PROF_NAMES := []                                          ; названия профилей (ПКМ по профилю - переименовать)
Loop 3
    PROF_NAMES.Push(IniRead(INI, "Main", "ProfName" A_Index, "Профиль " A_Index))
; статистика за всё время (в [Stats], дописывается раз в минуту и при выходе)
global ALL0 := Map()
for k in ["Spam", "Click", "Combo", "Sec"]
    ALL0[k] := IniInt("Stats", k, 0)
; «Сегодня» на «Главной» (15 дек): база - итоги на начало дня, TD_RB - секунд с запущенным Roblox за день ([Today] в ini)
global TD_DATE := IniRead(INI, "Today", "Date", ""), TD_B := Map(), TD_RB := IniInt("Today", "Rb", 0)
for k in ["Spam", "Click", "Combo"]
    TD_B[k] := IniInt("Today", "B" k, ALL0[k])
if (TD_DATE != A_YYYY A_MM A_DD)
    TodayReset(ALL0)
global SCALES := [100, 125, 150, 175, 200]
; число из macros.ini; если там мусор (правили руками) - значение по умолчанию, а не ошибка при запуске
IniInt(sec, key, def) {
    v := IniRead(INI, sec, key, def)
    return IsInteger(v) ? Integer(v) : def
}
global SCALE := IniInt("Main", "Scale", 100)
if (SCALE < 50 || SCALE > 300)       ; кнопки дают 100-200, растягиванием окна - любой от 50 до 300
    SCALE := 100
global S := SCALE / 100
P(n) => Round(n * S)                 ; размер с учётом масштаба панели
FS(n) => "s" Round(n * S)            ; размер шрифта с учётом масштаба

global tapKey := "", tapUntil := 0
global spamming := false, spamStopAt := 0
global held     := false
global clicking := false, clickHeld := false
global workerOn := false
global clickDownNow := ""            ; кнопка мыши, которую автоклик сейчас держит нажатой ("" - никакую)
global capturing := ""               ; какую клавишу сейчас назначаем в настройках ("" = никакую)
global ih := 0
global regKeys := []

try TraySetIcon(A_ScriptDir "\pomimakro.ico", , true)   ; девочка с ушками (до 2 дек - котик, копия macros-icon.ico.bak-cat); true - чтобы иконка не менялась при паузе хоткеев

SendMode "Input"
A_MaxHotkeysPerInterval := 1000       ; зажатая клавиша + клики за 2 с набирали 70 - AHK показывал окно посреди боя
SetKeyDelay -1, -1
SetMouseDelay -1          ; без этого AHK может вставлять по 10 мс на каждый клик
ProcessSetPriority "High"
DllCall("winmm\timeBeginPeriod", "UInt", 1)   ; точность Sleep до 1 мс

; Высокоточный таймер для автоклика: обычный Sleep в Windows 11 растягивается до ~15 мс,
; когда игра перекрывает всё остальное, и вместо 120 CPS выходит ~30.
global hiresTimer := DllCall("CreateWaitableTimerExW", "Ptr", 0, "Ptr", 0
    , "UInt", 0x2, "UInt", 0x1F0003, "Ptr")   ; HIGH_RESOLUTION, TIMER_ALL_ACCESS
; у комбо свой таймер: с общим комбо, влезшее в цикл спама между "завести таймер" и "ждать",
; забирало его сигнал - и цикл ждал вечно, весь скрипт зависал (спам вставал, хоткеи не работали)
global comboTimer := DllCall("CreateWaitableTimerExW", "Ptr", 0, "Ptr", 0
    , "UInt", 0x2, "UInt", 0x1F0003, "Ptr")
global qpf := 0
DllCall("QueryPerformanceFrequency", "Int64*", &qpf)

OnExit Cleanup

Cleanup(*) {
    global spamming := false, clicking := false
    if (B["sk"] != "")
        try Send "{Blind}{" B["sk"] " up}"
    if clickDownNow                        ; выходим посреди клика - отпустить кнопку мыши
        try Send "{Blind}{" clickDownNow " up}"
    for k in [comboFirst, tapDownKey]      ; выходим посреди комбо - отпустить скилл
        if (k != "")
            try Send "{Blind}{" k " up}"
    DllCall("winmm\timeEndPeriod", "UInt", 1)
    try SaveStats()
    try SpStop()                           ; невидимый плеер Spotify закрывается вместе с PomiTrap
    try RecBye()                           ; идёт запись - помощник сам допишет файл и закроется
    try FpsStop()                          ; PresentMon для FPS на «Главной»
    for tm in [hiresTimer, comboTimer]
        if tm
            DllCall("CloseHandle", "Ptr", tm)
}

KeyLabel(code, name) => (code = "") ? "нет" : MOUSE_NAMES.Has(code) ? MOUSE_NAMES[code] : name
SlotLabel(slot) => KeyLabel(B[slot], B[slot "n"])
TrigLabel(slot) => (B[slot] = "") ? "Не назначено" : SlotLabel(slot)
HkName(code) => (MOUSE_NAMES.Has(code) ? "*" : "$*") code
IsTrigger(slot) => InList(TRIGGERS, slot)
ClickName() => (B["cb"] = "LButton") ? "ЛКМ" : "ПКМ"

; ---------- комбо: два скилла подряд ----------
; Роблокс-игра не берёт два скилла разом: пока кастуется первый, нажатие второго теряется.
; Поэтому жмём первый, а потом короткое время тыкаем второй - он сработает, как только игра позволит.
; Без Sleep: пока поток "спит", общий цикл спама/автоклика стоит (в AHK прерванный поток ждёт),
; и во время комбо автоклик проседал почти вдвое. Поэтому отпускания - короткими таймерами.
; {Blind} - как у спама: иначе зажатый Shift на миг отпускается и жмётся снова (в Roblox это шифтлок).
; Удержание 1-го скилла (10...70 мс) должно быть точным, а таймеры AHK шагают по ~15 мс
; (10, 20 и 30 мс выходили одинаково ~31). Поэтому таймер будит FirstUp чуть раньше,
; а остаток до firstUpAt докручивается высокоточным WaitUntil (поток стоит максимум ~35 мс).
global comboFirst := "", tapDownKey := "", firstUpAt := 0
PressCombo(first, second, row, hold) {
    global tapKey, comboFirst, firstUpAt
    Fx(row)                              ; карточка комбо на панели вспыхивает
    OV.breq := A_TickCount               ; и в игре у курсора - вспышка, фигурка подпрыгивает (рисует OvTick, комбо не ждёт)
    statCombo[Integer(SubStr(row, 2))] += 1
    TipLater("Комбо " SubStr(row, 2) ": " B[row "an"] " + " B[row "bn"], "combo")   ; плашка - потом, комбо не ждёт
    if SND_COMBO
        SetTimer(() => Snd("combo"), -1)              ; щелчок - тоже потом, тайминг комбо не трогает
    ; Critical - после вспышки. Иначе второе комбо, нажатое через пару мс,
    ; влезало посреди ожидания первого: потом первое отпускало "пустую" клавишу и второй скилл
    ; прожимался вдвое меньше (проверено: 15 нажатий вместо 33). Теперь второе ждёт максимум ~35 мс.
    Critical
    SetTimer TapSecond, 0                ; прошлое комбо ещё тыкало свой второй скилл - хватит
    SetTimer FirstUp, 0
    if (comboFirst != "")
        Send "{Blind}{" comboFirst " up}"
    TapUp()
    Send "{Blind}{" first " down}"
    firstUpAt := Now() + hold
    comboFirst := first, tapKey := second
    if (hold <= 35)
        FirstUp()                         ; короткое - ждём прямо здесь: даже SetTimer -1 срабатывает через ~30 мс
    else
        SetTimer FirstUp, -(hold - 35)    ; длинное - таймер будит заранее, остаток точно в FirstUp
}

FirstUp() {
    global comboFirst, tapUntil
    Critical                                  ; см. PressCombo: ожидание не должно прерываться другим комбо
    if (comboFirst = "")
        return
    WaitUntil(firstUpAt, true, comboTimer)
    Send "{Blind}{" comboFirst " up}"
    comboFirst := ""
    tapUntil := A_TickCount + Z_TRY
    SetTimer TapSecond, Z_EVERY
}

; клавиша на клавиатуре, если её держать, повторяет нажатия - комбо жмём только на первое,
; следующее - после отпускания (ComboUp). Боковушки мыши не повторяют.
global comboHeld := Map()
ComboFire(i, *) {
    if (comboHeld.Get(i, false) || B["m" i "a"] = "" || B["m" i "b"] = "")   ; скилл не назначен (правили ini) - не жмём пустое
        return
    if !MOUSE_NAMES.Has(B["m" i "t"])
        comboHeld[i] := true
    PressCombo(B["m" i "a"], B["m" i "b"], "m" i, B["m" i "h"])
}
ComboUp(i, *) => comboHeld[i] := false

TapSecond() {
    global tapDownKey
    Critical                                      ; иначе комбо, влезшее между down и записью tapDownKey, оставляло скилл зажатым
    if (A_TickCount > tapUntil || (ONLY_RB && !RbOk())) {   ; ушёл из Roblox - второй скилл не должен печататься в другом окне
        SetTimer TapSecond, 0
        return
    }
    TapUp()
    Send "{Blind}{" tapKey " down}"
    tapDownKey := tapKey
    SetTimer TapUp, -15
}

TapUp() {
    global tapDownKey
    wasC := A_IsCritical                          ; зовут и из других потоков (StopCombos) - Critical им не оставляем:
    Critical                                      ; иначе, например, окно ключа после пробы не закрывалось
    if (tapDownKey != "") {
        Send "{Blind}{" tapDownKey " up}"
        tapDownKey := ""
    }
    if !wasC
        Critical "Off"
}

; остановить идущее комбо (строку отключили, сбросили бинды): раньше второй скилл ещё 1,5 с тыкался сам
StopCombos() {
    global comboFirst
    SetTimer FirstUp, 0
    SetTimer TapSecond, 0
    if (comboFirst != "")
        Send "{Blind}{" comboFirst " up}"
    comboFirst := ""
    TapUp()
}

; ---------- общий цикл для спама и автоклика ----------
; Один цикл на оба: в AHK два одновременных цикла не крутятся (новый замораживает старый),
; поэтому спам и клики идут по расписанию в одном цикле.
Now() {
    c := 0
    DllCall("QueryPerformanceCounter", "Int64*", &c)
    return c * 1000.0 / qpf
}

; ждём до момента t (мс). precise - для автоклика: таймером почти до цели, остаток докручиваем в цикле.
; tm - чей таймер (у цикла спама/клика и у комбо свои). Ждём не вечно, а чуть дольше нужного:
; если сигнал таймера кто-то всё же заберёт, скрипт не зависнет, а просто дождётся по времени.
WaitUntil(t, precise, tm := "") {
    if (tm = "")                          ; по умолчанию - таймер цикла спама/клика
        tm := hiresTimer
    left := t - Now()
    if (left > (precise ? 1.0 : 0.2) && tm) {
        due := -Integer((precise ? left - 0.5 : left) * 10000)   ; относительное время, шаг 100 нс
        DllCall("SetWaitableTimer", "Ptr", tm, "Int64*", due, "Int", 0
            , "Ptr", 0, "Ptr", 0, "Int", 0)
        DllCall("WaitForSingleObject", "Ptr", tm, "UInt", Ceil(left) + 5)
    } else if (!tm && left > 0) {
        Sleep 1
    }
    if precise
        while (Now() < t)
            continue
}

; Цикл крутится в своём потоке-таймере, а не в потоке хоткея или кнопки, которая его запустила:
; иначе эта кнопка панели (или клавиша) была бы "занята", пока идёт цикл, и её нажатия терялись.
StartWorker() {
    if !workerOn         ; цикл уже крутится - он сам подхватит новый флаг
        SetTimer Worker, -1
}

Worker() {
    global workerOn, clickDownNow, statSpam, statClick
    if workerOn
        return
    workerOn := true
    nextSpam := 0, nextClick := 0, upAt := 0, btn := "", wasClicking := false, nextGuard := 0
    while (spamming || clicking || upAt) {
        t := Now()
        if (ONLY_RB && A_TickCount >= nextGuard) {   ; ушёл из Roblox - спам и автоклик встают
            nextGuard := A_TickCount + 150
            if ((spamming || clicking) && !RbOk()) {
                StopSpam()
                StopClick()
                Tip("Ушёл из Roblox — остановил", "warn")
            }
        }
        if spamming {
            ; прошло время из настроек - выключаем сами. Но не в режиме "держать", пока кнопку держат:
            ; раньше спам обрывался через 5 с, хотя Tab ещё зажат
            if (spamStopAt && A_TickCount >= spamStopAt && !(held && B["sm"] = "hold")) {
                StopSpam()
            } else if (t >= nextSpam) {
                if (KEYDOWN > 0) {
                    Send "{Blind}{" B["sk"] " down}"
                    Sleep KEYDOWN
                    Send "{Blind}{" B["sk"] " up}"
                } else {
                    Send "{Blind}{" B["sk"] "}"
                }
                statSpam += 1                     ; для вкладки "Монитор"
                nextSpam := t + 1000.0 / B["sps"]
            }
        }
        if (clicking && !wasClicking)     ; только что включили - первый клик сразу
            nextClick := t
        wasClicking := clicking
        if upAt {
            if (t >= upAt || !clicking) {   ; держим кнопку полинтервала, чтобы игра засчитала
                Send "{Blind}{" btn " up}"
                upAt := 0, clickDownNow := ""
            }
        } else if (clicking && t >= nextClick) {
            iv := 1000.0 / B["cps"], overW := 0
            try MouseGetPos , , &overW
            if (overW = g.Hwnd) {           ; над самой панелью не кликаем: ПКМ стирал бинды, ЛКМ жал кнопки
                nextClick := t + iv
            } else {
                btn := B["cb"]
                clickDownNow := btn
                Send "{Blind}{" btn " down}"
                statClick += 1
                upAt := t + iv / 2
                nextClick += iv
                if (t - nextClick > 50)     ; не догонять после лагов
                    nextClick := t + iv
            }
        }
        Sleep -1                            ; даём сработать хоткеям
        wake := t + 5
        if spamming
            wake := Min(wake, nextSpam)
        if upAt
            wake := Min(wake, upAt)
        else if clicking
            wake := Min(wake, nextClick)
        WaitUntil(wake, clicking || upAt)
    }
    workerOn := false
    if (spamming || clicking)               ; включили ровно в момент выхода из цикла - запускаемся снова
        SetTimer Worker, -1
}

; ---------- спам клавиши ----------
StartSpam() {
    global spamming, spamStopAt
    if (spamming || OFF["s"] || B["sk"] = "")    ; клавиша спама не назначена - слать нечего
        return
    if OUTDATED
        return Tip("Сначала обнови PomiTrap", "warn")
    if !MASTER                                    ; весь макрос выключен большой кнопкой
        return Tip("Трап выключен")
    spamming := true
    spamStopAt := B["sx"] ? A_TickCount + B["sx"] * 1000 : 0   ; 0 = не выключать самим
    UpdateUI()
    if (B["sm"] = "toggle")
        TipLater("Спам " B["skn"] ": ВКЛ", "spam"), Snd("on")
    else
        TipLater("Спам " B["skn"], "spam")
    StartWorker()
}

StopSpam() {
    global spamming
    if !spamming
        return
    spamming := false
    if (B["sk"] != "")
        Send "{Blind}{" B["sk"] " up}"
    UpdateUI()
    if (B["sm"] = "toggle")
        Tip("Спам " B["skn"] ": выкл", "off"), Snd("off")
}

SpamDown(*) {
    global held
    if held
        return
    held := true
    if (B["sm"] = "hold" || !spamming)
        StartSpam()
    else
        StopSpam()
}

SpamUp(*) {
    global held := false
    if (B["sm"] = "hold")
        StopSpam()
}

; перед окнами Windows (выбор файла, ввод имени): под ними цикл спама и автоклика стоит
WorkStop() {
    StopSpam(), StopClick(), StopCombos()
}
KeyPhys(code, def := false) {                      ; зажата ли; у редких клавиш кода в раскладке нет - GetKeyState с ними падает
    try return GetKeyState(code, "P")
    return def
}
; автоповтор зажатой клавиши? Раньше смотрели на паузу 350 мс, а Windows начинает повторять через 500 - F4 срабатывала дважды
KeyRepeat(slot) {
    static dn := Map()
    code := B[slot]
    if (code = "" || MOUSE_NAMES.Has(code))
        return false
    nm := B.Get(slot "n", "")                     ; цифровой блок: по скан-коду AHK видит Home вместо Numpad7 - смотрим и по имени
    rep := dn.Has(code), dn[code] := A_TickCount
    if rep
        return true
    SetTimer Chk, 30
    return false
    Chk() {
        if (KeyPhys(code, A_TickCount - dn[code] < 700) || (nm != "" && KeyPhys(nm)))
            return
        dn.Delete(code)
        SetTimer Chk, 0
    }
}

; ---------- автокликер ----------
StartClick() {
    global clicking
    if (clicking || OFF["c"])
        return
    if OUTDATED
        return Tip("Сначала обнови PomiTrap", "warn")
    if !MASTER
        return Tip("Трап выключен")
    clicking := true
    UpdateUI()
    if (B["cm"] = "toggle")
        TipLater("Автоклик: ВКЛ", "click"), Snd("on")
    else
        TipLater("Автоклик " ClickName(), "click")
    StartWorker()
}

StopClick() {
    global clicking
    if !clicking
        return
    clicking := false
    if (clickDownNow != "")                       ; цикл может стоять под открытым окном - отпустить сразу (второе отпускание в цикле не мешает)
        Send "{Blind}{" clickDownNow " up}"
    UpdateUI()
    if (B["cm"] = "toggle")
        Tip("Автоклик: выкл"), Snd("off")
}

ClickDown(*) {
    global clickHeld
    if clickHeld          ; автоповтор зажатой клавиши
        return
    clickHeld := true
    if (B["cm"] = "hold" || !clicking)
        StartClick()
    else
        StopClick()
}

ClickUp(*) {
    global clickHeld := false
    if (B["cm"] = "hold")
        StopClick()
}

; Уведомление: плашка цвета акцента вверху экрана, где активное окно (в игре видно, клики сквозь неё проходят,
; фокус у игры не забирает), сама плавно гаснет. Выключили плашки - как раньше, подсказка у курсора на 0.8 с
; (один таймер на все подсказки: иначе таймер старой подсказки гасил новую раньше времени).
global toastG := 0, toastA := 0, TST := {dc: 0, bm: 0, old: 0, w: 0, h: 0, x: 0, y: 0, tx: 0, ty: 0, dx: 0, dy: 0, phase: 0, step: 0}
; настройки плашек: вид, где, размер, сколько висит, цветные значки
global TOAST_SEA := IniInt("Main", "ToastSea", 5)            ; вид плашки по временам года: 5 тянки, 1 зима, 2 весна, 3 лето, 4 осень
global TOAST_POS := IniInt("Main", "ToastPos", 1)           ; 1 сверху, 2 снизу, 3 слева вверху, 4 справа вверху
global TOAST_SIZE := IniInt("Main", "ToastSize", 2)         ; 1 мелкие, 2 обычные, 3 крупные
global TOAST_MS := IniInt("Main", "ToastTime", 1000)
global TOAST_COLOR := (IniRead(INI, "Main", "ToastColor", 1) != "0")
global TOAST_TIMES := [500, 1000, 2000, 3000]
TOAST_SEA := (TOAST_SEA >= 0 && TOAST_SEA <= 5) ? TOAST_SEA : 5   ; 0 - "Нет": простая плашка без украшений
try IniDelete INI, "Main", "ToastStyle"                       ; старая настройка (стекло/неон/светлая) больше не нужна
TOAST_POS := (TOAST_POS >= 1 && TOAST_POS <= 4) ? TOAST_POS : 1
TOAST_SIZE := (TOAST_SIZE >= 1 && TOAST_SIZE <= 3) ? TOAST_SIZE : 2
TOAST_MS := Min(Max(TOAST_MS, 300), 5000)

; вид каждого типа уведомления: значок (Segoe MDL2) и цвет
ToastKind(text, kind) {
    static K := Map(
        "on",    [0xE73E, "34D399"], "off",  [0xE711, "F87171"], "spam", [0xE8EE, "F472B6"],
        "click", [0xE962, "38BDF8"], "combo", [0xE945, "FBBF24"], "prof", [0xE77B, "A78BFA"],
        "chat",  [0xE8BD, "60A5FA"], "hide", [0xE890, "C4B5FD"], "warn", [0xE7BA, "FB923C"],
        "info",  [0xE946, ""])
    if (kind = "")
        kind := RegExMatch(text, "ВКЛ$") ? "on" : RegExMatch(text, "(выкл|выключен)\S*$") ? "off" : "info"
    v := K.Has(kind) ? K[kind] : K["info"]
    return {glyph: v[1], col: (TOAST_COLOR && v[2] != "") ? v[2] : ACC_L}
}

Tip(text, kind := "") {
    global toastG, toastA, DG
    if !TOASTS {
        ToolTip text
        SetTimer TipOff, -800
        return
    }
    wasCrit := A_IsCritical
    Critical                                     ; рисуем через общий DG - кадр панели не должен влезть посередине
    static mb := 0, mg := 0
    if !mg {                                     ; для замера ширины текста
        DllCall("gdiplus\GdipCreateBitmapFromScan0", "Int", 1, "Int", 1, "Int", 0, "Int", 0xE200B, "Ptr", 0, "Ptr*", &mb)
        DllCall("gdiplus\GdipGetImageGraphicsContext", "Ptr", mb, "Ptr*", &mg)
        DllCall("gdiplus\GdipSetTextRenderingHint", "Ptr", mg, "Int", 4)
    }
    if !toastG
        toastG := Gui("+AlwaysOnTop -Caption +ToolWindow +E0x08080020 -DPIScale")   ; layered, не активируется, мышь насквозь
    kd := ToastKind(text, kind), st := TOAST_SEA
    hasTy := (st = 5 && TyanPool().Length)         ; нет картинок тянок - без наклейки
    sv := DG, DG := mg
    tw := TxtW(text, 11.5, 1)
    DG := sv
    k := A_ScreenDPI / 96 * [0.85, 1, 1.25][TOAST_SIZE]
    lead := hasTy ? 58 : 40                       ; место слева под значок / тянку
    ; справа - место под звёздочки/лепестки/листья сезона, чтобы они не ложились на текст
    lw := Max(170, Ceil(tw) + lead + 22 + ((st >= 1 && st <= 4) ? 44 : 0)), lh := 40, pad := 14, top := hasTy ? 24 : st ? 20 : 10   ; сверху - место под украшения
    W := Ceil((lw + 2 * pad) * k), H := Ceil((lh + top + pad) * k)
    ToastFree()
    bi := Buffer(40, 0), bits := 0, bmp := 0, gg := 0
    NumPut("UInt", 40, "Int", W, "Int", -H, "UShort", 1, "UShort", 32, bi)
    TST.dc := DllCall("CreateCompatibleDC", "Ptr", 0, "Ptr")
    TST.bm := DllCall("CreateDIBSection", "Ptr", TST.dc, "Ptr", bi, "UInt", 0, "Ptr*", &bits, "Ptr", 0, "UInt", 0, "Ptr")
    TST.old := DllCall("SelectObject", "Ptr", TST.dc, "Ptr", TST.bm, "Ptr")
    TST.w := W, TST.h := H
    DllCall("gdiplus\GdipCreateBitmapFromScan0", "Int", W, "Int", H, "Int", W * 4, "Int", 0xE200B, "Ptr", bits, "Ptr*", &bmp)
    DllCall("gdiplus\GdipGetImageGraphicsContext", "Ptr", bmp, "Ptr*", &gg)
    DllCall("gdiplus\GdipSetSmoothingMode", "Ptr", gg, "Int", 4)
    DllCall("gdiplus\GdipSetTextRenderingHint", "Ptr", gg, "Int", 4)
    DllCall("gdiplus\GdipSetPixelOffsetMode", "Ptr", gg, "Int", 4)
    DllCall("gdiplus\GdipScaleWorldTransform", "Ptr", gg, "Float", k, "Float", k, "Int", 0)
    sv := DG, DG := gg
    x0 := pad, y0 := top - 3, r := lh / 2, c := kd.col
    ; цвета сезона: фон сверху, фон снизу, светлый акцент, акцент
    pal := Map(1, ["1C2A45", "0D1528", "BFDBFE", "60A5FA"], 2, ["3A1B33", "1C0D1A", "FBCFE8", "F472B6"]
        , 3, ["3A2A10", "1B1407", "FDE68A", "F59E0B"], 4, ["3B1D10", "1C0D07", "FDBA74", "EA580C"]
        , 5, ["251D35", "130F1C", ACC_L, ACCENT], 0, ["1F1A2A", "110E18", ACC_L, ACCENT])[st]
    if (!TOAST_COLOR || kind = "info" || kd.col = ACC_L)   ; значок без своего цвета - в цвет сезона
        c := pal[4]
    tcol := ARGB(MixColor(pal[3], "FFFFFF", 0.75))
    seed := Mod(A_TickCount // 37, 997)
    Loop 4                                       ; мягкая тень
        Box(x0 - A_Index, y0 - A_Index + 4, lw + 2 * A_Index, lh + 2 * A_Index, r + A_Index, ARGB("000000", 16))
    Box(x0, y0, lw, lh, r, [ARGB(pal[1], 250), ARGB(pal[2], 250), 1], [ARGB(pal[3], 235), ARGB(pal[4], 120), 0], 1.3)
    Box(x0 + r, y0 + 1, lw - 2 * r, 1, 0.5, [ARGB("FFFFFF", 0), ARGB("FFFFFF", 60), 0])          ; блик сверху
    switch st {                                  ; немного сезона внутри плашки, справа
        case 1:
            Loop 3
                Star4(x0 + lw - 18 - A_Index * 11, y0 + 11 + Mod(seed * A_Index, 19), 2.2 + Mod(A_Index, 2), ARGB("FFFFFF", 150))
        case 2:
            Loop 3
                Ellipse(x0 + lw - 22 - A_Index * 12, y0 + 9 + Mod(seed * A_Index, 21), 4.5, 3.2, ARGB(["F9A8D4", "FFE4F1", "F472B6"][A_Index], 170))
        case 3:
            Loop 3
                Star4(x0 + lw - 18 - A_Index * 11, y0 + 11 + Mod(seed * A_Index, 19), 2.2 + Mod(A_Index, 2), ARGB("FDE68A", 170))
        case 4:
            Leaf(x0 + lw - 22, y0 + lh - 9, 4.5, Mod(seed * 7, 360), "F97316")
            Leaf(x0 + lw - 36, y0 + lh - 7, 3.6, Mod(seed * 13, 360), "EAB308")
    }
    if hasTy {                                    ; тянка выглядывает слева сверху + значок-бейджик
        Tyan(Mod(A_TickCount // 97, 50), x0 + 24, y0 + 8, 58, -8)
        Ellipse(x0 + 34, y0 + lh - 19, 17, 17, ARGB(pal[2]))
        Ellipse(x0 + 35.5, y0 + lh - 17.5, 14, 14, [ARGB(MixColor(c, "FFFFFF", 0.2)), ARGB(c), 2])
        Icon(kd.glyph, x0 + 35.5, y0 + lh - 17.5, 14, 14, ARGB(OnAccFor(c)), 6.5)
    } else {
        Ellipse(x0 + 7, y0 + r - 13, 26, 26, ARGB(c, 55))                                    ; свечение значка
        Ellipse(x0 + 9, y0 + r - 11, 22, 22, [ARGB(MixColor(c, "FFFFFF", 0.25)), ARGB(c), 2])
        Icon(kd.glyph, x0 + 9, y0, 22, lh, ARGB(OnAccFor(c)), 10.5)
    }
    if st
        Decor(x0 + 6, y0, lw - 12, seed, st)     ; по верхнему краю - как на карточках панели: снег, сакура, солнце, листья
    Txt(text, x0 + lead, y0, tw + 10, lh, tcol, 11.5, 1)
    DG := sv
    DllCall("gdiplus\GdipDeleteGraphics", "Ptr", gg)
    DllCall("gdiplus\GdipDisposeImage", "Ptr", bmp)
    ml := 0, mt := 0, mr := A_ScreenWidth, mb2 := A_ScreenHeight
    try {                                        ; монитор, на котором активное окно (игра)
        WinGetPos(&ax, &ay, &aw, &ah, "A")
        cx := ax + aw // 2, cy := ay + ah // 2
        Loop MonitorGetCount() {
            MonitorGet(A_Index, &l, &tp, &rr, &bt)
            if (cx >= l && cx < rr && cy >= tp && cy < bt) {
                MonitorGetWorkArea(A_Index, &ml, &mt, &mr, &mb2)
                break
            }
        }
    }
    gap := Round(18 * k)
    TST.x := (TOAST_POS = 3) ? ml + gap : (TOAST_POS = 4) ? mr - W - gap : ml + (mr - ml - W) // 2
    ; снизу - выше панели предметов Roblox; слева/справа - на трети высоты (вверху по углам кнопки и список игроков)
    TST.ty := (TOAST_POS = 2) ? mb2 - H - Round(150 * k) : (TOAST_POS >= 3) ? mt + (mb2 - mt) * 3 // 10 : mt + gap
    TST.dy := (TOAST_POS = 2) ? Round(14 * k) : (TOAST_POS = 3) ? 0 : (TOAST_POS = 4) ? 0 : -Round(14 * k)
    if (TOAST_POS >= 3)                          ; сбоку - выезжает от своего края
        TST.x += (TOAST_POS = 3) ? -Round(24 * k) : Round(24 * k), TST.dx := (TOAST_POS = 3) ? -Round(24 * k) : Round(24 * k)
    else
        TST.dx := 0
    TST.tx := TST.x - TST.dx
    TST.y := TST.ty + TST.dy, TST.phase := 1, TST.step := 0
    toastA := 0
    ToastPush()
    toastG.Show("NA")
    ToastPush()
    SetTimer ToastTick, -1
    if !wasCrit
        Critical "Off"
}
; вывести картинку плашки на экран с прозрачностью toastA
ToastPush() {
    pt := Buffer(8), sz := Buffer(8), src := Buffer(8, 0), bl := Buffer(4)
    NumPut("Int", TST.x, "Int", TST.y, pt), NumPut("Int", TST.w, "Int", TST.h, sz)
    NumPut("UChar", 0, "UChar", 0, "UChar", toastA, "UChar", 1, bl)
    DllCall("UpdateLayeredWindow", "Ptr", toastG.Hwnd, "Ptr", 0, "Ptr", pt, "Ptr", sz, "Ptr", TST.dc, "Ptr", src, "UInt", 0, "Ptr", bl, "UInt", 2)
}
ToastFree() {
    if !TST.dc
        return
    DllCall("SelectObject", "Ptr", TST.dc, "Ptr", TST.old)
    DllCall("DeleteObject", "Ptr", TST.bm)
    DllCall("DeleteDC", "Ptr", TST.dc)
    TST.dc := 0
}
; плашка выезжает и проявляется (~0.1 с), висит TOAST_MS, потом гаснет
ToastTick() {
    global toastA
    Critical                                      ; новая плашка не должна влезть посередине
    if !TST.dc
        return
    if (TST.phase = 1) {
        TST.step += 1
        t := Min(1, TST.step / 6), e := 1 - (1 - t) ** 3
        TST.y := Round(TST.ty + TST.dy * (1 - e)), TST.x := Round(TST.tx + TST.dx * (1 - e)), toastA := Round(255 * e)
        ToastPush()
        if (t >= 1) {
            TST.phase := 2
            SetTimer ToastTick, -TOAST_MS
        } else
            SetTimer ToastTick, -16
        return
    }
    toastA -= 28
    if (toastA <= 0) {
        toastG.Hide()
        return ToastFree()
    }
    ToastPush()
    SetTimer ToastTick, -25
}
; пример плашки в настройках - каждый раз другой тип
ToastDemo() {
    static i := 0
    demos := [["Спам " B["skn"] ": ВКЛ", "spam"], ["Комбо 1: " B["m1an"] " + " B["m1bn"], "combo"], ["Автоклик " ClickName(), "click"]
        , ["Профиль: " PROF_NAMES[PROF], "prof"], ["PomiTrap: выкл", "off"], ["Чат — бинды на паузе", "chat"]]
    i := Mod(i, demos.Length) + 1
    Tip(demos[i][1], demos[i][2])
}
SetToastOpt(key, v) {
    global TOAST_SEA, TOAST_POS, TOAST_SIZE, TOAST_MS
    switch key {
        case "ToastSea": TOAST_SEA := v
        case "ToastPos": TOAST_POS := v
        case "ToastSize": TOAST_SIZE := v
        case "ToastTime": TOAST_MS := v
    }
    try IniWrite v, INI, "Main", key
    Invalidate()
    if TOASTS
        ToastDemo()
}
ToggleToastColor() {
    global TOAST_COLOR := !TOAST_COLOR
    try IniWrite TOAST_COLOR ? 1 : 0, INI, "Main", "ToastColor"
    Invalidate()
    if TOASTS
        ToastDemo()
}TipOff() => ToolTip()
; плашка после того, как хоткей доделает своё (окно плашки рисуется пару мс - комбо и спам не должны их ждать)
TipLater(text, kind := "") => SetTimer(Tip.Bind(text, kind), -1)

; короткий звук (свой «дзынь», играет в фоне - макрос не ждёт). Стандартные звуки Windows (Speech On/Off)
; сами по себе очень тихие - в игре их не было слышно; теперь вкл - два тона вверх, выкл - вниз, профиль - двойной
Snd(kind) {
    if !SOUNDS
        return
    f := SndFile(kind)
    ; громкость только нашего процесса (общий звук Windows не трогаем). Шкала - по слуху: напрямую 25% было
    ; почти не слышно (особенно в Bluetooth-наушниках), теперь 10% ≈ 45%, 25% ≈ 62%, 50% ≈ 78% силы звука
    v := Round(0xFFFF * (SND_VOL / 100) ** 0.35)
    DllCall("winmm\waveOutSetVolume", "Ptr", 0, "UInt", v | (v << 16))
    try SoundPlay f
}
SndFile(kind) {
    ; «бульк» - пузырьки [частота, затухание мс, длина мс, громкость, начало мс]:
    ; вкл - два пузырька вверх, выкл - вниз, профиль - три подряд, комбо - один тихий маленький
    static notes := Map(
        "on",    [[120, 70, 260, 1, 0], [150, 80, 300, 1, 110]],
        "off",   [[150, 70, 260, 1, 0], [120, 80, 300, 1, 110]],
        "prof",  [[120, 60, 220, 0.9, 0], [135, 60, 220, 0.9, 90], [155, 70, 260, 0.9, 180]],
        "combo", [[140, 45, 170, 0.75, 0]])
    f := A_Temp "\pomimakro-snd7-" kind ".wav"
    if !FileExist(f)
        try MakeChime(f, notes[kind])
    return FileExist(f) ? f : A_WinDir "\Media\" Map("on", "Speech On.wav", "off", "Speech Off.wav", "prof", "Windows Navigation Start.wav").Get(kind, "Windows Navigation Start.wav")
}
; WAV 44100 Гц, 16 бит, моно. Пузырёк: низкий синус, частота за ~25 мс плавно уходит вверх (+35%), быстро гаснет
; (высокие 400-800 Гц пищали, 200-300 тоже резко - теперь 130-175 Гц, глухой мягкий «бульк»)
MakeChime(path, notes) {
    rate := 44100, total := 0
    for nt in notes
        total := Max(total, nt[5] + nt[3])
    n := Round(rate * (total + 20) / 1000)
    mix := []
    mix.Length := n
    Loop n
        mix[A_Index] := 0.0
    for nt in notes {
        st := Round(rate * nt[5] / 1000), len := Round(rate * nt[3] / 1000), tau := nt[2] / 1000, ph := 0
        Loop len {
            i := A_Index - 1, tt := i / rate
            ph += 2 * 3.14159265 * nt[1] * (1 + 0.15 * (1 - Exp(-tt / 0.04))) / rate
            j := st + A_Index
            if (j <= n)
                mix[j] += Sin(ph) * Exp(-tt / tau) * (Min(1, i / 750) ** 2) * Min(1, (len - i) / 800) * nt[4]   ; очень мягкое начало ~17 мс
        }
    }
    peak := 0.0001
    for v in mix
        peak := Max(peak, Abs(v))
    k := 0.55 * 32767 / Max(peak, 1)               ; не громче 55% - мягко, без перегруза
    buf := Buffer(44 + n * 2, 0)
    StrPut("RIFF", buf.Ptr, 4, "CP0"), NumPut("UInt", 36 + n * 2, buf, 4), StrPut("WAVE", buf.Ptr + 8, 4, "CP0")
    StrPut("fmt ", buf.Ptr + 12, 4, "CP0"), NumPut("UInt", 16, "UShort", 1, "UShort", 1, "UInt", rate, "UInt", rate * 2
        , "UShort", 2, "UShort", 16, buf, 16)
    StrPut("data", buf.Ptr + 36, 4, "CP0"), NumPut("UInt", n * 2, buf, 40)
    for i, v in mix
        NumPut("Short", Round(Max(-32767, Min(32767, v * k))), buf, 44 + (i - 1) * 2)
    FileOpen(path, "w").RawWrite(buf, buf.Size)
}
; окно Roblox активно (или наша панель - чтобы "Старт" на панели не гас сразу)
RbOk() => WinActive("ahk_exe " RB_EXE) || WinActive("ahk_id " g.Hwnd)

; ---------- хоткеи из биндов ----------
ApplyBinds() {
    global regKeys
    ; если нас вызвали из хоткея назначения (#HotIf capturing), Hotkey() по умолчанию
    ; регистрирует под тем же условием и затирает CapMouse - поэтому явно берём обычные хоткеи
    for k in regKeys {
        if k[2]
            HotIf TrigOk
        else
            HotIf
        try Hotkey k[1], "Off"
    }
    HotIf
    regKeys := []
    rowHk.Clear()
    ; хоткеи пересоздаются - отпускание кнопки, которую держали в этот момент, уже не поймаем.
    ; Раньше тут чистился только trigDown, а "зажато" (held и т.п.) оставалось - и следующее нажатие
    ; этой кнопки молча игнорировалось (спам/автоклик не включались с первого раза)
    ReleaseHolds()
    if MASTER {                           ; макрос выключен - клавиши строк идут в игру как обычно
        Loop COMBOS
            if (B["m" A_Index "t"] != "" && !OFF["m" A_Index])
                RegTrig(B["m" A_Index "t"], ComboFire.Bind(A_Index), ComboUp.Bind(A_Index), true)
        if (B["st"] != "" && !OFF["s"])
            RegTrig(B["st"], SpamDown, SpamUp, true)
        if (B["ct"] != "" && !OFF["c"])
            RegTrig(B["ct"], ClickDown, ClickUp, true)
    }
    if (B["pt"] != "")
        RegTrig(B["pt"], ProfDown)
    if (B["rt"] != "")
        RegTrig(B["rt"], RecKey)
    if (B["mt"] != "")
        RegTrig(B["mt"], MasterDown)
    if (B["ht"] != "")
        RegTrig(B["ht"], ToggleHide, HideUp)
    if (B["xt"] != "")
        RegTrig(B["xt"], (*) => ExitApp())
}

; Кнопки запуска на клавиатуре не перехватываем, пока зажат Alt или Win: иначе при спаме на Tab
; Alt+Tab не переключал окна, а включал спам (хоткеи с * ловят клавишу при любых модификаторах).
; Отпускание ловим, только если нажатие было наше (trigDown) - иначе Windows не увидит отпускания Tab.
; "Нажатие наше" отмечаем прямо здесь, когда Windows спрашивает про нажатие, а не в потоке хоткея:
; поток мог ещё стоять в очереди (скрипт занят комбо), а отпускание уже прийти - тогда оно проскакивало
; мимо, Tab считался зажатым, и следующее нажатие Tab игнорировалось (спам не включался).
global trigDown := Map()
TrigOk(hk) {
    global inChat
    if (inChat && !WinActive("ahk_exe " RB_EXE))      ; ушёл из Roblox с открытым чатом - чат там уже закрыт
        inChat := false
    if (SubStr(hk, -3) = " up") {
        base := SubStr(hk, 1, -3)
        if !trigDown.Has(base)
            return false
        trigDown.Delete(base)                   ; тоже здесь, а не в потоке - иначе серия быстрых нажатий путается
        return true
    }
    if (SubStr(hk, 1, 1) != "*" && (WinActive("ahk_id " g.Hwnd) ? (searchOpen || ffEdit != "") : WinActive("ahk_pid " ProcessExist())))
        return false                                ; печатаешь в поиске, в поле флага или в нашем окошке - клавиши туда, а не в бинды
    ; Alt/Win - только для клавиатуры (мышь сюда попадает лишь в режиме "только в Roblox", её имя с "*")
    ok :=(SubStr(hk, 1, 1) = "*") || !(GetKeyState("Alt") || GetKeyState("LWin") || GetKeyState("RWin"))
    if (ok && ONLY_RB && rowHk.Has(hk) && !RbOk())   ; не в игре - клавиша работает как обычно
        ok := false
    if (ok && inChat && rowHk.Has(hk))                 ; пишешь в чат - клавиша идёт в чат, а не в бинд
        ok := false
    if ok
        trigDown[hk] := true
    return ok
}

; кнопка запуска: downFn - на нажатие, upFn - на отпускание (0 - не нужно); row - кнопка строки (комбо/спам/клик)
RegTrig(code, downFn, upFn := 0, row := false) {
    name := HkName(code)
    if row
        rowHk[name] := true
    if (MOUSE_NAMES.Has(code) && !(row && (ONLY_RB || CHATP))) {   ; мышь - как раньше, без условия
        Reg(name, downFn)
        if upFn
            Reg(name " up", upFn)
        return
    }
    HotIf TrigOk
    Reg(name, downFn, true)                       ; trigDown ведёт TrigOk
    if upFn
        Reg(name " up", upFn, true)
    HotIf
}

Reg(name, fn, cond := false) {
    try {                                 ; кривая клавиша в macros.ini не должна ронять весь скрипт
        Hotkey name, fn, "On"
        regKeys.Push([name, cond])
    }
}

; отпускание кнопки, которую держали, могли не поймать (назначение клавиш ставит хоткеи на паузу,
; отключение строки снимает хоткей) - сбрасываем "зажато" и останавливаем то, что идёт только пока держишь
ReleaseHolds() {
    global held := false, clickHeld := false, hideHeld := false
    comboHeld.Clear()
    trigDown.Clear()
    if (B["sm"] = "hold")
        StopSpam()
    if (B["cm"] = "hold")
        StopClick()
}

SaveBinds() {
    for k in DEFAULTS
        try IniWrite B[k], INI, "Binds", k
}

; ---------- панель ----------
; С 12 дек панель новая (как у макро из TikTok, только лучше): одно тёмное окно с вкладками
; "Бинды / Монитор / Настройки", большая кнопка вкл/выкл всего макроса, карточки с переключателями,
; живой график нажатий, снег. Старая панель + окно настроек - в macros.ahk.bak-before-redesign.
; Панель рисуется целиком сама (GDI+) в полупрозрачное окно без рамки (layered, UpdateLayeredWindow).
; Кнопки - не контролы Windows, а прямоугольники, которые запоминаются при рисовании (HITS); мышь сверяется с ними.
; Рисует ТОЛЬКО таймер Frame: хоткеи и клики лишь ставят флаги "перерисовать" - так рисование
; не прерывается посередине чужим потоком, а хоткеи не ждут, пока дорисуется окно.
g := Gui("-Caption +E0x80000 -DPIScale", "PomiTrap")
g.OnEvent("Close", HidePanel)                 ; Alt+F4 - прячет, как раньше крестик
g.OnEvent("DropFiles", PanelDrop)             ; перетащили картинку на панель - прицел шифтлока (Оформление → Шифтлок)
g.OnEvent("Size", (gui, mm, *) => (mm != -1) ? Invalidate() : 0)   ; развернули из панели задач - дорисовать

; ---------- цвета ----------
global BG_DARK := "08080A", CARD := "121215", TEXT1 := "FFFFFF", TEXT2 := "D2D2D8", TEXT3 := "9C9CA5"
global OK_CLR := "7EE2A8", WARN_CLR := "F5B455", PINK := "F472B6", CYAN := "22D3EE", RED := "E5484D"
global SWATCHES := ["8B5CF6", "A855F7", "D946EF", "EC4899", "F43F5E", "F97316", "EAB308", "22C55E", "06B6D4", "3B82F6"]
global DEF_ACCENT := "8B5CF6"                 ; фиолетовый
global ACCENT := IniRead(INI, "Main", "Accent", DEF_ACCENT)
if !RegExMatch(ACCENT, "^[0-9A-Fa-f]{6}$")
    ACCENT := DEF_ACCENT
global ACC_L := "", ACC_HI := "", TXT_ACCENT := "", ON_ACC := "FFFFFF"
; визуалы в игре в цвет макро (Оформление → В игре → «В цвет макро», Main/GameAccent); OVTINT - включается
; только на время рисования частиц/огоньков/вспышек поверх Roblox, тогда ARGB() перекрашивает через GameTint
global GACC := (IniRead(INI, "Main", "GameAccent", 1) != "0"), OVTINT := false
; 29 дек: свой цвет у «Что падает» и у «След за мышкой» (Main/GameFxCol, Main/GameTrailCol); пусто - как тема / «В цвет макро».
; OVTINT = "#RRGGBB" (цвет макро) или "!RRGGBB" (выбран в ряду - оттенки ближе к нему); знак впереди - иначе "000000" было бы ложью
global FX_COL := FxColRead("GameFxCol"), TR_COL := FxColRead("GameTrailCol")
FxColRead(k) => RegExMatch(v := IniRead(INI, "Main", k, ""), "i)^[0-9A-F]{6}$") ? StrUpper(v) : ""
FxTint(c) => (c != "") ? "!" c : GACC ? "#" ACC_USR : false
; 28 дек, тёмный вид: ACC_USR - цвет, который выбрали (им рисуется всё в игре), ACCENT - чем красится панель:
; почти чёрный на чёрной панели не виден, поэтому вместо него - белый
global ACC_USR := ACCENT, GACC_L := "", GACC_HI := ""
ACCENT := UiAcc(ACC_USR)
UiAcc(c) => (Lum(c) < 0.12) ? "F2F2F5" : c
AccentDerive()
AccentDerive() {                              ; светлый оттенок (текст) и чуть светлее (верх градиента)
    lk := Lum(ACCENT)                         ; очень тёмный цвет - текст акцентом светлее, иначе не читается
    global ACC_L := MixColor(ACCENT, "FFFFFF", (lk < 0.3) ? 0.65 : 0.45), ACC_HI := ACCENT
    global GACC_L := MixColor(ACC_USR, "FFFFFF", (Lum(ACC_USR) < 0.3) ? 0.65 : 0.45), GACC_HI := MixColor(ACC_USR, "FFFFFF", 0.2)
    global TXT_ACCENT := ACC_L
    global ON_ACC := OnAccFor(ACCENT)         ; текст и значки поверх заливки акцентом
}
; яркость цвета RRGGBB 0..1 (как видит глаз: зелёный ярче синего)
Lum(c) => (0.299 * Integer("0x" SubStr(c, 1, 2)) + 0.587 * Integer("0x" SubStr(c, 3, 2)) + 0.114 * Integer("0x" SubStr(c, 5, 2))) / 255
; поверх светлого цвета (белый, жёлтый, светло-голубой…) - тёмный текст, поверх обычного - белый
OnAccFor(c) => (Lum(c) > 0.62) ? "1A1424" : "FFFFFF"

; смесь двух цветов RRGGBB: t=0 - первый, t=1 - второй
MixColor(c1, c2, t) {
    static memo := Map()                         ; зовётся на каждой карточке каждый кадр - разбор строк дорогой
    key := c1 "|" c2 "|" t
    if memo.Has(key)
        return memo[key]
    if (memo.Count > 4000)
        memo := Map()
    res := ""
    Loop 3 {
        v1 := Integer("0x" SubStr(c1, 2 * A_Index - 1, 2)), v2 := Integer("0x" SubStr(c2, 2 * A_Index - 1, 2))
        res .= Format("{:02X}", Round(v1 + (v2 - v1) * t))
    }
    return memo[key] := res
}

; ---------- что запоминается в macros.ini ----------
global DIM := IniInt("Main", "Dim", 2)                          ; затемнение фона 1-3
if (DIM < 1 || DIM > 3)
    DIM := 2
global OPAC_STEPS := [0, 10, 20, 30, 40]                         ; прозрачность всей панели, % (Оформление → «Прозрачность»)
global OPAC := IniInt("Main", "Opacity", 0)
if (OPAC < 0 || OPAC > 40 || Mod(OPAC, 10))
    OPAC := 0
; оформление (см. "времена года"): по умолчанию тянки; кто раньше выключил новогоднее оформление - без него
global SEASON := IniInt("Main", "Season", (IniRead(INI, "Main", "Festive", 1) = "0") ? 0 : 5)
if (SEASON < 0 || SEASON > 5)
    SEASON := 5
global partsSea := -1                                            ; для какого сезона сейчас частицы
global TYAN_SEED := Random(1, 99999)                             ; раскладка тянок: новая при каждом запуске и по клику на "Тянки"
global PIN := (IniRead(INI, "Main", "Pin", 0) = "1")             ; поверх всех окон
global curTab := IniInt("Main", "Tab", 1)                        ; 1 бинды, 2 монитор, 3 настройки, 4 флаги, 5 шрифт, 6 украшения, 7 главная
if (curTab < 1 || curTab > 7)
    curTab := 1
global PANEL_H := IniInt("Main", "PanelH", 690)                  ; высота панели (тянется за уголок)

; ---------- размеры (в "единицах" макета; на экране x ZK) ----------
; SB_H - место под строку поиска (28 дек убрана: лупа в шапке, поле появляется только при поиске, поэтому 0), hitDY - сдвиг кликабельных мест
global UI_W := 372, CNT_W := 344   ; ширина панели и карточек (в v46 пробовали 412 / 384 - слишком широко)
global HDR_H := 48, SB_H := 0, VIEW_Y := 176 + SB_H, FOOT_H := 32, hitDY := 0
global UI_H := PANEL_H, ZK := 1.0, PX_W := 0, PX_H := 0
; на весь экран (кнопка в шапке / F11): окно во весь монитор, панель увеличена и стоит по центру,
; фон и падающее - на весь экран. OX/OY - где на окне начинается панель (пиксели),
; FX0/FY0/FW/FH - весь холст в единицах макета (для частиц), ulwPt - куда поставить окно при следующем кадре
global FULL := false, OX := 0, OY := 0, FS_X := 0, FS_Y := 0, FX0 := 0, FY0 := 0, FW := UI_W, FH := UI_H
; на весь экран (28 дек) панель широкая: три колонки карточек. COLX - левый край текущей колонки, COLY - где в каждой
; колонке остановились, COLN - номер текущей, COLMX - низ самой длинной; переход - ColTo (в обычном окне ничего не делает)
global UI_W0 := 372, COLGAP := 16, COLX := 14, COLN := 1, COLY := [0, 0, 0], COLMX := 0
global ulwPt := 0, preFull := 0
ViewH() => UI_H - VIEW_Y - FOOT_H

global SURF_DC := 0, SURF_BM := 0, SURF_OLD := 0, FR_BMP := 0, FR_G := 0
global BASE_BMP := 0, BASE_G := 0, BGC_BMP := 0, BGC_G := 0, BASE_BUF := 0, SURF_BITS := 0
global DG := 0                                ; на чём сейчас рисуют функции ниже

global uiReady := false, frameOn := false, lastFrame := 0
global sizeStale := false                          ; размер уже сменили (на весь экран / обратно), а холст ещё старый
global baseDirty := true, animBusy := false, needSurface := false, needBg := false
global HITS := [], HITS_NEW := [], inContent := false, scrollNow := 0, contentH := 0
global scrollTo := [0, 0, 0, 0, 0, 0, 0], cardR := Map(), chipR := Map(), fxT := Map(), FLAKES := []
global mouseIn := false, mouseX := 0, mouseY := 0, hoverId := "", hoverHint := "", pressId := ""
global gripY := "", gripH0 := 0
; поиск (строка под названием): строка запроса, выбранный результат, куда прыгнуть после смены вкладки;
; где что нарисовано на каждой вкладке (для прыжка): CTRLR - кнопки по id, ANCH - разделы и карточки
global searchOpen := false, searchQ := "", searchSel := 1, searchJump := 0
global CTRLR := [Map(), Map(), Map(), Map(), Map(), Map(), Map()], ANCH := [Map(), Map(), Map(), Map(), Map(), Map(), Map()], rTab := 1, secOpen := ""
global hlT := 0, hlTab := 0, hlRect := 0, HL_MS := 2000
global rbRunning := 0
; встроенный плеер Spotify во вкладке «Монитор» (см. MusicCard): что играет, обложка, плейлист и его треки, вход в аккаунт
global SPOT := {play: false, song: "", art: "", pos: "", dur: "", lastPos: "", cover: "", img: 0, busy: "", shown: false, loginMode: false
    , login: IniInt("Music", "Login", -1), kind: IniRead(INI, "Music", "Kind", ""), pl: IniRead(INI, "Music", "Id", "")
    , name: "", tracks: [], cur: 0, all: false, tried: false, after: 0}, SPOT_EQ := 0
; невидимый Edge с веб-плеером: процесс, окно, WebSocket отладочного порта (CDP)
global SP := {pid: 0, win: 0, ws: 0, hs: 0, hc: 0, id: 0, port: 9227, dir: A_ScriptDir "\spotify-player"}
global histSpam := [], histClick := [], histCombo := [], lastSpam := 0, lastClick := 0, lastCombo := 0
global startTick := A_TickCount
Loop 60
    histSpam.Push(0), histClick.Push(0), histCombo.Push(0)

; ---------- GDI+ ----------
global gdipToken := 0
GdipStart() {
    global gdipToken
    if gdipToken
        return
    DllCall("LoadLibrary", "Str", "gdiplus")
    si := Buffer(24, 0)
    NumPut("UInt", 1, si)
    DllCall("gdiplus\GdiplusStartup", "Ptr*", &gdipToken, "Ptr", si, "Ptr", 0)
}

ComputeSize() {
    global ZK, UI_H, PX_W, PX_H, OX, OY, FS_X, FS_Y, FX0, FY0, FW, FH, UI_W, VIEW_Y
    if FULL {                                    ; весь монитор (вместе с панелью задач - как F11 в браузере)
        MonitorGet(PanelMon(), &monL, &monT, &monR, &monB)
        FS_X := monL, FS_Y := monT, PX_W := monR - monL, PX_H := monB - monT
        UI_W := 28 + 3 * CNT_W + 2 * COLGAP, VIEW_Y := 128
        ZK := Min(PX_W * 0.94 / UI_W, PX_H * 0.94 / 600)
        UI_H := Round(Min(PX_H * 0.94 / ZK, 1000))
        OX := Round((PX_W - UI_W * ZK) / 2), OY := Round((PX_H - UI_H * ZK) / 2)
    } else {
        UI_W := UI_W0, VIEW_Y := 176 + SB_H
        ZK := SCALE / 100 * A_ScreenDPI / 96
        UI_H := Round(Min(Max(PANEL_H, 440), MaxUiH()))
        PX_W := Round(UI_W * ZK), PX_H := Round(UI_H * ZK)
        OX := OY := 0
    }
    FX0 := -OX / ZK, FY0 := -OY / ZK, FW := PX_W / ZK, FH := PX_H / ZK
}

; дальше рисовать в колонке n (только на весь экран); y - где остановились в этой, gap - отступ, который уже прибавлен к y
ColTo(n, y, gap := 0) {
    global COLX, COLN, COLMX, secOpen
    if !FULL
        return y
    if (secOpen != "" && ANCH[rTab].Has(secOpen))  ; раздел закончился вместе с колонкой
        ANCH[rTab][secOpen][2] := y - gap - ANCH[rTab][secOpen][1]
    secOpen := "", COLY[COLN] := y, COLMX := Max(COLMX, y - gap)
    COLN := n, COLX := 14 + (n - 1) * (CNT_W + COLGAP)
    return COLY[n]
}

; рисовать панель: сдвиг (на весь экран - панель по центру) и масштаб
PanelXf(gg) {
    DllCall("gdiplus\GdipResetWorldTransform", "Ptr", gg)
    if (OX || OY)
        DllCall("gdiplus\GdipTranslateWorldTransform", "Ptr", gg, "Float", OX, "Float", OY, "Int", 0)
    DllCall("gdiplus\GdipScaleWorldTransform", "Ptr", gg, "Float", ZK, "Float", ZK, "Int", 0)
}

; не выше рабочей области монитора, на котором стоит панель
MaxUiH() {
    MonitorGetWorkArea(PanelMon(), , &monT, , &monB)
    return Max(300, Floor((monB - monT) / ZK) - 8)      ; раньше не меньше 440 - на большом масштабе низ уходил за экран
}

; монитор, на котором стоит панель (по середине окна)
PanelMon() {
    mon := MonitorGetPrimary(), cx := "", cy := ""
    if uiReady {
        WinGetPos(&wx, &wy, &ww, &wh, "ahk_id " g.Hwnd)
        cx := wx + ww // 2, cy := wy + wh // 2
    } else if IsInteger(px := IniRead(INI, "Main", "PosX", ""))   ; при запуске - монитор, где панель стояла
        cx := Integer(px) + 20, py := IniRead(INI, "Main", "PosY", ""), cy := IsInteger(py) ? Integer(py) + 20 : ""
    if (cx != "") {
        if (cy != "")                              ; мониторы один над другим - смотреть и по высоте
            Loop MonitorGetCount() {
                MonitorGet(A_Index, &monL, &monT, &monR, &monB)
                if (cx >= monL && cx < monR && cy >= monT && cy < monB)
                    return A_Index
            }
        Loop MonitorGetCount() {
            MonitorGetWorkArea(A_Index, &monL, , &monR)
            if (cx >= monL && cx < monR) {
                mon := A_Index
                break
            }
        }
    }
    return mon
}

; три картинки размером с окно: кадр (из него - на экран), основа (всё, кроме анимации) и фон
MakeSurface() {
    global SURF_DC, SURF_BM, SURF_OLD, FR_BMP, FR_G, BASE_BMP, BASE_G, BGC_BMP, BGC_G
    ComputeSize()
    FreeSurface()
    bi := Buffer(40, 0)
    NumPut("UInt", 40, "Int", PX_W, "Int", -PX_H, "UShort", 1, "UShort", 32, bi)
    bits := 0
    SURF_DC := DllCall("CreateCompatibleDC", "Ptr", 0, "Ptr")
    SURF_BM := DllCall("CreateDIBSection", "Ptr", SURF_DC, "Ptr", bi, "UInt", 0, "Ptr*", &bits, "Ptr", 0, "UInt", 0, "Ptr")
    SURF_OLD := DllCall("SelectObject", "Ptr", SURF_DC, "Ptr", SURF_BM, "Ptr")
    ; кадр рисуется прямо в память DIB (PARGB - как и ждёт UpdateLayeredWindow)
    DllCall("gdiplus\GdipCreateBitmapFromScan0", "Int", PX_W, "Int", PX_H, "Int", PX_W * 4, "Int", 0xE200B, "Ptr", bits, "Ptr*", &FR_BMP)
    DllCall("gdiplus\GdipGetImageGraphicsContext", "Ptr", FR_BMP, "Ptr*", &FR_G)
    ; основа - в своей памяти того же вида, что кадр: на каждый кадр она копируется в кадр простым memcpy
    ; (GDI+ DrawImage на весь экран ел ~10% ядра)
    global SURF_BITS := bits, BASE_BUF := Buffer(PX_W * PX_H * 4, 0)
    DllCall("gdiplus\GdipCreateBitmapFromScan0", "Int", PX_W, "Int", PX_H, "Int", PX_W * 4, "Int", 0xE200B, "Ptr", BASE_BUF.Ptr, "Ptr*", &BASE_BMP)
    DllCall("gdiplus\GdipGetImageGraphicsContext", "Ptr", BASE_BMP, "Ptr*", &BASE_G)
    DllCall("gdiplus\GdipCreateBitmapFromScan0", "Int", PX_W, "Int", PX_H, "Int", 0, "Int", 0xE200B, "Ptr", 0, "Ptr*", &BGC_BMP)
    DllCall("gdiplus\GdipGetImageGraphicsContext", "Ptr", BGC_BMP, "Ptr*", &BGC_G)
    for gg in [FR_G, BASE_G, BGC_G] {
        DllCall("gdiplus\GdipSetSmoothingMode", "Ptr", gg, "Int", 4)        ; сглаживание
        DllCall("gdiplus\GdipSetTextRenderingHint", "Ptr", gg, "Int", 4)    ; сглаженный текст (ClearType на прозрачном не годится)
        DllCall("gdiplus\GdipSetPixelOffsetMode", "Ptr", gg, "Int", 4)
        DllCall("gdiplus\GdipSetInterpolationMode", "Ptr", gg, "Int", (gg = FR_G) ? 5 : 7)
    }
    BuildBg()                                    ; частицы пересоздаёт Frame, когда сменился сезон
}

FreeSurface() {
    global SURF_DC, SURF_BM, SURF_OLD, FR_BMP, FR_G, BASE_BMP, BASE_G, BGC_BMP, BGC_G
    for gg in [FR_G, BASE_G, BGC_G]
        if gg
            DllCall("gdiplus\GdipDeleteGraphics", "Ptr", gg)
    for bm in [FR_BMP, BASE_BMP, BGC_BMP]
        if bm
            DllCall("gdiplus\GdipDisposeImage", "Ptr", bm)
    if SURF_DC {
        DllCall("SelectObject", "Ptr", SURF_DC, "Ptr", SURF_OLD)
        DllCall("DeleteObject", "Ptr", SURF_BM)
        DllCall("DeleteDC", "Ptr", SURF_DC)
    }
    FR_G := BASE_G := BGC_G := FR_BMP := BASE_BMP := BGC_BMP := SURF_DC := SURF_BM := SURF_OLD := 0
}

; фон панели: свой (custom-bg.* из настроек) или родной
BgFile() {
    f := IniRead(INI, "Main", "Bg", "")
    return (f != "" && FileExist(A_ScriptDir "\" f)) ? A_ScriptDir "\" f : A_ScriptDir "\macros-bg.png"
}

; фон: картинка "обложкой" + тёмный градиент + свечение цвета сверху, скруглённые углы, тонкая обводка
BuildBg() {
    global DG
    tb := 0, tg := 0
    DllCall("gdiplus\GdipCreateBitmapFromScan0", "Int", PX_W, "Int", PX_H, "Int", 0, "Int", 0xE200B, "Ptr", 0, "Ptr*", &tb)
    DllCall("gdiplus\GdipGetImageGraphicsContext", "Ptr", tb, "Ptr*", &tg)
    DllCall("gdiplus\GdipSetSmoothingMode", "Ptr", tg, "Int", 4)
    DllCall("gdiplus\GdipSetInterpolationMode", "Ptr", tg, "Int", 7)
    DllCall("gdiplus\GdipSetPixelOffsetMode", "Ptr", tg, "Int", 4)
    DllCall("gdiplus\GdipScaleWorldTransform", "Ptr", tg, "Float", ZK, "Float", ZK, "Int", 0)
    DG := tg
    bw := FW, bh := FH                            ; весь холст: панель или (на весь экран) весь монитор
    Box(0, 0, bw, bh, 0, ARGB(BG_DARK))
    if (IniRead(INI, "Main", "Bg", "") != "" && (im := BgImg()))
        DrawCover(im, 0, 0, bw, bh)
    dm := [[0.80, 0.93], [0.88, 0.97], [0.94, 0.99]][DIM]
    if FULL                                       ; на весь экран картинка сильно растянута - темнее, чтобы не резала глаз
        dm := [dm[1] + (1 - dm[1]) * 0.35, dm[2]]
    Box(0, 0, bw, bh, 0, [ARGB(BG_DARK, 255 * dm[1]), ARGB(BG_DARK, 255 * dm[2]), 1])

    if (sn := Sea()) {                            ; оттенок времени года сверху
        tint := ["A5D8FF", "F9A8D4", "FFD166", "F97316", "F0ABFC"][sn]
        tint := tint
        if (sn = 3)                               ; летом - солнце из правого верхнего угла
            Loop 7
                Ellipse(bw - 30 - A_Index * 22, -30 - A_Index * 22, A_Index * 44, A_Index * 44, ARGB("FFD166", 9))
        if (sn = 5)                               ; тянки, раскиданные по всему фону (на весь экран - больше)
            Loop 0
                Tyan(Floor(Rh(500 + A_Index) * 997), Rh(600 + A_Index) * bw, 40 + Rh(700 + A_Index) * (bh - 60)
                    , 44 + Rh(800 + A_Index) * 40, (Rh(900 + A_Index) - 0.5) * 60, 0.6)       ; на фоне - полупрозрачные
    }
    DllCall("gdiplus\GdipDeleteGraphics", "Ptr", tg)
    DG := BGC_G
    DllCall("gdiplus\GdipResetWorldTransform", "Ptr", DG)
    DllCall("gdiplus\GdipGraphicsClear", "Ptr", DG, "UInt", 0)
    if FULL {                                     ; на весь экран - фон целиком, панель - тёмным стеклом поверх
        DllCall("gdiplus\GdipDrawImageRectI", "Ptr", DG, "Ptr", tb, "Int", 0, "Int", 0, "Int", PX_W, "Int", PX_H)
        DllCall("gdiplus\GdipDisposeImage", "Ptr", tb)
        PanelXf(DG)
        Box(-6, -4, UI_W + 12, UI_H + 14, 22, ARGB("000000", 50))               ; мягкая тень
        Box(0, 0, UI_W, UI_H, 16, ARGB(BG_DARK))
    } else {                                      ; на окно - скруглённым прямоугольником со сглаживанием (обрезка по контуру дала бы "лесенку")
        tex := 0
        DllCall("gdiplus\GdipCreateTexture", "Ptr", tb, "Int", 0, "Ptr*", &tex)
        path := RRPath(0, 0, PX_W, PX_H, 16 * ZK)
        DllCall("gdiplus\GdipFillPath", "Ptr", DG, "Ptr", tex, "Ptr", path)
        DllCall("gdiplus\GdipDeletePath", "Ptr", path)
        DllCall("gdiplus\GdipDeleteBrush", "Ptr", tex)
        DllCall("gdiplus\GdipDisposeImage", "Ptr", tb)
        PanelXf(DG)
    }
    Box(0.5, 0.5, UI_W - 1, UI_H - 1, 15.5, 0, ARGB("FFFFFF", 26), 1)
    DllCall("gdiplus\GdipResetWorldTransform", "Ptr", DG)
}

; картинка фона: грузится заново, только если файл другой (путь, время или размер) - а не на каждый шаг растягивания
BgImg() {
    static key := "", im := 0
    f := BgFile(), k := f
    try k .= "|" FileGetTime(f) "|" FileGetSize(f)
    if (k != key || !im) {
        if im
            DllCall("gdiplus\GdipDisposeImage", "Ptr", im)
        im := LoadImg(f), key := k
    }
    return im
}

; картинка из файла без блокировки файла (через память) - фон можно сменить/удалить, пока панель работает
LoadImg(path) {
    try buf := FileRead(path, "RAW")
    catch
        return 0
    stm := DllCall("shlwapi\SHCreateMemStream", "Ptr", buf, "UInt", buf.Size, "Ptr")
    if !stm
        return 0
    im := 0, cp := 0, iw := 0, ih := 0
    DllCall("gdiplus\GdipCreateBitmapFromStream", "Ptr", stm, "Ptr*", &im)
    if im {
        DllCall("gdiplus\GdipGetImageWidth", "Ptr", im, "UInt*", &iw)
        DllCall("gdiplus\GdipGetImageHeight", "Ptr", im, "UInt*", &ih)
        DllCall("gdiplus\GdipCloneBitmapAreaI", "Int", 0, "Int", 0, "Int", iw, "Int", ih, "Int", 0xE200B, "Ptr", im, "Ptr*", &cp)
        DllCall("gdiplus\GdipDisposeImage", "Ptr", im)
    }
    ObjRelease(stm)
    return cp
}

Img(path) {                                    ; логотипы и т.п. - грузятся один раз
    static cache := Map()
    if !cache.Has(path)
        cache[path] := LoadImg(path)
    return cache[path]
}

; ---------- рисование (всё в единицах макета; масштаб - через преобразование) ----------
ARGB(rgb, a := 255) => ((Min(255, Max(0, Round(a))) << 24) | Integer("0x" (OVTINT ? GameTint(rgb) : rgb)))

; цвет частицы в игре -> оттенок акцента той же светлоты: белое остаётся белым, светлое - пастелью,
; тёмное - тёмным оттенком. У блёклого акцента (белый, серый) светлота тянется к его собственной.
GameTint(c) {
    static memo := Map(), key := "", Ha := 0, Sa := 0, La := 0, pull := 0, all := Map()
    if (key !== OVTINT) {                           ; за кадр цвет меняется (падает / след) - у каждого своя память
        key := OVTINT, acc := SubStr(key, 2), pull := (SubStr(key, 1, 1) = "!") ? 0.65 : 0
        if (all.Count > 24)
            all.Clear()
        if !all.Has(key)
            all[key] := Map()
        memo := all[key]
        r := Integer("0x" SubStr(acc, 1, 2)) / 255, g := Integer("0x" SubStr(acc, 3, 2)) / 255, b := Integer("0x" SubStr(acc, 5, 2)) / 255
        mx := Max(r, g, b), mn := Min(r, g, b), d := mx - mn
        La := (mx + mn) / 2
        Sa := d ? d / (1 - Abs(mx + mn - 1)) : 0
        Ha := !d ? 0 : (mx = r) ? (g - b) / d : (mx = g) ? (b - r) / d + 2 : (r - g) / d + 4
        if (Ha < 0)
            Ha += 6
    }
    if memo.Has(c)
        return memo[c]
    if (StrLen(c) != 6)
        return c
    r := Integer("0x" SubStr(c, 1, 2)) / 255, g := Integer("0x" SubStr(c, 3, 2)) / 255, b := Integer("0x" SubStr(c, 5, 2)) / 255
    L := (Max(r, g, b) + Min(r, g, b)) / 2
    L := Min(L, 1 - 0.14 * Sa)                      ; чистый белый (снег, блики) - светлая пастель акцента, иначе снег не меняется
    L += (La - L) * Max((1 - Sa) * 0.6, pull)
    ch := (1 - Abs(2 * L - 1)) * Sa, xx := ch * (1 - Abs(Mod(Ha, 2) - 1)), m := L - ch / 2   ; (не C: в AHK c и C - одна переменная)
    rgb := [[ch, xx, 0], [xx, ch, 0], [0, ch, xx], [0, xx, ch], [xx, 0, ch], [ch, 0, xx]][Min(5, Floor(Ha)) + 1]
    return memo[c] := Format("{:02X}{:02X}{:02X}", Round((rgb[1] + m) * 255), Round((rgb[2] + m) * 255), Round((rgb[3] + m) * 255))
}

MixARGB(c1, c2, t) {
    t := Min(1, Max(0, t)), res := 0
    Loop 4 {
        sh := (A_Index - 1) * 8
        v1 := (c1 >> sh) & 0xFF, v2 := (c2 >> sh) & 0xFF
        res |= Round(v1 + (v2 - v1) * t) << sh
    }
    return res
}

RRPath(x, y, w, h, r) {
    path := 0
    DllCall("gdiplus\GdipCreatePath", "Int", 0, "Ptr*", &path)
    r := Min(r, w / 2, h / 2)
    if (r <= 0) {
        DllCall("gdiplus\GdipAddPathRectangle", "Ptr", path, "Float", x, "Float", y, "Float", w, "Float", h)
        return path
    }
    d := 2 * r
    DllCall("gdiplus\GdipAddPathArc", "Ptr", path, "Float", x, "Float", y, "Float", d, "Float", d, "Float", 180, "Float", 90)
    DllCall("gdiplus\GdipAddPathArc", "Ptr", path, "Float", x + w - d, "Float", y, "Float", d, "Float", d, "Float", 270, "Float", 90)
    DllCall("gdiplus\GdipAddPathArc", "Ptr", path, "Float", x + w - d, "Float", y + h - d, "Float", d, "Float", d, "Float", 0, "Float", 90)
    DllCall("gdiplus\GdipAddPathArc", "Ptr", path, "Float", x, "Float", y + h - d, "Float", d, "Float", d, "Float", 90, "Float", 90)
    DllCall("gdiplus\GdipClosePathFigure", "Ptr", path)
    return path
}

; заливка: цвет ARGB или градиент [цвет1, цвет2, направление: 0 слева направо, 1 сверху вниз, 2 по диагонали]
MakeBrush(fill, x, y, w, h) {
    br := 0
    if IsObject(fill) {
        rc := Buffer(16)
        NumPut("Float", x - 1, "Float", y - 1, "Float", w + 2, "Float", h + 2, rc)
        DllCall("gdiplus\GdipCreateLineBrushFromRect", "Ptr", rc, "UInt", fill[1], "UInt", fill[2], "Int", fill[3], "Int", 3, "Ptr*", &br)
    } else
        DllCall("gdiplus\GdipCreateSolidFill", "UInt", fill, "Ptr*", &br)
    return br
}

; Видно ли то, что рисуется внутри вкладки (y, h - до прокрутки)? Всё, что за краем окна, не рисуем -
; раньше каждый кадр прокрутки/наведения перерисовывал всю длинную вкладку (~10 мс) и анимация дёргалась.
; Только для основы панели (DG = BASE_G) и не внутри поворота (там координаты свои);
; плашки и слой в игре могут влезть посреди отрисовки панели - их не трогаем.
global rotDepth := 0, cullY0 := 0, cullY1 := 99999
Vis(y, h) => !inContent || rotDepth || DG != BASE_G || (y + h >= cullY0 && y <= cullY1)

; скруглённый прямоугольник: заливка fill (0 - без) и обводка line толщиной lw (0 - без)
Box(x, y, w, h, r, fill, stroke := 0, lw := 1) {
    if !Vis(y - lw, h + 2 * lw)
        return
    path := RRPath(x, y, w, h, r)
    if fill {
        br := MakeBrush(fill, x, y, w, h)
        DllCall("gdiplus\GdipFillPath", "Ptr", DG, "Ptr", br, "Ptr", path)
        DllCall("gdiplus\GdipDeleteBrush", "Ptr", br)
    }
    if stroke {
        pen := 0
        if IsObject(stroke) {                     ; обводка градиентом
            sb := MakeBrush(stroke, x, y, w, h)
            DllCall("gdiplus\GdipCreatePen2", "Ptr", sb, "Float", lw, "Int", 0, "Ptr*", &pen)
            DllCall("gdiplus\GdipDeleteBrush", "Ptr", sb)
        } else
            DllCall("gdiplus\GdipCreatePen1", "UInt", stroke, "Float", lw, "Int", 0, "Ptr*", &pen)
        DllCall("gdiplus\GdipDrawPath", "Ptr", DG, "Ptr", pen, "Ptr", path)
        DllCall("gdiplus\GdipDeletePen", "Ptr", pen)
    }
    DllCall("gdiplus\GdipDeletePath", "Ptr", path)
}

; карточка-"стекло": мягкая тень, сверху чуть светлее, тонкий блик по верхнему краю, рамка
GlassCard(x, y, w, h, r := 14, stroke := 0, lw := 1) {
    PartHole(x, y, w, h)
    Box(x, y, w, h, r, ARGB(CARD), ARGB("FFFFFF", 30), 1)
}

Ellipse(x, y, w, h, fill) {
    if !Vis(y, h)
        return
    br := MakeBrush(fill, x, y, w, h)
    DllCall("gdiplus\GdipFillEllipse", "Ptr", DG, "Ptr", br, "Float", x, "Float", y, "Float", w, "Float", h)
    DllCall("gdiplus\GdipDeleteBrush", "Ptr", br)
}

EllipseLine(x, y, w, h, col, lw := 1) {
    if !Vis(y - lw, h + 2 * lw)
        return
    pen := 0
    DllCall("gdiplus\GdipCreatePen1", "UInt", col, "Float", lw, "Int", 0, "Ptr*", &pen)
    DllCall("gdiplus\GdipDrawEllipse", "Ptr", DG, "Ptr", pen, "Float", x, "Float", y, "Float", w, "Float", h)
    DllCall("gdiplus\GdipDeletePen", "Ptr", pen)
}

Line(x1, y1, x2, y2, col, lw := 1) {
    if !Vis(Min(y1, y2) - lw, Abs(y2 - y1) + 2 * lw)
        return
    pen := 0
    DllCall("gdiplus\GdipCreatePen1", "UInt", col, "Float", lw, "Int", 0, "Ptr*", &pen)
    DllCall("gdiplus\GdipDrawLine", "Ptr", DG, "Ptr", pen, "Float", x1, "Float", y1, "Float", x2, "Float", y2)
    DllCall("gdiplus\GdipDeletePen", "Ptr", pen)
}

; многоугольник с плавными углами (колпак)
; кисть для фигуры по точкам: цвет или градиент [цвет1, цвет2, направление] по рамке точек
PtsBrush(pts, col) {
    if !IsObject(col) {
        br := 0
        DllCall("gdiplus\GdipCreateSolidFill", "UInt", col, "Ptr*", &br)
        return br
    }
    x0 := y0 := 99999, x1 := y1 := -99999
    for pt in pts
        x0 := Min(x0, pt[1]), y0 := Min(y0, pt[2]), x1 := Max(x1, pt[1]), y1 := Max(y1, pt[2])
    return MakeBrush(col, x0, y0, Max(0.5, x1 - x0), Max(0.5, y1 - y0))
}

FillCurve(pts, col) {
    buf := Buffer(8 * pts.Length)
    for i, pt in pts
        NumPut("Float", pt[1], "Float", pt[2], buf, (i - 1) * 8)
    br := PtsBrush(pts, col)
    DllCall("gdiplus\GdipFillClosedCurve2", "Ptr", DG, "Ptr", br, "Ptr", buf, "Int", pts.Length, "Float", 0.35, "Int", 0)
    DllCall("gdiplus\GdipDeleteBrush", "Ptr", br)
}

DrawImg(im, x, y, w, h) => Vis(y, h) ? DllCall("gdiplus\GdipDrawImageRect", "Ptr", DG, "Ptr", im, "Float", x, "Float", y, "Float", w, "Float", h) : 0

; картинка "обложкой": пропорции сохраняются, лишнее за краем - поровну
DrawCover(im, x, y, w, h) {
    iw := 0, ih := 0, attr := 0
    DllCall("gdiplus\GdipGetImageWidth", "Ptr", im, "UInt*", &iw)
    DllCall("gdiplus\GdipGetImageHeight", "Ptr", im, "UInt*", &ih)
    if (iw < 1 || ih < 1)
        return
    sc := Max(w / iw, h / ih), dw := iw * sc, dh := ih * sc
    DllCall("gdiplus\GdipCreateImageAttributes", "Ptr*", &attr)
    DllCall("gdiplus\GdipSetImageAttributesWrapMode", "Ptr", attr, "Int", 3, "UInt", 0, "Int", 0)   ; без тёмной каймы по краям
    DllCall("gdiplus\GdipDrawImageRectRect", "Ptr", DG, "Ptr", im, "Float", x + (w - dw) / 2, "Float", y + (h - dh) / 2
        , "Float", dw, "Float", dh, "Float", 0, "Float", 0, "Float", iw, "Float", ih, "Int", 2, "Ptr", attr, "Ptr", 0, "Ptr", 0)
    DllCall("gdiplus\GdipDisposeImageAttributes", "Ptr", attr)
}

; шрифты: wt 0 - обычный, 1 - полужирный (Segoe UI Semibold), 2 - жирный
Font(size, wt := 0, fam := "") {
    static fonts := Map(), fams := Map()
    if (fam = "")
        fam := (wt = 1) ? "Segoe UI Semibold" : "Segoe UI"
    if (SubStr(fam, 1, 5) = "file:")                  ; файл заменили - превью новое
        fam .= FileStamp(SubStr(fam, 6))
    key := fam "|" size "|" wt
    if fonts.Has(key)
        return fonts[key]
    if !fams.Has(fam) {
        ff := 0
        if (SubStr(fam, 1, 5) = "file:")              ; шрифт прямо из файла (превью во «Флагах» › «Текст в игре»)
            ff := FileFamily(StrSplit(SubStr(fam, 6), "|")[1])
        else
            DllCall("gdiplus\GdipCreateFontFamilyFromName", "WStr", fam, "Ptr", 0, "Ptr*", &ff)
        if (!ff && fam = "Segoe UI Semibold")
            DllCall("gdiplus\GdipCreateFontFamilyFromName", "WStr", "Segoe UI", "Ptr", 0, "Ptr*", &ff)
        if !ff
            DllCall("gdiplus\GdipGetGenericFontFamilySansSerif", "Ptr*", &ff)
        fams[fam] := ff
    }
    f := 0
    DllCall("gdiplus\GdipCreateFont", "Ptr", fams[fam], "Float", size, "Int", (wt = 2) ? 1 : 0, "Int", 2, "Ptr*", &f)
    for st in [0, 1, 2, 3]                         ; у шрифта из файла может не быть обычного начертания (только жирное)
        if !f
            DllCall("gdiplus\GdipCreateFont", "Ptr", fams[fam], "Float", size, "Int", st, "Int", 2, "Ptr*", &f)
    if !f
        f := Font(size, wt)                        ; не вышло - обычный Segoe UI
    fonts[key] := f
    return f
}
FileStamp(path) {                                  ; "|время|размер" - узнать, что файл заменили
    try return "|" FileGetTime(path) "|" FileGetSize(path)
    return ""
}
; семейство из файла шрифта (GDI+ private collection; .otf с CFF GDI+ не умеет - тогда 0).
; Из памяти: открытый по имени файл GDI+ держит до выхода, и новый шрифт поверх него не ставился
FileFamily(path) {
    static cache := Map(), mem := []
    key := path FileStamp(path)
    if cache.Has(key)
        return cache[key]
    col := 0, ff := 0, n := 0, got := 0, b := 0
    try b := FileRead(path, "RAW")
    DllCall("gdiplus\GdipNewPrivateFontCollection", "Ptr*", &col)
    if (b && b.Size)
        mem.Push(b)                                ; GDI+ читает шрифт прямо отсюда - память не отпускать
    if (col && b && b.Size && !DllCall("gdiplus\GdipPrivateAddMemoryFont", "Ptr", col, "Ptr", b, "Int", b.Size)) {
        DllCall("gdiplus\GdipGetFontCollectionFamilyCount", "Ptr", col, "Int*", &n)
        if n
            DllCall("gdiplus\GdipGetFontCollectionFamilyList", "Ptr", col, "Int", 1, "Ptr*", &ff, "Int*", &got)
    }
    return cache[key] := ff                        ; коллекцию не удаляем - семейство живёт в ней
}

; align: 0 слева, 1 по центру, 2 справа; по высоте всегда по центру; не влезло - многоточие
TxtFmt(align) {
    static fmts := Map()
    if !fmts.Has(align) {
        f := 0
        DllCall("gdiplus\GdipCreateStringFormat", "Int", 0x1000, "Int", 0, "Ptr*", &f)   ; без переноса строк
        DllCall("gdiplus\GdipSetStringFormatAlign", "Ptr", f, "Int", align)
        DllCall("gdiplus\GdipSetStringFormatLineAlign", "Ptr", f, "Int", 1)
        DllCall("gdiplus\GdipSetStringFormatTrimming", "Ptr", f, "Int", 3)
        fmts[align] := f
    }
    return fmts[align]
}

Txt(str, x, y, w, h, col, size, wt := 0, align := 0, fam := "") {
    if !Vis(y, h)
        return
    rc := Buffer(16), br := 0
    NumPut("Float", x, "Float", y, "Float", w, "Float", h, rc)
    if IsObject(col)                              ; текст градиентом [цвет1, цвет2, направление]
        br := MakeBrush(col, x, y, w, h)
    else
        DllCall("gdiplus\GdipCreateSolidFill", "UInt", col, "Ptr*", &br)
    DllCall("gdiplus\GdipDrawString", "Ptr", DG, "WStr", String(str), "Int", -1, "Ptr", Font(size, wt, fam), "Ptr", rc, "Ptr", TxtFmt(align), "Ptr", br)
    DllCall("gdiplus\GdipDeleteBrush", "Ptr", br)
}

TxtW(str, size, wt := 0, fam := "") {
    rc := Buffer(16, 0), out := Buffer(16, 0)
    NumPut("Float", 0, "Float", 0, "Float", 2000, "Float", 200, rc)
    DllCall("gdiplus\GdipMeasureString", "Ptr", DG, "WStr", String(str), "Int", -1, "Ptr", Font(size, wt, fam)
        , "Ptr", rc, "Ptr", TxtFmt(0), "Ptr", out, "Ptr", 0, "Ptr", 0)
    return NumGet(out, 8, "Float")
}

; значок из шрифта Windows (Segoe MDL2 Assets есть и на 10, и на 11)
Icon(code, x, y, w, h, col, size) => Txt(Chr(code), x, y, w, h, col, size, 0, 1, "Segoe MDL2 Assets")

; ---------- плавные переходы ----------
; Anim(ключ, куда) - текущее значение, которое само плавно едет к цели (наведение, переключатели, вкладки, прокрутка)
global AN := Map()
Anim(key, target) {
    global animBusy
    if !AN.Has(key)
        AN[key] := [target, target]
    a := AN[key]
    a[2] := target
    if (Abs(a[1] - target) > 0.002)
        animBusy := true
    return a[1]
}
StepAnims(dt) {
    f := 1 - Exp(-dt / 65)
    for key, a in AN
        a[1] := (Abs(a[2] - a[1]) < 0.002) ? a[2] : a[1] + (a[2] - a[1]) * f
}

; ---------- кликабельные места ----------
; x, y, w, h - в единицах окна; внутри вкладки - с учётом прокрутки и только видимая часть
AddHit(x, y, w, h, id, fn := 0, hint := "", rfn := 0) {
    if inContent {
        hk := (cpos := InStr(id, ":")) ? SubStr(id, 1, cpos - 1) : id   ; для поиска: где на вкладке эта кнопка (сегменты - целиком)
        hm := CTRLR[rTab]
        if hm.Has(hk) {
            hr := hm[hk], x2 := Max(hr[1] + hr[3], x + w), y2 := Max(hr[2] + hr[4], y + h)
            hr[1] := Min(hr[1], x), hr[2] := Min(hr[2], y), hr[3] := x2 - hr[1], hr[4] := y2 - hr[2]
        } else
            hm[hk] := [x, y, w, h]
        y -= scrollNow
        y1 := Max(y, VIEW_Y), y2 := Min(y + h, VIEW_Y + ViewH())
        if (y2 <= y1)
            return
        y := y1, h := y2 - y1
    } else
        y += hitDY
    HITS_NEW.Push({x: x, y: y, w: w, h: h, id: id, fn: fn, hint: hint, rfn: rfn})
}

HitAt(ux, uy) {
    hs := HITS, i := hs.Length
    while (i >= 1) {
        ht := hs[i]
        if (ux >= ht.x && ux < ht.x + ht.w && uy >= ht.y && uy < ht.y + ht.h)
            return ht
        i--
    }
    return 0
}

HoverT(id) => Anim("h:" id, (hoverId = id) ? 1 : 0)   ; 0..1 - насколько "наведено"

; ---------- перерисовка ----------
Invalidate() {
    global baseDirty := true
    EnsureFrame()
}

EnsureFrame() {
    global frameOn
    if (!uiReady || frameOn)
        return
    frameOn := true
    SetTimer Frame, 10
}

; анимации, которые идут сами (снег, пульс кнопки, идущий спам/клик)
; пока активен Roblox, а панель не закреплена поверх - её не видно, кадры не рисуем (StatTick запустит снова)
LiveFx() => (Sea() || MASTER || spamming || clicking || LIVELY) &&(PIN || !WinActive("ahk_exe " RB_EXE))

FxActive() {
    if (hlT && A_TickCount - hlT < HL_MS)         ; подсветка найденного поиском
        return true
    if BURSTS.Length                              ; искорки от клика - на 64 кадрах
        return true
    for row, t0 in fxT
        if (A_TickCount - t0 < 450)
            return true
    return false
}

; карточка комбо вспыхивает при нажатии (как раньше мигали кнопки панели)
Fx(row) {
    fxT[row] := A_TickCount
    EnsureFrame()
}

; Таймеры AHK срабатывают только на "тиках" Windows - каждые 15,6 мс (timeBeginPeriod на них не влияет, проверено).
; Поэтому период надо брать чуть МЕНЬШЕ нужного: 10 -> каждый тик (64 к/с), 20 -> через тик (32 к/с).
; Было 15 / 40: 15 часто проскакивал тик (кадры 16 и 31 мс вперемешку - рывки), 40 давал 47 мс (21 к/с).
Frame() {
    global frameOn, lastFrame, baseDirty, animBusy, needSurface, needBg, sizeStale
    if !PanelShown() {
        SetTimer Frame, 0
        frameOn := false, lastFrame := 0
        return
    }
    t := A_TickCount, dt := lastFrame ? Min(t - lastFrame, 100) : 16
    lastFrame := t
    if (Sea() != partsSea) {                     ; сменили время года (или наступил новый месяц при "авто")
        InitParts()
        needBg := true
    }
    if needSurface {
        needSurface := false, needBg := false, sizeStale := false
        MakeSurface()
        if (!FULL && gripY = "")                   ; пока тянут уголок - окно не двигать
            FitPanel()
        baseDirty := true
    }
    if needBg {
        needBg := false
        BuildBg()
        baseDirty := true
    }
    if animBusy
        StepAnims(dt)
    if (baseDirty || animBusy) {
        baseDirty := false, animBusy := false
        RenderBase()
    }
    if partsSea
        StepParts(dt)
    Compose()
    ; переходы - 64 кадра/с, остальное (снег, пульс) - 32, а когда активен Roblox - 16 (см. выше про тики)
    period := (animBusy || baseDirty || needSurface || FxActive()) ? 10
        : LiveFx() ? (WinActive("ahk_exe " RB_EXE) ? 50 : 20) : 0
    if !period {
        SetTimer Frame, 0
        frameOn := false, lastFrame := 0
    } else
        SetTimer Frame, period
}

; панель стала больше - целиком оставить на экране (раньше низ и правый край уходили за монитор)
FitPanel() {
    global ulwPt
    if IsObject(ulwPt) {
        wx := ulwPt[1], wy := ulwPt[2]
        if (ulwPt.Length > 2)                      ; вышли из "на весь экран" - размер, который был до него
            ww := ulwPt[3], wh := ulwPt[4]
    } else
        WinGetPos(&wx, &wy, &ww, &wh, "ahk_id " g.Hwnd)
    if (IsSet(ww) && PX_W <= ww && PX_H <= wh)     ; не выросла - стоит, где поставили
        return
    MonitorGetWorkArea(PanelMon(), &wl, &wt, &wr, &wb)
    nx := Max(wl, Min(wx, wr - PX_W)), ny := Max(wt, Min(wy, wb - PX_H))
    if (nx = wx && ny = wy)
        return
    ulwPt := [nx, ny]
    try IniWrite nx, INI, "Main", "PosX"
    try IniWrite ny, INI, "Main", "PosY"
}

; кадр = основа + анимация поверх -> на экран
; sizeStale: размер уже сменили (на весь экран / обратно), а холст ещё старый - такой кадр не копировать и не показывать
Compose() {
    global DG, ulwPt
    wasC := A_IsCritical
    Critical
    if sizeStale
        return Critical(wasC)
    DllCall("gdiplus\GdipFlush", "Ptr", BASE_G, "Int", 1)
    DllCall("RtlMoveMemory", "Ptr", SURF_BITS, "Ptr", BASE_BUF.Ptr, "UPtr", PX_W * PX_H * 4)
    Critical wasC
    DG := FR_G
    PanelXf(DG)
    DrawOverlay()
    DllCall("gdiplus\GdipResetWorldTransform", "Ptr", DG)
    sz := Buffer(8), src := Buffer(8, 0), bl := Buffer(4), dst := 0
    NumPut("Int", PX_W, "Int", PX_H, sz)
    NumPut("UChar", 0, "UChar", 0, "UChar", Round(255 * (100 - OPAC) / 100), "UChar", 1, bl)   ; AC_SRC_OVER + общая прозрачность панели
    Critical
    if sizeStale
        return Critical(wasC)
    if IsObject(ulwPt) {                           ; вошли/вышли из "на весь экран" - окно встаёт на новое место
        dst := Buffer(8)
        NumPut("Int", ulwPt[1], "Int", ulwPt[2], dst)
        ulwPt := 0
    }
    DllCall("UpdateLayeredWindow", "Ptr", g.Hwnd, "Ptr", 0, "Ptr", dst, "Ptr", sz, "Ptr", SURF_DC, "Ptr", src
        , "UInt", 0, "Ptr", bl, "UInt", 2)
    Critical wasC
}

RenderBase() {
    global HOLES_NEW, DG, HITS, HITS_NEW, inContent, scrollNow, contentH, cardR, chipR, hoverId, hoverHint, baseDirty, animBusy
    DG := BASE_G
    DllCall("gdiplus\GdipResetWorldTransform", "Ptr", DG)
    DllCall("gdiplus\GdipSetCompositingMode", "Ptr", DG, "Int", 1)
    DllCall("gdiplus\GdipDrawImageRectI", "Ptr", DG, "Ptr", BGC_BMP, "Int", 0, "Int", 0, "Int", PX_W, "Int", PX_H)
    DllCall("gdiplus\GdipSetCompositingMode", "Ptr", DG, "Int", 0)
    PanelXf(DG)
    HITS_NEW := [], cardR := Map(), chipR := Map(), HOLES_NEW := []
    AddHit(0, 0, UI_W, HDR_H, "drag")
    DrawHeader()
    ShiftDown(SB_H)                                ; кнопка вкл/выкл и вкладки - ниже строки поиска
    DrawMaster()
    DrawTabs()
    ShiftDown(-SB_H)
    ; вкладка - со сдвигом прокрутки и обрезкой по окну просмотра
    tab := curTab                                 ; смена вкладки может прийти посреди отрисовки - берём одну
    global rTab := tab, secOpen := ""
    CTRLR[tab] := Map(), ANCH[tab] := Map()
    scrollNow := Anim("sc" tab, scrollTo[tab])
    global cullY0 := scrollNow + VIEW_Y - 4, cullY1 := scrollNow + VIEW_Y + ViewH() + 4   ; видимая полоса вкладки (для Vis)
    st := 0
    DllCall("gdiplus\GdipSaveGraphics", "Ptr", DG, "UInt*", &st)
    DllCall("gdiplus\GdipSetClipRect", "Ptr", DG, "Float", 0, "Float", VIEW_Y, "Float", UI_W, "Float", ViewH(), "Int", 0)
    DllCall("gdiplus\GdipTranslateWorldTransform", "Ptr", DG, "Float", 0, "Float", -scrollNow, "Int", 0)
    inContent := true
    y0 := VIEW_Y + 16                            ; запас сверху: украшения первой карточки (наклейка, шапка снега) не обрезаются
    global COLX := 14, COLN := 1, COLY := [y0, y0, y0], COLMX := 0
    yEnd := (FULL && MODAL = "mont") ? y0 : (tab = 1) ? DrawBinds(y0) : (tab = 2) ? DrawMonitor(y0) : (tab = 4) ? DrawFlags(y0) : (tab = 5) ? DrawFonts(y0)
        : (tab = 6) ? DrawDecor(y0) : (tab = 7) ? DrawHome(y0) : DrawSettings(y0)
    inContent := false
    yLast := yEnd, yEnd := Max(yEnd, COLMX)
    DllCall("gdiplus\GdipRestoreGraphics", "Ptr", DG, "UInt", st)
    if (secOpen != "" && ANCH[tab].Has(secOpen))      ; последний раздел - до конца вкладки
        ANCH[tab][secOpen][2] := yLast - ANCH[tab][secOpen][1]
    contentH := yEnd - VIEW_Y + 12
    mxs := Max(0, contentH - ViewH())
    if (scrollTo[tab] > mxs && !(FULL && MODAL = "mont")) {                      ; панель стала выше / вкладка короче
        scrollTo[tab] := mxs
        animBusy := true
    }
    ApplyJump(tab)                                  ; выбрали результат поиска - прокрутить к нему
    DrawScrollbar()
    DrawFooter()
    if searchOpen
        DrawSearch()
    if (MODAL != "")
        DrawModal()
    HITS := HITS_NEW
    global HOLES := HOLES_NEW
    if mouseIn {                                   ; под мышью теперь другое (прокрутили, сменили вкладку)
        ht := HitAt(mouseX, mouseY), nid := ht ? ht.id : ""
        if (nid != hoverId)
            hoverId := nid, hoverHint := ht ? ht.hint : "", baseDirty := true
    }
}

; ---------- шапка ----------
DrawHeader() {
    Avatar(14, 11, 26)
    tw := TxtW("PomiTrap", 16, 1)
    PartHole(46, 8, tw + 44, 32), PartHole(UI_W - 172, 8, 160, 32), PartHole(0, UI_H - FOOT_H, UI_W, FOOT_H)
    Txt("PomiTrap", 48, 9, tw + 8, 30, [ARGB("FFFFFF"), ARGB(ACC_L), 0], 16, 1)
    if TRIAL {                                     ; пробная версия - сколько осталось (вместо номера версии)
        bx := 48 + tw + 6, bw := Min(72, UI_W - 175 - bx)  ; правее - кнопки шапки; не влезает "проба" - только время
        Box(bx, 17, bw, 15, 7.5, ARGB("FB923C", 55), ARGB("FB923C", 170), 1)
        Txt((bw >= 66 ? "проба " : "") TrialLeftStr(), bx, 17, bw, 15, ARGB("FDBA74"), 9, 1, 1)
        AddHit(bx, 17, bw, 15, "trialb", 0, "Пробная версия: осталось " TrialLeftStr())
    } else {
        Box(48 + tw + 6, 17, 28, 15, 7.5, ARGB(ACCENT, 70), ARGB(ACCENT, 170), 1)
        Txt("v" APP_VER, 48 + tw + 6, 17, 28, 15, ARGB(ACC_L), 9.5, 1, 1)
    }
    HdrBtn("find", UI_W - 170, 0xE721, () => searchOpen ? CloseSearch() : OpenSearch(), "Найти настройку: громкость, тянки, спам… (Ctrl+F)", searchOpen)
    HdrBtn("pin", UI_W - 138, PIN ? 0xE840 : 0xE718, () => TogglePin()
        , PIN ? "Открепить: обычное окно" : "Закрепить поверх всех окон (и поверх игры в окне)", PIN)
    HdrBtn("full", UI_W - 106, FULL ? 0xE73F : 0xE740, () => ToggleFull()
        , FULL ? "Обычное окно (F11 или Esc)" : "На весь экран (F11)", FULL)
    HdrBtn("min", UI_W - 74, 0xE921, () => g.Minimize(), "Свернуть в панель задач")
    HdrBtn("close", UI_W - 42, 0xE8BB, () => HidePanel()
        , "Спрятать в трей" ShortKey("ht") " — макрос продолжит работать")
}

; поле поиска: появляется под шапкой по лупе или Ctrl+F (рисует DrawSearch), список результатов - под ним
SRCH_Y() => HDR_H + 2
DrawSearchBar() {
    x := UI_W - 14 - CNT_W, y := SRCH_Y(), w := CNT_W, h := 30
    PartHole(x, y, w, h)
    Box(x, y, w, h, 10, ARGB("0F0F11"), ARGB(ACC_L, 200), 1.2)
    Icon(0xE721, x + 2, y, 30, h, ARGB(ACC_L), 10.5)
    q := searchQ, tw := TxtW(q "|", 12) - TxtW("|", 12)   ; (так учитываются пробелы в конце)
    while (tw > w - 76 && StrLen(q) > 1)          ; длинный запрос - видно конец
        q := SubStr(q, 2), tw := TxtW(q "|", 12) - TxtW("|", 12)
    if (q = "")
        Txt("Пиши, что найти…", x + 32, y, w - 70, h, ARGB(TEXT2), 11.5)
    else
        Txt(q, x + 28, y, w - 60, h, ARGB(TEXT1), 12)
    Box(x + 29 + Max(tw, 0), y + 7, 1.6, 16, 0.8, ARGB(ACC_L))   ; курсор
    AddHit(x, y, w - 32, h, "sfield", 0, "Пиши, что ищешь · ↑↓ — выбрать · Enter — перейти · Esc — закрыть")
    hv := HoverT("sclear")
    Box(x + w - 28, y + 4, 22, 22, 6, ARGB("FFFFFF", 24 * hv))
    Icon(0xE711, x + w - 28, y + 4, 22, 22, MixARGB(ARGB(TEXT2), ARGB("FFFFFF"), hv), 9)
    AddHit(x + w - 28, y + 4, 22, 22, "sclear", () => (searchQ != "") ? SetSearchQ("") : CloseSearch()
        , (searchQ != "") ? "Стереть" : "Закрыть поиск (Esc)")
}

; сдвинуть рисование и клики вниз (кнопка вкл/выкл и вкладки стоят под строкой поиска)
ShiftDown(dy) {
    global hitDY
    hitDY += dy
    DllCall("gdiplus\GdipTranslateWorldTransform", "Ptr", DG, "Float", 0, "Float", dy, "Int", 0)
}

HdrBtn(id, x, glyph, fn, hint, active := false) {
    hv := HoverT(id)
    if (id = "close")
        Box(x, 10, 28, 28, 8, ARGB(RED, 230 * hv))
    else
        Box(x, 10, 28, 28, 8, ARGB("FFFFFF", 24 * hv + (active ? 22 : 0)), active ? ARGB(ACCENT, 160) : 0, 1)
    col := active ? ARGB(ACC_L) : MixARGB(ARGB(TEXT2), ARGB("FFFFFF"), hv)
    Icon(glyph, x, 10, 28, 28, col, 11)
    AddHit(x, 10, 28, 28, id, fn, hint)
}

; аватарка - картинка из иконки pomimakro в круге
Avatar(x, y, d) {
    static av := 0, aw := 0, ah := 0, tried := false
    if !tried {
        tried := true
        hi := DllCall("LoadImage", "Ptr", 0, "Str", A_ScriptDir "\pomimakro.ico", "UInt", 1, "Int", 64, "Int", 64, "UInt", 0x10, "Ptr")
        if hi {
            DllCall("gdiplus\GdipCreateBitmapFromHICON", "Ptr", hi, "Ptr*", &av)
            DllCall("DestroyIcon", "Ptr", hi)
            DllCall("gdiplus\GdipGetImageWidth", "Ptr", av, "UInt*", &aw)
            DllCall("gdiplus\GdipGetImageHeight", "Ptr", av, "UInt*", &ah)
        }
    }
    if (av && aw && ah) {
        br := 0
        DllCall("gdiplus\GdipCreateTexture", "Ptr", av, "Int", 0, "Ptr*", &br)
        DllCall("gdiplus\GdipTranslateTextureTransform", "Ptr", br, "Float", x, "Float", y, "Int", 0)
        DllCall("gdiplus\GdipScaleTextureTransform", "Ptr", br, "Float", d / aw, "Float", d / ah, "Int", 0)
        DllCall("gdiplus\GdipFillEllipse", "Ptr", DG, "Ptr", br, "Float", x, "Float", y, "Float", d, "Float", d)
        DllCall("gdiplus\GdipDeleteBrush", "Ptr", br)
    } else
        Ellipse(x, y, d, d, ARGB(ACCENT))
    EllipseLine(x, y, d, d, ARGB(ACC_L, 230), 1.5)
    AvatarDecor(x, y, d)
}

; ---------- большая кнопка вкл/выкл ----------
DrawMaster() {
    x := 14, y := 54, w := CNT_W, h := 66
    hv := HoverT("master"), on := Anim("master", MASTER ? 1 : 0)
    GlassCard(x, y, w, h, 16, MixARGB(ARGB("FFFFFF", 26 + 30 * hv), ARGB(ACCENT, 150 + 70 * hv), on), 1.2)

    ox := 26, oy := 65, d := 44                    ; шар-кнопка (центр 48, 87 - там же пульс в DrawOverlay)
    if (on > 0.01)
        on := on
    Ellipse(ox, oy, d, d, [MixARGB(ARGB("2A2A2E"), ARGB(ACC_HI), on), MixARGB(ARGB("151518"), ARGB(ACCENT), on), 2])
    EllipseLine(ox, oy, d, d, MixARGB(ARGB("FFFFFF", 40), ARGB(ACC_L, 220), on), 1.2)

    Icon(0xE7E8, ox, oy + 1, d, d, MixARGB(ARGB(TEXT3), ARGB(ON_ACC), on), 17)
    Txt(MASTER ? "Трап включён" : "Трап выключен", 82, 62, 196, 24, ARGB(TEXT1), 15.5, 1)
    Txt(MASTER ? PROF_NAMES[PROF] : "Бинды не срабатывают", 82, 86, 196, 18, ARGB(MASTER ? ACC_L : TEXT3), 11.5)
    AddHit(x, y, w, h, "master", () => ToggleMaster(), "Включить / выключить все бинды сразу")

    KeyChip("mt", x + w - 72, 72, 60, 30)
    Decor(x, y, w, 7)
}

; ---------- вкладки ----------
DrawTabs() {
    x := 14, y := 128, w := CNT_W, h := 38
    if FULL                                        ; на весь экран - справа от кнопки вкл/выкл, крупнее
        x := 14 + CNT_W + COLGAP, y := 54, w := 2 * CNT_W + COLGAP, h := 66
    PartHole(x, y, w, h)
    Box(x, y, w, h, 12, ARGB(CARD), ARGB("FFFFFF", 30), 1)
    ; 6 вкладок; номера по порядку появления (4 - "Флаги", 5 - "Шрифт", 6 - "Оформление", до v80 "Украшения"), на экране "Настройки" - последней.
    ; Ширина - по длине названия (поровну не влезает "Настройки"), остаток делится поровну.
    ; С 6-й вкладкой значки в полосе не влезают (344 ед.) - только названия; значки остались в поиске (TAB_ICONS).
    ; 7 - "Главная" (15 дек: запуск Roblox и музыка) - первой в полосе; с 7 вкладками шрифт 10, а не 10.5
    TAB_FS := FULL ? 13 : 10
    order := [7, 1, 2, 4, 5, 6, 3]
    tabs := ["Бинды", "Монитор", "Настройки", "Флаги", "Шрифт", "Оформление", "Главная"]
    hints := ["Кнопки, комбо, спам и автокликер", "Что сейчас происходит: скорость, график, счётчики"
        , "Размер, клавиши, плашки, фон, обновления", "FastFlags (как в Fishstrap): графика и свои флаги"
        , "Шрифт для всего текста в Roblox — как у Minecraft, Starborn и других"
        , "Цвет панели, тянки и снег на ней, темы плашек, фигурка и визуалы в Roblox"
        , "Запуск Roblox"]
    need := [], sum := 0
    for k, i in order
        need.Push(TxtW(tabs[i], TAB_FS) + 8), sum += need[k]   ; не жирным - иначе вкладки не влезают
    extra := (w - sum) / order.Length, tx := [], acc := 0, pos := 1   ; не влезает - все чуть уже, но в полосе
    for k, i in order {
        tx.Push([acc, need[k] + extra]), acc += need[k] + extra
        pos := (i = curTab) ? k : pos
    }
    px := Anim("tab", tx[pos][1]), pw := Anim("tabw", tx[pos][2])
    Box(x + px + 3, y + 3, pw - 6, h - 6, 9, ARGB(ACCENT))
    for k, i in order {
        t := tabs[i], id := "tab" i, hv := HoverT(id), act := (curTab = i)
        col := act ? ARGB(ON_ACC) : MixARGB(ARGB(TEXT2), ARGB(TEXT1), hv)
        Txt(t, x + tx[k][1] - 2, y, tx[k][2] + 4, h, col, TAB_FS, 0, 1)
        AddHit(x + tx[k][1], y, tx[k][2], h, id, SetTab.Bind(i), hints[i])
    }
}

; ---------- элементы ----------
; клавиша-"чип": кнопка запуска (цветная), скилл/клавиша (тёмная), не назначено, "жми…"
KeyChip(slot, x, y, w, h, id := "") {
    trig := IsTrigger(slot)
    lbl := (slot = capturing) ? "жми…" : (B[slot] = "") ? "нет" : MOUSE_SHORT.Has(B[slot]) ? MOUSE_SHORT[B[slot]] : B[slot "n"]
    kind := (slot = capturing) ? "cap" : (B[slot] = "") ? "empty" : trig ? "acc" : "key"
    hint := trig ? "Кнопка запуска · клик — назначить (клавиша или боковушка мыши), ПКМ — убрать"
        : (slot = "sk") ? "Какую клавишу спамить · клик — назначить"
        : (SubStr(slot, -1) = "a") ? "Первый скилл · клик — назначить клавишу"
        : "Второй скилл (тыкается 1,5 с, пока игра не примет) · клик — назначить"
    Chip(id != "" ? id : slot, x, y, w, h, lbl, kind, () => StartCapture(slot), hint, trig ? () => ClearBind(slot) : 0)
    chipR[slot] := [x, y - (inContent ? scrollNow : 0), w, h]
}

Chip(id, x, y, w, h, lbl, kind, fn, hint, rfn := 0) {
    hv := HoverT(id)
    if (kind = "cap") {
        Box(x, y, w, h, 9, [ARGB(ACC_HI), ARGB(ACCENT), 1], ARGB(ACC_L), 1.2)
        Txt(lbl, x, y, w, h, ARGB(ON_ACC), 12.5, 1, 1)
    } else if (kind = "acc") {
        Box(x, y, w, h, 9, MixARGB(ARGB("26262C"), ARGB("34343C"), hv))
        Txt(lbl, x + 4, y, w - 8, h, ARGB(TEXT1), 12.5, 1, 1)
    } else if (kind = "empty") {
        Box(x, y, w, h, 9, ARGB("1E1E23"))
        Txt(lbl, x, y, w, h, ARGB(TEXT3), 12, 0, 1)
    } else {
        Box(x, y, w, h, 9, MixARGB(ARGB("26262C"), ARGB("34343C"), hv)
            )
        Txt(lbl, x + 3, y, w - 6, h, ARGB(TEXT1), 13, 1, 1)
    }
    AddHit(x, y, w, h, id, fn, hint, rfn)
}

; переключатель (тумблер)
Toggle(id, x, y, on, fn, hint) {
    t := Anim("tg:" id, on ? 1 : 0), hv := HoverT(id)
    if (t > 0.01)                                 ; включён - светится
        t := t
    Box(x, y, 40, 22, 11, MixARGB(ARGB("33333A"), ARGB(ACCENT), t)
        )

    dk := (ON_ACC != "FFFFFF") ? t : 0            ; светлый акцент: на белой дорожке ручка тёмная
    Ellipse(x + 3 + 18 * t, y + 3, 16, 16, [MixARGB(ARGB("FFFFFF"), ARGB("2A2A2E"), dk)
        , MixARGB(MixARGB(ARGB("BDB6CC"), ARGB("E9E4F5"), Max(t, hv)), ARGB("151518"), dk), 1])
    AddHit(x - 4, y - 5, 48, 32, id, fn, hint)
}

; ряд из нескольких вариантов (выбранный - цветной, плашка плавно переезжает)
Seg(id, x, y, w, h, labels, cur, onPick, hint, onRight := 0, fs := 11.5) {
    n := labels.Length, sw := w / n
    Box(x, y, w, h, 9, ARGB("1E1E23"))
    if cur {
        px := Anim("seg:" id, (cur - 1) * sw)

        Box(x + px + 2, y + 2, sw - 4, h - 4, 7, [ARGB(ACC_HI), ARGB(ACCENT), 1], ARGB("FFFFFF", 40), 1)
    }
    Loop n {
        i := A_Index, sid := id ":" i, hv := HoverT(sid)
        if (i != cur && hv > 0.01)
            Box(x + (i - 1) * sw + 2, y + 2, sw - 4, h - 4, 7, ARGB("FFFFFF", 26 * hv))
        Txt(labels[i], x + (i - 1) * sw, y, sw, h, ARGB((i = cur) ? ON_ACC : TEXT2), fs, (i = cur) ? 1 : 0, 1)
        AddHit(x + (i - 1) * sw, y, sw, h, sid, onPick.Bind(i), hint, onRight ? onRight.Bind(i) : 0)
    }
}

; подпись слева + ряд вариантов справа (внутри карточки x..x+w)
SegRow(label, id, x, y, w, labels, cur, onPick, hint) {
    Txt(label, x + 14, y, 106, 26, ARGB(TEXT2), 11.5)
    Seg(id, x + 120, y, w - 134, 26, labels, cur, onPick, hint)
}

; кнопка "Старт/Стоп" у спама и автоклика
RunBtn(id, x, y, w, h, running, enabled, fn, hint) {
    hv := HoverT(id)
    if running
        Box(x, y, w, h, 9, [ARGB(ACC_HI), ARGB(ACCENT), 1], ARGB(ACC_L, 220), 1.2)
    else
        Box(x, y, w, h, 9, ARGB("FFFFFF", (enabled ? 14 : 6) + 18 * hv), ARGB("FFFFFF", 32 + 34 * hv), 1)
    col := running ? ARGB(ON_ACC) : enabled ? MixARGB(ARGB(TEXT1), ARGB("FFFFFF"), hv) : ARGB(TEXT3)
    Icon(running ? 0xE71A : 0xE768, x + 8, y, 18, h, col, 10.5)
    Txt(running ? "Стоп" : "Старт", x + 26, y, w - 30, h, col, 12, 1, 1)
    AddHit(x, y, w, h, id, fn, hint)
}

Btn(id, x, y, w, h, label, fn, hint, kind := "") {
    PartHole(x, y, w, h)
    hv := HoverT(id)
    if (kind = "danger") {
        Box(x, y, w, h, 10, ARGB(RED, 36 + 70 * hv), ARGB(RED, 150 + 90 * hv), 1)
        col := MixARGB(ARGB("FFB4B6"), ARGB("FFFFFF"), hv)
    } else if (kind = "primary") {                ; главная кнопка - залита акцентом и светится
        hv := hv
        Box(x, y, w, h, 10, [ARGB(MixColor(ACC_HI, "FFFFFF", 0.1 * hv)), ARGB(ACCENT), 1], ARGB("FFFFFF", 50 + 40 * hv), 1)
        col := ARGB(ON_ACC)
    } else {
        Box(x, y, w, h, 10, ARGB("FFFFFF", 14 + 18 * hv), ARGB("FFFFFF", 32 + 36 * hv), 1)
        col := MixARGB(ARGB(TEXT1), ARGB("FFFFFF"), hv)
    }
    Txt(label, x, y, w, h, col, 12, 1, 1)
    AddHit(x, y, w, h, id, fn, hint)
}

; снежная шапка на верхнем крае карточки (как у того макро, только пушистее)
SnowCap(x, y, w, seed) {
    Loop 3 {
        i := A_Index
        cw := 30 + Mod(seed * 31 + i * 17, 26)
        cx := x + 18 + Mod(seed * 97 + i * 131, Round(w - cw - 36))
        Ellipse(cx, y - 3, cw, 7.5, ARGB("DCE6F7", 235))
        Ellipse(cx + cw * 0.12, y - 5.5, cw * 0.5, 8, ARGB("FFFFFF", 250))
        Ellipse(cx + cw * 0.5, y - 4.5, cw * 0.38, 7, ARGB("FFFFFF", 245))
    }
}

; карточка строки: фон, заголовок, состояние справа
CardBox(row, x, y, w, h, title, status, scol, seed) {
    active := (row = "s" && spamming) || (row = "c" && clicking)
    GlassCard(x, y, w, h, 14, ARGB(active ? ACCENT : "FFFFFF", active ? 160 : 24))
    TyanUnder(x, y, w, h, seed)
    Txt(title, x + 16, y + 10, 200, 18, ARGB(TEXT3), 10.5, 1)
    if (scol != TEXT3 && scol != OK_CLR)
        Txt(status, x + w - 230, y + 10, 214, 18, ARGB(scol), 11, 0, 2)
    Decor(x, y, w, seed)
    cardR[row] := [x, y - scrollNow, w, h]
    Anchor("card:" row, y, h)
}

; ---------- вкладка "Бинды" ----------
DrawBinds(y) {
    if FULL {                                      ; профили во всю ширину, комбо в ряд, под ними спам, автокликер и график
        fw := 3 * CNT_W + 2 * COLGAP
        PartHole(14, y, fw, 34)
        Seg("prof", 14, y, fw, 34, PROF_NAMES, PROF, (j) => SetProfile(j)
            , "Свой набор биндов под каждый фрукт · ПКМ — переименовать · клавиша смены — в Настройках", (j) => RenameProfile(j), 13)
        loop 3
            COLY[A_Index] := y + 34 + 14
        y := COLY[1]
        Loop COMBOS
            y := ComboCard(A_Index, y) + 14, y := ColTo(Mod(A_Index, 3) + 1, y, 14)
        y := ColTo(2, SpamCard(y) + 14, 14)
        y := ColTo(3, ClickCard(y) + 14, 14)
        Graph(COLX, y, CNT_W, 178)
        return y + 178
    }
    PartHole(14, y, CNT_W, 30)
    Seg("prof", 14, y, CNT_W, 30, PROF_NAMES, PROF, (j) => SetProfile(j)
        , "Свой набор биндов под каждый фрукт · ПКМ — переименовать · клавиша смены — в Настройках", (j) => RenameProfile(j))
    y += 30 + 12
    Loop COMBOS
        y := ComboCard(A_Index, y) + 10
    y := SpamCard(y) + 10
    return ClickCard(y)
}

RowStatus(row, trig) {
    if !MASTER
        return ["трап выключен", TEXT3]
    if OFF[row]
        return ["отключено", TEXT3]
    return (B[trig] = "") ? ["кнопка не назначена", WARN_CLR] : ["готово", OK_CLR]
}

ComboCard(i, y) {
    x := COLX, w := CNT_W, h := 114, row := "m" i
    st := RowStatus(row, row "t")
    CardBox(row, x, y, w, h, "КОМБО " i, st[1], st[2], i)
    ry := y + 34
    Toggle("tg" row, x + 14, ry + 5, !OFF[row], ToggleOff.Bind(row), "Включить / отключить это комбо (клавиша будет работать как обычно)")
    KeyChip(row "t", x + 64, ry, 104, 32)
    Txt("→", x + 170, ry, 18, 32, ARGB(TEXT3), 14, 0, 1)
    KeyChip(row "a", x + 190, ry, 44, 32)
    Txt("+", x + 236, ry, 16, 32, ARGB(TEXT3), 14, 0, 1)
    KeyChip(row "b", x + 254, ry, 44, 32)
    labels := [], cur := 0
    for j, v in XH_LIST
        labels.Push(String(v)), cur := (String(v) = String(B[row "h"])) ? j : cur
    SegRow("Держать 1-й, мс", "xh" i, x, y + 76, w, labels, cur, (j) => XhClick(i, XH_LIST[j])
        , "Сколько держать первый скилл, мс (если игра не ловит — больше)")
    return y + h
}

SpamCard(y) {
    x := COLX, w := CNT_W, h := 178
    st := spamming ? ["идёт · " B["sps"] "/с", ACC_L] : RowStatus("s", "st")
    CardBox("s", x, y, w, h, "СПАМ КЛАВИШИ", st[1], st[2], 4)
    ry := y + 34
    Toggle("tgs", x + 14, ry + 5, !OFF["s"], ToggleOff.Bind("s"), "Включить / отключить спам (клавиша будет работать как обычно)")
    KeyChip("st", x + 64, ry, 104, 32)
    Txt("→", x + 170, ry, 18, 32, ARGB(TEXT3), 14, 0, 1)
    KeyChip("sk", x + 190, ry, 44, 32)
    RunBtn("runs", x + w - 96, ry, 82, 32, spamming, MASTER && !OFF["s"]
        , () => spamming ? StopSpam() : OFF["s"] ? Tip("Строка отключена", "warn") : StartSpam(), "Запустить / остановить спам вручную")
    labels := [], cur := 0
    for j, v in SPS_LIST
        labels.Push(String(v)), cur := (String(v) = String(B["sps"])) ? j : cur
    SegRow("Скорость, /с", "sps", x, y + 76, w, labels, cur, (j) => SpsClick(SPS_LIST[j]), "Сколько нажатий в секунду")
    labels := [], cur := 0
    for j, v in SX_LIST
        labels.Push(v ? String(v) : "∞"), cur := (String(v) = String(B["sx"])) ? j : cur
    SegRow("Авто-стоп, с", "sx", x, y + 108, w, labels, cur, (j) => SxClick(SX_LIST[j]), "Через сколько секунд спам выключится сам (∞ — не выключать)")
    SegRow("Режим", "sm", x, y + 140, w, ["Вкл / выкл", "Держать"], (B["sm"] = "hold") ? 2 : 1
        , (j) => SetSpamMode(j = 2 ? "hold" : "toggle"), "Вкл/выкл — нажал и спамит; держать — спамит, пока держишь")
    return y + h
}

ClickCard(y) {
    x := COLX, w := CNT_W, h := FULL ? 178 : 146
    st := clicking ? ["кликает · " B["cps"] "/с", ACC_L] : RowStatus("c", "ct")
    CardBox("c", x, y, w, h, "АВТОКЛИКЕР", st[1], st[2], 5)
    ry := y + 34
    Toggle("tgc", x + 14, ry + 5, !OFF["c"], ToggleOff.Bind("c"), "Включить / отключить автокликер (клавиша будет работать как обычно)")
    KeyChip("ct", x + 64, ry, 104, 32)
    Txt("→", x + 170, ry, 18, 32, ARGB(TEXT3), 14, 0, 1)
    Chip("cb", x + 190, ry, 50, 32, ClickName(), "key", () => ToggleClickBtn(), "Чем кликать: левой или правой кнопкой мыши")
    RunBtn("runc", x + w - 96, ry, 82, 32, clicking, MASTER && !OFF["c"]
        , () => clicking ? StopClick() : OFF["c"] ? Tip("Строка отключена", "warn") : StartClick(), "Запустить / остановить автоклик вручную")
    labels := [], cur := 0
    for j, v in CPS_LIST
        labels.Push(String(v)), cur := (String(v) = String(B["cps"])) ? j : cur
    SegRow("Кликов, /с", "cps", x, y + 76, w, labels, cur, (j) => CpsClick(CPS_LIST[j]), "Сколько кликов в секунду")
    SegRow("Режим", "cm", x, y + 108, w, ["Держать", "Вкл / выкл"], (B["cm"] = "hold") ? 1 : 2
        , (j) => SetClickMode(j = 1 ? "hold" : "toggle"), "Держать — кликает, пока держишь; вкл/выкл — нажал и кликает")
    return y + h
}

; ---------- вкладка "Монитор" ----------
; ---------- запись экрана (вкладка «Монитор») ----------
; Снимает и сжимает отдельный помощник PomiRec.exe (только средства Windows), чтобы комбо и спам не ждали.
; Разговор - через общую память: числа по 4 байта, номера - как в комментарии перед Main в PomiRec.cs.
global RECD := {map: 0, p: 0, hp: 0, name: "PomiRec_" ProcessExist(), quit: false, noTill: 0, err: ""
    , on: false, wait: 0, save: false, ms: 0, kb: 0, done: 0, prev: 0, pw: 640, ph: 360, tick: false, drawT: 0, diskT: 0
    , src: IniInt("Rec", "Src", 0) ? 1 : 0, fmt: IniInt("Rec", "Fmt", 0) ? 1 : 0, mic: IniInt("Rec", "Mic", 0) ? 1 : 0
    , keys: IniInt("Rec", "Keys", IniInt("Main", "KeyView", 0)) ? 1 : 0, kbm: [0, 0], kg: [0, 0], kw: 0, kh: 0, ksig: "", kt: false
    , cam: false, camPos: Max(0, Min(3, IniInt("Rec", "CamPos", 3))), camSize: Max(0, Min(2, IniInt("Rec", "CamSize", 1))), camIdx: Max(0, Min(9, IniInt("Rec", "CamIdx", 0))), per: 100
    , list: [], scan: false, info: Map(), del: "", delT: 0}
RecGet(i) => NumGet(RECD.p, i * 4, "Int")
RecSet(i, v) => NumPut("Int", v, RECD.p, i * 4)
RecBusy() => RECD.on || RECD.wait || RECD.save
RecAlive() => RECD.hp && DllCall("WaitForSingleObject", "Ptr", RECD.hp, "UInt", 0) = 258
RecTime(ms) => (ms >= 3600000 ? ms // 3600000 ":" Format("{:02}", Mod(ms // 60000, 60)) : ms // 60000) ":" Format("{:02}", Mod(ms // 1000, 60))
RecMb(kb) => kb >= 1048576 ? Round(kb / 1048576, 1) " ГБ" : (kb >= 1024 ? Round(kb / 1024) : Round(kb / 1024, 1)) " МБ"

RecDir() {                                         ; Видео\PomiTrap (папка «Видео» у многих на другом диске)
    static dir := ""
    if (dir = "") {
        v := A_MyDocuments
        try {
            r := RegRead("HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\User Shell Folders", "My Video")
            buf := Buffer(2080, 0)
            if DllCall("ExpandEnvironmentStrings", "Str", r, "Ptr", buf, "UInt", 1040)
                v := StrGet(buf)
        }
        dir := RTrim(v, "\") "\PomiTrap"
    }
    return dir
}

RecLaunch(wait := false) {                         ; wait - подождать, пока закроется прошлый (только по кнопке: иначе встанут бинды)
    R := RECD
    if RecAlive() {
        if !R.quit
            return true
        if (!wait || DllCall("WaitForSingleObject", "Ptr", R.hp, "UInt", 1500) = 258)   ; ещё закрывается прошлый
            return false
    }
    if (A_TickCount < R.noTill && !R.quit)         ; закрыли сами (ушли с вкладки) - запускать снова можно сразу
        return false
    exe := A_ScriptDir "\PomiRec.exe"
    if !FileExist(exe) {
        R.err := "Нет файла PomiRec.exe рядом с PomiTrap"
        return false
    }
    if !R.p {
        R.map := DllCall("CreateFileMapping", "Ptr", -1, "Ptr", 0, "UInt", 4, "UInt", 0, "UInt", 16 << 20, "Str", R.name, "Ptr")
        R.p := R.map ? DllCall("MapViewOfFile", "Ptr", R.map, "UInt", 0xF001F, "UInt", 0, "UInt", 0, "Ptr", 0, "Ptr") : 0
        if !R.p
            return false
    }
    if R.hp
        DllCall("CloseHandle", "Ptr", R.hp), R.hp := 0
    DllCall("RtlZeroMemory", "Ptr", R.p, "Ptr", 4096)
    R.quit := false, R.prev := 0, R.done := 0, R.ksig := ""
    RecPut()
    try {
        DirCreate RecDir()
        Run '"' exe '" ' R.name ' ' ProcessExist() ' "' RecDir() '"', A_ScriptDir, "Hide", &pid
        R.hp := DllCall("OpenProcess", "UInt", 0x100000, "Int", 0, "UInt", pid, "Ptr")
    }
    R.noTill := A_TickCount + 4000                 ; не запустился или сразу упал - не долбить каждую десятую секунды
    return !!R.hp
}

RecPut() {                                         ; чего хотим от помощника
    R := RECD
    RecSet(0, RecGet(0) + 1)
    RecSet(38, R.cam ? 1 : 0), RecSet(40, MODAL = "cam" ? 1 : 0), RecSet(41, R.camPos), RecSet(42, R.camSize), RecSet(45, R.camIdx)
    if RecBusy() && !R.wait
        return
    RecSet(3, R.src), RecSet(4, R.fmt), RecSet(5, R.mic)
    NumPut("Int64", WinExist("ahk_exe " RB_EXE), R.p, 32)
}

RecWake() {
    if !RECD.tick
        RECD.tick := true, RECD.per := 100, SetTimer(RecTick, 100)
}

RecTick() {
    R := RECD
    if (MODAL != "cam" && !RecBusy())              ; окошко камеры закрыли и не пишем - камеру гасим
        R.cam := false
    if (R.per != (per := (MODAL = "cam") ? 30 : 100))
        R.per := per, SetTimer(RecTick, per)
    shown := (uiReady && curTab = 2 && (MODAL = "" || MODAL = "cam") && PanelShown())
    if !(shown || RecBusy()) {                     ; ушли с «Монитора» и не пишем - помощник не нужен
        SetTimer RecTick, 0
        R.tick := false
        if RecAlive()
            RecSet(1, 1), R.quit := true
        return
    }
    if !RecAlive() {
        if (R.p && RecGet(16) = 4)
            R.err := StrGet(R.p + 2700, 200)
        if (R.on || R.save)
            RecFail("Запись прервалась" (R.err != "" ? ": " R.err : ""))
        if (!RecLaunch() && R.wait)
            RecFail(R.err != "" ? R.err : "Не получилось начать запись")
        return
    }
    if R.quit                                      ; вернулись раньше, чем закрылся прошлый
        return RecLaunch()
    RecPut()
    game := WinActive("ahk_exe " RB_EXE) || spamming || clicking
    RecSet(6, R.pw), RecSet(7, R.ph), RecSet(10, !shown ? 0 : game ? 1000 : MODAL = "cam" ? 45 : 90)   ; играешь - картинка раз в секунду, чтобы не мешать биндам
    if (R.on || R.wait) {
        if !R.kt
            R.kt := true, SetTimer(RecKeys, 10)
    } else
        RecKeys()
    st := RecGet(16)
    if (st = 4) {
        R.err := StrGet(R.p + 2700, 200)
        RecSet(2, 0), RecSet(16, 1)
        return RecFail("Запись не вышла: " R.err)
    }
    if (RecGet(23) != R.done) {
        R.done := RecGet(23), path := StrGet(R.p + 640, 500), R.on := false, R.save := false, R.wait := 0
        kb := 0
        try kb := FileGetSize(path, "K")
        Tip("Видео сохранено · " RecTime(R.ms) " · " RecMb(kb), "on")
        RecScan(), Invalidate()
    } else if R.wait {
        if (st = 2) {
            R.wait := 0, R.on := true, R.err := ""
            Snd("on"), Tip("Запись пошла" (B["rt"] != "" ? " · " SlotLabel("rt") " — стоп" : ""), "on"), Invalidate()
        } else if (A_TickCount - R.wait > 6000) {
            RecSet(2, 0)
            RecFail(RecGet(22) ? "Roblox не открыт" : "Нет картинки — разверни Roblox и попробуй ещё раз")
        }
    } else if (R.on && st = 3)
        R.on := false, R.save := true, Invalidate()
    if R.on {
        sec := R.ms // 1000, R.ms := RecGet(17), R.kb := RecGet(18)
        if (A_TickCount - R.diskT > 5000) {
            R.diskT := A_TickCount
            if (RecFree() < 500)
                RecStop(), Tip("Место на диске кончается — запись остановлена", "warn")
        }
        if (shown && sec != R.ms // 1000)
            Invalidate()
    }
    if (shown && RecGet(19) != R.prev)
        R.prev := RecGet(19), R.err := "", Invalidate()
    if (shown && !game && !RecBusy())
        RecInfoNext()
}

; «Клавиши в видео»: клава и мышка (те же, что «Клава и мышь на экране») рисуются в общую память, помощник кладёт их
; поверх каждого кадра. Две картинки по очереди (14-й и 15-й МБ) - чтобы в ролик не попала недорисованная.
; Снимаем весь экран и клава уже видна поверх игры - второй раз не кладём.
RecKeys() {
    global DG
    R := RECD
    Critical
    if (R.kt && !(R.on || R.wait))
        R.kt := false, SetTimer(RecKeys, 0)
    if (!R.p || R.quit)
        return
    cw := RecGet(28), ch := RecGet(29)
    if (!R.keys || cw < 64 || (R.src && KV.shown))
        return RecSet(37, 0)
    u := Round(Min(ch / 1080 * KV_UNITS[KV_SIZE], cw * 0.9 / KV_KW), 1), pad := Ceil(u * 0.3)
    w := Ceil(KV_KW * u) + 2 * pad, h := Ceil(KV_KH * u) + 2 * pad
    if (w * h * 4 > 1 << 20)
        return RecSet(37, 0)
    game := WinActive("ahk_exe " RB_EXE)            ; печатаешь в другом окне - в ролик это не попадает
    sig := (game && !inChat ? KvLevels(A_TickCount) : "-") "|" ACC_USR "|" w "x" h
    RecSet(35, Round(KV_X * (cw - w))), RecSet(36, Round(KV_Y * (ch - h)))
    if (sig != R.ksig) {
        if (R.kw != w || R.kh != h || !R.kg[1]) {
            Loop 2 {
                if R.kg[A_Index]
                    DllCall("gdiplus\GdipDeleteGraphics", "Ptr", R.kg[A_Index]), DllCall("gdiplus\GdipDisposeImage", "Ptr", R.kbm[A_Index])
                bm := 0, gg := 0
                DllCall("gdiplus\GdipCreateBitmapFromScan0", "Int", w, "Int", h, "Int", w * 4, "Int", 0xE200B, "Ptr", R.p + ((13 + A_Index) << 20), "Ptr*", &bm)
                DllCall("gdiplus\GdipGetImageGraphicsContext", "Ptr", bm, "Ptr*", &gg)
                DllCall("gdiplus\GdipSetSmoothingMode", "Ptr", gg, "Int", 4)
                DllCall("gdiplus\GdipSetPixelOffsetMode", "Ptr", gg, "Int", 4)
                DllCall("gdiplus\GdipSetTextRenderingHint", "Ptr", gg, "Int", 4)
                R.kbm[A_Index] := bm, R.kg[A_Index] := gg
            }
            R.kw := w, R.kh := h
        }
        n := RecGet(32) + 1, sv := DG, DG := R.kg[(n & 1) + 1]
        DllCall("gdiplus\GdipGraphicsClear", "Ptr", DG, "UInt", 0)
        KvPaint(pad, pad, u, (game && !inChat) ? KV.lv : [])
        DllCall("gdiplus\GdipFlush", "Ptr", DG, "Int", 1)
        DG := sv, R.ksig := sig
        RecSet(33, w), RecSet(34, h), RecSet(32, n)
    }
    RecSet(37, 1)
}

RecFree() {
    try return DriveGetSpaceFree(SubStr(RecDir(), 1, 3))
    return 99999
}
RecFail(s) {
    R := RECD
    R.on := false, R.wait := 0, R.save := false
    Tip(s, "warn"), Invalidate()
}
RecKey(*) {
    if KeyRepeat("rt")                              ; держат клавишу - не мигать
        return
    (MODAL = "cam") ? CamStart() : RecToggle()
}

; ---- камера ----
; Окошко «Камера»: живая картинка, угол и размер. «Начать запись» - пишется экран сразу с камерой поверх, одним роликом.
; Камеру включает и гасит помощник; горит она только пока открыто окошко или идёт такая запись.
CamOpen() {
    global MODAL
    if RecBusy()
        return Tip("Сначала останови запись", "warn")
    RECD.cam := true, RECD.err := "", RECD.noTill := 0, MODAL := "cam"
    RecWake(), Invalidate()
}
CamStart() {
    global MODAL
    R := RECD
    if (!RecAlive() || R.quit || RecGet(44) != 2)
        return Tip((RecAlive() && RecGet(44) = 4) ? "Камера не работает — закрой окошко, чтобы снять без неё" : "Камера ещё включается", "warn")
    RecToggle()
    if R.wait                                      ; не вышло (нет Roblox, мало места) - окошко остаётся
        MODAL := "", Invalidate()
}
CamSet(key, v) {
    RECD.%key% := v
    try IniWrite v, INI, "Rec", key
    if RECD.p
        RecPut()
    Invalidate()
}
DrawCam() {
    R := RECD, w := FULL ? 520 : 348, k := ZK, st := 0
    x := (UI_W - w) // 2, pw := w - 32, ph := Round(pw * 9 / 16), h := 52 + ph + 10 + 3 * 40 + 10 + 44 + 16
    y := Max(HDR_H, Round((UI_H - h) / 2)), px := x + 16, py := y + 52
    R.pw := Round(pw * k), R.ph := Round(ph * k)
    ok := R.p && RecAlive() && !R.quit, cs := ok ? RecGet(44) : 0
    GlassCard(x, y, w, h, 18)
    Txt("Камера", px, y + 12, 90, 28, ARGB("FFFFFF"), 15.5, 1)
    if (ok && cs = 2) {
        many := RecGet(46) > 1
        Txt(StrGet(R.p + 2200, 200) (many ? "  ›" : ""), px + 90, y + 13, pw - 90, 28, ARGB(TEXT2), 11.5, 0, 2)
        if many
            AddHit(px + 90, y + 10, pw - 90, 34, "camnext", () => CamSet("camIdx", Mod(RECD.camIdx + 1, Max(1, RecGet(46)))), "Другая камера")
    }
    Box(px, py, pw, ph, 10, ARGB("000000"))
    iw := ok ? RecGet(20) : 0, ih := ok ? RecGet(21) : 0
    if (cs = 2 && RecGet(47) && iw > 1 && ih > 1 && iw * ih * 4 <= (14 << 20) - 4096) {
        z := Min(pw / iw, ph / ih)
        DllCall("gdiplus\GdipSaveGraphics", "Ptr", DG, "UInt*", &st)
        path := RRPath(px, py, pw, ph, 10)
        DllCall("gdiplus\GdipSetClipPath", "Ptr", DG, "Ptr", path, "Int", 1)
        DllCall("gdiplus\GdipDeletePath", "Ptr", path)
        BlitMem(R.p + 4096, iw, ih, px + (pw - iw * z) / 2, py + (ph - ih * z) / 2, iw * z, ih * z)
        DllCall("gdiplus\GdipRestoreGraphics", "Ptr", DG, "UInt", st)
    } else {
        Icon(0xE714, px, py + ph / 2 - 44, pw, 40, ARGB(TEXT3), 24)
        TxtWrap(cs = 4 ? StrGet(R.p + 1700, 200) : R.err != "" ? R.err : "Включаю камеру…", px + 16, py + ph / 2 + 2, pw - 32, 66, ARGB(TEXT2), 12, 0, 1)
    }
    Box(px, py, pw, ph, 10, 0, ARGB("FFFFFF", 40), 1)
    ry := py + ph + 10
    Txt("Угол", px, ry, 90, 40, ARGB(TEXT1), 12.5)
    Seg("campos", px + pw - 200, ry + 6, 200, 28, ["↖", "↗", "↙", "↘"], R.camPos + 1, (j) => CamSet("camPos", j - 1), "В каком углу видео будет камера")
    ry += 40
    Line(px, ry, px + pw, ry, ARGB("FFFFFF", 14))
    Txt("Размер", px, ry, 90, 40, ARGB(TEXT1), 12.5)
    Seg("camsize", px + pw - 200, ry + 6, 200, 28, ["Мелкая", "Средняя", "Большая"], R.camSize + 1, (j) => CamSet("camSize", j - 1), "Сколько места камера займёт в видео")
    ry += 40
    Line(px, ry, px + pw, ry, ARGB("FFFFFF", 14))
    Txt("Микрофон", px, ry, 120, 40, ARGB(TEXT1), 12.5)
    Toggle("cammic", px + pw - 40, ry + 9, R.mic, () => RecOpt("Mic", R.mic ? 0 : 1), "Записывать и твой голос")
    ry += 50
    bw := Round(pw * 0.32)
    Btn("camclose", px, ry, bw, 44, "Закрыть", () => CloseModal(), "Закрыть и выключить камеру")
    bx := px + bw + 8, bw := pw - bw - 8, hv := HoverT("camgo"), s := "Начать запись", tw := TxtW(s, 14, 1), sx := bx + (bw - tw - 24) / 2, al := (cs = 2) ? 255 : 90
    Box(bx, ry, bw, 44, 12, ARGB(MixColor(ACCENT, ON_ACC, 0.1 * hv), al))
    Ellipse(sx, ry + 15, 14, 14, ARGB(RED, al))
    Txt(s, sx + 23, ry, tw + 12, 44, ARGB(ON_ACC, al), 14, 1)
    AddHit(bx, ry, bw, 44, "camgo", () => CamStart(), "Снять экран сразу с камерой — всё в одном видео" ShortKey("rt"))
}
RecToggle() {
    R := RECD
    if R.save
        return
    if (R.on || R.wait)
        return RecStop()
    if (!R.src && !WinExist("ahk_exe " RB_EXE))
        return Tip("Сначала открой Roblox — или выбери «Весь экран»", "warn")
    if (RecFree() < 1000)
        return Tip("Мало места на диске для видео", "warn")
    R.noTill := 0, R.err := "", R.ms := 0, R.kb := 0, R.cam := (MODAL = "cam")
    if !RecLaunch(true)
        return RecFail(R.err != "" ? R.err : "Не получилось начать запись — попробуй ещё раз")
    R.wait := A_TickCount
    RecPut(), RecSet(2, 1), RecWake(), Invalidate()
}
RecStop() {
    R := RECD
    if R.p
        RecSet(2, 0)
    if R.on
        R.save := true, R.on := false, Snd("off")
    R.wait := 0
    Invalidate()
}
RecBye() {
    TrStop(), MtStop()
    if RecAlive()
        RecSet(2, 0), RecSet(1, 1)
}
RecOpt(key, v) {
    if RecBusy()
        return Tip("Сначала останови запись", "warn")
    RECD.%key% := v
    try IniWrite v, INI, "Rec", key
    Invalidate()
}

; ---- готовые ролики ----
RecScan() {
    R := RECD, s := "", a := []
    Loop Files RecDir() "\*.mp4"
        s .= A_LoopFileTimeModified "|" A_LoopFileSizeKB "|" A_LoopFileFullPath "`n"
    for ln in StrSplit(RTrim(Sort(s, "R"), "`n"), "`n")
        if (ln != "" && !(A_Index = 1 && (R.on || R.save))) {      ; самый свежий сейчас пишется
            p := StrSplit(ln, "|", , 3), a.Push({time: p[1], kb: Integer(p[2]), path: p[3]})
            if (a.Length = 3)
                break
        }
    R.list := a, R.scan := true
}
RecInfoNext() {                                    ; длина и кадр-обложка - по одному ролику за раз
    for it in RECD.list {
        old := RECD.info.Get(it.path, 0)           ; длину только что записанного Windows отдаёт не сразу - ещё пара попыток
        if (!old || (old.dur < 1 && old.n < 4 && A_TickCount - old.t > 1500)) {
            o := RecInfo(it.path), o.n := old ? old.n + 1 : 1
            if (old && old.im)
                DllCall("gdiplus\GdipDisposeImage", "Ptr", old.im)
            RECD.info[it.path] := o, Invalidate()
            return
        }
    }
}
RecInfo(path) {
    o := {dur: 0, im: 0, n: 1, t: A_TickCount}
    SplitPath path, &nm, &dd
    try o.dur := Integer(ComObject("Shell.Application").NameSpace(dd).ParseName(nm).ExtendedProperty("System.Media.Duration")) // 10000
    iid := Buffer(16), f := 0, hb := 0, im := 0
    DllCall("ole32\CLSIDFromString", "Str", "{bcc18b79-ba16-442f-80c4-8a59c30c463b}", "Ptr", iid)
    if !DllCall("shell32\SHCreateItemFromParsingName", "Str", path, "Ptr", 0, "Ptr", iid, "Ptr*", &f) {
        try ComCall(3, f, "Int64", (256 << 32) | 256, "Int", 8, "Ptr*", &hb)
        ObjRelease(f)
    }
    if hb {
        DllCall("gdiplus\GdipCreateBitmapFromHBITMAP", "Ptr", hb, "Ptr", 0, "Ptr*", &im)
        DllCall("DeleteObject", "Ptr", hb), o.im := im
    }
    return o
}
RecPlay(path) {
    try Run('"' path '"')
    catch
        Tip("Не открылось — видео уже удалено?", "warn"), RecScan(), Invalidate()
}
RecDel(path) {                                     ; первый клик - спросить, второй - в корзину
    R := RECD
    if (R.del != path || A_TickCount - R.delT > 3000) {
        R.del := path, R.delT := A_TickCount
        SetTimer () => Invalidate(), -3100
        return Invalidate()
    }
    R.del := ""
    try FileRecycle(path), Tip("Видео в корзине", "off")
    catch
        Tip("Не удалилось — видео где-то открыто", "warn")
    if (R.info.Has(path) && !FileExist(path)) {
        if (im := R.info[path].im)
            DllCall("gdiplus\GdipDisposeImage", "Ptr", im)
        R.info.Delete(path)
    }
    RecScan(), Invalidate()
}
RecOpenDir() {
    try DirCreate RecDir()
    try Run('explorer.exe "' RecDir() '"')
}
RecWhen(t) {
    d := SubStr(t, 1, 8)
    return (d = A_YYYY A_MM A_DD ? "Сегодня" : d = FormatTime(DateAdd(A_Now, -1, "Days"), "yyyyMMdd") ? "Вчера" : SubStr(t, 7, 2) "." SubStr(t, 5, 2)) ", " SubStr(t, 9, 2) ":" SubStr(t, 11, 2)
}

; кадр из общей памяти на панель. Размер почти всегда уже подогнан помощником - тогда точка в точку, без пересчёта
; (обычный DrawImage с масштабом на большом кадре занимал ~100 мс). Звать внутри SaveGraphics/RestoreGraphics.
BlitMem(ptr, iw, ih, x, y, w, h) {
    if (ptr < 65536 || !Vis(y, h))
        return
    bm := 0, pt := Buffer(16)
    NumPut("Float", x, "Float", y, "Float", x + w, "Float", y + h, pt)
    DllCall("gdiplus\GdipTransformPoints", "Ptr", DG, "Int", 2, "Int", 0, "Ptr", pt, "Int", 2)
    dx := NumGet(pt, 0, "Float"), dy := NumGet(pt, 4, "Float"), dw := NumGet(pt, 8, "Float") - dx, dh := NumGet(pt, 12, "Float") - dy
    DllCall("gdiplus\GdipCreateBitmapFromScan0", "Int", iw, "Int", ih, "Int", iw * 4, "Int", 0xE200B, "Ptr", ptr, "Ptr*", &bm)
    if (Abs(dw - iw) < 4 && Abs(dh - ih) < 4) {
        DllCall("gdiplus\GdipResetWorldTransform", "Ptr", DG)
        DllCall("gdiplus\GdipSetCompositingMode", "Ptr", DG, "Int", 1)
        DllCall("gdiplus\GdipSetInterpolationMode", "Ptr", DG, "Int", 5)
        DllCall("gdiplus\GdipSetPixelOffsetMode", "Ptr", DG, "Int", 0)
        DllCall("gdiplus\GdipDrawImageRectI", "Ptr", DG, "Ptr", bm, "Int", Round(dx + (dw - iw) / 2), "Int", Round(dy + (dh - ih) / 2), "Int", iw, "Int", ih)
    } else {
        DllCall("gdiplus\GdipSetInterpolationMode", "Ptr", DG, "Int", 3)
        DllCall("gdiplus\GdipDrawImageRect", "Ptr", DG, "Ptr", bm, "Float", x, "Float", y, "Float", w, "Float", h)
    }
    DllCall("gdiplus\GdipDisposeImage", "Ptr", bm)
}

; ---- рисование ----
DrawRec(y) {
    global COLX
    RecWake()
    if !RECD.scan
        RecScan()
    if FULL {
        xr := 14 + 2 * (CNT_W + COLGAP), lh := RecListH()
        Anchor("rec", y, 190 + 14 + lh)
        RecCard(14, y, 2 * CNT_W + COLGAP, 180 + 14 + lh - 84)
        COLX := xr
        RecOpts(xr, y, CNT_W)
        RecList(xr, y + 194, CNT_W)
        COLX := 14
        return y + 194 + lh + 18
    }
    Anchor("rec", y, 314)
    y := RecCard(14, y, CNT_W, 180) + 10
    y := RecOpts(14, y, CNT_W) + 18
    return RecList(14, Section("МОИ ВИДЕО", y), CNT_W) + 18
}
RecCard(x, y, w, ph) {
    R := RECD, h := 12 + ph + 12 + 48 + 12 + (FULL ? 0 : 50)
    GlassCard(x, y, w, h)
    px := x + 12, py := y + 12, pw := w - 24, k := ZK, st := 0, bm := 0
    if (MODAL != "cam")
        R.pw := Round(pw * k), R.ph := Round(ph * k)
    Box(px, py, pw, ph, 10, ARGB("000000"))
    iw := (R.p && !RecGet(47)) ? RecGet(20) : 0, ih := R.p ? RecGet(21) : 0
    if (iw > 1 && ih > 1 && iw * ih * 4 <= (14 << 20) - 4096 && !(RecGet(22) && !R.on)) {
        z := Min(pw / iw, ph / ih), dw := iw * z, dh := ih * z
        DllCall("gdiplus\GdipSaveGraphics", "Ptr", DG, "UInt*", &st)
        path := RRPath(px, py, pw, ph, 10)
        DllCall("gdiplus\GdipSetClipPath", "Ptr", DG, "Ptr", path, "Int", 1)
        DllCall("gdiplus\GdipDeletePath", "Ptr", path)
        BlitMem(R.p + 4096, iw, ih, px + (pw - dw) / 2, py + (ph - dh) / 2, dw, dh)
        DllCall("gdiplus\GdipRestoreGraphics", "Ptr", DG, "UInt", st)
    } else {
        Icon(0xE7F4, px, py + ph / 2 - 40, pw, 40, ARGB(TEXT3), 24)
        Txt(R.err != "" ? R.err : (!R.src && !WinExist("ahk_exe " RB_EXE)) ? "Открой Roblox — тут появится картинка" : "Включаю картинку…", px + 10, py + ph / 2 + 6, pw - 20, 22, ARGB(TEXT2), 12, 0, 1)
    }
    Box(px, py, pw, ph, 10, 0, R.on ? ARGB(RED) : ARGB("FFFFFF", 40), R.on ? 2 : 1)
    if R.on {
        t := RecTime(R.ms) (R.kb ? " · " RecMb(R.kb) : ""), tw := TxtW(t, 12, 1)
        Box(px + 10, py + 10, tw + 42, 24, 12, ARGB("000000", 190))
        Ellipse(px + 20, py + 18, 8, 8, ARGB(RED))
        Txt(t, px + 34, py + 10, tw + 8, 24, ARGB("FFFFFF"), 12, 1)
    }
    by := py + ph + 12, hv := HoverT("recgo")
    mw := FULL ? 150 : (pw - 8) / 2, mx := FULL ? px + pw - 2 * mw - 8 : px, my := FULL ? by : by + 56, mh := FULL ? 48 : 42
    Btn("reccam", mx, my, mw, mh, "", () => CamOpen(), "Снять себя вместе с игрой: включится камера, и всё запишется одним видео")
    tw := TxtW("Камера", 12.5, 1), sx := mx + (mw - tw - 26) / 2
    Icon(0xE714, sx, my, 20, mh, ARGB(TEXT1), 13)
    Txt("Камера", sx + 27, my, tw + 10, mh, ARGB(TEXT1), 12.5, 1)
    Btn("recmont", mx + mw + 8, my, mw, mh, "Монтаж", () => MtOpen(), "Склеить ролики, разрезать, добавить текст и музыку")
    if FULL
        pw -= 2 * mw + 16
    s := R.on ? "Остановить запись" : R.save ? "Сохраняю видео…" : R.wait ? "Начинаю…" : "Начать запись"
    tw := TxtW(s, 15, 1), sx := px + (pw - tw - 26) / 2
    Box(px, by, pw, 48, 12, R.on ? ARGB(MixColor(RED, "FFFFFF", 0.12 * hv)) : ARGB(MixColor(ACCENT, ON_ACC, 0.1 * hv)))
    if R.on
        Box(sx, by + 17, 14, 14, 3, ARGB("FFFFFF"))
    else
        Ellipse(sx, by + 17, 14, 14, ARGB(RED))
    Txt(s, sx + 24, by, tw + 12, 48, ARGB(R.on ? "FFFFFF" : ON_ACC), 15, 1)
    AddHit(px, by, pw, 48, "recgo", () => RecToggle(), (R.on ? "Закончить и сохранить видео" : "Снять видео") ShortKey("rt"))
    return y + h
}
RecOpts(x, y, w) {
    R := RECD
    Anchor("recopt", y, 180)
    GlassCard(x, y, w, 180)
    ry := y + 2
    Txt("Снимать", x + 16, ry, 110, 44, ARGB(TEXT1), 12.5)
    Seg("recsrc", x + w - 14 - 210, ry + 8, 210, 28, ["Roblox", "Весь экран"], R.src + 1, (j) => RecOpt("Src", j - 1)
        , "Roblox — в видео только игра, другие окна не попадут")
    ry += 44
    Line(x + 16, ry, x + w - 16, ry, ARGB("FFFFFF", 14))
    Txt("Формат", x + 16, ry, 110, 44, ARGB(TEXT1), 12.5)
    Seg("recfmt", x + w - 14 - 210, ry + 8, 210, 28, ["Обычный", "TikTok 9:16"], R.fmt + 1, (j) => RecOpt("Fmt", j - 1)
        , "TikTok — вертикальное видео, середина экрана")
    ry += 44
    Line(x + 16, ry, x + w - 16, ry, ARGB("FFFFFF", 14))
    Txt("Клавиши", x + 16, ry, 90, 44, ARGB(TEXT1), 12.5)
    Toggle("reckeys", x + 110, ry + 11, R.keys, () => RecOpt("Keys", R.keys ? 0 : 1), "Клава и мышка прямо в ролике: видно, что ты жмёшь · место и размер — «Главная» › Клава и мышь")
    Line(x + w / 2, ry + 12, x + w / 2, ry + 32, ARGB("FFFFFF", 20))
    Txt("Микрофон", x + w / 2 + 16, ry, 100, 44, ARGB(TEXT1), 12.5)
    Toggle("recmic", x + w - 14 - 40, ry + 11, R.mic, () => RecOpt("Mic", R.mic ? 0 : 1), "Записывать и твой голос · звук игры пишется всегда")
    ry += 44
    Line(x + 16, ry, x + w - 16, ry, ARGB("FFFFFF", 14))
    Txt("Начать и остановить", x + 16, ry, 200, 44, ARGB(TEXT1), 12.5)
    KeyChip("rt", x + w - 14 - 112, ry + 7, 112, 30)
    return y + 180
}
RecListH() => Max(1, RECD.list.Length) * 72 + 76
RecList(x, y, w) {
    R := RECD, h := RecListH()
    Anchor("recvid", y, h)
    GlassCard(x, y, w, h)
    ry := y + 8
    if !R.list.Length {
        Txt("Тут появятся твои видео", x + 16, ry, w - 32, 72, ARGB(TEXT3), 12, 0, 1)
        ry += 72
    }
    for i, it in R.list {
        if (i > 1)
            Line(x + 16, ry, x + w - 16, ry, ARGB("FFFFFF", 14))
        inf := R.info.Get(it.path, 0), hv := HoverT("recv:" i), ask := (R.del = it.path && A_TickCount - R.delT < 3000), st := 0
        Box(x + 14, ry + 10, 92, 52, 8, ARGB("26262C"))
        if (inf && inf.im && Vis(ry, 72)) {
            DllCall("gdiplus\GdipSaveGraphics", "Ptr", DG, "UInt*", &st)
            path := RRPath(x + 14, ry + 10, 92, 52, 8)
            DllCall("gdiplus\GdipSetClipPath", "Ptr", DG, "Ptr", path, "Int", 1)
            DllCall("gdiplus\GdipDeletePath", "Ptr", path)
            DrawCover(inf.im, x + 14, ry + 10, 92, 52)
            DllCall("gdiplus\GdipRestoreGraphics", "Ptr", DG, "UInt", st)
        }
        Box(x + 14, ry + 10, 92, 52, 8, ARGB("000000", 60 - 40 * hv), ARGB("FFFFFF", 30 + 90 * hv), 1)
        Icon(0xE768, x + 14, ry + 10, 92, 52, ARGB("FFFFFF"), 14)
        Txt(RecWhen(it.time), x + 118, ry + 14, w - 118 - 86, 22, ARGB(TEXT1), 12.5, 1)
        Txt((inf && inf.dur ? RecTime(inf.dur) " · " : "") RecMb(it.kb), x + 118, ry + 36, w - 118 - 90, 18, ARGB(TEXT3), 10.5)
        AddHit(x + 8, ry + 4, w - (ask ? 100 : 90), 64, "recv:" i, RecPlay.Bind(it.path), "Смотреть видео")
        if ask {
            Box(x + w - 88, ry + 21, 74, 30, 9, ARGB(RED))
            Txt("Удалить?", x + w - 88, ry + 21, 74, 30, ARGB("FFFFFF"), 11.5, 1, 1)
            AddHit(x + w - 88, ry + 16, 74, 40, "recd:" i, RecDel.Bind(it.path), "Нажми ещё раз — видео уйдёт в корзину")
        } else {
            Icon(0xE8C6, x + w - 80, ry + 10, 28, 52, MixARGB(ARGB(TEXT2), ARGB("FFFFFF"), HoverT("recc:" i)), 12)
            AddHit(x + w - 82, ry + 16, 33, 40, "recc:" i, TrOpen.Bind(it.path), "Обрезать — оставить только нужный кусок")
            Icon(0xE74D, x + w - 44, ry + 10, 28, 52, MixARGB(ARGB(TEXT3), ARGB("FFFFFF"), HoverT("recd:" i)), 11)
            AddHit(x + w - 48, ry + 16, 36, 40, "recd:" i, RecDel.Bind(it.path), "Удалить видео")
        }
        ry += 72
    }
    Btn("recdir", x + 14, ry + 10, w - 28, 36, "Папка", () => RecOpenDir(), "Все твои ролики: " RecDir())
    return y + h
}
DrawMonitor(y) {
    y := DrawRec(y)
    y := Section("СТАТИСТИКА", y), COLY[3] := y
    x := COLX, w := FULL ? 2 * CNT_W + COLGAP : CNT_W, tw := (w - 16) / 3
    Anchor("mon", y, 78), Anchor("graph", y + 88, 170), Anchor("stats", y + 268, 330)
    Tile(x, y, tw, 78, "Спам", histSpam[histSpam.Length], "/с", ACCENT)
    Tile(x + tw + 8, y, tw, 78, "Клики", histClick[histClick.Length], "/с", PINK)
    Tile(x + 2 * (tw + 8), y, tw, 78, "Комбо", SumCombo(), "раз", CYAN)
    rh := 32
    if FULL {                                      ; плитки и график - на две колонки, таблица справа во всю высоту
        rh := Max(32, Min(56, (ViewH() - 40) // 8)), gh := 8 * rh + 10 - 92
        Graph(14, y + 92, w, gh)
        y := ColTo(3, y + 92 + gh), x := COLX, w := CNT_W
    } else {
        y += 88
        Graph(x, y, w, 170)
        y += 180
    }
    rb := rbRunning                               ; обновляется раз в секунду в StatTick (не сканировать процессы на каждой перерисовке)
    now := (spamming && clicking) ? "спам + автоклик" : spamming ? "спам " B["skn"] : clicking ? "автоклик" : "ничего"
    combos := ""
    for c in statCombo
        combos .= (combos = "" ? "" : "  ·  ") FmtNum(c)
    rows := [["Roblox", rb ? "запущен" : "не запущен", rb ? OK_CLR : TEXT3]
        , ["Время работы", Uptime(), TEXT1]
        , ["Нажатий спама", FmtNum(statSpam), TEXT1]
        , ["Кликов", FmtNum(statClick), TEXT1]
        , ["Комбо 1 · 2 · 3", combos, TEXT1]
        , ["Всего за всё время", FmtNum(AllStat("Spam") + AllStat("Click") + AllStat("Combo")) " нажатий", ACC_L]
        , ["С макросом", FmtHours(AllStat("Sec")), TEXT1]
        , ["Анти-АФК", !AFK ? "выключен" : afkCount ? "прыгал " afkCount " раз" : "ждёт", AFK ? OK_CLR : TEXT3]]
    ch := rows.Length * rh + 10
    GlassCard(x, y, w, ch)
    if !FULL
        TyanUnder(x, y, w - 80, ch, 9)                 ; не правее - там над карточкой подпись графика «сейчас»
    ry := y + 5
    for i, r in rows {
        Txt(r[1], x + 16, ry, 160, rh, ARGB(TEXT2), 12)
        Txt(r[2], x + 150, ry, w - 166, rh, ARGB(r[3]), 12.5, 1, 2)
        if (i < rows.Length)
            Line(x + 16, ry + rh, x + w - 16, ry + rh, ARGB("FFFFFF", 14))
        ry += rh
    }
    Decor(x, y, w, 9)
    return y + ch
}

; ---------- музыка: встроенный плеер Spotify (вверху «Монитора») ----------
; Полные треки Spotify отдаёт только своему плееру (защита Widevine), поэтому внутри PomiTrap работает настоящий
; веб-плеер Spotify в невидимом Edge: свой профиль в папке spotify-player, окна нет ни на экране, ни на панели задач.
; Управление - через отладочный порт Edge (CDP по WebSocket из WinHTTP): открыть плейлист, нажать трек, пауза, дальше.
; Список треков - со страницы-виджета open.spotify.com/embed/... (без входа). Войти в Spotify нужно один раз (окно входа
; показывается и само прячется). Edge закрывается вместе с PomiTrap (Cleanup).
MusicCard(x, y, w) {
    global SPOT_EQ
    pl := SPOT.play, n := SPOT.tracks.Length
    if (SPOT.pl != "" && !n && !SPOT.tried) {            ; плейлист из прошлого раза - подгрузить список
        SPOT.tried := true
        SetTimer SpLoadSaved, -30
    }
    first := 1, last := n
    if (n > 5 && !SPOT.all)
        first := Max(1, Min(SPOT.cur - 1, n - 4)), last := first + 4
    rowsN := n ? last - first + 1 : 0
    h := (n ? 152 + rowsN * 30 : 164) + 42
    Anchor("music", y, h)
    GlassCard(x, y, w, h, 14, pl ? ARGB(ACCENT, 150) : 0)
    TyanUnder(x, y, w, h, 7)
    ; обложка (пока играет - столбики-эквалайзер поверх, DrawOverlay)
    cx := x + 14, cy := y + 16, cs := 76
    Box(cx - 2, cy - 2, cs + 4, cs + 4, 14, ARGB(ACCENT, pl ? 60 : 26))
    if (SPOT.img && Vis(cy, cs)) {
        st := 0
        DllCall("gdiplus\GdipSaveGraphics", "Ptr", DG, "UInt*", &st)
        path := RRPath(cx, cy, cs, cs, 12)
        DllCall("gdiplus\GdipSetClipPath", "Ptr", DG, "Ptr", path, "Int", 1)
        DllCall("gdiplus\GdipDeletePath", "Ptr", path)
        DrawCover(SPOT.img, cx, cy, cs, cs)
        DllCall("gdiplus\GdipRestoreGraphics", "Ptr", DG, "UInt", st)
        Box(cx, cy, cs, cs, 12, 0, ARGB("FFFFFF", 50), 1)
    } else {
        Box(cx, cy, cs, cs, 12, [ARGB(ACC_HI, 235), ARGB(MixColor(ACCENT, "000000", 0.35), 235), 1], ARGB("FFFFFF", 50), 1)
        if !pl
            Icon(0xEC4F, cx, cy, cs, cs, ARGB(ON_ACC, 220), 26)
    }
    SPOT_EQ := pl ? [cx, cy - scrollNow, cs, cs] : 0
    ; что играет
    tx := cx + cs + 14, tw := x + w - 14 - tx
    st := (SPOT.busy != "") ? [SPOT.busy, ACC_L] : !n ? ["нет плейлиста", TEXT3] : (SPOT.login = 0) ? ["нужно войти", WARN_CLR]
        : pl ? ["играет", OK_CLR] : (SpAlive() && SPOT.song != "") ? ["пауза", TEXT2] : ["готов", TEXT3]
    Txt("МУЗЫКА · SPOTIFY", tx, y + 10, 150, 18, ARGB(TEXT3), 10.5, 1)
    Ellipse(x + w - 22, y + 16, 6, 6, ARGB(st[2]))
    Txt(st[1], x + w - 150, y + 10, 124, 18, ARGB(st[2]), 11, 0, 2)
    song := SPOT.song, art := SPOT.art
    if (song = "") {
        if (n && SPOT.cur)
            song := SPOT.tracks[SPOT.cur].t, art := SPOT.tracks[SPOT.cur].a
        else if n
            song := SPOT.name, art := n " " Plural(n, "трек", "трека", "треков") " · нажми ▶"
        else
            song := "Музыка прямо в PomiTrap", art := "Вставь ссылку на плейлист Spotify"
    }
    Txt(song, tx, y + 28, tw, 22, ARGB(TEXT1), 13.5, 1)
    Txt(art, tx, y + 48, tw, 18, ARGB(TEXT2), 11.5)
    by := y + 70
    MediaBtn("mprev", tx, by, 32, 30, 0xE892, () => SpCmd("skip-back"), "Предыдущий трек")
    MediaBtn("mplay", tx + 38, by, 42, 30, pl ? 0xE769 : 0xE768, () => SpCmd("playpause"), pl ? "Пауза" : "Играть", true)
    MediaBtn("mnext", tx + 86, by, 32, 30, 0xE893, () => SpCmd("skip-forward"), "Следующий трек")
    Btn("mlink", x + w - 14 - 86, by, 86, 30, "Плейлист", SpPaste
        , "Вставить ссылку на плейлист или альбом (в Spotify: Поделиться → Скопировать ссылку)")
    ; полоска времени
    py := y + 108, p := TimeSec(SPOT.pos), d := TimeSec(SPOT.dur)
    Txt(p ? SPOT.pos : "0:00", x + 14, py, 40, 14, ARGB(TEXT3), 9.5)
    Txt(d ? SPOT.dur : "-:--", x + w - 54, py, 40, 14, ARGB(TEXT3), 9.5, 0, 2)
    bx := x + 56, bw := w - 112
    Box(bx, py + 5, bw, 4, 2, ARGB("FFFFFF", 24))
    if (d && p)
        Box(bx, py + 5, Max(4, bw * Min(1, p / d)), 4, 2, [ARGB(ACC_HI), ARGB(ACCENT), 0])
    ; список треков
    if n {
        Txt("ПЛЕЙЛИСТ · " StrUpper(SPOT.name), x + 16, y + 130, w - 120, 18, ARGB(TEXT3), 10, 1)
        if (n > 5) {
            lbl := SPOT.all ? "свернуть" : "все " n, hv := HoverT("mall")
            Txt(lbl, x + w - 110, y + 130, 94, 18, MixARGB(ARGB(ACC_L), ARGB("FFFFFF"), hv), 10.5, 1, 2)
            AddHit(x + w - 110, y + 128, 94, 22, "mall", () => (SPOT.all := !SPOT.all, Invalidate()), SPOT.all ? "Показать только 5 треков" : "Показать весь плейлист")
        }
        ry := y + 152, avail := w - 40 - 64
        Loop rowsN {
            i := first + A_Index - 1, t := SPOT.tracks[i], id := "mtr" i, hv := HoverT(id), on := (i = SPOT.cur)
            if (on || hv > 0.01)
                Box(x + 8, ry, w - 16, 28, 8, on ? ARGB(ACCENT, 50 + 20 * hv) : ARGB("FFFFFF", 16 * hv))
            if (on && pl)
                Icon(0xE767, x + 10, ry, 30, 28, ARGB(ACC_L), 11)
            else
                Txt(i, x + 10, ry, 30, 28, ARGB(TEXT3), 10.5, 0, 1)
            t1 := Min(TxtW(t.t, 11.5, on ? 1 : 0) + 4, avail * 0.66)
            Txt(t.t, x + 42, ry, t1, 28, ARGB(on ? ACC_L : TEXT1), 11.5, on ? 1 : 0)
            Txt(t.a, x + 46 + t1, ry, avail - t1 - 4, 28, ARGB(TEXT3), 10.5)
            Txt(FmtDur(t.d), x + w - 62, ry, 46, 28, ARGB(TEXT3), 10.5, 0, 2)
            AddHit(x + 8, ry, w - 16, 28, id, SpPlayIdx.Bind(i), "Включить этот трек")
            ry += 30
        }
    } else {
        Txt("Скопируй ссылку на плейлист или альбом → «Плейлист»", x + 16, y + 130, w - 32, 30, ARGB(TEXT3), 10.5)
        ry := y + 164
    }
    ; аккаунт
    fy := ry + 4, lg := SPOT.login
    Line(x + 16, fy, x + w - 16, fy, ARGB("FFFFFF", 14))
    Txt("Аккаунт Spotify", x + 16, fy + 5, 120, 30, ARGB(TEXT2), 11)
    Txt((lg = 1) ? "подключён" : (lg = 0) ? "не вошёл" : "—", x + 130, fy + 5, 100, 30, ARGB((lg = 1) ? OK_CLR : (lg = 0) ? WARN_CLR : TEXT3), 11, 1)
    if SPOT.shown
        Btn("macc", x + w - 14 - 86, fy + 5, 86, 28, "Спрятать", () => (SPOT.loginMode := false, SpShow(false)), "Спрятать окно Spotify")
    else if (lg != 1)
        Btn("macc", x + w - 14 - 86, fy + 5, 86, 28, "Войти", SpLogin, "Один раз войти в Spotify (можно бесплатный аккаунт) — тогда треки играют целиком")
    Decor(x, y, w, 7)
    return y + h
}

TimeSec(s) {                                       ; "1:23" -> 83, "1:02:03" -> 3723, остальное -> 0
    if !RegExMatch(s, "^\d+(:\d\d){1,2}$")
        return 0
    t := 0
    for v in StrSplit(s, ":")
        t := t * 60 + v
    return t
}
FmtDur(ms) => (ms // 60000) ":" Format("{:02}", Mod(ms // 1000, 60))
Plural(n, one, few, many) => (Mod(n, 10) = 1 && Mod(n, 100) != 11) ? one
    : (Mod(n, 10) >= 2 && Mod(n, 10) <= 4 && (Mod(n, 100) < 10 || Mod(n, 100) >= 20)) ? few : many

MediaBtn(id, x, y, w, h, code, fn, hint, primary := false) {
    hv := HoverT(id)
    if primary {
        Box(x - 2, y - 2, w + 4, h + 4, h / 2 + 2, ARGB(ACCENT, 40 + 40 * hv))
        Box(x, y, w, h, h / 2, [ARGB(MixColor(ACC_HI, "FFFFFF", 0.1 * hv)), ARGB(ACCENT), 1], ARGB("FFFFFF", 50 + 40 * hv), 1)
        col := ARGB(ON_ACC)
    } else {
        Box(x, y, w, h, h / 2, ARGB("FFFFFF", 14 + 18 * hv), ARGB("FFFFFF", 32 + 36 * hv), 1)
        col := MixARGB(ARGB(TEXT1), ARGB("FFFFFF"), hv)
    }
    Icon(code, x, y, w, h, col, primary ? 13 : 11)
    AddHit(x, y, w, h, id, fn, hint)
}

; столбики-эквалайзер в «обложке», пока играет (каждый кадр, поверх основы)
MusicEq(t) {
    r := SPOT_EQ, n := 5, bw := 7, gap := 5
    st := 0
    DllCall("gdiplus\GdipSaveGraphics", "Ptr", DG, "UInt*", &st)
    DllCall("gdiplus\GdipSetClipRect", "Ptr", DG, "Float", 0, "Float", VIEW_Y, "Float", UI_W, "Float", ViewH(), "Int", 0)
    big := !SPOT.img                                ; есть обложка - маленькие столбики в уголке, на тёмной подложке
    if !big {
        n := 4, bw := 3.5, gap := 3
        Box(r[1] + 6, r[2] + r[4] - 30, 30, 24, 7, ARGB("000000", 150))
    }
    bx := big ? r[1] + (r[3] - n * bw - (n - 1) * gap) / 2 : r[1] + 11, base := r[2] + r[4] - (big ? 16 : 10)
    Loop n {
        i := A_Index
        k := 0.55 * Abs(Sin(t / (190 + i * 41) + i * 1.7)) + 0.45 * Abs(Sin(t / (330 - i * 23) + i * 0.9))
        bh := big ? 8 + 36 * k : 3 + 11 * k
        Box(bx + (i - 1) * (bw + gap), base - bh, bw, bh, big ? 3 : 1.5, big ? [ARGB(ON_ACC, 250), ARGB(ON_ACC, 150), 1] : ARGB("FFFFFF", 240))
    }
    DllCall("gdiplus\GdipRestoreGraphics", "Ptr", DG, "UInt", st)
}

; --- плейлист: ссылка из буфера -> список треков со страницы-виджета Spotify ---
SpPaste(*) {
    if !RegExMatch(A_Clipboard, "i)(playlist|album)[/:]([A-Za-z0-9]{22})", &m) {
        Tip("Скопируй ссылку на плейлист или альбом Spotify и нажми ещё раз", "warn")
        return
    }
    SPOT.busy := "загружаю список…", Invalidate()
    ok := SpLoadList(StrLower(m[1]), m[2])
    SPOT.busy := "", Invalidate()
    if ok
        Tip("«" SPOT.name "» — " SPOT.tracks.Length " " Plural(SPOT.tracks.Length, "трек", "трека", "треков"), "on")
}

SpLoadSaved() {
    SpLoadList(SPOT.kind, SPOT.pl, true)
    Invalidate()
}

SpLoadList(kind, id, quiet := false) {
    try {
        req := ComObject("WinHttp.WinHttpRequest.5.1")
        req.Open("GET", "https://open.spotify.com/embed/" kind "/" id, false)
        req.SetRequestHeader("User-Agent", "Mozilla/5.0 (Windows NT 10.0; Win64; x64)")
        req.SetTimeouts(4000, 4000, 6000, 10000)
        req.Send()
        html := req.ResponseText
    } catch {
        if !quiet
            Tip("Не получилось загрузить список треков — нет интернета?", "warn")
        return false
    }
    tr := [], pos := 1
    while (pos := RegExMatch(html, '\{"uri":"spotify:track:(\w+)",(?:"uid":"[^"]*",)?"title":"((?:[^"\\]|\\.)*)","subtitle":"((?:[^"\\]|\\.)*)".*?"duration":(\d+)', &m, pos))
        tr.Push({id: m[1], t: JUnStr(m[2]), a: JUnStr(m[3]), d: Integer(m[4])}), pos += m.Len
    if !tr.Length {
        if !quiet
            Tip("В этой ссылке не нашлось треков (плейлист закрытый?)", "warn")
        return false
    }
    SPOT.kind := kind, SPOT.pl := id, SPOT.tracks := tr, SPOT.cur := 0, SPOT.all := false
    SPOT.name := RegExMatch(html, '"name":"((?:[^"\\]|\\.)*)"', &m) ? JUnStr(m[1]) : (kind = "album" ? "Альбом" : "Плейлист")
    try IniWrite kind, INI, "Music", "Kind"
    try IniWrite id, INI, "Music", "Id"
    return true
}

; --- кнопки ---
SpPlayIdx(i, *) {
    if !SPOT.tracks.Length
        return Tip("Сначала вставь ссылку на плейлист — кнопка «Плейлист»", "warn")
    SPOT.cur := i
    if !SpEnsure()
        return
    SpPoll()
    Loop 24 {                                       ; страница ещё грузится - вошёл или нет, пока не видно
        if (SPOT.login != -1 || !SpAlive())
            break
        Sleep 250
        SpPoll()
    }
    if (SPOT.login = 0) {                           ; без входа Spotify не играет - сначала войти, потом включится сам
        SPOT.after := i
        return SpLogin()
    }
    SPOT.busy := "включаю…", Invalidate()
    target := "/" SPOT.kind "/" SPOT.pl
    if (SpEval("location.pathname") != target) {
        SpNav("https://open.spotify.com" target)
        Loop 40 {
            Sleep 250
            if (SpEval("location.pathname+'|'+document.readyState") = target "|complete")
                break
        }
    }
    SpEval(SpPlayJs(i))
    SetTimer SpAfterPlay, -800
}

SpAfterPlay() {                                     ; дождаться, нашёлся ли трек на странице
    static tries := 0
    r := SpEval("String(window.__pt)")
    if (r = "wait" && ++tries < 30) {
        SetTimer SpAfterPlay, -500
        return
    }
    tries := 0, SPOT.busy := ""
    if (r != "ok")
        Tip("Не получилось включить трек — попробуй ещё раз", "warn")
    SpPoll()
    Invalidate()
}

SpCmd(name) {                                       ; playpause / skip-back / skip-forward
    if (!SpAlive() || (name = "playpause" && SPOT.song = "")) {
        if (name = "playpause")
            SpPlayIdx(Max(SPOT.cur, 1))
        return
    }
    SpBtn(name)
    SetTimer SpPollUi, -500
}

SpPollUi() {
    SpPoll()
    if (uiReady && curTab = 7)                    ; плеер - на «Главной»
        Invalidate()
}

SpLogin(*) {
    if !SpEnsure()
        return
    SPOT.loginMode := true
    SpNav("https://accounts.spotify.com/login?continue=https%3A%2F%2Fopen.spotify.com%2F")
    SpShow(true)
    Tip("Войди в Spotify в этом окне — потом оно само спрячется", "on")
}

; показать / спрятать окно плеера (видно только для входа в аккаунт)
SpShow(show) {
    if !(SpAlive() && SP.win)
        return
    DetectHiddenWindows true
    try {
        if show {
            w := 980, h := 720
            WinMove (A_ScreenWidth - w) // 2, (A_ScreenHeight - h) // 2, w, h, SP.win
            WinShow SP.win
            WinActivate SP.win
        } else {
            WinHide SP.win
            WinMove -32000, -32000, , , SP.win
        }
    }
    SPOT.shown := show
    Invalidate()
}

; раз в секунду (пока открыт «Монитор» или окно входа) и после кнопок: что играет, вошёл ли, обложка
SpPoll() {
    if !SpAlive() {
        if SP.pid {                                 ; Edge закрыли (крестиком в окне входа или сам упал)
            SpDrop()
            SP.pid := 0, SP.win := 0, SPOT.play := false, SPOT.shown := false, SPOT.loginMode := false, SPOT.song := ""
        }
        return
    }
    s := SpEval(SpStateJs())
    f := StrSplit(s, Chr(31))
    if (f.Length < 10)
        return
    SPOT.song := f[1], SPOT.art := f[2]
    SPOT.play := (SPOT.song != "") && ((f[3] = "playing") || RegExMatch(f[10], "i)^(pause|пауза)")
        || (f[3] != "paused" && TimeSec(f[4]) && f[4] != SPOT.lastPos))
    SPOT.lastPos := f[4], SPOT.pos := f[4], SPOT.dur := f[5]
    lg := Integer(f[6])
    if (lg != -1 && lg != SPOT.login) {
        SPOT.login := lg
        try IniWrite lg, INI, "Music", "Login"
    }
    if (f[7] != SPOT.cover)
        SpCover(f[7])
    if (SPOT.song != "")
        for i, t in SPOT.tracks
            if (t.t = SPOT.song) {
                SPOT.cur := i
                break
            }
    if (SPOT.loginMode && lg = 1 && f[9] = "open.spotify.com") {   ; вошёл - окно прячется, музыка включается сама
        SPOT.loginMode := false
        SpShow(false)
        Tip("Spotify подключён — теперь музыка играет прямо из PomiTrap", "on")
        if SPOT.after {
            i := SPOT.after, SPOT.after := 0
            SetTimer SpPlayIdx.Bind(i), -600
        }
    }
}

SpCover(url) {
    SPOT.cover := url
    if SPOT.img
        DllCall("gdiplus\GdipDisposeImage", "Ptr", SPOT.img), SPOT.img := 0
    if !RegExMatch(url, "^https://")
        return
    f := A_Temp "\pomitrap-cover.jpg", im := 0
    try Download url, f
    catch
        return
    DllCall("gdiplus\GdipCreateBitmapFromFile", "WStr", f, "Ptr*", &im)
    SPOT.img := im
}

; --- невидимый Edge и связь с ним ---
SpEdge() {
    try {
        p := RegRead("HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\App Paths\msedge.exe")
        if FileExist(p)
            return p
    }
    for p in [EnvGet("ProgramFiles(x86)") "\Microsoft\Edge\Application\msedge.exe", A_ProgramFiles "\Microsoft\Edge\Application\msedge.exe"]
        if FileExist(p)
            return p
    return ""
}

SpAlive() => SP.pid && ProcessExist(SP.pid)

SpEnsure() {
    if (SpAlive() && (SP.ws || SpConnect()))
        return true
    SPOT.busy := "запускаю плеер…", Invalidate()
    ok := SpStart()
    SPOT.busy := ""
    if !ok
        Tip((SpEdge() = "") ? "Для плеера нужен Microsoft Edge (есть в Windows 10/11)" : "Плеер не запустился — попробуй ещё раз", "warn")
    Invalidate()
    return ok
}

; Edge со своим профилем, за краем экрана и скрытый (Run "Hide" он слушается); остался от прошлого раза - подхватить
SpStart() {
    SP.pid := SpFindPid(), SP.win := 0
    if SP.pid {
        SpHideWin()
        if SpConnect()
            return true
        try ProcessClose SP.pid
        ProcessWaitClose SP.pid, 3
    }
    exe := SpEdge()
    if (exe = "")
        return false
    try DirCreate SP.dir
    args := ' --user-data-dir="' SP.dir '" --remote-debugging-port=' SP.port
        . ' --app=https://open.spotify.com/ --autoplay-policy=no-user-gesture-required'
        . ' --disable-background-timer-throttling --disable-renderer-backgrounding --disable-backgrounding-occluded-windows'
        . ' --no-first-run --no-default-browser-check --window-position=-32000,-32000 --window-size=1100,760'
    try Run('"' exe '"' args, , "Hide", &pid)
    catch
        return false
    SP.pid := pid
    t0 := A_TickCount
    while (A_TickCount - t0 < 20000) {
        if !ProcessExist(pid)
            return false
        SpHideWin()
        if (SP.win && SpConnect())
            return true
        Sleep 150
    }
    return false
}

SpFindPid() {
    try {
        for p in ComObjGet("winmgmts:").ExecQuery("SELECT ProcessId, CommandLine FROM Win32_Process WHERE Name='msedge.exe'") {
            cl := ""
            try cl := String(p.CommandLine)
            if (InStr(cl, SP.dir) && !InStr(cl, "--type="))
                return p.ProcessId
        }
    }
    return 0
}

SpHideWin() {
    DetectHiddenWindows true
    for hw in WinGetList("ahk_pid " SP.pid " ahk_class Chrome_WidgetWin_1") {
        if (WinGetTitle(hw) = "")
            continue
        SP.win := hw
        if (!SPOT.shown && DllCall("IsWindowVisible", "Ptr", hw))
            WinHide hw
    }
}

SpConnect() {
    SpDrop()
    try {
        req := ComObject("WinHttp.WinHttpRequest.5.1")
        req.Open("GET", "http://127.0.0.1:" SP.port "/json/list", false)
        req.SetTimeouts(500, 500, 500, 1500)
        req.Send()
        js := req.ResponseText
    } catch
        return false
    path := "", pos := 1
    while (pos := RegExMatch(js, "s)\{[^{}]*\}", &m, pos)) {
        if RegExMatch(m[0], '"type":\s*"page"') && RegExMatch(m[0], '"webSocketDebuggerUrl":\s*"ws://[^/"]+(/[^"]+)"', &u) {
            path := u[1]
            break
        }
        pos += m.Len
    }
    if (path = "")
        return false
    hs := DllCall("winhttp\WinHttpOpen", "Ptr", 0, "UInt", 1, "Ptr", 0, "Ptr", 0, "UInt", 0, "Ptr")
    hc := hs ? DllCall("winhttp\WinHttpConnect", "Ptr", hs, "WStr", "127.0.0.1", "UShort", SP.port, "UInt", 0, "Ptr") : 0
    hr := hc ? DllCall("winhttp\WinHttpOpenRequest", "Ptr", hc, "WStr", "GET", "WStr", path, "Ptr", 0, "Ptr", 0, "Ptr", 0, "UInt", 0, "Ptr") : 0
    ws := 0
    if hr {
        DllCall("winhttp\WinHttpSetOption", "Ptr", hr, "UInt", 114, "Ptr", 0, "UInt", 0)       ; UPGRADE_TO_WEB_SOCKET
        DllCall("winhttp\WinHttpSetTimeouts", "Ptr", hr, "Int", 2000, "Int", 2000, "Int", 2000, "Int", 4000)
        if DllCall("winhttp\WinHttpSendRequest", "Ptr", hr, "Ptr", 0, "UInt", 0, "Ptr", 0, "UInt", 0, "UInt", 0, "UPtr", 0)
            && DllCall("winhttp\WinHttpReceiveResponse", "Ptr", hr, "Ptr", 0)
            ws := DllCall("winhttp\WinHttpWebSocketCompleteUpgrade", "Ptr", hr, "UPtr", 0, "Ptr")
        DllCall("winhttp\WinHttpCloseHandle", "Ptr", hr)
    }
    SP.ws := ws, SP.hc := hc, SP.hs := hs
    if !ws
        SpDrop()
    return !!ws
}

SpDrop() {
    for k in ["ws", "hc", "hs"]
        if SP.%k%
            DllCall("winhttp\WinHttpCloseHandle", "Ptr", SP.%k%), SP.%k% := 0
}

SpSend(msg) {
    n := StrPut(msg, "UTF-8") - 1, buf := Buffer(n + 1)
    StrPut(msg, buf, "UTF-8")
    return !DllCall("winhttp\WinHttpWebSocketSend", "Ptr", SP.ws, "UInt", 2, "Ptr", buf, "UInt", n)
}

SpRecv() {                                          ; одно сообщение целиком (может прийти кусками); 0 - связь оборвалась
    static buf := Buffer(65536)
    out := Buffer(0), total := 0
    loop {
        got := 0, typ := 0
        if DllCall("winhttp\WinHttpWebSocketReceive", "Ptr", SP.ws, "Ptr", buf, "UInt", buf.Size, "UInt*", &got, "UInt*", &typ)
            || (typ = 4)
            return 0
        out.Size := total + got
        DllCall("RtlMoveMemory", "Ptr", out.Ptr + total, "Ptr", buf, "UPtr", got)
        total += got
        if (typ = 0 || typ = 2)
            break
    }
    return StrGet(out, total, "UTF-8")
}

SpCall(method, params := "{}") {                    ; метод CDP -> ответ JSON строкой (или "")
    if (!SP.ws && !(SpAlive() && SpConnect()))
        return ""
    id := ++SP.id
    if !SpSend('{"id":' id ',"method":"' method '","params":' params '}') {
        SpDrop()
        return ""
    }
    loop 200 {
        r := SpRecv()
        if (Type(r) != "String") {
            SpDrop()
            return ""
        }
        if RegExMatch(r, '^\{"id":' id '[,}]')
            return r
    }
    return ""
}

SpEval(expr) {                                      ; JS на странице плеера -> значение строкой
    r := SpCall("Runtime.evaluate", '{"expression":' JStr(expr) ',"returnByValue":true}')
    if RegExMatch(r, '"result":\{"type":"string","value":"((?:[^"\\]|\\.)*)"', &m)
        return JUnStr(m[1])
    if RegExMatch(r, '"result":\{"type":"(?:number|boolean)","value":([^,}]+)', &m)
        return m[1]
    return ""
}

SpNav(url) => SpCall("Page.navigate", '{"url":' JStr(url) '}')

SpBtn(name) => SpEval("(()=>{const b=document.querySelector('[data-testid=`"control-button-" name "`"]');if(b){b.click();return 1}return 0})()")

SpStop() {
    if SpAlive() {
        DetectHiddenWindows true
        try WinClose SP.win
        if !ProcessWaitClose(SP.pid, 3)
            try ProcessClose SP.pid
    }
    SpDrop()
    SP.pid := 0, SP.win := 0
}

JStr(s) {
    s := StrReplace(s, "\", "\\"), s := StrReplace(s, '"', '\"')
    s := StrReplace(s, "`n", "\n"), s := StrReplace(s, "`r", "\r"), s := StrReplace(s, "`t", "\t")
    return '"' s '"'
}

JUnStr(s) {
    if !InStr(s, "\")
        return s
    out := "", i := 1, n := StrLen(s)
    while (i <= n) {
        c := SubStr(s, i, 1)
        if (c != "\") {
            out .= c, i++
            continue
        }
        e := SubStr(s, i + 1, 1)
        if (e == "n")
            out .= "`n"
        else if (e == "t")
            out .= "`t"
        else if (e == "r")
            out .= "`r"
        else if (e == "u")
            out .= Chr(Integer("0x" SubStr(s, i + 2, 4))), i += 4
        else if (e != "b" && e != "f")
            out .= e
        i += 2
    }
    return out
}

; что играет: название, исполнитель, playing/paused, позиция, длина, вошёл (1/0/-1), обложка, путь, сайт, подпись кнопки
SpStateJs() {
    static js := "
    (
(()=>{const q=s=>document.querySelector(s),m=navigator.mediaSession,md=m&&m.metadata;
const a=md&&md.artwork&&md.artwork.length?md.artwork[md.artwork.length-1].src:'';
const p=q('[data-testid="playback-position"]'),d=q('[data-testid="playback-duration"]'),pp=q('[data-testid="control-button-playpause"]');
const lg=q('[data-testid="login-button"]')?0:(location.host==='open.spotify.com'&&q('[data-testid="top-bar-back-button"],[data-testid="user-widget-link"]'))?1:-1;
return [md?md.title:'',md?md.artist:'',m?m.playbackState:'',p?p.textContent:'',d?d.textContent:'',lg,a,
location.pathname,location.host,pp?(pp.getAttribute('aria-label')||''):''].join('\u001f')})()
    )"
    return js
}

; включить n-й трек открытой страницы плейлиста: листает список (строки подгружаются по мере прокрутки) и жмёт ▶ в строке
SpPlayJs(n) {
    js := "
    (
(async()=>{window.__pt='wait';const sl=ms=>new Promise(r=>setTimeout(r,ms)),n=%N%;
const ck=document.querySelector('#onetrust-accept-btn-handler');if(ck)ck.click();
const rows=()=>[...document.querySelectorAll('[data-testid="tracklist-row"]')];
const ri=r=>{const p=r.closest('[aria-rowindex]');return p?+p.getAttribute('aria-rowindex')-1:0};
for(let i=0;i<80&&!rows().length;i++)await sl(250);
if(!rows().length){window.__pt='norows';return}
const sp=el=>{while(el&&el!==document.body){const s=getComputedStyle(el);
 if(/(auto|scroll)/.test(s.overflowY)&&el.scrollHeight>el.clientHeight+4)return el;el=el.parentElement}
 return document.scrollingElement};
const sc=sp(rows()[0]);
for(let i=0;i<150;i++){
 const r=rows().find(r=>ri(r)===n);
 if(r){r.scrollIntoView({block:'center'});await sl(200);
  const b=r.querySelector('[aria-colindex="1"] button');
  if(b)b.click();else r.dispatchEvent(new MouseEvent('dblclick',{bubbles:true,cancelable:true,view:window}));
  window.__pt='ok';return}
 const lo=Math.min(...rows().map(ri)),t=sc.scrollTop;
 sc.scrollTop+=(n<lo?-1:1)*sc.clientHeight*0.7;await sl(200);if(sc.scrollTop===t)break}
window.__pt='notfound'})()
    )"
    return StrReplace(js, "%N%", n)
}

Tile(x, y, w, h, cap, val, unit, col) {
    GlassCard(x, y, w, h, 14)
    Ellipse(x + 13, y + 15, 7, 7, ARGB(col))
    Txt(cap, x + 25, y + 8, w - 30, 20, ARGB(TEXT2), 11.5)
    vs := IsNumber(val) ? FmtNum(val) : val        ; строка - уже готовая (например, время «1:24»)
    Txt(vs, x + 12, y + 30, w - 20, 36, ARGB(TEXT1), 25, 1)
    vw := TxtW(vs, 25, 1)
    Txt(unit, x + 12 + vw + 3, y + 40, 40, 22, ARGB(TEXT3), 11)
}

Graph(x, y, w, h) {
    GlassCard(x, y, w, h)
    Txt("Активность за минуту", x + 16, y + 10, 200, 20, ARGB(TEXT1), 12.5, 1)
    lx := x + w - 16
    for L in [["комбо", CYAN], ["клики", PINK], ["спам", ACCENT]] {
        tw := TxtW(L[1], 11)
        lx -= tw
        Txt(L[1], lx, y + 10, tw + 6, 20, ARGB(TEXT2), 11)
        lx -= 11
        Ellipse(lx, y + 17, 7, 7, ARGB(L[2]))
        lx -= 12
    }
    gx := x + 16, gy := y + 42, gw := w - 32, gh := h - 62
    mx := 5
    for v in histSpam
        mx := Max(mx, v)
    for v in histClick
        mx := Max(mx, v)
    mx *= 1.15
    Loop 4
        Line(gx, gy + gh * (A_Index - 1) / 3, gx + gw, gy + gh * (A_Index - 1) / 3, ARGB("FFFFFF", (A_Index = 4) ? 30 : 12))
    n := histCombo.Length, stp := gw / (n - 1)
    for i, v in histCombo
        if v {
            bh := Min(gh * 0.6, 10 + v * 8)
            Box(gx + (i - 1) * stp - 1.5, gy + gh - bh, 3, bh, 1.5, [ARGB(CYAN, 230), ARGB(CYAN, 60), 1])
        }
    Area(histClick, PINK, gx, gy, gw, gh, mx)
    Area(histSpam, ACCENT, gx, gy, gw, gh, mx)



}

; линия с заливкой под ней
Area(arr, col, gx, gy, gw, gh, mx) {
    n := arr.Length, stp := gw / (n - 1)
    pts := Buffer(8 * (n + 2))
    for i, v in arr
        NumPut("Float", gx + (i - 1) * stp, "Float", gy + gh - v / mx * gh, pts, (i - 1) * 8)
    NumPut("Float", gx + gw, "Float", gy + gh, "Float", gx, "Float", gy + gh, pts, n * 8)
    path := 0, pen := 0
    DllCall("gdiplus\GdipCreatePath", "Int", 0, "Ptr*", &path)
    DllCall("gdiplus\GdipAddPathLine2", "Ptr", path, "Ptr", pts, "Int", n + 2)
    DllCall("gdiplus\GdipClosePathFigure", "Ptr", path)
    br := MakeBrush([ARGB(col, 120), ARGB(col, 0), 1], gx, gy, gw, gh)
    DllCall("gdiplus\GdipFillPath", "Ptr", DG, "Ptr", br, "Ptr", path)
    DllCall("gdiplus\GdipDeleteBrush", "Ptr", br)
    DllCall("gdiplus\GdipDeletePath", "Ptr", path)
    DllCall("gdiplus\GdipCreatePen1", "UInt", ARGB(col), "Float", 1.8, "Int", 0, "Ptr*", &pen)
    DllCall("gdiplus\GdipSetPenLineJoin", "Ptr", pen, "Int", 2)
    DllCall("gdiplus\GdipDrawLines", "Ptr", DG, "Ptr", pen, "Ptr", pts, "Int", n)
    DllCall("gdiplus\GdipDeletePen", "Ptr", pen)
}

SumCombo() {
    t := 0
    for c in statCombo
        t += c
    return t
}

FmtNum(n) {                                    ; 12345 -> "12 345"
    str := String(n), out := ""
    while (StrLen(str) > 3)
        out := " " SubStr(str, -3) out, str := SubStr(str, 1, -3)
    return str out
}

Uptime() {
    sec := (A_TickCount - startTick) // 1000
    return Format("{:02}:{:02}:{:02}", sec // 3600, Mod(sec // 60, 60), Mod(sec, 60))
}

; раз в секунду: сколько нажато за секунду - в историю для графика
StatTick() {
    global lastSpam, lastClick, lastCombo
    tc := SumCombo()
    histSpam.Push(statSpam - lastSpam), histClick.Push(statClick - lastClick), histCombo.Push(tc - lastCombo)
    for arr in [histSpam, histClick, histCombo]
        while (arr.Length > 60)
            arr.RemoveAt(1)
    lastSpam := statSpam, lastClick := statClick, lastCombo := tc
    global rbRunning := ProcessExist(RB_EXE), TD_RB
    if (TD_DATE != A_YYYY A_MM A_DD)              ; полночь - «Сегодня» с нуля
        TodayReset()
    if rbRunning
        TD_RB++
    if (uiReady && LiveFx() && PanelShown())      ; вышел из игры - снег/пульс снова идут
        EnsureFrame()
    static n := 0
    if (Mod(++n, 60) = 0)                         ; раз в минуту - в ini (и при выходе), чтобы не потерять
        SaveStats()
    shown := ((curTab = 2 || curTab = 7 || (FULL && curTab = 1)) && uiReady && PanelShown())   ; «Монитор» - счётчики, «Главная» - запущен ли Roblox
    FpsTick(shown && curTab = 7 && rbRunning)     ; FPS внизу «Главной» - только пока её видно
    if (shown && curTab = 7)                      ; 16 дек: нагрузка ПК и статус серверов Roblox - тоже только для «Главной»
        PcLoadTick(), RbStatusTick()
    if shown
        Invalidate()
}

; новый день: итоги на сейчас - база, время в игре с нуля
TodayReset(tot := 0) {
    global TD_DATE, TD_RB
    if (!tot && TD_DATE != "")                    ; полночь при открытом PomiTrap - итоги ушедшего дня в [Days] («Неделя»)
        SaveStats()
    TD_DATE := A_YYYY A_MM A_DD, TD_RB := 0
    for k in ["Spam", "Click", "Combo"] {
        TD_B[k] := tot ? tot[k] : AllStat(k)
        try IniWrite TD_B[k], INI, "Today", "B" k
    }
    try IniWrite TD_DATE, INI, "Today", "Date"
    try IniWrite 0, INI, "Today", "Rb"
}
Today(k) => Max(0, AllStat(k) - TD_B[k])

AllStat(k) => ALL0[k] + Map("Spam", statSpam, "Click", statClick, "Combo", SumCombo(), "Sec", (A_TickCount - startTick) // 1000)[k]
SaveStats() {
    for k in ["Spam", "Click", "Combo", "Sec"]
        try IniWrite AllStat(k), INI, "Stats", k
    try IniWrite TD_RB, INI, "Today", "Rb"
    try IniWrite TD_RB "|" (Today("Spam") + Today("Click")) "|" Today("Combo"), INI, "Days", TD_DATE   ; для «Недели»
}
FmtHours(sec) => (sec >= 3600) ? (sec // 3600) " ч " Mod(sec // 60, 60) " мин" : (sec // 60) " мин"

; ---------- «Неделя» (16 дек): 7 дней - время в Roblox, нажатия, комбо ----------
; [Days] в ini: ГГГГММДД=сек|нажатий|комбо (пишет SaveStats). Дни до появления [Days] - время по логам Roblox (только время).
WeekData() {
    static cache := 0, cT := 0
    if (!cache || A_TickCount - cT > 30000) {
        cT := A_TickCount, nc := [], logs := LogDaySec()
        Loop 7 {
            d := FormatTime(DateAdd(A_Now, A_Index - 7, "Days"), "yyyyMMdd")
            v := IniRead(INI, "Days", d, ""), p := StrSplit(v, "|")
            if (p.Length >= 3 && IsInteger(p[1]) && IsInteger(p[2]) && IsInteger(p[3]))
                nc.Push({d: d, sec: Integer(p[1]), press: Integer(p[2]), combo: Integer(p[3]), est: false})
            else
                nc.Push({d: d, sec: logs.Has(d) ? logs[d] : 0, press: -1, combo: -1, est: logs.Has(d)})
        }
        cache := nc
    }
    last := cache[7]                               ; сегодня - живые цифры
    if (last.d = TD_DATE)
        last.sec := TD_RB, last.press := Today("Spam") + Today("Click"), last.combo := Today("Combo"), last.est := false
    return cache
}
; сколько секунд Roblox был открыт по дням - по логам (создан → последняя запись); считается раз за запуск
LogDaySec() {
    static m := 0
    if m
        return m
    m := Map()
    Loop Files EnvGet("LOCALAPPDATA") "\Roblox\logs\*_Player_*.log" {
        if InStr(A_LoopFileName, "CrashHandler")
            continue
        d := SubStr(A_LoopFileTimeCreated, 1, 8), s := DateDiff(A_LoopFileTimeModified, A_LoopFileTimeCreated, "Seconds")
        if (s > 0 && s < 86400)
            m[d] := (m.Has(d) ? m[d] : 0) + s
    }
    return m
}

; ---------- нагрузка ПК (16 дек): процессор по GetSystemTimes раз в секунду, память - GlobalMemoryStatusEx ----------
global PCL := {cpu: -1, ram: -1, i: 0, k: 0, u: 0}
PcLoadTick() {
    i := 0, k := 0, u := 0
    if DllCall("GetSystemTimes", "Int64*", &i, "Int64*", &k, "Int64*", &u) {
        if (PCL.k && (tot := (k - PCL.k) + (u - PCL.u)) > 0)       ; kernel уже включает idle
            PCL.cpu := Round(100 * (tot - (i - PCL.i)) / tot)
        PCL.i := i, PCL.k := k, PCL.u := u
    }
    ms := Buffer(64, 0), NumPut("UInt", 64, ms, 0)
    if DllCall("GlobalMemoryStatusEx", "Ptr", ms)
        PCL.ram := NumGet(ms, 4, "UInt")
}

; ---------- статус серверов Roblox (16 дек): status.roblox.com (status.io), раз в 2 минуты, в фоне ----------
; code: 100 работает, 200 тех. работы, 300 тормозит, 400 частичный сбой, 500 сбой, 600 проблема безопасности; 0 - ещё не знаем
global RBS := {code: 0, player: "", t: 0, req: 0, rt: 0}
RbStatusTick() {
    S := RBS
    if S.req {
        done := false
        try done := S.req.WaitForResponse(0)
        if done {
            body := ""
            try body := (S.req.Status = 200) ? S.req.ResponseText : ""
            if RegExMatch(body, 's)"status_overall"\s*:\s*\{[^}]*?"status_code"\s*:\s*(\d+)', &m)
                S.code := Integer(m[1])
            if RegExMatch(body, '"name"\s*:\s*"Player"\s*,\s*"status"\s*:\s*"([^"]+)"', &m)
                S.player := m[1]
            S.req := 0, S.t := A_TickCount
        } else if (A_TickCount - S.rt > 15000)       ; не ответили - попробуем позже, старое значение оставим
            S.req := 0, S.t := A_TickCount - 60000
        return
    }
    if (S.t && A_TickCount - S.t < 120000)
        return
    try {
        S.req := ComObject("WinHttp.WinHttpRequest.5.1")
        S.req.Open("GET", "https://api.status.io/1.0/status/59db90dbcdeb2f04dadcf16d", true)
        S.req.Send(), S.rt := A_TickCount
    } catch
        S.req := 0, S.t := A_TickCount - 60000
}
RbStName(s) => (s = "Operational") ? "работает" : (s = "Degraded Performance") ? "тормозит"
    : (s = "Planned Maintenance") ? "тех. работы" : InStr(s, "Disruption") ? "сбой" : s
RbStatusInfo() {
    c := RBS.code
    return (c = 0) ? {txt: "статус Roblox…", col: TEXT3}
        : (c = 100) ? {txt: "Roblox работает", col: OK_CLR}
        : (c = 200) ? {txt: "у Roblox тех. работы", col: WARN_CLR}
        : (c = 300) ? {txt: "Roblox тормозит", col: WARN_CLR}
        : (c = 400) ? {txt: "у Roblox частичный сбой", col: WARN_CLR}
        : {txt: "у Roblox сбой", col: RED}
}

; ---------- вкладка "Настройки" ----------
Section(title, y) {
    global secOpen
    an := ANCH[rTab]                               ; для поиска: раздел тянется до следующего
    if (secOpen != "" && an.Has(secOpen))
        an[secOpen][2] := y - 18 - an[secOpen][1]
    an[title] := [y, 0, COLX], secOpen := title

    PartHole(COLX + 2, y, TxtW(title, 10.5, 1) + 6, 18)
    Txt(title, COLX + 4, y, 300, 18, ARGB(TEXT3), 10.5, 1)
    return y + 24
}

DrawSettings(y) {
    x := 14, w := CNT_W
    y := Section("РАЗМЕР ПАНЕЛИ", y)
    PartHole(x, y, w, 30)
    cur := 0
    for j, v in SCALES
        cur := (v = SCALE) ? j : cur
    Seg("scale", x, y, w, 30, ["100%", "125%", "150%", "175%", "200%"], cur, (j) => SetScale(SCALES[j])
        , "Размер панели · Ctrl + колесо мыши — плавно, за уголок справа внизу — высота")
    y += 30 + 18

    ; (16 дек тут был раздел «Клава и мышь в игре» - перенесён на «Главную» под стрелочку, как сервера у «Зайти обратно»)

    y := Section("ГОРЯЧИЕ КЛАВИШИ", y)
    rows := [["Вкл / выкл макрос", "mt"], ["Сменить профиль", "pt"], ["Спрятать / показать панель", "ht"], ["Закрыть PomiTrap", "xt"]]
    ch := rows.Length * 44 + 4
    GlassCard(x, y, w, ch)
    TyanUnder(x, y, w, ch, 11)
    ry := y + 2
    for i, r in rows {
        Txt(r[1], x + 16, ry, 200, 44, ARGB(TEXT1), 12.5)
        KeyChip(r[2], x + w - 14 - 112, ry + 7, 112, 30, "set_" r[2])
        if (i < rows.Length)
            Line(x + 16, ry + 44, x + w - 16, ry + 44, ARGB("FFFFFF", 14))
        ry += 44
    }
    Decor(x, y, w, 11)
    y += ch + 18

    y := Section("РАБОТА", ColTo(2, y, 18)), x := COLX
    ch := 6 * 52 + 46 + 4
    GlassCard(x, y, w, ch)
    TyanUnder(x, y, w, ch, 13)
    ry := y + 2
    Txt("Только в Roblox", x + 16, ry + 16, 230, 20, ARGB(TEXT1), 12.5)
    Toggle("onlyrb", x + w - 14 - 40, ry + 15, ONLY_RB, () => ToggleOnlyRb()
        , "Бинды срабатывают, только когда открыт Roblox; спам и автоклик сами встают, если переключишься")
    ry += 52
    Line(x + 16, ry, x + w - 16, ry, ARGB("FFFFFF", 14))
    Txt("Пауза в чате", x + 16, ry + 16, 230, 20, ARGB(TEXT1), 12.5)
    Toggle("chatp", x + w - 14 - 40, ry + 15, CHATP, () => ToggleChatPause()
        , "Пока пишешь в чат Roblox, Tab, комбо и автоклик не срабатывают")
    ry += 52
    Line(x + 16, ry, x + w - 16, ry, ARGB("FFFFFF", 14))
    Txt("Анти-АФК", x + 16, ry + 16, 230, 20, ARGB(TEXT1), 12.5)
    Toggle("afk", x + w - 14 - 40, ry + 15, AFK, () => ToggleAfk()
        , "Roblox кикает через 20 мин без движения. Если 15 мин ничего не жмёшь в Roblox (даже если сидишь в другом окне) — на миг открою Roblox, прыгну и верну окно")
    ry += 52
    Line(x + 16, ry, x + w - 16, ry, ARGB("FFFFFF", 14))
    Txt("Запуск вместе с Windows", x + 16, ry + 16, 250, 20, ARGB(TEXT1), 12.5)
    Toggle("autorun", x + w - 14 - 40, ry + 15, FileExist(STARTUP_LNK) != "", () => ToggleAutostart()
        , "Ярлык в папке «Автозагрузка» Windows")
    ry += 52
    Line(x + 16, ry, x + w - 16, ry, ARGB("FFFFFF", 14))
    Txt("Звуки", x + 16, ry + 16, 230, 20, ARGB(TEXT1), 12.5)
    Toggle("snd", x + w - 14 - 40, ry + 15, SOUNDS, () => ToggleSounds(), "Короткий звук при включении и выключении")
    ry += 52
    Line(x + 16, ry, x + w - 16, ry, ARGB("FFFFFF", 14))
    Txt("Звук на комбо", x + 16, ry + 16, 230, 20, ARGB(SOUNDS ? TEXT1 : TEXT3), 12.5)
    Toggle("sndc", x + w - 14 - 40, ry + 15, SND_COMBO, () => ToggleComboSnd(), "Короткий щелчок, когда срабатывает комбо")
    ry += 52
    Line(x + 16, ry, x + w - 16, ry, ARGB("FFFFFF", 14))
    Txt("Громкость", x + 16, ry, 100, 46, ARGB(SOUNDS ? TEXT1 : TEXT3), 12.5)
    cur := 0
    for j, v in SND_VOLS
        cur := (v = SND_VOL) ? j : cur
    Seg("sndvol", x + w - 14 - 226, ry + 9, 226, 28, ["10%", "25%", "50%", "75%", "100%"], cur
        , (j) => SetSndVol(SND_VOLS[j]), "Громкость звуков макроса (общая громкость Windows не меняется)")
    y += ch + 18

    y := Section("ПЛАШКИ", ColTo(3, y, 18)), x := COLX
    ch := 52 + 64 + 44 + 44 + 52 + 4
    GlassCard(x, y, w, ch)
    TyanUnder(x, y, w, ch, 17)
    ry := y + 2, tcl := TOASTS ? TEXT1 : TEXT3
    Txt("Плашки на экране", x + 16, ry + 16, 230, 20, ARGB(TEXT1), 12.5)
    Toggle("toasts", x + w - 14 - 40, ry + 15, TOASTS, () => ToggleToasts()
        , "Вкл/выкл, профиль, спам — плашкой на экране (в игре видно, кликам не мешает)")
    ry += 52
    Line(x + 16, ry, x + w - 16, ry, ARGB("FFFFFF", 14))
    Txt("Где", x + 16, ry + 6, 200, 20, ARGB(tcl), 12.5)
    Seg("tpos", x + 14, ry + 30, w - 28, 28, ["Сверху", "Снизу", "Слева", "Справа"], TOAST_POS
        , (j) => SetToastOpt("ToastPos", j), "Где на экране появляется плашка (слева/справа — в верхнем углу)")
    ry += 64
    Line(x + 16, ry, x + w - 16, ry, ARGB("FFFFFF", 14))
    Txt("Размер", x + 16, ry, 100, 44, ARGB(tcl), 12.5)
    Seg("tsize", x + w - 14 - 226, ry + 8, 226, 28, ["Мелкие", "Обычные", "Крупные"], TOAST_SIZE
        , (j) => SetToastOpt("ToastSize", j), "Размер плашки")
    ry += 44
    Line(x + 16, ry, x + w - 16, ry, ARGB("FFFFFF", 14))
    Txt("Висит", x + 16, ry, 100, 44, ARGB(tcl), 12.5)
    cur := 0
    for j, v in TOAST_TIMES
        cur := (v = TOAST_MS) ? j : cur
    Seg("ttime", x + w - 14 - 226, ry + 8, 226, 28, ["0,5 с", "1 с", "2 с", "3 с"], cur
        , (j) => SetToastOpt("ToastTime", TOAST_TIMES[j]), "Сколько плашка держится на экране, прежде чем погаснуть")
    ry += 44
    Line(x + 16, ry, x + w - 16, ry, ARGB("FFFFFF", 14))
    Txt("Цветные значки", x + 16, ry + 16, 230, 20, ARGB(tcl), 12.5)
    Toggle("tcolor", x + w - 14 - 40, ry + 15, TOAST_COLOR, () => ToggleToastColor()
        , "Выкл — все плашки в цвет акцента панели")
    y += ch + 10
    Btn("tdemo", x, y, w, 36, "Показать пример", () => TOASTS ? ToastDemo() : Tip("Плашки выключены")
        , "Показать плашку — каждый раз другой тип")
    y += 36 + 18

    y := Section("ПОДЕЛИТЬСЯ БИНДАМИ", ColTo(1, y, 18)), x := COLX
    hw := (w - 8) / 2
    Btn("bexp", x, y, hw, 36, "Скопировать код", () => ExportBinds(), "Код с биндами профиля «" PROF_NAMES[PROF] "» — в буфер обмена, кинь другу")
    Btn("bimp", x + hw + 8, y, hw, 36, "Вставить код", () => ImportBinds(), "Взять бинды из скопированного кода в текущий профиль")

    y += 36 + 18

    y := Section("ОКНО", ColTo(3, y, 18)), x := COLX
    ch := 46 + 46 + 44 + 44 + 4                  ; «Цвет», «Живая панель», «Вид» - на вкладке "Оформление"
    GlassCard(x, y, w, ch)
    ry := y + 2
    Txt("Фон", x + 16, ry, 120, 46, ARGB(TEXT1), 12.5)
    Btn("bgpick", x + w - 14 - 196, ry + 9, 96, 28, "Сменить", () => PickBg(), "Своя картинка на фон панели")
    Btn("bgreset", x + w - 14 - 96, ry + 9, 96, 28, "Как было", () => ResetLook(), "Родной фон и фиолетовый цвет")
    ry += 46
    Line(x + 16, ry, x + w - 16, ry, ARGB("FFFFFF", 14))
    Txt("Затемнение", x + 16, ry, 120, 46, ARGB(TEXT1), 12.5)
    Seg("dim", x + w - 14 - 196, ry + 9, 196, 28, ["Светлее", "Средне", "Темнее"], DIM, (j) => SetDim(j), "Насколько затемнять картинку фона")
    ry += 46
    Line(x + 16, ry, x + w - 16, ry, ARGB("FFFFFF", 14))
    Txt("Поверх всех окон", x + 16, ry, 230, 44, ARGB(TEXT1), 12.5)
    Toggle("pin2", x + w - 14 - 40, ry + 11, PIN, () => TogglePin(), "Панель всегда сверху (то же, что булавка в шапке)")
    ry += 44
    Line(x + 16, ry, x + w - 16, ry, ARGB("FFFFFF", 14))
    Txt("На весь экран", x + 16, ry, 230, 44, ARGB(TEXT1), 12.5)

    Toggle("full2", x + w - 14 - 40, ry + 11, FULL, () => ToggleFull()
        , "Широкая панель в три колонки на весь экран (то же, что кнопка в шапке; выйти — F11 или Esc)")
    y += ch + 18

    y := Section("ССЫЛКИ", ColTo(1, y, 18)), x := COLX
    lw := (w - 3 * 8) / 4
    links := [["tiktok", "https://www.tiktok.com", "TikTok"], ["youtube", "https://www.youtube.com", "YouTube"]
        , ["chatgpt", "https://chatgpt.com", "ChatGPT"], ["discord", DISCORD_RUN, "Discord"]]
    for j, L in links
        Btn("lg" j, x + (j - 1) * (lw + 8), y, lw, 36, L[3], OpenUrl.Bind(L[2]), "Открыть " L[3])
    y += 36 + 18
    y := ColTo(2, y, 18), x := COLX
    return SettingsTail(x, y, w)
}

; ---------- вкладка "Оформление" (с v79 "Украшения", с v80 - "Оформление" и тут же «Цвет» из Настроек) ----------
DrawDecor(y) {
    x := 14, w := CNT_W
    ; ОКНО И ПЛАШКИ - что на самом PomiTrap и на плашках
    y := Section("ОКНО И ПЛАШКИ", y)
    all := AllTyans(), tc := 44, cols := Max(1, Floor((w - 28) / tc))
    tyRows := Ceil(all.Length / cols), tyH := all.Length ? 32 + tyRows * tc + 6 : 0
    ch := 72 + 44 + 64 + tyH + 64 + 44 + 4
    GlassCard(x, y, w, ch)
    TyanUnder(x, y, w, ch, 23)
    ry := y + 2, tcl := TOASTS ? TEXT1 : TEXT3, vcl := OVL ? TEXT1 : TEXT3
    ; цвет кнопок, подсветки и рамки (с v80 здесь; раньше - в Настройках → Оформление)
    Txt("Цвет", x + 16, ry + 4, 200, 26, ARGB(TEXT1), 12.5)
    custom := true
    for j, c in SWATCHES {
        Swatch("sw" j, x + 18 + (j - 1) * 29, ry + 36, 22, c, c = ACC_USR, SetAccent.Bind(c))
        custom := custom && (c != ACC_USR)
    }
    Swatch("swc", x + 18 + 10 * 29, ry + 36, 22, "", custom, () => PickAccentCustom(), "Свой цвет")
    ry += 72
    Line(x + 16, ry, x + w - 16, ry, ARGB("FFFFFF", 14))
    Txt("Прозрачность", x + 16, ry, 110, 44, ARGB(TEXT1), 12.5)
    cur := 1
    for j, v in OPAC_STEPS
        cur := (v = OPAC) ? j : cur
    Seg("opac", x + w - 14 - 206, ry + 8, 206, 28, ["Нет", "10%", "20%", "30%", "40%"], cur
        , (j) => SetOpacity(OPAC_STEPS[j]), "Насколько панель PomiTrap просвечивает — видно, что под ней")
    ry += 44
    Line(x + 16, ry, x + w - 16, ry, ARGB("FFFFFF", 14))
    Txt("Украшения окна", x + 16, ry + 6, 200, 20, ARGB(TEXT1), 12.5)

    Seg("season", x + 14, ry + 30, w - 28, 28, ["Тянки", "Зима", "Весна", "Лето", "Осень", "Нет"]
        , (SEASON = 5) ? 1 : (SEASON = 0) ? 6 : SEASON + 1, (j) => SetSeason([5, 1, 2, 3, 4, 0][j])
        , "Украшения окна PomiTrap: тянки — раскиданы где попало (ещё клик — перемешать), зима — снег, весна — сакура, лето — искорки, осень — листья")
    ry += 64
    if all.Length {                                ; какие тянки показывать: клик - убрать / вернуть
        Line(x + 16, ry, x + w - 16, ry, ARGB("FFFFFF", 14))
        n := 0
        for t in all
            n += TyanOn(t)
        Txt("Какие тянки", x + 16, ry + 6, 200, 20, ARGB(TEXT1), 12.5)
        Txt(n " из " all.Length, x + w - 116, ry + 6, 100, 20, ARGB(TEXT3), 11, 0, 2)
        gx := x + 14 + (w - 28 - cols * tc) / 2
        for i, t in all {
            cx := gx + Mod(i - 1, cols) * tc, cy := ry + 32 + (i - 1) // cols * tc
            on := TyanOn(t), id := "ty:" t[7], hv := HoverT(id)
            Box(cx + 2, cy + 2, tc - 4, tc - 4, 10, ARGB(on ? ACCENT : "FFFFFF", on ? 40 + 30 * hv : 8 + 14 * hv)
                , ARGB(on ? ACC_L : "FFFFFF", on ? 200 : 30 + 60 * hv), on ? 1.6 : 1)
            DrawTyanEntry(t, cx + tc / 2, cy + tc / 2, tc - 10, 0, on ? 1 : 0.3)
            if on
                Ellipse(cx + tc - 15, cy + 4, 11, 11, ARGB(ACCENT)), Icon(0xE73E, cx + tc - 15, cy + 4, 11, 11, ARGB(ON_ACC), 6.5)
            AddHit(cx, cy, tc, tc, id, ToggleTyan.Bind(t[7]), on ? "Клик — убрать эту тянку" : "Клик — вернуть эту тянку")
        }
        ry += tyH
    }
    Line(x + 16, ry, x + w - 16, ry, ARGB("FFFFFF", 14))
    Txt("Плашки", x + 16, ry + 6, 200, 20, ARGB(tcl), 12.5)
    Seg("tstyle", x + 14, ry + 30, w - 28, 28, ["Тянки", "Зима", "Весна", "Лето", "Осень", "Нет"]
        , (TOAST_SEA = 5) ? 1 : (TOAST_SEA = 0) ? 6 : TOAST_SEA + 1, (j) => SetToastOpt("ToastSea", [5, 1, 2, 3, 4, 0][j])
        , "Тема плашек: тянка, снег, сакура, солнце, листья; «Нет» — простая плашка без украшений")
    ry += 64
    Line(x + 16, ry, x + w - 16, ry, ARGB("FFFFFF", 14))
    Txt("Живая панель", x + 16, ry, 230, 44, ARGB(TEXT1), 12.5)

    Toggle("lively", x + w - 14 - 40, ry + 11, LIVELY, () => ToggleLively()
        , "Бегущий свет по рамке, блики на названии и кнопке вкл/выкл (на слабом ПК можно выключить)")
    y += ch + 18

    ; В ИГРЕ - поверх Roblox; своя тема, не зависит от панели
    y := Section("В ИГРЕ", ColTo(2, y, 18)), x := COLX
    ch := 98 + 64 + 64 + 98 + 44 + 44 + 44 + 44 + 4
    GlassCard(x, y, w, ch)
    TyanUnder(x, y, w, ch, 29)
    ry := y + 2
    Txt("Что падает", x + 16, ry + 6, 200, 20, ARGB(TEXT1), 12.5)

    Seg("gamefxsea", x + 14, ry + 30, w - 28, 28, ["Тянки", "Зима", "Весна", "Лето", "Осень", "Нет"]
        , !OVL ? 6 : (OVL_SEA = 5) ? 1 : OVL_SEA + 1, (j) => (j = 6) ? (OVL ? ToggleGameFx() : 0) : SetGameFxSea([5, 1, 2, 3, 4][j])
        , "Что падает на экране Roblox — своя тема, не зависит от панели; «Нет» — выключить визуалы в игре")
    FxColRow("fall", x, ry + 68, w)
    ry += 98
    ; фигурка - сразу под темой «В игре» (так попросили): тянка, снеговик, сакура, пломбир (MASCOT 5), тыква (MASCOT 4), нет
    Line(x + 16, ry, x + w - 16, ry, ARGB("FFFFFF", 14))
    Txt("Фигурка в игре", x + 16, ry + 6, 200, 20, ARGB(TEXT1), 12.5)

    ; 16 дек: котика (v82-v86) убрали по просьбе - снова старые фигурки под каждое время года (номера MASCOT прежние)
    Seg("mascot", x + 14, ry + 30, w - 28, 28, ["Тянка", "Снеговик", "Сакура", "Пломбир", "Тыква", "Нет"]
        , [6, 1, 2, 3, 5, 4][MASCOT + 1], (j) => SetMascot([1, 2, 3, 5, 4, 0][j])
        , "Фигурка в Roblox внизу справа — рядом с «Summon Sea Beast» в Blox Fruits: тянка гуляет, у снеговика падает морковка, сакура качается, пломбир тает, тыква улыбается; при комбо подпрыгивает", 0, 10.5)
    ry += 64
    ; 18 дек: котик (v84-v86) вернулся - отдельной строкой, можно вместе с фигуркой (встаёт рядом); наряд по времени года
    Line(x + 16, ry, x + w - 16, ry, ARGB("FFFFFF", 14))
    Txt("Котик за клавой", x + 16, ry + 6, 200, 20, ARGB(TEXT1), 12.5)

    Seg("gamecat", x + 14, ry + 30, w - 28, 28, ["Тянки", "Зима", "Весна", "Лето", "Осень", "Нет"]
        , [6, 1, 2, 3, 5, 4][GCAT + 1], (j) => SetGCat([1, 2, 3, 5, 4, 0][j])
        , "Белый котик за столом с клавой и мышкой справа от хотбара: жмёшь клавишу — хлопает лапой по клаве, кликаешь — по мышке. Наряд: тянки — сердечки, зима — шапка и шарф, весна — венок из сакуры, лето — шляпа и очки, осень — шляпа ведьмы; «Нет» — без котика")
    ry += 64
    Line(x + 16, ry, x + w - 16, ry, ARGB("FFFFFF", 14))
    Txt("След за мышкой", x + 16, ry + 6, 200, 20, ARGB(TEXT1), 12.5)

    Seg("gtrail", x + 14, ry + 30, w - 28, 28, ["Искры", "Сердечки", "Лепестки", "Лента", "Нет"]
        , TRAIL ? TRAIL : 5, (j) => SetTrail(j = 5 ? 0 : j)
        , "В Roblox за курсором тянется след: искры, сердечки, лепестки или светящаяся лента. Цвет — в ряду ниже")
    FxColRow("trail", x, ry + 68, w)
    ry += 98
    Line(x + 16, ry, x + w - 16, ry, ARGB("FFFFFF", 14))
    Txt("Сколько", x + 16, ry, 100, 44, ARGB(vcl), 12.5)
    Seg("gamefxamt", x + w - 14 - 226, ry + 8, 226, 28, ["Мало", "Средне", "Много"], OVL_AMT
        , (j) => SetGameFxAmt(j), "Сколько снежинок / листьев / тянок на экране игры")
    ry += 44
    Line(x + 16, ry, x + w - 16, ry, ARGB("FFFFFF", 14))
    Txt("Вспышка при комбо", x + 16, ry, 230, 44, ARGB(vcl), 12.5)
    Toggle("gburst", x + w - 14 - 40, ry + 11, GBURST, () => ToggleGBurst()
        , "Сработало комбо — у курсора в Roblox разлетаются сердечки / снежинки / искры по теме «В игре», края экрана вспыхивают")
    ry += 44
    Line(x + 16, ry, x + w - 16, ry, ARGB("FFFFFF", 14))
    Txt("Живой экран", x + 16, ry, 230, 44, ARGB(vcl), 12.5)

    Toggle("glively", x + w - 14 - 40, ry + 11, GLIVELY, () => ToggleGLively()
        , "В Roblox: огоньки бегут по краю экрана (при спаме и автоклике — быстрее), иногда падает звезда")
    ry += 44
    Line(x + 16, ry, x + w - 16, ry, ARGB("FFFFFF", 14))
    Txt("В цвет макро", x + 16, ry, 230, 44, ARGB(vcl), 12.5)

    Toggle("gacc", x + w - 14 - 40, ry + 11, GACC, () => ToggleGAcc()
        , "Всё, что падает в Roblox, огоньки, звёзды и вспышки — оттенками цвета, выбранного в «Цвет»; выключено — цвета темы или те, что выбраны в рядах выше")
    y += ch + 18
    y := ColTo(3, y, 18), x := COLX
    return DrawShiftlock(x, y, w)
}

; как Seg, но ширина кнопки - по тексту (семь вариантов в ряд); hint - функция от номера
SegFit(id, x, y, w, h, labels, cur, onPick, hint, fs := 10) {
    ws := [], sum := 0
    for s in labels
        ws.Push(TxtW(s, fs, 1)), sum += ws[A_Index]
    pad := (w - sum) / labels.Length
    Box(x, y, w, h, 9, ARGB("1E1E23"))
    cx := 0, bx := 0, bw := 0
    for i, v in ws {
        if (i = cur)
            bx := cx, bw := v + pad
        cx += v + pad
    }
    if cur {
        ax := Anim("seg:" id, bx), aw := Anim("segw:" id, bw)

        Box(x + ax + 2, y + 2, aw - 4, h - 4, 7, [ARGB(ACC_HI), ARGB(ACCENT), 1], ARGB("FFFFFF", 40), 1)
    }
    cx := x
    for i, s in labels {
        sw := ws[i] + pad, sid := id ":" i, hv := HoverT(sid)
        if (i != cur && hv > 0.01)
            Box(cx + 2, y + 2, sw - 4, h - 4, 7, ARGB("FFFFFF", 26 * hv))
        Txt(s, cx - 3, y, sw + 6, h, ARGB((i = cur) ? ON_ACC : (SubStr(s, 1, 1) = "+") ? ACC_L : TEXT2), fs, (i = cur) ? 1 : 0, 1)
        AddHit(cx, y, sw, h, sid, onPick.Bind(i), hint(i))
        cx += sw
    }
}

; КУРСОР (18 дек): своя картинка вместо курсора - скачал из гугла, перетащил на PomiTrap или «Выбрать картинку»
DrawShiftlock(x, y, w) {
    y := Section("КУРСОР", y)
    kind := SlKind(), pic := !kind && SL_SRC != "" && FileExist(SlSrcPath()), own := kind || pic
    ch := 104 + 44 + 64 + 44 + 4
    GlassCard(x, y, w, ch)
    TyanUnder(x, y, w, ch, 47)
    ; превью: «небо» из игры, курсор в настоящем размере по центру
    pv := 80, px := x + 14, py := y + 12
    Box(px, py, pv, pv, 12, [ARGB("5B8BD6"), ARGB("2F4F86"), 1], ARGB("FFFFFF", 40), 1)
    if (im := SlPreview()) {
        iw := 0, ih := 0
        DllCall("gdiplus\GdipGetImageWidth", "Ptr", im, "UInt*", &iw)
        DllCall("gdiplus\GdipGetImageHeight", "Ptr", im, "UInt*", &ih)
        sz := (SL_SRC != "") ? SL_PX : Max(iw, ih)       ; пока тянут ползунок - сразу в новом размере (файл - когда отпустят)
        k := Min(sz, pv - 8) / Max(iw, ih, 1)            ; больше 72 пикс. в окошко не влезает - уменьшено
        DllCall("gdiplus\GdipSetInterpolationMode", "Ptr", DG, "Int", 7)
        DrawImg(im, px + (pv - iw * k) / 2, py + (pv - ih * k) / 2, iw * k, ih * k)
    }
    AddHit(px, py, pv, pv, "slprev", () => SlPick(), "Так курсор выглядит в игре (в настоящем размере) · клик — выбрать другую картинку")
    tx := px + pv + 12, tw := x + w - 14 - tx
    Txt(kind ? ["Точка", "Крестик", "Круг", "Сердце", "Томат"][kind] : pic ? "Своя картинка" : "Родной курсор Roblox", tx, py + 4, tw, 22, ARGB(TEXT1), 13, 1)
    TxtWrap("Виден в Roblox, когда включён шифтлок. Свою картинку можно перетащить на это окно", tx, py + 28, tw, 56, ARGB(TEXT3), 10)
    ry := y + 104
    Line(x + 16, ry, x + w - 16, ry, ARGB("FFFFFF", 14))
    ; 28 дек: тот же выбор, что у курсора (вместо кнопок «Выбрать картинку» и «Как было»)
    SegFit("slseg", x + 14, ry + 8, w - 28, 28, ["Точка", "Крестик", "Круг", "Сердце", "Томат", "+ Добавить", "Нет"]
        , kind ? kind : pic ? 6 : 7, (j) => (j = 6) ? SlAdd() : (j = 7) ? SlReset() : SlSetKind(j)
        , (j) => (j = 6) ? "Своя картинка вместо курсора: PNG, JPG, WEBP…" (pic ? " · ещё клик — выбрать другую" : "")
            : (j = 7) ? "Вернуть родной курсор Roblox" : "Готовый курсор · в игре — после перезапуска Roblox")
    ry += 44
    Line(x + 16, ry, x + w - 16, ry, ARGB("FFFFFF", 14))
    ; размер - ползунок 16..128 пикс. (тянуть мышкой) и −/+ по 2 пикс. (в первой версии v88 было 4 кнопки: 24/32/48/64)
    Txt("Размер", x + 16, ry + 6, 150, 20, ARGB(own ? TEXT1 : TEXT3), 12.5)
    Txt(SL_PX " пикс." (SL_PX = 32 ? " · как родной" : ""), x + 130, ry + 6, w - 146, 20, ARGB(own ? ACC_L : TEXT3), 11.5, 1, 2)
    Btn("slminus", x + 14, ry + 30, 30, 28, "−", () => SlNudge(-2), "Меньше на 2 пикс.")
    Btn("slplus", x + w - 14 - 30, ry + 30, 30, 28, "+", () => SlNudge(2), "Больше на 2 пикс.")
    SlSlider(x + 14 + 30 + 14, ry + 30, w - 28 - 60 - 28, 28)
    ry += 64
    Line(x + 16, ry, x + w - 16, ry, ARGB("FFFFFF", 14))
    if pic {
        Txt("Убрать фон", x + 16, ry, 230, 44, ARGB(TEXT1), 12.5)
        Txt("белый, однотонный", x + 16 + TxtW("Убрать фон", 12.5) + 8, ry, 170, 44, ARGB(TEXT3), 10)
        Toggle("slbg", x + w - 14 - 40, ry + 11, SL_BG, () => SlSetOpt("Bg", !SL_BG)
            , "У картинок из гугла часто белый фон — он станет прозрачным (если по краям картинки один цвет)")
    } else {                                       ; у готовых курсоров - цвет
        Txt("Цвет", x + 16, ry, 60, 44, ARGB(kind ? TEXT1 : TEXT3), 12.5)
        cx := x + w - 14 - 9 * 27 + 5
        Swatch("slc0", cx, ry + 11, 20, UiAcc(ACC_USR), SL_COL = "", SlSetCol.Bind(""), "Как цвет макро")
        for j, c in XH_COLS
            Swatch("slc" j, cx + j * 27, ry + 11, 20, c, SL_COL = c, SlSetCol.Bind(c), "Цвет курсора (томат всегда красный)")
    }
    y += ch + 6
    if !rbRunning {
        Txt("Появится, когда зайдёшь в Roblox", x + 4, y, w - 8, 18, ARGB(TEXT3), 10.5, 0, 1)
        return y + 18
    }
    ; Roblox читает картинку курсора только при запуске - перезайти на тот же сервер прямо отсюда
    Btn("slgo", x, y + 4, w, 40, (ffRejoinT && A_TickCount - ffRejoinT < 4000) ? "Нажми ещё раз — перезайду" : "Показать в игре: перезайти"
        , () => FFPlay(true), "Новый курсор Roblox берёт только при запуске: закрою его и верну тебя на тот же сервер")
    return y + 48
}

; конец вкладки "Настройки": о программе, сброс, выход, обновление
SettingsTail(x, y, w) {
    y := Section("О POMITRAP", y)
    ch := TRIAL ? 172 : 126
    GlassCard(x, y, w, ch)
    Avatar(x + 16, y + 14, 40)
    Txt("PomiTrap", x + 66, y + 12, 200, 22, [ARGB("FFFFFF"), ARGB(ACC_L), 0], 14.5, 1)
    Txt("версия " APP_VER, x + 66, y + 34, 200, 18, ARGB(TEXT3), 11)
    licTxt := (LIC = "owner") ? "Версия автора" : TRIAL ? "Пробная версия · осталось " TrialLeftStr()
        : (LIC = "key") ? (KEY_OFF ? "Доступ отключён · ключ #" : "Лицензия активна · ключ #") LIC_ID : "Лицензия"
    Ellipse(x + 19, y + 67, 8, 8, ARGB((TRIAL || KEY_OFF) ? "FB923C" : "34D399"))
    Txt(licTxt, x + 34, y + 58, w - 50, 26, ARGB(TEXT2), 11.5)
    bw := (w - 32 - 12) / 3, by := y + 88
    Btn("news", x + 16, by, bw, 30, "Что нового", () => ShowModal("news"), "Что появилось в последних версиях")
    Btn("tour", x + 16 + bw + 6, by, bw, 30, "Знакомство", () => ShowModal("welcome"), "Коротко: как пользоваться PomiTrap")
    Btn("upd", x + 16 + 2 * (bw + 6), by, bw, 30, "Обновить", () => CheckUpdate(true), "Проверить, нет ли новой версии")
    if TRIAL {
        hw2 := (BUY_URL != "") ? (w - 32 - 6) / 2 : w - 32
        Btn("enterkey", x + 16, by + 40, hw2, 34, "Ввести ключ", () => SetTimer(EnterKey, -1), "Уже купил ключ — вставь его", "primary")
        if (BUY_URL != "")
            Btn("buy", x + 16 + hw2 + 6, by + 40, hw2, 34, "Купить · " BUY_PRICE, () => Run(BUY_URL), "Где купить ключ")
    }
    y += ch + 18

    hw := (w - 8) / 2
    Btn("reset", x, y, hw, 36, "Сбросить бинды", () => ResetBinds(), "Вернуть все клавиши и скорости как были по умолчанию")
    Btn("quit", x + hw + 8, y, hw, 36, "Выйти из PomiTrap", () => ExitApp(), "Закрыть макрос совсем" ShortKey("xt"), "danger")
    if (OUTDATED || (updInfo && updInfo.ver > APP_VER)) {      ; вышла новая версия - кнопка в самом конце
        y += 36 + 12
        nv := updInfo ? updInfo.ver : LatestSeen()
        Btn("updend", x, y, w, 42, updBusy ? "Скачиваю обновление…" : "Обновить до версии " nv, () => UpdateNow()
            , "Скачать новую версию — бинды, ключ и настройки останутся", "primary")
        if (UPD_MSG != "" && !updBusy && InStr(UPD_MSG, "Не получилось")) {
            Txt(UPD_MSG, x, y + 46, w, 18, ARGB("FF8A8D"), 10.5, 0, 1)
            return y + 64
        }
        return y + 42
    }
    return y + 36
}

Swatch(id, x, y, d, c, sel, fn, hint := "Цвет кнопок, подсветки и рамки") {
    hv := HoverT(id)
    if (sel || hv > 0.01)
        EllipseLine(x - 3.5, y - 3.5, d + 7, d + 7, ARGB("FFFFFF", sel ? 235 : 120 * hv), 1.6)
    if (c = "") {                                  ; свой цвет: радужный кружок с плюсом
        Ellipse(x, y, d, d, [ARGB("F472B6"), ARGB("22D3EE"), 2])
        Icon(0xE710, x, y, d, d, ARGB("FFFFFF"), 10)
    } else
        Ellipse(x, y, d, d, [ARGB(MixColor(c, "FFFFFF", 0.2)), ARGB(c), 2])
    AddHit(x - 4, y - 4, d + 8, d + 8, id, fn, hint)
}

LogoChip(id, x, y, w, h, name, url, title) {
    hv := HoverT(id)
    Box(x, y, w, h, 10, ARGB("F4F1FA", 215 + 40 * hv), ARGB(hv > 0.5 ? ACC_L : "FFFFFF", 60 + 120 * hv), 1.2)
    if (im := Img(A_ScriptDir "\logos\" name "-200.png"))
        DrawImg(im, x + (w - 56) / 2, y + (h - 27) / 2, 56, 27)
    else
        Txt(title, x, y, w, h, ARGB("2A2338"), 12, 1, 1)
    AddHit(x, y, w, h, id, () => OpenUrl(url), "Открыть " title)
}

; ---------- полоса прокрутки и подвал ----------
DrawScrollbar() {
    vh := ViewH()
    if (contentH <= vh + 1)
        return
    trk := vh - 8, th := Max(28, trk * vh / contentH)
    ty := VIEW_Y + 4 + (trk - th) * Min(1, scrollNow / (contentH - vh))
    Box(UI_W - 7, ty, 3, th, 1.5, ARGB(ACCENT, 160))
}

DrawFooter() {
    y := UI_H - FOOT_H
    Line(16, y, UI_W - 16, y, ARGB("FFFFFF", 16))
    AddHit(0, y, UI_W - 30, FOOT_H, "drag")
    fm := FFMsgOn()                                ; что сделалось на вкладке "Флаги" - видно несколько секунд
    Txt(fm ? FF_MSG : hoverHint, 16, y + 1, UI_W - 50, FOOT_H - 2
        , ARGB(fm ? ACC_L : (hoverHint != "") ? TEXT2 : TEXT3), 11)
    if FULL                                        ; на весь экран высота своя - уголка нет
        return
    hv := HoverT("grip"), col := MixARGB(ARGB(TEXT3), ARGB(ACC_L), Max(hv, gripY != "" ? 1 : 0))
    for p in [[0, 0], [1, 0], [0, 1], [2, 0], [1, 1], [0, 2]]
        Ellipse(UI_W - 13 - p[1] * 4.5, UI_H - 12 - p[2] * 4.5, 2.6, 2.6, col)
    AddHit(UI_W - 30, y + 2, 28, FOOT_H - 2, "grip", 0, "Потяни вверх/вниз — высота панели")
}

DefaultHint() {
    out := ""
    for p in [["mt", "вкл/выкл"], ["ht", "спрятать"], ["xt", "выход"]]
        if (B[p[1]] != "")
            out .= (out = "" ? "" : "   ·   ") (MOUSE_SHORT.Has(B[p[1]]) ? MOUSE_SHORT[B[p[1]]] : B[p[1] "n"]) " — " p[2]
    return (out = "") ? "PomiTrap v" APP_VER : out
}

; ---------- поверх: снег, пульс, вспышки (рисуется каждый кадр) ----------
DrawOverlay() {
    if (MODAL != "")                               ; поверх знакомства/«Что нового» - без снега и пульса
        return
    t := A_TickCount
    if LIVELY
        LivelyFx(t)
    if MASTER {                                    ; волна от кнопки вкл/выкл
        ph := Mod(t, 2400) / 2400, d := 46 + 26 * ph
        ph := ph
    }
    if (curTab = 1) {
        st := 0
        DllCall("gdiplus\GdipSaveGraphics", "Ptr", DG, "UInt*", &st)
        DllCall("gdiplus\GdipSetClipRect", "Ptr", DG, "Float", 0, "Float", VIEW_Y, "Float", UI_W, "Float", ViewH(), "Int", 0)
        for row, on in Map("s", spamming, "c", clicking)
            if (on && cardR.Has(row)) {            ; идёт спам/клик - рамка карточки дышит
                r := cardR[row], a := 0.5 + 0.5 * Sin(t / 240)
                Box(r[1], r[2], r[3], r[4], 14, ARGB(ACCENT, 8 + 16 * a), ARGB(ACC_L, 100 + 130 * a), 1.6)
            }
        Loop COMBOS {                              ; сработало комбо - карточка вспыхивает
            row := "m" A_Index
            if (!fxT.Has(row) || !cardR.Has(row))
                continue
            el := t - fxT[row]
            if (el >= 450)
                continue
            a := 1 - el / 450, r := cardR[row]
            Box(r[1] - 2, r[2] - 2, r[3] + 4, r[4] + 4, 16, 0, ARGB(ACCENT, 100 * a), 3)
            Box(r[1], r[2], r[3], r[4], 14, ARGB(ACCENT, 34 * a), ARGB(ACC_L, 240 * a), 1.8)
            if chipR.Has(row "t") {
                c := chipR[row "t"]
                Box(c[1], c[2], c[3], c[4], 9, ARGB(ACC_L, 120 * a))
            }
        }
        DllCall("gdiplus\GdipRestoreGraphics", "Ptr", DG, "UInt", st)
    }
    if (hlT && hlTab = curTab && IsObject(hlRect) && (el := A_TickCount - hlT) < HL_MS) {   ; найденное поиском мигает
        a := (1 - el / HL_MS) ** 0.7 * (0.6 + 0.4 * Cos(el / 650 * 6.2832))
        st := 0
        DllCall("gdiplus\GdipSaveGraphics", "Ptr", DG, "UInt*", &st)
        DllCall("gdiplus\GdipSetClipRect", "Ptr", DG, "Float", 0, "Float", VIEW_Y, "Float", UI_W, "Float", ViewH(), "Int", 0)
        r := hlRect
        Box(r[1] - 3, r[2] - scrollNow - 3, r[3] + 6, r[4] + 6, 14, 0, ARGB(ACCENT, 90 * a), 4)
        Box(r[1], r[2] - scrollNow, r[3], r[4], 11, ARGB(ACCENT, 38 * a), ARGB(ACC_L, 255 * a), 2)
        DllCall("gdiplus\GdipRestoreGraphics", "Ptr", DG, "UInt", st)
    }
    if (partsSea && FLAKES.Length)
        DrawParts()
    if BURSTS.Length {                             ; искорки от клика - по контуру панели
        st := 0
        DllCall("gdiplus\GdipSaveGraphics", "Ptr", DG, "UInt*", &st)
        if !FULL {
            path := RRPath(1, 1, UI_W - 2, UI_H - 2, 15)
            DllCall("gdiplus\GdipSetClipPath", "Ptr", DG, "Ptr", path, "Int", 0)
            DllCall("gdiplus\GdipDeletePath", "Ptr", path)
        }
        DrawBursts(BURSTS)
        DllCall("gdiplus\GdipRestoreGraphics", "Ptr", DG, "UInt", st)
    }
}

; ---------- «Живая панель» (Настройки → Оформление): бегущий свет по рамке, блики, искорки от кликов ----------
; Всё рисуется поверх основы в каждом кадре (основа не перерисовывается) - ~0,3 мс на кадр.
LivelyFx(t) {
    if false {                                    ; включено - по кнопке вкл/выкл раз в ~4 с пробегает блик
        el := Mod(t, 3800)
        if (el < 1200) {
            k := el / 1200, k := k * k * (3 - 2 * k)
            x := 14, y := 54 + SB_H, w := CNT_W, h := 66
            bx := x - 80 + (w + 160) * k
            path := RRPath(x, y, w, h, 16)
            br := BandBrush(bx - 1.5 * w, y, 3 * w, h, ARGB("FFFFFF", 66), 24, 0.5, 0.055)
            DllCall("gdiplus\GdipFillPath", "Ptr", DG, "Ptr", br, "Ptr", path)
            DllCall("gdiplus\GdipDeleteBrush", "Ptr", br)
            DllCall("gdiplus\GdipDeletePath", "Ptr", path)
        }
    }
    el := Mod(t + 1700, 5200)                      ; блик по названию
    if (el < 1000) {
        tw := TxtW("PomiTrap", 16, 1), k := el / 1000, k := k * k * (3 - 2 * k)
        gx := 36 + (tw + 30) * k
        rc := Buffer(16)
        NumPut("Float", 48, "Float", 9, "Float", tw + 8, "Float", 30, rc)
        br := BandBrush(gx - 150, 9, 300, 30, ARGB("FFFFFF", 240), 0, 0.5, 0.06)
        DllCall("gdiplus\GdipDrawString", "Ptr", DG, "WStr", "PomiTrap", "Int", -1, "Ptr", Font(16, 1), "Ptr", rc, "Ptr", TxtFmt(0), "Ptr", br)
        DllCall("gdiplus\GdipDeleteBrush", "Ptr", br)
    }
    ; бегущий свет по рамке: полоса градиента крутится вокруг центра - два огонька бегут по краю
    ang := Mod(t / 7000 * 360, 360)
    path := RRPath(0.5, 0.5, UI_W - 1, UI_H - 1, 15.5)
    for L in [[ARGB(ACC_L, 255), 0.06, 1.6]] {
        br := BandBrush(0, 0, UI_W, UI_H, L[1], ang, 0.5, L[2]), pen := 0
        DllCall("gdiplus\GdipCreatePen2", "Ptr", br, "Float", L[3], "Int", 0, "Ptr*", &pen)
        DllCall("gdiplus\GdipDrawPath", "Ptr", DG, "Ptr", pen, "Ptr", path)
        DllCall("gdiplus\GdipDeletePen", "Ptr", pen)
        DllCall("gdiplus\GdipDeleteBrush", "Ptr", br)
    }
    DllCall("gdiplus\GdipDeletePath", "Ptr", path)
}

; кисть-полоса: прозрачно -> col -> прозрачно; полоса в доле pc длины градиента, полуширина hw; ang - наклон
BandBrush(rx, ry, rw, rh, col, ang, pc, hw) {
    rc := Buffer(16), br := 0, f := Buffer(20), ps := Buffer(20)
    NumPut("Float", rx, "Float", ry, "Float", rw, "Float", rh, rc)
    DllCall("gdiplus\GdipCreateLineBrushFromRectWithAngle", "Ptr", rc, "UInt", col & 0xFFFFFF, "UInt", col
        , "Float", ang, "Int", 0, "Int", 3, "Ptr*", &br)
    NumPut("Float", 0, "Float", 0, "Float", 1, "Float", 0, "Float", 0, f)
    NumPut("Float", 0, "Float", pc - hw, "Float", pc, "Float", pc + hw, "Float", 1, ps)
    DllCall("gdiplus\GdipSetLineBlend", "Ptr", br, "Ptr", f, "Ptr", ps, "Int", 5)
    return br
}

; ---------- вспышки: искорки от клика на панели и от комбо в игре (у курсора) ----------
; s - тема (0 нет, 1 зима, 2 весна, 3 лето, 4 осень, 5 тянки); sc - размер/разлёт
MakeBurst(arr, x, y, s, n, sc := 1) {
    t0 := A_TickCount, cL := (arr = BURSTS) ? ACC_L : GACC_L, cH := (arr = BURSTS) ? ACC_HI : GACC_HI
    while (arr.Length > 90)                        ; тыкают без остановки - старые уходят
        arr.RemoveAt(1)
    arr.Push({ring: true, x: x, y: y, t0: t0, life: 460, r: 22 * sc
        , c: [cL, "DDF0FF", "F9A8D4", "FFD166", "FB923C", "F472B6"][s + 1]})
    Loop n {
        an := (A_Index / n) * 6.2832 + Random(-0.35, 0.35), sp := Random(50.0, 120.0) * sc
        b := {ring: false, x: x, y: y, vx: Cos(an) * sp, vy: Sin(an) * sp - 24 * sc, t0: t0, life: Random(560, 860)
            , rot: Random(0.0, 360.0), vr: Random(-280.0, 280.0), g: 95 * sc}
        switch s {
            case 5:
                if (Random(1, 100) <= 60)
                    b.k := "heart", b.r := Random(2.6, 3.8) * sc, b.c := ["F9A8D4", "F472B6", "E879F9", cL][Random(1, 4)]
                else
                    b.k := "star", b.r := Random(2.6, 3.8) * sc, b.c := ["FFFFFF", "FDE68A", "FBCFE8"][Random(1, 3)]
            case 1:
                if (Random(1, 100) <= 55)
                    b.k := "flake", b.r := Random(2.8, 4.2) * sc, b.c := ["FFFFFF", "DDF0FF"][Random(1, 2)]
                else
                    b.k := "dot", b.r := Random(1.0, 1.8) * sc, b.c := "FFFFFF"
            case 2:
                b.k := "petal", b.r := Random(2.8, 4.2) * sc, b.c := ["FBCFE8", "F9A8D4", "FFE4F1", "F472B6"][Random(1, 4)]
            case 3:
                b.k := (Random(1, 100) <= 60) ? "star" : "dot", b.r := ((b.k = "star") ? Random(2.4, 3.6) : Random(1.0, 1.8)) * sc
                b.c := ["FFE08A", "FFD166", "FFF3C4"][Random(1, 3)]
            case 4:
                b.k := "leaf", b.r := Random(3.6, 5.4) * sc, b.c := ["F97316", "EA580C", "DC2626", "EAB308", "B45309"][Random(1, 5)]
                b.g := 60 * sc
            default:
                b.k := (Random(1, 100) <= 65) ? "star" : "dot", b.r := ((b.k = "star") ? Random(2.4, 3.6) : Random(1.0, 1.8)) * sc
                b.c := [cL, "FFFFFF", cH][Random(1, 3)]
        }
        arr.Push(b)
    }
}

; рисует и убирает отжившие; положение считается от времени (без шагов) - не зависит от частоты кадров
DrawBursts(arr) {
    now := A_TickCount, i := arr.Length
    while (i >= 1) {
        b := arr[i], el := now - b.t0
        if (el >= b.life) {
            arr.RemoveAt(i--)
            continue
        }
        i--
        k := el / b.life
        if b.ring {
            d := b.r * 2 * (0.25 + 0.75 * (1 - (1 - k) ** 3))
            EllipseLine(b.x - d / 2, b.y - d / 2, d, d, ARGB(b.c, 190 * (1 - k) ** 1.6), 0.5 + 1.6 * (1 - k))
            continue
        }
        ts := el / 1000, f := (1 - Exp(-3.4 * ts)) / 3.4
        x := b.x + b.vx * f, y := b.y + b.vy * f + 0.5 * b.g * ts * ts
        a := (1 - k) ** 1.15, r := b.r * ((k < 0.12) ? 0.45 + 0.55 * k / 0.12 : 1)
        switch b.k {
            case "heart":
                rs := RotBegin(x, y, Sin(ts * 9) * 22)
                Heart(0, 0, r, ARGB(b.c, 235 * a))
                RotEnd(rs)
            case "star":
                Star4(x, y, r * (0.7 + 0.3 * Abs(Sin(ts * 15 + b.rot))), ARGB(b.c, 245 * a))
            case "flake":
                Crystal(x, y, r, b.rot + b.vr * ts, ARGB(b.c, 240 * a))
            case "petal":
                rs := RotBegin(x, y, b.rot + b.vr * ts, 0.55 + 0.45 * Abs(Cos(ts * 6)))
                Ellipse(-r, -r * 0.55, r * 2, r * 1.1, ARGB(b.c, 230 * a))
                RotEnd(rs)
            case "leaf":
                Leaf(x, y, r, b.rot + b.vr * ts, b.c, Cos(ts * 7), a)
            default:
                Ellipse(x - r, y - r, r * 2, r * 2, ARGB(b.c, 235 * a))
        }
    }
}

; снежинка-кристалл: шесть лучей с веточками (одним пером)
Crystal(x, y, r, ang, col) {
    rs := RotBegin(x, y, ang), pen := 0
    DllCall("gdiplus\GdipCreatePen1", "UInt", col, "Float", Max(0.45, r * 0.17), "Int", 0, "Ptr*", &pen)
    DllCall("gdiplus\GdipSetPenLineCap197819", "Ptr", pen, "Int", 2, "Int", 2, "Int", 0)    ; круглые концы
    Loop 6 {
        an := A_Index * 1.0472, cx := Cos(an), sy := Sin(an)
        DllCall("gdiplus\GdipDrawLine", "Ptr", DG, "Ptr", pen, "Float", 0, "Float", 0, "Float", cx * r, "Float", sy * r)
        if (r >= 2.6) {                            ; веточки - только у крупных
            bx := cx * r * 0.58, by := sy * r * 0.58
            for d in [0.7854, -0.7854] {
                a2 := an + d
                DllCall("gdiplus\GdipDrawLine", "Ptr", DG, "Ptr", pen, "Float", bx, "Float", by
                    , "Float", bx + Cos(a2) * r * 0.32, "Float", by + Sin(a2) * r * 0.32)
            }
        }
    }
    DllCall("gdiplus\GdipDeletePen", "Ptr", pen)
    RotEnd(rs)
}

; ветер: плавно меняется сам, частицы на панели и в игре сносит то влево, то вправо
Wind() => Sin(A_TickCount / 4700) * 0.65 + Sin(A_TickCount / 1900 + 1.3) * 0.35
WindK(s) => [14, 11, 5, 15, 9][s]

; ---------- поиск (строка под названием, слева вверху) ----------
; Ищет по списку пунктов (название + слова-подсказки + где лежит); клик/Enter - открывает нужную вкладку,
; прокручивает к пункту и подсвечивает его. Печатать можно и в английской раскладке - сам переведёт.
; Ctrl+F - открыть (когда панель активна), Esc или клик мимо - закрыть.
Anchor(name, y, h) => ANCH[rTab][name] := [y, h, COLX]

SItem(label, kw, tab, sec, ctrl, where) => {label: label, kw: kw, tab: tab, sec: sec, ctrl: ctrl, where: where}

SearchIdx() {
    static idx := 0
    if idx
        return idx
    B1 := "Бинды", MN := "Монитор", ST := "Настройки › ", HM := "Главная"
    idx := [
        SItem("Профили биндов", "профиль 1 2 3 набор фрукт переименовать", 1, "", "prof", B1),
        SItem("Комбо 1", "боковушка скилл кнопка запуска z x", 1, "card:m1", "", B1),
        SItem("Комбо 2", "боковушка скилл кнопка запуска z x", 1, "card:m2", "", B1),
        SItem("Комбо 3", "скилл кнопка запуска c v", 1, "card:m3", "", B1),
        SItem("Сколько держать 1-й скилл (мс)", "тайминг задержка мс держать комбо", 1, "card:m1", "xh1", B1 " › Комбо 1"),
        SItem("Спам клавиши", "спам r tab", 1, "card:s", "", B1),
        SItem("Скорость спама", "спам в секунду быстрее медленнее", 1, "card:s", "sps", B1 " › Спам"),
        SItem("Авто-стоп спама", "спам выключится сам секунд", 1, "card:s", "sx", B1 " › Спам"),
        SItem("Режим спама", "спам держать вкл выкл", 1, "card:s", "sm", B1 " › Спам"),
        SItem("Автокликер", "клик мышь лкм пкм кликер", 1, "card:c", "", B1),
        SItem("Кликов в секунду", "автокликер скорость cps", 1, "card:c", "cps", B1 " › Автокликер"),
        SItem("Режим автоклика", "автокликер держать вкл выкл", 1, "card:c", "cm", B1 " › Автокликер"),
        SItem("Чем кликать", "автокликер левая правая кнопка мыши лкм пкм", 1, "card:c", "cb", B1 " › Автокликер"),
        SItem("Запись экрана", "видео снять снимать записать ролик съёмка экран", 2, "rec", "recgo", MN),
        SItem("Что снимать", "запись видео roblox весь экран", 2, "recopt", "recsrc", MN " › Запись"),
        SItem("Формат видео", "запись тикток tiktok вертикальное 9:16", 2, "recopt", "recfmt", MN " › Запись"),
        SItem("Микрофон в видео", "запись голос звук", 2, "recopt", "recmic", MN " › Запись"),
        SItem("Клавиша записи", "запись видео f9 горячие клавиши", 2, "recopt", "rt", MN " › Запись"),
        SItem("Клавиши в видео", "запись клава мышь нажатия показывать", 2, "recopt", "reckeys", MN " › Запись"),
        SItem("Камера в видео", "вебка веб-камера лицо снимать себя запись", 2, "rec", "reccam", MN),
        SItem("Монтаж видео", "склеить разрезать текст музыка ролик редактор", 2, "rec", "recmont", MN),
        SItem("Мои видео", "запись ролики папка обрезать ножницы кусок", 2, "recvid", "recdir", MN),
        SItem("Скорость сейчас", "спам клики комбо в секунду", 2, "mon", "", MN),
        SItem("График за минуту", "активность", 2, "graph", "", MN),
        SItem("Счётчики и время работы", "статистика всего нажатий roblox запущен анти-афк", 2, "stats", "", MN),
        SItem("Размер панели", "масштаб больше меньше увеличить 100 200 ctrl колесо высота", 3, "РАЗМЕР ПАНЕЛИ", "scale", ST "Размер панели"),
        SItem("Клавиша вкл/выкл макроса", "горячие клавиши f4 включить выключить", 3, "ГОРЯЧИЕ КЛАВИШИ", "set_mt", ST "Горячие клавиши"),
        SItem("Клавиша смены профиля", "горячие клавиши профиль", 3, "ГОРЯЧИЕ КЛАВИШИ", "set_pt", ST "Горячие клавиши"),
        SItem("Клавиша «спрятать панель»", "горячие клавиши скрыть показать f2", 3, "ГОРЯЧИЕ КЛАВИШИ", "set_ht", ST "Горячие клавиши"),
        SItem("Клавиша «закрыть PomiTrap»", "горячие клавиши выход f1", 3, "ГОРЯЧИЕ КЛАВИШИ", "set_xt", ST "Горячие клавиши"),
        SItem("Только в Roblox", "вне игры роблокс", 3, "РАБОТА", "onlyrb", ST "Работа"),
        SItem("Пауза в чате", "чат писать", 3, "РАБОТА", "chatp", ST "Работа"),
        SItem("Анти-АФК", "афк кик прыжок отошёл", 3, "РАБОТА", "afk", ST "Работа"),
        SItem("Запуск вместе с Windows", "автозапуск автозагрузка виндовс", 3, "РАБОТА", "autorun", ST "Работа"),
        SItem("Звуки", "звук", 3, "РАБОТА", "snd", ST "Работа"),
        SItem("Звук на комбо", "щелчок бульк звук", 3, "РАБОТА", "sndc", ST "Работа"),
        SItem("Громкость звуков", "тише громче звук", 3, "РАБОТА", "sndvol", ST "Работа"),
        SItem("Плашки на экране", "уведомления", 3, "ПЛАШКИ", "toasts", ST "Плашки"),
        SItem("Где появляются плашки", "сверху снизу слева справа место уведомления", 3, "ПЛАШКИ", "tpos", ST "Плашки"),
        SItem("Размер плашек", "мелкие крупные уведомления", 3, "ПЛАШКИ", "tsize", ST "Плашки"),
        SItem("Сколько висит плашка", "время секунды уведомления", 3, "ПЛАШКИ", "ttime", ST "Плашки"),
        SItem("Цветные значки плашек", "иконки цвет уведомления", 3, "ПЛАШКИ", "tcolor", ST "Плашки"),
        SItem("Пример плашки", "показать уведомления", 3, "ПЛАШКИ", "tdemo", ST "Плашки"),
        SItem("Скопировать код биндов", "поделиться отправить другу", 3, "ПОДЕЛИТЬСЯ БИНДАМИ", "bexp", ST "Поделиться биндами"),
        SItem("Вставить код биндов", "поделиться импорт от друга", 3, "ПОДЕЛИТЬСЯ БИНДАМИ", "bimp", ST "Поделиться биндами"),
        SItem("Цвет кнопок", "акцент цвет фиолетовый розовый свой оформление", 6, "ОКНО И ПЛАШКИ", "", "Оформление › Окно и плашки"),
        SItem("Прозрачность панели", "прозрачность просвечивает полупрозрачный прозрачная окно видно под ней оформление", 6, "ОКНО И ПЛАШКИ", "opac", "Оформление › Окно и плашки"),
        SItem("Фон панели", "картинка обои сменить как было оформление", 3, "ОКНО", "bgpick", ST "Окно"),
        SItem("Затемнение фона", "темнее светлее", 3, "ОКНО", "dim", ST "Окно"),
        SItem("Поверх всех окон", "закрепить булавка", 3, "ОКНО", "pin2", ST "Окно"),
        SItem("На весь экран", "полный экран развернуть растянуть большой f11 фулскрин", 3, "ОКНО", "full2", ST "Окно"),
        SItem("Украшения окна", "украшения тема панели время года тянки зима весна лето осень снег сакура листья оформление", 6, "ОКНО И ПЛАШКИ", "season", "Оформление › Окно и плашки"),
        SItem("Какие тянки", "выбрать тянок картинки аватарки", 6, "ОКНО И ПЛАШКИ", "ty", "Оформление › Окно и плашки"),
        SItem("Тема плашек", "тянки зима весна лето осень нет простые без украшений уведомления", 6, "ОКНО И ПЛАШКИ", "tstyle", "Оформление › Окно и плашки"),
        SItem("Тема в игре", "визуалы roblox роблокс снег падают тянки зима весна лето осень", 6, "В ИГРЕ", "gamefxsea", "Оформление › В игре"),
        SItem("Выключить визуалы в игре", "снег на экране roblox роблокс частицы падают нет отключить убрать", 6, "В ИГРЕ", "gamefxsea", "Оформление › В игре"),
        SItem("Сколько визуалов", "мало средне много снег", 6, "В ИГРЕ", "gamefxamt", "Оформление › В игре"),
        SItem("Цвет того, что падает", "цвет визуалов в игре снег сердечки листья лепестки перекрасить roblox роблокс", 6, "В ИГРЕ", "gamefxsea", "Оформление › В игре"),
        SItem("Цвет следа за мышкой", "цвет след курсор мышь сердечки искры лента перекрасить", 6, "В ИГРЕ", "gtrail", "Оформление › В игре"),
        SItem("В цвет макро", "цвет визуалов в игре акцент roblox роблокс снег листья огоньки перекрасить оттенок", 6, "В ИГРЕ", "gacc", "Оформление › В игре"),
        SItem("Вспышка при комбо", "искры сердечки эффект у курсора roblox роблокс визуалы комбо взрыв", 6, "В ИГРЕ", "gburst", "Оформление › В игре"),
        SItem("Фигурка в игре", "фигурка персонаж тянка снеговик сакура пломбир мороженое тыква зима весна лето осень хотбар summon sea beast blox fruits бф справа стоит", 6, "В ИГРЕ", "mascot", "Оформление › В игре"),
        SItem("След за мышкой", "след курсор мышь мышка хвост искры сердечки лепестки лента визуалы roblox роблокс", 6, "В ИГРЕ", "gtrail", "Оформление › В игре"),
        SItem("Курсор (шифтлок)", "шифтлок shift lock shiftlock прицел курсор точка крестик круг сердечко помидорка томат картинка из гугла google своя png jpg crosshair", 6, "КУРСОР", "slseg", "Оформление › Курсор"),
        SItem("Котик за клавой", "котик кот кошка клава клавиатура мышка лапы хлопает стол в игре roblox роблокс наряд зима весна лето осень шапка шляпа венок очки", 6, "В ИГРЕ", "gamecat", "Оформление › В игре"),
        SItem("Живой экран в игре", "огоньки край экрана звезда падающая искорки клик roblox роблокс оживить визуалы", 6, "В ИГРЕ", "glively", "Оформление › В игре"),
        SItem("Живая панель", "анимации анимация бегущий свет рамка блик искорки клик оживить красиво", 6, "ОКНО И ПЛАШКИ", "lively", "Оформление › Окно и плашки"),
        SItem("Ссылки", "tiktok youtube chatgpt discord тикток ютуб дискорд", 3, "ССЫЛКИ", "", ST "Ссылки"),
        SItem("Что нового", "обновления список изменений версия", 3, "О POMITRAP", "news", ST "О PomiTrap"),
        SItem("Знакомство", "обучение как пользоваться помощь", 3, "О POMITRAP", "tour", ST "О PomiTrap"),
        SItem("Проверить обновления", "обновить новая версия", 3, "О POMITRAP", "upd", ST "О PomiTrap"),
        SItem("Ключ и лицензия", "ключ доступ проба купить версия", 3, "О POMITRAP", "", ST "О PomiTrap"),
        SItem("Играть (запустить Roblox)", "запуск старт роблокс blox fruits флаги", 7, "ЗАПУСК ROBLOX", "ffplay", "Главная"),
        SItem("Запуск через Fishstrap / Bloxstrap", "лаунчер фиштрап блокстрап corestrap корстрап roblox", 7, "ЗАПУСК ROBLOX", "ffvia", "Главная"),
        SItem("Зайти обратно", "перезайти тот же сервер реджоин rejoin вылетел кикнуло сервер", 7, "rejoin", "rejoin", "Главная"),
        SItem("Сегодня", "за день время в игре нажатия комбо статистика", 7, "СЕГОДНЯ", "", "Главная"),
        SItem("FPS в игре", "фпс кадры кадров в секунду лаги тормозит fps", 7, "fps", "fps", "Главная"),
        SItem("Нагрузка ПК", "процессор цп cpu память озу ram нагрузка загрузка", 7, "fps", "pccpu", "Главная"),
        SItem("Неделя", "график за неделю 7 дней время в игре рекорд", 7, "week", "", "Главная"),
        SItem("Статус Roblox", "серверы сервера лежит сбой упал не работает status", 7, "ЗАПУСК ROBLOX", "rbstat", "Главная"),
        SItem("Клава и мышь на экране", "клавиатура клава мышь мышка нажатия кнопки показывать видно экран оверлей keystrokes key viewer тикток", 7, "kv", "kvon", "Главная"),
        SItem("Двигать клаву и мышь", "переместить сдвинуть место положение где экран клавиатура мышь мышка оверлей стрелочка", 7, "kv", "kvmore", "Главная › Клава и мышь"),
        SItem("Размер клавы на экране", "мелкая обычная крупная клавиатура мышь больше меньше", 7, "kv", "kvmore", "Главная › Клава и мышь"),
        SItem("Рендер", "vulkan directx opengl d3d11 вулкан графика", 4, "ГРАФИКА", "ffg_rend", "Флаги › Графика"),
        SItem("Сглаживание", "msaa края лесенка fps графика", 4, "ГРАФИКА", "ffg_msaa", "Флаги › Графика"),
        SItem("Текстуры", "качество текстур лаги память графика", 4, "ГРАФИКА", "ffg_tex", "Флаги › Графика"),
        SItem("Без травы", "трава fps графика", 4, "ГРАФИКА", "ffg_grass", "Флаги › Графика"),
        SItem("Серое небо", "небо скайбокс графика", 4, "ГРАФИКА", "ffg_sky", "Флаги › Графика"),
        SItem("Застывший свет", "тени освещение лаги графика", 4, "ГРАФИКА", "ffg_vox", "Флаги › Графика"),
        SItem("Полный экран по Alt+Enter", "фулскрин полноэкранный", 4, "ГРАФИКА", "ffg_fs", "Флаги › Графика"),
        SItem("Шрифт в игре", "текст шрифт буквы майнкрафт minecraft font украсить красивый пиксельный fredoka starborn", 5, "ШРИФТЫ", "", "Шрифт"),
        SItem("Размер букв в игре", "шрифт текст крупнее мельче", 5, "ТЕКСТ В ИГРЕ", "fnsize", "Шрифт"),
        SItem("Добавить свой шрифт", "ttf otf файл шрифт майнкрафт minecraft", 5, "ШРИФТЫ", "fnadd", "Шрифт"),
        SItem("Редактор флагов", "fastflags фаст флаги fflag json fishstrap bloxstrap фиштрап блокстрап вставить скопировать", 4, "РЕДАКТОР ФЛАГОВ", "ffed", "Флаги"),
        SItem("Сбросить бинды", "по умолчанию сброс", 3, "О POMITRAP", "reset", ST "в самом низу"),
        SItem("Выйти из PomiTrap", "закрыть выход", 3, "О POMITRAP", "quit", ST "в самом низу")
    ]
    return idx
}

SNorm(s) => StrReplace(StrLower(s), "ё", "е")

; набрано в английской раскладке - перевести в русскую ("uhjvrjcnm" -> "громкость")
EnToRu(s) {
    en := "qwertyuiop[]asdfghjkl;'zxcvbnm,.``", ru := "йцукенгшщзхъфывапролджэячсмитьбюё"
    out := ""
    Loop Parse, s {
        i := InStr(en, A_LoopField, true)
        out .= i ? SubStr(ru, i, 1) : A_LoopField
    }
    return out
}

SearchFind(q) {
    q := SNorm(Trim(RegExReplace(q, "\s+", " ")))
    if (q = "")
        return []
    res := SearchMatch(q)
    if (!res.Length && RegExMatch(q, "[a-z\[\];',.``]"))
        res := SearchMatch(EnToRu(q))
    return res
}
SearchMatch(q) {
    ; запрос чистим как и текст пунктов (дефисы, «/», «+» -> пробел, ё -> е) - иначе «Анти-АФК» не находится;
    ; здесь, а не в SearchFind: после EnToRu, которой нужны [ ] ; ' , . `
    q := Trim(RegExReplace(SNorm(q), "[^\pL\d]+", " "))
    if (q = "")
        return []
    words := StrSplit(q, " "), buckets := [[], [], []]
    for it in SearchIdx() {
        lab := SNorm(it.label)                     ; ищем с начала слов: «ключ» не находит «выключить»
        hay := " " RegExReplace(lab " " SNorm(it.kw) " " SNorm(it.where), "[^\pL\d]+", " ")
        ok := true
        for wd in words
            if !InStr(hay, " " wd) {
                ok := false
                break
            }
        if ok
            buckets[(SubStr(lab, 1, StrLen(q)) = q) ? 1 : InStr(lab, words[1]) ? 2 : 3].Push(it)
    }
    res := []
    for bk in buckets
        for it in bk
            if (res.Length < 8)
                res.Push(it)
    return res
}

OpenSearch() {
    global searchOpen, searchQ, searchSel
    if (MODAL != "" || capturing != "")
        return
    FFBlur()
    searchOpen := true, searchQ := "", searchSel := 1
    try WinActivate("ahk_id " g.Hwnd)              ; чтобы буквы шли в поле
    Invalidate()
}
CloseSearch() {
    global searchOpen := false
    Invalidate()
}
SetSearchQ(q) {
    global searchQ := SubStr(q, 1, 40), searchSel := 1
    Invalidate()
}
SearchGo(it, *) {
    global searchJump
    CloseSearch()
    if (curTab != it.tab)
        SetTab(it.tab)
    searchJump := it
    Invalidate()
}

; после отрисовки вкладки: прокрутить к выбранному в поиске и подсветить его
ApplyJump(tab) {
    global searchJump, hlT, hlTab, hlRect, animBusy
    it := searchJump
    if (!IsObject(it) || it.tab != tab)
        return
    searchJump := 0, r := 0, kind := ""
    if (it.ctrl != "" && CTRLR[tab].Has(it.ctrl))
        r := CTRLR[tab][it.ctrl], kind := "c"
    else if (it.sec != "" && ANCH[tab].Has(it.sec))
        r := ANCH[tab][it.sec], kind := "s"
    if !r {
        scrollTo[tab] := 0, animBusy := true
        return
    }
    target := (kind = "c") ? r[2] + r[4] / 2 - VIEW_Y - ViewH() * 0.42 : r[1] - VIEW_Y - 10
    scrollTo[tab] := Round(Max(0, Min(target, Max(0, contentH - ViewH()))))
    hlRect := (kind = "c") ? [r[1] - 5, r[2] - 5, r[3] + 10, r[4] + 10] : [r[3] - 4, r[1] - 6, CNT_W + 8, r[2] + 12]
    hlTab := tab, hlT := A_TickCount, animBusy := true
}

; выпадающий список результатов под шапкой
DrawSearch() {
    global searchSel
    res := SearchFind(searchQ)
    top := SRCH_Y() + 30 + 3                      ; под строкой поиска
    Box(1, HDR_H, UI_W - 2, UI_H - HDR_H - 1, 14, ARGB(BG_DARK, 200))
    AddHit(0, HDR_H, UI_W, UI_H - HDR_H, "scatch", () => CloseSearch(), "Клик мимо — закрыть поиск")
    DrawSearchBar()
    x := UI_W - 14 - CNT_W, y := top + 2, w := CNT_W
    if !res.Length {
        PartHole(x, y, w, 60)
        Box(x, y, w, 60, 12, ARGB(CARD), ARGB("FFFFFF", 50), 1)
        Txt((searchQ = "") ? "Что найти?" : "Ничего не нашлось", x + 16, y + 9, w - 32, 20, ARGB(TEXT1), 12.5, 1)
        Txt((searchQ = "") ? "например: громкость, тянки, спам, ключ, размер" : "попробуй другое слово", x + 16, y + 31, w - 32, 18, ARGB(TEXT3), 11)
        AddHit(x, y, w, 60, "sbox")
        return
    }
    searchSel := Max(1, Min(searchSel, res.Length))
    rh := 40
    PartHole(x, y, w, res.Length * rh + 8)
    Box(x, y, w, res.Length * rh + 8, 12, ARGB(CARD), ARGB("FFFFFF", 50), 1)
    for i, it in res {
        ry := y + 4 + (i - 1) * rh, id := "sr" i, hv := HoverT(id), sel := (i = searchSel)
        if (sel || hv > 0.01)
            Box(x + 4, ry, w - 8, rh, 9, sel ? ARGB("2B2B32") : ARGB("FFFFFF", 18 * hv))
        Icon([0xE765, 0xE9D9, 0xE713, 0xE7C1, 0xE8D2, 0xE790, 0xE80F][it.tab], x + 10, ry, 26, rh, ARGB(sel ? ACC_L : TEXT2), 11)
        Txt(it.label, x + 42, ry + 3, w - 54, 19, ARGB(TEXT1), 12.5, 1)
        Txt(it.where, x + 42, ry + 21, w - 54, 15, ARGB(TEXT3), 10.5)
        AddHit(x + 4, ry, w - 8, rh, id, SearchGo.Bind(it), "Перейти · Enter")
    }
}

; клавиатура в поле поиска (панель активна)
UiKey(wParam, lParam, msg, hwnd) {
    global searchSel
    if (!uiReady || hwnd != g.Hwnd)
        return
    if (!searchOpen && ffEdit != "")               ; печатают в поле на вкладке "Флаги"
        return FFKey(wParam)
    if !searchOpen {
        if (MODAL = "mont" && MtKey(wParam))
            return 0
        if (MODAL = "trim" && (wParam = 27 || wParam = 32)) {    ; обрезка: Esc - закрыть, пробел - играть / пауза
            if !TRM.save                           ; сохраняется - Esc не обрывает (для этого есть кнопка)
                SetTimer((wParam = 32) ? TrPlay : CloseModal, -1)
            return 0
        }
        if (MODAL = "cam" && wParam = 27) {                      ; камера: Esc - закрыть и погасить
            SetTimer(CloseModal, -1)
            return 0
        }
        if (MODAL = "color" && (wParam = 27 || wParam = 13)) {   ; «Свой цвет»: Esc - отмена, Enter - готово
            SetTimer((wParam = 13) ? CPDone : CloseModal, -1)
            return 0
        }
        if (wParam = 0x46 && GetKeyState("Ctrl")) {   ; Ctrl+F
            OpenSearch()
            return 0
        }
        if (wParam = 0x7A || (wParam = 27 && FULL && MODAL = "")) {   ; F11 - на весь экран / обратно, Esc - выйти
            if !(lParam & 0x40000000)                 ; держат клавишу - не мигать туда-обратно
                SetTimer ToggleFull, -1
            return 0
        }
        return
    }
    switch wParam {
        case 27: CloseSearch()                                    ; Esc
        case 13:                                                  ; Enter - первый/выбранный
            res := SearchFind(searchQ)
            if res.Length
                SearchGo(res[Max(1, Min(searchSel, res.Length))])
        case 38: searchSel := Max(1, searchSel - 1), Invalidate() ; ↑
        case 40: searchSel += 1, Invalidate()                     ; ↓ (лишнее обрежет DrawSearch)
        case 8: SetSearchQ(GetKeyState("Ctrl") ? "" : SubStr(searchQ, 1, -1))   ; Backspace (Ctrl - всё)
        case 46: SetSearchQ("")                                   ; Delete
        default: return                                           ; буквы - дальше, придут как WM_CHAR
    }
    return 0
}
UiChar(wParam, lParam, msg, hwnd) {
    if (!uiReady || hwnd != g.Hwnd)
        return
    if (!searchOpen && ffEdit != "")
        return FFChar(wParam)
    if !searchOpen
        return
    if (wParam = 22) {                                            ; Ctrl+V
        try SetSearchQ(searchQ StrSplit(Trim(A_Clipboard, " `t`r`n"), "`n", "`r")[1])
        return 0
    }
    if (wParam >= 32 && wParam != 127)
        SetSearchQ(searchQ Chr(wParam))
    return 0
}
; панель потеряла фокус (Alt+Tab, клик в игру) - поиск закрыть
UiAct(wParam, lParam, msg, hwnd) {
    if (hwnd != g.Hwnd)
        return
    if (!(wParam & 0xFFFF) && searchOpen)
        SetTimer CloseSearch, -1
    if (!(wParam & 0xFFFF) && capturing != "")     ; ушёл в игру, не выбрав клавишу - следующая нажатая не должна стать биндом
        SetTimer CancelCapture, -1
    if (!(wParam & 0xFFFF) && ffEdit != "")        ; ушёл с панели - набранное в поле флагов сохраняется
        SetTimer FFBlur, -1
    if ((wParam & 0xFFFF) && uiReady && ffEdit = "" && (curTab = 4 || curTab = 7))   ; вернулись на панель - флаги могли поменять в Fishstrap
        FFLoad(), Invalidate()
    if (FULL && !PIN)                              ; на весь экран: пока панель активна - поверх панели задач,
        SetTimer FullTop, -1                       ; ушёл в игру (Alt+Tab) - обычное окно, игру не закрывает
}
FullTop() {
    if (FULL && !PIN)
        try WinSetAlwaysOnTop WinActive("ahk_id " g.Hwnd) ? 1 : 0, g
}

; ---------- вкладка "Флаги": FastFlags, как в Fishstrap, и запуск Roblox с ними ----------
; Флаги - это файл ClientAppSettings.json. Fishstrap / Bloxstrap держат его у себя (Modifications\ClientSettings)
; и при каждом запуске кладут в папку версии Roblox - туда и пишем, а запускаем через них же.
; "pomimakro" (с v42, раньше "Roblox") - макрос сам лаунчер, как Fishstrap: свой Roblox в %LOCALAPPDATA%\pomimakro\Roblox,
; флаги - fflags.json рядом с макросом + раскладка во все его папки версий (при сохранении, при старте и перед запуском).
; Ссылки «Играть» на сайте при этом тоже идут через pomimakro (см. Strap / FFProto ниже).
; Любое изменение сразу пишется в файл; перед первой записью - копия рядом: ClientAppSettings.json.before-pomimakro.
; Roblox сам принимает только флаги из своего белого списка (в основном графика) - остальные молча игнорирует.
global FF := [], FF_LOADED := false, FF_MSG := "", FF_MSGT := 0
global FF_PLACE := IniInt("FF", "Place", 1), FF_PID := IniRead(INI, "FF", "PlaceId", "")
if (FF_PLACE < 1 || FF_PLACE > 3)
    FF_PLACE := 1
global ffEditorOpen := false                       ; "Редактор флагов" (весь список) - свёрнут, пока не откроют
global ffEdit := "", ffBuf := "", ffQ := "", ffNewN := "", ffNewV := "", ffRestartT := 0, ffClearT := 0, ffRejoinT := 0, ffRejoinJob := "", rjOpen := false
global FF_BLOX := "2753915549"                     ; Blox Fruits
global FF_VIA := IniRead(INI, "FF", "Via", "")      ; Fishstrap / Bloxstrap / pomimakro ("" - первый, что есть)
if (FF_VIA = "Roblox")                             ; до v42 так звался режим без лаунчера
    FF_VIA := "pomimakro"

; какие лаунчеры есть на этом ПК (+ всегда Roblox без лаунчера)
FFAvail() {
    static out := 0, t := 0
    if (out && A_TickCount - t < 5000)             ; зовётся при каждой перерисовке - диск не дёргаем
        return out
    ; всегда три варианта; ok - стоит ли на этом ПК. Bloxstrap с 2026 зовётся Corestrap (bloxstraplabs.com -> corestrap.app)
    lad := EnvGet("LOCALAPPDATA"), out := [], t := A_TickCount
    for L in [["Fishstrap", ["Fishstrap"], "https://github.com/fishstrap/fishstrap/releases/latest"]
            , ["Bloxstrap", ["Bloxstrap", "Corestrap"], "https://bloxstraplabs.com"]] {
        dir := lad "\" L[2][1], exe := ""
        for n in L[2]
            if FileExist(lad "\" n "\" n ".exe") {
                dir := lad "\" n, exe := dir "\" n ".exe"
                break
            }
        out.Push({name: L[1], exe: exe, ok: exe != "", url: L[3], json: dir "\Modifications\ClientSettings\ClientAppSettings.json"})
    }
    out.Push({name: "pomimakro", exe: "", ok: true, url: "", json: A_ScriptDir "\fflags.json"})
    return out
}
FFCur() {
    av := FFAvail()
    for a in av
        if (a.name = FF_VIA)
            return a
    for a in av                                    ; не выбирали - первый, что стоит на ПК
        if a.ok
            return a
}
FFNm(n) => (n = "pomimakro") ? "PomiTrap" : n          ; как лаунчер называется на экране (в macros.ini остаётся Via=pomimakro)
FFRbDirs() => RbDirs()                             ; папки версий своего Roblox (pomimakro как лаунчер)
FFRbExe() {                                        ; самая свежая
    best := "", bt := 0
    for d in FFRbDirs()
        if ((t := FileGetTime(d "\RobloxPlayerBeta.exe")) > bt)
            best := d "\RobloxPlayerBeta.exe", bt := t
    return best
}

; ---- файл ----
FFParse(s) {                                       ; плоский JSON "Флаг": значение -> [[имя, значение], ...]
    out := [], pos := 1
    while (pos := RegExMatch(s, '"([A-Za-z0-9_]+)"\s*:\s*(?:"((?:[^"\\]|\\.)*)"|(true|false|-?\d+(?:\.\d+)?))', &m, pos)) {
        v := (m[3] != "") ? m[3] : FFUnesc(m[2])
        if (v = "true" || v = "false")
            v := StrTitle(v)                       ; как пишет Fishstrap: True / False
        out.Push([m[1], v]), pos += m.Len
    }
    return out
}
FFUnesc(s) {                                       ; \" \\ \/ и \u0026 (так Fishstrap пишет & + < >)
    out := "", pos := 1
    while RegExMatch(s, "\\(?:u([0-9A-Fa-f]{4})|(.))", &u, pos) {
        out .= SubStr(s, pos, u.Pos - pos)
            . (u[1] != "" ? Chr("0x" u[1]) : InStr("\/" Chr(34), u[2]) ? u[2] : u[0])
        pos := u.Pos + u.Len
    }
    return out SubStr(s, pos)
}
FFJson() {
    s := "{"
    for i, f in FF
        s .= (i > 1 ? "," : "") "`r`n  " '"' f[1] '": "' StrReplace(StrReplace(f[2], "\", "\\"), '"', '\"') '"'
    return s (FF.Length ? "`r`n" : "") "}"
}
global FF_BAD := false                              ; файл флагов не прочитался (занят) - поверх него не писать
FFLoad() {
    global FF, FF_BAD, FF_LOADED := true
    L := FFCur(), p := L.json
    if !L.ok                                       ; лаунчера нет на ПК - список остаётся как был
        return
    if (L.name = "pomimakro" && !FileExist(p)) {   ; впервые сам - взять флаги у Fishstrap / Bloxstrap, если есть
        p := ""
        for a in FFAvail()
            if (a.exe != "" && FileExist(a.json)) {
                p := a.json
                break
            }
    }
    try nf := (p != "" && FileExist(p)) ? FFParse(FileRead(p, "UTF-8")) : []
    catch
        return (FF_BAD := true, false)
    FF := nf, FF_BAD := false
    return true
}
FFWrite(p) {
    SplitPath p, , &dir
    DirCreate dir
    if (FileExist(p) && !FileExist(p ".before-pomimakro"))
        FileCopy p, p ".before-pomimakro"
    f := FileOpen(p, "w", "UTF-8-RAW"), f.Write(FFJson()), f.Close()
}
FFDeploy() {                                       ; без лаунчера: во все папки версий Roblox
    for d in FFRbDirs()
        FFWrite(d "\ClientSettings\ClientAppSettings.json")
}
FFSave() {
    L := FFCur()
    if !L.ok {                                     ; папки лаунчера нет - ничего не создаём
        FFMsg(FFNm(L.name) " не установлен на этом ПК — выбери другой или нажми «Играть», открою, где скачать")
        return false
    }
    if FF_BAD {
        FFLoad(), FFMsg("Файл флагов был занят — попробуй ещё раз")
        return false
    }
    try {
        FFWrite(L.json)
        if (L.name = "pomimakro")
            FFDeploy()
        return true
    } catch as e {
        FFMsg("Не получилось сохранить флаги: " e.Message)
        return false
    }
}
FFStartDeploy() {                                  ; при старте макроса: Roblox мог обновиться - разложить заново
    L := FFCur()
    if (L.name != "pomimakro")
        return
    try FFProto()                                  ; Fishstrap, запущенный вручную, мог забрать ссылки «Играть» себе
    if FileExist(L.json)
        try {
            if FFLoad()
                FFDeploy()
        }
}

; ---------- pomimakro как лаунчер Roblox (как Fishstrap / Bloxstrap) ----------
; Roblox качается прямо с серверов Roblox: версия - clientsettingscdn.roblox.com, файлы - setup.rbxcdn.com
; (rbxPkgManifest.txt: имя, md5, размер в архиве, размер). Пакеты раскладываются по папкам так же, как у Fishstrap.
; Каждая версия - своя папка в %LOCALAPPDATA%\pomimakro\Roblox\Versions; качается в <версия>.part, готовая
; переименовывается. Старые версии удаляются (кроме той, что сейчас запущена). Удаление pomimakro убирает и их.
; Ссылки «Играть» на сайте (roblox-player:, roblox:) в реестре HKCU\Software\Classes ведут на pomimakro-roblox.ahk -
; заглушку рядом с макросом (#Include macros.ahk): у неё свой путь, поэтому #SingleInstance Force не закрывает
; основной макрос. Кто был до нас - в HKCU\Software\pomimakro (Proto_roblox-player / Proto_roblox), удаление вернёт.
; Белый список флагов Roblox это не обходит: игра берёт из файла только разрешённые флаги, как и у Fishstrap.
RbRoot() => EnvGet("LOCALAPPDATA") "\pomimakro\Roblox\Versions"
RbDirs() {
    out := []
    Loop Files RbRoot() "\version-*", "D"
        if (!InStr(A_LoopFileName, ".") && FileExist(A_LoopFileFullPath "\RobloxPlayerBeta.exe"))
            out.Push(A_LoopFileFullPath)
    return out
}
RbPkgDir(n) {                                      ; куда распаковать пакет; "-" - не нужен
    static m := Map("RobloxApp.zip", "", "WebView2.zip", "", "shaders.zip", "shaders", "ssl.zip", "ssl"
        , "content-avatar.zip", "content\avatar", "content-configs.zip", "content\configs"
        , "content-fonts.zip", "content\fonts", "content-sky.zip", "content\sky", "content-sounds.zip", "content\sounds"
        , "content-textures2.zip", "content\textures", "content-models.zip", "content\models"
        , "content-platform-fonts.zip", "PlatformContent\pc\fonts"
        , "content-platform-dictionaries.zip", "PlatformContent\pc\shared_compression_dictionaries"
        , "content-terrain.zip", "PlatformContent\pc\terrain", "content-textures3.zip", "PlatformContent\pc\textures"
        , "extracontent-luapackages.zip", "ExtraContent\LuaPackages", "extracontent-translations.zip", "ExtraContent\translations"
        , "extracontent-models.zip", "ExtraContent\models", "extracontent-textures.zip", "ExtraContent\textures"
        , "extracontent-places.zip", "ExtraContent\places")
    if m.Has(n)
        return m[n]
    if RegExMatch(n, "i)^(extracontent|content)-([a-z0-9_]+)\.zip$", &r)   ; новый пакет, которого тут ещё нет
        return ((r[1] = "content") ? "content\" : "ExtraContent\") r[2]
    return "-"                                     ; WebView2RuntimeInstaller, RobloxPlayerInstaller.exe - не нужны
}
RbGet(url, t := 8000) {                            ; текст по ссылке; "" - не вышло
    try {
        r := ComObject("WinHttp.WinHttpRequest.5.1")
        r.SetTimeouts(t, t, t, t * 2)
        r.Open("GET", url, false)
        r.Send()
        if (r.Status = 200)
            return r.ResponseText
    }
    return ""
}
FileMd5(path) {
    static alg := 0
    try buf := FileRead(path, "RAW")
    catch
        return ""
    if !alg
        DllCall("bcrypt\BCryptOpenAlgorithmProvider", "Ptr*", &alg, "WStr", "MD5", "Ptr", 0, "UInt", 0)
    out := Buffer(16), hex := ""
    DllCall("bcrypt\BCryptHash", "Ptr", alg, "Ptr", 0, "UInt", 0, "Ptr", buf, "UInt", buf.Size, "Ptr", out, "UInt", 16)
    Loop 16
        hex .= Format("{:02x}", NumGet(out, A_Index - 1, "UChar"))
    return hex
}

; окно "лаунчера": скачать/обновить, флаги, запуск
Strap(arg) {
    global capturing := ""                         ; горячие клавиши макроса здесь не нужны (#HotIf ниже их спрашивает)
    Suspend true
    A_IconHidden := true
    pids := []
    OnExit((*) => RbKill(pids))                    ; «Отмена» - докачки curl тоже закрыть
    acc := IniRead(INI, "Main", "Accent", "8B5CF6")
    if !RegExMatch(acc, "^[0-9A-Fa-f]{6}$")
        acc := "8B5CF6"
    ui := Gui("-Caption +AlwaysOnTop", "PomiTrap · Roblox")
    ui.BackColor := "141418", ui.MarginX := 22, ui.MarginY := 16
    ui.SetFont("s14 bold c" acc, "Segoe UI")
    ui.AddText("w250", "PomiTrap")
    ui.SetFont("s9 norm c8A8A9C")
    cx := ui.AddText("x+0 yp+7 w90 Right", "Отмена")
    cx.OnEvent("Click", (*) => ExitApp())
    ui.SetFont("s10 cC8C8D6")
    st := ui.AddText("xm y+12 w340", "Проверяю версию Roblox…")
    pb := ui.AddProgress("xm y+10 w340 h6 c" acc " Background26262E Range0-1000", 0)
    ui.Show("w384")
    try DllCall("dwmapi\DwmSetWindowAttribute", "Ptr", ui.Hwnd, "UInt", 33, "Int*", 2, "UInt", 4)   ; скругление (Win11)
    OnMessage(0x201, (w, l, m, h) => (h = ui.Hwnd) ? PostMessage(0xA1, 2, , , ui) : "")             ; таскать за фон

    root := RbRoot(), err := ""
    try DirCreate root
    ver := RegExMatch(RbGet("https://clientsettingscdn.roblox.com/v2/client-version/WindowsPlayer")
        , '"clientVersionUpload"\s*:\s*"(version-[0-9a-f]+)"', &m) ? m[1] : ""
    dir := (ver != "") ? root "\" ver : ""
    if (dir != "" && !FileExist(dir "\RobloxPlayerBeta.exe"))
    {
        try err := RbInstall(ver, dir, st, pb, pids)
        catch as e
            err := e.Message
        if (err != "")
            dir := ""
    }
    if (dir = "") {                                ; нет сети / не скачалось - запустить ту, что уже есть
        bt := 0
        for d in RbDirs()
            if ((t := FileGetTime(d "\RobloxPlayerBeta.exe")) > bt)
                dir := d, bt := t
    }
    if (dir = "")
        return RbFail(ui, st, pb, cx, (ver = "") ? "Нет связи с серверами Roblox — проверь интернет" : "Roblox не скачался: " err)
    st.Value := "Кладу флаги и моды…"
    try RbFlags(dir)                               ; файл занят (Roblox уже открыт из этой папки) - всё равно запускаем
    try RbMods(dir)
    RbClean(root, dir)
    st.Value := "Запускаю Roblox…", pb.Value := 1000
    try Run('"' dir '\RobloxPlayerBeta.exe" ' ((arg != "") ? '"' arg '"' : "--app"), dir)
    catch as e
        return RbFail(ui, st, pb, cx, "Roblox не запустился: " e.Message)
    WinWait "ahk_exe RobloxPlayerBeta.exe", , 30
}
RbFail(ui, st, pb, cx, msg) {
    st.Opt("cFF8A9A"), st.Value := msg
    pb.Opt("cE0556A"), pb.Value := 1000
    cx.Value := "Закрыть"
    WinWaitClose "ahk_id " ui.Hwnd                 ; до клика «Закрыть» (там ExitApp)
}
RbKill(pids) {
    for pid in pids
        try ProcessClose pid
}
RbInstall(ver, dir, st, pb, pids) {               ; "" - готово, иначе что не так
    base := "https://setup.rbxcdn.com/" ver "-"
    st.Value := "Новая версия Roblox — получаю список файлов…"
    L := StrSplit(Trim(RbGet(base "rbxPkgManifest.txt"), " `r`n"), "`n", " `r")
    if (!L.Length || L[1] != "v0")
        return "нет списка файлов"
    pk := [], total := 0, i := 2
    while (i + 3 <= L.Length) {
        n := L[i], d := RbPkgDir(n)
        if (d != "-" && SubStr(n, -4) = ".zip" && RegExMatch(L[i + 2], "^\d+$"))
            pk.Push({n: n, md5: StrLower(L[i + 1]), sz: Integer(L[i + 2]), d: d}), total += Integer(L[i + 2])
        i += 4
    }
    if (!pk.Length || !total)
        return "пустой список файлов"
    try if (DriveGetSpaceFree(SubStr(dir, 1, 3)) < total * 4 / 1048576)   ; архивы + распакованное: на полном диске Roblox вставал наполовину
        return "мало места на диске — нужно " Round(total * 4 / 1073741824, 1) " ГБ"
    curl := A_WinDir "\System32\curl.exe", tar := A_WinDir "\System32\tar.exe"
    if !FileExist(tar)
        return "в Windows нет tar.exe — нужна Windows 10 1803 или новее"
    tmp := dir ".part"
    try DirDelete tmp, true
    DirCreate tmp "\zip"
    Get(p) {                                       ; один файл - ждём, пока скачается
        f := tmp "\zip\" p.n
        try FileDelete f
        if FileExist(curl)
            RunWait '"' curl '" -s -f -L --retry 3 --connect-timeout 15 -o "' f '" "' base p.n '"', , "Hide"
        else
            try Download base p.n, f
    }
    ; качаем по 6 файлов сразу (curl в фоне), полоска - по размеру уже скачанного
    q := 1, live := Map()
    Loop {
        while (live.Count < 6 && q <= pk.Length) {
            p := pk[q++]
            if FileExist(curl) {
                Run '"' curl '" -s -f -L --retry 3 --connect-timeout 15 -o "' tmp "\zip\" p.n '" "' base p.n '"', , "Hide", &pid
                live[pid] := 1, pids.Push(pid)
            } else
                Get(p)
        }
        got := 0
        for p in pk
            try got += FileGetSize(tmp "\zip\" p.n)
        pb.Value := got * 850 // total
        st.Value := "Скачиваю Roblox… " Round(got / 1048576) " из " Round(total / 1048576) " МБ"
        ks := []
        for pid in live
            ks.Push(pid)
        for pid in ks
            if !ProcessExist(pid)
                live.Delete(pid)
        if (!live.Count && q > pk.Length)
            break
        Sleep 200
    }
    pids.Length := 0                               ; всё докачано - при выходе закрывать нечего (номера могли достаться другим программам)
    for p in pk                                    ; сверка с md5 из списка; битый - ещё раз
        if (FileMd5(tmp "\zip\" p.n) != p.md5) {
            st.Value := "Докачиваю " p.n "…"
            Get(p)
            if (FileMd5(tmp "\zip\" p.n) != p.md5)
                return "файл " p.n " скачался битым"
        }
    for i, p in pk {
        st.Value := "Распаковываю… " i " из " pk.Length
        d := RTrim(tmp "\" p.d, "\")
        DirCreate d
        if RunWait('"' tar '" -xf "' tmp "\zip\" p.n '" -C "' d '"', , "Hide")   ; наполовину распакованный Roblox больше не чинился
            return "не распаковался " p.n
        pb.Value := 850 + i * 150 // pk.Length
    }
    try DirDelete tmp "\zip", true
    if !FileExist(tmp "\RobloxPlayerBeta.exe")
        return "Roblox не распаковался"
    f := FileOpen(tmp "\AppSettings.xml", "w", "UTF-8-RAW")
    f.Write('<?xml version="1.0" encoding="UTF-8"?>`r`n<Settings>`r`n`t<ContentFolder>content</ContentFolder>`r`n'
        . '`t<BaseUrl>http://www.roblox.com</BaseUrl>`r`n</Settings>`r`n')
    f.Close()
    try DirDelete dir, true
    try DirMove tmp, dir, "R"
    catch
        return "не получилось переименовать папку"
    return ""
}
RbFlags(dir) {                                     ; флаги из «Флагов» - в папку версии
    src := A_ScriptDir "\fflags.json"
    if !FileExist(src)
        return
    DirCreate dir "\ClientSettings"
    FileCopy src, dir "\ClientSettings\ClientAppSettings.json", 1
}
; моды (шрифт, звуки, меши...) - как Modifications у Fishstrap: файлы поверх файлов Roblox.
; Берутся из Modifications Fishstrap / Bloxstrap (что стоит на ПК), сверху - свои из %LOCALAPPDATA%\pomimakro\Roblox\Modifications.
; Заменённый файл Roblox сначала копируется в <версия>\.orig; убрали мод - возвращается оригинал. Список - в .pomimakro-mods.txt.
RbModDirs() {
    lad := EnvGet("LOCALAPPDATA"), out := []
    for n in ["Fishstrap", "Bloxstrap", "Corestrap"]
        if DirExist(lad "\" n "\Modifications") {
            out.Push(lad "\" n "\Modifications")
            break
        }
    own := lad "\pomimakro\Roblox\Modifications"
    try DirCreate own
    out.Push(own)
    return out
}
RbMods(dir) {
    files := Map(), files.CaseSense := "Off"
    md := RbModDirs(), own := md[md.Length]
    ownFont := FileExist(own "\content\fonts\.pomimakro-font")   ; шрифт выбран в pomimakro - чужой не берём
    for s in md
        Loop Files s "\*", "FR" {
            rel := SubStr(A_LoopFileFullPath, StrLen(s) + 2)
            if (rel ~= "i)^ClientSettings\\")      ; флаги - отдельно, из «Флагов»
                continue
            if (ownFont && s != own && rel ~= "i)^content\\fonts\\(CustomFont\.ttf|families\\)")
                continue
            ; наш курсор, оставшийся в модах Fishstrap, не брать: в PomiTrap мог быть выбран родной
            if (s != own && rel ~= "i)^content\\textures\\(MouseLockedCursor\.png|\.pomimakro-shiftlock)$"
                && FileExist(s "\content\textures\.pomimakro-shiftlock"))
                continue
            files[rel] := A_LoopFileFullPath
        }
    lst := dir "\.pomimakro-mods.txt", prev := Map(), prev.CaseSense := "Off"
    try Loop Parse FileRead(lst, "UTF-8"), "`n", "`r"
        if (A_LoopField != "")
            prev[A_LoopField] := 1
    s := ""
    for rel in prev                                ; мод убрали - вернуть файл Roblox
        if !files.Has(rel)
            try {
                if FileExist(dir "\.orig\" rel) {
                    FileCopy dir "\.orig\" rel, dir "\" rel, 1
                    FileDelete dir "\.orig\" rel
                } else
                    FileDelete dir "\" rel
            } catch
                if FileExist(dir "\" rel)          ; файл занят (Roblox открыт) - вернуть в следующий раз
                    s .= rel "`n"
    for rel, src in files {
        dst := dir "\" rel
        try {
            if (!prev.Has(rel) && FileExist(dst) && !FileExist(dir "\.orig\" rel)) {
                SplitPath dir "\.orig\" rel, , &od
                DirCreate od
                FileCopy dst, dir "\.orig\" rel
            }
            SplitPath dst, , &dd
            DirCreate dd
            FileCopy src, dst, 1
            s .= rel "`n"
        } catch {
            if prev.Has(rel)                       ; файл занят (Roblox открыт) - мод там уже лежит, из списка не терять,
                s .= rel "`n"                      ; иначе в следующий раз сам мод сохранится как «оригинал»
        }
    }
    try {
        f := FileOpen(lst, "w", "UTF-8"), f.Write(s), f.Close()
    }
}
RbClean(root, keep) {                              ; старые версии и недокачанное - кроме запущенной сейчас
    busy := ""
    try for p in ComObjGet("winmgmts:").ExecQuery("Select ExecutablePath from Win32_Process where Name='RobloxPlayerBeta.exe'")
        try busy .= "|" p.ExecutablePath
    Loop Files root "\*", "D"
        if (A_LoopFileFullPath != keep && !InStr(busy, A_LoopFileFullPath "\"))
            try DirDelete A_LoopFileFullPath, true
}

; ссылки «Играть» на сайте - через pomimakro, если он выбран в «Через»; выбрали Fishstrap / Bloxstrap - отдаём им
StrapStub() => A_ScriptDir "\pomimakro-roblox.ahk"
StrapStubWrite() {
    s := "#Requires AutoHotkey v2.0`r`n"
       . "; pomimakro как лаунчер Roblox: этот файл открывают ссылки «Играть» на сайте Roblox и кнопка «Играть» во «Флагах».`r`n"
       . "; Отдельный файл - чтобы не закрывался основной макрос. Вся работа - в macros.ahk (Strap).`r`n"
       . "#Include %A_ScriptDir%\macros.ahk`r`n"
    p := StrapStub()
    try if (FileExist(p) && FileRead(p, "UTF-8") == s)
        return
    f := FileOpen(p, "w", "UTF-8"), f.Write(s), f.Close()
}
ProtoSet(cmd) {
    for p in ["roblox-player", "roblox"] {
        k := "HKCU\Software\Classes\" p, cur := ""
        try cur := RegRead(k "\shell\open\command", "")
        if (cur == cmd)
            continue
        if (cur != "" && !InStr(cur, "pomimakro-roblox.ahk"))     ; запомнить, кто был до нас
            RegWrite cur, "REG_SZ", "HKCU\Software\pomimakro", "Proto_" p
        RegWrite "URL: Roblox Protocol", "REG_SZ", k, ""
        RegWrite "", "REG_SZ", k, "URL Protocol"
        RegWrite cmd, "REG_SZ", k "\shell\open\command", ""
    }
}
FFProto() {
    if (FF_VIA = "pomimakro") {                    ; только если выбрали сами - молча чужие ссылки не забираем
        StrapStubWrite()
        return ProtoSet('"' A_AhkPath '" "' StrapStub() '" --strap "%1"')
    }
    L := FFCur(), cur := ""
    try cur := RegRead("HKCU\Software\Classes\roblox-player\shell\open\command", "")
    if (InStr(cur, "pomimakro-roblox.ahk") && L.exe != "")
        ProtoSet('"' L.exe '" -player "%1"')
}

; ---------- «Текст в игре»: свой шрифт на весь текст Roblox (как мод шрифта у Fishstrap) ----------
; В Modifications выбранного лаунчера (у pomimakro - свои, %LOCALAPPDATA%\pomimakro\Roblox\Modifications):
;   content\fonts\CustomFont.ttf   - сам шрифт с подогнанным размером
;   content\fonts\families\*.json  - все семейства Roblox с assetId -> rbxasset://fonts/CustomFont.ttf
;     (NotoSansCJKFallback не трогаем - это запасной для иероглифов), плюс метка .pomimakro-font.
; Размер: Roblox ужимает строку (ascender - descender) до TextSize, поэтому видимая высота букв =
; capHeight / (asc - desc). Метрики строки раздуваем/ужимаем, контуры не трогаем; «Обычный» = 0.6125 -
; как у Minecraft на 70% (так у автора, подобрано на глаз в игре). Родной BuilderSans - 0.556.
; Шрифты: те, что лежат в самом Roblox (список ниже), и свои - папка fonts рядом с макросом (.ttf / .otf).
; macros.ini [Font]: Id ("" - pomimakro шрифт не трогал, "-" - родной, rb:<файл> - из Roblox, my:<файл> - свой), Size 1..4.
global FN_ID := IniRead(INI, "Font", "Id", ""), FN_SIZE := IniInt("Font", "Size", 2)
if (FN_SIZE < 1 || FN_SIZE > 4)
    FN_SIZE := 2
FN_SIZES() => [0.88, 1.0, 1.12, 1.25]
FN_RB() => [                                       ; шрифты из самого Roblox: [файл, есть ли русские буквы]
    ["PressStart2P-Regular.ttf", 1], ["FredokaOne-Regular.ttf", 0], ["LuckiestGuy-Regular.ttf", 0]
  , ["Bangers-Regular.ttf", 0], ["PermanentMarker-Regular.ttf", 0], ["Creepster-Regular.ttf", 0]
  , ["AmaticSC-Bold.ttf", 1], ["Oswald-Bold.ttf", 1], ["Montserrat-Black.ttf", 1], ["zekton_rg.ttf", 1]
  , ["Jura-Regular.ttf", 1], ["Ubuntu-Regular.ttf", 1], ["Merriweather-Regular.ttf", 1], ["Michroma-Regular.ttf", 0]
  , ["DenkOne-Regular.ttf", 0], ["GrenzeGotisch-Bold.ttf", 0], ["SpecialElite-Regular.ttf", 0]
  , ["IndieFlower-Regular.ttf", 0], ["PatrickHand-Regular.ttf", 0], ["ComicNeue-Angular-Bold.ttf", 0]
  , ["HWYGOTH.ttf", 0]]
FnMyDir() => A_ScriptDir "\fonts"
FnClientDir() {                                    ; папка версии Roblox, откуда брать шрифты и families
    static last := "", t := 0
    if (t && A_TickCount - t < 4000)               ; зовётся при перерисовке - диск не дёргаем
        return last
    t := A_TickCount
    return last := FnClientDirNow()
}
FnClientDirNow() {
    lad := EnvGet("LOCALAPPDATA"), best := "", bt := 0
    for root in [RbRoot(), lad "\Fishstrap\Versions", lad "\Bloxstrap\Versions", lad "\Corestrap\Versions", lad "\Roblox\Versions"] {
        Loop Files root "\version-*", "D"
            if (!InStr(A_LoopFileName, ".") && DirExist(A_LoopFileFullPath "\content\fonts\families")
                && (t := FileGetTime(A_LoopFileFullPath "\content\fonts\families")) > bt)
                best := A_LoopFileFullPath, bt := t
        if (best != "")
            return best
    }
    return ""
}
FnMods() {                                         ; Modifications текущего «Через»
    L := FFCur()
    return (L.name = "pomimakro") ? EnvGet("LOCALAPPDATA") "\pomimakro\Roblox\Modifications"
        : RegExReplace(L.json, "\\ClientSettings\\[^\\]*$")
}
FnName(file) {                                     ; FredokaOne-Regular.ttf -> Fredoka One
    n := RegExReplace(file, "i)\.(ttf|otf)$")
    static nice := Map("PressStart2P-Regular", "Press Start 2P (пиксели)", "zekton_rg", "Zekton", "HWYGOTH", "Highway Gothic"
        , "ComicNeue-Angular-Bold", "Comic Neue", "AmaticSC-Bold", "Amatic SC")
    if nice.Has(n)
        return nice[n]
    n := RegExReplace(n, "i)-(Regular|Bold|Black|Medium)$")
    return RegExReplace(n, "(?<=[a-z])(?=[A-Z0-9])", " ")
}
FnList(fresh := false) {                           ; что показать в списке
    static out := 0, t := 0
    if (out && !fresh && A_TickCount - t < 3000)
        return out
    t := A_TickCount
    out := [{id: "-", name: "Родной (как в Roblox)", path: "", cyr: 1}]
    Loop Files FnMyDir() "\*.*", "F"
        if (A_LoopFileExt ~= "i)^(ttf|otf)$")
            out.Push({id: "my:" A_LoopFileName, name: RegExReplace(A_LoopFileName, "i)\.(ttf|otf)$"), path: A_LoopFileFullPath
                , cyr: FnHasCyr(A_LoopFileFullPath), my: 1})
    if ((cd := FnClientDir()) != "")
        for f in FN_RB()
            if FileExist(p := cd "\content\fonts\" f[1])
                out.Push({id: "rb:" f[1], name: FnName(f[1]), path: p, cyr: f[2]})
    return out
}
FnPath(id) {
    if (SubStr(id, 1, 3) = "my:")
        return FnMyDir() "\" SubStr(id, 4)
    if (SubStr(id, 1, 3) = "rb:" && (cd := FnClientDir()) != "")
        return cd "\content\fonts\" SubStr(id, 4)
    return ""
}
FnCur() {                                          ; что стоит сейчас (для карточки)
    if (FN_ID = "" || FN_ID = "-") {
        mods := FnMods()
        if (FN_ID = "" && FFCur().name = "pomimakro") {   ; pomimakro берёт шрифт из модов Fishstrap / Bloxstrap
            md := RbModDirs()
            mods := (md.Length > 1) ? md[1] : mods
        }
        if (FN_ID = "" && FileExist(mods "\content\fonts\CustomFont.ttf")) {
            src := RegExMatch(mods, "\\(\w+)\\Modifications$", &m) ? m[1] : "лаунчера"
            return {name: "Свой из " src, path: mods "\content\fonts\CustomFont.ttf", cyr: 1}
        }
        cd := FnClientDir()
        return {name: "Родной", path: (cd != "") ? cd "\content\fonts\BuilderSans-Bold.otf" : "", cyr: 1}
    }
    for it in FnList()
        if (it.id = FN_ID)
            return it
    return {name: "нет файла", path: "", cyr: 1}
}
FnHasCyr(path) {                                   ; есть ли в шрифте Ж и я (GDI, шрифт подключается только для нас)
    static cache := Map()
    key := path FileStamp(path)
    if cache.Has(key)
        return cache[key]
    ok := 1
    try {
        ff := FileFamily(path), nm := Buffer(64 * 2, 0)
        if (ff && !DllCall("gdiplus\GdipGetFamilyName", "Ptr", ff, "Ptr", nm, "UShort", 0)) {
            DllCall("gdi32\AddFontResourceExW", "WStr", path, "UInt", 0x10, "Ptr", 0)
            hf := DllCall("gdi32\CreateFontW", "Int", -20, "Int", 0, "Int", 0, "Int", 0, "Int", 400, "UInt", 0, "UInt", 0
                , "UInt", 0, "UInt", 1, "UInt", 0, "UInt", 0, "UInt", 0, "UInt", 0, "Ptr", nm, "Ptr")
            dc := DllCall("CreateCompatibleDC", "Ptr", 0, "Ptr"), old := DllCall("SelectObject", "Ptr", dc, "Ptr", hf, "Ptr")
            idx := Buffer(4, 0)
            DllCall("gdi32\GetGlyphIndicesW", "Ptr", dc, "WStr", "Жя", "Int", 2, "Ptr", idx, "UInt", 1)
            ok := (NumGet(idx, 0, "UShort") != 0xFFFF && NumGet(idx, 2, "UShort") != 0xFFFF) ? 1 : 0
            DllCall("SelectObject", "Ptr", dc, "Ptr", old), DllCall("DeleteDC", "Ptr", dc), DllCall("DeleteObject", "Ptr", hf)
            DllCall("gdi32\RemoveFontResourceExW", "WStr", path, "UInt", 0x10, "Ptr", 0)      ; подключали только на замер
        }
    }
    return cache[key] := ok
}

FnGdiCap(path) {                                   ; высота прописной «H» в долях em (0 - не измерить)
    cap := 0
    try {
        ff := FileFamily(path), nm := Buffer(64 * 2, 0)
        if (ff && !DllCall("gdiplus\GdipGetFamilyName", "Ptr", ff, "Ptr", nm, "UShort", 0)) {
            DllCall("gdi32\AddFontResourceExW", "WStr", path, "UInt", 0x10, "Ptr", 0)
            hf := DllCall("gdi32\CreateFontW", "Int", -1000, "Int", 0, "Int", 0, "Int", 0, "Int", 400, "UInt", 0, "UInt", 0
                , "UInt", 0, "UInt", 1, "UInt", 0, "UInt", 0, "UInt", 0, "UInt", 0, "Ptr", nm, "Ptr")
            dc := DllCall("CreateCompatibleDC", "Ptr", 0, "Ptr"), old := DllCall("SelectObject", "Ptr", dc, "Ptr", hf, "Ptr")
            gm := Buffer(20, 0), mat := Buffer(16, 0)
            NumPut("Short", 1, mat, 2), NumPut("Short", 1, mat, 14)              ; единичная матрица MAT2
            if (DllCall("gdi32\GetGlyphOutlineW", "Ptr", dc, "UInt", Ord("H"), "UInt", 0, "Ptr", gm, "UInt", 0, "Ptr", 0
                , "Ptr", mat, "UInt") != 0xFFFFFFFF)
                cap := NumGet(gm, 12, "Int") / 1000        ; gmptGlyphOrigin.y - верх буквы над базовой линией
            DllCall("SelectObject", "Ptr", dc, "Ptr", old), DllCall("DeleteDC", "Ptr", dc), DllCall("DeleteObject", "Ptr", hf)
            DllCall("gdi32\RemoveFontResourceExW", "WStr", path, "UInt", 0x10, "Ptr", 0)      ; подключали только на замер
        }
    }
    return cap
}

; --- шрифт: таблицы TTF/OTF (числа big-endian) ---
BE16(b, o) => (NumGet(b, o, "UChar") << 8) | NumGet(b, o + 1, "UChar")
BES16(b, o) => ((v := BE16(b, o)) > 32767) ? v - 65536 : v
BE32(b, o) => (BE16(b, o) << 16) | BE16(b, o + 2)
PutBE16(b, o, v) => (NumPut("UChar", (v >> 8) & 0xFF, b, o), NumPut("UChar", v & 0xFF, b, o + 1))
PutBE32(b, o, v) => (PutBE16(b, o, (v >> 16) & 0xFFFF), PutBE16(b, o + 2, v & 0xFFFF))
FnTables(b) {
    t := Map(), sig := BE32(b, 0)
    if !(sig = 0x00010000 || sig = 0x4F54544F || sig = 0x74727565)      ; TrueType / 'OTTO' / 'true' (не коллекция .ttc)
        return t
    Loop BE16(b, 4) {
        rec := 12 + 16 * (A_Index - 1)
        t[StrGet(b.Ptr + rec, 4, "CP0")] := {rec: rec, off: BE32(b, rec + 8), len: BE32(b, rec + 12)}
    }
    return t
}
FnSum(b, off, len) {                               ; контрольная сумма таблицы (uint32, хвост - нулями)
    s := 0, i := off, e := off + len
    while (i + 4 <= e) {
        v := NumGet(b, i, "UInt"), i += 4
        s := (s + (((v & 0xFF) << 24) | ((v & 0xFF00) << 8) | ((v >> 8) & 0xFF00) | ((v >> 24) & 0xFF))) & 0xFFFFFFFF
    }
    if (i < e) {
        w := 0
        Loop 4
            w := (w << 8) | ((i + A_Index - 1 < e) ? NumGet(b, i + A_Index - 1, "UChar") : 0)
        s := (s + w) & 0xFFFFFFFF
    }
    return s
}
; записать шрифт в dst с таким размером, чтобы буквы были как у «Обычного» * mult; "" - готово, иначе что не так
FnScale(src, dst, mult) {
    try b := FileRead(src, "RAW")
    catch
        return "не читается файл шрифта"
    t := FnTables(b)
    for need in ["head", "hhea", "OS/2"]
        if !t.Has(need)
            return "это не шрифт TTF/OTF (или в нём нет таблицы " need ")"
    hd := t["head"].off, hh := t["hhea"].off, os := t["OS/2"].off
    asc := BES16(b, hh + 4), dsc := BES16(b, hh + 6), upem := BE16(b, hd + 18)
    cap := FnGdiCap(src) * upem                    ; высота «H», измеренная по самому шрифту
    if (cap <= 0 || cap > upem * 1.5)              ; не вышло (.otf и т.п.) - что записано в шрифте
        cap := (BE16(b, os) >= 2 && t["OS/2"].len >= 90) ? BES16(b, os + 88) : 0
    if (cap <= 0 || cap > upem * 1.5)
        cap := upem * 0.7                          ; совсем ничего - примерно
    if (asc - dsc <= 0)
        return "у шрифта странные метрики"
    pct := Max(10, Min(200, 100 * 0.6125 * mult / (cap / (asc - dsc))))
    k := 100 / pct                                 ; во сколько раз раздуть высоту строки
    for o in [4, 6, 8]                             ; hhea: ascender, descender, lineGap
        PutBE16(b, hh + o, Round(BES16(b, hh + o) * k))
    for o in [68, 70, 72]                          ; OS/2: sTypoAscender/Descender/LineGap
        PutBE16(b, os + o, Round(BES16(b, os + o) * k))
    for o in [74, 76] {                            ; OS/2: usWinAscent/Descent (без знака)
        v := Round(BE16(b, os + o) * k)
        if (v > 65535)
            return "шрифт не уменьшить так сильно — выбери размер побольше"
        PutBE16(b, os + o, v)
    }
    PutBE32(b, hd + 8, 0)                          ; checkSumAdjustment - после пересчёта сумм
    for tag in ["hhea", "OS/2", "head"]
        PutBE32(b, t[tag].rec + 4, FnSum(b, t[tag].off, t[tag].len))
    PutBE32(b, hd + 8, (0xB1B0AFBA - FnSum(b, 0, b.Size)) & 0xFFFFFFFF)
    SplitPath dst, , &dd
    DirCreate dd
    f := FileOpen(dst, "w"), f.RawWrite(b), f.Close()
    return ""
}
; поставить выбранный шрифт в Modifications текущего лаунчера
FnApply() {
    L := FFCur()
    if !L.ok
        return FFMsg(FFNm(L.name) " не установлен на этом ПК — шрифт ставить некуда")
    fd := FnMods() "\content\fonts", mark := fd "\.pomimakro-font"
    ; чужой шрифт (поставлен до pomimakro) - сначала в папку fonts, чтобы его можно было вернуть из списка
    if (FileExist(fd "\CustomFont.ttf") && !FileExist(mark)) {
        bk := FnMyDir() "\Шрифт из " L.name ".ttf"
        try {
            DirCreate FnMyDir()
            if !FileExist(bk)
                FileCopy fd "\CustomFont.ttf", bk
        }
    }
    try {
        if (FN_ID = "-") {                         ; родной: убрать наш шрифт (лаунчер вернёт свои файлы сам)
            try FileDelete fd "\CustomFont.ttf"
            try DirDelete fd "\families", true
            if (L.name = "pomimakro") {            ; метка: шрифт из модов Fishstrap тоже не брать
                DirCreate fd
                f := FileOpen(mark, "w", "UTF-8"), f.Write("-"), f.Close()
            } else
                try FileDelete mark
            FFMsg("Шрифт — родной · перезапусти Roblox")
            return true
        }
        src := FnPath(FN_ID), cd := FnClientDir()
        if (src = "" || !FileExist(src))
            return FFMsg("Файл шрифта не найден — выбери другой")
        if (cd = "")
            return FFMsg("Roblox ещё не скачан — нажми «Играть» один раз, потом выбери шрифт")
        if ((e := FnScale(src, fd "\CustomFont.ttf", FN_SIZES()[FN_SIZE])) != "")
            return FFMsg("Шрифт не поставился: " e)
        DirCreate fd "\families"
        n := 0
        Loop Files cd "\content\fonts\families\*.json" {
            if (A_LoopFileName = "NotoSansCJKFallback.json")
                continue
            s := FileRead(A_LoopFileFullPath, "UTF-8")
            s := RegExReplace(s, '"assetId"\s*:\s*"[^"]*"', '"assetId": "rbxasset://fonts/CustomFont.ttf"')
            f := FileOpen(fd "\families\" A_LoopFileName, "w", "UTF-8-RAW"), f.Write(s), f.Close()
            n++
        }
        f := FileOpen(mark, "w", "UTF-8"), f.Write(FN_ID), f.Close()
        FFMsg("Шрифт «" FnCur().name "» поставлен · перезапусти Roblox")
        return true
    } catch as e
        FFMsg("Шрифт не поставился: " e.Message)
}
FnSet(id) {
    global FN_ID := id
    try IniWrite id, INI, "Font", "Id"
    FnList(true)                                   ; только что добавленный шрифт - сразу в списке
    FnApply()
    Invalidate()
}
FnSetSize(j) {
    global FN_SIZE := j
    try IniWrite j, INI, "Font", "Size"
    if (FN_ID = "" || FN_ID = "-")                 ; шрифт ещё не выбран в pomimakro - размер пригодится потом
        return (FFMsg("Сначала выбери шрифт в списке ниже"), Invalidate())
    FnApply()
    Invalidate()
}
FnAdd() {                                          ; свой шрифт: скопировать в папку fonts и сразу поставить
    FFBlur()
    g.Opt("+OwnDialogs")
    WorkStop()
    p := FileSelect(1, , "Выбери шрифт (.ttf или .otf)", "Шрифты (*.ttf; *.otf)")
    if (p = "")
        return
    SplitPath p, &fn
    try {
        try b := FileRead(p, "RAW")
        if (!IsSet(b) || !FnTables(b).Has("hhea"))
            return FFMsg("Это не шрифт TTF/OTF")
        DirCreate FnMyDir()
        if (p != FnMyDir() "\" fn)                 ; выбрал файл прямо из папки fonts - копировать на себя нельзя
            FileCopy p, FnMyDir() "\" fn, 1
    } catch as e
        return FFMsg("Не скопировался: " e.Message)
    FnSet("my:" fn)
}

; ---------- «Шифтлок» (Оформление, 18 дек): своя картинка вместо курсора ----------
; Курсор шифтлока - content\textures\MouseLockedCursor.png (у Roblox 32x32, рисуется в настоящем размере по центру экрана).
; Как шрифт: кладём в Modifications текущего «Через» (FnMods), лаунчер сам копирует в Roblox при запуске.
; Картинка (PNG/JPG/GIF/BMP через GDI+, WEBP/AVIF/HEIC - через WIC Windows) копируется в папку shiftlock рядом
; с макросом - чтобы размер и «Убрать фон» можно было менять потом. Обработка: уменьшить до 256, убрать однотонный
; фон заливкой от краёв (если углы одного цвета), обрезать пустые края, вписать по центру в квадрат SL_PX (16..128).
; macros.ini [Shiftlock]: Src (файл в папке shiftlock, "" - родной), Px 16..128 (раньше Size 1..4), Bg 0/1. Метка своего - .pomimakro-shiftlock.
; Размер (с 18 дек, вечер) - Px 16..128 пикс., ползунком; старый Size 1..4 (24/32/48/64) - только если Px ещё нет.
global SL_SRC := IniRead(INI, "Shiftlock", "Src", ""), SL_SIZE := IniInt("Shiftlock", "Size", 2)
global SL_BG := (IniRead(INI, "Shiftlock", "Bg", "1") != "0")
if (SL_SIZE < 1 || SL_SIZE > 4)
    SL_SIZE := 2
global SL_MIN := 16, SL_MAX := 128
global SL_PX := SlClamp(IniInt("Shiftlock", "Px", [24, 32, 48, 64][SL_SIZE]))
SlClamp(v) => Max(SL_MIN, Min(SL_MAX, Round(v / 2) * 2))
global SLD := {drag: false, x: 0, w: 1}             ; ползунок размера: тянут ли, где дорожка (для мыши)

SlSlider(x, y, w, h) {
    global SLD
    t := (SL_PX - SL_MIN) / (SL_MAX - SL_MIN), cy := y + h / 2, hv := SLD.drag ? 1 : HoverT("slsz")
    Box(x, cy - 3, w, 6, 3, ARGB("FFFFFF", 22 + 14 * hv))
    Box(x, cy - 3, Max(6, w * t), 6, 3, [ARGB(ACC_HI), ARGB(ACCENT), 0])
    nt := (32 - SL_MIN) / (SL_MAX - SL_MIN)                ; засечка «как родной»
    Box(x + w * nt - 1, cy + 6, 2, 5, 1, ARGB("FFFFFF", 70))
    kx := x + w * t
    Ellipse(kx - 12, cy - 12, 24, 24, ARGB(ACCENT, 40 + 60 * hv))
    Ellipse(kx - 8, cy - 8, 16, 16, [ARGB("FFFFFF"), ARGB("E9E4F5"), 1])
    EllipseLine(kx - 8, cy - 8, 16, 16, ARGB(ACC_L, 220), 1.2)
    SLD.x := x, SLD.w := w
    AddHit(x - 8, y, w + 16, h, "slsz", 0, "Тяни — размер курсора от " SL_MIN " до " SL_MAX " пикс. · засечка — как родной (32)")
}
SlDragAt(ux) {
    global SL_PX
    v := SlClamp(SL_MIN + (ux - SLD.x) / Max(1, SLD.w) * (SL_MAX - SL_MIN))
    if (v != SL_PX)
        SL_PX := v, Invalidate()
}
SlDragEnd() {
    SLD.drag := false
    DllCall("ReleaseCapture")
    SetTimer () => SlSetOpt("Px", SL_PX), -1          ; пересобрать картинку - уже не в обработчике мыши
    Invalidate()
}
SlNudge(d) => SlSetOpt("Px", SlClamp(SL_PX + d))
SlDir() => A_ScriptDir "\shiftlock"
SlSrcPath() => SlDir() "\" SL_SRC
SlDst() => FnMods() "\content\textures\MouseLockedCursor.png"
SlExtOk(p) => RegExMatch(p, "i)\.(png|jpe?g|jfif|pjpeg|webp|gif|bmp|ico|tiff?|avif|heic)$")
; готовые курсоры (28 дек): Src = "kind:1".."kind:5" - те же фигуры, что у «Курсора» (XhPaint); Col - цвет, "" - цвет макро
global SL_COL := IniRead(INI, "Shiftlock", "Col", "")
SL_COL := RegExMatch(SL_COL, "i)^[0-9A-F]{6}$") ? SL_COL : ""
SlKind() => RegExMatch(SL_SRC, "^kind:([1-5])$", &m) ? Integer(m[1]) : 0
SlSetKind(j) {
    global SL_SRC := "kind:" j
    try IniWrite SL_SRC, INI, "Shiftlock", "Src"
    SlApply()
}
SlSetCol(c, *) {
    global SL_COL := c
    try IniWrite c, INI, "Shiftlock", "Col"
    if SlKind()
        SlApply()
    else
        Invalidate()
}
; «+ Добавить»: своя картинка уже была - вернуть её, иначе (или ещё клик) - выбрать файл
SlAdd() {
    global SL_SRC
    if (SlKind() || SL_SRC = "")
        Loop Files SlDir() "\shiftlock.*" {
            SL_SRC := A_LoopFileName
            try IniWrite SL_SRC, INI, "Shiftlock", "Src"
            return SlApply()
        }
    SlPick()
}
SlBuildKind(dst, n, kind, c) {
    global DG
    was := Critical("On")                              ; кадр панели посреди рисования подменил бы DG
    out := SlCanvas(n, n, &gr), sv := DG, DG := gr
    DllCall("gdiplus\GdipSetSmoothingMode", "Ptr", gr, "Int", 4)
    XhPaint(n / 2, n / 2, n / 2 / 1.12, kind, c)
    DG := sv
    Critical(was)
    DllCall("gdiplus\GdipDeleteGraphics", "Ptr", gr)
    r := SlSavePng(out, dst)
    DllCall("gdiplus\GdipDisposeImage", "Ptr", out)
    return r ? "" : "не записался файл (Roblox или лаунчер держит его?)"
}

SlPick() {
    FFBlur()
    g.Opt("+OwnDialogs")                           ; иначе окно выбора прячется под закреплённой панелью
    WorkStop()
    p := FileSelect(1, , "Выбери картинку для курсора"
        , "Картинки (*.png; *.jpg; *.jpeg; *.jfif; *.webp; *.gif; *.bmp; *.ico; *.avif; *.heic)")
    if (p != "")
        SlSet(p)
}
; перетащили файлы на окно PomiTrap: первая картинка - в шифтлок
PanelDrop(gui, ctrl, files, *) {
    for f in files
        if SlExtOk(f) {
            try SearchGo(SItem("Курсор", "", 6, "КУРСОР", "slprev", ""))   ; показать, куда встало: Оформление → Шифтлок
            return SlSet(f)
        }
    Tip("Перетащи картинку (PNG, JPG, WEBP…) — она станет курсором")
}
SlSet(p) {
    SplitPath p, , , &ext
    im := SlLoadAny(p)
    if !im
        return SlMsg("Не открылась картинка — попробуй PNG или JPG")
    DllCall("gdiplus\GdipDisposeImage", "Ptr", im)
    try {
        DirCreate SlDir()
        nm := "shiftlock." StrLower(ext)
        if (p != SlDir() "\" nm)                       ; выбрал тот же файл из папки shiftlock - копировать на себя нельзя
            FileCopy p, SlDir() "\" nm, 1
    } catch as e
        return SlMsg("Не скопировалась: " e.Message)
    Loop Files SlDir() "\shiftlock.*"                  ; старые картинки другого формата
        if (A_LoopFileName != nm)
            try FileDelete A_LoopFileFullPath
    global SL_SRC := nm
    try IniWrite nm, INI, "Shiftlock", "Src"
    SlApply()
}
SlSetOpt(k, v) {
    global SL_PX, SL_BG
    if (k = "Px")
        SL_PX := v
    else
        SL_BG := v
    try IniWrite v ? v : 0, INI, "Shiftlock", k
    if (SL_SRC != "")
        SlApply()
    else
        SlMsg("Сначала выбери курсор — готовый или «Добавить»")
}
SlReset() {
    global SL_SRC := ""
    try IniWrite "", INI, "Shiftlock", "Src"
    dst := SlDst()
    SplitPath dst, , &dd
    if FileExist(dd "\.pomimakro-shiftlock")           ; убираем только свой курсор
        try FileDelete dst
    try FileDelete dd "\.pomimakro-shiftlock"
    SlMsg("Курсор — родной · перезапусти Roblox")
}
; сменили лаунчер («Через:») - курсор туда же; выбран родной - убрать там только свой
SlSync() {
    if (SL_SRC != "")
        return SlApply(true)
    dst := SlDst()
    SplitPath dst, , &dd
    if FileExist(dd "\.pomimakro-shiftlock") {
        try FileDelete dst
        try FileDelete dd "\.pomimakro-shiftlock"
    }
}
SlAccent() {                                       ; сменили цвет макро - курсор «как цвет макро» перекрасить
    if (SlKind() && SL_COL = "")
        SlApply(true), Invalidate()
}
SlMsg(s) {
    Tip(s)
    Invalidate()
}
SlApply(quiet := false) {
    L := FFCur()
    if !L.ok
        return SlMsg(FFNm(L.name) " не установлен на этом ПК — курсор ставить некуда")
    src := SlSrcPath(), dst := SlDst()
    kind := SlKind()
    if (!kind && !FileExist(src))
        return SlMsg("Картинка курсора пропала — выбери снова")
    SplitPath dst, , &dd
    mark := dd "\.pomimakro-shiftlock"
    try {
        DirCreate dd
        if (FileExist(dst) && !FileExist(mark) && !FileExist(SlDir() "\прежний из " L.name ".png")) {   ; чужой - сберечь
            DirCreate SlDir()
            FileCopy dst, SlDir() "\прежний из " L.name ".png"
        }
    } catch as e
        return SlMsg("Не сохранил прежний курсор: " e.Message)
    if ((e := kind ? SlBuildKind(dst, SL_PX, kind, SL_COL != "" ? SL_COL : UiAcc(ACC_USR)) : SlBuild(src, dst, SL_PX, SL_BG)) != "")
        return SlMsg("Курсор не поставился: " e)
    try {
        f := FileOpen(mark, "w", "UTF-8"), f.Write(SL_SRC), f.Close()
    }
    if !quiet
        SlMsg("Курсор поставлен · перезапусти Roblox")
}

; что показать в превью: свой прицел или родной из Roblox (перечитывается, только если файл поменялся)
SlPreview() {
    static im := 0, key := ""
    p := (SL_SRC != "" && FileExist(SlDst())) ? SlDst() : ""
    if (p = "" && (cd := FnClientDir()) != "")
        p := cd "\content\textures\MouseLockedCursor.png"
    k := p "|" (p != "" && FileExist(p) ? FileGetTime(p) FileGetSize(p) : "")
    if (k != key) {
        if im
            DllCall("gdiplus\GdipDisposeImage", "Ptr", im)
        im := (p != "" && FileExist(p)) ? LoadImg(p) : 0, key := k
    }
    return im
}

; картинка любого формата -> GDI+ bitmap (0 - не вышло). GDI+ не умеет WEBP/AVIF/HEIC - их читает WIC Windows
SlLoadAny(p) {
    if (im := LoadImg(p))
        return im
    return SlLoadWic(p)
}
SlLoadWic(p) {
    try {
        fac := ComObject("{CACAF262-9370-4615-A13B-9F5539DA4C0A}", "{ec5ec8a9-c395-4314-9c77-54d7a935ff70}")
        dec := 0, fr := 0, cv := 0
        ComCall(3, fac, "WStr", p, "Ptr", 0, "UInt", 0x80000000, "Int", 0, "Ptr*", &dec)   ; CreateDecoderFromFilename
        ComCall(13, dec, "UInt", 0, "Ptr*", &fr)                                         ; GetFrame(0)
        ComCall(10, fac, "Ptr*", &cv)                                                    ; CreateFormatConverter
        fmt := Buffer(16)                                                                ; GUID_WICPixelFormat32bppBGRA
        DllCall("ole32\CLSIDFromString", "WStr", "{6fddc324-4e03-4bfe-b185-3d77768dc90f}", "Ptr", fmt)
        ComCall(8, cv, "Ptr", fr, "Ptr", fmt, "Int", 0, "Ptr", 0, "Double", 0, "Int", 0)  ; Initialize
        w := 0, h := 0
        ComCall(3, cv, "UInt*", &w, "UInt*", &h)                                         ; GetSize
        if (w < 1 || h < 1 || w * h > 40000000)
            throw Error("size")
        px := Buffer(w * h * 4)
        ComCall(7, cv, "Ptr", 0, "UInt", w * 4, "UInt", px.Size, "Ptr", px)              ; CopyPixels
        tmp := 0, im := 0
        DllCall("gdiplus\GdipCreateBitmapFromScan0", "Int", w, "Int", h, "Int", w * 4, "Int", 0x26200A, "Ptr", px, "Ptr*", &tmp)
        DllCall("gdiplus\GdipCloneBitmapAreaI", "Int", 0, "Int", 0, "Int", w, "Int", h, "Int", 0x26200A, "Ptr", tmp, "Ptr*", &im)
        DllCall("gdiplus\GdipDisposeImage", "Ptr", tmp)
    } catch
        im := 0
    for o in [cv ?? 0, fr ?? 0, dec ?? 0]
        if o
            ObjRelease(o)
    return im
}

; src -> PNG n x n в dst; "" - готово, иначе что не так
SlBuild(src, dst, n, rmBg) {
    im := SlLoadAny(src)
    if !im
        return "не открылась картинка"
    iw := 0, ih := 0
    DllCall("gdiplus\GdipGetImageWidth", "Ptr", im, "UInt*", &iw)
    DllCall("gdiplus\GdipGetImageHeight", "Ptr", im, "UInt*", &ih)
    k := Min(1, 256 / Max(iw, ih)), w := Max(1, Round(iw * k)), h := Max(1, Round(ih * k))
    sm := SlCanvas(w, h, &g)                           ; уменьшенная копия - чтобы обработка шла быстро
    DllCall("gdiplus\GdipDrawImageRectI", "Ptr", g, "Ptr", im, "Int", 0, "Int", 0, "Int", w, "Int", h)
    DllCall("gdiplus\GdipDeleteGraphics", "Ptr", g), DllCall("gdiplus\GdipDisposeImage", "Ptr", im)
    rc := Buffer(16), bd := Buffer(32, 0)
    NumPut("Int", 0, "Int", 0, "Int", w, "Int", h, rc)
    DllCall("gdiplus\GdipBitmapLockBits", "Ptr", sm, "Ptr", rc, "UInt", 3, "Int", 0x26200A, "Ptr", bd)
    st := NumGet(bd, 8, "Int"), p0 := NumGet(bd, 16, "Ptr")
    if rmBg
        SlRemoveBg(p0, st, w, h)
    x0 := w, y0 := h, x1 := -1, y1 := -1               ; обрезать прозрачные края
    Loop h {
        yy := A_Index - 1, row := p0 + yy * st
        Loop w
            if ((NumGet(row, (A_Index - 1) * 4, "UInt") >> 24) > 16) {
                xx := A_Index - 1
                x0 := Min(x0, xx), x1 := Max(x1, xx), y0 := Min(y0, yy), y1 := Max(y1, yy)
            }
    }
    DllCall("gdiplus\GdipBitmapUnlockBits", "Ptr", sm, "Ptr", bd)
    if (x1 < 0) {
        DllCall("gdiplus\GdipDisposeImage", "Ptr", sm)
        return "картинка получилась пустой — выключи «Убрать фон»"
    }
    cw := x1 - x0 + 1, chh := y1 - y0 + 1, k := n / Max(cw, chh)
    dw := cw * k, dh := chh * k
    out := SlCanvas(n, n, &g)
    DllCall("gdiplus\GdipDrawImageRectRect", "Ptr", g, "Ptr", sm, "Float", (n - dw) / 2, "Float", (n - dh) / 2, "Float", dw, "Float", dh
        , "Float", x0, "Float", y0, "Float", cw, "Float", chh, "Int", 2, "Ptr", 0, "Ptr", 0, "Ptr", 0)
    DllCall("gdiplus\GdipDeleteGraphics", "Ptr", g), DllCall("gdiplus\GdipDisposeImage", "Ptr", sm)
    r := SlSavePng(out, dst)
    DllCall("gdiplus\GdipDisposeImage", "Ptr", out)
    return r ? "" : "не записался файл (Roblox или лаунчер держит его?)"
}
SlCanvas(w, h, &g) {
    bmp := 0, g := 0
    DllCall("gdiplus\GdipCreateBitmapFromScan0", "Int", w, "Int", h, "Int", 0, "Int", 0x26200A, "Ptr", 0, "Ptr*", &bmp)
    DllCall("gdiplus\GdipGetImageGraphicsContext", "Ptr", bmp, "Ptr*", &g)
    DllCall("gdiplus\GdipGraphicsClear", "Ptr", g, "UInt", 0)
    DllCall("gdiplus\GdipSetInterpolationMode", "Ptr", g, "Int", 7)       ; HighQualityBicubic
    DllCall("gdiplus\GdipSetPixelOffsetMode", "Ptr", g, "Int", 4)
    DllCall("gdiplus\GdipSetCompositingQuality", "Ptr", g, "Int", 2)
    return bmp
}
; однотонный фон (белый у картинок из гугла) -> прозрачный: заливка от краёв по цвету углов; края фигуры - полупрозрачные
SlRemoveBg(p0, st, w, h) {
    px(x, y) => NumGet(p0 + y * st + x * 4, "UInt")
    cs := [px(0, 0), px(w - 1, 0), px(0, h - 1), px(w - 1, h - 1)]
    for c in cs
        if ((c >> 24) < 200)                            ; уже прозрачный PNG - не трогаем
            return
    for a in cs
        for b in cs
            if (SlDist(a, b) > 60)                      ; углы разные - фон не однотонный (фото) - не трогаем
                return
    r := 0, gg := 0, bb := 0
    for c in cs
        r += (c >> 16) & 255, gg += (c >> 8) & 255, bb += c & 255
    bg := (Round(r / 4) << 16) | (Round(gg / 4) << 8) | Round(bb / 4)
    TOL := 40, SOFT := 110
    seen := Buffer(w * h, 0), stack := []
    Loop w
        stack.Push(A_Index - 1, (h - 1) * w + A_Index - 1)
    Loop h
        stack.Push((A_Index - 1) * w, (A_Index - 1) * w + w - 1)
    while stack.Length {
        i := stack.Pop()
        if NumGet(seen, i, "UChar")
            continue
        x := Mod(i, w), y := i // w, a := p0 + y * st + x * 4, c := NumGet(a, "UInt")
        if (SlDist(c, bg) > TOL) {
            NumPut("UChar", 2, seen, i)                 ; край фигуры
            continue
        }
        NumPut("UChar", 1, seen, i), NumPut("UInt", c & 0xFFFFFF, a)
        if (x > 0)
            stack.Push(i - 1)
        if (x < w - 1)
            stack.Push(i + 1)
        if (y > 0)
            stack.Push(i - w)
        if (y < h - 1)
            stack.Push(i + w)
    }
    Loop w * h                                          ; сглаживание: пиксели на краю, похожие на фон, - полупрозрачные
        if (NumGet(seen, i := A_Index - 1, "UChar") = 2) {
            a := p0 + (i // w) * st + Mod(i, w) * 4, c := NumGet(a, "UInt"), d := SlDist(c, bg)
            if (d < SOFT)
                NumPut("UInt", (Round(((c >> 24) & 255) * (d - TOL) / (SOFT - TOL)) << 24) | (c & 0xFFFFFF), a)
        }
}
SlDist(a, b) => Max(Abs(((a >> 16) & 255) - ((b >> 16) & 255)), Abs(((a >> 8) & 255) - ((b >> 8) & 255)), Abs((a & 255) - (b & 255)))
SlSavePng(bmp, path) {
    static clsid := 0
    if !clsid {
        n := 0, sz := 0
        DllCall("gdiplus\GdipGetImageEncodersSize", "UInt*", &n, "UInt*", &sz)
        buf := Buffer(sz)
        DllCall("gdiplus\GdipGetImageEncoders", "UInt", n, "UInt", sz, "Ptr", buf)
        Loop n {
            p := buf.Ptr + (A_Index - 1) * (48 + 7 * A_PtrSize)
            if InStr(StrGet(NumGet(p, 32 + 3 * A_PtrSize, "Ptr"), "UTF-16"), "png") {
                clsid := Buffer(16), DllCall("RtlMoveMemory", "Ptr", clsid, "Ptr", p, "Ptr", 16)
                break
            }
        }
    }
    SplitPath path, , &dd
    try DirCreate dd
    return clsid && !DllCall("gdiplus\GdipSaveImageToFile", "Ptr", bmp, "WStr", path, "Ptr", clsid, "Ptr", 0)
}

; ---- что пишется внизу панели ----
FFMsg(s) {
    global FF_MSG := s, FF_MSGT := A_TickCount
    SetTimer () => Invalidate(), -4600
    Invalidate()
}
FFMsgOn() => (FF_MSG != "" && A_TickCount - FF_MSGT < 4500)

; ---- список ----
FFFind(name) {
    for i, f in FF
        if (f[1] == name)
            return i
    return 0
}
FFMerge(arr) {
    for f in arr
        if (i := FFFind(f[1]))
            FF[i][2] := f[2]
        else
            FF.Push([f[1], f[2]])
}
FFIsBool(v) => (v = "true" || v = "false")
FFFlip(name) {
    if !(i := FFFind(name))
        return
    FF[i][2] := (FF[i][2] = "true") ? "False" : "True"
    if FFSave()
        FFMsg(name " = " FF[i][2])
}
FFDel(name) {
    if !(i := FFFind(name))
        return
    v := FF[i][2]
    FF.RemoveAt(i)
    if FFSave()
        FFMsg("Удалён: " name " = " v)
}
FFAdd() {
    global ffNewN, ffNewV
    FFBlur()
    n := Trim(ffNewN), v := Trim(ffNewV)
    if (n = "")
        return (FFStartEdit("n", ""), FFMsg("Впиши имя флага, например FFlagDebugSkyGray"))
    if !RegExMatch(n, "^[A-Za-z0-9_]+$")
        return (FFStartEdit("n", n), FFMsg("В имени флага — только латиница, цифры и _"))
    if (v = "")
        return (FFStartEdit("v", ""), FFMsg("Впиши значение: True, False или число"))
    old := FFFind(n)
    FFMerge([[n, FFIsBool(v) ? StrTitle(v) : v]])
    ffNewN := "", ffNewV := ""
    if FFSave()
        FFMsg((old ? "Изменён: " : "Добавлен: ") n " = " v)
}
; флаги из любого текста: JSON (Fishstrap/Bloxstrap) или строки "Имя = Значение" / "Имя: Значение"
FFParseAny(s) {
    out := FFParse(s)
    if out.Length
        return out
    Loop Parse, s, "`n", "`r" {
        if RegExMatch(A_LoopField, '^\s*"?((?:DF|SF|F)(?:Flag|Int|String|Log)[A-Za-z0-9_]+)"?\s*[:=]\s*"?([^",]*?)"?\s*,?\s*$', &m) && (m[2] != "")
            out.Push([m[1], FFIsBool(m[2]) ? StrTitle(m[2]) : m[2]])
    }
    return out
}
; добавить пачку и сказать по-человечески, что вышло
FFImportArr(add) {
    nw := 0, ch := 0
    for f in add
        if !(i := FFFind(f[1]))
            nw++
        else if (FF[i][2] !== f[2])
            ch++
    FFMerge(add)
    if !FFSave()
        return
    FFMsg((nw || ch) ? "Добавлено: " nw (ch ? ", изменено: " ch : "") " · " FFAfter()
        : "Эти флаги уже стоят (" add.Length ") — ничего нового")
}
; окно "Вставить флаги", как «Импорт JSON» в Fishstrap: большое поле, Ctrl+V, «Добавить»
FFImportWin() {
    static w := 0
    FFBlur()
    if w
        try w.Destroy()
    w := Gui("+Owner" g.Hwnd " +AlwaysOnTop -MinimizeBox", "Вставить флаги")
    w.BackColor := "141019", w.MarginX := 16, w.MarginY := 14
    w.SetFont("s10 c" TEXT1, "Segoe UI")
    w.AddText("w440", "Вставь сюда флаги (Ctrl+V):`nJSON из Fishstrap/Bloxstrap или строки «Имя = Значение»")
    w.SetFont("s10 c" TEXT1, "Consolas")
    ed := w.AddEdit("w440 r14 -Wrap +Multi -E0x200 Background1F1A2A")
    w.SetFont("s10 cFF8A8D", "Segoe UI")
    st := w.AddText("w440 h20", "")
    w.SetFont("s10 c" TEXT1, "Segoe UI")
    ok := w.AddButton("w212 h32 Default", "Добавить")
    no := w.AddButton("x+16 w212 h32", "Отмена")
    for c in [ok, no]
        DllCall("uxtheme\SetWindowTheme", "Ptr", c.Hwnd, "Str", "DarkMode_Explorer", "Ptr", 0)
    DllCall("uxtheme\SetWindowTheme", "Ptr", ed.Hwnd, "Str", "DarkMode_CFD", "Ptr", 0)
    try if FFParseAny(clip := A_Clipboard).Length  ; в буфере уже флаги - сразу подставить
        ed.Value := clip
    ok.OnEvent("Click", (*) => FFImportGo(w, ed, st))
    no.OnEvent("Click", (*) => w.Destroy())
    w.OnEvent("Escape", (*) => w.Destroy())
    DllCall("dwmapi\DwmSetWindowAttribute", "Ptr", w.Hwnd, "Int", 20, "Int*", 1, "Int", 4)   ; тёмный заголовок
    WinGetPos(&px, &py, &pw, , g)
    w.Show("x" (px + (FULL ? pw // 2 - 240 : 0)) " y" (py + 120))
    ed.Focus()
}
FFImportGo(w, ed, st) {
    add := FFParseAny(ed.Value)
    if !add.Length {
        st.Value := "Не нашёл флагов. Пример:  FFlagDebugSkyGray = True"
        return
    }
    w.Destroy()
    FFImportArr(add)
}
FFPaste() => FFImportWin()
FFCopy() {
    try A_Clipboard := FFJson()
    catch
        return FFMsg("Буфер обмена занят — попробуй ещё раз")
    FFMsg("JSON с флагами скопирован — можно кинуть другу")
}
FFClear() {
    global FF, ffClearT
    if (A_TickCount - ffClearT > 3000) {           ; первый клик - спросить
        ffClearT := A_TickCount
        SetTimer () => Invalidate(), -3100
        return FFMsg("Удалить все флаги? Нажми «Очистить» ещё раз")
    }
    ffClearT := 0, FF := []
    if FFSave()
        FFMsg("Все флаги удалены (старый файл — рядом, .before-pomimakro)")
}
FFSetVia(name) {
    global FF_LOADED, FF_VIA := name
    FFBlur()
    try IniWrite name, INI, "FF", "Via"
    L := FFCur()
    if !L.ok
        return FFMsg(name " не установлен на этом ПК — нажми «Играть», открою, где скачать")
    try FFProto()                                  ; ссылки «Играть» на сайте - туда же
    if (FN_ID != "")                               ; выбранный шрифт - в моды нового лаунчера
        try FnApply()
    try SlSync()                                   ; и курсор
    if (!FileExist(L.json) && FF.Length) {         ; у нового пока нет флагов - переносим текущие
        if FFSave()
            FFMsg("Флаги перенесены в " name " (" FF.Length ")")
        return Invalidate()
    }
    FF_LOADED := false
    FFMsg((name = "pomimakro") ? "PomiTrap — сам лаунчер: качает Roblox, кладёт флаги, «Играть» на сайте — через него"
        : "Флаги — в " name ", «Играть» на сайте — через него")
}
FFSetPlace(j) {
    global FF_PLACE := j
    try IniWrite j, INI, "FF", "Place"
    if (j = 3 && FF_PID = "")
        FFStartEdit("pid", "")
    Invalidate()
}

; ---- запуск ----
FFPlay(rejoin := false, srv := 0) {                ; rejoin - на сервер srv или тот, где был в прошлый раз («Зайти обратно»)
    global ffRestartT, ffRejoinT, ffRejoinJob
    FFBlur()
    job := ""
    if rejoin {
        r := srv ? srv : RbServers(true).last
        if !r
            return FFMsg("За последние 24 часа серверов нет — сначала зайди в игру")
        pid := r.place, job := r.job
    } else {
        pid := ["", FF_BLOX, FF_PID][FF_PLACE]
        if (FF_PLACE = 3 && !RegExMatch(pid, "^\d+$"))
            return (FFStartEdit("pid", FF_PID), FFMsg("Впиши id игры — число из её ссылки"))
    }
    L := FFCur()
    if !L.ok {                                     ; выбран лаунчер, которого нет - открыть, где скачать
        try Run(L.url)
        return FFMsg(FFNm(L.name) " не установлен — открыл страницу скачивания. Поставь и нажми «Играть» ещё раз")
    }
    if ProcessExist("RobloxPlayerBeta.exe") {
        if rejoin {
            if (A_TickCount - ffRejoinT > 4000 || ffRejoinJob != job) {   ; первый клик по этому серверу - предупредить (игра закроется)
                ffRejoinT := A_TickCount, ffRejoinJob := job
                SetTimer () => Invalidate(), -4100
                return FFMsg("Roblox открыт — нажми ещё раз: закрою его и зайду на этот сервер")
            }
        } else if (A_TickCount - ffRestartT > 4000) {     ; первый клик - предупредить
            ffRestartT := A_TickCount
            SetTimer () => Invalidate(), -4100
            return FFMsg("Roblox открыт — флаги возьмёт только после перезапуска. Нажми ещё раз")
        }
        Loop 30 {
            if !ProcessExist("RobloxPlayerBeta.exe")
                break
            ProcessClose "RobloxPlayerBeta.exe"
            Sleep 100
        }
        Sleep 700
    }
    ffRestartT := 0, ffRejoinT := 0, ffRejoinJob := ""
    ; каждая правка уже сохранена сразу; переписывать файл Fishstrap / Bloxstrap тут нельзя - флаги могли поменять в нём самом
    if ((L.name = "pomimakro" || !FileExist(L.json)) && !FFSave())
        return
    uri := pid ? "roblox://experiences/start?placeId=" pid (job != "" ? "&gameInstanceId=" job : "") : ""
    L := FFCur()
    try {
        if (L.exe != "")
            Run('"' L.exe '" -player' (uri ? ' "' uri '"' : ""))
        else {                                     ; pomimakro сам: окно-лаунчер скачает/обновит Roblox и запустит
            StrapStubWrite()
            Run('"' A_AhkPath '" "' StrapStub() '" --strap' (uri ? ' "' uri '"' : ""))
        }
        FFMsg("Запускаю Roblox · флагов: " FF.Length)
    } catch as e
        FFMsg("Не запустилось: " e.Message)
}

; ---- поле ввода (рисуется само, буквы - через UiKey/UiChar) ----
FFStartEdit(key, val) {
    global ffEdit, ffBuf
    if (ffEdit = key)                              ; клик по полю, в котором уже печатают
        return
    if (ffEdit != "")
        FFStore()
    if searchOpen
        CloseSearch()
    ffEdit := key, ffBuf := val
    try WinActivate("ahk_id " g.Hwnd)              ; чтобы буквы шли в поле
    Invalidate()
}
FFStore() {                                        ; набранное - на место
    global ffNewN, ffNewV, ffQ, FF_PID
    k := ffEdit, b := Trim(ffBuf)
    if (k = "n")
        ffNewN := b
    else if (k = "v")
        ffNewV := b
    else if (k = "q")
        ffQ := b
    else if (k = "pid") {
        FF_PID := b
        try IniWrite b, INI, "FF", "PlaceId"
    } else if (SubStr(k, 1, 4) = "val:") {
        name := SubStr(k, 5)
        if ((i := FFFind(name)) && b != "" && FF[i][2] !== b) {
            FF[i][2] := FFIsBool(b) ? StrTitle(b) : b
            if FFSave()
                FFMsg(name " = " FF[i][2])
        }
    }
}
FFBlur(*) {
    global ffEdit
    if (ffEdit = "")
        return
    FFStore()
    ffEdit := ""
    Invalidate()
}
FFEnter() {
    k := ffEdit
    FFBlur()
    if (k = "n")
        FFStartEdit("v", ffNewV)
    else if (k = "v")
        FFAdd()
}
FFKey(vk) {
    global ffEdit, ffBuf, ffQ
    switch vk {
        case 27:                                   ; Esc - бросить, что набрал
            if (ffEdit = "q")
                ffQ := ""
            ffEdit := ""
        case 13, 9: FFEnter()                      ; Enter / Tab
        case 8: ffBuf := GetKeyState("Ctrl") ? "" : SubStr(ffBuf, 1, -1)
        case 46: ffBuf := ""
        default: return                            ; буквы придут как WM_CHAR
    }
    FFLive()
    return 0
}
FFChar(c) {
    global ffBuf
    if (c = 22) {                                  ; Ctrl+V
        clip := ""
        try clip := A_Clipboard
        if (ffEdit != "pid" && SubStr(ffEdit, 1, 4) != "val:" && RegExMatch(clip, "[:=]") && (add := FFParseAny(clip)).Length) {
            FFBlur()                               ; вставили флаги в поле - это импорт
            FFImportArr(add)
            return 0
        }
        clip := Trim(clip, " `t`r`n")
        if (clip = "")                             ; в буфере картинка или пусто
            return 0
        if (ffEdit = "pid") {                      ; можно вставить и ссылку на игру целиком
            if RegExMatch(clip, "i)(?:games/|placeId=)(\d+)", &pm)
                ffBuf := pm[1]
            else if RegExMatch(clip, "^\d+$")
                ffBuf .= clip
        } else
            ffBuf .= StrSplit(clip, "`n", "`r")[1]
    } else if (c >= 32 && c != 127) {
        if (ffEdit = "pid" && (c < 48 || c > 57))
            return 0
        ffBuf .= (ffEdit = "pid") ? Chr(c) : FFLatin(Chr(c))   ; русская раскладка -> латиница по клавишам
    } else
        return 0
    ffBuf := SubStr(ffBuf, 1, (ffEdit = "v" || SubStr(ffEdit, 1, 4) = "val:") ? 4000 : 120)   ; значения бывают длинные
    FFLive()
    return 0
}
; флаги только латиницей: напечатал в русской раскладке ("Ааадфп") - берём те же клавиши ("FFflag")
FFLatin(ch) {
    static ru := "йцукенгшщзхъфывапролджэячсмитьбюё", en := "qwertyuiop[]asdfghjkl;'zxcvbnm,.``"
    if !(i := InStr(ru, StrLower(ch), true))
        return ch
    e := SubStr(en, i, 1)
    return (ch == StrLower(ch)) ? e : StrUpper(e)
}
FFLive() {
    global ffQ
    if (ffEdit = "q")
        ffQ := ffBuf
    Invalidate()
}

FFField(key, x, y, w, h, val, ph, hint) {
    id := "fld_" key, ed := (ffEdit = key), hv := HoverT(id)
    if ed
        Box(x, y, w, h, 9, ARGB("0F0F11", 240), ARGB(ACC_L, 210), 1.2)
    else
        Box(x, y, w, h, 9, ARGB("0F0F11", 190 + 40 * hv), ARGB("FFFFFF", 28 + 40 * hv), 1)
    s := ed ? ffBuf : val
    if (s = "" && !ed)
        Txt(ph, x + 10, y, w - 16, h, ARGB(TEXT3), 11)
    else if ed {
        s := SubStr(s, -200)                       ; больше в поле не влезает, а мерить длинное по букве - тормоза
        tw := TxtW(s "|", 11.5) - TxtW("|", 11.5)
        while (tw > w - 22 && StrLen(s) > 1)       ; длинное - видно конец
            s := SubStr(s, 2), tw := TxtW(s "|", 11.5) - TxtW("|", 11.5)
        if (s = "")
            Txt(ph, x + 12, y, w - 18, h, ARGB(TEXT3, 150), 11)
        else
            Txt(s, x + 8, y, w - 12, h, ARGB(TEXT1), 11.5)
        Box(x + 9 + Max(tw, 0), y + (h - 16) / 2, 1.6, 16, 0.8, ARGB(ACC_L))   ; курсор
    } else
        Txt(s, x + 8, y, w - 12, h, ARGB(TEXT1), 11.5)
    AddHit(x, y, w, h, id, FFStartEdit.Bind(key, (key = "q") ? ffQ : val), hint)
}

; Простые настройки графики - как страница Fast Flags в Fishstrap: у строки свои флаги,
; у каждого варианта - их значения ("" - флага нет). Первый вариант "Авто" убирает флаги строки.
FF_GFX() {
    static g := 0
    if g
        return g
    g := [
        {id: "rend", t: "Рендер", s: "чем рисуется игра", labels: ["Авто", "DirectX 11", "Vulkan", "OpenGL"]
            , keys: ["FFlagDebugGraphicsPreferD3D11", "FFlagDebugGraphicsPreferVulkan", "FFlagDebugGraphicsPreferOpenGL"]
            , vals: [["", "", ""], ["True", "", ""], ["", "True", ""], ["", "", "True"]]},
        {id: "msaa", t: "Сглаживание", s: "выкл — больше FPS", labels: ["Авто", "Выкл", "2x", "4x"]
            , keys: ["FIntDebugForceMSAASamples"], vals: [[""], ["1"], ["2"], ["4"]]},
        {id: "tex", t: "Текстуры", s: "ниже — меньше лагов", labels: ["Авто", "Низкие", "Средние", "Высокие"]
            , keys: ["DFFlagTextureQualityOverrideEnabled", "DFIntTextureQualityOverride"]
            , vals: [["", ""], ["True", "0"], ["True", "2"], ["True", "3"]]}]
    return g
}
FF_TOG() {
    static g := 0
    if g
        return g
    g := [
        {id: "grass", t: "Без травы", s: "трава не рисуется — больше FPS"
            , keys: ["FIntFRMMinGrassDistance", "FIntFRMMaxGrassDistance", "FIntGrassMovementReducedMotionFactor"], on: ["0", "0", "0"]},
        {id: "sky", t: "Серое небо", s: "простое небо вместо картинки", keys: ["FFlagDebugSkyGray"], on: ["True"]},
        {id: "vox", t: "Застывший свет", s: "свет и тени не пересчитываются — меньше лагов", keys: ["DFFlagDebugPauseVoxelizer"], on: ["True"]},
        {id: "fs", t: "Полный экран по Alt+Enter", s: "настоящий полноэкранный режим", keys: ["FFlagHandleAltEnterFullscreenManually"], on: ["False"]}]
    return g
}
FFGet(k) => (i := FFFind(k)) ? FF[i][2] : ""
FFOptCur(o) {                                      ; какой вариант сейчас стоит (0 - флаги заданы вручную иначе)
    for j, vs in o.vals {
        ok := true
        for n, k in o.keys
            if (FFGet(k) != vs[n]) {
                ok := false
                break
            }
        if ok
            return j
    }
    return 0
}
FFPut(keys, vals) {                                ; "" - убрать флаг
    for n, k in keys
        if (vals[n] = "") {
            if (i := FFFind(k))
                FF.RemoveAt(i)
        } else
            FFMerge([[k, vals[n]]])
}
FFAfter() => ProcessExist("RobloxPlayerBeta.exe") ? "перезапусти Roblox, чтобы применилось" : "применится при запуске Roblox"
FFOptSet(o, j) {
    FFBlur()
    FFPut(o.keys, o.vals[j])
    if FFSave()
        FFMsg(o.t ": " o.labels[j] " · " FFAfter())
}
FFTogOn(o) {
    for n, k in o.keys
        if (FFGet(k) != o.on[n])
            return false
    return true
}
FFTogFlip(o) {
    FFBlur()
    on := FFTogOn(o), empty := []
    for k in o.keys
        empty.Push("")
    FFPut(o.keys, on ? empty : o.on)
    if FFSave()
        FFMsg(o.t (on ? " — выкл" : " — вкл") " · " FFAfter())
}
FFToggleEditor() {
    global ffEditorOpen := !ffEditorOpen
    FFBlur()
    Invalidate()
}

; вкладка "Шрифт": свой шрифт на весь текст Roblox (как мод шрифта у Fishstrap; код - у FnApply)
; ---------- вкладка "Главная" (15 дек): запуск Roblox (из «Флагов»); музыку (MusicCard) 15 дек убрали по просьбе ----------
DrawHome(y) {
    x := 14, w := CNT_W
    if FULL {
        y := LaunchCard(x, Section("ЗАПУСК", y), w) + 10
        y := ColTo(2, RejoinBtn(x, y, w))
        y := TodayCard(COLX, y, w) + 10
        y := ColTo(3, FpsCard(COLX, y, w))
        return KvCard(COLX, Section("В ИГРЕ", y), w)
    }
    y := LaunchCard(x, y, w) + 18
    y := TodayCard(x, y, w) + 14                  ; по просьбе: сначала «Сегодня», «Зайти обратно» - в самом низу
    y := FpsCard(x, y, w) + 10                    ; 15 дек: FPS в игре (пинг снаружи не узнать, решили без него)
    y := KvCard(x, y, w) + 10                     ; 16 дек: клава и мышь поверх Roblox (двигать - под стрелочкой)
    return RejoinBtn(x, y, w)                     ; по просьбе «Зайти обратно» снова в самом низу, FPS над ним
}

; FPS в игре: считает PresentMon (FpsTick), цифра обновляется раз в секунду. Зелёная от 60, жёлтая от 30, ниже - красная
FpsCard(x, y, w) {
    F := FPSM, v := (rbRunning && F.pid) ? F.val : -1, h := 52 + 34
    Anchor("fps", y, h)
    col := (v < 0) ? TEXT3 : (v >= 60) ? OK_CLR : (v >= 30) ? WARN_CLR : RED
    GlassCard(x, y, w, h, 14, ARGB(v < 0 ? "FFFFFF" : col, v < 0 ? 30 : 80), 1)
    ox := x + 12, oy := y + 10, d := 32
    Ellipse(ox, oy, d, d, ARGB(v < 0 ? "FFFFFF" : col, v < 0 ? 14 : 45))
    EllipseLine(ox, oy, d, d, ARGB(v < 0 ? "FFFFFF" : col, v < 0 ? 40 : 150), 1)
    Icon(0xEC4A, ox, oy, d, d, ARGB(TEXT1), 12)    ; спидометр
    sub := !rbRunning ? ""
        : (F.err = "noexe") ? "нужен PresentMon — ставится с драйвером AMD"
        : (F.err = "fail") ? "PresentMon не запустился"
        : (v < 0) ? "считаю… (Roblox не свёрнут?)" : "кадров в секунду · сейчас"
    Txt("FPS в игре", x + 56, y + (rbRunning ? 7 : 15), w - 56 - 100, 22, ARGB(TEXT1), 13, 1)
    Txt(sub, x + 56, y + 28, w - 56 - 90, 18, ARGB(v < 0 ? TEXT3 : TEXT2), 10.5)
    uw := TxtW("fps", 11)
    Txt(v < 0 ? "—" : String(v), x + w - 16 - uw - 4 - 80, y, 80, 52, ARGB(v < 0 ? TEXT3 : col), 22, 1, 2)
    Txt("fps", x + w - 16 - uw, y + 20, uw + 4, 20, ARGB(TEXT3), 11)
    AddHit(x, y, w, 52, "fps", 0, "Кадров в секунду в Roblox прямо сейчас · считает PresentMon, пока открыта «Главная»")
    ; 16 дек: нагрузка ПК - процессор и память, чтобы видно было, отчего проседает
    ry := y + 52
    Line(x + 16, ry, x + w - 16, ry, ARGB("FFFFFF", 14))
    hw := (w - 32 - 16) / 2
    for i, it in [["Процессор", PCL.cpu, "pccpu", "Загрузка процессора всего ПК (не только Roblox)"]
        , ["Память", PCL.ram, "pcram", "Сколько оперативной памяти занято на ПК"]] {
        bx := x + 16 + (i - 1) * (hw + 16), pv := it[2]
        pc := (pv < 0) ? TEXT3 : (pv >= 90) ? RED : (pv >= 75) ? WARN_CLR : OK_CLR
        lw := TxtW(it[1], 10.5)
        Txt(it[1], bx, ry, lw + 4, 34, ARGB(TEXT2), 10.5, 0, 0)
        tx := bx + lw + 8, tw := hw - lw - 8 - 38
        Box(tx, ry + 14, tw, 6, 3, ARGB("FFFFFF", 16))
        if (pv > 0)
            Box(tx, ry + 14, Max(6, tw * Min(pv, 100) / 100), 6, 3, ARGB(pc))
        Txt(pv < 0 ? "—" : pv "%", bx + hw - 36, ry, 36, 34, ARGB(pv < 0 ? TEXT3 : TEXT1), 11, 1, 2)
        AddHit(bx, ry, hw, 34, it[3], 0, it[4])
    }
    return y + h
}

; «Зайти обратно» (15 дек): на тот же сервер, где был в последний раз - номер сервера из логов Roblox.
; Справа стрелочка: раскрывает все сервера за последние 24 часа (16 дек; было - с полуночи), клик по строке - зайти на этот сервер.
RejoinBtn(x, y, w) {
    sv := RbServers(), r := sv.last, list := sv.today, n := list.Length
    hv := HoverT("rejoin"), hm := HoverT("rjmore")
    again := ffRejoinT && (A_TickCount - ffRejoinT < 4000)
    lh := 32, h := 52 + (rjOpen ? 8 + Max(n, 1) * lh + 6 : 0)
    Anchor("rejoin", y, h)
    GlassCard(x, y, w, h, 14, ARGB(ACCENT, 70 + 90 * Max(hv, hm)), 1)
    ox := x + 12, oy := y + 10, d := 32
    Ellipse(ox, oy, d, d, ARGB("26262C"))
    EllipseLine(ox, oy, d, d, ARGB("FFFFFF", 40), 1)
    Icon(0xE72C, ox, oy, d, d, ARGB(TEXT1), 12)
    tw := w - 56 - 52
    Txt((again && r && ffRejoinJob = r.job) ? "Нажми ещё раз — перезайду" : "Зайти обратно", x + 56, y + 7, tw, 22, ARGB(TEXT1), 13, 1)
    sub := !r ? "на тот же сервер · сначала зайди в игру" : PlaceNm(r.place) " · сервер с " r.t
    Txt(sub, x + 56, y + 28, tw, 18, ARGB(r ? ACC_L : TEXT3), 10.5)
    AddHit(x, y, w, 52, "rejoin", () => FFPlay(true)
        , "Зайти на тот же сервер, где был в последний раз" (rbRunning ? " · Roblox перезапустится" : ""))
    ; стрелочка справа (+ сколько серверов сегодня)
    cx := x + w - 12 - 30, cy := y + 11
    if n
        Txt(String(n), cx - 30, cy, 26, 30, ARGB(TEXT3), 10.5, 0, 2)
    Ellipse(cx, cy, 30, 30, ARGB("FFFFFF", (rjOpen ? 26 : 12) + 26 * hm))
    EllipseLine(cx, cy, 30, 30, ARGB("FFFFFF", 30 + 40 * hm), 1)
    Icon(rjOpen ? 0xE70E : 0xE70D, cx, cy + 1, 30, 30, ARGB(TEXT1), 10)
    AddHit(cx - 6, y + 4, 44, 44, "rjmore", RjToggle, rjOpen ? "Свернуть" : "Все сервера за 24 часа (старше — убираются сами)")
    if !rjOpen
        return y + h
    ry := y + 52
    Line(x + 16, ry, x + w - 16, ry, ARGB("FFFFFF", 14))
    ry += 8
    if !n {
        Txt("За последние 24 часа серверов нет", x + 16, ry, w - 32, lh, ARGB(TEXT3), 11)
        return y + h
    }
    for i, s in list {
        id := "rjs" i, hv := HoverT(id)
        cur := again && ffRejoinJob = s.job
        Box(x + 8, ry + 1, w - 16, lh - 2, 9, cur ? ARGB("2B2B32") : ARGB("FFFFFF", 6 + 24 * hv))
        Txt(s.t, x + 18, ry, 50, lh, ARGB(TEXT1), 12, 1)
        Txt(cur ? "нажми ещё раз" : PlaceNm(s.place) (s.day != "" ? " · " s.day : "") (i = 1 ? " · последний" : ""), x + 70, ry, w - 170, lh
            , ARGB(cur ? ACC_L : (i = 1) ? ACC_L : TEXT2), 11)
        Txt("#" SubStr(s.job, 1, 8), x + w - 112, ry, 94, lh, ARGB(TEXT3), 10, 0, 2)
        AddHit(x + 8, ry, w - 16, lh, id, FFPlay.Bind(true, s)
            , "Зайти на этот сервер (" PlaceNm(s.place) ", " s.t ")" (rbRunning ? " · Roblox перезапустится" : ""))
        ry += lh
    }
    return y + h
}

RjToggle(*) {
    global rjOpen := !rjOpen
    Invalidate()
}

PlaceNm(p) => (p = FF_BLOX || p = "4442272183" || p = "7449423635" || p = "85211729168715" || p = "79091703265657" || p = "100117331123089") ? "Blox Fruits"
    : (p = FF_PID && p != "") ? "твоя игра" : "игра " p

; сервера из логов Roblox (%LOCALAPPDATA%\Roblox\logs, их пишет любой лаунчер): {last: сервер или 0, today: [сервера за сегодня,
; новые сверху, без повторов]}; сервер - {place, job, t}. Строка: «2026-12-15T16:03:06.639Z,... ! Joining game '<сервер>'
; place <игра> at ...» - время в UTC. Не чаще раза в 10 с; файл перечитывается, только если вырос (кэш по пути и размеру).
RbServers(fresh := false) {
    static res := {last: 0, today: []}, chkT := 0, fc := Map()
    if (!fresh && chkT && A_TickCount - chkT < 10000)
        return res
    chkT := A_TickCount
    lst := ""
    Loop Files EnvGet("LOCALAPPDATA") "\Roblox\logs\*_Player_*.log"
        if !InStr(A_LoopFileName, "CrashHandler")
            lst .= A_LoopFileTimeCreated "`t" A_LoopFileSize "`t" A_LoopFileFullPath "`n"
    lst := Sort(RTrim(lst, "`n"), "R")
    today := A_YYYY A_MM A_DD, off := DateDiff(A_Now, A_NowUTC, "Minutes")
    cut := DateAdd(A_Now, -24, "Hours")             ; 16 дек: сервера старше 24 часов убираются (и из списка, и с кнопки)
    last := 0, out := [], seen := Map(), used := Map()
    for ln in StrSplit(lst, "`n") {
        if (A_Index > 40 || ln = "")
            break
        f := StrSplit(ln, "`t"), p := f[3]
        used[p] := 1
        sz := f[2]
        try sz := FileGetSize(p)                    ; у открытого игрой лога размер в списке папки старый - новый сервер не замечали
        if !(fc.Has(p) && fc[p].size = sz) {        ; новый или выросший лог - прочитать, что добавилось
            old := (fc.Has(p) && fc[p].end <= sz) ? fc[p] : {end: 0, js: []}
            txt := "", js := old.js, end := old.end, okR := false
            try {
                fh := FileOpen(p, "r"), fh.Pos := end
                bf := Buffer(Max(1, sz - end)), n := fh.RawRead(bf), fh.Close()
                while (n > 0 && NumGet(bf, n - 1, "UChar") != 10)   ; последняя строка могла записаться не до конца
                    n--
                if n
                    txt := StrGet(bf, n, "CP0"), end += n
                okR := true
            }
            pos := 1
            while (pos := RegExMatch(txt, "m)^(\d{4})-(\d\d)-(\d\d)T(\d\d):(\d\d):(\d\d)[^\r\n]*! Joining game '([0-9a-fA-F-]{36})' place (\d+)", &m, pos)) {
                loc := DateAdd(m[1] m[2] m[3] m[4] m[5] m[6], off, "Minutes")
                js.InsertAt(1, {place: m[8], job: m[7], loc: loc})   ; новые - вперёд
                pos += m.Len
            }
            fc[p] := {size: okR ? sz : -1, end: end, js: js}
        }
        for j in fc[p].js {
            if (j.loc < cut)                        ; старше суток - не показываем
                continue
            if !last
                last := j
            if !seen.Has(j.job)
                seen[j.job] := 1, out.Push(j)
        }
        if (f[1] < cut)                             ; лог начат раньше, чем сутки назад - дальше только старее
            break
    }
    for p in [fc*]                                  ; удалённые логи - из кэша
        if !used.Has(p)
            fc.Delete(p)
    for j in out
        j.t := FormatTime(j.loc, "HH:mm"), j.day := (SubStr(j.loc, 1, 8) = today) ? "" : "вчера"
    if last
        last := last.Clone(), last.t := ((SubStr(last.loc, 1, 8) = today) ? "" : FormatTime(last.loc, "d MMM") " ") FormatTime(last.loc, "HH:mm")
    res := {last: last, today: out}
    return res
}

; «Сегодня» (15 дек): время в Roblox, нажатия, комбо за день - с полуночи с нуля (TD_*, StatTick)
TodayCard(x, y, w) {
    y := Section("СЕГОДНЯ", y)
    tw := (w - 16) / 3, s := TD_RB
    tm := (s >= 3600) ? [(s // 3600) ":" Format("{:02}", Mod(s // 60, 60)), "ч"] : [s // 60, "мин"]
    Tile(x, y, tw, 78, "В игре", tm[1], tm[2], ACCENT)
    Tile(x + tw + 8, y, tw, 78, "Нажатий", Today("Spam") + Today("Click"), "", PINK)
    Tile(x + 2 * (tw + 8), y, tw, 78, "Комбо", Today("Combo"), "раз", CYAN)
    return WeekCard(x, y + 78 + 8, w)
}

; «Неделя» (16 дек): столбики - время в Roblox за последние 7 дней, сегодня ярче; наведи на столбик - всё за тот день
WeekCard(x, y, w) {
    wk := WeekData(), h := 118, mx := 0, best := 0
    for dd in wk
        if (dd.sec > mx)
            mx := dd.sec, best := dd
    Anchor("week", y, h)
    GlassCard(x, y, w, h, 14, ARGB(ACCENT, 60))
    Txt("Неделя · время в игре", x + 16, y + 8, w - 150, 20, ARGB(TEXT1), 12, 1)
    if best
        Txt("рекорд " WkTime(best.sec) " · " WkDay(best.d, true), x + w - 16 - 170, y + 9, 170, 18, ARGB(TEXT3), 10.5, 0, 2)
    gx := x + 14, gw := w - 28, by := y + 96, bh := 50       ; by - низ столбиков
    cnt := 0, col := 0                            ; только дни, когда играл (сегодня - всегда)
    for i, dd in wk
        cnt += (dd.sec > 0 || i = 7) ? 1 : 0
    cw := gw / cnt
    for i, dd in wk {
        if (dd.sec <= 0 && i != 7)
            continue
        cx := gx + col * cw, col += 1, isT := (i = 7), hv := HoverT("wk" i)
        bw := Min(26, cw - 12), bx := cx + (cw - bw) / 2

        if (dd.sec > 0) {
            hh := Max(6, Round(bh * dd.sec / Max(mx, 1)))
            Box(bx, by - hh, bw, hh, 6, isT ? [ARGB(ACC_HI), ARGB(ACCENT), 1] : MixARGB(ARGB("55555E"), ARGB("7A7A86"), hv))
            Txt(WkTime(dd.sec), cx, by - hh - 16, cw, 14, ARGB(isT ? TEXT1 : TEXT3), 9, isT, 1)
        }
        Txt(isT ? "сегодня" : WkDay(dd.d), cx, by + 2, cw, 16, ARGB(isT ? ACC_L : TEXT3), 9.5, isT, 1)
        tip := WkDay(dd.d, true) ": " (dd.sec ? FmtHours(dd.sec) " в игре" : "в игру не заходил")
        if (dd.press >= 0)
            tip .= " · нажатий " FmtNum(dd.press) " · комбо " FmtNum(dd.combo)
        else if dd.est
            tip .= " (по логам Roblox — нажатия тогда ещё не считались)"
        AddHit(cx, y + 30, cw, h - 30, "wk" i, 0, tip)
    }
    return y + h
}
WkTime(s) => (s >= 3600) ? (s // 3600) ":" Format("{:02}", Mod(s // 60, 60)) : (s // 60) "м"
WkDay(d, full := false) {
    static dn := ["вс", "пн", "вт", "ср", "чт", "пт", "сб"]
    wd := dn[FormatTime(d, "WDay")]
    return full ? wd " " FormatTime(d, "d MMM") : wd
}

; FPS в игре (15 дек): PresentMon пишет каждый кадр Roblox строкой CSV в трубу; FpsRead раз в 250 мс забирает строки,
; FpsTick (из StatTick, раз в секунду) считает кадры за секунду. Запущен, только пока видна «Главная» и открыт Roblox.
; PresentMon - свой PresentMon.exe рядом с PomiTrap или тот, что ставит драйвер AMD; прав админа не надо (свои процессы).
; Сессия ETW - своя (PomiTrapFps), чтобы не мешать оверлею Radeon; при остановке гасится через -terminate_existing.
global FPSM := {pid: 0, hp: 0, rd: 0, buf: "", col: 0, sc: Map(), val: -1, quiet: 0, retry: 0, err: ""}

FpsExe() {
    for p in [A_ScriptDir "\PresentMon.exe", EnvGet("ProgramFiles") "\AMD\CNext\CNext\PresentMon-x64.exe"]
        if FileExist(p)
            return p
    return ""
}

FpsStart() {
    F := FPSM, F.retry := A_TickCount + 15000
    exe := FpsExe()
    if (exe = "") {
        F.err := "noexe"
        return
    }
    sa := Buffer(3 * A_PtrSize, 0)                   ; SECURITY_ATTRIBUTES: ручка записи наследуется PresentMon
    NumPut("UInt", sa.Size, sa, 0), NumPut("Int", 1, sa, 2 * A_PtrSize)
    rd := 0, wr := 0
    if !DllCall("CreatePipe", "Ptr*", &rd, "Ptr*", &wr, "Ptr", sa, "UInt", 0x40000)   ; 256 КБ - чтобы PresentMon не ждал
        return
    DllCall("SetHandleInformation", "Ptr", rd, "UInt", 1, "UInt", 0)
    si := Buffer((A_PtrSize = 8) ? 104 : 68, 0)      ; STARTUPINFOW
    NumPut("UInt", si.Size, si, 0)
    fo := (A_PtrSize = 8) ? 60 : 44
    NumPut("UInt", 0x101, si, fo)                    ; STARTF_USESTDHANDLES | STARTF_USESHOWWINDOW, окно скрыто
    NumPut("Ptr", 0, "Ptr", wr, "Ptr", wr, si, (A_PtrSize = 8) ? 80 : 56)
    pi := Buffer(2 * A_PtrSize + 8, 0)
    cmd := '"' exe '" -process_name "' RB_EXE '" -output_stdout -no_top -no_track_display'
        . ' -session_name PomiTrapFps -stop_existing_session -terminate_on_proc_exit'
    cb := Buffer(StrPut(cmd) * 2), StrPut(cmd, cb)
    ok := DllCall("CreateProcessW", "Ptr", 0, "Ptr", cb, "Ptr", 0, "Ptr", 0, "Int", 1, "UInt", 0x08000000
        , "Ptr", 0, "Ptr", 0, "Ptr", si, "Ptr", pi)
    DllCall("CloseHandle", "Ptr", wr)
    if !ok {
        DllCall("CloseHandle", "Ptr", rd)
        F.err := "fail"
        return
    }
    DllCall("CloseHandle", "Ptr", NumGet(pi, A_PtrSize, "Ptr"))
    F.hp := NumGet(pi, 0, "Ptr"), F.pid := NumGet(pi, 2 * A_PtrSize, "UInt"), F.rd := rd
    F.buf := "", F.col := 0, F.sc := Map(), F.quiet := 0, F.err := ""
    SetTimer FpsRead, 250
}

FpsStop() {
    F := FPSM
    SetTimer FpsRead, 0
    if F.pid {
        if (DllCall("WaitForSingleObject", "Ptr", F.hp, "UInt", 0) != 0)
            try ProcessClose F.pid
        if ((exe := FpsExe()) != "")                 ; убитый PresentMon оставляет сессию ETW - погасить
            try Run '"' exe '" -terminate_existing -session_name PomiTrapFps', , "Hide"
    }
    for h in [F.hp, F.rd]
        if h
            DllCall("CloseHandle", "Ptr", h)
    F.pid := 0, F.hp := 0, F.rd := 0, F.buf := "", F.val := -1, F.sc := Map()
}

; забрать из трубы всё, что PresentMon успел написать: строки кадров - в счётчики по цепочкам кадров (SwapChain)
FpsRead() {
    F := FPSM
    if !F.rd
        return
    Loop 8 {
        av := 0
        if (!DllCall("PeekNamedPipe", "Ptr", F.rd, "Ptr", 0, "UInt", 0, "Ptr", 0, "UInt*", &av, "Ptr", 0) || !av)
            break
        b := Buffer(Min(av, 0x40000)), got := 0
        if (!DllCall("ReadFile", "Ptr", F.rd, "Ptr", b, "UInt", b.Size, "UInt*", &got, "Ptr", 0) || !got)
            break
        F.buf .= StrGet(b, got, "CP0")
    }
    if !(p := InStr(F.buf, "`n", , -1))
        return
    txt := SubStr(F.buf, 1, p - 1), F.buf := SubStr(F.buf, p + 1)
    for ln in StrSplit(txt, "`n", "`r") {
        cs := StrSplit(ln, ",")                      ; не f: в AHK f и F - одна переменная
        if !F.col {                                  ; до заголовка CSV - предупреждения, пропустить
            for i, c in cs
                if (c = "msBetweenPresents")
                    F.col := i
            continue
        }
        if (cs.Length < F.col || !IsNumber(cs[F.col]))
            continue
        a := F.sc.Has(cs[3]) ? F.sc[cs[3]] : (F.sc[cs[3]] := [0, 0.0])
        a[1]++, a[2] += cs[F.col]
    }
}

; раз в секунду: want - нужен ли FPS сейчас; FPSM.val - кадров в секунду или -1 (нет кадров / нет PresentMon)
FpsTick(want) {
    F := FPSM
    if !want {
        if F.pid
            FpsStop()
        return
    }
    if (F.pid && DllCall("WaitForSingleObject", "Ptr", F.hp, "UInt", 0) = 0) {   ; PresentMon закрылся сам
        FpsRead()
        if !F.col
            F.err := "fail"
        FpsStop(), F.retry := A_TickCount + 15000
    }
    if !F.pid {
        if (A_TickCount >= F.retry)
            FpsStart()
        return
    }
    FpsRead()
    best := 0
    for sc, a in F.sc                                ; у Roblox одна цепочка кадров, но если вдруг две - главная
        if (!best || a[1] > best[1])
            best := a
    F.sc := Map()
    if (best && best[2] > 0)
        F.val := Round(best[1] * 1000 / best[2]), F.quiet := 0
    else if (++F.quiet >= 3)                         ; Roblox свёрнут - кадров нет
        F.val := -1
}

DrawFonts(y) {
    x := 14, w := CNT_W
    y := Section("ТЕКСТ В ИГРЕ", y)
    cur := FnCur()
    ch := 72 + 64 + 2
    GlassCard(x, y, w, ch)
    TyanUnder(x, y, w, ch, 37)
    Box(x + 12, y + 12, w - 24, 54, 10, ARGB("000000", 60))
    Txt((cur.cyr ? "Привет " : "") "Hello 123", x + 16, y + 12, w - 32, 54, ARGB("FFFFFF"), 17, 0, 1
        , (cur.path != "") ? "file:" cur.path : "")
    AddHit(x + 12, y + 12, w - 24, 54, "fnprev", 0, "Сейчас стоит: " cur.name)
    ry := y + 72
    Line(x + 16, ry, x + w - 16, ry, ARGB("FFFFFF", 14))
    Txt("Размер букв", x + 16, ry + 6, 150, 20, ARGB(TEXT1), 12.5)

    Seg("fnsize", x + 14, ry + 30, w - 28, 28, ["Мельче", "Обычный", "Крупнее", "Огромный"], FN_SIZE, (j) => FnSetSize(j)
        , "Размер букв выбранного шрифта · подгоняется под родной текст Roblox сам")
    y += ch + 6
    Txt("В игре — после перезапуска Roblox"
        , x + 4, y, w - 8, 18, ARGB(TEXT3), 10.5, 0, 1)
    y += 18 + 18

    items := FnList(), rh := 46
    if FULL {                                      ; своя кнопка - под примером, список - в две колонки
        Btn("fnadd", x, y, w, 36, "Добавить свой шрифт (.ttf / .otf)", () => FnAdd()
            , "Любой шрифт с компьютера — например, Minecraft. Скопируется в папку fonts рядом с PomiTrap", "primary")
        y := ColTo(2, y + 36)
    }
    y := Section("ШРИФТЫ", y), y1 := y, half := FULL ? Ceil(items.Length / 2) : items.Length
    Loop FULL ? 2 : 1 {
    part := A_Index, x := COLX, y := y1
    ch := (part = 1 ? half : items.Length - half) * rh + 4
    GlassCard(x, y, w, ch)
    TyanUnder(x, y, w, ch, 40 + part)
    ry := y + 2
    for i, it in items {
        if ((i > half) != (part = 2))
            continue
        if Vis(ry, rh) {
            hid := "fn:" it.id, hv := HoverT(hid), sel := (it.id = FN_ID)
            if (i > 1 && i != half + 1)
                Line(x + 14, ry, x + w - 14, ry, ARGB("FFFFFF", 12))
            if (sel || hv > 0.01)
                Box(x + 6, ry + 3, w - 12, rh - 6, 9, sel ? ARGB("2B2B32") : ARGB("FFFFFF", 18 * hv))
            sub := it.cyr ? (it.HasOwnProp("my") ? "свой" : "") : "без русских букв"
            Txt(it.name, x + 16, ry, w - (it.cyr ? 130 : 190), rh, ARGB("FFFFFF"), 14, 0, 0, (it.path != "") ? "file:" it.path : "")   ; не налезать на «без русских букв»
            Txt(sub, x + w - 150, ry, 108, rh, ARGB(TEXT3), 10, 0, 2)
            if sel
                Icon(0xE73E, x + w - 40, ry, 26, rh, ARGB("FFFFFF"), 11)
            AddHit(x + 6, ry + 3, w - 12, rh - 6, hid, FnSet.Bind(it.id)
                , it.name (it.cyr ? "" : " · русский текст будет запасным шрифтом"))
        }
        ry += rh
    }
    if (part = 1 && FULL)
        ColTo(3, y + ch)
    }
    if FULL
        return y + ch
    y += ch + 10
    Btn("fnadd", x, y, w, 36, "Добавить свой шрифт (.ttf / .otf)", () => FnAdd()
        , "Любой шрифт с компьютера — например, Minecraft. Скопируется в папку fonts рядом с PomiTrap", "primary")
    return y + 36
}

; --- играть: «Через», «Куда зайти», «Играть» (до 15 дек - вверху «Флагов», теперь на «Главной») ---
LaunchCard(x, y, w) {
    if !FF_LOADED
        FFLoad()
    L := FFCur()
    pc := (FF_PLACE = 3) ? 40 : 0
    ch := 44 + 44 + pc + 4
    GlassCard(x, y, w, ch)
    TyanUnder(x, y, w, ch, 29)
    Anchor("ЗАПУСК ROBLOX", y, ch + 10 + 66)
    ry := y + 2
    av := FFAvail(), names := [], cur := 0
    for i, a in av
        names.Push(FFNm(a.name)), cur := (a.name = L.name) ? i : cur
    Txt("Через", x + 16, ry, 110, 44, ARGB(TEXT1), 12.5)
    Seg("ffvia", x + w - 14 - 210, ry + 8, 210, 28, names, cur, (j) => FFSetVia(av[j].name)
        , "Чем запускать Roblox и где хранить флаги · PomiTrap — сам как лаунчер: качает и обновляет Roblox, «Играть» на сайте тоже через него"
        . (L.ok ? "" : " · " FFNm(L.name) " не установлен на этом ПК"))
    ry += 44
    Line(x + 16, ry, x + w - 16, ry, ARGB("FFFFFF", 14))
    Txt("Куда зайти", x + 16, ry, 110, 44, ARGB(TEXT1), 12.5)
    Seg("ffplace", x + w - 14 - 210, ry + 8, 210, 28, ["Меню", "Blox Fruits", "Свой id"], FF_PLACE, (j) => FFSetPlace(j)
        , "Меню — просто открыть Roblox · Blox Fruits — сразу в игру · Свой id — в любую игру по номеру")
    ry += 44
    if (FF_PLACE = 3) {
        Txt("id игры", x + 16, ry, 100, 32, ARGB(TEXT2), 11.5)
        FFField("pid", x + w - 14 - 210, ry, 210, 32, FF_PID, "число из ссылки на игру"
            , "roblox.com/games/ЭТО_ЧИСЛО/… · клик — вписать")
        ry += 40
    }
    return PlayBig(x, y + ch + 10, w, L)
}

; большая кнопка «Играть» - копия кнопки «Трап включён» (DrawMaster): карточка, светящийся шар, две строки (15 дек)
PlayBig(x, y, w, L) {
    h := 66, hv := HoverT("ffplay")
    restart := ffRestartT && (A_TickCount - ffRestartT < 4000)
    GlassCard(x, y, w, h, 16, ARGB(ACCENT, 150 + 70 * hv), 1.2)
    TyanUnder(x + 80, y, w - 80, h, 41)                ; не на шаре-кнопке
    ox := x + 12, oy := y + 11, d := 44

    Ellipse(ox, oy, d, d, [ARGB(ACC_HI), ARGB(ACCENT), 2])
    EllipseLine(ox, oy, d, d, ARGB(ACC_L, 220), 1.2)

    Icon(0xE768, ox + 1, oy + 1, d, d, ARGB(ON_ACC), 17)
    place := (FF_PLACE = 2) ? "Blox Fruits" : (FF_PLACE = 3) ? "игра " (FF_PID != "" ? FF_PID : "по id") : "меню Roblox"
    Txt(restart ? "Перезапустить Roblox" : "Играть", x + 68, y + (rbRunning ? 8 : 21), w - 80, 24, ARGB(TEXT1), 15.5, 1)
    Txt(rbRunning ? "Roblox уже запущен" : "", x + 68, y + 32, w - 80, 18, ARGB(ACC_L), 11.5)
    AddHit(x, y, w, h, "ffplay", () => FFPlay()
        , "Запустить Roblox с этими настройками" ((L.exe != "") ? " (через " FFNm(L.name) ")" : ""))
    ; 16 дек: статус серверов Roblox - точка справа вверху (клик - страница статуса)
    si := RbStatusInfo(), hs := HoverT("rbstat")
    sw := TxtW(si.txt, 10.5), px := x + w - 14 - sw - 24, py := y + 9
    Box(px, py, sw + 24, 22, 11, ARGB("000000", 40 + 30 * hs))
    if (RBS.code > 100)
        Ellipse(px + 5, py + 4, 14, 14, ARGB(si.col, 60))                  ; ореол, когда что-то не так
    Ellipse(px + 8, py + 7, 8, 8, ARGB(si.col))
    Txt(si.txt, px + 20, py, sw + 4, 22, ARGB(si.col = TEXT3 ? TEXT3 : TEXT1), 10.5)
    AddHit(px, py, sw + 24, 22, "rbstat", () => Run("https://status.roblox.com")
        , "Серверы Roblox по status.roblox.com" (RBS.player != "" ? " · игра: " RbStName(RBS.player) : "")
        . " · проверяется раз в 2 минуты, пока открыта «Главная» · клик — открыть страницу")
    Decor(x, y, w, 41)
    return y + h
}

DrawFlags(y) {
    if !FF_LOADED
        FFLoad()
    x := 14, w := CNT_W

    ; --- графика: как страница Fast Flags в Fishstrap ---
    y := Section("ГРАФИКА", y)
    gfx := FF_GFX(), tg := FF_TOG()
    ch := gfx.Length * 64 + (FULL ? 0 : tg.Length * 52) + 4
    GlassCard(x, y, w, ch)
    TyanUnder(x, y, w, ch, 31)
    ry := y + 2
    for i, o in gfx {
        if (i > 1)
            Line(x + 16, ry, x + w - 16, ry, ARGB("FFFFFF", 14))
        Txt(o.t, x + 16, ry + 6, 150, 20, ARGB(TEXT1), 12.5)

        Seg("ffg_" o.id, x + 14, ry + 30, w - 28, 28, o.labels, FFOptCur(o), FFOptSet.Bind(o), o.t ": " o.s)
        ry += 64
    }
    if FULL {                                      ; переключатели - отдельной карточкой во второй колонке
        y := Section("УБРАТЬ ЛИШНЕЕ", ColTo(2, y + ch)), x := COLX, ch := tg.Length * 52 + 4
        GlassCard(x, y, w, ch)
        ry := y + 2
    }
    for i, o in tg {
        if (i > 1 || !FULL)
            Line(x + 16, ry, x + w - 16, ry, ARGB("FFFFFF", 14))
        Txt(o.t, x + 16, ry + 16, 250, 20, ARGB(TEXT1), 12.5)
        Toggle("ffg_" o.id, x + w - 14 - 40, ry + 15, FFTogOn(o), FFTogFlip.Bind(o), o.t ": " o.s)
        ry += 52
    }
    y += ch + 6
    Txt("В игре — после перезапуска Roblox", x + 4, y, w - 8, 18, ARGB(TEXT3), 10.5, 0, 1)
    y += 18 + 18

    ; --- все флаги списком (для тех, кто знает, что делает) ---
    y := Section("РЕДАКТОР ФЛАГОВ", ColTo(3, y, 18)), x := COLX
    if !FULL {                                     ; на весь экран место есть - редактор всегда открыт
    Btn("ffed", x, y, w, 36, ffEditorOpen ? "Скрыть редактор" : "Свои флаги и вставка  ·  флагов: " FF.Length
        , () => FFToggleEditor(), "Все флаги списком — как «Fast Flag Editor» в Fishstrap")
    y += 36
    if !ffEditorOpen
        return y
    y += 12
    }
    bw := (w - 16) / 3
    Btn("ffpaste", x, y, bw, 34, "Вставить флаги", () => FFPaste(), "Окно, куда вставить флаги: JSON или «Имя = Значение» (как «Импорт JSON» в Fishstrap)", "primary")
    Btn("ffcopy", x + bw + 8, y, bw, 34, "Копировать", () => FFCopy(), "Все флаги — в буфер обмена JSON-ом")
    clr := ffClearT && (A_TickCount - ffClearT < 3000)
    Btn("ffclear", x + 2 * (bw + 8), y, bw, 34, clr ? "Точно?" : "Очистить", () => FFClear(), "Удалить все флаги (спросит ещё раз)", "danger")
    y += 34 + 10
    PartHole(x, y, w, 32)
    FFField("n", x, y, 196, 32, ffNewN, "Новый флаг", "Имя флага · Enter — к значению · Ctrl+V с JSON — вставить пачкой")
    FFField("v", x + 204, y, 92, 32, ffNewV, "Значение", "True, False или число · Enter — добавить")
    Btn("ffadd", x + 304, y, 40, 32, "", () => FFAdd(), "Добавить флаг (Enter)", "primary")
    Icon(0xE710, x + 304, y, 40, 32, ARGB(ON_ACC), 11)
    y += 32 + 10
    if (FF.Length > 6 || ffQ != "") {
        PartHole(x, y, w, 30)
        FFField("q", x, y, w, 30, ffQ, "Поиск флага…", "Найти флаг по части имени · Esc — сбросить")
        y += 30 + 10
    }

    shown := []
    for f in FF
        if (ffQ = "" || InStr(f[1], ffQ))
            shown.Push(f)
    rh := 36, ch := shown.Length ? shown.Length * rh + 4 : 56
    GlassCard(x, y, w, ch)
    if !shown.Length
        Txt(FF.Length ? "Ничего не нашлось" : "Флагов пока нет — добавь выше или «Вставить флаги»", x, y, w, ch, ARGB(TEXT3), 11.5, 0, 1)
    ry := y + 2
    for i, f in shown {
        if Vis(ry, rh) {
            name := f[1], v := f[2]
            if (i > 1)
                Line(x + 14, ry, x + w - 14, ry, ARGB("FFFFFF", 12))
            Txt(name, x + 14, ry, 186, rh, ARGB(TEXT1), 10.5)
            AddHit(x + 8, ry, 192, rh, "ffn:" name, 0, name " = " v)
            if FFIsBool(v)
                Toggle("fft:" name, x + 256, ry + 7, v = "true", FFFlip.Bind(name), name " · клик — True / False")
            else
                FFField("val:" name, x + 200, ry + 4, 96, 28, v, "", name " · клик — изменить, Enter — сохранить")
            did := "ffdel:" name, hv := HoverT(did)
            Box(x + w - 14 - 26, ry + 5, 26, 26, 7, ARGB(RED, 200 * hv))
            Icon(0xE711, x + w - 14 - 26, ry + 5, 26, 26, MixARGB(ARGB(TEXT2), ARGB("FFFFFF"), hv), 9)
            AddHit(x + w - 14 - 26, ry + 5, 26, 26, did, FFDel.Bind(name), "Удалить " name)
        }
        ry += rh
    }
    return y + ch
}

; ---------- времена года ----------
; Оформление: 0 нет, 1 зима, 2 весна, 3 лето, 4 осень, 5 тянки. Main/Season в macros.ini.
; Зима - снег, снежные шапки, колпак; весна - лепестки сакуры, цветочки, венок; лето - тёплые искорки,
; солнышки, соломенная шляпа; осень - падающие листья, листья на карточках, берет;
; тянки - сердечки, блёстки и наклейки-тянки (папка tyans) в случайных местах: на карточках, на фоне
; и падают сверху; кошачьи ушки на аватарке.
; (До этого пятым было "авто" - по месяцу; пользователь попросил вместо него тянок.)
Sea() => SEASON

; частица текущего сезона; top - появляется у края (сверху, а искорки лета - снизу)
; W, H, s - для слоя поверх игры (у него свой размер и сезон); girlPct - сколько из частиц тянки (%)
NewPart(top := false, W := 0, H := 0, s := -1, girlPct := 0) {   ; падающие тянки убраны по просьбе (было 15)
    sx0 := 0, sy0 := 0, sW0 := W
    if !W                                              ; частица панели - на весь холст (на весь экран - весь монитор)
        W := FW, H := FH, sx0 := FX0, sy0 := FY0
    if (s < 0)
        s := partsSea
    p := {ph: Random(0.0, 6.28), sp: Random(0.5, 1.5), rot: Random(0.0, 360.0)}
    p.x := Random(0.0, W), p.y := Random(0.0, H)
    if (s = 1) {                                       ; снежинка: точка или (каждая ~5-я) кристалл с лучами
        p.r := Random(0.7, 2.4), p.v := 9 + p.r * 10, p.sw := Random(3.0, 9.0)
        if (Random(1, 100) <= 22)
            p.cry := true, p.r := Random(2.4, 3.8), p.v := 10 + p.r * 5, p.vr := Random(20.0, 70.0) * (Random(0, 1) ? 1 : -1)
    } else if (s = 2) {                                ; лепесток сакуры
        p.r := Random(2.5, 5.0), p.v := Random(14.0, 30.0), p.sw := Random(6.0, 14.0)
        p.vr := Random(40.0, 120.0) * (Random(0, 1) ? 1 : -1)
        p.c := ["FBCFE8", "F9A8D4", "FFE4F1", "F472B6"][Random(1, 4)]
    } else if (s = 3) {                                ; тёплая искорка - летит вверх и мерцает
        p.r := Random(0.8, 2.2), p.v := -Random(6.0, 16.0), p.sw := Random(4.0, 12.0)
        p.c := ["FFE08A", "FFD166", "FFF3C4"][Random(1, 3)]
    } else if (s = 5) {                                ; сердечко или блёстка
        p.heart := Random(1, 10) <= 7
        p.r := p.heart ? Random(2.6, 4.6) : Random(2.0, 3.6), p.v := p.heart ? Random(10.0, 22.0) : Random(6.0, 12.0)
        p.sw := Random(6.0, 12.0)
        p.c := p.heart ? ["F9A8D4", "F472B6", "E879F9", sW0 ? GACC_L : ACC_L][Random(1, 4)] : ["FFFFFF", "FDE68A", "FBCFE8"][Random(1, 3)]
        if (Random(1, 100) <= girlPct)                 ; маленькая падающая тянка
            p.girl := Random(0, 99), p.r := Random(8.0, 11.0), p.v := Random(12.0, 20.0)
    } else {                                           ; осенний лист
        p.r := Random(4.0, 7.5), p.v := Random(16.0, 32.0), p.sw := Random(10.0, 20.0)
        p.vr := Random(60.0, 160.0) * (Random(0, 1) ? 1 : -1)
        p.c := ["F97316", "EA580C", "DC2626", "EAB308", "B45309"][Random(1, 5)]
    }
    if ((sW0 || s != 5) && !p.HasOwnProp("girl") && Random(1, 100) <= 13)   ; ближний слой: крупнее, быстрее, полупрозрачные - объём
        p.r *= 1.75, p.v *= 1.55, p.sw *= 1.4, p.al := 0.5
    if top
        p.y := (p.v > 0) ? Random(-16.0, -6.0) - (p.HasOwnProp("girl") ? p.r * 2 : 0) : H + Random(4.0, 14.0)
    p.x += sx0, p.y += sy0
    return p
}

global HOLES := [], HOLES_NEW := []
PartHole(x, y, w, h) {
    y1 := inContent ? Max(y - scrollNow, VIEW_Y) : y + hitDY
    y2 := inContent ? Min(y - scrollNow + h, VIEW_Y + ViewH()) : y1 + h
    if (y2 > y1)
        (DG = BASE_G) ? HOLES_NEW.Push([x, y1, w, y2 - y1]) : 0
}
InitParts() {
    global FLAKES := [], partsSea := Sea()
    if partsSea                                        ; на весь экран - больше, но не больше чем в 1,5 раза (каждая частица - заметная доля CPU)
        Loop Round([44, 24, 24, 18, 30][partsSea] * Min(1.5, FW * FH / (UI_W * UI_H)))
            FLAKES.Push(NewPart())
}

StepParts(dt) {
    wd := Wind() * WindK(partsSea) * dt / 1000
    for i, p in FLAKES {
        p.y += p.v * dt / 1000
        p.ph += p.sp * dt / 1000
        p.x += wd * (p.HasOwnProp("al") ? 1.6 : 1)
        if (p.x < FX0 - 24)                            ; снесло ветром за край - заходит с другой стороны
            p.x += FW + 48
        else if (p.x > FX0 + FW + 24)
            p.x -= FW + 48
        if p.HasOwnProp("vr")
            p.rot += p.vr * dt / 1000
        if ((p.v > 0 && p.y > FY0 + FH + 12) || (p.v < 0 && p.y < FY0 - 12))
            FLAKES[i] := NewPart(true)
    }
}

DrawParts() {
    st := 0
    DllCall("gdiplus\GdipSaveGraphics", "Ptr", DG, "UInt*", &st)
    if !FULL {                                         ; на весь экран - по всему монитору, без обрезки
        path := RRPath(1, 1, UI_W - 2, UI_H - 2, 15)
        DllCall("gdiplus\GdipSetClipPath", "Ptr", DG, "Ptr", path, "Int", 0)
        DllCall("gdiplus\GdipDeletePath", "Ptr", path)
    }
    for q in HOLES                                     ; карточки, кнопки, заголовки: сердечки летят позади них
        DllCall("gdiplus\GdipSetClipRect", "Ptr", DG, "Float", q[1], "Float", q[2], "Float", q[3], "Float", q[4], "Int", 4)
    for p in FLAKES
        DrawPart(p, partsSea)
    DllCall("gdiplus\GdipRestoreGraphics", "Ptr", DG, "UInt", st)
}

; одна частица сезона s; ov - на слое поверх игры (тянки - из своих заготовок, без ZK панели)
DrawPart(p, s, ov := false) {
        px := p.x + Sin(p.ph) * p.sw
        al := p.HasOwnProp("al") ? p.al : 1               ; ближний слой - полупрозрачный
        if (s = 1) {
            tw := 0.72 + 0.28 * Sin(p.ph * 2.3)            ; снег чуть мерцает
            if p.HasOwnProp("cry")
                Crystal(px + p.r, p.y + p.r, p.r, p.rot, ARGB("FFFFFF", 225 * al * tw))
            else {
                if (p.r > 1.7)                              ; крупные - с мягким ореолом
                    Ellipse(px - p.r, p.y - p.r, p.r * 4, p.r * 4, ARGB("DDF0FF", 24 * al))
                Ellipse(px, p.y, p.r * 2, p.r * 2, ARGB("FFFFFF", (60 + 90 * Min(p.r, 2.4) / 2.4) * al * tw))
            }
        } else if (s = 2) {
            rs := RotBegin(px, p.y, p.rot, 0.55 + 0.45 * Abs(Cos(p.ph * 1.3)))
            Ellipse(-p.r, -p.r * 0.55, p.r * 2, p.r * 1.1, ARGB(p.c, 215 * al))
            Ellipse(-p.r * 0.7, -p.r * 0.4, p.r * 0.95, p.r * 0.45, ARGB("FFFFFF", 80 * al))   ; блик на лепестке
            RotEnd(rs)
        } else if (s = 3) {
            a := 0.35 + 0.65 * (0.5 + 0.5 * Sin(p.ph * 3))
            Ellipse(px - p.r * 2.2, p.y - p.r * 2.2, p.r * 4.4, p.r * 4.4, ARGB(p.c, 45 * a * al))
            Ellipse(px - p.r, p.y - p.r, p.r * 2, p.r * 2, ARGB(p.c, 230 * a * al))
            if (a > 0.86)                                   ; на пике мерцания - лучики
                Star4(px, p.y, p.r * 3.4, ARGB("FFF8E1", 200 * (a - 0.86) / 0.14 * al))
        } else if (s = 5) {
            if p.HasOwnProp("girl")
                ov ? OvTyan(p.girl, px, p.y, p.r * 2, Sin(p.ph * 1.2) * 25) : Tyan(p.girl, px, p.y, p.r * 2, Sin(p.ph * 1.2) * 25)
            else if p.heart {
                if ov
                    Ellipse(px - p.r * 1.7, p.y - p.r * 1.7, p.r * 3.4, p.r * 3.4, ARGB(p.c, 30 * al))
                rs := RotBegin(px, p.y, Sin(p.ph * 1.4) * 22)
                Heart(0, 0, p.r * (0.92 + 0.08 * Sin(p.ph * 4)), ARGB(p.c, ov ? 225 * al : 255))           ; чуть "бьётся"
                RotEnd(rs)
            } else
                Star4(px, p.y, p.r * (0.6 + 0.4 * Abs(Sin(p.ph * 2.5))), ARGB(p.c, (120 + 120 * Abs(Sin(p.ph * 2.5))) * al))
        } else
            Leaf(px, p.y, p.r, p.rot, p.c, Cos(p.ph * 1.7), al)   ; переворачивается, пока падает
}

; ---------- визуалы в игре: снег / сакура / искорки / листья / тянки поверх окна Roblox ----------
; Своя тема OVL_SEA (не зависит от оформления панели); выбирается на вкладке «Украшения» вместе с темами панели и плашек.
; Отдельное прозрачное окно ровно поверх Roblox: мышь проходит насквозь, фокус не берёт, в игру не лезет
; (как плашки). Видно, только пока активен Roblox; ушёл в другое окно - прячется.
; Рисует свой таймер OvTick (~30 кадров/с); общий DG он сохраняет и возвращает - как Tip,
; а перед каждой частицей ставит свой (если посередине влезет кадр панели).
global OVL := (IniRead(INI, "Main", "GameFx", 1) != "0")   ; вкл/выкл
global OVL_AMT := IniInt("Main", "GameFxAmt", 2)           ; 1 мало, 2 средне, 3 много
if (OVL_AMT < 1 || OVL_AMT > 3)
    OVL_AMT := 2
; своя тема экрана (1 зима, 2 весна, 3 лето, 4 осень, 5 тянки) - по умолчанию как была у панели
global OVL_SEA := IniInt("Main", "GameFxSea", SEASON ? SEASON : 5)
if (OVL_SEA < 1 || OVL_SEA > 5)
    OVL_SEA := 5
global ovG := 0, OV := {dc: 0, w: 0, h: 0, sea: -1, amt: 0, shown: false, last: 0, parts: [], bursts: [], breq: 0
    , hop: 0, flash: 0, ang: 0, lb: false, rb: false, lbT: 0, star: 0, nextStar: 0}
; «Живой экран в игре»: огоньки по краю экрана Roblox, падающие звёзды, искорки от своих кликов (Main/GameLively)
global GLIVELY := (IniRead(INI, "Main", "GameLively", 1) != "0")
ToggleGLively() {
    global GLIVELY := !GLIVELY
    try IniWrite GLIVELY ? 1 : 0, INI, "Main", "GameLively"
    Tip(GLIVELY ? "Живой экран в игре включён" : "Живой экран в игре выключен")
    Invalidate()
}
; «Котик за клавой» (18 дек вернули котика v84-v86 отдельной строкой, Main/GameCat): справа от хотбара, рядом с фигуркой.
; GameCat - наряд: 0 нет котика, 1 тянки (сердечки), 2 зима, 3 весна, 4 осень, 5 лето (как CATV)
global GCAT := IniInt("Main", "GameCat", 0)
if (GCAT < 0 || GCAT > 5)
    GCAT := 0
SetGCat(v) {
    global GCAT := v
    try IniWrite v, INI, "Main", "GameCat"
    SetTimer OvTick, -1
    Invalidate()
}
; «Вспышка при комбо»: сработало комбо - у курсора в игре разлетаются частицы темы (Main/GameBurst)
global GBURST := (IniRead(INI, "Main", "GameBurst", 1) != "0")
; «Живая панель»: бегущий свет по рамке, блики, искорки от кликов (Main/Lively)
global LIVELY := (IniRead(INI, "Main", "Lively", 1) != "0")
global BURSTS := []                                        ; искорки от кликов на панели

ToggleLively() {
    global LIVELY := !LIVELY
    try IniWrite LIVELY ? 1 : 0, INI, "Main", "Lively"
    Tip(LIVELY ? "Живая панель: свет по рамке и блики" : "Живая панель выключена")
    Invalidate()
}
ToggleGAcc() {
    global GACC := !GACC
    try IniWrite GACC ? 1 : 0, INI, "Main", "GameAccent"
    if GACC                                         ; «всё в цвет макро» - свои цвета падающего и следа сбрасываются
        SetFxCol("fall", ""), SetFxCol("trail", "")
    Tip(GACC ? "Визуалы в игре — в цвет макро" : "Визуалы в игре — цвета темы")
    Invalidate()
}
; свой цвет: which - "fall" (что падает, огоньки, вспышки) или "trail" (след за мышкой); "" - как было
SetFxCol(which, c, *) {
    global FX_COL, TR_COL
    if (which = "trail")
        TR_COL := c
    else
        FX_COL := c
    try IniWrite c, INI, "Main", (which = "trail") ? "GameTrailCol" : "GameFxCol"
    Invalidate()
}
; ряд цветов под «Что падает» и «След за мышкой»: как было, готовые, свой
FxColRow(which, x, y, w) {
    cur := (which = "trail") ? TR_COL : FX_COL, d := 20, st := (w - 36 - d) / (SWATCHES.Length + 1), custom := (cur != "")
    Swatch(which "c0", x + 18, y, d, GACC ? UiAcc(ACC_USR) : "8A8A94", cur = "", SetFxCol.Bind(which, ""), GACC ? "Как цвет макро" : "Родные цвета")
    Icon(0xE7A7, x + 18, y, d, d, ARGB(GACC ? ON_ACC : "FFFFFF"), 9)
    for j, c in SWATCHES {
        Swatch(which "c" j, x + 18 + j * st, y, d, c, cur = c, SetFxCol.Bind(which, c), (which = "trail") ? "Цвет следа за мышкой" : "Цвет того, что падает (и огоньков, и вспышек)")
        custom := custom && (cur != c)
    }
    Swatch(which "cc", x + 18 + (SWATCHES.Length + 1) * st, y, d, "", custom, () => PickFxCustom(which), "Свой цвет")
}
ToggleGBurst() {
    global GBURST := !GBURST
    try IniWrite GBURST ? 1 : 0, INI, "Main", "GameBurst"
    Tip(GBURST ? "Вспышка при комбо включена" : "Вспышка при комбо выключена")
    Invalidate()
}

; «След за мышкой» (28 дек, Main/GameTrail): 0 нет, 1 искры, 2 сердечки, 3 лепестки, 4 лента. Работает и без падающих визуалов
global TRAIL := IniInt("Main", "GameTrail", 0)
if (TRAIL < 0 || TRAIL > 4)
    TRAIL := 0
global TRL := {pts: [], x: 0, y: 0, has: false, last: 0}
SetTrail(v) {
    global TRAIL := v
    TRL.pts := [], TRL.has := false
    try IniWrite v, INI, "Main", "GameTrail"
    SetTimer OvTick, -1
    Invalidate()
}
; cx, cy - курсор в единицах слоя; ok - курсор внутри окна игры
OvTrailStep(t, cx, cy, ok) {
    lifeMax := (TRAIL = 4) ? 300 : 800
    while (TRL.pts.Length && t - TRL.pts[1].t0 > lifeMax)
        TRL.pts.RemoveAt(1)
    if !ok {
        TRL.has := false
        return
    }
    dx := cx - TRL.x, dy := cy - TRL.y, dist := Sqrt(dx * dx + dy * dy)
    if (!TRL.has || dist > 420) {                   ; первый кадр или курсор «прыгнул» (игра вернула его в центр)
        if (TRAIL = 4)
            TRL.pts := []
        TRL.x := cx, TRL.y := cy, TRL.has := true
        return
    }
    if (TRAIL = 4) {
        if (dist >= 1.5) {
            TRL.pts.Push({x: cx, y: cy, t0: t})
            TRL.x := cx, TRL.y := cy
        }
        return
    }
    if (dist < 6.5)
        return
    TRL.x := cx, TRL.y := cy
    if (t - TRL.last < 160)                         ; не чаще ~6 штук в секунду: густой след слепил (29 дек)
        return
    TRL.last := t
    q := {x: cx + Random(-2.0, 2.0), y: cy + Random(-2.0, 2.0), t0: t, life: Random(420, 780)
        , vx: Random(-9.0, 9.0), vy: Random(4.0, 20.0), rot: Random(0.0, 360.0), vr: Random(-200.0, 200.0)}
    switch TRAIL {
        case 1: q.r := Random(2.4, 4.6), q.c := ["FFFFFF", "FDE68A", OvCol(OVL_SEA)][Random(1, 3)]
        case 2: q.r := Random(2.6, 4.2), q.c := ["F9A8D4", "F472B6", "E879F9"][Random(1, 3)]
        case 3: q.r := Random(2.8, 4.8), q.c := ["FBCFE8", "F9A8D4", "FFE4F1", "F472B6"][Random(1, 4)]
    }
    TRL.pts.Push(q)
}
OvTrailDraw(t) {
    if (TRAIL = 4) {
        if (TRL.pts.Length < 3)
            return
        col := OvCol(OVL_SEA)
        for L in [[5.0, ARGB(col, 60)], [2.6, ARGB(col, 200)], [1.0, ARGB("FFFFFF", 210)]]
            TrailRibbon(TRL.pts, t, L[1], L[2])
        return
    }
    for q in TRL.pts {
        el := t - q.t0
        if (el >= q.life)
            continue
        kk := el / q.life, ts := el / 1000, a := (1 - kk) ** 1.2, r := q.r * (1 - 0.45 * kk)
        x := q.x + q.vx * ts, y := q.y + q.vy * ts
        switch TRAIL {
            case 1:
                Star4(x, y, r * (0.7 + 0.3 * Abs(Sin(ts * 14 + q.rot))), ARGB(q.c, 240 * a))
            case 2:
                rs := RotBegin(x, y, Sin(ts * 7 + q.rot) * 20)
                Heart(0, 0, r, ARGB(q.c, 230 * a))
                RotEnd(rs)
            case 3:
                rs := RotBegin(x, y, q.rot + q.vr * ts, 0.55 + 0.45 * Abs(Cos(ts * 5)))
                Ellipse(-r, -r * 0.55, r * 2, r * 1.1, ARGB(q.c, 225 * a))
                RotEnd(rs)
        }
    }
}
; лента: один многоугольник, к хвосту сходит на нет (полупрозрачные отрезки давали бы точки на стыках)
TrailRibbon(pts, t, hw, col) {
    n := pts.Length, buf := Buffer(16 * n), br := 0
    for i, p in pts {
        a := pts[Max(1, i - 1)], b := pts[Min(n, i + 1)]
        dx := b.x - a.x, dy := b.y - a.y, len := Max(0.001, Sqrt(dx * dx + dy * dy))
        half := hw * Max(0, 1 - (t - p.t0) / 300) * Min(1, (i - 1) / 3)
        nx := -dy / len * half, ny := dx / len * half
        NumPut("Float", p.x + nx, "Float", p.y + ny, buf, (i - 1) * 8)
        NumPut("Float", p.x - nx, "Float", p.y - ny, buf, (2 * n - i) * 8)
    }
    DllCall("gdiplus\GdipCreateSolidFill", "UInt", col, "Ptr*", &br)
    DllCall("gdiplus\GdipFillPolygon", "Ptr", DG, "Ptr", br, "Ptr", buf, "Int", 2 * n, "Int", 1)   ; 1 - без дыр на петлях
    DllCall("gdiplus\GdipDeleteBrush", "Ptr", br)
}

; ---------- готовые курсоры шифтлока (Оформление → Курсор) ----------
; Был ещё «Прицел» - отдельный слой поверх игры с теми же фигурами; 28 дек убран: выглядел вторым курсором и только путал.
global XH_COLS := ["FFFFFF", "22C55E", "22D3EE", "3B82F6", "A855F7", "F472B6", "EF4444", "FACC15"]
; фигура с центром cx, cy и радиусом r в текущий DG
XhPaint(cx, cy, r, kind, c) {
    dark := ARGB("000000", 170), col := ARGB(c), o := Max(0.8, r * 0.1)
    switch kind {
        case 1:
            q := r * 0.34
            Ellipse(cx - q - o, cy - q - o, 2 * (q + o), 2 * (q + o), dark)
            Ellipse(cx - q, cy - q, 2 * q, 2 * q, col)
        case 2:
            lw := Max(1.4, r * 0.2), g0 := r * 0.34
            for pass in [[dark, lw + 2 * o, o], [col, lw, 0]]
                for d in [[1, 0], [-1, 0], [0, 1], [0, -1]]
                    Line(cx + d[1] * (g0 - pass[3]), cy + d[2] * (g0 - pass[3]), cx + d[1] * (r + pass[3]), cy + d[2] * (r + pass[3]), pass[1], pass[2])
        case 3:
            lw := Max(1.3, r * 0.16), q := r * 0.86, dt := r * 0.15
            EllipseLine(cx - q, cy - q, 2 * q, 2 * q, dark, lw + 2 * o)
            EllipseLine(cx - q, cy - q, 2 * q, 2 * q, col, lw)
            Ellipse(cx - dt - o, cy - dt - o, 2 * (dt + o), 2 * (dt + o), dark)
            Ellipse(cx - dt, cy - dt, 2 * dt, 2 * dt, col)
        case 4:
            Heart(cx, cy, r * 0.82 + o, ARGB("2A0A18"))
            Heart(cx, cy, r * 0.82, col)
            Ellipse(cx - r * 0.55, cy - r * 0.48, r * 0.3, r * 0.24, ARGB("FFFFFF", 170))
        case 5:
            Ellipse(cx - r * 0.95 - o, cy - r * 0.72 - o, r * 1.9 + 2 * o, r * 1.62 + 2 * o, ARGB("4A081C"))
            Ellipse(cx - r * 0.95, cy - r * 0.72, r * 1.9, r * 1.62, [ARGB("FF4264"), ARGB("E2143E"), 1])
            FillPoly([[cx, cy - r * 0.42], [cx - r * 0.62, cy - r * 0.62], [cx - r * 0.26, cy - r * 0.78], [cx - r * 0.2, cy - r * 1.04]
                , [cx + r * 0.04, cy - r * 0.84], [cx + r * 0.3, cy - r * 1.02], [cx + r * 0.3, cy - r * 0.76], [cx + r * 0.62, cy - r * 0.6]], ARGB("6EAA5C"))
            for ex in [-0.38, 0.38]
                Ellipse(cx + r * ex - r * 0.11, cy - r * 0.2, r * 0.22, r * 0.32, ARGB("280410"))
            FillPoly([[cx - r * 0.26, cy + r * 0.2], [cx + r * 0.26, cy + r * 0.2], [cx + r * 0.16, cy + r * 0.44], [cx, cy + r * 0.52], [cx - r * 0.16, cy + r * 0.44]], ARGB("280410"))
    }
}

OvK() => A_ScreenDPI / 96 * 1.7                ; единица частиц на экране игры (крупнее, чем на панели)

OvMake(W, H) {
    OvFree()
    bi := Buffer(40, 0), bits := 0, bmp := 0, gg := 0
    NumPut("UInt", 40, "Int", W, "Int", -H, "UShort", 1, "UShort", 32, bi)
    OV.dc := DllCall("CreateCompatibleDC", "Ptr", 0, "Ptr")
    OV.bm := DllCall("CreateDIBSection", "Ptr", OV.dc, "Ptr", bi, "UInt", 0, "Ptr*", &bits, "Ptr", 0, "UInt", 0, "Ptr")
    OV.old := DllCall("SelectObject", "Ptr", OV.dc, "Ptr", OV.bm, "Ptr")
    DllCall("gdiplus\GdipCreateBitmapFromScan0", "Int", W, "Int", H, "Int", W * 4, "Int", 0xE200B, "Ptr", bits, "Ptr*", &bmp)
    DllCall("gdiplus\GdipGetImageGraphicsContext", "Ptr", bmp, "Ptr*", &gg)
    DllCall("gdiplus\GdipSetSmoothingMode", "Ptr", gg, "Int", 4)
    DllCall("gdiplus\GdipSetPixelOffsetMode", "Ptr", gg, "Int", 4)
    DllCall("gdiplus\GdipSetInterpolationMode", "Ptr", gg, "Int", 6)
    OV.bmp := bmp, OV.g := gg, OV.w := W, OV.h := H
}

OvFree() {
    if !OV.dc
        return
    DllCall("gdiplus\GdipDeleteGraphics", "Ptr", OV.g)
    DllCall("gdiplus\GdipDisposeImage", "Ptr", OV.bmp)
    DllCall("SelectObject", "Ptr", OV.dc, "Ptr", OV.old)
    DllCall("DeleteObject", "Ptr", OV.bm)
    DllCall("DeleteDC", "Ptr", OV.dc)
    OV.dc := 0, OV.w := 0, OV.h := 0
}

OvHide() {
    if (ovG && OV.shown)
        ovG.Hide()
    OV.shown := false, OV.last := 0
}

; частицы на весь экран игры: на панели их 18-44, тут площадь в разы больше
OvInit(s) {
    k := OvK(), W := OV.w / k, H := OV.h / k
    n := Round([60, 34, 44, 18, 36][s] * W * H / (1280 * 720) * [0.5, 1, 1.8][OVL_AMT])
    OV.parts := [], OV.sea := s, OV.amt := OVL_AMT
    Loop Max(6, n)
        OV.parts.Push(OvPart(false, W, H, s))
}
OvPart(top, W, H, s) {
    p := NewPart(top, W, H, s, 0)                    ; тянки с неба не падают (было 22%)
    if p.HasOwnProp("girl")                          ; падающие тянки в игре - покрупнее
        p.r *= 1.7, p.y -= top ? p.r : 0
    return p
}

OvTick() {
    global DG, ovG, OVTINT := false                 ; (если прошлый кадр упал посреди рисования - панель не останется перекрашенной)
    Critical                                        ; кадр панели посреди рисования подменил бы DG - куски фигурки летели на панель
    hw := 0, s := OVL_SEA
    if (!OVL && !MASCOT && !GCAT && !TRAIL) {       ; след, фигурка и котик у хотбара работают и без падающих визуалов
        OvHide(), OvFree()
        SetTimer OvTick, 300
        return
    }
    try hw := WinActive("ahk_exe " RB_EXE)          ; только поверх Roblox (пользователь так попросил)
    if (!hw || DllCall("user32\IsIconic", "Ptr", hw)) {
        OvHide()
        SetTimer OvTick, 300
        return
    }
    x := y := w := h := 0
    try WinGetClientPos(&x, &y, &w, &h, "ahk_id " hw)
    if (w < 200 || h < 150) {
        OvHide()
        SetTimer OvTick, 300
        return
    }
    if !ovG
        ovG := Gui("+AlwaysOnTop -Caption +ToolWindow +E0x08080020 -DPIScale")   ; layered, не активируется, мышь насквозь
    if (OV.w != w || OV.h != h || !OV.dc)
        OvMake(w, h), OV.sea := -1
    if (OV.sea != s || OV.amt != OVL_AMT)
        OvInit(s)
    t := A_TickCount, dt := OV.last ? Min(t - OV.last, 100) : 33
    OV.last := t
    k := OvK(), uw := w / k, uh := h / k            ; (в AHK W и w - одна переменная!)
    wd := Wind() * WindK(s) * dt / 1000
    for i, p in (OVL ? OV.parts : []) {
        p.y += p.v * dt / 1000
        p.ph += p.sp * dt / 1000
        p.x += wd * (p.HasOwnProp("al") ? 1.6 : 1)
        if (p.x < -30)
            p.x += uw + 60
        else if (p.x > uw + 30)
            p.x -= uw + 60
        if p.HasOwnProp("vr")
            p.rot += p.vr * dt / 1000
        if ((p.v > 0 && p.y > uh + 30) || (p.v < 0 && p.y < -30))
            OV.parts[i] := OvPart(true, uw, uh, s)
    }
    if (OV.breq && A_TickCount - OV.breq > 500)     ; комбо было, пока игра была не впереди - не в счёт
        OV.breq := 0
    if OV.breq {                                    ; сработало комбо - вспышка у курсора
        OV.breq := 0, cp := Buffer(8)
        DllCall("GetCursorPos", "Ptr", cp)
        cx := NumGet(cp, 0, "Int") - x, cy := NumGet(cp, 4, "Int") - y
        if (cx < 0 || cy < 0 || cx >= w || cy >= h)  ; курсор вне игры - по центру экрана
            cx := w / 2, cy := h / 2
        if (OVL && GBURST) {
            MakeBurst(OV.bursts, cx / k, cy / k, s, 10, 1.0)   ; (до v55 было 14 / 1.25 - попросили слабее)
            OV.flash := t                           ; и края экрана мягко вспыхивают
        }
        OV.hop := t                                 ; фигурка у хотбара подпрыгивает
    }
    if (OVL && GLIVELY)
        OvLivelyStep(t, dt, x, y, w, h, k, uw, uh, s)
    if TRAIL {
        cp := Buffer(8, 0)
        DllCall("GetCursorPos", "Ptr", cp)
        cx := NumGet(cp, 0, "Int") - x, cy := NumGet(cp, 4, "Int") - y
        OvTrailStep(t, cx / k, cy / k, cx >= 0 && cy >= 0 && cx < w && cy < h)
    }
    sv := DG
    OVTINT := FxTint(FX_COL)                        ; частицы, огоньки, вспышки - в цвет макро (фигурка - своими цветами)
    DllCall("gdiplus\GdipGraphicsClear", "Ptr", OV.g, "UInt", 0)
    DllCall("gdiplus\GdipResetWorldTransform", "Ptr", OV.g)
    DllCall("gdiplus\GdipScaleWorldTransform", "Ptr", OV.g, "Float", k, "Float", k, "Int", 0)
    for p in (OVL ? OV.parts : []) {
        DG := OV.g
        DrawPart(p, s, true)
    }
    if (MASCOT || GCAT) {                           ; фигурка и котик справа от хотбара (у «Summon Sea Beast» в Blox Fruits)
        DG := OV.g, OVTINT := false
        if MASCOT
            OvMascot(t, w, h)
        if GCAT
            OvCat(t, w, h)
        OVTINT := FxTint(FX_COL)
        DllCall("gdiplus\GdipResetWorldTransform", "Ptr", OV.g)
        DllCall("gdiplus\GdipScaleWorldTransform", "Ptr", OV.g, "Float", k, "Float", k, "Int", 0)
    }
    if (OV.flash && t - OV.flash < 520) {
        DG := OV.g
        OvEdgeFlash(t - OV.flash, uw, uh, s)
    }
    if (OVL && GLIVELY) {
        DG := OV.g
        OvLivelyDraw(t, uw, uh, s)
    }
    if OV.bursts.Length {
        DG := OV.g
        DrawBursts(OV.bursts)
    }
    if (TRAIL && TRL.pts.Length) {
        DG := OV.g, OVTINT := FxTint(TR_COL)
        OvTrailDraw(t)
    }
    DG := sv, OVTINT := false
    pt := Buffer(8), sz := Buffer(8), src := Buffer(8, 0), bl := Buffer(4)
    NumPut("Int", x, "Int", y, pt), NumPut("Int", w, "Int", h, sz)
    NumPut("UChar", 0, "UChar", 0, "UChar", 255, "UChar", 1, bl)
    DllCall("UpdateLayeredWindow", "Ptr", ovG.Hwnd, "Ptr", 0, "Ptr", pt, "Ptr", sz, "Ptr", OV.dc, "Ptr", src, "UInt", 0, "Ptr", bl, "UInt", 2)
    if !OV.shown {
        ovG.Show("NA")
        OV.shown := true
    }
    SetTimer OvTick, (OV.bursts.Length || IsObject(OV.star) || TRL.pts.Length) ? 10 : 20  ; через тик = 32 кадра/с (было 33 -> на деле 47 мс, 21 к/с); ~1 мс на кадр; вспышка и звезда - 64
}

; ---------- «Живой экран в игре» (Украшения → В игре): огоньки по краю, падающие звёзды, искорки от кликов ----------
OvCol(s) => ["CFE8FF", "F9A8D4", "FFD166", "FB923C", "F472B6"][s]   ; цвет темы в игре

OvLivelyStep(t, dt, x, y, w, h, k, uw, uh, s) {
    ; огоньки по краю: идут сами, а пока идёт спам или автоклик - быстрее
    OV.ang := Mod(OV.ang + dt * 360 / 9000 * ((spamming || clicking) ? 2.6 : 1), 360)
    ; (v52-v62 тут были искорки от своих кликов ЛКМ/ПКМ; с v63 у кликов эффектов нет - попросили убрать)
    ; падающая звезда раз в 10-25 с
    if (!OV.nextStar)
        OV.nextStar := t + Random(4000, 10000)
    if (!IsObject(OV.star) && t >= OV.nextStar) {
        dir := Random(0, 1) ? 1 : -1, an := Random(18.0, 34.0) * 0.0174533
        OV.star := {t0: t, life: Random(1000, 1400), x: uw * (dir > 0 ? Random(0.08, 0.5) : Random(0.5, 0.92))
            , y: uh * Random(0.03, 0.25), dx: Cos(an) * dir, dy: Sin(an), len: uw * Random(0.22, 0.36)}
        OV.nextStar := t + Random(10000, 25000)
    }
    if (IsObject(OV.star) && t - OV.star.t0 >= OV.star.life)
        OV.star := 0
}

OvLivelyDraw(t, uw, uh, s) {
    col := OvCol(s)
    ; бегущие огоньки по краю экрана (как по рамке панели)
    path := RRPath(1, 1, uw - 2, uh - 2, 0)
    for L in [[ARGB(col, 105), 0.08, 6], [ARGB(col, 245), 0.045, 1.6]] {
        br := BandBrush(0, 0, uw, uh, L[1], OV.ang, 0.5, L[2]), pen := 0
        DllCall("gdiplus\GdipCreatePen2", "Ptr", br, "Float", L[3], "Int", 0, "Ptr*", &pen)
        DllCall("gdiplus\GdipDrawPath", "Ptr", DG, "Ptr", pen, "Ptr", path)
        DllCall("gdiplus\GdipDeletePen", "Ptr", pen)
        DllCall("gdiplus\GdipDeleteBrush", "Ptr", br)
    }
    DllCall("gdiplus\GdipDeletePath", "Ptr", path)
    ; падающая звезда: голова-блёстка и тающий хвост
    if IsObject(st := OV.star) {
        kk := (t - st.t0) / st.life, e := 1 - (1 - kk) ** 2
        a := (kk < 0.12) ? kk / 0.12 : (kk > 0.75) ? (1 - kk) / 0.25 : 1
        hx := st.x + st.dx * st.len * e, hy := st.y + st.dy * st.len * e
        tl := Min(st.len * e, 70)
        Loop 7 {                                    ; хвост: отрезки всё прозрачнее и тоньше
            f0 := (A_Index - 1) / 7, f1 := A_Index / 7
            Line(hx - st.dx * tl * f0, hy - st.dy * tl * f0, hx - st.dx * tl * f1, hy - st.dy * tl * f1
                , ARGB(col, 200 * a * (1 - f0) ** 1.3), 2.2 * (1 - f0) + 0.4)
        }
        Ellipse(hx - 6, hy - 6, 12, 12, ARGB(col, 60 * a))
        Star4(hx, hy, 5.5, ARGB("FFFFFF", 240 * a))
    }
}

; ---------- фигурка в игре (Украшения → В игре → «Фигурка»): справа от хотбара, у «Summon Sea Beast» в Blox Fruits ----------
; 0 нет, 1 тянка, 2 снеговик, 3 сакура, 4 тыква (Main/GameMascot). Стоит на нижнем краю окна игры,
; чуть покачивается и "дышит", при комбо подпрыгивает. Рисуется в своих единицах: ноги в (0, 0), рост ~100.
global MASCOT := IniInt("Main", "GameMascot", 0)
if (MASCOT < 0 || MASCOT > 5)                       ; 5 - пломбир (с v57)
    MASCOT := 0
SetMascot(v) {
    global MASCOT := v
    try IniWrite v, INI, "Main", "GameMascot"
    SetTimer OvTick, -1
    Invalidate()
}

OvMascot(t, w, h) {
    mh := Min(170, Max(90, h * 0.1))                 ; рост в пикселях (не H: в AHK H и h - одна переменная!)
    S := mh / 100
    ; хотбар Blox Fruits - по центру снизу, «Summon Sea Beast» - 7-й слот (кончается ~w/2+225);
    ; справа - панель скиллов (~210 пикс.): встаём между ними
    ; +43 пикс. на 1440p (~10 мм на мониторе 60 см) - с v58 отодвинута от хотбара, как попросили
    cx := Min(w / 2 + 225 + 75 + 43 * h / 1440, w - 210 - 50 * S)
    cx := Max(cx, w / 2 + 60)
    ; v73: гуляет на ±20 мм от своего места (43 пикс. на 1440p ~ 10 мм): постоит 2,5-6 с, идёт к новой точке
    static pos := 0, tgt := 0, wait := 0, lastT := 0, stepPh := 0
    R := 86 * h / 1440
    dt := (lastT && t > lastT) ? Min(100, t - lastT) : 0, lastT := t
    if (Abs(tgt) > R)                                 ; сменилось разрешение - не уходим дальше 20 мм
        tgt := Max(-R, Min(R, tgt)), pos := Max(-R, Min(R, pos))
    if (MASCOT != 1)                                  ; ходит только тянка: v75 сакура качается, v76 пломбир тает, v77 у снеговика падает морковка, тыква улыбается
        pos := 0, tgt := 0
    d := tgt - pos, walk := 0
    if (Abs(d) > 0.5) {
        mv := Min(Abs(d), R / 1300 * dt)              ; 20 мм примерно за 1,3 с
        pos += (d > 0 ? 1 : -1) * mv, walk := d > 0 ? 1 : -1
        stepPh += dt / 1000 * 2 * 3.14159 * 1.8       ; ~3,6 шага в секунду (за цикл - левой и правой)
        wait := t + Random(2500, 6000)
    } else if (t >= wait) {
        Loop 5                                        ; новая точка - не слишком близко к текущей
            if (Abs((tgt := Random(-1.0, 1.0) * R) - pos) > R * 0.35)
                break
    }
    if !walk
        stepPh := 0
    x := Max(w / 2 + 225 + 20, Min(cx + pos, w - 210 - 30 * S))   ; на хотбар и панель скиллов не заходит
    ; (v66-v69 рядом стояла мелкая копия в других цветах - MascotFig(t + 2300, t, x, h, S * 0.56, 90) с MINI := true;
    ;  с v70 убрана, попросили; цвета MINI в фигурках оставлены, но не используются)
    MascotFig(t, t, x, h, S, 0, walk, stepPh)
}

; одна фигурка: t - время анимации (у мелкой сдвинуто), rt - настоящее (прыжок при комбо), ноги в (cx, base)
MascotFig(t, rt, cx, base, S, hopDelay, walk := 0, stepPh := 0) {
    global MW := walk, MSP := stepPh                  ; походка - для ног/рук в самих фигурках (v74)
    hop := 0
    if (OV.hop && (el := rt - OV.hop - hopDelay) >= 0 && el < 450)
        hop := Sin(3.14159 * el / 450) * 14
    ; v72 «чуть анимировать»: раз в ~6,5 с сама подпрыгивает - присела, прыжок, пружинка при приземлении
    q := 0, ip := Mod(t + 2600, 6500), lean := 0
    if walk                                                        ; идёт: подскакивает на каждом шаге, наклон вперёд
        hop := Max(hop, Abs(Sin(stepPh)) * (MASCOT = 1 ? 3 : 4.5)), q := -0.03 * Cos(2 * stepPh)
            , lean := walk * (MASCOT = 1 ? 4 : 3) + Sin(stepPh) * (MASCOT = 1 ? 3 : 9)   ; без ног - вразвалочку
    else if (MASCOT = 3)                                           ; сакура сама не прыгает - качается на ветру
        lean := Sin(t / 1100) * 2.5 + Sin(t / 430) * 0.8
    else if (MASCOT = 2)                                           ; снеговик сам не прыгает - у него морковка падает
        lean := 0
    else if (MASCOT = 5)                                           ; пломбир не прыгает и не качается - просто тает
        lean := -Sin(t / 1700) * 3.2 - Sin(t / 730) * 0.8
    else if (ip < 140)
        q := Sin(3.14159 * ip / 140) * 0.07                       ; присела перед прыжком
    else if (ip < 600)
        hop := Max(hop, Sin(3.14159 * (ip - 140) / 460) * 9), q := -0.04 * Sin(3.14159 * (ip - 140) / 460)   ; в воздухе вытянулась
    else if (ip < 820)
        q := Sin(3.14159 * (ip - 600) / 220) * 0.06 * (1 - (ip - 600) / 440)   ; пружинит при приземлении
    DllCall("gdiplus\GdipResetWorldTransform", "Ptr", DG)
    DllCall("gdiplus\GdipTranslateWorldTransform", "Ptr", DG, "Float", cx, "Float", base - 4, "Int", 0)
    DllCall("gdiplus\GdipScaleWorldTransform", "Ptr", DG, "Float", S, "Float", S, "Int", 0)
    Ellipse(-26 + hop * 0.4, -4, 52 - hop * 0.8, 8, ARGB("000000", 70 - hop * 2))   ; тень
    breathe := (MASCOT = 5) ? 1 - q : 1 + 0.025 * Sin(t / 520) - q      ; пломбир не «дышит»
    st := 0
    DllCall("gdiplus\GdipSaveGraphics", "Ptr", DG, "UInt*", &st)
    DllCall("gdiplus\GdipTranslateWorldTransform", "Ptr", DG, "Float", 0, "Float", -hop, "Int", 0)
    DllCall("gdiplus\GdipRotateWorldTransform", "Ptr", DG, "Float", Sin(t / 1700) * 3.2 + Sin(t / 730) * 0.8 + lean, "Int", 0)
    DllCall("gdiplus\GdipScaleWorldTransform", "Ptr", DG, "Float", 2 - breathe, "Float", breathe, "Int", 0)
    switch MASCOT {
        case 1: MascotGirl(t)                       ; (до v57 тут была круглая наклейка из tyans - попросили стоячую)
        case 2: MascotSnowman(t)
        case 3: MascotSakura(t)
        case 4: MascotPumpkin(t)
        case 5: MascotIceCream(t)
    }
    DllCall("gdiplus\GdipRestoreGraphics", "Ptr", DG, "UInt", st)
    switch MASCOT {                                  ; что вокруг (не качается вместе с фигуркой)
        case 1:                                      ; сердечки поднимаются над ушком (раньше - от щеки, налезали на бантик)
            Loop 3 {
                ph := Mod(t / 2600 + A_Index / 3, 1), a := Sin(ph * 3.14159)
                Heart(24 + A_Index * 4 + Sin(t / 500 + A_Index) * 4, -106 - ph * 44, 3.2 + A_Index * 0.4
                    , ARGB(["F472B6", "F9A8D4", "E879F9"][A_Index], 220 * a))
            }
        case 5:                                      ; холодные искорки
            Loop 4 {
                ph := Mod(t / (2400 + A_Index * 450) + A_Index * 0.27, 1), a := Sin(ph * 3.14159)
                Star4(Sin(A_Index * 4.7) * 26 + Sin(t / 650 + A_Index) * 4, -50 - ph * 45, 2.2 + Mod(A_Index, 2)
                    , ARGB(["FFFFFF", "DDF0FF"][Mod(A_Index, 2) + 1], 230 * a))
            }
        case 2:                                      ; снежок вокруг
            Loop 7 {
                ph := Mod(t / (2600 + A_Index * 350) + A_Index * 0.37, 1), a := Sin(ph * 3.14159)
                Ellipse(Sin(A_Index * 12.3) * 38 + Sin(t / 800 + A_Index) * 4 - 1.3, -125 + ph * 125, 2.6, 2.6, ARGB("FFFFFF", 230 * a))
            }
        case 3:                                      ; лепестки падают с кроны
            Loop 6 {
                ph := Mod(t / (3000 + A_Index * 420) + A_Index * 0.29, 1), a := Sin(ph * 3.14159)
                px := Sin(A_Index * 7.1) * 28 + ph * 22 + Sin(t / 600 + A_Index) * 5, py := -80 + ph * 80
                rs := RotBegin(px, py, t / 6 + A_Index * 60, 0.5 + 0.5 * Abs(Cos(t / 400 + A_Index)))
                Ellipse(-2.6, -1.5, 5.2, 3, ARGB(["FBCFE8", "F9A8D4", "F472B6"][Mod(A_Index, 3) + 1], 230 * a))
                RotEnd(rs)
            }
        case 4:                                      ; светлячки-искорки над тыквой
            Loop 4 {
                ph := Mod(t / (2200 + A_Index * 500) + A_Index * 0.31, 1), a := Sin(ph * 3.14159)
                Star4(Sin(A_Index * 5.3) * 26 + Sin(t / 700 + A_Index) * 6, -40 - ph * 50, 2.4, ARGB("FFD166", 220 * a))
            }
    }
}

; глаза закрыты: сами раз в period мс на dur мс (v64-v68 ещё моргали на клики мыши/клавиатуру - с v69 убрано, попросили)
MascotBlink(t, period, dur) => Mod(t, period) < dur
global MINI := false                                ; сейчас рисуется мелкая копия фигурки (свои цвета)
global MW := 0, MSP := 0                            ; фигурка идёт: направление (-1/1, 0 - стоит) и фаза шага

; хук клавиатуры (был у котика v83-v86, с 16 дек котика нет - фигурки снова старые и на ввод не реагируют):
; нужен «Клаве и мыши на экране» - короткий тап между кадрами тоже мигает.
; Нажатия, которые шлёт сам PomiTrap (спам, комбо), не считаются - InputHook с I (SendLevel 0 игнорируется).
global CATIN := {kn: 0, kt: -99999, mt: -99999, mb: 1, ml: false, mr: false, dl: 0, dr: 0, last: 0, held: Map()}
CatHookStart() {
    static ih := 0
    if ih
        return
    ih := InputHook("V I L0")                          ; V - клавиши идут дальше как обычно, L0 - текст не копим
    ih.KeyOpt("{All}", "N")
    ih.OnKeyDown := CatKeyDown
    ih.OnKeyUp := CatKeyUp
    ih.Start()
}
CatKeyDown(ih, vk, sc) {
    tk := A_TickCount, c := CATIN
    rep := c.held.Has(sc) && tk - c.held[sc] < 600      ; автоповтор (держит клавишу) - лапа просто остаётся на клаве
    c.held[sc] := tk
    if !rep
        c.kn += 1, c.kt := tk                           ; новый хлопок - по другой клавише
    KV.kt[sc] := tk                                     ; «Клава и мышь на экране»: короткий тап между кадрами тоже мигнёт
}
CatKeyUp(ih, vk, sc) {
    if CATIN.held.Has(sc)
        CATIN.held.Delete(sc)
}

; ---------- «Котик за клавой» (Оформление → В игре, Main/GameCat) ----------
; 18 дек вернули плоского котика v84-v86 (код из macros.ahk.bak-before-oldmascots) - отдельно от «Фигурки в игре».
; Лежит за столом, на столе клава и мышка. Жмёшь клавишу - левая лапа хлопает по клаве, кликаешь - правая по мышке;
; сам кроме моргания и дыхания не двигается, при комбо подпрыгивает. Наряд - выбран в строке котика (GCAT -> CATV):
; 1 тянки/выключено (просто белый), 2 зима (шапка, шарф), 3 весна (венок сакуры), 4 осень (шляпа ведьмы), 5 лето (шляпа, очки).
; Рисуется в своих единицах: низ в (0, 0), вверх - минус, рост ~100.
global CATV := 1
OvCat(t, w, h) {
    global CATV := Max(1, Min(5, GCAT))              ; наряд - выбран в строке «Котик за клавой»
    mh := Min(170, Max(90, h * 0.1))                 ; рост как у фигурки (не H: в AHK H и h - одна переменная!)
    S := mh / 100
    hi := w - 210 - 55 * S                           ; справа - панель скиллов
    cx := Min(w / 2 + 225 + 75 + 43 * h / 1440, hi)
    if MASCOT                                        ; фигурка тоже стоит - котик правее (тянка гуляет на ±20 мм)
        cx := Min(cx + 86 * h / 1440 + 40 * S + 55 * S, hi)
    cx := Max(cx, w / 2 + 225 + 55 * S)              ; стол с клавой и мышкой - на хотбар не заходит
    CatPoll(t)                                       ; твои клики ЛКМ/ПКМ
    CatFig(t, cx, h, S)
}

CatFig(t, cx, base, S) {
    hop := 0
    if (OV.hop && (el := t - OV.hop) >= 0 && el < 450)
        hop := Sin(3.14159 * el / 450) * 12
    cs := CatState(t)
    DllCall("gdiplus\GdipResetWorldTransform", "Ptr", DG)
    DllCall("gdiplus\GdipTranslateWorldTransform", "Ptr", DG, "Float", cx, "Float", base - 2, "Int", 0)
    DllCall("gdiplus\GdipScaleWorldTransform", "Ptr", DG, "Float", S, "Float", S, "Int", 0)
    switch CATV {                                    ; что вокруг - по вайбу (за котиком, не по мордочке)
        case 1:                                      ; сердечки над ушком
            Loop 3 {
                ph := Mod(t / 2600 + A_Index / 3, 1), a := Sin(ph * 3.14159)
                Heart(28 + A_Index * 4 + Sin(t / 500 + A_Index) * 4, -96 - ph * 44, 3.2 + A_Index * 0.4
                    , ARGB(["F472B6", "F9A8D4", "E879F9"][A_Index], 220 * a))
            }
        case 2:                                      ; снежок
            Loop 7 {
                ph := Mod(t / (2600 + A_Index * 350) + A_Index * 0.37, 1), a := Sin(ph * 3.14159)
                Ellipse(Sin(A_Index * 12.3) * 46 + Sin(t / 800 + A_Index) * 4 - 1.3, -125 + ph * 95, 2.6, 2.6, ARGB("FFFFFF", 230 * a))
            }
        case 3:                                      ; лепестки сакуры
            Loop 6 {
                ph := Mod(t / (3000 + A_Index * 420) + A_Index * 0.29, 1), a := Sin(ph * 3.14159)
                px := Sin(A_Index * 7.1) * 36 + ph * 22 + Sin(t / 600 + A_Index) * 5, py := -115 + ph * 85
                rs := RotBegin(px, py, t / 6 + A_Index * 60, 0.5 + 0.5 * Abs(Cos(t / 400 + A_Index)))
                Ellipse(-2.6, -1.5, 5.2, 3, ARGB(["FBCFE8", "F9A8D4", "F472B6"][Mod(A_Index, 3) + 1], 230 * a))
                RotEnd(rs)
            }
        case 4:                                      ; осенние листья
            Loop 5 {
                ph := Mod(t / (3400 + A_Index * 460) + A_Index * 0.23, 1), a := Sin(ph * 3.14159)
                Leaf(Sin(A_Index * 5.9) * 40 + Sin(t / 700 + A_Index) * 7, -120 + ph * 90, 3.4
                    , t / 9 + A_Index * 70, ["F97316", "EA580C", "FBBF24", "DC2626", "D97706"][A_Index], 0.5 + 0.5 * Abs(Cos(t / 500 + A_Index)), a)
            }
        case 5:                                      ; солнечные блёстки
            Loop 5 {
                ph := Mod(t / (2200 + A_Index * 500) + A_Index * 0.31, 1), a := Sin(ph * 3.14159)
                Star4(Sin(A_Index * 5.3) * 42 + Sin(t / 700 + A_Index) * 5, -60 - ph * 55, 2.2 + Mod(A_Index, 2) * 0.8
                    , ARGB(["FDE047", "FFFFFF", "FBBF24"][Mod(A_Index, 3) + 1], 230 * a))
            }
    }
    br := 1 + 0.015 * Sin(t / 520)                                    ; «дышит»
    gs := CatXf(t, hop - Max(cs.dl, cs.dr) * 1.5, br)                 ; хлопнул - чуть подался вперёд
    CatBody(t, 1, cs)
    DllCall("gdiplus\GdipRestoreGraphics", "Ptr", DG, "UInt", gs)
    CatDesk(t, cs)
    gs := CatXf(t, hop, br)
    CatBody(t, 2, cs)
    DllCall("gdiplus\GdipRestoreGraphics", "Ptr", DG, "UInt", gs)
}

; сдвиг котика: прыжок при комбо, дышит (вокруг низа); сам не качается
CatXf(t, hop, br) {
    gs := 0
    DllCall("gdiplus\GdipSaveGraphics", "Ptr", DG, "UInt*", &gs)
    DllCall("gdiplus\GdipTranslateWorldTransform", "Ptr", DG, "Float", 0, "Float", -hop, "Int", 0)
    DllCall("gdiplus\GdipScaleWorldTransform", "Ptr", DG, "Float", 2 - br, "Float", br, "Int", 0)
    return gs
}

; цвет подсветки клавы и мышки по вайбу
CatGlow() => ["C084FC", "7DD3FC", "F9A8D4", "FB923C", "FBBF24"][Max(1, Min(5, CATV))]

; плоский стиль: заливка и тёмная обводка
global CAT_OL := 0xFF2B2238
FlatEll(x, y, w, h, fill, lw := 2.2) {
    Ellipse(x, y, w, h, fill)
    EllipseLine(x, y, w, h, CAT_OL, lw)
}
FlatBox(x, y, w, h, r, fill, lw := 2.2) => Box(x, y, w, h, r, fill, CAT_OL, lw)
FlatPoly(pts, fill, lw := 2.2, smooth := false) {
    if fill {
        if smooth
            FillCurve(pts, fill)
        else
            FillPoly(pts, fill)
    }
    buf := Buffer(8 * pts.Length), pen := 0
    for i, pt in pts
        NumPut("Float", pt[1], "Float", pt[2], buf, (i - 1) * 8)
    DllCall("gdiplus\GdipCreatePen1", "UInt", CAT_OL, "Float", lw, "Int", 0, "Ptr*", &pen)
    DllCall("gdiplus\GdipSetPenLineJoin", "Ptr", pen, "Int", 2)
    if smooth
        DllCall("gdiplus\GdipDrawClosedCurve2", "Ptr", DG, "Ptr", pen, "Ptr", buf, "Int", pts.Length, "Float", 0.35)
    else
        DllCall("gdiplus\GdipDrawPolygon", "Ptr", DG, "Ptr", pen, "Ptr", buf, "Int", pts.Length)
    DllCall("gdiplus\GdipDeletePen", "Ptr", pen)
}

; мышку смотрим каждый кадр (хоткеи на ЛКМ/ПКМ мешали бы биндам и паузе в чате); тут же - лапы вниз/вверх
CatPoll(t) {
    c := CATIN, dt := c.last ? Max(0, Min(100, t - c.last)) : 0, c.last := t
    l := GetKeyState("LButton", "P"), r := GetKeyState("RButton", "P")
    if ((l && !c.ml) || (r && !c.mr))
        c.mt := t, c.mb := (r && !c.mr) ? 2 : 1
    c.ml := l, c.mr := r
    kh := false
    for sc, tm in c.held
        if (t - tm < 700 || (IsInteger(sc) && KeyPhys(Format("sc{:03X}", sc)))) {                             ; держит клавишу (давно без автоповтора - отпустили, мы не заметили)
            kh := true
            break
        }
    c.dl := (kh || t - c.kt < 120) ? Min(1, c.dl + dt / 25) : Max(0, c.dl - dt / 80)
    c.dr := (l || r || t - c.mt < 120) ? Min(1, c.dr + dt / 25) : Max(0, c.dr - dt / 80)
}

; что котик делает сейчас - только от нажатий (CATIN)
CatState(t) {
    c := CATIN
    return {dl: c.dl, dr: c.dr, kn: c.kn, ks: t - c.kt, ms: t - c.mt, mb: c.mb
        , act: Max(c.dl, c.dr, 1 - Min(1, Min(t - c.kt, t - c.mt) / 1500))}
}
CatPawL(cs) => -22 + Sin(cs.kn * 12.9898) * 7          ; по какой клавише хлопнула левая

; part 1 - хвост, тело, голова и наряд; part 2 - лапы (поверх стола)
CatBody(t, part, cs) {
    wh := ARGB("FFFFFF"), pinkC := ARGB("FFB3C6"), ol := CAT_OL
    if (part = 2) {
        for side in [-1, 1] {
            k := (side < 0) ? cs.dl : cs.dr, k := k * k * (3 - 2 * k)
            dx := (side < 0) ? CatPawL(cs) : 22.5, dy := (side < 0) ? -25 : -24.5
            px := side * 35 + (dx - side * 35) * k, py := -46 + (dy + 46) * k
            sx := side * 22
            arm := [[sx, -44], [(sx + px) / 2 + side * 4, (-44 + py) / 2 - 2], [px, py]]
            ThickCurve(arm, ol, 12), ThickCurve(arm, wh, 7.6)
            if (k > 0.5) {                                             ; лапа на клаве/мышке - сверху, пальчики
                FlatEll(px - 7.5, py - 4.5, 15, 9, wh)
                Line(px - 2.2, py + 1.5, px - 2.2, py + 4, ol, 1.3), Line(px + 2.2, py + 1.5, px + 2.2, py + 4, ol, 1.3)
                el := (side < 0) ? cs.ks : cs.ms
                if (el < 160) {                                        ; хлопок - чёрточки вокруг
                    a := 255 * (1 - el / 160)
                    Line(px - 10, py - 5, px - 13.5, py - 8.5, ARGB("2B2238", a), 1.6)
                    Line(px, py - 7.5, px, py - 12, ARGB("2B2238", a), 1.6)
                    Line(px + 10, py - 5, px + 13.5, py - 8.5, ARGB("2B2238", a), 1.6)
                }
            } else {                                                   ; поднята - видно подушечки
                FlatEll(px - 6.5, py - 6, 13, 12, wh)
                Ellipse(px - 3.2, py - 0.8, 6.4, 4.8, pinkC)
                for tx in [-3.6, 0, 3.6]
                    Ellipse(px + tx - 1.5, py - 4.6 - (tx = 0 ? 0.9 : 0), 3, 2.8, pinkC)
            }
        }
        return
    }
    ; хвост торчит из-за спины, виляет только пока ты жмёшь
    tw := Sin(t / 260) * 4 * cs.act
    tail := [[24, -30], [36, -38], [42 + tw, -52], [38 + tw * 1.4, -63]]
    ThickCurve(tail, ol, 9.4), ThickCurve(tail, wh, 5)
    ; ушки
    for side in [-1, 1] {
        FlatPoly([[side * 26, -70], [side * 20, -98], [side * 6, -84]], wh)
        FillPoly([[side * 21.5, -76], [side * 19, -92], [side * 10.5, -84]], pinkC)
    }
    ; тело и голова - одним силуэтом (обводка снаружи, внутри стыка нет)
    EllipseLine(-34, -58, 68, 54, ol, 4.4), EllipseLine(-27, -86, 54, 46, ol, 4.4)
    Ellipse(-34, -58, 68, 54, wh), Ellipse(-27, -86, 54, 46, wh)
    ; мордочка: смотрит на ту лапу, что хлопает
    gx := (cs.dr - cs.dl) * 1.6
    if (CATV != 5) {                                                 ; летом глаза за очками
        for ex in [-10, 10] {
            if MascotBlink(t, 4300, 150)
                Arc(ex - 4, -67, 8, 5, 20, 140, ol, 2)
            else {
                Ellipse(ex - 3.2 + gx, -68, 6.4, 8, ol)
                Ellipse(ex - 2.2 + gx, -67, 2.8, 2.8, wh)
                Ellipse(ex - 0.2 + gx, -63.4, 2, 1.6, ARGB("60A5FA"))
            }
        }
    }
    Ellipse(-22, -60, 8, 4, ARGB("FB7185", 110)), Ellipse(14, -60, 8, 4, ARGB("FB7185", 110))   ; румянец
    FillPoly([[-2.4, -60.5], [2.4, -60.5], [0, -58]], pinkC)                                      ; носик
    Arc(-3.4, -59, 3.4, 3, 0, 180, ol, 1.5), Arc(0, -59, 3.4, 3, 0, 180, ol, 1.5)                ; ротик «ω»
    for side in [-1, 1]                                                                           ; усы
        Line(side * 19, -59, side * 33, -62, ol, 1.1), Line(side * 19, -56.5, side * 33, -55, ol, 1.1)
    ; наряд по вайбу
    switch CATV {
        case 2:                                                    ; зима: шапка с помпоном и шарф
            FlatEll(-6.5, -108, 13, 13, wh)
            FlatPoly([[-22, -75], [-20, -87], [-11, -95], [0, -97.5], [11, -95], [20, -87], [22, -75]], ARGB("EF4444"), 2.2, true)
            for xx in [-12, -4, 4, 12]
                Line(xx * 0.8, -93, xx * 1.05, -80, ARGB("B91C1C"), 1.2)
            FlatBox(-24.5, -81, 49, 8.5, 4.2, wh)
            FlatPoly([[-19, -39], [-10, -39], [-9, -29], [-20, -29]], ARGB("EF4444"))
            FlatBox(-28, -44, 56, 8, 4, ARGB("EF4444"))
            for xx in [-18, -6, 6, 18]
                Box(xx - 1.6, -43, 3.2, 6, 0, ARGB("FFFFFF", 220))
        case 3:                                                    ; весна: венок из сакуры
            Loop 7 {
                an := (205 + (A_Index - 1) * 21.7) * 0.0174533
                cfx := Cos(an) * 24, cfy := -63 + Sin(an) * 21
                if (A_Index < 7)
                    Leaf(Cos(an + 0.19) * 24.5, -63 + Sin(an + 0.19) * 21.5, 3.4, 205 + A_Index * 21.7 + 90, "65A30D")
                Ellipse(cfx - 5.3, cfy - 5.3, 10.6, 10.6, ol)
                Flower(cfx, cfy, 3.7, ["FFFFFF", "FBCFE8", "F9A8D4"][Mod(A_Index, 3) + 1])
            }
        case 4:                                                    ; осень: шляпа ведьмы
            bend := Sin(t / 900) * 1.5
            FlatEll(-34, -89, 68, 11, ARGB("6D28D9"))
            FlatPoly([[-16, -84], [-12, -99], [-4, -112], [8 + bend, -124], [4, -111], [11, -98], [16, -84]], ARGB("7C3AED"), 2.2, true)
            FlatBox(-16, -90, 32, 5.5, 1.5, ARGB("F97316"), 1.6)
            Box(-3, -90.6, 6, 6.6, 1, 0, ARGB("FCD34D"), 1.4)
        case 5:                                                    ; лето: очки и соломенная шляпа
            for ex in [-10.5, 10.5] {
                FlatBox(ex - 7, -70, 14, 9.5, 4, ARGB("1F2937"))
                Line(ex - 4.5, -68, ex - 1.5, -64.5, ARGB("FFFFFF", 160), 1.4)
            }
            Line(-3.5, -66, 3.5, -66, ol, 2)
            FlatEll(-36, -88, 72, 12, ARGB("FCD34D"))
            FlatPoly([[-17, -83], [-16, -95], [-8, -100], [8, -100], [16, -95], [17, -83]], ARGB("FDE68A"), 2.2, true)
            Box(-16.6, -88, 33.2, 5, 1.5, ARGB("F472B6"))
            Flower(11, -85.5, 2.6, "FFFFFF")
    }
}

; стол, клава и мышка: стоят на месте; клавиша под лапой и мышка вспыхивают цветом вайба
CatDesk(t, cs) {
    g := CatGlow()
    FlatBox(-50, -30, 100, 16, 3, ARGB("EBCB9F"))                  ; столешница
    FlatBox(-50, -15, 100, 15, 3, ARGB("C9996A"))                  ; передняя стенка
    if (CATV = 4) {                                                ; осень: тыковка на краю стола
        FlatEll(39, -37, 12, 10, ARGB("FB923C"))
        Line(45, -36.5, 45, -27.5, ARGB("C2410C"), 1)
        FlatBox(44, -40.5, 2.4, 4, 1, ARGB("65A30D"), 1.4)
    }
    ; клава
    FlatBox(-42, -27, 40, 10, 2.5, ARGB("3A3350"))
    lx := CatPawL(cs), lit := (cs.dl > 0.3 && cs.ks < 400) ? 1 - cs.ks / 400 : 0
    for ky in [-25, -21.4] {
        Loop 9 {
            kx := -40.6 + (A_Index - 1) * 4.2
            on := lit > 0.03 && Abs(kx + 1.7 - lx) < 4.5
            Box(kx, ky, 3.4, 2.8, 0.8, on ? MixARGB(ARGB("6B6485"), ARGB(g), lit) : ARGB("6B6485"))
        }
    }
    Box(-41, -18.4, 38, 1.2, 0.6, ARGB(g, 230))                    ; подсветка
    ; коврик и мышка
    FlatBox(6, -27, 32, 10.5, 3, ARGB("2B2540"), 1.8)
    if (cs.dr > 0.3 && cs.ms < 400)                                ; клик - мышка светится
        Ellipse(13, -30, 19, 15.5, ARGB(g, 150 * (1 - cs.ms / 400)))
    FlatEll(16, -27, 13, 9.5, ARGB("4A4262"))
    Line(22.5, -27, 22.5, -22.5, CAT_OL, 1.2)
    Box(21.6, -26, 1.8, 3, 0.9, ARGB(g))
    if (cs.dr > 0.3)
        Box((cs.mb = 2) ? 23.2 : 17.4, -26.2, 4.6, 4, 1.8, ARGB(g, 200))
}

; ---------- «Клава и мышь на экране» (16 дек, как в TikTok-роликах): поверх Roblox видно, что жмёшь ----------
; Левая половина клавы (~ 1-6, Tab Q-T, Caps A-G, Shift Z-B, Ctrl Alt Space) и мышка: ЛКМ, ПКМ, колёсико, боковушки.
; Нажатое светится цветом панели и плавно гаснет. Нажатия - твои (GetKeyState "P" + хук котика ловит короткие тапы),
; то, что шлёт сам PomiTrap (спам, комбо), не показывается. Клавиши - по скан-кодам: работает и в русской раскладке.
; Свой маленький слой (а не общий OvTick на весь экран): перерисовывается, только когда что-то нажали или отпустили.
; Всё - на «Главной»: вкл/выкл, а под стрелочкой мини-экран (тянуть мышкой), «Как было» и размер.
global KV_ON := (IniRead(INI, "Main", "KeyView", "0") = "1")
global KV_SIZE := IniInt("Main", "KeyViewSize", 2)
KV_SIZE := (KV_SIZE >= 1 && KV_SIZE <= 3) ? KV_SIZE : 2
global KV_X := KvNum("KeyViewX", 0.01), KV_Y := KvNum("KeyViewY", 0.66)   ; 0..1 - доля свободного места слева / сверху
global KV_UNITS := [19, 25, 33]                   ; шаг клавиши (пикс.) на экране высотой 1080: мелкая, обычная, крупная
global KV := {dc: 0, bm: 0, old: 0, bmp: 0, g: 0, pw: 0, ph: 0, sig: "", shown: false, px: -1, py: -1
    , kt: Map(), on: Map(), lv: [], drag: false, offx: 0, offy: 0}
global kvG := 0, KVP := 0
KV_KW := 10.3, KV_KH := 4.88                       ; размер в шагах клавиши: клава 7.25 + зазор + мышка 2.6; 5 рядов

KvNum(key, def) {
    v := IniRead(INI, "Main", key, "")
    return IsNumber(v) ? Min(1, Max(0, v + 0)) : def
}

KvKeys() {
    static keys := 0
    if keys
        return keys
    keys := []
    data := [
        [[1, "~", 0x29], [1, "1", 0x02], [1, "2", 0x03], [1, "3", 0x04], [1, "4", 0x05], [1, "5", 0x06], [1, "6", 0x07]],
        [[1.5, "Tab", 0x0F], [1, "Q", 0x10], [1, "W", 0x11], [1, "E", 0x12], [1, "R", 0x13], [1, "T", 0x14]],
        [[1.75, "Caps", 0x3A], [1, "A", 0x1E], [1, "S", 0x1F], [1, "D", 0x20], [1, "F", 0x21], [1, "G", 0x22]],
        [[2.25, "Shift", 0x2A], [1, "Z", 0x2C], [1, "X", 0x2D], [1, "C", 0x2E], [1, "V", 0x2F], [1, "B", 0x30]],
        [[1.25, "Ctrl", 0x1D], [1.25, "Alt", 0x38], [4.75, "", 0x39]]
    ]
    for r, row in data {
        x := 0
        for k in row {
            keys.Push({r: r - 1, x: x, w: k[1], l: k[2], n: Format("sc{:03X}", k[3]), sc: k[3]})
            x += k[1]
        }
    }
    return keys
}

; насколько светится: 1 - держат, потом плавно гаснет за 180 мс
KvFade(id, down, t) {
    if down {
        KV.on[id] := t
        return 1
    }
    return Max(0, 1 - (t - KV.on.Get(id, -99999)) / 180)
}

KvLevels(t) {
    lv := [], sig := ""
    for i, k in KvKeys()
        lv.Push(KvFade("k" i, GetKeyState(k.n, "P") || (t - KV.kt.Get(k.sc, -99999) < 90), t))
    for i, b in ["LButton", "RButton", "MButton", "XButton1", "XButton2"]
        lv.Push(KvFade("m" i, GetKeyState(b, "P"), t))
    for v in lv
        sig .= Round(v * 6)
    KV.lv := lv
    return sig
}

; рисует клаву и мышку в DG: левый верхний угол (ox, oy), шаг клавиши u; lv - насколько светится каждая (пусто - ничего)
KvPaint(ox, oy, u, lv) {
    g := Max(0.6, u * 0.12), r := u * 0.2, lw := Max(0.6, u * 0.055)
    idle := ARGB("120E1A", 170), edge := ARGB("FFFFFF", 85), lit := ARGB(ACC_USR, 240), litE := ARGB(GACC_L, 255)
    txI := ARGB("FFFFFF", 220), txL := ARGB(OnAccFor(ACC_USR))
    fs1 := Round(u * 0.8) / 2, fs2 := Round(u * 0.54) / 2         ; буквы / Tab, Shift, Ctrl
    ks := KvKeys(), n := ks.Length
    for i, k in ks {
        v := (i <= lv.Length) ? lv[i] : 0
        x := ox + k.x * u, w := k.w * u - g, h := u - g, y := oy + k.r * u + v * u * 0.05   ; нажатая чуть «вдавливается»
        if (v > 0.01)
            Box(x - u * 0.09, y - u * 0.09, w + u * 0.18, h + u * 0.18, r + u * 0.09, ARGB(ACC_USR, 80 * v))
        Box(x, y, w, h, r, MixARGB(idle, lit, v), MixARGB(edge, litE, v), lw)
        if (k.l != "" && u >= 9)
            Txt(k.l, x, y, w, h, MixARGB(txI, txL, v), StrLen(k.l) > 1 ? fs2 : fs1, 1, 1)
    }
    ; мышка: корпус-капсула, сверху ЛКМ | ПКМ, колёсико, слева две боковушки (передняя выше)
    m := []
    Loop 5
        m.Push((n + A_Index <= lv.Length) ? lv[n + A_Index] : 0)
    mx := ox + 7.7 * u, my := oy, mw := 2.6 * u, mh := 5 * u - g, bh := 2.05 * u
    if (Max(m*) > 0.01)
        Box(mx - u * 0.09, my - u * 0.09, mw + u * 0.18, mh + u * 0.18, 1.15 * u + u * 0.09, ARGB(ACC_USR, 50 * Max(m[1], m[2])))
    Box(mx, my, mw, mh, 1.15 * u, idle)
    path := RRPath(mx, my, mw, mh, 1.15 * u)
    for j, bx in [mx, mx + mw / 2]                 ; кнопки - тот же корпус, обрезанный по верхней половинке
        if (m[j] > 0.01) {
            st := 0, br := 0
            DllCall("gdiplus\GdipSaveGraphics", "Ptr", DG, "UInt*", &st)
            DllCall("gdiplus\GdipSetClipRect", "Ptr", DG, "Float", bx, "Float", my, "Float", mw / 2, "Float", bh, "Int", 1)
            DllCall("gdiplus\GdipCreateSolidFill", "UInt", ARGB(ACC_USR, 240 * m[j]), "Ptr*", &br)
            DllCall("gdiplus\GdipFillPath", "Ptr", DG, "Ptr", br, "Ptr", path)
            DllCall("gdiplus\GdipDeleteBrush", "Ptr", br)
            DllCall("gdiplus\GdipRestoreGraphics", "Ptr", DG, "UInt", st)
        }
    DllCall("gdiplus\GdipDeletePath", "Ptr", path)
    Box(mx, my, mw, mh, 1.15 * u, 0, MixARGB(edge, litE, Max(m[1], m[2])), lw)
    Line(mx + mw / 2, my + lw, mx + mw / 2, my + bh, edge, lw)
    Line(mx + lw, my + bh, mx + mw - lw, my + bh, edge, lw)
    Box(mx + mw / 2 - 0.2 * u, my + 0.5 * u, 0.4 * u, 0.95 * u, 0.2 * u, MixARGB(ARGB("2A2336", 255), lit, m[3]), MixARGB(edge, litE, m[3]), lw)
    for j, sy in [my + bh + 0.35 * u, my + bh + 1.25 * u]   ; m[5] - XButton2 (передняя, выше), m[4] - XButton1 (задняя)
        Box(mx + 0.16 * u, sy, 0.3 * u, 0.75 * u, 0.14 * u, MixARGB(ARGB("FFFFFF", 30), lit, m[6 - j]), MixARGB(edge, litE, m[6 - j]), lw)
}

KvMake(W, H) {
    KvFree()
    bi := Buffer(40, 0), bits := 0, bmp := 0, gg := 0
    NumPut("UInt", 40, "Int", W, "Int", -H, "UShort", 1, "UShort", 32, bi)
    KV.dc := DllCall("CreateCompatibleDC", "Ptr", 0, "Ptr")
    KV.bm := DllCall("CreateDIBSection", "Ptr", KV.dc, "Ptr", bi, "UInt", 0, "Ptr*", &bits, "Ptr", 0, "UInt", 0, "Ptr")
    KV.old := DllCall("SelectObject", "Ptr", KV.dc, "Ptr", KV.bm, "Ptr")
    DllCall("gdiplus\GdipCreateBitmapFromScan0", "Int", W, "Int", H, "Int", W * 4, "Int", 0xE200B, "Ptr", bits, "Ptr*", &bmp)
    DllCall("gdiplus\GdipGetImageGraphicsContext", "Ptr", bmp, "Ptr*", &gg)
    DllCall("gdiplus\GdipSetSmoothingMode", "Ptr", gg, "Int", 4)
    DllCall("gdiplus\GdipSetPixelOffsetMode", "Ptr", gg, "Int", 4)
    DllCall("gdiplus\GdipSetTextRenderingHint", "Ptr", gg, "Int", 4)   ; сглаженный текст на прозрачном
    KV.bmp := bmp, KV.g := gg, KV.pw := W, KV.ph := H
}

KvFree() {
    if !KV.dc
        return
    DllCall("gdiplus\GdipDeleteGraphics", "Ptr", KV.g)
    DllCall("gdiplus\GdipDisposeImage", "Ptr", KV.bmp)
    DllCall("SelectObject", "Ptr", KV.dc, "Ptr", KV.old)
    DllCall("DeleteObject", "Ptr", KV.bm)
    DllCall("DeleteDC", "Ptr", KV.dc)
    KV.dc := 0, KV.pw := 0, KV.ph := 0
}

KvHide() {
    if (kvG && KV.shown)
        kvG.Hide()
    KV.shown := false
}

KvTick() {
    global DG, kvG
    Critical                                        ; как в OvTick: кадр панели посреди рисования подменил бы DG
    if !KV_ON {
        KvHide(), KvFree()
        return                                      ; таймер встаёт - включат с «Главной»
    }
    hw := 0, x := y := w := h := 0
    try hw := WinActive("ahk_exe " RB_EXE)          ; только поверх Roblox
    if (hw && !DllCall("user32\IsIconic", "Ptr", hw))
        try WinGetClientPos(&x, &y, &w, &h, "ahk_id " hw)
    if (w < 200 || h < 150) {
        KvHide()
        SetTimer KvTick, 250
        return
    }
    u := Round(h / 1080 * KV_UNITS[KV_SIZE], 1), pad := Ceil(u * 0.3)
    pw := Ceil(KV_KW * u) + 2 * pad, ph := Ceil(KV_KH * u) + 2 * pad
    sig := KvLevels(A_TickCount) "|" ACC_USR
    if !kvG
        kvG := Gui("+AlwaysOnTop -Caption +ToolWindow +E0x08080020 -DPIScale")   ; layered, не активируется, мышь насквозь
    if (KV.pw != pw || KV.ph != ph || !KV.dc)
        KvMake(pw, ph), KV.sig := ""
    px := Round(x + KV_X * (w - pw)), py := Round(y + KV_Y * (h - ph))
    if (sig != KV.sig || px != KV.px || py != KV.py || !KV.shown) {
        if (sig != KV.sig) {
            sv := DG, DG := KV.g
            DllCall("gdiplus\GdipGraphicsClear", "Ptr", KV.g, "UInt", 0)
            KvPaint(pad, pad, u, KV.lv)
            DG := sv
        }
        pt := Buffer(8), sz := Buffer(8), src := Buffer(8, 0), bl := Buffer(4)
        NumPut("Int", px, "Int", py, pt), NumPut("Int", pw, "Int", ph, sz)
        NumPut("UChar", 0, "UChar", 0, "UChar", 255, "UChar", 1, bl)
        DllCall("UpdateLayeredWindow", "Ptr", kvG.Hwnd, "Ptr", 0, "Ptr", pt, "Ptr", sz, "Ptr", KV.dc, "Ptr", src, "UInt", 0, "Ptr", bl, "UInt", 2)
        KV.sig := sig, KV.px := px, KV.py := py
        if !KV.shown {
            kvG.Show("NA")
            KV.shown := true, KV.px := ""           ; первый показ ставит окно по центру - следующий тик вернёт на место
        }
    }
    SetTimer KvTick, 10                             ; ~64 раза в секунду (таймер шагает по 15,6 мс)
}

ToggleKv(*) {
    global KV_ON := !KV_ON
    try IniWrite KV_ON ? 1 : 0, INI, "Main", "KeyView"
    SetTimer KvTick, -1
    Invalidate()
}
SetKvSize(j) {
    global KV_SIZE := j
    try IniWrite j, INI, "Main", "KeyViewSize"
    Invalidate()
}
KvReset(*) {
    global KV_X := 0.01, KV_Y := 0.66
    KvSavePos()
    Invalidate()
}
KvSavePos() {
    try IniWrite Round(KV_X, 4), INI, "Main", "KeyViewX"
    try IniWrite Round(KV_Y, 4), INI, "Main", "KeyViewY"
}

; тянут клаву на мини-экране на «Главной» (UiDown / UiMove / UiUp)
KvDragAt(ux, uy) {
    global KV_X, KV_Y
    p := KVP
    if !IsObject(p)
        return
    KV_X := Min(1, Max(0, (ux - KV.offx - p.x) / Max(1, p.w - p.kw)))
    KV_Y := Min(1, Max(0, (uy - KV.offy - p.y) / Max(1, p.h - p.kh)))
    Invalidate()
}
KvDragEnd() {
    KV.drag := false
    DllCall("ReleaseCapture")
    KvSavePos()
    Invalidate()
}

; мини-экран (пропорции твоего монитора): тёмный «экран», внизу по центру - хотбар для ориентира, клава с мышкой - где встанет
KvPreview(x, y, w) {
    global KVP
    pw := w, ph := Round(w * A_ScreenHeight / A_ScreenWidth)
    Box(x, y, pw, ph, 10, ARGB("1A1A1F"), ARGB("FFFFFF", 40), 1)
    hb := pw * 0.34
    Box(x + (pw - hb) / 2, y + ph * 0.9, hb, ph * 0.05, 2, ARGB("FFFFFF", 22))
    Txt("экран игры", x, y + 6, pw, 16, ARGB("FFFFFF", 50), 9.5, 0, 1)
    u := ph / 1080 * KV_UNITS[KV_SIZE], pad := u * 0.3
    kw := KV_KW * u + 2 * pad, kh := KV_KH * u + 2 * pad
    kx := x + KV_X * (pw - kw), ky := y + KV_Y * (ph - kh)
    act := KV.drag ? 1 : HoverT("kvpos")
    Box(kx - 2, ky - 2, kw + 4, kh + 4, 5, ARGB(ACCENT, 30 + 60 * act), ARGB(ACC_L, 90 + 140 * act), 1)
    KvPaint(kx + pad, ky + pad, u, [])
    KVP := {x: x, y: y - scrollNow, w: pw, h: ph, kx: kx, ky: ky - scrollNow, kw: kw, kh: kh}
    AddHit(x, y, pw, ph, "kvpos", 0, "Тяни клаву мышкой — так же она встанет в Roblox (можно кликнуть в любое место экрана)")
    return y + ph
}

; карточка на «Главной»: вкл/выкл; стрелочка (как у «Зайти обратно») раскрывает мини-экран - двигать, «Как было», размер
; (сначала это было в Настройках - 16 дек попросили перенести сюда)
global kvOpen := false
KvCard(x, y, w) {
    pvW := w - 28, pvH := Round(pvW * A_ScreenHeight / A_ScreenWidth)
    op := kvOpen || FULL                           ; на весь экран место есть - всегда раскрыта
    h := 52 + (op ? 12 + pvH + 34 + 44 + 4 : 0), hm := HoverT("kvmore")
    Anchor("kv", y, h)
    GlassCard(x, y, w, h, 14, KV_ON ? ARGB(ACCENT, 90) : 0, 1)
    ox := x + 12, oy := y + 10, d := 32
    Ellipse(ox, oy, d, d, ARGB("26262C"))
    EllipseLine(ox, oy, d, d, ARGB("FFFFFF", 40), 1)
    Icon(0xE765, ox, oy, d, d, ARGB(TEXT1), 13)    ; клавиатура
    tw := w - 56 - (14 + 40 + 12 + 30 + 8)
    Txt("Клава и мышь", x + 56, y + 15, tw, 22, ARGB(TEXT1), 13, 1)

    ; стрелочка - левее переключателя
    cx := x + w - 14 - 40 - 12 - 30, cy := y + 11
    if !FULL {
    Ellipse(cx, cy, 30, 30, ARGB("FFFFFF", (kvOpen ? 26 : 12) + 26 * hm))
    EllipseLine(cx, cy, 30, 30, ARGB("FFFFFF", 30 + 40 * hm), 1)
    Icon(kvOpen ? 0xE70E : 0xE70D, cx, cy + 1, 30, 30, ARGB(TEXT1), 10)
    AddHit(cx - 6, y + 4, 42, 44, "kvmore", KvToggleOpen, kvOpen ? "Свернуть" : "Где на экране и какого размера")
    }
    Toggle("kvon", x + w - 14 - 40, y + 15, KV_ON, ToggleKv
        , "Поверх Roblox — левая часть клавы и мышка, нажатое светится цветом панели (как в роликах из TikTok)")
    if !op
        return y + h
    ry := y + 52
    Line(x + 16, ry, x + w - 16, ry, ARGB("FFFFFF", 14))
    ry := KvPreview(x + 14, ry + 12, pvW)
    Txt("тяни мышкой — так же встанет в игре", x + 16, ry + 4, w - 32 - 96, 26, ARGB(TEXT3), 10.5)
    Btn("kvreset", x + w - 14 - 90, ry + 4, 90, 26, "Как было", KvReset, "Вернуть клаву на место по умолчанию — слева, чуть ниже середины")
    ry += 34
    Line(x + 16, ry, x + w - 16, ry, ARGB("FFFFFF", 14))
    Txt("Размер", x + 16, ry, 100, 44, ARGB(TEXT1), 12.5)
    Seg("kvsize", x + w - 14 - 226, ry + 8, 226, 28, ["Мелкая", "Обычная", "Крупная"], KV_SIZE
        , (j) => SetKvSize(j), "Размер клавы с мышкой на экране игры")
    return y + h
}
KvToggleOpen(*) {
    global kvOpen := !kvOpen
    Invalidate()
}

; тянка: одна из выбранных (на каждый запуск своя), картинка заранее уменьшена под рост
MascotTyan(t, S) {
    static cache := 0, key := ""
    pool := TyanPool()
    if !pool.Length
        return
    tt := pool[Mod(TYAN_SEED, pool.Length) + 1], hh := 118          ; рост картинки в единицах
    ww := hh * tt[2] / tt[3]
    if (ww > 82)                                                   ; широкая картинка - по ширине (не залезть на панель скиллов)
        ww := 82, hh := ww * tt[3] / tt[2]
    pw := Max(1, Round(ww * S)), ph := Max(1, Round(hh * S)), k2 := tt[7] "|" pw "|" ph
    if (k2 != key) {
        if cache
            DllCall("gdiplus\GdipDisposeImage", "Ptr", cache)
        cache := 0, sg := 0
        DllCall("gdiplus\GdipCreateBitmapFromScan0", "Int", pw, "Int", ph, "Int", 0, "Int", 0xE200B, "Ptr", 0, "Ptr*", &cache)
        DllCall("gdiplus\GdipGetImageGraphicsContext", "Ptr", cache, "Ptr*", &sg)
        DllCall("gdiplus\GdipSetInterpolationMode", "Ptr", sg, "Int", 7)
        DllCall("gdiplus\GdipSetPixelOffsetMode", "Ptr", sg, "Int", 4)
        DllCall("gdiplus\GdipDrawImageRectI", "Ptr", sg, "Ptr", tt[1], "Int", 0, "Int", 0, "Int", pw, "Int", ph)
        DllCall("gdiplus\GdipDeleteGraphics", "Ptr", sg)
        key := k2
    }
    DllCall("gdiplus\GdipDrawImageRect", "Ptr", DG, "Ptr", cache, "Float", -ww / 2, "Float", -hh, "Float", ww, "Float", hh)
}

; толстая плавная линия с круглыми концами (хвост, руки)
ThickCurve(pts, col, lw) {
    buf := Buffer(8 * pts.Length), pen := 0
    for i, pt in pts
        NumPut("Float", pt[1], "Float", pt[2], buf, (i - 1) * 8)
    DllCall("gdiplus\GdipCreatePen1", "UInt", col, "Float", lw, "Int", 0, "Ptr*", &pen)
    DllCall("gdiplus\GdipSetPenLineCap197819", "Ptr", pen, "Int", 2, "Int", 2, "Int", 0)
    DllCall("gdiplus\GdipDrawCurve2", "Ptr", DG, "Ptr", pen, "Ptr", buf, "Int", pts.Length, "Float", 0.5)
    DllCall("gdiplus\GdipDeletePen", "Ptr", pen)
}
; дуга эллипса x, y, w, h от угла a0 на sw градусов
Arc(x, y, w, h, a0, sw, col, lw) {
    pen := 0
    DllCall("gdiplus\GdipCreatePen1", "UInt", col, "Float", lw, "Int", 0, "Ptr*", &pen)
    DllCall("gdiplus\GdipSetPenLineCap197819", "Ptr", pen, "Int", 2, "Int", 2, "Int", 0)
    DllCall("gdiplus\GdipDrawArc", "Ptr", DG, "Ptr", pen, "Float", x, "Float", y, "Float", w, "Float", h, "Float", a0, "Float", sw)
    DllCall("gdiplus\GdipDeletePen", "Ptr", pen)
}

; ---------- фигурки (v59 «реалистичнее»): объём градиентами, тени, блики, нормальные пропорции ----------
; Ноги в (0, 0), вверх - минус. Рисуется в единицах; 100 единиц = рост фигурки на экране (OvMascot).

; тянка в полный рост: кошачьи ушки, длинные сиреневые волосы, матроска, розовая юбка, гольфы;
; волосы и хвост покачиваются, моргает, иногда машет рукой. Ноги в (0, 0), макушка с ушками ~-112
MascotGirl(t) {
    skin := ARGB("FFE6D8"), skinSh := ARGB("F3C9B8"), hair := ARGB("DCCBF0"), hairSh := ARGB("B9A2D6")
    pink := ARGB(MINI ? "C084FC" : "F472B6"), pinkL := ARGB(MINI ? "DDD6FE" : "F9A8D4"), dark := ARGB("3B2A4A")   ; мелкая - в сиреневом
    sw := Sin(t / 900) * 1.8                                       ; волосы качаются
    ; хвост за спиной
    tw := Sin(t / 650) * 5
    ThickCurve([[3, -36], [14, -40], [20 + tw * 0.5, -52], [16 + tw, -62]], hairSh, 3.4)
    ; длинные волосы сзади
    FillCurve([[-20, -92], [-24, -70], [-22 + sw, -50], [-14 + sw, -44], [0, -48], [14 + sw, -44], [22 + sw, -50], [24, -70], [20, -92]], hairSh)
    ; ножки: гольфы и туфельки. При ходьбе - по очереди приподнимаются и чуть клонятся по ходу.
    ; (v74 махали от бедра на ±24° в стороны - она стоит к нам лицом, и ноги то разъезжались, то перекрещивались)
    ws := MW ? Sin(MSP) : 0
    for L in [[-4.5, -5, 1], [4.5, -4.5, -1]] {
        k := ws * L[3]                                             ; > 0 - эта нога сейчас шагает
        lift := MW ? Max(0, k) * 5 : 0                             ; шагающая поднята (верх уходит под юбку)
        rs := RotBegin(L[1], -30 - lift, MW ? MW * (3 + 3 * k) : 0)
        Box(-3, 0, 6, 26, 3, skin)
        Box(-3.3, 9, 6.6, 18, 3, ARGB("FFFFFF"))
        Line(-3.1, 11, 3.1, 11, pinkL, 1.2)
        Ellipse(L[2] + (MW ? MW * 1.5 : 0), 24.5, 9.5, 6, dark)    ; носок туфельки - туда, куда идёт
        RotEnd(rs)
    }
    ; юбка в складку
    FillPoly([[-10, -47], [10, -47], [18, -28], [-18, -28]], pink)
    for xx in [-9, -3, 3, 9]
        Line(xx * 0.55, -46, xx * 1.15, -28.5, ARGB(MINI ? "7E22CE" : "DB2777", 160), 0.8)
    Box(-18.5, -30, 37, 2.6, 1.3, ARGB("FFFFFF", 235))
    ; кофточка-матроска
    Box(-9.5, -61, 19, 16, 5, ARGB("FFFFFF"))
    ; левая рука вдоль тела
    rs := RotBegin(-9, -57, 18 - ws * 22)                           ; при ходьбе руки машут навстречу ногам
    Box(-3, -1, 6, 9, 3, ARGB("FFFFFF")), Box(-2.2, 6, 4.4, 10, 2.2, skin), Ellipse(-2.6, 14, 5.2, 5, skin)
    RotEnd(rs)
    ; правая рука: раз в ~7 с машет (на ходу не машет, а качается в такт)
    ph := Mod(t, 7000), up := (!MW && ph < 1800) ? Sin(3.14159 * Min(1, ph / 300)) * (ph < 1500 ? 1 : 1 - (ph - 1500) / 300) : 0
    ang := -18 - up * 130 + (up > 0.5 ? Sin(t / 120) * 14 : 0) - ws * 22
    rs := RotBegin(9, -57, ang)
    Box(-3, -1, 6, 9, 3, ARGB("FFFFFF")), Box(-2.2, 6, 4.4, 10, 2.2, skin), Ellipse(-2.6, 14, 5.2, 5, skin)
    RotEnd(rs)
    ; воротник и бант
    FillPoly([[-10, -61], [10, -61], [6, -53], [0, -50], [-6, -53]], pinkL)
    FillPoly([[0, -54], [-5, -57], [-5, -51]], ARGB("E11D48")), FillPoly([[0, -54], [5, -57], [5, -51]], ARGB("E11D48"))
    Ellipse(-1.4, -55.4, 2.8, 2.8, ARGB("BE123C"))
    Box(-2.5, -65, 5, 5, 1, skinSh)                                 ; шея
    ; кошачьи ушки
    FillPoly([[-19, -92], [-17, -112], [-6, -102]], hair), FillPoly([[-16.5, -96], [-15.5, -107], [-9, -101]], pinkL)
    FillPoly([[19, -92], [17, -112], [6, -102]], hair), FillPoly([[16.5, -96], [15.5, -107], [9, -101]], pinkL)
    ; голова
    Ellipse(-19, -102, 38, 37, skin)
    ; глаза (моргает раз в ~3,7 с и на каждый клик)
    if MascotBlink(t, 3700, 130) {
        Arc(-11, -82, 8, 5, 0, 180, dark, 1.3), Arc(3, -82, 8, 5, 0, 180, dark, 1.3)
    } else {
        for ex in [-7, 7] {
            Ellipse(ex - 4, -85, 8, 10, ARGB("FFFFFF"))
            Ellipse(ex - 3.4, -84.4, 6.8, 9, MINI ? [ARGB("7DD3FC"), ARGB("1D4ED8"), 1] : [ARGB("C084FC"), ARGB("6D28D9"), 1])   ; у мелкой голубые
            Ellipse(ex - 1.6, -81.8, 3.2, 4, ARGB(MINI ? "172554" : "2E1065"))
            Ellipse(ex - 2.6, -83.6, 2.4, 2.4, ARGB("FFFFFF"))
            Ellipse(ex + 0.6, -79.2, 1.2, 1.2, ARGB("FFFFFF", 220))
            Arc(ex - 4.3, -85.6, 8.6, 7, 195, 150, dark, 1.4)          ; ресницы - дугой по верху глаза
        }
    }
    Ellipse(-14.5, -76, 7, 3.6, ARGB("FB7185", 90)), Ellipse(7.5, -76, 7, 3.6, ARGB("FB7185", 90))   ; румянец
    Arc(-2.2, -76.5, 2.2, 2.2, 0, 180, ARGB("9F1239"), 0.9), Arc(0, -76.5, 2.2, 2.2, 0, 180, ARGB("9F1239"), 0.9)   ; ротик "ω"
    ; чёлка и пряди по бокам
    FillCurve([[-20, -86], [-19.5, -99], [-8, -106], [8, -106], [19.5, -99], [20, -86], [15, -91], [10, -85], [5, -92], [0, -86], [-5, -92], [-10, -85], [-15, -91]], hair)
    FillCurve([[-19.5, -94], [-23 + sw, -76], [-21 + sw, -60], [-17 + sw, -63], [-17, -80]], hair)
    FillCurve([[19.5, -94], [23 + sw, -76], [21 + sw, -60], [17 + sw, -63], [17, -80]], hair)
    Arc(-12, -104, 14, 8, 200, 60, ARGB("FFFFFF", 120), 1.2)       ; блик на волосах
    ; заколка-бантик
    FillPoly([[12, -98], [7, -102], [7, -94]], pink), FillPoly([[12, -98], [17, -102], [17, -94]], pink)
    Ellipse(10.6, -99.4, 2.8, 2.8, ARGB("BE185D"))
}

; белый пломбир в вафельном стаканчике: объём, тени, клетка вафли, капля тает
MascotIceCream(t) {
    m := 0.5 - 0.5 * Cos(t / 16000 * 2 * 3.14159)                       ; насколько подтаял (v76)
    if (m > 0.2)                                                         ; лужица у донышка
        Ellipse(-11 - 9 * m, -2.6, 22 + 18 * m, 5.2, [ARGB("FFFFFF", 235 * (m - 0.2) / 0.8), ARGB("C9D6E6", 235 * (m - 0.2) / 0.8), 2])
    cup :=[[-14.5, -36], [14.5, -36], [10.5, 0], [-10.5, 0]]
    FillPoly(cup, [ARGB("E8AE62"), ARGB("B9772F"), 0])
    st := 0, path := 0, buf := Buffer(32)
    DllCall("gdiplus\GdipSaveGraphics", "Ptr", DG, "UInt*", &st)        ; клетка и тени - только внутри стаканчика
    for i, pt in cup
        NumPut("Float", pt[1], "Float", pt[2], buf, (i - 1) * 8)
    DllCall("gdiplus\GdipCreatePath", "Int", 0, "Ptr*", &path)
    DllCall("gdiplus\GdipAddPathPolygon", "Ptr", path, "Ptr", buf, "Int", 4)
    DllCall("gdiplus\GdipSetClipPath", "Ptr", DG, "Ptr", path, "Int", 1)
    DllCall("gdiplus\GdipDeletePath", "Ptr", path)
    Loop 10 {
        o := (A_Index - 5.5) * 6
        Line(o - 20, -36, o + 16, 0, ARGB("8F5A22", 150), 0.9), Line(o + 20, -36, o - 16, 0, ARGB("8F5A22", 150), 0.9)
        Line(o - 19.4, -36, o + 16.6, 0, ARGB("F6C98A", 70), 0.5)
    }
    Box(-15, -36, 30, 6, 0, [ARGB("6B3F14", 90), ARGB("6B3F14", 0), 1])   ; тень под пломбиром
    Box(-15, -36, 7, 36, 0, [ARGB("FFFFFF", 45), ARGB("FFFFFF", 0), 0])   ; блик слева
    DllCall("gdiplus\GdipRestoreGraphics", "Ptr", DG, "UInt", st)
    Box(-16.5, -40, 33, 5.5, 2.75, [ARGB("F4C27C"), ARGB("C4823A"), 1])     ; бортик
    Line(-14.5, -39.2, 14.5, -39.2, ARGB("FFE2B0", 140), 0.6)
    ; пломбир: три витка завитка, тени снизу-справа, блики сверху-слева.
    ; v76: подтаивает - m от 0 до 1 и обратно за ~16 с: витки оседают и расплываются, хвостик опадает, капли тянутся
    cream := MINI ? [ARGB("FFF1F5"), ARGB("F4B4C8"), 2] : [ARGB("FFFFFF"), ARGB("DCE5F0"), 2]   ; мелкий - клубничный
    for i, L in [[-19, -55, 38, 18], [-15.5, -67, 31, 15.5], [-11, -77.5, 22, 13]] {
        sag := m * [1.5, 4, 6.5][i], wid := m * [4, 3.5, 3][i], shr := m * [2, 2.5, 3.2][i]
        L := [L[1] - wid / 2, L[2] + sag + shr, L[3] + wid, L[4] - shr]
        Ellipse(L[1] + 1.2, L[2] + 1.4, L[3], L[4], ARGB(MINI ? "D99AAE" : "9FB2C8", 90))
        Ellipse(L[1], L[2], L[3], L[4], cream)
        Arc(L[1] + L[3] * 0.12, L[2] + L[4] * 0.12, L[3] * 0.55, L[4] * 0.5, 200, 80, ARGB("FFFFFF", 230 - 60 * m), 1.1)
        Arc(L[1] + 1, L[2] + L[4] * 0.35, L[3] - 2, L[4] * 0.62, 20, 140, ARGB(MINI ? "E3A3B8" : "A9BBD0", 150), 0.8)
    }
    tail := []                                                         ; хвостик сверху: опадает и клонится набок
    for pt in [[-3.5, -74.5], [-1.5, -83], [3.5, -86.5], [6, -81], [3, -75]]
        tail.Push([pt[1] + (-74.5 - pt[2]) * m * 0.35, -74.5 + (pt[2] + 74.5) * (1 - 0.55 * m) + m * 6.5])
    FillCurve(tail, cream)
    Arc(-1 + m * 3, -85 + m * 11, 6, 5 * (1 - 0.4 * m), 200, 80, ARGB("FFFFFF", 255 - 90 * m), 0.8)
    ; капли по стаканчику: длиннее, чем сильнее подтаял, у каждой свой ритм
    for i, D in [[-11, 0.7, 900], [-2.5, 0.45, 1300], [8, 1, 700]] {
        dl := m * 13 * D[2] * (0.82 + 0.18 * Sin(t / D[3] + i * 2))
        if (dl < 0.6)
            continue
        Box(D[1], -40.5, 3.6, 4 + dl, 1.8, [cream[1], cream[2], 0])
        Ellipse(D[1] - 0.7, -38.4 + dl, 5, 5.4, cream)
        Ellipse(D[1] + 0.2, -37.6 + dl, 1.3, 1.3, ARGB("FFFFFF"))
    }
    if (m > 0.55) {                                                    ; сильно подтаял - с длинной капли срывается капелька
        fk := Mod(t, 1700) / 1700, fy := -24 + fk * fk * 24
        Ellipse(8.5, fy, 2.8, 3.4, [cream[1], cream[2], 2])
    }
}

MascotSnowman(t) {
    Ellipse(-32, -6, 64, 11, [ARGB("FFFFFF"), ARGB("BFD2E8"), 1])        ; сугроб
    ; ручки-веточки (правая иногда машет)
    wave := MW ? Sin(MSP) * 6 : (Mod(t, 6000) < 1500) ? Sin(t / 110) * 7 : 0   ; на ходу веточки машут в такт шагам
    br := ARGB("5C3B1E")
    ThickCurve([[-12.5, -55], [-22, -61], [-32, -68]], br, 1.9), ThickCurve([[-25, -63], [-28, -71]], br, 1.1), ThickCurve([[-29, -66], [-35, -66]], br, 0.9)
    ThickCurve([[12.5, -55], [22, -62 - wave * 0.5], [32, -69 - wave]], br, 1.9), ThickCurve([[25, -64 - wave * 0.6], [28, -73 - wave]], br, 1.1)
    ThickCurve([[29, -67 - wave], [35, -67 - wave]], br, 0.9)
    ; три снежных кома: свет слева-сверху, голубая тень справа-снизу, крупинки снега
    for BL in [[0, -21, 21], [0, -53, 15], [0, -78.5, 11]] {
        Ellipse(BL[1] - BL[3], BL[2] - BL[3], BL[3] * 2, BL[3] * 2, [ARGB("FFFFFF"), ARGB("AFC4DE"), 2])
        Ellipse(BL[1] - BL[3] * 0.8, BL[2] - BL[3] * 0.85, BL[3] * 1.1, BL[3] * 1.0, ARGB("FFFFFF", 150))
        Loop 6 {
            a := A_Index * 1.9 + BL[3], rr := BL[3] * (0.35 + 0.5 * Mod(A_Index * 0.37, 1))
            Ellipse(BL[1] + Cos(a) * rr - 0.5, BL[2] + Sin(a) * rr - 0.5, 1, 1, ARGB("9CB3CF", 110))
        }
    }
    coal := [ARGB("3A3A48"), ARGB("0F0F16"), 2]
    for yy in [-58, -49.5, -28, -17]                                   ; угольки
        FillCurve([[-1.8, yy - 1.4], [1.6, yy - 1.8], [2, yy + 1.2], [-1.2, yy + 1.8]], coal)
    if MascotBlink(t, 4200, 140) {                                     ; моргает (и на каждый клик)
        Line(-5.5, -81, -2.3, -81, ARGB("1A1A24"), 1.1), Line(2.3, -81, 5.5, -81, ARGB("1A1A24"), 1.1)
    } else {
        Ellipse(-5.4, -82.6, 3, 3.2, coal), Ellipse(2.4, -82.6, 3, 3.2, coal)
        Ellipse(-4.6, -82.2, 0.9, 0.9, ARGB("FFFFFF", 200)), Ellipse(3.2, -82.2, 0.9, 0.9, ARGB("FFFFFF", 200))
    }
    ; морковка (v77): раз в ~9 с шатается, падает в сугроб, лежит и снова вырастает на носу
    cp := Mod(t + 3000, 9000), cx := 0, cy := -77.65, ca := 0, cs := 1, gone := false
    if (cp >= 5500 && cp < 5900)
        ca := Sin((cp - 5500) / 35) * 14 * (cp - 5500) / 400               ; шатается
    else if (cp >= 5900 && cp < 6500)
        k := (cp - 5900) / 600, cx := k * 9, cy := -77.65 + k * k * 75.15, ca := k * 190, gone := true   ; летит вниз, кувыркаясь
    else if (cp >= 6500 && cp < 8500)
        cx := 9, cy := -2.5 - ((cp < 6700) ? Sin(3.14159 * (cp - 6500) / 200) * 2 : 0), ca := 190, gone := true   ; плюхнулась и лежит
            , cs := (cp > 8200) ? 1 - (cp - 8200) / 300 : 1                ; тает в снегу
    else if (cp >= 8500)
        cs := (cp - 8500) / 500                                            ; вырастает обратно
    if (cs > 0.03) {
        rs := RotBegin(cx, cy, ca)
        FillPoly([[0, -1.85 * cs], [0, 1.85 * cs], [11 * cs, 0.45 * cs]], [ARGB("FDBA74"), ARGB("EA580C"), 1])
        Line(3 * cs, -1.35 * cs, 3.2 * cs, 1.35 * cs, ARGB("C2410C", 160), 0.5), Line(6 * cs, -0.75 * cs, 6.1 * cs, 1.05 * cs, ARGB("C2410C", 160), 0.5)
        RotEnd(rs)
    }
    if gone                                                            ; без морковки - рот «о»
        Ellipse(-1.6, -75, 3.2, 3.8, ARGB("1A1A24"))
    else
        Loop 5                                                         ; улыбка угольками
            Ellipse(-4.6 + (A_Index - 1) * 2.3 - 0.6, -73 - Abs(A_Index - 3) * 0.7 - 0.6, 1.2, 1.2, ARGB("1A1A24"))
    ; шарф в полоску с бахромой
    c1 := MINI ? "60A5FA" : "EF4444", c2 := MINI ? "1D4ED8" : "B91C1C", c3 := MINI ? "3B82F6" : "DC2626", c4 := MINI ? "1E40AF" : "991B1B"   ; у мелкого шарф синий
    Box(-12.5, -69.5, 25, 5.2, 2.6, [ARGB(c1), ARGB(c2), 1])
    for xx in [-7, -1, 5]
        Box(xx, -69.5, 2, 5.2, 0, ARGB("FFFFFF", 200))
    sw := Sin(t / 450) * 2
    FillPoly([[4, -67], [9.5, -67], [10.5 + sw, -53], [5 + sw, -53]], [ARGB(c3), ARGB(c4), 1])
    Box(5 + sw * 0.8, -60, 5.2, 1.8, 0, ARGB("FFFFFF", 200))
    Loop 4
        Line(5.2 + sw + A_Index * 1.2, -53, 5.2 + sw + A_Index * 1.2, -50.5, ARGB(c3), 0.7)
    ; цилиндр с бликом
    Box(-14, -90.5, 28, 3.6, 1.8, [ARGB("3F3F55"), ARGB("111118"), 1])
    Box(-8.5, -106, 17, 16.5, 2, [ARGB("2A2A3A"), ARGB("0E0E16"), 0])
    Box(-8.5, -94.5, 17, 3, 0, ARGB(c3))
    Box(-6.8, -105, 2.2, 10, 1.1, ARGB("FFFFFF", 45))
}

MascotSakura(t) {
    Ellipse(-28, -6, 56, 11, [ARGB("86EFAC"), ARGB("15803D"), 1])        ; травка
    for p in [[-18, -1.5, "F9A8D4"], [-9, 0.5, "FBCFE8"], [12, -0.5, "F472B6"], [20, 1, "FBCFE8"]]   ; опавшие лепестки
        Ellipse(p[1] - 1.6, p[2] - 0.9, 3.2, 1.8, ARGB(p[3], 220))
    ; ствол с корой
    FillCurve([[-5.5, 0], [5.5, 0], [3.6, -20], [8.5, -40], [5.5, -43], [0.5, -30], [-5, -40], [-9, -38], [-3.2, -21]], [ARGB("8A5A3B"), ARGB("3F2416"), 0])
    for L in [[-2.5, -3, -1.5, -18], [1.5, -5, 2, -16], [3.5, -24, 6.5, -36], [-3, -25, -6, -35]]
        Line(L[1], L[2], L[3], L[4], ARGB("2A170D", 140), 0.6)
    br := ARGB("4A2C1C")
    ThickCurve([[4, -36], [11, -46], [17, -52]], br, 2.2), ThickCurve([[-4, -35], [-12, -45], [-18, -50]], br, 2.2)
    ThickCurve([[1, -42], [0, -55], [2, -64]], br, 1.8), ThickCurve([[8, -44], [6, -56]], br, 1.3)
    sw := Sin(t / 1400) * 2.6 + Sin(t / 520) * 0.7 + (MW ? -MW * 2.5 + Sin(MSP * 2) * 1.2 : 0)   ; на ходу крона отстаёт и трясётся
    ; крона: облачка цветов - светлые сверху, темнее снизу; сзади темнее, спереди светлее
    for i, c in [[0, -66, 15], [-14, -58, 12], [14, -59, 12], [-8, -76, 11], [9, -77, 11], [-21, -66, 8.5], [21, -67, 8.5]
        , [0, -83, 9], [-12, -48, 8], [13, -49, 8], [-4, -55, 10], [6, -70, 10]] {
        dx := sw * (1 + (-c[2] - 45) / 40)
        back := i <= 7
        Ellipse(c[1] - c[3] + dx, c[2] - c[3], c[3] * 2, c[3] * 2
            , MINI ? [ARGB(back ? "FBE4F0" : "FFFFFF"), ARGB(back ? "E89AC0" : "F9C6DE"), 1]   ; у мелкой крона светлее, почти белая
                   : [ARGB(back ? "F9A8D4" : "FFD6EA"), ARGB(back ? "DB2777" : "F472B6"), 1])
    }
    Loop 16 {                                                          ; отдельные цветочки поверх
        a := A_Index * 2.39, rr := 4 + Mod(A_Index * 7.3, 17)
        fx := Cos(a) * rr * 1.2 + sw * 1.5, fy := -66 + Sin(a) * rr * 0.9
        Flower(fx, fy, 1.9 + Mod(A_Index, 3) * 0.35, ["FFFFFF", "FFE4F1", "FBCFE8"][Mod(A_Index, 3) + 1])
    }
}

MascotPumpkin(t) {
    fl := 0.72 + 0.28 * Sin(t / 90) * Sin(t / 37 + 1)                 ; свеча внутри мерцает
    ; v77: раз в ~8 с широко улыбается и, пока улыбается, разгорается ярче
    sp := Mod(t + 1500, 8000), sm := (sp < 450) ? sp / 450 : (sp < 2600) ? 1 : (sp < 3050) ? 1 - (sp - 2600) / 450 : 0
    sm := sm * sm * (3 - 2 * sm)                                       ; плавно
    Ellipse(-44, -60, 88, 70, ARGB("FFB020", 30 * fl))                 ; тёплое свечение
    if (sm > 0.01)                                                     ; в улыбке - мягкий ореол: стопка кругов, к краю прозрачнее
        Loop 8 {
            f := 1.5 - A_Index * 0.11
            Ellipse(-44 * f, -25 - 35 * f, 88 * f, 70 * f, ARGB("FFC845", 16 * sm * (0.6 + 0.4 * fl)))
        }
    Ellipse(-30, -4, 60, 8, ARGB("000000", 60))
    ; хвостик и усик
    FillCurve([[-2.6, -41], [2.6, -41], [3.6, -48], [6.5, -53], [3.8, -54], [0.6, -49], [-2.2, -46]], [ARGB("84A94C"), ARGB("3F5A1E"), 0])
    Line(-0.5, -47, 2.5, -52, ARGB("C5D99A", 120), 0.5)
    ThickCurve([[3, -45], [10, -49], [13, -45], [10, -42], [8, -45]], ARGB("4D7C0F"), 0.8)
    Leaf(-6, -45, 5, -150, "65A30D")
    ; дольки: сзади тёмные, спереди светлее; бороздки и блики
    for L in [[-33, -38, 26, 37, 0.35], [7, -38, 26, 37, 0.35], [-26, -41, 26, 40, 0.15], [0, -41, 26, 40, 0.15], [-13, -42.5, 26, 42, 0]] {
        Ellipse(L[1], L[2], L[3], L[4], MINI   ; мелкая тыква пожелтее
            ? [MixARGB(ARGB("FDE68A"), ARGB("A16207"), L[5]), MixARGB(ARGB("F59E0B"), ARGB("854D0E"), L[5]), 2]
            : [MixARGB(ARGB("FDBA74"), ARGB("9A3412"), L[5]), MixARGB(ARGB("EA580C"), ARGB("7C2D12"), L[5]), 2])
        Arc(L[1] + L[3] * 0.18, L[2] + L[4] * 0.1, L[3] * 0.35, L[4] * 0.7, 160, 70, ARGB("FFEDD5", 90), 1)
    }
    Arc(-14, -42, 10, 41, 90, 180, ARGB("7C2D12", 110), 0.8), Arc(4, -42, 10, 41, 270, 180, ARGB("7C2D12", 110), 0.8)
    ; вырезанное лицо: край мякоти и свет изнутри
    glow := MixARGB(ARGB("F59E0B"), ARGB("FFF7D1"), Min(1, fl * 0.7 + sm * 0.45)), rim := MixARGB(ARGB("FCD34D"), ARGB("FFF3B0"), sm * 0.6)
    ey := MascotBlink(t, 5200, 140) ? -29.6 : -35 + sm * 2.2          ; моргает: глаза-треугольники сплющиваются в щёлки; в улыбке щурится
    eb := -28 - sm * 1.6                                               ; щёки поднимаются
    for F in [[[-13.5, eb], [-5, eb + sm * 0.8], [-9.2, ey]], [[5, eb + sm * 0.8], [13.5, eb], [9.2, ey]], [[-2, -23], [2, -23], [0, -26.5]]] {
        FillPoly(F, rim)
        mx := (F[1][1] + F[2][1] + F[3][1]) / 3, my := (F[1][2] + F[2][2] + F[3][2]) / 3, G := []
        for pt in F
            G.Push([pt[1] * 0.78 + mx * 0.22, pt[2] * 0.78 + my * 0.22 + 0.4])
        FillPoly(G, glow)
    }
    mouth := []                                                        ; в улыбке рот шире, уголки вверх, низ раскрывается
    for pt in [[-15, -18], [-10.5, -14], [-6.5, -17], [-2, -13], [2, -17], [6.5, -13], [10.5, -17], [15, -18], [11, -9.5], [6, -7.5], [0, -9.5], [-6, -7.5], [-11, -9.5]] {
        e := (pt[1] / 15) ** 2
        mouth.Push([pt[1] * (1 + 0.16 * sm), pt[2] - sm * e * 5.5 + ((pt[2] > -13) ? sm * 2.8 * (1 - e) : 0)])
    }
    FillPoly(mouth, rim)
    inner := []
    for pt in mouth
        inner.Push([pt[1] * 0.9, -13 + (pt[2] + 13) * 0.8 + 0.4])
    FillPoly(inner, glow)
    if (sm > 0.01)                                                     ; свет из прорезей ложится на кожуру
        Ellipse(-22, -40, 44, 38, ARGB("FFE08A", 50 * sm * fl))
}

; сработало комбо - края экрана мягко вспыхивают цветом темы
OvEdgeFlash(el, uw, uh, s) {
    a := 38 * (1 - el / 520) ** 1.6, c := OvCol(s), d := Min(48, uh * 0.08)   ; (до v55 - 75 и 70: слишком ярко)
    Box(0, 0, uw, d, 0, [ARGB(c, a), ARGB(c, 0), 1])
    Box(0, uh - d, uw, d, 0, [ARGB(c, 0), ARGB(c, a), 1])
    Box(0, 0, d, uh, 0, [ARGB(c, a), ARGB(c, 0), 0])
    Box(uw - d, 0, d, uh, 0, [ARGB(c, 0), ARGB(c, a), 0])
}

; тянка для слоя в игре: заранее уменьшенные копии (64 пикс.) - рисовать каждый кадр дёшево
OvTyan(i, cx, cy, size, ang := 0) {
    static cache := 0
    pool := TyanPool()
    if !pool.Length
        return
    if !cache {
        cache := []
        for t in pool {
            kk := 64 / Max(t[2], t[3]), sw := Max(1, Round(t[2] * kk)), sh := Max(1, Round(t[3] * kk)), sm := 0, sg := 0
            DllCall("gdiplus\GdipCreateBitmapFromScan0", "Int", sw, "Int", sh, "Int", 0, "Int", 0xE200B, "Ptr", 0, "Ptr*", &sm)
            DllCall("gdiplus\GdipGetImageGraphicsContext", "Ptr", sm, "Ptr*", &sg)
            DllCall("gdiplus\GdipSetInterpolationMode", "Ptr", sg, "Int", 7)
            DllCall("gdiplus\GdipSetPixelOffsetMode", "Ptr", sg, "Int", 4)
            DllCall("gdiplus\GdipDrawImageRectI", "Ptr", sg, "Ptr", t[1], "Int", 0, "Int", 0, "Int", sw, "Int", sh)
            DllCall("gdiplus\GdipDeleteGraphics", "Ptr", sg)
            cache.Push([sm, sw, sh])
        }
    }
    t := cache[Mod(Integer(i), cache.Length) + 1]
    kk := size / Max(t[2], t[3])
    rs := RotBegin(cx, cy, ang)
    DrawImg(t[1], -t[2] * kk / 2, -t[3] * kk / 2, t[2] * kk, t[3] * kk)
    RotEnd(rs)
}

ToggleGameFx() {
    global OVL := !OVL
    try IniWrite OVL ? 1 : 0, INI, "Main", "GameFx"
    Tip(OVL ? "Визуалы в игре включены" : "Визуалы в игре выключены")
    SetTimer OvTick, -1
    Invalidate()
}
SetGameFxSea(v) {
    global OVL_SEA := v, OVL := true                ; частицы OvTick пересоздаст сам (видит другую тему)
    try IniWrite v, INI, "Main", "GameFxSea"
    try IniWrite 1, INI, "Main", "GameFx"
    SetTimer OvTick, -1
    Invalidate()
}
SetGameFxAmt(j) {
    global OVL_AMT := j, OVL := true
    try IniWrite j, INI, "Main", "GameFxAmt"
    try IniWrite 1, INI, "Main", "GameFx"
    Invalidate()
}

; повернуть (и сжать по x) всё, что рисуется дальше, вокруг точки x, y; потом RotEnd
RotBegin(x, y, ang, sx := 1) {
    global rotDepth
    rotDepth += 1                                ; внутри поворота координаты свои - Vis не отсекает
    st := 0
    DllCall("gdiplus\GdipSaveGraphics", "Ptr", DG, "UInt*", &st)
    DllCall("gdiplus\GdipTranslateWorldTransform", "Ptr", DG, "Float", x, "Float", y, "Int", 0)
    DllCall("gdiplus\GdipRotateWorldTransform", "Ptr", DG, "Float", ang, "Int", 0)
    if (sx != 1)
        DllCall("gdiplus\GdipScaleWorldTransform", "Ptr", DG, "Float", (Abs(sx) < 0.15) ? 0.15 : sx, "Float", 1, "Int", 0)
    return st
}
RotEnd(st) {
    global rotDepth
    rotDepth := Max(0, rotDepth - 1)
    DllCall("gdiplus\GdipRestoreGraphics", "Ptr", DG, "UInt", st)
}

; лист: вытянутый с острыми концами, черенок и прожилка
Leaf(x, y, r, ang, col, sx := 1, al := 1) {
    if !Vis(y - r, 2 * r)
        return
    rs := RotBegin(x, y, ang, sx)
    FillCurve([[-r, 0], [-r * 0.15, -r * 0.55], [r, 0], [-r * 0.15, r * 0.55]], ARGB(col, 235 * al))
    Line(-r * 0.85, 0, r * 0.8, 0, ARGB(MixColor(col, "000000", 0.35), 160 * al), 0.7)
    Line(-r * 1.45, 0.3, -r * 0.9, 0, ARGB("7C4A1E", 220 * al), 0.9)
    RotEnd(rs)
}

; многоугольник с острыми углами
FillPoly(pts, col) {
    buf := Buffer(8 * pts.Length)
    for i, pt in pts
        NumPut("Float", pt[1], "Float", pt[2], buf, (i - 1) * 8)
    br := PtsBrush(pts, col)
    DllCall("gdiplus\GdipFillPolygon", "Ptr", DG, "Ptr", br, "Ptr", buf, "Int", pts.Length, "Int", 0)
    DllCall("gdiplus\GdipDeleteBrush", "Ptr", br)
}

; сердечко с центром x, y
Heart(x, y, r, col) {
    Ellipse(x - r, y - r * 0.85, r * 1.1, r * 1.1, col)
    Ellipse(x - r * 0.1, y - r * 0.85, r * 1.1, r * 1.1, col)
    FillPoly([[x - r * 0.93, y - r * 0.05], [x + r * 0.93, y - r * 0.05], [x, y + r * 1.05]], col)
}

; блёстка-звёздочка с четырьмя лучами
Star4(x, y, r, col) {
    k := r * 0.3
    FillPoly([[x, y - r], [x + k, y - k], [x + r, y], [x + k, y + k], [x, y + r], [x - k, y + k], [x - r, y], [x - k, y - k]], col)
}

; наклейки с тянками: все png из папки tyans (можно докинуть свои картинки с прозрачностью);
; на вкладке «Украшения» → «Какие тянки» можно убрать ненужных (Main/TyansOff - имена файлов через |)
global TYANS_OFF := "|" IniRead(INI, "Main", "TyansOff", "") "|"
global tyanPoolCache := 0

TyanOn(t) => !InStr(TYANS_OFF, "|" t[7] "|")

; только выбранные тянки (если вдруг выключены все - все)
TyanPool() {
    global tyanPoolCache
    if !tyanPoolCache {
        tyanPoolCache := []
        for t in AllTyans()
            if TyanOn(t)
                tyanPoolCache.Push(t)
        if !tyanPoolCache.Length
            tyanPoolCache := AllTyans()
    }
    return tyanPoolCache
}

ToggleTyan(name) {
    global TYANS_OFF, tyanPoolCache, needBg
    key := "|" name "|"
    if InStr(TYANS_OFF, key)
        TYANS_OFF := StrReplace(TYANS_OFF, key, "|")
    else {
        n := 0
        for t in AllTyans()
            n += TyanOn(t)
        if (n <= 1) {
            Tip("Хотя бы одна тянка должна остаться", "warn")
            return
        }
        TYANS_OFF := RTrim(TYANS_OFF, "|") key
    }
    tyanPoolCache := 0, needBg := true            ; фон с тянками перерисуется
    v := Trim(TYANS_OFF, "|")
    try (v = "") ? IniDelete(INI, "Main", "TyansOff") : IniWrite(v, INI, "Main", "TyansOff")
    Invalidate()
}

; все тянки из папки: [картинка, ш, в, маленькая копия, ш, в, имя файла]
AllTyans() {
    static pool := 0
    if !pool {
        pool := []
        Loop Files A_ScriptDir "\tyans\*.png"
            if (im := LoadImg(A_LoopFileFullPath)) {
                iw := 0, ih := 0
                DllCall("gdiplus\GdipGetImageWidth", "Ptr", im, "UInt*", &iw)
                DllCall("gdiplus\GdipGetImageHeight", "Ptr", im, "UInt*", &ih)
                ; маленькая копия (до 40 пикселей) - для падающих тянок: её рисовать каждый кадр в разы дешевле
                k := 40 / Max(iw, ih), sw := Max(1, Round(iw * k)), sh := Max(1, Round(ih * k)), sm := 0, sg := 0
                DllCall("gdiplus\GdipCreateBitmapFromScan0", "Int", sw, "Int", sh, "Int", 0, "Int", 0xE200B, "Ptr", 0, "Ptr*", &sm)
                DllCall("gdiplus\GdipGetImageGraphicsContext", "Ptr", sm, "Ptr*", &sg)
                DllCall("gdiplus\GdipSetInterpolationMode", "Ptr", sg, "Int", 7)
                DllCall("gdiplus\GdipSetPixelOffsetMode", "Ptr", sg, "Int", 4)
                DllCall("gdiplus\GdipDrawImageRectI", "Ptr", sg, "Ptr", im, "Int", 0, "Int", 0, "Int", sw, "Int", sh)
                DllCall("gdiplus\GdipDeleteGraphics", "Ptr", sg)
                pool.Push([im, iw, ih, sm, sw, sh, A_LoopFileName])
            }
    }
    return pool
}

; "случайное" 0..1: одно и то же для одного n, пока не сменился TYAN_SEED (иначе тянки прыгали бы при каждой перерисовке)
Rh(n) {
    v := Sin(n * 12.9898 + TYAN_SEED * 78.233) * 43758.5453
    return v - Floor(v)
}

; тянка номер i (по кругу из пула) с центром cx, cy, size - по большей стороне, ang - наклон
Tyan(i, cx, cy, size, ang := 0, alpha := 1) {
    pool := TyanPool()
    if !pool.Length
        return
    DrawTyanEntry(pool[Mod(Integer(i), pool.Length) + 1], cx, cy, size, ang, alpha)
}

; одна конкретная тянка (элемент AllTyans)
DrawTyanEntry(t, cx, cy, size, ang := 0, alpha := 1) {
    if !Vis(cy - size * 0.75, size * 1.5)
        return
    if (size * ZK <= 40)                          ; мелкая - из маленькой копии, сглаживание попроще
        t := [t[4], t[5], t[6]]
    k := size / Max(t[2], t[3])
    rs := RotBegin(cx, cy, ang)
    DllCall("gdiplus\GdipSetInterpolationMode", "Ptr", DG, "Int", (t.Length = 3) ? 6 : 7)
    if (alpha < 1) {                              ; полупрозрачная (на фоне) - через матрицу цвета
        attr := 0, cm := Buffer(100, 0)
        Loop 5
            NumPut("Float", 1, cm, (A_Index - 1) * 24)
        NumPut("Float", alpha, cm, 72)
        DllCall("gdiplus\GdipCreateImageAttributes", "Ptr*", &attr)
        DllCall("gdiplus\GdipSetImageAttributesColorMatrix", "Ptr", attr, "Int", 1, "Int", 1, "Ptr", cm, "Ptr", 0, "Int", 0)
        DllCall("gdiplus\GdipDrawImageRectRect", "Ptr", DG, "Ptr", t[1], "Float", -t[2] * k / 2, "Float", -t[3] * k / 2
            , "Float", t[2] * k, "Float", t[3] * k, "Float", 0, "Float", 0, "Float", t[2], "Float", t[3], "Int", 2, "Ptr", attr, "Ptr", 0, "Ptr", 0)
        DllCall("gdiplus\GdipDisposeImageAttributes", "Ptr", attr)
    } else
        DrawImg(t[1], -t[2] * k / 2, -t[3] * k / 2, t[2] * k, t[3] * k)
    RotEnd(rs)
}

; тянки в случайных местах карточки - под текстом и кнопками (рисуется сразу после фона карточки)
TyanUnder(x, y, w, h, seed) {
    if (Sea() != 5 || !Vis(y - 40, h + 60))
        return
    np := TyanPool().Length
    n := 1
    i1 := Floor(Rh(seed * 11.3) * 997)           ; вторая - всегда другая (раньше могли выпасть две одинаковые рядом)
    Loop n {                                     ; выглядывают из-за верхнего края (по половинке ширины на каждую)
        s := seed * 10 + A_Index
        size := 28 + Rh(s * 3.1) * 14
        cx := x + 190 + (A_Index - 1 + Rh(s * 7.7)) * (w - 214) / n   ; правее заголовка секции - не закрывают его
        cy := y - size * 0.22 + (Rh(s * 9.1) - 0.5) * 4
        Tyan((A_Index = 1) ? i1 : Mod(i1, np) + 1 + Floor(Rh(s * 11.3) * (np - 1)), cx, cy, size, (Rh(s * 13.7) - 0.5) * 36)
        if false
            Heart(cx + size * 0.45, cy - size * 0.35, 3.2, ARGB(["F472B6", "F9A8D4", "E879F9"][Floor(Rh(s * 17.9) * 3) + 1], 235))
    }
}

; цветочек из пяти лепестков
Flower(cx, cy, r, col) {
    Loop 5 {
        an := (A_Index * 72 - 90) * 0.0174533
        Ellipse(cx + Cos(an) * r * 0.72 - r * 0.62, cy + Sin(an) * r * 0.72 - r * 0.62, r * 1.24, r * 1.24, ARGB(col, 245))
    }
    Ellipse(cx - r * 0.38, cy - r * 0.38, r * 0.76, r * 0.76, ARGB("FDE68A"))
}

; украшение верхнего края карточки по сезону
Decor(x, y, w, seed, which := "") {          ; which - сезон (для плашек), иначе как у панели
    if !Vis(y - 40, 80)                          ; украшения по верхнему краю карточки
        return
    switch (which != "") ? which : Sea() {
        case 1: SnowCap(x, y, w, seed)
        case 2:                                       ; веточки с цветами сакуры
            Loop 2 {
                i := A_Index
                cx := x + 30 + Mod(seed * 97 + i * 151, Round(w - 90))
                Leaf(cx - 4, y + 1, 4.2, 200 + Mod(seed * 13, 30), "4ADE80")
                Leaf(cx + 22, y - 1, 3.8, -20 - Mod(seed * 7, 25), "22C55E")
                Flower(cx, y - 1, 3.6, "F9A8D4")
                Flower(cx + 9, y - 3.5, 3.2, "FFE4F1")
                Flower(cx + 17, y, 3.4, "F472B6")
            }
        case 3:                                       ; солнечный блик по краю и солнышко
            Box(x + 24, y - 0.8, (w - 48) / 2, 1.8, 0.9, [ARGB("FFD166", 0), ARGB("FFD166", 200), 0])
            Box(x + w / 2, y - 0.8, (w - 48) / 2, 1.8, 0.9, [ARGB("FFD166", 200), ARGB("FFD166", 0), 0])
            sx := x + 50 + Mod(seed * 67, Round(w - 140)), r0 := 4.6
            Loop 8 {
                an := A_Index * 45 * 0.0174533
                Line(sx + Cos(an) * (r0 + 1.6), y + Sin(an) * (r0 + 1.6), sx + Cos(an) * (r0 + 4.2), y + Sin(an) * (r0 + 4.2), ARGB("FFD166", 230), 1.3)
            }
            Ellipse(sx - r0, y - r0, r0 * 2, r0 * 2, [ARGB("FFF3C4"), ARGB("F59E0B"), 2])
        case 4:                                       ; опавшие листья на краю
            Loop 3 {
                i := A_Index
                cx := x + 22 + Mod(seed * 89 + i * 113, Round(w - 60))
                Leaf(cx, y - 1, 5 + Mod(seed + i, 3), Mod(seed * 41 + i * 77, 360)
                    , ["F97316", "DC2626", "EAB308", "EA580C", "B45309"][Mod(seed + i, 5) + 1])
            }
        case 5:
            Loop 0 {
                s := seed * 10 + A_Index
                Star4(x + 20 + Rh(s * 19.3) * (w - 40), y + (Rh(s * 21.1) - 0.5) * 6, 2.6 + Rh(s * 23.7) * 1.6, ARGB("FFFFFF", 230))
            }
    }
}

; шапка на аватарке по сезону
AvatarDecor(x, y, d) {
    switch Sea() {
        case 1:                                       ; новогодний колпак
            FillCurve([[x + 2, y + 6], [x + d * 0.42, y - 5], [x + d * 0.8, y - 7], [x + d + 5, y + 1], [x + d - 3, y + 5]], ARGB("E23B3B"))
            Box(x + 1, y + 3, d - 2, 5.5, 2.75, ARGB("FFFFFF", 250))
            Ellipse(x + d + 1.5, y - 2.5, 7, 7, ARGB("FFFFFF", 250))
        case 2:                                       ; венок из цветов
            Leaf(x + 2, y + 5, 3.6, 220, "4ADE80")
            Leaf(x + d - 2, y + 5, 3.6, -40, "4ADE80")
            for i, f in [[0.12, 0.30, "F9A8D4"], [0.32, 0.08, "FFFFFF"], [0.55, 0.02, "F472B6"], [0.78, 0.10, "FFE4F1"], [0.94, 0.32, "F9A8D4"]]
                Flower(x + d * f[1], y + d * f[2], 3.1, f[3])
        case 3:                                       ; соломенная шляпа
            Ellipse(x + 5, y - 6, d - 10, 13, [ARGB("F4D58D"), ARGB("D4A24C"), 1])
            Box(x + 5.5, y + 0.5, d - 11, 2.8, 1.4, ARGB("E63946"))
            Ellipse(x - 4, y + 2, d + 8, 7, [ARGB("F4D58D"), ARGB("C8933F"), 1])
        case 4:                                       ; берет и листик
            rs := RotBegin(x + d / 2, y + 2, -12)
            Ellipse(-d * 0.5, -5, d, 10, [ARGB("B23A1E"), ARGB("7F1D1D"), 1])
            Box(-1, -8, 2, 4, 1, ARGB("7F1D1D"))
            RotEnd(rs)
            Leaf(x + d - 1, y + 4, 4.6, 35, "EAB308")
        case 5:                                       ; кошачьи ушки и сердечко
            FillPoly([[x + 1, y + 9], [x + 2, y - 7], [x + 13, y + 1]], ARGB("CDBBD0"))
            FillPoly([[x + 3.5, y + 6.5], [x + 4.2, y - 2.5], [x + 10.5, y + 2]], ARGB("F9A8D4"))
            FillPoly([[x + d - 1, y + 9], [x + d - 2, y - 7], [x + d - 13, y + 1]], ARGB("CDBBD0"))
            FillPoly([[x + d - 3.5, y + 6.5], [x + d - 4.2, y - 2.5], [x + d - 10.5, y + 2]], ARGB("F9A8D4"))
            Heart(x + d - 1, y + d - 2, 4.2, ARGB("F472B6"))
    }
}

; ---------- мышь ----------
OnMessage(0x200, UiMove)      ; WM_MOUSEMOVE
OnMessage(0x201, UiDown)      ; WM_LBUTTONDOWN
OnMessage(0x203, UiDown)      ; WM_LBUTTONDBLCLK - быстрый второй клик тоже клик
OnMessage(0x202, UiUp)        ; WM_LBUTTONUP
OnMessage(0x204, UiRDown)     ; WM_RBUTTONDOWN
OnMessage(0x205, UiRUp)       ; WM_RBUTTONUP
OnMessage(0x20A, UiWheel)     ; WM_MOUSEWHEEL
OnMessage(0x2A3, UiLeave)     ; WM_MOUSELEAVE
OnMessage(0x20, UiCursor)     ; WM_SETCURSOR
OnMessage(0x232, UiMoved)     ; WM_EXITSIZEMOVE - панель перетащили: запомнить место
OnMessage(0x100, UiKey)       ; WM_KEYDOWN - поиск: Esc, Enter, стрелки, Backspace; Ctrl+F
OnMessage(0x102, UiChar)      ; WM_CHAR - буквы в поле поиска
OnMessage(0x6, UiAct)         ; WM_ACTIVATE - ушёл с панели - поиск закрывается

MsgXY(lParam, &ux, &uy) {
    ux := ((lParam << 48 >> 48) - OX) / ZK, uy := ((lParam << 32 >> 48) - OY) / ZK
}

UiMove(wParam, lParam, msg, hwnd) {
    global mouseIn, mouseX, mouseY, hoverId, hoverHint, PANEL_H, needSurface, gripY
    if (!uiReady || hwnd != g.Hwnd)
        return
    if (gripY != "") {                             ; тянем уголок - меняем высоту
        pt := Buffer(8)
        DllCall("GetCursorPos", "Ptr", pt)
        nh := Round(Min(Max(gripH0 + (NumGet(pt, 4, "Int") - gripY) / ZK, 440), MaxUiH()))
        if !GetKeyState("LButton", "P") {            ; отпустили где-то вне окна (Alt+Tab, спрятали) - уголок больше не тянем
            gripY := ""
            DllCall("ReleaseCapture")
            try IniWrite PANEL_H, INI, "Main", "PanelH"
            return 0
        }
        if (nh != UI_H) {
            PANEL_H := nh, needSurface := true
            Invalidate()
        }
        return 0
    }
    if (CP.drag != "") {                           ; тянут кружок в окошке «Свой цвет»
        if !GetKeyState("LButton", "P") {
            CP.drag := ""
            DllCall("ReleaseCapture")
            return 0
        }
        MsgXY(lParam, &ux, &uy)
        CPDragAt(ux, uy)
        return 0
    }
    if (MTG.drag != "") {
        if !GetKeyState("LButton", "P") {
            MtDrop()
            return 0
        }
        MsgXY(lParam, &ux, &uy)
        MtDragAt(ux)
        return 0
    }
    if (TRM.drag != "") {
        if !GetKeyState("LButton", "P") {
            TrDrop()
            return 0
        }
        MsgXY(lParam, &ux, &uy)
        TrDragAt(ux)
        return 0
    }
    if SLD.drag {                                  ; тянут ползунок размера шифтлока (Оформление › Шифтлок)
        if !GetKeyState("LButton", "P") {          ; отпустили где-то вне окна
            SlDragEnd()
            return 0
        }
        MsgXY(lParam, &ux, &uy)
        SlDragAt(ux)
        return 0
    }
    if KV.drag {                                   ; тянут клаву на мини-экране («Главная» › Клава и мышь)
        if !GetKeyState("LButton", "P") {          ; отпустили где-то вне окна
            KvDragEnd()
            return 0
        }
        MsgXY(lParam, &ux, &uy)
        KvDragAt(ux, uy)
        return 0
    }
    if !mouseIn {
        mouseIn := true
        tme := Buffer(24, 0)
        NumPut("UInt", 24, tme, 0), NumPut("UInt", 2, tme, 4), NumPut("Ptr", hwnd, tme, 8)
        DllCall("TrackMouseEvent", "Ptr", tme)
    }
    MsgXY(lParam, &ux, &uy)
    mouseX := ux, mouseY := uy
    ht := HitAt(ux, uy), nid := ht ? ht.id : ""
    if (nid != hoverId) {
        hoverId := nid, hoverHint := ht ? ht.hint : ""
        Invalidate()
    }
    return 0
}

UiLeave(wParam, lParam, msg, hwnd) {
    global mouseIn := false, hoverId, hoverHint
    if (hwnd = g.Hwnd && hoverId != "") {
        hoverId := "", hoverHint := ""
        Invalidate()
    }
}

UiDown(wParam, lParam, msg, hwnd) {
    global pressId, gripY, gripH0
    if (!uiReady || hwnd != g.Hwnd)
        return
    MsgXY(lParam, &ux, &uy)
    ht := HitAt(ux, uy)
    pressId := ""
    if (ffEdit != "" && !(ht && ht.id = "fld_" ffEdit))   ; клик мимо поля на вкладке "Флаги" - набранное сохраняется
        FFBlur()
    if !ht
        return 0
    if (ht.id = "drag") {                          ; за шапку/подвал - перетаскивать окно (на весь экран - некуда)
        if (msg = 0x203 && uy < HDR_H)             ; двойной клик по шапке - на весь экран / обратно
            SetTimer ToggleFull, -1
        else if !FULL
            PostMessage 0xA1, 2, 0, , "ahk_id " hwnd   ; WM_NCLBUTTONDOWN, HTCAPTION
        return 0
    }
    if (ht.id = "cp_sv" || ht.id = "cp_hue") {     ; «Свой цвет»: кружок прыгает под мышь и дальше тянется
        CP.drag := SubStr(ht.id, 4)
        DllCall("SetCapture", "Ptr", hwnd)
        CPDragAt(ux, uy)
        return 0
    }
    if (ht.id = "kvpos" && IsObject(KVP)) {        ; клава на мини-экране: взял за неё - тянется за то место, мимо - прыгает центром под мышь
        p := KVP, inK := ux >= p.kx && ux < p.kx + p.kw && uy >= p.ky && uy < p.ky + p.kh
        KV.offx := inK ? ux - p.kx : p.kw / 2, KV.offy := inK ? uy - p.ky : p.kh / 2
        KV.drag := true
        DllCall("SetCapture", "Ptr", hwnd)
        KvDragAt(ux, uy)
        return 0
    }
    if (ht.id = "mtl") {                           ; монтаж: дорожки
        DllCall("SetCapture", "Ptr", hwnd)
        MtGrab(ux, uy)
        return 0
    }
    if (ht.id = "trbar") {                         ; обрезка ролика: ручки начала и конца или место просмотра
        DllCall("SetCapture", "Ptr", hwnd)
        TrGrab(ux)
        return 0
    }
    if (ht.id = "slsz") {                          ; ползунок размера шифтлока: ручка прыгает под мышь и дальше тянется
        SLD.drag := true
        DllCall("SetCapture", "Ptr", hwnd)
        SlDragAt(ux)
        return 0
    }
    if (ht.id = "grip" && !FULL) {
        pt := Buffer(8)
        DllCall("GetCursorPos", "Ptr", pt)
        gripY := NumGet(pt, 4, "Int"), gripH0 := UI_H
        DllCall("SetCapture", "Ptr", hwnd)
        return 0
    }
    pressId := ht.id
    return 0                                       ; (v51-v62 тут были искорки от клика по кнопке; с v63 убраны по просьбе)
}

UiUp(wParam, lParam, msg, hwnd) {
    global pressId, gripY
    if (!uiReady || hwnd != g.Hwnd)
        return
    if (gripY != "") {
        gripY := ""
        DllCall("ReleaseCapture")
        try IniWrite PANEL_H, INI, "Main", "PanelH"
        Invalidate()
        return 0
    }
    if (CP.drag != "") {
        CP.drag := ""
        DllCall("ReleaseCapture")
        Invalidate()
        return 0
    }
    if KV.drag {
        KvDragEnd()
        return 0
    }
    if (MTG.drag != "") {
        MtDrop()
        return 0
    }
    if (TRM.drag != "") {
        TrDrop()
        return 0
    }
    if SLD.drag {
        SlDragEnd()
        return 0
    }
    MsgXY(lParam, &ux, &uy)
    ht := HitAt(ux, uy), id := pressId
    pressId := ""
    if (ht && ht.id = id && ht.fn)                 ; отпустили на той же кнопке - нажатие
        SetTimer ht.fn, -1                         ; само действие - уже не в обработчике сообщения
    return 0
}

global rPressId := ""
UiRDown(wParam, lParam, msg, hwnd) {
    global rPressId
    if (!uiReady || hwnd != g.Hwnd)
        return
    MsgXY(lParam, &ux, &uy)
    ht := HitAt(ux, uy), rPressId := ht ? ht.id : ""
    return 0
}
UiRUp(wParam, lParam, msg, hwnd) {
    global rPressId
    if (!uiReady || hwnd != g.Hwnd)
        return
    MsgXY(lParam, &ux, &uy)
    ht := HitAt(ux, uy), id := rPressId, rPressId := ""
    if (ht && ht.rfn && ht.id = id)                ; нажали и отпустили на той же кнопке (автоклик мог нажать в игре, а отпустить тут)
        SetTimer ht.rfn, -1
    return 0
}

UiWheel(wParam, lParam, msg, hwnd) {
    if (!uiReady || hwnd != g.Hwnd)
        return
    delta := wParam << 32 >> 48
    if (wParam & 0x8) {                            ; Ctrl + колесо - размер панели (на весь экран размер свой)
        if !FULL
            SetScale(Round(SCALE / 5) * 5 + (delta > 0 ? 5 : -5))
        return 0
    }
    if (MODAL != "" || searchOpen)                 ; под окошком и списком поиска вкладку не крутить
        return 0
    scrollTo[curTab] := Max(0, Min(scrollTo[curTab] - delta / 120 * 64, Max(0, contentH - ViewH())))
    Invalidate()
    return 0
}

UiCursor(wParam, lParam, msg, hwnd) {
    if (!uiReady || hwnd != g.Hwnd || (lParam & 0xFFFF) != 1)   ; 1 - HTCLIENT
        return
    ht := HitAt(mouseX, mouseY)
    id := (gripY != "" || (ht && ht.id = "grip")) ? 32645 : (KV.drag || (ht && ht.id = "kvpos")) ? 32646
        : (SLD.drag || (ht && (ht.fn || ht.id = "slsz"))) ? 32649 : 32512   ; ↕ / ✥ (клава на мини-экране) / рука (и ползунок шифтлока) / стрелка
    DllCall("SetCursor", "Ptr", DllCall("LoadCursor", "Ptr", 0, "Ptr", id, "Ptr"))
    return true
}

UiMoved(wParam, lParam, msg, hwnd) {
    if (!uiReady || hwnd != g.Hwnd || FULL || DllCall("IsIconic", "Ptr", hwnd))
        return
    WinGetPos(&wx, &wy, , , "ahk_id " hwnd)
    try IniWrite wx, INI, "Main", "PosX"
    try IniWrite wy, INI, "Main", "PosY"
}

; ---------- действия панели ----------
SetTab(i, *) {
    global curTab := i, FF_LOADED
    CancelCapture()
    FFBlur()
    if (i = 4 || i = 7)                           ; флаги / лаунчер могли поменять в Fishstrap - перечитать
        FF_LOADED := false
    try IniWrite i, INI, "Main", "Tab"
    Invalidate()
}

TogglePin(*) {
    global PIN := !PIN
    WinSetAlwaysOnTop PIN, g
    FullTop()
    try IniWrite PIN ? 1 : 0, INI, "Main", "Pin"
    Invalidate()
}

; на весь экран (кнопка в шапке, F11, двойной клик по шапке) и обратно - на прежнее место.
; Окно растягивается на весь монитор, где стоит панель; панель увеличивается и встаёт по центру,
; фон и всё, что падает, - на весь экран. Не запоминается: при следующем запуске - обычное окно.
ToggleFull(*) {
    global FULL, preFull, ulwPt, needSurface, partsSea, gripY, sizeStale
    if !uiReady
        return
    if !PanelShown()
        ShowPanel()
    if (gripY != "") {                             ; тянули уголок - бросить
        gripY := ""
        DllCall("ReleaseCapture")
    }
    needSurface := true, sizeStale := true         ; раньше размеров: см. Compose
    if !FULL {
        WinGetPos(&wx, &wy, &ww, &wh, g.Hwnd)
        preFull := [wx, wy, ww, wh]
        FULL := true
        ComputeSize()                              ; узнать монитор и его угол (окно ещё на старом месте)
        ulwPt := [FS_X, FS_Y]
    } else {
        FULL := false
        ComputeSize()                              ; размеры обычного окна - для частиц (Frame пересоздаст их раньше холста)
        ulwPt := IsObject(preFull) ? preFull : [FS_X + 40, FS_Y + 40]
    }
    needSurface := true, sizeStale := true, partsSea := -1   ; холст другого размера, частицы - заново по новому холсту
    Invalidate()
    if FULL {
        try WinActivate g                          ; чтобы сразу работали Esc / F11
        FullTop()
    } else if !PIN
        try WinSetAlwaysOnTop 0, g
}

SetSeason(v) {
    global SEASON := v                           ; частицы и фон Frame пересоздаст сам (видит, что оформление другое)
    if (v = 5)                                   ; ещё раз "Тянки" - раскидать их заново
        global TYAN_SEED := Random(1, 99999), needBg := true
    try IniWrite v, INI, "Main", "Season"
    try IniDelete INI, "Main", "Festive"
    Invalidate()
}

SetScale(v) {
    global SCALE, S, needSurface
    v := Min(300, Max(50, v))
    if (v = SCALE)
        return
    SCALE := v, S := v / 100
    try IniWrite v, INI, "Main", "Scale"
    needSurface := true
    Invalidate()
}

SetDim(j) {
    global DIM := j, needBg := true
    try IniWrite j, INI, "Main", "Dim"
    Invalidate()
}

SetOpacity(p) {
    global OPAC := p
    try IniWrite p, INI, "Main", "Opacity"
    Invalidate()
}

SetAccent(c, *) {
    global ACC_USR := c, ACCENT := UiAcc(c), needBg := true
    AccentDerive()
    if (c = DEF_ACCENT) {
        try IniDelete INI, "Main", "Accent"
    } else {
        try IniWrite c, INI, "Main", "Accent"
    }
    SetTimer SlAccent, -300
    Invalidate()
}

; RRGGBB <-> COLORREF (в Windows порядок BBGGRR)
RGB2CR(c) => (Integer("0x" SubStr(c, 5, 2)) << 16) | (Integer("0x" SubStr(c, 3, 2)) << 8) | Integer("0x" SubStr(c, 1, 2))
CR2RGB(cr) => Format("{:02X}{:02X}{:02X}", cr & 0xFF, (cr >> 8) & 0xFF, (cr >> 16) & 0xFF)

; свой цвет - своё тёмное окошко поверх панели (с v79; раньше - белое окно выбора цвета Windows):
; квадрат (насыщенность / яркость), полоска оттенка, готовые цвета, было/стало, цвет из буфера
global CP := {h: 0, s: 0, v: 0, old: "", drag: "", to: ""}   ; to: "" - цвет макро, "fall" / "trail" - цвет в игре
PickAccentCustom() {
    CPLoad(ACC_USR)
    CP.old := ACC_USR, CP.drag := "", CP.to := ""
    CancelCapture()
    ShowModal("color")
}
PickFxCustom(which) {
    c := (which = "trail") ? TR_COL : FX_COL
    if (c = "")
        c := GACC ? ACC_USR : OvCol(OVL_SEA)
    CPLoad(c)
    CP.old := c, CP.drag := "", CP.to := which
    CancelCapture()
    ShowModal("color")
}
CPLoad(c) {
    hsv := RGB2HSV(c)
    CP.h := hsv[1], CP.s := hsv[2], CP.v := hsv[3]
}
CPCol() => HSV2RGB(CP.h, CP.s, CP.v)
CPSet(c, *) {
    CPLoad(c)
    Invalidate()
}
CPDone() {
    c := CPCol()
    CloseModal()
    (CP.to = "") ? SetAccent(c) : SetFxCol(CP.to, c)
}
CPPaste() {
    clip := ""
    try clip := A_Clipboard
    if RegExMatch(clip, "#?\b([0-9A-Fa-f]{6})\b", &m)
        CPSet(StrUpper(m[1]))
    else
        Tip("В буфере нет цвета вида #8B5CF6")
}
; тянут кружок в квадрате или на полоске (UiDown / UiMove)
CPDragAt(ux, uy) {
    for ht in HITS
        if (ht.id = "cp_" CP.drag) {
            k := Min(1, Max(0, (ux - ht.x) / ht.w))
            if (CP.drag = "sv")
                CP.s := k, CP.v := 1 - Min(1, Max(0, (uy - ht.y) / ht.h))
            else
                CP.h := k * 359.9
            Invalidate()
            return
        }
}
; h 0-360, s и v 0-1 -> RRGGBB
HSV2RGB(h, s, v) {
    h := Mod(h, 360), c := v * s, x := c * (1 - Abs(Mod(h / 60, 2) - 1)), m := v - c
    t := [[c, x, 0], [x, c, 0], [0, c, x], [0, x, c], [x, 0, c], [c, 0, x]][Floor(h / 60) + 1]
    return Format("{:02X}{:02X}{:02X}", Round((t[1] + m) * 255), Round((t[2] + m) * 255), Round((t[3] + m) * 255))
}
RGB2HSV(c) {
    r := Integer("0x" SubStr(c, 1, 2)) / 255, gr := Integer("0x" SubStr(c, 3, 2)) / 255, bl := Integer("0x" SubStr(c, 5, 2)) / 255
    mx := Max(r, gr, bl), d := mx - Min(r, gr, bl), h := 0
    if (d > 0) {
        if (mx = r)
            h := 60 * Mod((gr - bl) / d + 6, 6)
        else if (mx = gr)
            h := 60 * ((bl - r) / d + 2)
        else
            h := 60 * ((r - gr) / d + 4)
    }
    return [h, mx ? d / mx : 0, mx]
}
; полоска всех оттенков (красный - жёлтый - зелёный - голубой - синий - розовый - красный)
HueBar(x, y, w, h) {
    path := RRPath(x, y, w, h, h / 2), br := 0, rc := Buffer(16), cols := Buffer(28), pos := Buffer(28)
    NumPut("Float", x, "Float", y, "Float", w, "Float", h, rc)
    DllCall("gdiplus\GdipCreateLineBrushFromRect", "Ptr", rc, "UInt", 0xFFFF0000, "UInt", 0xFFFF0000, "Int", 0, "Int", 3, "Ptr*", &br)
    for i, c in ["FF0000", "FFFF00", "00FF00", "00FFFF", "0000FF", "FF00FF", "FF0000"]
        NumPut("UInt", ARGB(c), cols, (i - 1) * 4), NumPut("Float", (i - 1) / 6, pos, (i - 1) * 4)
    DllCall("gdiplus\GdipSetLinePresetBlend", "Ptr", br, "Ptr", cols, "Ptr", pos, "Int", 7)
    DllCall("gdiplus\GdipFillPath", "Ptr", DG, "Ptr", br, "Ptr", path)
    DllCall("gdiplus\GdipDeleteBrush", "Ptr", br)
    DllCall("gdiplus\GdipDeletePath", "Ptr", path)
}
DrawColorModal() {
    c := CPCol(), cl := MixColor(c, "FFFFFF", 0.45), hc := HSV2RGB(CP.h, 1, 1)
    x := (UI_W - 332) // 2, w := 332, h := 398, y := Round((UI_H - h) / 2)
    Box(x, y, w, h, 18, ARGB(CARD))
    GlassCard(x, y, w, h, 18, [ARGB(cl, 210), ARGB(c, 50), 1], 1.3)
    Ellipse(x + 16, y + 16, 44, 44, ARGB(c, 50))                       ; шапка: кружок с новым цветом
    Ellipse(x + 21, y + 21, 34, 34, [ARGB(MixColor(c, "FFFFFF", 0.2)), ARGB(c), 2])
    Txt("Свой цвет", x + 68, y + 16, w - 84, 26, [ARGB("FFFFFF"), ARGB(cl), 0], 16, 1)
    Txt((CP.to = "trail") ? "след за мышкой в игре" : (CP.to = "fall") ? "то, что падает в игре" : "кнопки, подсветка и рамка панели", x + 68, y + 40, w - 84, 18, ARGB(TEXT3), 11)
    ; квадрат: слева бледнее, справа ярче, книзу темнее
    sx := x + 16, sy := y + 72, sw := w - 32, sh := 140
    Box(sx, sy, sw, sh, 10, [ARGB("FFFFFF"), ARGB(hc), 0])
    Box(sx, sy, sw, sh, 10, [ARGB("000000", 0), ARGB("000000"), 1], ARGB("FFFFFF", 40), 1)
    AddHit(sx, sy, sw, sh, "cp_sv", () => 0, "Тяни: левее — бледнее, ниже — темнее")
    px := sx + CP.s * sw, py := sy + (1 - CP.v) * sh
    EllipseLine(px - 8.5, py - 8.5, 17, 17, ARGB("000000", 90), 2.5)
    Ellipse(px - 7, py - 7, 14, 14, ARGB(c))
    EllipseLine(px - 7, py - 7, 14, 14, ARGB("FFFFFF"), 2)
    ; полоска оттенка
    hy := sy + sh + 14, hh := 14
    HueBar(sx, hy, sw, hh)
    AddHit(sx - 6, hy - 7, sw + 12, hh + 14, "cp_hue", () => 0, "Тяни: какой цвет")
    kx := sx + CP.h / 360 * sw, ky := hy + hh / 2
    EllipseLine(kx - 10.5, ky - 10.5, 21, 21, ARGB("000000", 90), 2.5)
    Ellipse(kx - 9, ky - 9, 18, 18, ARGB(hc))
    EllipseLine(kx - 9, ky - 9, 18, 18, ARGB("FFFFFF"), 2.2)
    ; готовые цвета
    gy := hy + hh + 18, gap := (sw - 4 - 22) / (SWATCHES.Length - 1)
    for j, sc in SWATCHES
        Swatch("cpp" j, sx + 2 + (j - 1) * gap, gy, 22, sc, sc = c, CPSet.Bind(sc), "Взять этот цвет и подправить")
    ; было / стало, код цвета, из буфера
    ry := gy + 22 + 16
    Box(sx, ry, 40, 30, 8, ARGB(CP.old), ARGB("FFFFFF", 50), 1)
    AddHit(sx, ry, 40, 30, "cp_old", CPSet.Bind(CP.old), "Было — клик, чтобы вернуть")
    Box(sx + 44, ry, 40, 30, 8, ARGB(c), ARGB("FFFFFF", 90), 1.2)
    Txt("#" c, sx + 94, ry, 110, 30, ARGB(TEXT1), 12.5, 1, 0, "Consolas")
    Btn("cphex", sx + sw - 112, ry, 112, 30, "Из буфера", () => CPPaste(), "Вставить скопированный цвет вида #8B5CF6")
    by := ry + 30 + 18, bw := (w - 32 - 8) / 2
    Btn("cpno", x + 16, by, bw, 38, "Отмена", () => CloseModal(), "Оставить как было (Esc)")
    global ACCENT, ACC_HI, ON_ACC                  ; «Готово» - уже новым цветом (на время одной кнопки)
    sa := ACCENT, sh2 := ACC_HI, so := ON_ACC, ACCENT := c, ACC_HI := MixColor(c, "FFFFFF", 0.2), ON_ACC := OnAccFor(c)
    Btn("cpok", x + 16 + bw + 8, by, bw, 38, "Готово", () => CPDone(), "Поставить этот цвет (Enter)", "primary")
    ACCENT := sa, ACC_HI := sh2, ON_ACC := so
}

; окно выбора цвета Windows: init - RRGGBB; вернёт выбранный RRGGBB или "" (отмена). С v79 не используется
ChooseColorDlg(init) {
    static cust := 0
    CancelCapture()
    if !cust {
        cust := Buffer(64, 0)
        for i, c in SWATCHES
            if (i <= 16)
                NumPut("UInt", RGB2CR(c), cust, (i - 1) * 4)
    }
    cc := Buffer(9 * A_PtrSize, 0)               ; CHOOSECOLORW
    NumPut("UInt", cc.Size, cc, 0)
    NumPut("Ptr", g.Hwnd, cc, A_PtrSize)
    NumPut("UInt", RGB2CR(init), cc, 3 * A_PtrSize)
    NumPut("Ptr", cust.Ptr, cc, 4 * A_PtrSize)
    NumPut("UInt", 0x3, cc, 5 * A_PtrSize)       ; CC_RGBINIT | CC_FULLOPEN
    return DllCall("comdlg32\ChooseColorW", "Ptr", cc) ? CR2RGB(NumGet(cc, 3 * A_PtrSize, "UInt")) : ""
}

PickBg() {
    global needBg
    WorkStop()
    CancelCapture()          ; иначе в окне выбора файла не печатается (назначение клавиши глотает все нажатия)
    g.Opt("+OwnDialogs")
    f := FileSelect(1, , "Картинка для фона панели", "Картинки (*.png; *.jpg; *.jpeg; *.bmp; *.gif)")
    if (f = "")
        return
    SplitPath f, , , &ext
    dst := A_ScriptDir "\custom-bg." ext
    if (f != dst) {          ; копия рядом со скриптом - чтобы фон не пропал, если исходник удалят
        try {
            FileCopy f, dst ".tmp", true
            Loop Files A_ScriptDir "\custom-bg.*"
                if (A_LoopFileFullPath != dst ".tmp")
                    FileDelete A_LoopFileFullPath
            FileMove dst ".tmp", dst, true
        } catch {
            MsgBox "Не получилось скопировать картинку рядом со скриптом.", "PomiTrap", "Icon! Owner" g.Hwnd
            return
        }
    }
    try IniWrite "custom-bg." ext, INI, "Main", "Bg"
    needBg := true
    Invalidate()
}

; родной фон, фиолетовый цвет, среднее затемнение
ResetLook() {
    global ACC_USR := DEF_ACCENT, ACCENT := DEF_ACCENT, DIM := 2, needBg := true
    CancelCapture()
    AccentDerive()
    for key in ["Accent", "Bg", "Dim", "BtnColor"]
        try IniDelete INI, "Main", key
    Loop Files A_ScriptDir "\custom-bg.*"
        try FileDelete A_LoopFileFullPath
    SetTimer SlAccent, -300
    Invalidate()
}

; общий выключатель: клавиша (F4) или большая кнопка вверху
MasterDown(*) {
    ; зажатая клавиша повторяет нажатия - иначе макрос мигал бы вкл/выкл, пока держишь
    if KeyRepeat("mt")
        return
    ToggleMaster()
}

ToggleMaster() {
    global MASTER := !MASTER
    try IniWrite MASTER ? 1 : 0, INI, "Main", "Master"
    Snd(MASTER ? "on" : "off")
    if !MASTER {
        StopSpam()
        StopClick()
        StopCombos()
    }
    ApplyBinds()
    Tip(MASTER ? "PomiTrap: ВКЛ" : "PomiTrap: выкл")
    Invalidate()
}

; третья кнопка (теперь тумблер в карточке): отключить строку целиком / включить обратно
ToggleOff(row, *) {
    OFF[row] := !OFF[row]
    try IniWrite OFF[row] ? 1 : 0, INI, "Off", row
    if (row = "s")
        StopSpam()
    if (row = "c")
        StopClick()
    if (SubStr(row, 1, 1) = "m" && OFF[row])
        StopCombos()
    ReleaseHolds()                         ; отпускание клавиши уже не поймаем - сбрасываем "зажата"
    ApplyBinds()
    UpdateUI()
    Snd(OFF[row] ? "off" : "on")           ; бинд включили/выключили - слышно
}

; ---------- профили биндов ----------
; Текущий профиль живёт в [Binds]/[Off] (как раньше), при смене он сохраняется в [ProfileN],
; а новый берётся из своего [ProfileN]. Профиль, который ещё ни разу не открывали, - копия текущего.
SetProfile(n) {
    global PROF
    if (n = PROF || n < 1 || n > 3)
        return
    CancelCapture()
    StopSpam()
    StopClick()
    StopCombos()
    sec := "Profile" PROF
    for k in DEFAULTS
        if !InList(PROF_GLOBAL, k)
            try IniWrite B[k], INI, sec, k
    for r, v in OFF
        try IniWrite v ? 1 : 0, INI, sec, "off_" r
    sec := "Profile" n
    if (IniRead(INI, sec, "m1h", "") != "") {
        for k, v in DEFAULTS
            if !InList(PROF_GLOBAL, k)
                B[k] := IniRead(INI, sec, k, v)
        rows := []
        for r in OFF
            rows.Push(r)
        for r in rows
            OFF[r] := (IniRead(INI, sec, "off_" r, 0) = "1")
        FixB()
        FixConflicts()
    }
    PROF := n
    try IniWrite n, INI, "Main", "Profile"
    for r, v in OFF
        try IniWrite v ? 1 : 0, INI, "Off", r
    ReleaseHolds()
    BindsChanged()
    Snd("prof")
    Tip("Профиль: " PROF_NAMES[n], "prof")
    Invalidate()
}

; кнопка строки совпала с общей (вкл/выкл, спрятать...) - у строки убираем
FixConflicts() {
    seen := Map()                                 ; две строки на одной кнопке - вторая теряет кнопку
    for tr in ["m1t", "m2t", "m3t", "st", "ct"]
        if (B[tr] != "") {
            if seen.Has(B[tr])
                B[tr] := "", B[tr "n"] := ""
            else
                seen[B[tr]] := true
        }
    for tr in TRIGGERS                            ; бинд профиля важнее клавиши записи
        if (tr != "rt" && B["rt"] != "" && B[tr] = B["rt"])
            B["rt"] := "", B["rtn"] := ""
    for tr in TRIGGERS
        if (!InList(PROF_GLOBAL, tr) && B[tr] != "")
            for gk in ["mt", "ht", "xt", "pt"]
                if (B[gk] = B[tr]) {
                    B[tr] := "", B[tr "n"] := ""
                    break
                }
}

RenameProfile(i) {
    CancelCapture(), WorkStop()
    g.Opt("+OwnDialogs")
    r := InputBox("Название профиля (например, фрукт), до 14 букв:", "PomiTrap", "w320 h130", PROF_NAMES[i])
    if (r.Result != "OK")
        return
    v := Trim(SubStr(Trim(r.Value), 1, 14))
    PROF_NAMES[i] := (v = "") ? "Профиль " i : v
    if (v = "") {
        try IniDelete INI, "Main", "ProfName" i
    } else {
        try IniWrite v, INI, "Main", "ProfName" i
    }
    Invalidate()
}

; ---------- поделиться биндами: код в буфер обмена ----------
; "pomimakro-binds:" + base64 строк k=v (бинды текущего профиля без общих клавиш + какие строки отключены)
ExportBinds() {
    s := ""
    for k in DEFAULTS
        if !InList(PROF_GLOBAL, k)
            s .= k "=" B[k] "`n"
    for r, v in OFF
        s .= "off_" r "=" (v ? 1 : 0) "`n"
    try A_Clipboard := "PomiTrap-binds:" B64Enc(s)
    catch
        return Tip("Буфер обмена занят — попробуй ещё раз", "warn")
    Tip("Код скопирован — кинь другу")
}

ImportBinds() {
    CancelCapture()
    clip := ""
    try clip := A_Clipboard
    if !RegExMatch(clip, "i)(?:pomimakro|PomiTrap)-binds:([A-Za-z0-9+/=]+)", &m)   ; старые коды (pomimakro-) тоже
        return Tip("Сначала скопируй код биндов", "warn")
    data := Map()
    for ln in StrSplit(B64Dec(m[1]), "`n", "`r")
        if (p := InStr(ln, "="))
            data[SubStr(ln, 1, p - 1)] := SubStr(ln, p + 1)
    if !data.Has("m1h")
        return Tip("Код битый — попроси скинуть ещё раз", "warn")
    WorkStop()
    g.Opt("+OwnDialogs")
    if (MsgBox("Заменить бинды профиля «" PROF_NAMES[PROF] "» на те, что в коде?", "PomiTrap", "YesNo Icon? 0x40000") != "Yes")
        return
    StopSpam()
    StopClick()
    StopCombos()
    for k, v in DEFAULTS {
        if (InList(PROF_GLOBAL, k) || !data.Has(k))
            continue
        val := data[k]
        isName := (SubStr(k, -1) = "n") && DEFAULTS.Has(SubStr(k, 1, -1))
        ; клавиши - только такие, какие даёт назначение (sc02C, vk41, боковушки, колёсико): иначе чужой код
        ; мог повесить комбо на ЛКМ (клики везде пропадали бы) или спамить Win/Sleep
        isKey := InList(["m1t", "m2t", "m3t", "st", "ct", "m1a", "m1b", "m2a", "m2b", "m3a", "m3b", "sk"], k)
        ok := isName ? (StrLen(val) <= 24 && !InStr(val, "`n"))
            : isKey ? RegExMatch(val, "i)^(sc[0-9a-f]{3}|vk[0-9a-f]{2}|XButton[12]|MButton)?$")
            : RegExMatch(val, "^[A-Za-z0-9]{0,12}$")          ; скорости/режимы - их ещё проверит FixB
        if ok
            B[k] := val
    }
    rows := []
    for r in OFF
        rows.Push(r)
    for r in rows
        if data.Has("off_" r) {
            OFF[r] := (data["off_" r] = "1")
            try IniWrite OFF[r] ? 1 : 0, INI, "Off", r
        }
    FixB()
    FixConflicts()
    ReleaseHolds()
    BindsChanged()
    Tip("Бинды вставлены в «" PROF_NAMES[PROF] "»", "prof")
    Invalidate()
}

B64Enc(str) {
    n := StrPut(str, "UTF-8") - 1, buf := Buffer(n + 1), sz := 0
    StrPut(str, buf, "UTF-8")
    DllCall("crypt32\CryptBinaryToStringW", "Ptr", buf, "UInt", n, "UInt", 0x40000001, "Ptr", 0, "UInt*", &sz)   ; base64 без переносов
    out := Buffer(sz * 2)
    DllCall("crypt32\CryptBinaryToStringW", "Ptr", buf, "UInt", n, "UInt", 0x40000001, "Ptr", out, "UInt*", &sz)
    return StrGet(out, "UTF-16")
}

B64Dec(s) {
    sz := 0
    if !DllCall("crypt32\CryptStringToBinaryW", "Str", s, "UInt", 0, "UInt", 1, "Ptr", 0, "UInt*", &sz, "Ptr", 0, "Ptr", 0)
        return ""
    buf := Buffer(sz)
    DllCall("crypt32\CryptStringToBinaryW", "Str", s, "UInt", 0, "UInt", 1, "Ptr", buf, "UInt*", &sz, "Ptr", 0, "Ptr", 0)
    return StrGet(buf, sz, "UTF-8")
}

; ---------- пауза в чате ----------
ChatCond(*) => CHATP && WinActive("ahk_exe " RB_EXE)
ChatOpen(*) {
    global inChat
    if inChat
        return
    inChat := true
    StopSpam()
    StopClick()
    StopCombos()
    Tip("Чат — бинды на паузе", "chat")
}
ChatClose(*) {
    global inChat
    if !inChat
        return
    inChat := false
    Tip("Бинды снова работают", "on")
}
ToggleChatPause() {
    global CHATP := !CHATP, inChat := false
    try IniWrite CHATP ? 1 : 0, INI, "Main", "ChatPause"
    ApplyBinds()                                  ; мышь строк переходит под проверку (или обратно)
    Invalidate()
}

; ---------- анти-АФК ----------
; Раз в 2 с: Roblox запущен, В САМОМ Roblox ничего не жали AFK_SEC секунд (и с прошлого прыжка столько же) -
; на миг переключаемся в Roblox, жмём пробел (прыжок) и возвращаем окно, которое было.
; 18 дек: раньше ждал простоя всего компьютера - сидишь в Discord/YouTube, Roblox без нажатий, а прыжка нет -> кик.
; Теперь считаем только нажатия в окне Roblox; но прыгаем, лишь когда ты 3 с ничего не жмёшь, чтобы не украсть
; буквы, которые печатаешь в другом окне. От «Трап выключен» и от чата не зависит - у анти-АФК свой тумблер.
AfkTick() {
    global afkLast, afkCount, inChat
    static rbIn := A_TickCount                    ; когда последний раз жал что-то в Roblox
    rb := WinExist("ahk_exe " RB_EXE)
    if (rb && WinActive("ahk_id " rb) && A_TimeIdlePhysical < 2500)
        rbIn := A_TickCount - A_TimeIdlePhysical
    if (!rb)
        rbIn := A_TickCount                       ; Roblox закрыт - отсчёт начнётся заново, когда зайдёшь
    if (!AFK || A_IsSuspended || spamming || clicking || !rb)
        return
    if (A_TickCount - Max(rbIn, afkLast) < AFK_SEC * 1000 || A_TimeIdlePhysical < 3000)
        return
    afkLast := A_TickCount
    prev := WinExist("A")
    if (prev != rb) {
        inChat := false                           ; ушёл из Roblox - чат там уже закрыт
        try WinActivate rb
        if !WinWaitActive(rb, , 2)
            return
        Sleep 150                                 ; Roblox не сразу принимает клавиши после переключения
    }
    Send "{Blind}{Space down}"
    Sleep 60
    Send "{Blind}{Space up}"
    afkCount += 1
    if (prev && prev != rb) {
        Sleep 100
        try WinActivate prev
    }
}
ToggleAfk() {
    global AFK := !AFK, afkLast := 0
    try IniWrite AFK ? 1 : 0, INI, "Main", "AntiAfk"
    Tip(AFK ? "Анти-АФК: прыгну, если 15 мин ничего не жмёшь в Roblox" : "Анти-АФК выключен")
    Invalidate()
}

; ---------- запуск вместе с Windows (ярлык в папке "Автозагрузка") ----------
ToggleAutostart() {
    if FileExist(STARTUP_LNK) {
        try FileDelete STARTUP_LNK
        Tip("Не запускать с Windows")
    } else {
        try FileCreateShortcut A_AhkPath, STARTUP_LNK, A_ScriptDir, Chr(34) A_ScriptFullPath Chr(34), "PomiTrap", A_ScriptDir "\pomimakro.ico"
        Tip(FileExist(STARTUP_LNK) ? "Буду запускаться вместе с Windows" : "Не вышло создать ярлык автозапуска")
    }
    Invalidate()
}

ToggleToasts() {
    global TOASTS := !TOASTS
    try IniWrite TOASTS ? 1 : 0, INI, "Main", "Toasts"
    Tip(TOASTS ? "Плашки включены" : "Подсказки у курсора")
    Invalidate()
}

; клавиша смены профиля: зажатая клавиша повторяется - меняем только после паузы между нажатиями
ProfDown(*) {
    if !KeyRepeat("pt")
        SetProfile(Mod(PROF, 3) + 1)
}

ToggleOnlyRb() {
    global ONLY_RB := !ONLY_RB
    try IniWrite ONLY_RB ? 1 : 0, INI, "Main", "OnlyRoblox"
    ApplyBinds()
    Invalidate()
}

SetSndVol(v) {
    global SND_VOL := v, SOUNDS := true            ; выбрал громкость - значит, звуки нужны
    try IniWrite v, INI, "Main", "SoundVol"
    try IniWrite 1, INI, "Main", "Sounds"
    Snd("on")                                       ; сразу слышно, как громко
    Invalidate()
}

ToggleSounds() {
    global SOUNDS := !SOUNDS
    try IniWrite SOUNDS ? 1 : 0, INI, "Main", "Sounds"
    Snd("on")
    Invalidate()
}
ToggleComboSnd() {
    global SND_COMBO := !SND_COMBO, SOUNDS
    try IniWrite SND_COMBO ? 1 : 0, INI, "Main", "SoundCombo"
    if (SND_COMBO && !SOUNDS) {                     ; включил щелчок - значит, звуки нужны
        SOUNDS := true
        try IniWrite 1, INI, "Main", "Sounds"
    }
    if SND_COMBO
        Snd("combo")
    Invalidate()
}

; Discord: если стоит приложение - открываем его ссылкой discord:// (иначе сайт).
; Запуск Update.exe --processStart не годится: когда Discord уже сидит в трее, второй запуск просто
; закрывается и окно не показывает. Ссылку Discord обрабатывает сам: достаёт окно из трея.
; открыть ссылку; не открылась (Discord удалили, а discord:// в реестре остался) - сайт, а не окно ошибки AHK
OpenUrl(url) {
    try Run(url)
    catch {
        if (SubStr(url, 1, 8) = "discord:")
            try Run("https://discord.com/app")
    }
}

DISCORD_RUN := "https://discord.com/app"
try {
    RegRead("HKEY_CLASSES_ROOT\discord\shell\open\command")
    DISCORD_RUN := "discord://"
}

; спам/автоклик запустился/остановился, строку отключили и т.п. - перерисовать
UpdateUI() => Invalidate()
RefreshSettings() => Invalidate()

UpdateLabels() {
    A_IconTip := "PomiTrap: комбо, спам " B["skn"] ", автоклик (клик - панель" (B["xt"] != "" ? ", " SlotLabel("xt") " - выход" : "") ")"
    Invalidate()
}

; закруглённые края обычного окна/контрола (плашка обновления)
RoundCtl(ctl, r) {
    rc := Buffer(16)
    DllCall("GetWindowRect", "Ptr", ctl.Hwnd, "Ptr", rc)
    w := NumGet(rc, 8, "Int") - NumGet(rc, 0, "Int")
    h := NumGet(rc, 12, "Int") - NumGet(rc, 4, "Int")
    r := Round(r * A_ScreenDPI / 96)
    rgn := DllCall("gdi32\CreateRoundRectRgn", "Int", 0, "Int", 0, "Int", w + 1, "Int", h + 1, "Int", r, "Int", r, "Ptr")
    DllCall("user32\SetWindowRgn", "Ptr", ctl.Hwnd, "Ptr", rgn, "Int", true)
}

; кнопка "спрятать": спрятать панель, если уже спрятана - показать.
; Зажатая клавиша повторяет нажатия - без hideHeld панель мигала (пряталась/показывалась), пока держишь F7.
global hideHeld := false
ToggleHide(*) {
    global hideHeld
    if hideHeld
        return
    hideHeld := true
    if PanelShown() {
        HidePanel()
        Tip("Панель спрятана" (B["ht"] != "" ? " · " (MOUSE_SHORT.Has(B["ht"]) ? MOUSE_SHORT[B["ht"]] : B["htn"]) " — показать" : ""), "hide")
    } else
        ShowPanel()          ; спрятана или свёрнута - Show() заодно разворачивает
}

; панель на экране: видна и не свёрнута
PanelShown() => DllCall("user32\IsWindowVisible", "Ptr", g.Hwnd) && !DllCall("user32\IsIconic", "Ptr", g.Hwnd)

HidePanel(*) {
    CancelCapture()
    g.Hide()
}
HideUp(*) {
    global hideHeld := false
}

; " (F7)" для подсказок; мышь - коротким названием, не назначено - пусто
ShortKey(slot) => (B[slot] = "") ? "" : " (" (MOUSE_SHORT.Has(B[slot]) ? MOUSE_SHORT[B[slot]] : B[slot "n"]) ")"

ShowPanel(*) {
    if !uiReady
        return
    g.Show()
    if PIN
        WinSetAlwaysOnTop 1, g
    try {                                          ; монитор, где она стояла, отключили - ставим по центру основного
        WinGetPos(&wx, &wy, &ww, , g.Hwnd)
        if !OnSomeMonitor(wx + ww // 2, wy + 10) {
            MonitorGetWorkArea(MonitorGetPrimary(), &ml, &mt, &mr, &mb)
            g.Move(ml + (mr - ml - ww) // 2, mt + 40)
        }
    }
    Invalidate()
}

; открыть сразу вкладку настроек (пункт в трее)
ShowSettings(*) {
    SetTab(3)
    ShowPanel()
}

; верх окна в x, y (экранные пиксели) виден на каком-нибудь мониторе
OnSomeMonitor(x, y) {
    k0 := A_ScreenDPI / 96
    px := x + 40 * k0, py := y + 10 * k0         ; точка в шапке окна - за неё окно можно утащить
    Loop MonitorGetCount() {
        MonitorGet(A_Index, &monL, &monT, &monR, &monB)
        if (px >= monL && px < monR && py >= monT && py < monB)
            return true
    }
    return false
}

UiInit() {
    global uiReady, baseDirty
    GdipStart()
    MakeSurface()
    px := IniRead(INI, "Main", "PosX", ""), py := IniRead(INI, "Main", "PosY", "")
    for key in ["PanelX", "PanelY", "OpenSettings"]    ; от старой панели
        try IniDelete INI, "Main", key
    if !(IsInteger(px) && IsInteger(py) && OnSomeMonitor(px, py))   ; монитор отключили и т.п. - по центру
        px := py := ""
    baseDirty := true
    RenderBase()
    Compose()
    g.Show((WinActive("ahk_exe " RB_EXE) ? "NA " : "") (px != "" ? "x" px " y" py " " : "") "w" PX_W " h" PX_H)   ; в игре - не забирать фокус
    uiReady := true
    if PIN
        WinSetAlwaysOnTop 1, g
    Invalidate()
}

; изменили что-то в биндах - сохранить и обновить всё
BindsChanged() {
    SaveBinds()
    ApplyBinds()
    UpdateLabels()
}

ToggleClickBtn(*) {
    B["cb"] := (B["cb"] = "LButton") ? "RButton" : "LButton"
    BindsChanged()
}

ToggleClickMode(*) {
    StopClick()
    B["cm"] := (B["cm"] = "hold") ? "toggle" : "hold"
    BindsChanged()
}
SetClickMode(m) => (B["cm"] != m) ? ToggleClickMode() : 0

CpsClick(v, *) {
    B["cps"] := String(v)
    BindsChanged()
}

ToggleSpamMode(*) {
    StopSpam()
    B["sm"] := (B["sm"] = "hold") ? "toggle" : "hold"
    BindsChanged()
}
SetSpamMode(m) => (B["sm"] != m) ? ToggleSpamMode() : 0

SpsClick(v, *) {
    B["sps"] := String(v)    ; идущий спам подхватит новую скорость со следующего нажатия
    BindsChanged()
}

XhClick(row, v, *) {
    B["m" row "h"] := String(v)   ; следующее комбо этой строки возьмёт новое время
    BindsChanged()
}

SxClick(v, *) {
    global spamStopAt
    B["sx"] := String(v)
    if spamming              ; спам уже идёт - считаем заново от этого момента
        spamStopAt := v ? A_TickCount + v * 1000 : 0
    BindsChanged()
}

ClearBind(slot) {
    CancelCapture()
    if (slot = "st")
        StopSpam()
    if (slot = "ct")
        StopClick()
    B[slot] := "", B[slot "n"] := ""
    BindsChanged()
}

ResetBinds(*) {
    CancelCapture()
    StopClick()
    StopSpam()
    StopCombos()
    for k, v in DEFAULTS
        B[k] := v
    BindsChanged()
}


; --- назначение клавиши: ждём следующее нажатие ---
StartCapture(slot) {
    global capturing, ih
    CancelCapture()
    WorkStop()            ; пока назначаем, хоткеи молчат - идущий спам было бы не выключить
    ReleaseHolds()        ; на паузе отпускание кнопок не ловится - иначе "держать" залипнет
    capturing := slot
    Suspend true          ; пока назначаем - макросы не срабатывают
    RefreshSettings()
    ih := InputHook("T10 I")               ; 10 с не нажал - отмена
    ih.KeyOpt("{All}", "NS")               ; клавиша не уходит в игру/окно
    ih.OnKeyDown := CapKey
    ih.OnEnd := CapEnd
    ih.Start()
}

; hook = ih - только от текущего назначения. Когда кликаешь другую кнопку бинда, пока первая ждёт ("жми…"),
; старый InputHook останавливается, но его OnEnd срабатывает позже - уже во время нового назначения
; и отменял его (кнопка сразу переставала ждать). Проверено тестом: OnEnd старого приходил с capturing нового.
CapEnd(hook) {
    if (hook = ih && capturing != "")
        FinishCapture("", "")
}

CapKey(hook, vk, sc) {
    if (hook != ih || capturing = "")
        return
    if (vk = 0x1B)                                        ; Esc - отмена
        return FinishCapture("", "")
    if ((vk >= 0x30 && vk <= 0x39) || (vk >= 0x41 && vk <= 0x5A))
        name := Chr(vk)                                   ; буквы/цифры - латиницей на любой раскладке
    else
        name := GetKeyName(Format("vk{:X}", vk))
    if (name = "" && sc)                                  ; у части клавиш имени по vk нет - тогда по скан-коду
        name := GetKeyName(Format("sc{:03X}", sc))
    if (name = "")                                        ; совсем без имени - хоть код, а не пустая кнопка
        name := sc ? Format("sc{:03X}", sc) : Format("vk{:02X}", vk)
    ; у некоторых клавиш (мультимедиа и т.п.) скан-кода нет - тогда по коду клавиши, иначе хоткей не создастся
    FinishCapture(sc ? Format("sc{:03X}", sc) : Format("vk{:02X}", vk), name)
}

CapMouse(btn) {
    if IsTrigger(capturing)       ; мышью можно назначить только кнопку запуска, не скилл
        FinishCapture(btn, "")
}

FinishCapture(code, name) {
    global capturing
    slot := capturing
    capturing := ""
    try ih.Stop()
    Unsuspend()
    if (code != "" && slot != "") {
        if (slot = "ct" || B["ct"] = code)
            StopClick()
        if IsTrigger(slot)   ; эта кнопка уже запускает другую строку - меняем их местами
            for other in TRIGGERS
                if (other != slot && B[other] = code) {
                    ; общую клавишу (вкл/выкл, спрятать, закрыть, профиль) с кнопкой строки не меняем:
                    ; иначе общая пропадала во всех профилях
                    if (InList(PROF_GLOBAL, other) != InList(PROF_GLOBAL, slot)) {
                        Tip("Клавиша уже занята: " TrigTitle(other), "warn")
                        Invalidate()
                        return
                    }
                    B[other] := B[slot], B[other "n"] := B[slot "n"]
                }
        B[slot] := code, B[slot "n"] := name
        BindsChanged()
    }
    Invalidate()                               ; чип перестаёт писать "жми…"
}

TrigTitle(slot) => Map("mt", "вкл/выкл макрос", "ht", "спрятать панель", "xt", "закрыть", "pt", "смена профиля", "rt", "запись экрана"
    , "m1t", "комбо 1", "m2t", "комбо 2", "m3t", "комбо 3", "st", "спам", "ct", "автоклик").Get(slot, slot)

CancelCapture() {
    if (capturing != "")
        FinishCapture("", "")
}

; кнопки мыши во время назначения (работают и при паузе хоткеев)
#SuspendExempt
#HotIf capturing != ""
*XButton1::CapMouse("XButton1")
*XButton2::CapMouse("XButton2")
*MButton::CapMouse("MButton")
#HotIf
#SuspendExempt false

; ---------- обновления ----------
; Через 2 с после запуска скрипт в фоне скачивает UPDATE_URL - файл pomimakro-version.txt:
;   version=2
;   notes=что нового (необязательно, \n - перенос строки)
;   file=macros.ahk <SHA-256>                 по строке на каждый файл папки макроса; сами файлы
;   file=logos/tiktok-100.png <SHA-256>       лежат рядом с pomimakro-version.txt (или 3-м полем - своя ссылка)
; Если version больше APP_VER - всплывает плашка "Доступно новое обновление" с кнопкой "Применить".
; "Применить": качаются только изменившиеся файлы, каждый сверяется по SHA-256; заменяются, только когда
; скачались все (если что-то не вышло - всё остаётся как было), потом перезапуск.
; macros.ini не трогается никогда: ключ, бинды, размер, цвет и фон остаются - ключ после обновления не спрашивается.
global updInfo := 0, updReq := 0, updStart := 0, updManual := false, updBusy := false
global updGui := 0, updText := 0, updBtn := 0

CheckUpdate(manual := false) {
    global updReq, updStart, updManual
    if (UPDATE_URL = "") {
        if manual
            UpdBanner("Обновления", "Проверка обновлений пока не подключена", "Ок")
        return
    }
    if updBusy
        return
    if updReq {                                   ; уже проверяем - ответим и на эту (ручную) проверку
        updManual := updManual || manual
        return
    }
    updManual := manual
    try {
        updReq := ComObject("WinHttp.WinHttpRequest.5.1")
        updReq.Open("GET", NoCache(UPDATE_URL), true)   ; true - в фоне, макрос в это время работает как обычно
        updReq.Send()
    } catch {
        updReq := 0
        global updAuto := false
        UpdNoNet()
        if manual
            UpdBanner("Обновления", "Нет связи с сервером обновлений", "Ок")
        return
    }
    updStart := A_TickCount
    SetTimer UpdPoll, 250
}

; сервер не ответил - «Проверяю…» в окошке обновления / отключённого ключа не должно висеть вечно
UpdNoNet() {
    global UPD_MSG
    if (UPD_MSG = "Проверяю…") {
        UPD_MSG := "Нет связи — попробуй ещё раз"
        if uiReady
            Invalidate()
    }
}

NoCache(url) => url (InStr(url, "?") ? "&" : "?") "nc=" A_Now A_MSec   ; чтобы не отдали старую копию из кэша

UpdPoll() {
    global updReq, updInfo
    done := false, st := 0, txt := ""
    try done := updReq.WaitForResponse(0)
    catch
        done := true                            ; ошибка сети - ниже Status просто не прочитается
    if (!done && A_TickCount - updStart < 15000)
        return                                  ; ещё качается
    SetTimer UpdPoll, 0
    if done {
        try st := updReq.Status, txt := BodyText(updReq)
    } else {
        try updReq.Abort()
    }
    updReq := 0
    if (VidSaving() && !updManual && !updAuto)     ; сохраняется ролик - не мешать, следующая проверка через 5 минут
        return
    info := (st = 200) ? ParseManifest(txt) : 0
    if (info && LIC = "key" && LIC_ID != "" && InStr("," info.revoked ",", "," LIC_ID ","))
        return KeyRevoked()
    wasOff := KEY_OFF
    if (info && LIC = "key" && LIC_ID != "") {
        SetKeyOff(InStr("," info.off ",", "," LIC_ID ","))
        if (KEY_OFF && updManual)
            UpdSet("Пока ещё отключён — проверю снова через минуту", "")
    }
    if !info {
        global updAuto := false
        UpdNoNet()
        if updManual
            UpdBanner("Обновления", "Нет связи с сервером обновлений", "Ок")
        return
    }
    if (info.ver > APP_VER) {
        updInfo := info
        SeenVer(info.ver)
        if updAuto                                ; жали «Обновить», а версию ещё не знали - качаем сразу
            return ApplyUpdate()
        if (LIC != "owner")                       ; у всех, кроме автора, старая версия больше не работает
            return SetOutdated()
        static shownVer := 0                      ; автору - плашка один раз на версию, а не каждую проверку
        if (updManual || shownVer != info.ver)
            UpdBanner("Доступно новое обновление"
                , "Версия " APP_VER " → " info.ver (info.notes != "" ? "`n" info.notes : ""), "Применить", ApplyUpdate, true)
        shownVer := info.ver
    } else {
        global updAuto := false
        if (updManual && !KEY_OFF && !wasOff)
            UpdBanner("Обновления", "У тебя последняя версия (" APP_VER ")", "Ок")
    }
}

; ответ сервера как текст UTF-8 (WinHttp сам кодировку не всегда угадывает)
BodyText(req) {
    st := ComObject("ADODB.Stream")
    st.Type := 1, st.Open(), st.Write(req.ResponseBody)
    st.Position := 0, st.Type := 2, st.Charset := "utf-8"
    txt := st.ReadText(), st.Close()
    return LTrim(txt, Chr(0xFEFF))
}

ParseManifest(txt) {
    info := {ver: 0, notes: "", files: [], revoked: "", off: ""}
    Loop Parse txt, "`n", "`r" {
        line := Trim(A_LoopField)
        if !(p := InStr(line, "="))
            continue
        k := Trim(SubStr(line, 1, p - 1)), v := Trim(SubStr(line, p + 1))
        if (k = "version" && IsInteger(v))
            info.ver := Integer(v)
        else if (k = "notes")
            info.notes := StrReplace(v, "\n", "`n")
        else if (k = "revoked")                   ; отозванные ключи (номера через запятую)
            info.revoked := StrUpper(RegExReplace(v, "[^0-9A-Fa-f,]"))
        else if (k = "off")                       ; ключи, которым доступ временно отключён
            info.off := StrUpper(RegExReplace(v, "[^0-9A-Fa-f,]"))
        else if (k = "file" && RegExMatch(v, "^(\S+)\s+([0-9A-Fa-f]{64})(?:\s+(\S+))?$", &m)) {
            rel := StrReplace(m[1], "/", "\")
            ; только внутрь папки макроса, и macros.ini не трогаем никогда (там ключ и настройки)
            if (InStr(rel, "..") || InStr(rel, ":") || SubStr(rel, 1, 1) = "\" || rel ~= "i)\.ini$" || rel ~= "[.\s]$")
                continue
            info.files.Push({rel: rel, url: StrReplace(m[1], "\", "/"), own: m[3], hash: StrUpper(m[2])})
        }
    }
    return (info.ver > 0 && info.files.Length) ? info : 0
}

; скачать файл целиком; "" - получилось, иначе текст ошибки
HttpGetFile(url, path) {
    try {
        r := ComObject("WinHttp.WinHttpRequest.5.1")
        r.SetTimeouts(5000, 5000, 15000, 30000)
        r.Open("GET", NoCache(url), false)
        r.Send()
        if (r.Status != 200)
            return "сервер ответил " r.Status
        st := ComObject("ADODB.Stream")
        st.Type := 1, st.Open(), st.Write(r.ResponseBody), st.SaveToFile(path, 2), st.Close()
    } catch
        return "нет связи"
    return ""
}

ApplyUpdate(*) {
    global updBusy
    if (updBusy || !updInfo)
        return
    updBusy := true
    UpdSet("Скачиваю обновление…", "Скачиваю…")
    base := SubStr(UPDATE_URL, 1, InStr(UPDATE_URL, "/", , -1))
    todo := [], err := ""
    for f in updInfo.files {
        dst := A_ScriptDir "\" f.rel
        if (FileExist(dst) && FileSha256(dst) == f.hash)
            continue                            ; этот файл не менялся
        SplitPath dst, , &dir
        try DirCreate dir
        tmp := dst ".upd"
        err := HttpGetFile(f.own != "" ? f.own : base f.url, tmp)
        if (err = "" && FileSha256(tmp) != f.hash)
            err := "файл скачался битым"
        todo.Push([tmp, dst])
        if (err != "")
            break
    }
    if (err = "" && !todo.Length) {               ; всё уже свежее
        updBusy := false
        global updAuto := false
        CloseUpdBanner()
        if (updInfo.ver > APP_VER)                ; на диске уже новая версия, а работает старая - перезапустить
            Reload
        return Tip("Файлы уже свежие")
    }
    olds := []
    if (err = "") {
        ; всё скачано - теперь меняем; старое - в *.old, чтобы при ошибке вернуть как было
        try {
            for t in todo {
                if FileExist(t[2]) {
                    FileMove t[2], t[2] ".old", 1
                    olds.Push(t[2])
                }
                FileMove t[1], t[2], 1
            }
        } catch {
            err := "не получилось записать файлы"
            for d in olds
                try FileMove d ".old", d, 1
            olds := []
        }
    }
    for t in todo
        try FileDelete t[1]
    if (err != "") {
        updBusy := false
        global updAuto := false
        UpdSet("Не получилось: " err, "Повторить")
        return
    }
    try IniWrite updInfo.ver, INI, "Update", "Done"
    old := ""
    for d in olds
        old .= (old = "" ? "" : "|") d ".old"
    try IniWrite old, INI, "Update", "Old"
    Reload                                      ; запуск уже новой версии
}

; плашка поверх панели (если панель спрятана - по центру экрана)
UpdBanner(title, text, btnText, btnFn := 0, later := false) {
    global updGui, updText, updBtn
    CloseUpdBanner()
    W := P(280), M := P(16), IW := W - 2 * M
    ug := Gui("-Caption +AlwaysOnTop +ToolWindow +Owner" g.Hwnd, "PomiTrap — обновление")
    ug.BackColor := "17121F"                   ; тёмная, в тон панели
    ug.MarginX := M, ug.MarginY := P(14)
    ug.SetFont(FS(11) " bold cF4F1FA", "Segoe UI")
    ug.AddText("w" IW " Center", title)
    ug.SetFont(FS(9) " norm cB3ABC6")
    updText := ug.AddText("w" IW " Center y+" P(4) " r" Min(7, Max(2, StrSplit(text, "`n").Length + StrLen(text) // 42)), text)   ; длинные строки переносятся - запас строк
    ug.SetFont(FS(10) " bold c" ON_ACC)
    updBtn := ug.AddText("w" IW " h" P(32) " y+" P(10) " Center 0x200 +E0x80000 Background" ACCENT, btnText)
    updBtn.OnEvent("Click", btnFn ? btnFn : CloseUpdBanner)
    if later {
        ug.SetFont(FS(9) " norm c" TXT_ACCENT)
        ug.AddText("w" IW " Center y+" P(6), "Позже").OnEvent("Click", (*) => updBusy ? 0 : CloseUpdBanner())
    }
    ug.Show("Hide AutoSize")
    if PanelShown() {
        ; всё в настоящих пикселях (WinGetPos): у Gui.GetPos ширина/высота в масштабе Windows, а x/y нет -
        ; при 125-150% плашка вставала не по центру панели
        WinGetPos(&px, &py, &pw, &ph, "ahk_id " g.Hwnd)
        WinGetPos(, , &uw, &uh, ug.Hwnd)          ; по HWND: плашка ещё спрятана, по "ahk_id" её не находило - ошибка
        ug.Show("NoActivate x" (px + (pw - uw) // 2) " y" (py + (ph - uh) // 2))
    } else
        ug.Show("NoActivate xCenter yCenter")
    DllCall("user32\SetLayeredWindowAttributes", "Ptr", updBtn.Hwnd, "UInt", 0, "UChar", 255, "UInt", 2)
    RoundCtl(updBtn, P(14))
    RoundCtl(ug, P(20))
    updGui := ug
}

UpdSet(msg, btn) {
    global UPD_MSG := msg
    if (MODAL = "update" || MODAL = "keyoff" || curTab = 3) {         ; ход обновления - и в окошке панели / на кнопке в настройках
        Invalidate()
        Sleep 40
    }
    if !updGui
        return
    updText.Value := msg
    updBtn.Value := btn
    DllCall("user32\RedrawWindow", "Ptr", updGui.Hwnd, "Ptr", 0, "Ptr", 0, "UInt", 0x585)   ; + ALLCHILDREN
    Sleep 30                                    ; успеть нарисовать до того, как начнём качать
}

CloseUpdBanner(*) {
    global updGui
    if updGui
        try updGui.Destroy()
    updGui := 0
}

; первый запуск после обновления: убрать старые копии и сказать, что всё ок
UpdAfterStart() {
    v := IniRead(INI, "Update", "Done", "")
    if (v = "")
        return
    for f in StrSplit(IniRead(INI, "Update", "Old", ""), "|")
        if (f != "" && SubStr(f, -4) = ".old")
            try FileDelete f
    try IniDelete INI, "Update"
    ShowModal("news", false)                    ; «Что нового» прямо в панели (ключ и настройки на месте)
    Tip("Обновлено до версии " APP_VER, "on")
}

; ---------- пробная версия, отзыв ключа ----------
TrialLeftStr() {
    s := Max(0, (TRIAL_END - A_TickCount) // 1000)
    return Format("{}:{:02}", s // 60, Mod(s, 60))
}
TrialTick() {
    static warned := false
    if !TRIAL
        return SetTimer(TrialTick, 0)
    left := TRIAL_END - A_TickCount
    if (left <= 60000 && !warned) {
        warned := true
        Tip("Пробная версия: осталась 1 минута", "warn")
    }
    if (uiReady && PanelShown())
        Invalidate()                              ; часики в шапке
    if (left > 0)
        return
    SetTimer TrialTick, 0
    StopSpam(), StopClick(), StopCombos(), RecHalt()
    global TRIAL_EXPIRED := true                  ; Unsuspend (напр. после назначения клавиши) не включит бинды
    Suspend true                                  ; пока ключа нет - бинды молчат
    Critical "Off"                                ; окно ключа должно отвечать на клики
    AskKey("expired")                             ; закрыл - выход, ввёл ключ - работаем дальше
    if TRIAL                                      ; окно закрылось, а ключа нет
        ExitApp
    TRIAL_EXPIRED := false
    Unsuspend()
    ReleaseHolds()
    Invalidate()
    Tip("Ключ принят — спасибо!", "on")
}
EnterKey() {                                       ; «Ввести ключ» посреди пробы
    if TRIAL_EXPIRED                              ; окно ключа уже открыто - второе закрыло бы его и включило бинды без ключа
        return
    WorkStop()
    AskKey("upgrade")
    if !TRIAL {
        SetTimer TrialTick, 0
        Invalidate()
        Tip("Ключ принят — спасибо!", "on")
    }
}
KeyRevoked() {
    BanKey(LIC_ID)
    try RegDelete "HKCU\Software\pomimakro", "KeyOff"
    try IniDelete INI, "Access"
    StopSpam(), StopClick(), StopCombos()
    Suspend true
    Critical "Off"
    MsgBox "Этот ключ отключён автором PomiTrap (например, его выложили в открытый доступ).`n`n"
        . "Если ты покупал ключ сам — напиши продавцу, тебе выдадут новый.", "PomiTrap", "Icon! 0x40000"
    Reload
}

; ---------- обязательное обновление ----------
; Вышла новая версия - у всех, кроме автора, старая перестаёт работать: бинды молчат, в панели окошко «Обновить».
; Номер новой версии запоминается (реестр + ini) - так и без интернета старая не заработает снова.
global OUTDATED := false, updAuto := false, UPD_MSG := ""
LatestSeen() {
    v1 := 0
    try v1 := RegRead("HKCU\Software\pomimakro", "Latest")
    v2 := IniRead(INI, "Main", "LatestSeen", 0)
    return Max(IsInteger(v1) ? Integer(v1) : 0, IsInteger(v2) ? Integer(v2) : 0)
}
SeenVer(v) {
    if (v <= LatestSeen())
        return
    try RegWrite v, "REG_DWORD", "HKCU\Software\pomimakro", "Latest"
    try IniWrite v, INI, "Main", "LatestSeen"
}
SetOutdated() {
    global OUTDATED
    if OUTDATED
        return
    OUTDATED := true
    StopSpam(), StopClick(), StopCombos(), RecHalt()
    Suspend true                                  ; все бинды молчат
    ShowModal("update", false)
    if (uiReady && !PanelShown()) {               ; панель - на экран, но фокус у игры не забираем
        g.Show("NA")
        Invalidate()
    }
    Tip("Вышла новая версия — обнови PomiTrap", "warn")
}
; доступ по ключу отключён/включён автором (строка off= в манифесте). Помнится в реестре - и без интернета.
global KEY_OFF := false
SetKeyOff(on) {
    global KEY_OFF, MODAL
    on := on ? true : false                       ; приходит и позиция из InStr - иначе 10 != 1 и всё повторяется
    if (on = KEY_OFF)
        return
    KEY_OFF := on
    if on {
        try RegWrite LIC_ID, "REG_SZ", "HKCU\Software\pomimakro", "KeyOff"
        StopSpam(), StopClick(), StopCombos(), RecHalt()
        Suspend true
        if !OUTDATED
            ShowModal("keyoff", false)
        if (uiReady && !PanelShown()) {
            g.Show("NA")
            Invalidate()
        }
        Tip("Доступ к PomiTrap отключён автором", "warn")
        SetTimer KeyOffPoll, 60000                    ; пока отключён - проверяем каждую минуту
    } else {
        try RegDelete "HKCU\Software\pomimakro", "KeyOff"
        SetTimer KeyOffPoll, 0
        if (MODAL = "keyoff")
            MODAL := ""
        global UPD_MSG := ""
        Unsuspend()
        ReleaseHolds()
        Invalidate()
        Tip("Доступ снова включён", "on")
    }
}
KeyOffPoll() => CheckUpdate()
; снять паузу биндов - только если макрос не заблокирован (старая версия / доступ отключён)
global TRIAL_EXPIRED := false
Unsuspend() {
    Suspend (OUTDATED || KEY_OFF || TRIAL_EXPIRED) ? true : false
}
UpdateNow(*) {
    global updAuto := true
    if updBusy
        return
    if updInfo
        return ApplyUpdate()
    UpdSet("Проверяю…", "")
    CheckUpdate(true)                             ; ответит сервер - UpdPoll сам начнёт качать (updAuto)
}

; ---------- «Что нового» и знакомство (окно поверх панели) ----------
global MODAL := "", MODAL_PG := 1
global CHANGELOG := [
    [90, "Свой цвет у того, что падает в игре, и у следа за мышкой — ряды с цветами в «Оформление → В игре». След за мышкой стал реже и не слепит. Исправлено много мелких ошибок. Камера в видео: на «Мониторе» под «Начать запись» — кнопка «Камера». Откроется окошко, где видно тебя; выбираешь угол и размер, жмёшь «Начать запись» — и экран с камерой пишутся сразу одним роликом. Камера горит, только пока открыто окошко или идёт такая запись. «Монтаж» — тут же рядом. Второй «Прицел» убран — теперь один «Курсор» в «Оформлении»: точка, крестик, круг, сердце, томат или своя картинка вместо курсора шифтлока, а кнопка под ним сразу перезаходит на твой сервер, чтобы он появился"],
    [89, "Запись экрана прямо в PomiTrap: на «Мониторе» видно твой экран, снизу кнопка «Начать запись» (или F9). Снимает Roblox или весь экран, обычное видео или сразу для TikTok 9:16, со звуком игры и, если включишь, с микрофоном. Готовые ролики — тут же, в «Мои видео»; ножницы рядом с роликом — обрезать и оставить только нужный кусок. «Монтаж» — собрать ролик из нескольких: разрезать, переставить, добавить текст и музыку, сделать обычным или 9:16. «Клавиши» — твоя клава и мышка прямо в видео. Новый тёмный вид: чистый чёрный фон без мути, выбранное сразу видно, сердечки летят позади карточек, меньше лишних подписей. Поиск — лупой в шапке (или Ctrl+F), в «Неделе» только дни, когда играл. На весь экран (F11) панель теперь широкая: три колонки, почти всё видно сразу. След за мышкой в Roblox: искры, сердечки, лепестки или светящаяся лента — «Оформление → В игре». Свой прицел по центру экрана: точка, крестик, круг, сердечко, помидорка или своя картинка («Добавить»), три размера и цвет на выбор — «Оформление → Прицел». У шифтлока теперь такой же выбор: готовый прицел любого цвета или своя картинка. Размер шифтлока теперь можно настроить точно: ползунок в «Оформление → Шифтлок» от 16 до 128 пикселей (тяни мышкой), кнопки − и + меняют по 2 пикселя. Засечка на ползунке — размер родного прицела. Превью меняется сразу, в игре — после перезапуска Roblox"],
    [88, "Анти-АФК теперь правда спасает от кика: раньше он ждал, пока весь компьютер простоит 15 минут, и если ты сидел в другом окне (Discord, YouTube), не прыгал — а Roblox кикал. Теперь считаются только нажатия в самом Roblox: 15 мин там ничего не жмёшь — на миг откроет Roblox, прыгнет и вернёт твоё окно (дождётся, пока ты 3 с ничего не печатаешь). Работает и при «Трап выключен», и если перед уходом открывал чат. Вернулся котик за клавой — теперь отдельно: «Оформление → В игре → Котик за клавой». Жмёшь клавишу — хлопает лапой по клаве, кликаешь — по мышке; наряд выбираешь там же: тянки, зима, весна, лето или осень. Можно вместе с фигуркой — встанет рядом. И новое — свой шифтлок: скачай любую картинку из гугла и перетащи её на окно PomiTrap (или «Оформление → Шифтлок → Выбрать картинку») — она станет прицелом шифтлока. Белый фон убирается сам, размер — от мелкого до огромного, «Как было» возвращает родной. В игре — после перезапуска Roblox"],
    [87, "На «Главной» — «Клава и мышь на экране»: поверх Roblox видно, какие клавиши и кнопки мыши ты жмёшь, как в роликах из TikTok. Стрелочка справа — двигать её по мини-экрану и менять размер. Котика в игре убрали — вернулись прежние фигурки по временам года. Визуалы в игре теперь в цвет макро: снег, лепестки, листья, искорки, огоньки по краю, звёзды и вспышки при комбо — оттенками цвета, который выбран в «Цвет». Если хочется прежних цветов темы — «Оформление → В игре → В цвет макро» выключить"],
    [86, "На «Главной» над «Зайти обратно» — FPS в игре: сколько кадров в секунду у Roblox прямо сейчас, цифра обновляется каждую секунду (зелёная от 60, жёлтая от 30, ниже — красная). Считает PresentMon, который ставится с драйвером AMD. В «Зайти обратно» теперь сервера за последние 24 часа (вчерашние с пометкой «вчера»), а те, что старше, убираются сами. Ещё на «Главной»: под «Сегодня» — неделя столбиками (время в игре за 7 дней, наведи на день — нажатия и комбо), в карточке FPS — нагрузка процессора и памяти, а на кнопке «Играть» — работают ли сейчас серверы Roblox"],
    [85,"На «Главной» — «Зайти обратно»: одной кнопкой на тот же сервер, где был в последний раз (после вылета или кика). Стрелочка справа раскрывает все сервера за сегодня — жми любой, и зайдёшь туда. Ниже «Сегодня»: сколько ты сегодня в игре, нажатий и комбо — с полуночи считается заново"],
    [84, "Новая вкладка «Главная» — она первая: большая кнопка «Играть» (как «Трап включён»), через что и куда заходить. Встроенную музыку Spotify убрали. Новый котик в игре — плоский, как наклейка: лежит за столом с клавой и мышкой. Жмёшь клавишу — хлопает левой лапой по клаве (пока держишь — лапа лежит), кликаешь — правой по мышке, в покое лапы подняты и видно розовые подушечки. Наряды по вайбам остались"],
    [83, "Котик в игре больше не живёт своей жизнью: стучит лапкой по клаве, только когда ты жмёшь клавишу, а кликает мышкой (левой или правой кнопкой), когда кликаешь ты. Сам только дышит и моргает"],
    [82, "Вместо фигурок в игре теперь котик: белый кот сидит за клавиатурой, стучит лапками (клавиши загораются), иногда берёт мышку и кликает. Наряжается под вайб: зимой — шапка с помпоном и шарф, весной — венок из сакуры, летом — соломенная шляпа и очки, осенью — шляпа ведьмы и тыковка; с «Тянками» — просто белый кот. При комбо подпрыгивает. Исправления:поиск находит «Анти-АФК», «вкл/выкл» и слова с «ё» в английской раскладке; звёздочки и лепестки на плашках больше не залезают на текст; длинное имя шрифта не наезжает на «без русских букв»; свой шрифт из папки fonts теперь ставится; куски фигурки больше не мелькают на панели; «Проверяю…» не висит без интернета; анти-АФК не прыгает, пока PomiTrap заблокирован"],
    [81, "В «Оформлении» можно сделать панель прозрачной: «Прозрачность» — нет, 10, 20, 30 или 40%, видно, что под ней"],
    [80, "Spotify теперь встроен прямо в PomiTrap: в «Мониторе» нажми «Плейлист» со скопированной ссылкой на плейлист или альбом — появится список треков, жми любой, и он играет целиком, без приложения и без сайта. Один раз нужно войти в аккаунт Spotify (подойдёт и бесплатный) — окно входа потом само прячется. Видно обложку, время трека, пауза/назад/вперёд. Вкладка «Украшения» теперь называется «Оформление», и цвет кнопок переехал туда из Настроек"],
    [79, "Новая вкладка «Украшения»: тянки и времена года на панели, темы плашек, «Живая панель», фигурка и всё, что падает в Roblox, — теперь там, а не в Настройках. «Свой цвет» (кружок с плюсом в Оформлении) — теперь своя тёмная палитра вместо белого окна Windows. На светлых цветах (белый, жёлтый) текст и значки на кнопках сами становятся тёмными; тянки над карточкой больше не бывают двумя одинаковыми. Тянка-фигурка в игре ходит нормально: ножки по очереди приподнимаются, а не перекрещиваются; сердечки вылетают над ушком, а не на бантик. В «Мониторе» сверху — мини-плеер Spotify: видно, какая песня играет, кнопки пауза/назад/вперёд и «Открыть», пока играет — пляшут столбики"],
    [78, "Исправлена ошибка у пломбира (вылетала при таянии); свечение улыбающейся тыквы стало мягким"],
    [77, "Снеговик не ходит: у него иногда падает морковка (и он делает рот «о»), а тыква улыбается и разгорается, пока улыбается"],
    [76, "Пломбир больше не ходит и не прыгает — стоит и потихоньку подтаивает: оседает, капает, внизу лужица, потом снова как новый"],
    [75, "Сакура больше не ходит и не прыгает — стоит на месте и качается на ветру"],
    [74, "Походка: у тянки шагают ножки и машут руки, остальные идут вразвалочку, крона сакуры качается на ходу"],
    [73, "Фигурка в игре гуляет: отходит на пару сантиметров влево-вправо от своего места и возвращается"],
    [72, "Фигурки в игре стали живее: иногда сами подпрыгивают с пружинкой, чуть сильнее покачиваются"],
    [71, "На большой кнопке и в мониторе теперь «Трап включён / выключен» вместо «Макрос»"],
    [70, "Мелкие копии фигурок убраны — в игре снова одна фигурка на прежнем месте"],
    [69, "Фигурки больше не реагируют ни на мышь, ни на клавиатуру — просто сами иногда моргают"],
    [68, "Мелкая фигурка моргает на каждое нажатие клавиатуры, большая — на клики мыши. Нажатия самого макроса и зажатая клавиша не считаются"],
    [67, "Фигурки поменялись местами: большая теперь слева, ближе к хотбару, мелкая — справа от неё"],
    [66, "У каждой фигурки в игре теперь есть мелкая копия рядом: тянка в сиреневом с голубыми глазами, снеговик в синем шарфе, сакура посветлее, тыква пожелтее, пломбир клубничный. Качается и моргает сама по себе, на твой клик моргают обе"],
    [65, "Фигурка моргает на каждый клик, даже когда спамишь: закрыла — открыла, глаза больше не остаются закрытыми"],
    [64, "Фигурка в игре моргает на каждый твой клик ЛКМ/ПКМ: тянка и снеговик закрывают глаза, тыква щурится, а сакура и пломбир мигают светом"],
    [63, "У кликов больше нет эффектов — ни в Roblox (ЛКМ/ПКМ), ни на панели. Вспышка осталась только на комбо"],
    [62, "От кликов меньше эффектов: в Roblox на ЛКМ/ПКМ — пара маленьких искорок без подсветки краёв экрана (она осталась только на комбо), на панели искорок тоже меньше"],
    [61, "Тянка в игре снова маленькая, в матроске и розовой юбке — как в версии 57. Остальные фигурки остались реалистичными"],
    [60, "Тянка в игре стала красивее: волнистые волосы с блеском, выразительные глаза, бомбер поверх белой футболки, широкие джинсы, рука на бедре. При комбо подмигивает и улыбается"],
    [59, "Фигурки в игре стали реалистичнее: объём, тени и блики. Тянка — взрослые пропорции, худи, джинсы и кроссовки; снеговик на сугробе в полосатом шарфе; сакура с корой и пышной кроной; пломбир — настоящий завиток в вафельном стаканчике; тыква с дольками и вырезанным лицом, светится изнутри"],
    [58, "Фигурка в игре стоит чуть правее — на ~1 см дальше от хотбара"],
    [57, "«Фигурка в игре» теперь сразу под «В игре». Тянка — в полный рост: кошачьи ушки, матроска, хвост качается, моргает и машет рукой. Новая фигурка — белый пломбир в вафельном стаканчике (капелька тает, моргает)"],
    [56, "Фигурка в игре: в Roblox внизу справа от хотбара (рядом с «Summon Sea Beast» в Blox Fruits) может стоять тянка, снеговик, сакура или тыква. Они дышат и покачиваются, вокруг сердечки, снежок, лепестки или искорки, а при комбо фигурка подпрыгивает. Выбрать — Настройки → «Вид» → «Фигурка в игре»"],
    [55, "Вспышка в Roblox (ЛКМ, ПКМ, комбо) стала слабее: меньше частиц, края экрана подсвечиваются вдвое мягче"],
    [54, "В Roblox вспышка теперь и на ПКМ — так же, как на ЛКМ и комбо"],
    [53, "В Roblox клик ЛКМ теперь как комбо: у курсора большая вспышка по теме и края экрана подсвечиваются (клики автокликера не считаются)"],
    [52, "В Roblox тоже ожило: по краю экрана бегут огоньки цвета темы (при спаме и автоклике — быстрее), иногда пролетает падающая звезда, от твоих кликов — искорки, а при комбо края экрана мягко вспыхивают. Выключить — Настройки → «Вид» → «Живой экран»"],
    [51, "PomiTrap ожил: по рамке бегут огоньки, по названию и кнопке вкл/выкл скользят блики, от кликов разлетаются искорки (Настройки → «Живая панель»). Снег теперь с кристаллами-снежинками, у сердечек свечение, у частиц есть объём и ветер — и на панели, и в игре. Сработало комбо — у курсора в Roblox вспышка по теме (Настройки → «Вид» → «Вспышка при комбо»)"],
    [50, "Ярлык на рабочем столе и в «Пуске» теперь сам меняет картинку на новую аву (раньше Windows показывал старую)"],
    [49, "Новая ава PomiTrap — в шапке, в трее и на ярлыке"],
    [48, "pomimakro теперь называется PomiTrap — в панели, во «Флагах» (Через: PomiTrap), на ярлыках. Ключ, бинды и настройки — те же, коды биндов со старым названием тоже вставляются"],
    [47, "Панель снова прежней ширины, а вкладки тоньше — все пять помещаются, «Настройки» не вылезают за край"],
    [46, "Вкладка «Текст» теперь называется «Шрифт». Исправлено: «файл скачался битым» при обновлении (GitHub отдавал файлы разных версий); запуск Roblox через pomimakro больше не падает, если флаги не записались; моды не теряются, когда Roblox уже открыт; короче сообщения про шрифт"],
    [45, "Шрифты переехали в свою вкладку «Шрифт» (рядом с «Флагами»): сверху превью и размер букв, ниже сразу весь список шрифтов"],
    [43, "Во «Флагах» новый раздел «Текст в игре»: свой шрифт на весь текст Roblox — пиксельный, Fredoka (как в Blox Fruits), маркер и другие, или любой свой файл (например, Minecraft). Размер букв подгоняется под родной сам, есть «Мельче/Крупнее»"],
    [42, "pomimakro теперь сам лаунчер, как Fishstrap: во «Флагах» выбери «Через: pomimakro» — он сам скачает и обновит Roblox, положит флаги и запустит. Кнопка «Играть» на сайте Roblox тоже пойдёт через него. Вернёшь Fishstrap/Bloxstrap — ссылки уйдут обратно им"],
    [41, "Во «Флагах» над «Играть» — выбор «Через»: Fishstrap, Bloxstrap или Roblox. Если лаунчера нет на ПК, «Играть» откроет, где его скачать; флаги переезжают в новый лаунчер сами"],
    [40, "Вкладка «Флаги» снова как в версии 38: список флагов — под кнопкой «Свои флаги и вставка»"],
    [38, "Флаги вставлять проще: «Свои флаги и вставка» → «Вставить флаги» открывает окно, куда кидаешь JSON или строки «Имя = Значение». Пишет, сколько добавлено и изменено. Имя флага можно печатать и в русской раскладке"],
    [37, "Вкладка «Флаги» стала проще, как в Fishstrap: кнопка «Играть» и понятные настройки графики — рендер, сглаживание, текстуры, без травы, серое небо. Весь список флагов — в «Редакторе флагов» внизу"],
    [36, "Новая вкладка «Флаги»: FastFlags как в Fishstrap — добавить, поменять, выключить, вставить JSON. Кнопка «Играть с флагами» сама запускает Roblox (через Fishstrap, Bloxstrap или напрямую) — можно сразу в Blox Fruits или в любую игру по id"],
    [35, "Поиск теперь строкой слева вверху, прямо под названием pomimakro: кликни и пиши (или Ctrl+F)"],
    [34, "Панель можно открыть на весь экран: кнопка ⛶ в шапке, F11 или двойной клик по шапке. Панель становится крупной по центру, фон и снег — на весь экран. Обратно — та же кнопка, F11 или Esc"],
    [33, "Панель стала плавнее: прокрутка и переходы ~55–60 кадров/с вместо ~40, снег и прочее на панели и в игре — 32 кадра/с вместо 21. В «Виде» строка «Панель» теперь называется «Украшения окна»"],
    [32, "В «Виде» у плашек и визуалов в игре появилось «Нет»: простые плашки без украшений и выключение того, что падает в Roblox"],
    [31, "Поиск: лупа справа вверху (или Ctrl+F). Пишешь «громкость», «тянки», «спам» — клик или Enter, и панель сама откроет нужную вкладку, прокрутит и подсветит пункт"],
    [30, "Можно выбрать, каких тянок показывать: Настройки → «Вид» → «Какие тянки», клик по картинке — убрать или вернуть. Тянки больше не падают с неба — ни на панели, ни в игре"],
    [29, "Новая карточка «Вид» в настройках: темы панели, плашек и визуалов в игре — в одном месте. У визуалов в Roblox теперь своя тема, не зависит от панели"],
    [28, "Визуалы в игре: снег, сакура, искорки, листья или тянки падают прямо на экране Roblox — по выбранному времени года. Кликам не мешают; выключить или сделать меньше — в настройках, «Оформление»"],
    [26, "Окно ключа: вставленный ключ теперь видно в поле; если вставили несколько раз подряд — всё равно примется"],
    [25, "Ключ спрашивается у всех, кто его ещё не вводил"],
    [24, "Пробных запусков без ключа теперь 2 (по 15 минут)"],
    [22, "Звуки стали приятнее — мягкий низкий «бульк» пузырьками"],
    [21, "Щелчок на каждое комбо (боковушки) — можно выключить в настройках"],
    [20, "Свои громкие звуки вкл/выкл вместо тихих стандартных Windows — теперь их слышно в игре"],
    [19, "Звук слышно и при включении/выключении бинда в строке; тихие уровни громкости стали громче"],
    [18, "Автор может временно отключать и включать доступ по ключу; отозванный ключ больше не вводится заново; проверка каждые 5 минут"],
    [17, "Обязательные обновления: вышла новая версия — старая перестаёт работать, в конце настроек кнопка «Обновить»"],
    [16, "Плашки по временам года: тянки, зима, весна, лето, осень — со снегом, сакурой, солнцем и листьями"],
    [15, "Окно входа в стиле панели, пробные 15 минут без ключа, «Что нового», знакомство для новичков, карточка «О pomimakro»"],
    [14, "Плашки настраиваются: вид (стекло, неон, светлая, тянка), место на экране, размер, сколько висят, значки и цвета по типам"],
    [13, "Стеклянные карточки, свечение переключателей, новая плавная плашка; исправлено много багов"],
    [12, "Плашка на каждый бинд: комбо, спам, автоклик, спрятать панель"],
    [11, "Пауза в чате Roblox, анти-АФК, запуск вместе с Windows"],
    [10, "Названия профилей, «Поделиться биндами», статистика за всё время"],
    [8, "Профили биндов 1/2/3, режим «Только в Roblox», звуки"]]

VidSaving() => (MODAL = "trim" && TRM.save) || (MODAL = "mont" && MTG.save)
RecHalt() {                                        ; бинды встают - запись остановить и сохранить: кнопку и F9 уже не нажать
    if (RECD.on || RECD.wait)
        RecStop()
}
ShowModal(m, show := true) {
    global MODAL, MODAL_PG
    if (VidSaving() && m != "update" && m != "keyoff")
        return Tip("Сначала дождись, пока сохранится видео", "warn")
    if (OUTDATED && m != "update")                ; пока не обновился - только окошко обновления
        m := "update"
    else if (KEY_OFF && !OUTDATED)                ; доступ отключён - только окошко про это
        m := "keyoff"
    MODAL := m, MODAL_PG := 1
    if (show && uiReady && !PanelShown())
        ShowPanel()
    Invalidate()
}
CloseModal() {
    global MODAL
    if (OUTDATED || KEY_OFF)
        return
    MODAL := ""
    if (IniRead(INI, "Main", "Welcomed", "") = "")
        try IniWrite 1, INI, "Main", "Welcomed"
    Invalidate()
}
WelcomeNext() {
    global MODAL_PG
    if (MODAL_PG >= WelcomePages().Length)
        return CloseModal()
    MODAL_PG += 1
    Invalidate()
}
KeyTitle(slot) => (B[slot] = "") ? "не назначено" : MOUSE_SHORT.Has(B[slot]) ? MOUSE_SHORT[B[slot]] : B[slot "n"]
WelcomePages() => [
    [0xE899, "Привет! Это PomiTrap", "Комбо скиллов, спам клавиш и автокликер для Roblox — всё на одной панели. Покажу главное за минуту."],
    [0xE962, "Бинды", "Комбо 1 — " KeyTitle("m1t") ", комбо 2 — " KeyTitle("m2t") ", спам " B["skn"] " — " KeyTitle("st") ", автоклик — " KeyTitle("ct")
        ". Клик по клавише в карточке — назначить свою, правый клик по кнопке запуска — убрать."],
    [0xE7E8, "Вкл / выкл одной кнопкой", "Большая кнопка вверху или " KeyTitle("mt") " — включить или выключить всё сразу. "
        KeyTitle("ht") " — спрятать панель: макрос продолжит работать из трея."],
    [0xE713, "Настрой под себя", "Во вкладке «Настройки»: профили биндов, плашки, звуки, пауза в чате, анти-АФК, цвет и оформление. Удачной игры!"]]

; ---------- обрезка ролика (ножницы в «Моих видео») ----------
; Второй запуск PomiRec.exe в режиме edit: отдаёт кадры, играет со звуком и сохраняет кусок новым файлом (исходный цел).
global TRM := {map: 0, p: 0, hp: 0, n: 0, path: "", ready: false, err: "", dur: 0, a: 0, b: 0, pos: 0, play: false
    , drag: "", bx: 0, bw: 1, pw: 640, ph: 360, prev: 0, pct: 0, save: false, t0: 0, strip: 0}
; память просмотра отдаём через секунду: кадр панели мог как раз её рисовать
FreeView(p, map) {
    SetTimer () => (DllCall("UnmapViewOfFile", "Ptr", p), DllCall("CloseHandle", "Ptr", map)), -1000
}
TrGet(i) => TRM.p ? NumGet(TRM.p, i * 4, "Int") : 0
TrSet(i, v) => NumPut("Int", v, TRM.p, i * 4)
TrT(ms) => RecTime(Integer(ms)) "," Mod(Integer(ms) // 100, 10)

TrOpen(path) {
    T := TRM
    if RecBusy()
        return Tip("Сначала останови запись", "warn")
    if !FileExist(path)
        return (Tip("Видео уже удалено", "warn"), RecScan(), Invalidate())
    TrStop()
    T.n += 1, nm := "PomiCut_" ProcessExist() "_" T.n
    T.map := DllCall("CreateFileMapping", "Ptr", -1, "Ptr", 0, "UInt", 4, "UInt", 0, "UInt", 16 << 20, "Str", nm, "Ptr")
    T.p := T.map ? DllCall("MapViewOfFile", "Ptr", T.map, "UInt", 0xF001F, "UInt", 0, "UInt", 0, "Ptr", 0, "Ptr") : 0
    if !T.p
        return Tip("Не получилось открыть обрезку", "warn")
    T.path := path, T.ready := false, T.err := "", T.dur := 0, T.a := 0, T.b := 0, T.pos := 0, T.play := false
    T.drag := "", T.prev := 0, T.pct := 0, T.save := false, T.t0 := A_TickCount, T.strip := 0
    try {
        Run '"' A_ScriptDir '\PomiRec.exe" ' nm ' ' ProcessExist() ' "' path '" edit', A_ScriptDir, "Hide", &pid
        T.hp := DllCall("OpenProcess", "UInt", 0x100000, "Int", 0, "UInt", pid, "Ptr")
    } catch
        T.err := "Нет файла PomiRec.exe рядом с PomiTrap"
    ShowModal("trim")
    SetTimer TrTick, 40
}
TrStop() {
    T := TRM
    SetTimer TrTick, 0
    if !T.p
        return
    TrSet(1, 1)
    FreeView(T.p, T.map)
    if T.hp
        DllCall("CloseHandle", "Ptr", T.hp)
    T.p := 0, T.map := 0, T.hp := 0, T.drag := ""
}
TrTick() {
    T := TRM
    if (MODAL != "trim" || !T.p)                   ; закрыли окошко любым способом
        return TrStop()
    TrSet(0, TrGet(0) + 1), TrSet(6, T.pw), TrSet(7, T.ph)
    st := TrGet(16)
    if (T.err = "" && (st = 4 || (T.hp && DllCall("WaitForSingleObject", "Ptr", T.hp, "UInt", 0) != 258)))
        T.err := "Не вышло: " StrGet(T.p + 2700, 200), T.save := false, T.play := false, Invalidate()
    if (T.err != "")
        return
    if (TrGet(47) != T.strip)
        T.strip := TrGet(47), Invalidate()
    if (!T.ready && st = 1 && TrGet(18) < 1) {     ; пустой ролик - делить не на что
        T.err := "Видео пустое — обрезать нечего"
        return Invalidate()
    }
    if (!T.ready && st = 1)
        T.ready := true, T.dur := TrGet(18), T.a := 0, T.b := T.dur, TrSet(44, 0), TrSet(45, T.b), Invalidate()
    if !T.ready
        return
    if T.save {
        if TrGet(23) {
            Tip("Кусок сохранён · " RecTime(T.b - T.a), "on")
            RecScan(), CloseModal()
            return TrStop()
        }
        if (TrGet(42) != T.pct)
            T.pct := TrGet(42), Invalidate()
        return
    }
    if (T.play && !PanelShown())
        TrSet(43, 0)
    if (T.play && !TrGet(43))                      ; доиграл кусок до конца
        T.play := false, T.pos := T.a, Invalidate()
    if T.play
        T.pos := TrGet(17)
    if (TrGet(19) != T.prev)
        T.prev := TrGet(19), Invalidate()
}
TrSeek(ms) {
    T := TRM, T.pos := ms
    if T.p
        TrSet(40, Integer(ms)), TrSet(41, TrGet(41) + 1)
}
TrPlay() {
    T := TRM
    if (!T.p || !T.ready || T.save || T.err != "")
        return
    if !T.play
        if (T.pos < T.a || T.pos > T.b - 60)
            TrSeek(T.a)
    T.play := !T.play
    TrSet(43, T.play ? 1 : 0), Invalidate()
}
TrSave() {
    T := TRM
    if (!T.p || !T.ready || T.save || T.err != "")
        return
    T.play := false, T.save := true, T.pct := 0
    TrSet(43, 0), TrSet(44, Integer(T.a)), TrSet(45, Integer(T.b)), TrSet(46, TrGet(46) + 1), Invalidate()
}
TrGrab(ux) {
    T := TRM
    if (!T.p || !T.ready || T.save || T.err != "")
        return DllCall("ReleaseCapture")
    da := Abs(ux - (T.bx + T.a / T.dur * T.bw)), db := Abs(ux - (T.bx + T.b / T.dur * T.bw))
    T.drag := (Min(da, db) > 14) ? "p" : (da <= db) ? "a" : "b"
    if T.play
        T.play := false, TrSet(43, 0)
    TrDragAt(ux)
}
TrDragAt(ux) {
    T := TRM, gap := Min(300, T.dur), v := Integer(Min(T.dur, Max(0, (ux - T.bx) / Max(1, T.bw) * T.dur)))
    if (T.drag = "a")
        v := T.a := Min(v, T.b - gap)
    else if (T.drag = "b")
        v := T.b := Max(v, T.a + gap)
    else
        v := Min(T.b, Max(T.a, v))
    TrSet(44, Integer(T.a)), TrSet(45, Integer(T.b)), TrSeek(v), Invalidate()
}
TrDrop() {
    TRM.drag := ""
    DllCall("ReleaseCapture")
    Invalidate()
}
TrBmp(off, w, h) {                                 ; картинка прямо из общей памяти
    bm := 0
    if !TRM.p
        return 0
    DllCall("gdiplus\GdipCreateBitmapFromScan0", "Int", w, "Int", h, "Int", w * 4, "Int", 0x22009, "Ptr", TRM.p + off, "Ptr*", &bm)
    return bm
}
DrawTrim() {
    T := TRM, w := FULL ? 640 : 348, k := ZK
    x := (UI_W - w) // 2, pw := w - 32, ph := Round(pw * 9 / 16), h := 52 + ph + 12 + 46 + 34 + 38 + 16
    y := Max(HDR_H, Round((UI_H - h) / 2)), px := x + 16, py := y + 52, st := 0
    T.pw := Round(pw * k), T.ph := Round(ph * k)
    GlassCard(x, y, w, h, 18)
    Txt("Обрезать видео", px, y + 12, w - 32, 28, ARGB("FFFFFF"), 15.5, 1)
    Box(px, py, pw, ph, 10, ARGB("000000"))
    iw := T.p ? TrGet(20) : 0, ih := T.p ? TrGet(21) : 0
    if (T.err = "" && iw > 1 && ih > 1 && iw * ih * 4 <= (12 << 20) - 4096) {
        z := Min(pw / iw, ph / ih)
        DllCall("gdiplus\GdipSaveGraphics", "Ptr", DG, "UInt*", &st)
        path := RRPath(px, py, pw, ph, 10)
        DllCall("gdiplus\GdipSetClipPath", "Ptr", DG, "Ptr", path, "Int", 1)
        DllCall("gdiplus\GdipDeletePath", "Ptr", path)
        BlitMem(T.p + 4096, iw, ih, px + (pw - iw * z) / 2, py + (ph - ih * z) / 2, iw * z, ih * z)
        DllCall("gdiplus\GdipRestoreGraphics", "Ptr", DG, "UInt", st)
        if (!T.play && !T.save) {
            hv := HoverT("trplay")
            Ellipse(px + pw / 2 - 24, py + ph / 2 - 24, 48, 48, ARGB("000000", 130 + 60 * hv))
            Icon(0xE768, px + pw / 2 - 23, py + ph / 2 - 24, 48, 48, ARGB("FFFFFF"), 17)
        }
    } else
        Txt(T.err != "" ? T.err : "Открываю…", px + 10, py, pw - 20, ph, ARGB(TEXT2), 12, 0, 1)
    Box(px, py, pw, ph, 10, 0, ARGB("FFFFFF", 40), 1)
    AddHit(px, py, pw, ph, "trplay", () => TrPlay(), "Играть / пауза (пробел)")
    ; лента: 10 кадров, ручки начала и конца
    bx := px + 10, bw := pw - 20, by := py + ph + 12, bh := 46
    T.bx := bx, T.bw := bw
    Box(bx, by, bw, bh, 6, ARGB("1E1E23"))
    tw := T.p ? TrGet(48) : 0, th := T.p ? TrGet(49) : 0
    if (tw > 1 && th > 1) {
        DllCall("gdiplus\GdipSaveGraphics", "Ptr", DG, "UInt*", &st)
        Loop Min(10, T.strip) {
            i := A_Index - 1, bm := TrBmp((12 << 20) + i * tw * th * 4, tw, th)
            DllCall("gdiplus\GdipSetClipRect", "Ptr", DG, "Float", bx + i * bw / 10, "Float", by, "Float", bw / 10 + 0.5, "Float", bh, "Int", 0)
            DrawCover(bm, bx + i * bw / 10, by, bw / 10 + 0.5, bh)
            DllCall("gdiplus\GdipDisposeImage", "Ptr", bm)
        }
        DllCall("gdiplus\GdipRestoreGraphics", "Ptr", DG, "UInt", st)
    }
    if (T.ready && T.dur) {
        xa := bx + T.a / T.dur * bw, xb := bx + T.b / T.dur * bw, xp := bx + Min(T.b, Max(T.a, T.pos)) / T.dur * bw
        if (xa > bx)
            Box(bx, by, xa - bx, bh, 0, ARGB("08080A", 185))
        if (xb < bx + bw)
            Box(xb, by, bx + bw - xb, bh, 0, ARGB("08080A", 185))
        Box(xa, by, Max(2, xb - xa), bh, 4, 0, ARGB(ACCENT), 2)
        Box(xp - 1, by - 2, 2, bh + 4, 1, ARGB(RED))
        for e in [[xa - 10, "a"], [xb, "b"]] {
            Box(e[1], by - 3, 10, bh + 6, 4, ARGB(ACCENT))
            Box(e[1] + 4, by + bh / 2 - 7, 2, 14, 1, ARGB(ON_ACC, 150))
        }
    }
    AddHit(px - 4, by - 6, pw + 8, bh + 12, "trbar", 0, "Тяни белые края — что останется в ролике")
    ty := by + bh + 6
    if T.ready {
        Txt(TrT(T.a) " — " TrT(T.b), px, ty, pw / 2 + 30, 24, ARGB(TEXT2), 12)
        Txt("останется " TrT(T.b - T.a), px + pw / 2 - 20, ty, pw / 2 + 20, 24, ARGB(TEXT1), 12, 1, 2)
    }
    y2 := ty + 28, b2 := (pw - 8) / 2
    Btn("trno", px, y2, b2, 38, "Закрыть", () => CloseModal(), "Ничего не менять (Esc)")
    Btn("trok", px + b2 + 8, y2, b2, 38, T.save ? "Сохраняю " T.pct "%" : "Сохранить кусок", () => TrSave(), "Кусок сохранится отдельным видео, исходное останется", "primary")
}
; ---------- монтаж («Монитор» › Монтаж) ----------
; Третий режим PomiRec.exe (mont): панель пишет проект в файл, помощник собирает его, показывает и сохраняет.
; Текст в просмотре рисует сама панель (Windows его там не показывает), в готовый ролик он идёт картинкой - той же MtTextDraw.
; clips: куски по порядку; texts: надписи (t0..t1 по времени всего ролика, pos 1 верх, 2 центр, 3 низ); sel - что выбрано.
global MTG := {map: 0, p: 0, hp: 0, n: 0, clips: [], texts: [], music: 0, fmt: 0, sel: "", si: 0, pos: 0, play: false, ready: false, err: ""
    , drag: "", d0: 0, was: "", undo: [], dirty: false, prev: 0, pct: 0, save: false, pw: 640, ph: 360
    , bx: 0, bw: 1, by: 0, loaded: false, px: 0}
MtGet(i) => MTG.p ? NumGet(MTG.p, i * 4, "Int") : 0
MtSet(i, v) => NumPut("Int", v, MTG.p, i * 4)
MtDir() => A_ScriptDir "\montage"
MtLen() {
    n := 0
    for c in MTG.clips
        n += c.b - c.a
    return n
}
MtSer() {                                          ; проект строкой: для отмены и чтобы черновик пережил закрытие
    M := MTG, s := "fmt|" M.fmt "`n"
    for c in M.clips
        s .= "clip|" c.path "|" c.a "|" c.b "|" c.vol "|" c.dur "`n"
    if M.music
        s .= "music|" M.music.path "|" M.music.vol "`n"
    for t in M.texts
        s .= "text|" t.t0 "|" t.t1 "|" t.pos "|" t.s "`n"
    return s
}
MtParse(s) {
    M := MTG, M.clips := [], M.texts := [], M.music := 0, M.fmt := 0
    for ln in StrSplit(s, "`n", "`r") {
        a := StrSplit(ln, "|", , 6)
        try switch a[1] {
            case "fmt": M.fmt := (a[2] = "1") ? 1 : 0
            case "clip":
                if FileExist(a[2])
                    M.clips.Push({path: a[2], a: Integer(a[3]), b: Integer(a[4]), vol: Integer(a[5]), dur: Integer(a[6])})
            case "music":
                if FileExist(a[2])
                    M.music := {path: a[2], vol: Integer(a[3])}
            case "text":
                a := StrSplit(ln, "|", , 5)
                M.texts.Push({t0: Integer(a[2]), t1: Integer(a[3]), pos: Integer(a[4]), s: a[5]})
        }
    }
}
MtOpen() {
    M := MTG
    if RecBusy()
        return Tip("Сначала останови запись", "warn")
    if !M.loaded {
        M.loaded := true
        try MtParse(FileRead(MtDir() "\draft.txt", "UTF-8"))
    }
    n := M.clips.Length, MtParse(MtSer())          ; ролик из черновика могли удалить - без него
    if (M.clips.Length < n)
        Tip("Часть видео из монтажа удалена — открыл без них", "warn")
    if (!FULL && UI_H < 680)                       ; в низкое окно редактор не влезет
        ToggleFull()
    M.sel := "", M.si := 0, M.err := "", M.save := false, M.play := false, M.drag := "", M.undo := []
    M.pos := Min(M.pos, Max(0, MtLen() - 40))
    ShowModal("mont")
    M.dirty := true
    SetTimer MtTick, 40
}
MtLaunch() {
    M := MTG
    MtFree()
    M.n += 1, nm := "PomiMont_" ProcessExist() "_" M.n, M.prev := 0, M.ready := false, M.err := ""
    M.map := DllCall("CreateFileMapping", "Ptr", -1, "Ptr", 0, "UInt", 4, "UInt", 0, "UInt", 16 << 20, "Str", nm, "Ptr")
    M.p := M.map ? DllCall("MapViewOfFile", "Ptr", M.map, "UInt", 0xF001F, "UInt", 0, "UInt", 0, "Ptr", 0, "Ptr") : 0
    if !M.p {
        M.err := "Не получилось открыть монтаж"
        return false
    }
    try {
        Run '"' A_ScriptDir '\PomiRec.exe" ' nm ' ' ProcessExist() ' "' MtDir() '\project.txt" mont', A_ScriptDir, "Hide", &pid
        M.hp := DllCall("OpenProcess", "UInt", 0x100000, "Int", 0, "UInt", pid, "Ptr")
        return true
    }
    M.err := "Нет файла PomiRec.exe рядом с PomiTrap"
    return false
}
MtAlive() => MTG.p && MTG.hp && DllCall("WaitForSingleObject", "Ptr", MTG.hp, "UInt", 0) = 258
MtFree() {
    M := MTG
    if !M.p
        return
    MtSet(1, 1)
    FreeView(M.p, M.map)
    if M.hp
        DllCall("CloseHandle", "Ptr", M.hp)
    M.p := 0, M.map := 0, M.hp := 0
}
MtStop() {
    SetTimer MtTick, 0
    MtFree()
    MTG.drag := "", MTG.save := false
}
MtWrite(out := "") {                               ; проект для помощника; надписи - картинками во весь кадр
    M := MTG, s := "fmt|" M.fmt "`n"
    for c in M.clips
        s .= "clip|" c.path "|" c.a "|" c.b "|" c.vol "`n"
    if M.music
        s .= "music|" M.music.path "|" M.music.vol "`n"
    if (out != "") {
        for i, t in M.texts
            if MtTextPng(t, f := MtDir() "\text" i ".png")
                s .= "text|" f "|" t.t0 "|" t.t1 "`n"
        s .= "out|" out "`n"
    }
    DirCreate MtDir()
    fl := FileOpen(MtDir() "\project.tmp", "w", "UTF-8-RAW"), fl.Write(s), fl.Close()
    FileMove MtDir() "\project.tmp", MtDir() "\project.txt", 1
}
MtTick() {
    M := MTG
    if (MODAL != "mont")
        return MtStop()
    if (M.dirty && M.drag = "" && !M.save) {       ; проект поменялся - отдать помощнику (прошлый он уже должен был открыть)
        if !MtAlive() {
            try MtWrite()
            if !MtLaunch() {
                M.dirty := false
                return Invalidate()
            }
        } else if (MtGet(51) != MtGet(50))
            return MtSet(0, MtGet(0) + 1)
        else
            try MtWrite()
        M.dirty := false, M.play := false, M.ready := false
        MtSet(16, 0), MtSet(43, 0), MtSet(40, Integer(M.pos)), MtSet(50, MtGet(50) + 1), Invalidate()
    }
    if !M.p
        return
    MtSet(0, MtGet(0) + 1), MtSet(6, M.pw), MtSet(7, M.ph)
    if (M.err = "" && (MtGet(16) = 4 || !MtAlive())) {
        M.err := "Не вышло: " StrGet(M.p + 2700, 200), M.play := false, M.save := false
        return Invalidate()
    }
    if (M.err != "")
        return
    if (!M.ready && MtGet(51) = MtGet(50))
        M.ready := true, Invalidate()
    if M.save {
        if MtGet(23) {
            Tip("Монтаж готов · " RecTime(MtLen()), "on")
            RecScan(), CloseModal()
            return MtStop()
        }
        if (MtGet(42) != M.pct)
            M.pct := MtGet(42), Invalidate()
        return
    }
    if (M.play && !PanelShown())
        MtSet(43, 0)
    if (M.play && !MtGet(43))
        M.play := false, M.pos := MtGet(17), Invalidate()
    if M.play
        M.pos := MtGet(17)
    if (MtGet(19) != M.prev)
        M.prev := MtGet(19), Invalidate()
}
MtSeek(ms) {
    M := MTG, M.pos := Integer(Max(0, Min(ms, MtLen() - 40)))
    if (M.p && M.ready && M.err = "")
        MtSet(40, M.pos), MtSet(41, MtGet(41) + 1)
    Invalidate()
}
MtPlay() {
    M := MTG
    if (!M.ready || M.save || M.err != "" || !M.clips.Length || M.dirty)
        return
    if (!M.play && M.pos >= MtLen() - 100)         ; стоим в конце - играть сначала
        MtSeek(0)
    M.play := !M.play
    MtSet(43, M.play ? 1 : 0), Invalidate()
}
MtCommit(was) {                                    ; после любой правки: запомнить, как было, и пересобрать
    M := MTG, now := MtSer()
    if (now = was)
        return Invalidate()
    M.undo.Push(was)
    if (M.undo.Length > 50)
        M.undo.RemoveAt(1)
    MtApply(now)
}
MtApply(ser) {
    M := MTG
    try {
        DirCreate MtDir()
        fl := FileOpen(MtDir() "\draft.txt", "w", "UTF-8"), fl.Write(ser), fl.Close()
    }
    if (M.sel = "clip" && M.si > M.clips.Length || M.sel = "text" && M.si > M.texts.Length || M.sel = "music" && !M.music)
        M.sel := ""
    M.pos := Max(0, Min(M.pos, MtLen() - 40)), M.err := "", M.dirty := true
    Invalidate()
}
MtUndo() {
    M := MTG
    if (!M.undo.Length || M.save)
        return
    MtParse(s := M.undo.Pop()), MtApply(s)
}
MtAdd() {
    if MTG.save
        return
    g.Opt("+OwnDialogs")
    WorkStop()
    fs := FileSelect("M1", RecDir(), "Какие видео добавить (можно несколько)", "Видео (*.mp4; *.mov; *.mkv; *.avi; *.wmv; *.m4v)")
    if fs.Length
        MtAddFiles(fs)
}
MtAddFiles(fs) {
    M := MTG, was := MtSer(), bad := 0, at := (M.sel = "clip") ? M.si : M.clips.Length
    for f in fs {
        if (!RECD.info.Has(f) || RECD.info[f].dur < 200)   ; только что записан - длина могла ещё не прочитаться
            RECD.info[f] := RecInfo(f)
        d := RECD.info[f].dur
        if (d < 200) {
            bad++
            continue
        }
        at++, M.clips.InsertAt(at, {path: f, a: 0, b: d, vol: 100, dur: d}), M.sel := "clip", M.si := at
    }
    if bad
        Tip("Не открылось видео: " bad, "warn")
    MtCommit(was)
}
MtAt(t, &i, &st) {                                 ; какой кусок под моментом t и где он начинается
    st := 0
    for k, c in MTG.clips {
        if (t < st + c.b - c.a || k = MTG.clips.Length) {
            i := k
            return true
        }
        st += c.b - c.a
    }
    i := 0
    return false
}
MtSplit() {
    M := MTG
    if (M.save || !MtAt(M.pos, &i, &st))
        return
    c := M.clips[i], cut := c.a + Integer(M.pos - st)
    if (cut - c.a < 100 || c.b - cut < 100)
        return Tip("Поставь полоску внутрь куска — там и разрежу", "warn")
    was := MtSer(), M.clips.InsertAt(i + 1, {path: c.path, a: cut, b: c.b, vol: c.vol, dur: c.dur}), c.b := cut
    M.sel := "clip", M.si := i + 1
    MtCommit(was)
}
MtDel() {
    M := MTG
    if (M.save || M.sel = "")
        return
    was := MtSer()
    if (M.sel = "clip")
        M.clips.RemoveAt(M.si)
    else if (M.sel = "text")
        M.texts.RemoveAt(M.si)
    else
        M.music := 0
    M.sel := ""
    MtCommit(was)
}
MtShift(d) {
    M := MTG, j := M.si + d
    if (M.save || M.sel != "clip" || j < 1 || j > M.clips.Length)
        return
    was := MtSer(), c := M.clips.RemoveAt(M.si), M.clips.InsertAt(j, c), M.si := j
    MtCommit(was)
}
MtAsk(def) {                                       ; смайлики этот шрифт рисует квадратиком - убираем
    g.Opt("+OwnDialogs")
    WorkStop()
    r := InputBox("Надпись в ролике:", "PomiTrap", "w360 h130", def)
    return (r.Result = "OK") ? Trim(SubStr(RegExReplace(r.Value, "[\r\n]+|[^\x{0000}-\x{FFFF}]|[\x{2600}-\x{27BF}\x{FE0F}\x{200D}]", " "), 1, 120)) : ""
}
MtAddText() {
    M := MTG, len := MtLen()
    if (M.save || !len)
        return M.save ? 0 : Tip("Сначала добавь видео", "warn")
    if ((s := MtAsk("")) = "")
        return
    was := MtSer(), t0 := Integer(Max(0, Min(M.pos, len - 500)))
    M.texts.Push({t0: t0, t1: Integer(Min(len, t0 + 2500)), pos: 3, s: s}), M.sel := "text", M.si := M.texts.Length
    MtCommit(was)
}
MtEditText() {
    M := MTG
    if (M.save || M.sel != "text")
        return
    if ((s := MtAsk(M.texts[M.si].s)) != "")
        was := MtSer(), M.texts[M.si].s := s, MtCommit(was)
}
MtAddMusic() {
    M := MTG
    if (M.save || !M.clips.Length)
        return M.save ? 0 : Tip("Сначала добавь видео", "warn")
    g.Opt("+OwnDialogs")
    WorkStop()
    f := FileSelect(1, , "Музыка для ролика", "Музыка (*.mp3; *.m4a; *.wav; *.aac; *.wma; *.flac)")
    if (f != "")
        was := MtSer(), M.music := {path: f, vol: 50}, M.sel := "music", MtCommit(was)
}
MtProp(key, v) {                                   ; громкость куска/музыки, место надписи, формат
    M := MTG
    if M.save
        return
    was := MtSer()
    if (key = "fmt")
        M.fmt := v
    else if (M.sel = "clip")
        M.clips[M.si].vol := v
    else if (M.sel = "music")
        M.music.vol := v
    else if (M.sel = "text")
        M.texts[M.si].pos := v
    MtCommit(was)
}
MtSave() {
    M := MTG
    if (M.save || !M.ready || M.dirty || M.err != "" || !M.clips.Length)
        return
    try {
        DirCreate RecDir()
        MtWrite(RecDir() "\Монтаж " FormatTime(, "yyyy-MM-dd HH-mm-ss") ".mp4")
    } catch as e
        return Tip("Не получилось сохранить: " e.Message, "warn")
    M.play := false, M.save := true, M.pct := 0
    MtSet(43, 0), MtSet(46, MtGet(46) + 1), Invalidate()
}
MtKey(vk) {
    if (MTG.drag != "" || (MTG.save && vk != 0x7A))   ; тянут мышкой или сохраняется - клавиши ничего не портят
        return vk != 0x7A
    fn := (vk = 27) ? CloseModal : (vk = 32) ? MtPlay : (vk = 46) ? MtDel : (vk = 0x53) ? MtSplit
        : (vk = 0x5A && GetKeyState("Ctrl")) ? MtUndo : (vk = 37) ? () => MtSeek(MTG.pos - 100) : (vk = 39) ? () => MtSeek(MTG.pos + 100) : 0
    if !fn
        return false
    SetTimer fn, -1
    return true
}

; ---- мышь на дорожках ----
MtGrab(ux, uy) {
    M := MTG, len := MtLen()
    if (M.save || !len)
        return DllCall("ReleaseCapture")
    if (M.play && M.p)
        M.play := false, MtSet(43, 0)
    t := Max(0, Min(len, (ux - M.bx) / M.bw * len)), near := 9 / M.bw * len, M.was := MtSer(), M.px := ux
    if (uy >= M.by + 53 && uy < M.by + 78) {       ; надписи
        for i, x in M.texts {
            s0 := Min(x.t0, len), s1 := Min(x.t1, len)     ; ролик укоротили - надпись за концом видна у края, её тоже можно взять
            if (t >= s0 - near && t <= s1 + near) {
                M.sel := "text", M.si := i, M.d0 := x.t0
                M.drag := (Abs(t - s0) < near) ? "t0" : (Abs(t - s1) < near) ? "t1" : "tm"
                return Invalidate()
            }
        }
    } else if (uy >= M.by + 80 && M.music) {
        M.sel := "music", M.drag := "none"
        return Invalidate()
    } else if (uy < M.by + 52) {
        if (M.sel = "clip" && M.si <= M.clips.Length) {   ; края выбранного куска
            st := 0
            Loop M.si - 1
                st += M.clips[A_Index].b - M.clips[A_Index].a
            c := M.clips[M.si], en := st + c.b - c.a
            if (Min(Abs(t - st), Abs(t - en)) < near) {
                M.drag := (Abs(t - st) <= Abs(t - en)) ? "ca" : "cb", M.d0 := (M.drag = "ca") ? c.a : c.b
                return Invalidate()
            }
        }
        MtAt(t, &i, &st), M.sel := "clip", M.si := i
    }
    M.drag := "pos", MtSeek(t)
}
MtDragAt(ux) {
    M := MTG, len := MtLen()
    if (M.drag = "pos")
        return MtSeek((ux - M.bx) / M.bw * len)
    if (M.drag = "none")
        return
    if !M.HasOwnProp("scale") || !M.scale          ; масштаб - каким был в начале: длина меняется, пока тянешь край
        M.scale := len / M.bw
    d := Integer((ux - M.px) * M.scale)
    if (M.drag = "ca" || M.drag = "cb") {
        c := M.clips[M.si]
        if (M.drag = "ca")
            c.a := Max(0, Min(c.b - 200, M.d0 + d))
        else
            c.b := Min(c.dur, Max(c.a + 200, M.d0 + d))
    } else {
        x := M.texts[M.si], t := Integer(Max(0, Min(len, (ux - M.bx) / M.bw * len)))
        if (M.drag = "t0")
            x.t0 := Min(t, x.t1 - 200)
        else if (M.drag = "t1")
            x.t1 := Max(t, x.t0 + 200)
        else
            w := x.t1 - x.t0, x.t0 := Max(0, Min(len - w, M.d0 + d)), x.t1 := x.t0 + w
    }
    Invalidate()
}
MtDrop() {
    M := MTG, k := M.drag, M.drag := "", M.scale := 0
    DllCall("ReleaseCapture")
    if (k != "pos" && k != "none")
        MtCommit(M.was)
    Invalidate()
}

; ---- надпись: белая с чёрной обводкой; x, y, w, h - кадр ролика (в просмотре - маленький, в файле - настоящий) ----
MtTextDraw(t, x, y, w, h) {
    static fam := 0
    if !fam
        DllCall("gdiplus\GdipCreateFontFamilyFromName", "WStr", "Segoe UI Black", "Ptr", 0, "Ptr*", &fam)
    if !fam
        DllCall("gdiplus\GdipCreateFontFamilyFromName", "WStr", "Segoe UI", "Ptr", 0, "Ptr*", &fam)
    sz := Min(w, h) * 0.075, rc := Buffer(16), path := 0, pen := 0, br := 0, fm := 0
    ty := y + h * (t.pos = 1 ? 0.07 : t.pos = 2 ? 0.3 : 0.6), th := h * (t.pos = 2 ? 0.4 : 0.32)
    NumPut("Float", x + w * 0.05, "Float", ty, "Float", w * 0.9, "Float", th, rc)
    DllCall("gdiplus\GdipCreateStringFormat", "Int", 0, "Int", 0, "Ptr*", &fm)
    DllCall("gdiplus\GdipSetStringFormatAlign", "Ptr", fm, "Int", 1)
    DllCall("gdiplus\GdipSetStringFormatLineAlign", "Ptr", fm, "Int", t.pos - 1)
    DllCall("gdiplus\GdipCreatePath", "Int", 0, "Ptr*", &path)
    DllCall("gdiplus\GdipAddPathString", "Ptr", path, "WStr", t.s, "Int", -1, "Ptr", fam, "Int", 0, "Float", sz, "Ptr", rc, "Ptr", fm)
    DllCall("gdiplus\GdipCreatePen1", "UInt", 0xFF000000, "Float", sz * 0.17, "Int", 2, "Ptr*", &pen)
    DllCall("gdiplus\GdipSetPenLineJoin", "Ptr", pen, "Int", 2)
    DllCall("gdiplus\GdipDrawPath", "Ptr", DG, "Ptr", pen, "Ptr", path)
    DllCall("gdiplus\GdipCreateSolidFill", "UInt", 0xFFFFFFFF, "Ptr*", &br)
    DllCall("gdiplus\GdipFillPath", "Ptr", DG, "Ptr", br, "Ptr", path)
    DllCall("gdiplus\GdipDeleteBrush", "Ptr", br), DllCall("gdiplus\GdipDeletePen", "Ptr", pen)
    DllCall("gdiplus\GdipDeletePath", "Ptr", path), DllCall("gdiplus\GdipDeleteStringFormat", "Ptr", fm)
}
MtTextPng(t, file) {
    global DG
    wasCrit := A_IsCritical
    Critical
    W := MTG.fmt ? 1080 : 1920, H := MTG.fmt ? 1920 : 1080, bm := 0, gg := 0, sv := DG
    DllCall("gdiplus\GdipCreateBitmapFromScan0", "Int", W, "Int", H, "Int", 0, "Int", 0x26200A, "Ptr", 0, "Ptr*", &bm)
    DllCall("gdiplus\GdipGetImageGraphicsContext", "Ptr", bm, "Ptr*", &gg)
    DllCall("gdiplus\GdipSetSmoothingMode", "Ptr", gg, "Int", 4)
    DG := gg
    MtTextDraw(t, 0, 0, W, H)
    DG := sv
    DllCall("gdiplus\GdipDeleteGraphics", "Ptr", gg)
    ok := SlSavePng(bm, file)
    DllCall("gdiplus\GdipDisposeImage", "Ptr", bm)
    Critical wasCrit
    return ok
}

MtThumb(inf) {                                     ; маленькая копия обложки: полную каждый раз ужимать долго
    global DG
    if inf.HasOwnProp("sm")
        return inf.sm
    bm := 0, gg := 0, sv := DG
    DllCall("gdiplus\GdipCreateBitmapFromScan0", "Int", 196, "Int", 112, "Int", 0, "Int", 0xE200B, "Ptr", 0, "Ptr*", &bm)
    DllCall("gdiplus\GdipGetImageGraphicsContext", "Ptr", bm, "Ptr*", &gg)
    DllCall("gdiplus\GdipSetInterpolationMode", "Ptr", gg, "Int", 7)
    DG := gg
    DrawCover(inf.im, 0, 0, 196, 112)
    DG := sv
    DllCall("gdiplus\GdipDeleteGraphics", "Ptr", gg)
    return inf.sm := bm
}

; ---- рисование ----
DrawMont() {
    M := MTG, k := ZK, x := FULL ? 14 : 8, w := UI_W - 2 * x, y := HDR_H, pad := FULL ? 16 : 12
    h := FULL ? UI_H - y - 10 : 572, px := x + pad, iw := w - 2 * pad, py := y + 42, st := 0
    GlassCard(x, y, w, h, 18)
    Txt("Монтаж", px, y + 8, 120, 28, ARGB("FFFFFF"), 15.5, 1)
    Btn("mtundo", x + w - pad - 96, y + 9, 96, 26, "Отменить", () => MtUndo(), "Вернуть как было до последней правки (Ctrl+Z)")
    sw := FULL ? 330 : iw, pw := FULL ? iw - sw - 16 : iw, ph := FULL ? h - 42 - 34 - 112 - 14 : 186
    M.pw := Round(pw * k), M.ph := Round(ph * k), len := MtLen()
    ; просмотр
    Box(px, py, pw, ph, 10, ARGB("000000"))
    ar := M.fmt ? 9 / 16 : 16 / 9, vw := Min(pw, ph * ar), vh := vw / ar, vx := px + (pw - vw) / 2, vy := py + (ph - vh) / 2
    fw := M.p ? MtGet(20) : 0, fh := M.p ? MtGet(21) : 0
    DllCall("gdiplus\GdipSaveGraphics", "Ptr", DG, "UInt*", &st)
    path := RRPath(px, py, pw, ph, 10)
    DllCall("gdiplus\GdipSetClipPath", "Ptr", DG, "Ptr", path, "Int", 1)
    DllCall("gdiplus\GdipDeletePath", "Ptr", path)
    msg := !M.clips.Length ? "Добавь видео — и поехали" : (M.err != "") ? M.err : (!M.ready && fw < 2) ? "Собираю…" : ""
    if (msg = "") {
        if (fw > 1 && fh > 1 && fw * fh * 4 <= (12 << 20) - 4096 && (fw > fh) = !M.fmt) {
            BlitMem(M.p + 4096, fw, fh, vx, vy, vw, vh)
        }
        for t in M.texts
            if (M.pos >= t.t0 && M.pos < t.t1)
                MtTextDraw(t, vx, vy, vw, vh)
    }
    DllCall("gdiplus\GdipRestoreGraphics", "Ptr", DG, "UInt", st)
    if (msg != "")
        Txt(msg, px + 10, py, pw - 20, ph, ARGB(TEXT2), 12.5, 0, 1)
    Box(px, py, pw, ph, 10, 0, ARGB("FFFFFF", 40), 1)
    AddHit(px, py, pw, ph, "mtplay", M.clips.Length ? () => MtPlay() : () => MtAdd(), M.clips.Length ? "Играть / пауза (пробел)" : "Добавить видео")
    ; играть и время
    cy := py + ph + 4, hv := HoverT("mtplay2")
    Icon(M.play ? 0xE769 : 0xE768, px, cy, 30, 28, MixARGB(ARGB(TEXT1), ARGB("FFFFFF"), hv), 14)
    AddHit(px, cy, 34, 24, "mtplay2", () => MtPlay(), "Играть / пауза (пробел)")
    Txt(TrT(M.pos) " / " TrT(len), px + 36, cy, 160, 28, ARGB(TEXT2), 12)
    ; дорожки: видео, надписи, музыка
    by := cy + 34, bx := px + 8, bw := (FULL ? iw : pw) - 16
    M.bx := bx, M.bw := bw, M.by := by
    Box(bx, by, bw, 48, 6, ARGB("1E1E23")), Box(bx, by + 54, bw, 22, 5, ARGB("18181C")), Box(bx, by + 81, bw, 22, 5, ARGB("18181C"))
    if len {
        st0 := 0
        for i, c in M.clips {
            cx := bx + st0 / len * bw, cw := (c.b - c.a) / len * bw, on := (M.sel = "clip" && M.si = i), st0 += c.b - c.a
            inf := RECD.info.Get(c.path, 0)
            if !inf
                inf := RECD.info[c.path] := RecInfo(c.path)
            DllCall("gdiplus\GdipSaveGraphics", "Ptr", DG, "UInt*", &st)
            path := RRPath(cx + 1, by, Max(2, cw - 2), 48, 6)
            DllCall("gdiplus\GdipSetClipPath", "Ptr", DG, "Ptr", path, "Int", 1)
            DllCall("gdiplus\GdipDeletePath", "Ptr", path)
            Box(cx, by, cw, 48, 0, ARGB("2E2E36"))
            DllCall("gdiplus\GdipSetInterpolationMode", "Ptr", DG, "Int", 3)
            if inf.im
                Loop Min(40, Ceil(cw / 84))
                    DrawImg(MtThumb(inf), cx + (A_Index - 1) * 84, by, 84.5, 48)
            if (c.vol = 0)
                Box(cx + 4, by + 27, 20, 18, 5, ARGB("000000", 170)), Icon(0xE74F, cx + 4, by + 27, 20, 18, ARGB("FFFFFF"), 9)
            DllCall("gdiplus\GdipRestoreGraphics", "Ptr", DG, "UInt", st)
            Box(cx + 1, by, Max(2, cw - 2), 48, 6, 0, on ? ARGB(ACCENT) : ARGB("FFFFFF", 45), on ? 2 : 1)
            if on
                for e in [cx - 4, cx + cw - 4] {
                    Box(e, by + 6, 8, 36, 4, ARGB(ACCENT))
                    Box(e + 3, by + 18, 2, 12, 1, ARGB(ON_ACC, 150))
                }
        }
        for i, t in M.texts {
            tx := bx + Min(t.t0, len) / len * bw, tw := Max(6, (Min(t.t1, len) - Min(t.t0, len)) / len * bw), on := (M.sel = "text" && M.si = i)
            Box(tx, by + 54, tw, 22, 5, ARGB(PINK, on ? 230 : 140), on ? ARGB("FFFFFF") : 0, 1.5)
            if (tw > 24)
                Txt(t.s, tx + 5, by + 54, tw - 8, 22, ARGB("FFFFFF"), 10.5, 1)
        }
        if M.music {
            SplitPath M.music.path, &mn
            on := (M.sel = "music")
            Box(bx, by + 81, bw, 22, 5, ARGB(CYAN, on ? 150 : 80), on ? ARGB("FFFFFF") : 0, 1.5)
            Icon(0xE8D6, bx + 4, by + 81, 18, 22, ARGB("FFFFFF"), 10), Txt(mn, bx + 26, by + 81, bw - 34, 22, ARGB("FFFFFF"), 10.5, 1)
        }
        xp := bx + Min(M.pos, len) / len * bw
        Box(xp - 1, by - 4, 2, 111, 1, ARGB(RED)), Ellipse(xp - 4, by - 8, 8, 8, ARGB(RED))
    }
    if !M.texts.Length
        Txt("надписи", bx + 8, by + 54, 120, 22, ARGB(TEXT3, 150), 10)
    if !M.music
        Txt("музыка", bx + 8, by + 81, 120, 22, ARGB(TEXT3, 150), 10)
    AddHit(bx - 8, by - 8, bw + 16, 114, "mtl", 0, "Клик — выбрать кусок и поставить полоску · тяни белые края — обрезать")
    ; кнопки
    rx := FULL ? px + pw + 16 : px, ry := FULL ? py : by + 112, g3 := (sw - 16) / 3, g4 := (sw - 24) / 4, gp := FULL ? 12 : 7, bh := FULL ? 36 : 31
    Btn("mtaddv", rx, ry, g3, bh, "+ Видео", () => MtAdd(), "Добавить ролики — встанут после выбранного куска")
    Btn("mtaddt", rx + g3 + 8, ry, g3, bh, "+ Текст", () => MtAddText(), "Надпись с того места, где красная полоска")
    Btn("mtaddm", rx + 2 * (g3 + 8), ry, g3, bh, "+ Музыка", () => MtAddMusic(), "Музыка на весь ролик")
    ry += bh + gp
    Btn("mtsplit", rx, ry, g4 * 1.5, bh, "Разрезать", () => MtSplit(), "Разрезать там, где красная полоска (S)")
    Btn("mtdel", rx + g4 * 1.5 + 8, ry, g4 * 1.3, bh, "Удалить", () => MtDel(), "Убрать выбранное из монтажа — сам файл останется (Delete)")
    Btn("mtl1", rx + g4 * 2.8 + 16, ry, g4 * 0.6, bh, "←", () => MtShift(-1), "Кусок раньше")
    Btn("mtr1", rx + g4 * 3.4 + 24, ry, g4 * 0.6, bh, "→", () => MtShift(1), "Кусок позже")
    ry += bh + gp
    Txt("Формат", rx + 2, ry, 80, 28, ARGB(TEXT2), 12)
    Seg("mtfmt", rx + sw - 220, ry, 220, 28, ["Обычный", "TikTok 9:16"], M.fmt + 1, (j) => MtProp("fmt", j - 1), "9:16 — берётся середина кадра")
    ry += 28 + gp
    if (M.sel = "text") {
        Btn("mtedit", rx, ry, sw - 228, 28, "Изменить", () => MtEditText(), "Поменять надпись")
        Seg("mtpos", rx + sw - 220, ry, 220, 28, ["Верх", "Центр", "Низ"], M.texts[M.si].pos, (j) => MtProp("pos", j), "Где надпись в кадре")
    } else if (M.sel != "") {
        vs := (M.sel = "music") ? [20, 50, 100] : [0, 50, 100], v := (M.sel = "music") ? M.music.vol : M.clips[M.si].vol, cur := 0
        for j, q in vs
            cur := (q = v) ? j : cur
        Txt(M.sel = "music" ? "Музыка" : "Звук куска", rx + 2, ry, 100, 28, ARGB(TEXT2), 12)
        Seg("mtvol", rx + sw - 220, ry, 220, 28, M.sel = "music" ? ["Тихо", "Средне", "Громко"] : ["Без звука", "50%", "100%"], cur, (j) => MtProp("vol", vs[j]), "Громкость")
    } else
        Txt("Кликни кусок, надпись или музыку на дорожке", rx + 2, ry, sw, 28, ARGB(TEXT3), 11)
    ry := FULL ? py + ph - 40 : ry + 28 + gp
    b2 := (sw - 8) / 2
    Btn("mtno", rx, ry, b2, FULL ? 40 : 34, M.save ? "Отмена" : "Закрыть", () => CloseModal(), M.save ? "Остановить сохранение — монтаж останется черновиком" : "Монтаж останется черновиком — вернёшься и продолжишь (Esc)")
    Btn("mtok", rx + b2 + 8, ry, b2, FULL ? 40 : 34, M.save ? "Сохраняю " M.pct "%" : "Сохранить видео", () => MtSave(), "Готовый ролик появится в «Моих видео»", "primary")
}
DrawModal() {
    global HITS_NEW
    old := HITS_NEW, HITS_NEW := []
    for ht in old                                 ; шапка (перетаскивание, спрятать, свернуть) работает и под окошком
        if (ht.y + ht.h <= HDR_H)
            HITS_NEW.Push(ht)
    AddHit(0, HDR_H, UI_W, UI_H - HDR_H, "modalbg")   ; клики мимо окошка никуда не попадают
    Box(0, 0, UI_W, UI_H, 0, ARGB("07050C", 180))
    if (MODAL = "update")
        DrawUpdModal()
    else if (MODAL = "keyoff")
        DrawKeyOffModal()
    else if (MODAL = "news")
        DrawNews()
    else if (MODAL = "color")
        DrawColorModal()
    else if (MODAL = "trim")
        DrawTrim()
    else if (MODAL = "mont")
        DrawMont()
    else if (MODAL = "cam")
        DrawCam()
    else
        DrawWelcome()
}

DrawWelcome() {
    pages := WelcomePages(), n := pages.Length, pg := Min(MODAL_PG, n), p := pages[pg]
    x := (UI_W - 332) // 2, w := 332, h := 340, y := Round((UI_H - h) / 2), cx := x + w / 2
    Box(x, y, w, h, 18, ARGB(CARD))
    GlassCard(x, y, w, h, 18, [ARGB(ACC_L, 210), ARGB(ACCENT, 50), 1], 1.3)
    if (Sea() = 5)
        Tyan(pg * 2 + 1, x + w - 34, y + 4, 62, 12)
    Ellipse(cx - 38, y + 26, 76, 76, ARGB(ACCENT, 45))
    Ellipse(cx - 30, y + 34, 60, 60, [ARGB(ACC_HI), ARGB(ACCENT), 2])
    Icon(p[1], cx - 30, y + 34, 60, 60, ARGB(ON_ACC), 21)
    Txt(p[2], x + 12, y + 112, w - 24, 32, [ARGB("FFFFFF"), ARGB(ACC_L), 0], 17, 1, 1)
    TxtWrap(p[3], x + 24, y + 152, w - 48, 110, ARGB(TEXT2), 12, 0, 1)
    dw := n * 18 - 8, dx := cx - dw / 2               ; точки страниц
    Loop n {
        a := (A_Index = pg)
        Box(dx + (A_Index - 1) * 18 - (a ? 4 : 0), y + h - 76, a ? 18 : 10, 6, 3, ARGB(a ? ACC_L : "FFFFFF", a ? 255 : 50))
    }
    Btn("wskip", x + 16, y + h - 54, 112, 38, (pg < n) ? "Пропустить" : "Назад", (pg < n) ? () => CloseModal() : () => WelcomeBack(), "")
    Btn("wnext", x + w - 16 - 150, y + h - 54, 150, 38, (pg < n) ? "Дальше  →" : "Начать!", () => WelcomeNext(), "", "primary")
}
WelcomeBack() {
    global MODAL_PG := Max(1, MODAL_PG - 1)
    Invalidate()
}

DrawNews() {
    x := (UI_W - 332) // 2, w := 332, tw := w - 82
    avail := UI_H - 80 - 150, items := [], hh := 0
    for i, c in CHANGELOG {
        th := Max(18, TxtH(c[2], 11.5, tw))
        if (hh + th + 14 > avail)
            break
        items.Push([c, th]), hh += th + 14
    }
    if !items.Length {                            ; панель низкая - хоть самое свежее, обрезанным
        th := Max(18, avail - 14)
        items.Push([CHANGELOG[1], th]), hh := th + 14
    }
    h := 80 + hh + 64, y := Round((UI_H - h) / 2)
    Box(x, y, w, h, 18, ARGB(CARD))
    GlassCard(x, y, w, h, 18, [ARGB(ACC_L, 210), ARGB(ACCENT, 50), 1], 1.3)
    Ellipse(x + 18, y + 18, 40, 40, [ARGB(ACC_HI), ARGB(ACCENT), 2])
    Icon(0xE734, x + 18, y + 18, 40, 40, ARGB(ON_ACC), 14)
    Txt("Что нового", x + 68, y + 16, w - 80, 26, [ARGB("FFFFFF"), ARGB(ACC_L), 0], 16, 1)
    Txt("PomiTrap · версия " APP_VER, x + 68, y + 40, w - 80, 18, ARGB(TEXT3), 11)
    ry := y + 76
    for i, it in items {
        top := (i = 1)
        Box(x + 16, ry + 1, 40, 19, 9.5, top ? [ARGB(ACC_HI), ARGB(ACCENT), 1] : ARGB("FFFFFF", 16), top ? 0 : ARGB("FFFFFF", 30), 1)
        Txt("v" it[1][1], x + 16, ry + 1, 40, 19, ARGB(top ? ON_ACC : TEXT2), 10, 1, 1)
        TxtWrap(it[1][2], x + 66, ry, tw, it[2] + 4, ARGB(top ? TEXT1 : TEXT2), 11.5)
        ry += it[2] + 14
    }
    Btn("newsok", x + 16, y + h - 54, w - 32, 38, "Круто!", () => CloseModal(), "", "primary")
}

; вышла новая версия - эта больше не работает, пока не обновишься
DrawUpdModal() {
    nv := updInfo ? updInfo.ver : LatestSeen()
    notes := updInfo ? updInfo.notes : ""
    x := (UI_W - 332) // 2, w := 332, nh := (notes != "") ? Min(90, TxtH(notes, 11, w - 48)) + 12 : 0
    h := 262 + nh, y := Round((UI_H - h) / 2), cx := x + w / 2
    Box(x, y, w, h, 18, ARGB(CARD))
    GlassCard(x, y, w, h, 18, [ARGB(ACC_L, 210), ARGB(ACCENT, 50), 1], 1.3)
    if (Sea() = 5)
        Tyan(7, x + w - 34, y + 4, 62, 12)
    Ellipse(cx - 36, y + 22, 72, 72, ARGB(ACCENT, 45))
    Ellipse(cx - 28, y + 30, 56, 56, [ARGB(ACC_HI), ARGB(ACCENT), 2])
    Icon(0xE896, cx - 28, y + 30, 56, 56, ARGB(ON_ACC), 20)
    Txt("Вышла версия " nv, x + 12, y + 100, w - 24, 30, [ARGB("FFFFFF"), ARGB(ACC_L), 0], 17, 1, 1)
    TxtWrap("Старая версия больше не работает. Обнови — это пара секунд: бинды, ключ и настройки останутся."
        , x + 24, y + 134, w - 48, 44, ARGB(TEXT2), 11.5, 0, 1)
    if (notes != "")
        TxtWrap(notes, x + 24, y + 184, w - 48, nh - 8, ARGB(TEXT3), 11, 0, 1)
    if (UPD_MSG != "")
        Txt(UPD_MSG, x + 12, y + h - 82, w - 24, 20, ARGB(InStr(UPD_MSG, "Не получилось") ? "FF8A8D" : ACC_L), 11, 0, 1)
    Btn("updnow", x + 16, y + h - 56, w - 32, 40, updBusy ? "Скачиваю…" : "Обновить", () => UpdateNow(), "", "primary")
}

; автор отключил доступ этому ключу (временно): бинды молчат, пока не включит обратно
DrawKeyOffModal() {
    x := (UI_W - 332) // 2, w := 332, h := 268, y := Round((UI_H - h) / 2), cx := x + w / 2
    Box(x, y, w, h, 18, ARGB(CARD))
    GlassCard(x, y, w, h, 18, [ARGB("FB923C", 190), ARGB(ACCENT, 50), 1], 1.3)
    Ellipse(cx - 36, y + 22, 72, 72, ARGB("FB923C", 40))
    Ellipse(cx - 28, y + 30, 56, 56, [ARGB("FDBA74"), ARGB("EA580C"), 2])
    Icon(0xE72E, cx - 28, y + 30, 56, 56, ARGB("FFFFFF"), 20)
    Txt("Доступ отключён", x + 12, y + 100, w - 24, 30, [ARGB("FFFFFF"), ARGB("FDBA74"), 0], 17, 1, 1)
    TxtWrap("Автор PomiTrap временно отключил доступ по ключу #" LIC_ID ". Как только его включат — всё заработает само, бинды и настройки на месте."
        , x + 24, y + 134, w - 48, 62, ARGB(TEXT2), 11.5, 0, 1)
    if (UPD_MSG != "")
        Txt(UPD_MSG, x + 12, y + h - 82, w - 24, 20, ARGB(ACC_L), 11, 0, 1)
    Btn("offchk", x + 16, y + h - 56, w - 32, 40, "Проверить ещё раз", () => (UpdSet("Проверяю…", ""), CheckUpdate(true)), "", "primary")
}

; текст с переносом строк (в отличие от Txt) и его высота
TxtFmtWrap(align) {
    static fmts := Map()
    if !fmts.Has(align) {
        f := 0
        DllCall("gdiplus\GdipCreateStringFormat", "Int", 0, "Int", 0, "Ptr*", &f)
        DllCall("gdiplus\GdipSetStringFormatAlign", "Ptr", f, "Int", align)
        fmts[align] := f
    }
    return fmts[align]
}
TxtWrap(str, x, y, w, h, col, size, wt := 0, align := 0) {
    rc := Buffer(16), br := 0
    NumPut("Float", x, "Float", y, "Float", w, "Float", h, rc)
    DllCall("gdiplus\GdipCreateSolidFill", "UInt", col, "Ptr*", &br)
    DllCall("gdiplus\GdipDrawString", "Ptr", DG, "WStr", String(str), "Int", -1, "Ptr", Font(size, wt), "Ptr", rc, "Ptr", TxtFmtWrap(align), "Ptr", br)
    DllCall("gdiplus\GdipDeleteBrush", "Ptr", br)
}
TxtH(str, size, w, wt := 0) {
    rc := Buffer(16, 0), out := Buffer(16, 0)
    NumPut("Float", 0, "Float", 0, "Float", w, "Float", 2000, rc)
    DllCall("gdiplus\GdipMeasureString", "Ptr", DG, "WStr", String(str), "Int", -1, "Ptr", Font(size, wt), "Ptr", rc
        , "Ptr", TxtFmtWrap(0), "Ptr", out, "Ptr", 0, "Ptr", 0)
    return NumGet(out, 12, "Float")
}

; ---------- запуск ----------
A_TrayMenu.Insert("1&", "Открыть панель", ShowPanel)
A_TrayMenu.Insert("2&", "Настройки", ShowSettings)
A_TrayMenu.Insert("3&", "Вкл / выкл макрос", (*) => ToggleMaster())
A_TrayMenu.Insert("4&", "Проверить обновления", (*) => CheckUpdate(true))
A_TrayMenu.Insert("5&", "Что нового", (*) => ShowModal("news"))
A_TrayMenu.Insert("6&")
A_TrayMenu.Default := "Открыть панель"
A_TrayMenu.ClickCount := 1

ApplyBinds()
UiInit()                                  ; панель - на прежнее место (если монитор на месте), иначе по центру
UpdateLabels()
SetTimer StatTick, 1000                   ; история нажатий для вкладки "Монитор"
SetTimer AfkTick, 2000                    ; анти-АФК (следит за нажатиями в Roblox; прыгает, только если включён)
SetTimer OvTick, 300                      ; визуалы в игре: снег, листья, тянки поверх Roblox
CatHookStart()                            ; хук клавиатуры для «Клавы и мыши на экране» (раньше - для котика)
SetTimer KvTick, -500                     ; клава и мышь поверх Roblox (выключено - таймер сам встаёт)
SetTimer FFStartDeploy, -4000            ; флаги без лаунчера: Roblox мог обновиться - разложить в новую папку
HotIf ChatCond                            ; пауза в чате - только в окне Roblox; ~ - клавиши идут в игру как обычно
for hk in ["~sc035", "~NumpadDiv"]        ; "/" (и на цифровом блоке) открывает чат
    Hotkey hk, ChatOpen
for hk in ["~*Enter", "~*NumpadEnter", "~*Escape", "~*LButton"]
    Hotkey hk, ChatClose
HotIf

UpdAfterStart()
SetTimer () => CheckUpdate(), -2000
SetTimer () => (SndFile("on"), SndFile("off"), SndFile("prof"), SndFile("combo")), -3000   ; звуки готовы заранее
SetTimer () => CheckUpdate(), 300000                   ; и каждые 5 минут: новая версия, отзыв или отключение ключа
if (LIC != "owner" && LatestSeen() > APP_VER)
    SetOutdated()
if (LIC = "key") {                                     ; доступ был отключён - и без интернета остаётся отключённым
    offId := ""
    try offId := RegRead("HKCU\Software\pomimakro", "KeyOff")
    if (offId = LIC_ID)
        SetKeyOff(true)
}
if TRIAL
    SetTimer TrialTick, 1000
if (IniRead(INI, "Main", "Welcomed", "") = "") {       ; первый запуск - знакомство; у старых пользователей - нет
    if (IniRead(INI, "Main", "Tab", "") != "" || IniRead(INI, "Main", "PosX", "") != "") {
        try IniWrite 1, INI, "Main", "Welcomed"
    } else if (MODAL = "")
        ShowModal("welcome", false)
}

; ---------- выход на всякий случай (не меняется в настройках) ----------
#SuspendExempt
^!x::ExitApp
#SuspendExempt false
