#Requires AutoHotkey v2.0
#SingleInstance Force
#MaxThreadsPerHotkey 2      ; чтобы вторым нажатием можно было выключить спам/автоклик

; pomimakro: три комбо скиллов + спам клавиши + автокликер.
; Какие кнопки что жмут - меняется в окне "Настройки" (кнопка внизу на панели),
; там же размер панели и скорость автоклика. Всё сохраняется в macros.ini рядом со скриптом.
; По умолчанию:
;   передняя боковушка (XButton2) -> Z, потом X
;   задняя боковушка  (XButton1) -> X, потом Z
;   3 комбо (C+V)               -> кнопка не назначена
;   Tab                         -> вкл/выкл спам R
;   колёсико (держать)          -> автоклик ПКМ 120 раз в секунду
; В настройках правый клик по кнопке запуска - убрать бинд.
; На панели у каждой строки третья кнопка "Отключить": строка перестаёт срабатывать, пока не нажмёшь её ещё раз.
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
global APP_VER    := 3     ; номер версии: при каждом выкладывании обновления +1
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
OwnerPrint() => SubStr(Sha256Hex(MachineId() "|" StrLower(A_ComputerName) "|" StrLower(A_UserName)), 1, 16)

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
    guest := false
    for a in A_Args
        if (a = "--as-guest")                   ; проверить окно ключа на своём ПК
            guest := true
    if (!guest && OwnerPrint() == OWNER_PC)
        return
    k := IniRead(INI, "Access", "Key", ""), act := IniRead(INI, "Access", "Act", "")
    if (k != "" && KeyOk(k) && act == ActCode(k))
        return
    AskKey()
}

AskKey() {
    kg := Gui("-MinimizeBox -MaximizeBox", "pomimakro — вход")
    kg.BackColor := "F4EEFC"
    kg.MarginX := 18, kg.MarginY := 14
    kg.SetFont("s12 bold c6A4BB8", "Segoe UI")
    kg.AddText("w300", "Нужен ключ доступа")
    kg.SetFont("s9 norm c202020")
    kg.AddText("w300 y+4", "Вводится один раз — дальше макрос запускается сам.`nКлюч дают у автора: длинный, с PM- в начале.`nСкопируй и вставь его целиком (Ctrl+V).")
    kg.SetFont("s10 norm c202020", "Consolas")
    ed := kg.AddEdit("w300 y+12 r1 Limit300")
    kg.SetFont("s9 norm cC0392B", "Segoe UI")
    err := kg.AddText("w300 y+6 h16", "")
    kg.SetFont("s10 norm c202020")
    btn := kg.AddButton("w300 h32 y+2 Default", "Войти")
    btn.OnEvent("Click", Submit)
    kg.OnEvent("Close", (*) => ExitApp())
    kg.OnEvent("Escape", (*) => ExitApp())
    Submit(*) {
        if KeyOk(ed.Value) {
            try {
                IniWrite KeyFmt(ed.Value), INI, "Access", "Key"
                IniWrite ActCode(ed.Value), INI, "Access", "Act"
            } catch {    ; папка только для чтения (Program Files и т.п.) - раньше тут вылетала ошибка AHK
                MsgBox "Ключ верный, но запомнить его не получилось: в папку макроса нельзя записывать.`n"
                    . "Перенеси папку pomimakro, например, на рабочий стол - иначе ключ спросит при каждом запуске."
                    , "pomimakro", "Icon! Owner" kg.Hwnd
            }
            kg.Destroy()
        } else {
            err.Value := "Неверный ключ — проверь, что скопирован целиком"
            ed.Focus()
        }
    }
    kg.Show()
    WinWaitClose("ahk_id " kg.Hwnd)              ; дальше скрипт идёт только с верным ключом
}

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
global TRIGGERS := ["m1t", "m2t", "m3t", "st", "ct", "ht", "xt"]
global MOUSE_SHORT := Map("XButton2", "перед. бок.", "XButton1", "задн. бок.", "MButton", "колёсико")   ; для подписей на кнопках

global B := Map()
for k, v in DEFAULTS
    B[k] := IniRead(INI, "Binds", k, v)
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

; отключённые строки (третья кнопка "Отключить" на панели): их кнопка запуска не перехватывается вообще,
; клавиша работает как обычно. m1..m3 - комбо, s - спам, c - автоклик. Хранится в macros.ini, [Off].
global OFF := Map()
Loop COMBOS
    OFF["m" A_Index] := (IniRead(INI, "Off", "m" A_Index, 0) = "1")
for r in ["s", "c"]
    OFF[r] := (IniRead(INI, "Off", r, 0) = "1")

InList(arr, val) {
    for v in arr
        if (v = val)
            return true
    return false
}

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
PressCombo(first, second, onB, offB, hold) {
    global tapKey, comboFirst, firstUpAt
    Flash(onB, offB)
    ; Critical - после Flash (SetLook внутри снимает Critical). Иначе второе комбо, нажатое через пару мс,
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
    PressCombo(B["m" i "a"], B["m" i "b"], comboOn[i], comboOff[i], B["m" i "h"])
}
ComboUp(i, *) => comboHeld[i] := false
ComboFlash(i, *) => OFF["m" i] ? 0 : Flash(comboOn[i], comboOff[i])   ; отключённая строка не мигает

TapSecond() {
    global tapDownKey
    if (A_TickCount > tapUntil) {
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
    if (tapDownKey = "")
        return
    Send "{Blind}{" tapDownKey " up}"
    tapDownKey := ""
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

; на панели на миг загорается "Включить", потом обратно "Выключить"
; (у каждой строки один таймер "погасить": частые нажатия продлевают вспышку, а не гасят её раньше времени)
Flash(onB, offB) {
    static offFns := Map()
    SetLook(onB, true), SetLook(offB, false)
    if !offFns.Has(onB.Hwnd)
        offFns[onB.Hwnd] := () => (SetLook(onB, false), SetLook(offB, true))
    SetTimer offFns[onB.Hwnd], -200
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
    global workerOn, clickDownNow
    if workerOn
        return
    workerOn := true
    nextSpam := 0, nextClick := 0, upAt := 0, btn := "", wasClicking := false
    while (spamming || clicking || upAt) {
        t := Now()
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
            btn := B["cb"]
            iv := 1000.0 / B["cps"]
            clickDownNow := btn
            Send "{Blind}{" btn " down}"
            upAt := t + iv / 2
            nextClick += iv
            if (t - nextClick > 50)         ; не догонять после лагов
                nextClick := t + iv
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
    spamming := true
    spamStopAt := B["sx"] ? A_TickCount + B["sx"] * 1000 : 0   ; 0 = не выключать самим
    UpdateUI()
    if (B["sm"] = "toggle")
        Tip(B["skn"] ": ВКЛ")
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
        Tip(B["skn"] ": выкл")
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

; ---------- автокликер ----------
StartClick() {
    global clicking
    if (clicking || OFF["c"])
        return
    clicking := true
    UpdateUI()
    if (B["cm"] = "toggle")
        Tip("Автоклик: ВКЛ")
    StartWorker()
}

StopClick() {
    global clicking
    if !clicking
        return
    clicking := false
    UpdateUI()
    if (B["cm"] = "toggle")
        Tip("Автоклик: выкл")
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

; подсказка у курсора, сама пропадает через 0.8 с
; (один таймер на все подсказки: иначе таймер старой подсказки гасил новую раньше времени)
Tip(text) {
    ToolTip text
    SetTimer TipOff, -800
}
TipOff() => ToolTip()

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
    ; хоткеи пересоздаются - отпускание кнопки, которую держали в этот момент, уже не поймаем.
    ; Раньше тут чистился только trigDown, а "зажато" (held и т.п.) оставалось - и следующее нажатие
    ; этой кнопки молча игнорировалось (спам/автоклик не включались с первого раза)
    ReleaseHolds()
    Loop COMBOS
        if (B["m" A_Index "t"] != "" && !OFF["m" A_Index])
            RegTrig(B["m" A_Index "t"], ComboFire.Bind(A_Index), ComboUp.Bind(A_Index))
    if (B["st"] != "" && !OFF["s"])
        RegTrig(B["st"], SpamDown, SpamUp)
    if (B["ct"] != "" && !OFF["c"])
        RegTrig(B["ct"], ClickDown, ClickUp)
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
    if (SubStr(hk, -3) = " up") {
        base := SubStr(hk, 1, -3)
        if !trigDown.Has(base)
            return false
        trigDown.Delete(base)                   ; тоже здесь, а не в потоке - иначе серия быстрых нажатий путается
        return true
    }
    ok := !(GetKeyState("Alt") || GetKeyState("LWin") || GetKeyState("RWin"))
    if ok
        trigDown[hk] := true
    return ok
}

; кнопка запуска: downFn - на нажатие, upFn - на отпускание (0 - не нужно)
RegTrig(code, downFn, upFn := 0) {
    name := HkName(code)
    if MOUSE_NAMES.Has(code) {            ; мышь - как раньше, без условия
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
        IniWrite B[k], INI, "Binds", k
}

; ---------- панель ----------
g := Gui("+Resize -MaximizeBox", "pomimakro")   ; +Resize - окно можно растягивать (см. "растягивание окон")
g.BackColor := "FFFFFF"
g.MarginX := P(20)
g.MarginY := 0
g.SetFont(, "Segoe UI")

; ---------- картинки через GDI+ (плавное масштабирование; фон и логотипы) ----------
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

; картинка w x h: залита цветом fill (RRGGBB, "" = прозрачно), поверх file "обложкой"
; (пропорции сохраняются, лишнее обрезается поровну). Возвращает HBITMAP для Picture.
RenderPic(w, h, file := "", fill := "") {
    GdipStart()
    bmp := 0, gr := 0, img := 0, attr := 0, hbm := 0
    DllCall("gdiplus\GdipCreateBitmapFromScan0", "Int", w, "Int", h, "Int", 0, "Int", 0x26200A, "Ptr", 0, "Ptr*", &bmp)
    DllCall("gdiplus\GdipGetImageGraphicsContext", "Ptr", bmp, "Ptr*", &gr)
    DllCall("gdiplus\GdipSetInterpolationMode", "Ptr", gr, "Int", 7)   ; HighQualityBicubic
    DllCall("gdiplus\GdipSetPixelOffsetMode", "Ptr", gr, "Int", 4)     ; Half - 1:1 без размытия
    DllCall("gdiplus\GdipGraphicsClear", "Ptr", gr, "UInt", (fill = "") ? 0 : 0xFF000000 | Integer("0x" fill))
    if (file != "" && !DllCall("gdiplus\GdipCreateBitmapFromFile", "WStr", file, "Ptr*", &img) && img) {
        iw := 0, ih := 0
        DllCall("gdiplus\GdipGetImageWidth", "Ptr", img, "UInt*", &iw)
        DllCall("gdiplus\GdipGetImageHeight", "Ptr", img, "UInt*", &ih)
        k := Max(w / iw, h / ih)
        dw := iw * k, dh := ih * k
        DllCall("gdiplus\GdipCreateImageAttributes", "Ptr*", &attr)
        DllCall("gdiplus\GdipSetImageAttributesWrapMode", "Ptr", attr, "Int", 3, "UInt", 0, "Int", 0)   ; без тёмной каймы по краям
        DllCall("gdiplus\GdipDrawImageRectRect", "Ptr", gr, "Ptr", img
            , "Float", (w - dw) / 2, "Float", (h - dh) / 2, "Float", dw, "Float", dh
            , "Float", 0, "Float", 0, "Float", iw, "Float", ih, "Int", 2, "Ptr", attr, "Ptr", 0, "Ptr", 0)
        DllCall("gdiplus\GdipDisposeImageAttributes", "Ptr", attr)
        DllCall("gdiplus\GdipDisposeImage", "Ptr", img)
    }
    DllCall("gdiplus\GdipCreateHBITMAPFromBitmap", "Ptr", bmp, "Ptr*", &hbm, "UInt", 0xFFFFFFFF)
    DllCall("gdiplus\GdipDeleteGraphics", "Ptr", gr)
    DllCall("gdiplus\GdipDisposeImage", "Ptr", bmp)
    return hbm
}

; ---------- вид: цвет кнопок и фон (меняются в настройках -> Редактор) ----------
global DEF_BTN := "CDB8F0"   ; мягкий фиолетовый
BTN_COLOR := IniRead(INI, "Main", "BtnColor", DEF_BTN)
if !RegExMatch(BTN_COLOR, "^[0-9A-Fa-f]{6}$")
    BTN_COLOR := DEF_BTN
if (BTN_COLOR = DEF_BTN)
    BTN_PRESSED := "B49CE6", SET_COLOR := "E3D6F7"   ; родные оттенки
else    ; у очень тёмного цвета "темнее" не видно (у чёрного нажатая = обычная) - тогда нажатая светлее
    BTN_PRESSED := MixColor(BTN_COLOR, Luma(BTN_COLOR) < 50 ? "FFFFFF" : "000000", Luma(BTN_COLOR) < 50 ? 0.22 : 0.14)
    , SET_COLOR := MixColor(BTN_COLOR, "FFFFFF", 0.5)
SET_ACTIVE := BTN_PRESSED                  ; в настройках: та, на которую назначаем / выбранная
TXT_COLOR := (Luma(BTN_COLOR) < 128) ? "FFFFFF" : "202020"   ; на тёмных кнопках - белый текст
; цветной текст (подписи строк на панели, всё в настройках) - тёмный оттенок цвета кнопок; у родного - родной фиолетовый
TXT_ACCENT := (BTN_COLOR = DEF_BTN) ? "6A4BB8" : AccentColor(BTN_COLOR)

; тот же оттенок, но насыщенный и темнее (как 6A4BB8 у фиолетовых кнопок); серые остаются серыми
AccentColor(c) {
    rr := Integer("0x" SubStr(c, 1, 2)) / 255, gg := Integer("0x" SubStr(c, 3, 2)) / 255, bb := Integer("0x" SubStr(c, 5, 2)) / 255
    mx := Max(rr, gg, bb), mn := Min(rr, gg, bb), d := mx - mn
    lig := (mx + mn) / 2
    hue := 0, sat := 0
    if (d > 0) {
        sat := d / (1 - Abs(2 * lig - 1))
        hue := (mx = rr) ? 60 * Mod((gg - bb) / d + 6, 6)
             : (mx = gg) ? 60 * ((bb - rr) / d + 2)
             :             60 * ((rr - gg) / d + 4)
    }
    if (sat >= 0.08)
        sat := Min(Max(sat, 0.4), 0.5)          ; не блёкло и не кислотно
    lig := 0.45
    ch := (1 - Abs(2 * lig - 1)) * sat
    xx := ch * (1 - Abs(Mod(hue / 60, 2) - 1))
    mm := lig - ch / 2
    seg := Floor(hue / 60)
    rgb := (seg = 0) ? [ch, xx, 0] : (seg = 1) ? [xx, ch, 0] : (seg = 2) ? [0, ch, xx]
         : (seg = 3) ? [0, xx, ch] : (seg = 4) ? [xx, 0, ch] : [ch, 0, xx]
    return Format("{:02X}{:02X}{:02X}", Round((rgb[1] + mm) * 255), Round((rgb[2] + mm) * 255), Round((rgb[3] + mm) * 255))
}
BTN_ALPHA   := 230        ; непрозрачность 0-255 (230 = прозрачные на 10%)

; мини-обводка по периметру окна - цвет рамки Windows 11 (DWMWA_BORDER_COLOR), в тон тексту/кнопкам;
; идёт по скруглённым углам вместе с заголовком. На Windows 10 вызов просто ничего не делает.
SetBorder(hwnd) {
    c := Integer("0x" TXT_ACCENT)
    clr := ((c & 0xFF) << 16) | (c & 0xFF00) | ((c >> 16) & 0xFF)   ; RRGGBB -> COLORREF (00BBGGRR)
    try DllCall("dwmapi\DwmSetWindowAttribute", "Ptr", hwnd, "UInt", 34, "UInt*", clr, "UInt", 4)
}
SetBorder(g.Hwnd)

; смесь двух цветов RRGGBB: t=0 - первый, t=1 - второй
MixColor(c1, c2, t) {
    res := ""
    Loop 3 {
        v1 := Integer("0x" SubStr(c1, 2 * A_Index - 1, 2)), v2 := Integer("0x" SubStr(c2, 2 * A_Index - 1, 2))
        res .= Format("{:02X}", Round(v1 + (v2 - v1) * t))
    }
    return res
}
Luma(c) => 0.299 * Integer("0x" SubStr(c, 1, 2)) + 0.587 * Integer("0x" SubStr(c, 3, 2)) + 0.114 * Integer("0x" SubStr(c, 5, 2))

; фон панели: свой (custom-bg.* из редактора) или родной
BgFile() {
    f := IniRead(INI, "Main", "Bg", "")
    return (f != "" && FileExist(A_ScriptDir "\" f)) ? A_ScriptDir "\" f : A_ScriptDir "\macros-bg.png"
}

; фон - картинка (добавляется первой, остальное рисуется поверх; нарисуем ниже, когда известна высота окна)
BG_W := P(316)   ; ширина панели
bg := g.AddPicture("x0 y0 w" BG_W " h" P(10), "HBITMAP:" RenderPic(1, 1, "", "FFFFFF"))
; картинку - в самый низ, чтобы при перерисовке она не закрывала кнопки (HWND_BOTTOM, без сдвига/размера)
DllCall("user32\SetWindowPos", "Ptr", bg.Hwnd, "Ptr", 1, "Int", 0, "Int", 0, "Int", 0, "Int", 0, "UInt", 0x13)

global allBtns := []

; самодельные кнопки: мягко-фиолетовые, нажатая темнее, все кликабельные
MakeBtn(opts, text, fn) {
    ; 0x200 - текст по центру по вертикали, E0x80000 - слой, чтобы кнопку можно было сделать полупрозрачной
    b := g.AddText(opts " Center 0x200 +E0x80000 Background" BTN_COLOR, text)
    MakeSemiTransparent(b)
    b.OnEvent("Click", fn)
    b.OnEvent("DoubleClick", fn)   ; чтобы быстрые клики не терялись
    allBtns.Push(b)
    return b
}

MakeSemiTransparent(b) {
    b.Opt("+E0x80000")
    DllCall("user32\SetLayeredWindowAttributes", "Ptr", b.Hwnd, "UInt", 0, "UChar", BTN_ALPHA, "UInt", 2)
}

; закруглённые края: обрезаем кнопку по скруглённому прямоугольнику
RoundBtn(b) => RoundCtl(b, P(18))

RoundCtl(b, r) {
    rc := Buffer(16)
    DllCall("GetWindowRect", "Ptr", b.Hwnd, "Ptr", rc)
    w := NumGet(rc, 8, "Int") - NumGet(rc, 0, "Int")
    h := NumGet(rc, 12, "Int") - NumGet(rc, 4, "Int")
    r := Round(r * A_ScreenDPI / 96)          ; окно в настоящих пикселях - и радиус тоже (при 150% углы были почти прямые)
    rgn := DllCall("gdi32\CreateRoundRectRgn", "Int", 0, "Int", 0, "Int", w + 1, "Int", h + 1
        , "Int", r, "Int", r, "Ptr")
    DllCall("user32\SetWindowRgn", "Ptr", b.Hwnd, "Ptr", rgn, "Int", true)
}

RoundAll() {
    for b in allBtns
        RoundBtn(b)
}

SetLook(b, active) {
    Critical   ; не даём таймеру мигания влезть посередине - иначе кнопка может пропасть
    b.Opt("Background" (active ? BTN_PRESSED : BTN_COLOR))   ; нажатая - чуть темнее
    MakeSemiTransparent(b)   ; смена цвета сбивает прозрачность - включаем заново
    b.Redraw()
    ; ещё раз после перерисовки: без этого полупрозрачная кнопка иногда становится невидимой
    DllCall("user32\SetLayeredWindowAttributes", "Ptr", b.Hwnd, "UInt", 0, "UChar", BTN_ALPHA, "UInt", 2)
    DllCall("user32\InvalidateRect", "Ptr", b.Hwnd, "Ptr", 0, "Int", true)
    Critical "Off"   ; обязательно снять, иначе спам нельзя будет выключить
}

SH := P(27), BW := P(124), BH := SH, GAP := P(12), TW := 2 * BW + GAP, ROW_GAP := P(14), VG := P(9)   ; все кнопки высотой как "Настройки"; VG - отступ между кнопками по вертикали
g.MarginX := (BG_W - TW) // 2   ; кнопки по центру окна

; подпись строки (тёмно-фиолетовая, в тон кнопкам)
RowLabel(first := false) {
    g.SetFont(FS(10) " bold c" TXT_ACCENT)
    l := g.AddText("xm y" (first ? P(10) : "+" ROW_GAP) " w" TW " BackgroundTrans")
    g.SetFont(FS(10) " norm c" TXT_COLOR)
    return l
}

; в строке три кнопки: Включить / Выключить / Отключить, вместе - той же ширины, что и раньше две
GAP3 := P(8), BW3 := (TW - 2 * GAP3) // 3, BW3L := TW - 2 * BW3 - 2 * GAP3   ; последняя добирает остаток до края

global comboLbl := [], comboOn := [], comboOff := [], comboDis := []
Loop COMBOS {
    comboLbl.Push(RowLabel(A_Index = 1))
    comboOn.Push(MakeBtn("xm y+" P(6) " w" BW3 " h" BH, "Включить",  ComboFlash.Bind(A_Index)))
    comboOff.Push(MakeBtn("x+" GAP3 " w" BW3 " h" BH,   "Выключить", ComboFlash.Bind(A_Index)))
    comboDis.Push(MakeBtn("x+" GAP3 " w" BW3L " h" BH,  "Отключить", ToggleOff.Bind("m" A_Index)))
}

spamLbl := RowLabel()
; строка отключена - "Включить" молчал; теперь подсказка, почему не включается
onSpam  := MakeBtn("xm y+" P(6) " w" BW3 " h" BH, "Включить",  (*) => OFF["s"] ? Tip("Строка отключена") : StartSpam())
offSpam := MakeBtn("x+" GAP3 " w" BW3 " h" BH,    "Выключить", (*) => StopSpam())
disSpam := MakeBtn("x+" GAP3 " w" BW3L " h" BH,   "Отключить", ToggleOff.Bind("s"))

clickLbl := RowLabel()
onClick  := MakeBtn("xm y+" P(6) " w" BW3 " h" BH, "Включить",  (*) => OFF["c"] ? Tip("Строка отключена") : StartClick())
offClick := MakeBtn("x+" GAP3 " w" BW3 " h" BH,    "Выключить", (*) => StopClick())
disClick := MakeBtn("x+" GAP3 " w" BW3L " h" BH,   "Отключить", ToggleOff.Bind("c"))

; третья кнопка: отключить строку целиком (кнопка запуска перестаёт срабатывать) / нажать ещё раз - вернуть
ToggleOff(row, *) {
    OFF[row] := !OFF[row]
    IniWrite OFF[row] ? 1 : 0, INI, "Off", row
    if (row = "s")
        StopSpam()
    if (row = "c")
        StopClick()
    if (SubStr(row, 1, 1) = "m" && OFF[row])
        StopCombos()
    ReleaseHolds()                         ; отпускание клавиши уже не поймаем - сбрасываем "зажата"
    ApplyBinds()
    UpdateUI()
    Tip(OFF[row] ? "Отключено" : "Снова работает")
}

; отключённая строка - третья кнопка темнее и пишет "Отключено"
DisLook(b, row) {
    t := OFF[row] ? "Отключено" : "Отключить"
    if (b.Text != t)
        b.Text := t
    SetLook(b, OFF[row])
}

; кнопка-логотип: прозрачная картинка из папки logos под текущий масштаб на цвете кнопок.
; Если картинки нет - обычная кнопка с текстом.
LogoBtn(opts, w, h, name, text, url) {
    f := A_ScriptDir "\logos\" name "-" SCALE ".png"
    if !FileExist(f)                   ; размер не из 100-200 (растянули окно) - берём самую крупную, GDI+ плавно уменьшит
        f := A_ScriptDir "\logos\" name "-200.png"
    if !FileExist(f)
        return MakeBtn(opts " w" w " h" h, text, (*) => OpenUrl(url))
    b := g.AddPicture(opts " w" w " h" h " +E0x80000", "HBITMAP:" RenderPic(w, h, f, BTN_COLOR))
    MakeSemiTransparent(b)
    b.OnEvent("Click", (*) => OpenUrl(url))
    allBtns.Push(b)   ; скругление и перерисовка - как у остальных кнопок
    return b
}

; Discord: если стоит приложение - открываем его ссылкой discord:// (иначе сайт).
; Запуск Update.exe --processStart не годится: когда Discord уже сидит в трее, второй запуск просто
; закрывается и окно не показывает. Ссылку Discord обрабатывает сам: достаёт окно из трея
; (или запускается, если не запущен) и остаётся на том же чате.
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

; внизу - TikTok / YouTube / ChatGPT / Discord логотипами в один ряд (сайты - в браузере по умолчанию), под ними настройки
; ширина каждой - четверть ряда шириной с "Настройки" (картинки в logos нарисованы ровно под неё)
LOGO_W := (TW - 3 * GAP) // 4
g.SetFont(FS(10) " norm c" TXT_COLOR)
LogoBtn("xm y+" P(18), LOGO_W, SH, "tiktok",  "TikTok",  "https://www.tiktok.com")
LogoBtn("x+" GAP,     LOGO_W, SH, "youtube", "YouTube", "https://www.youtube.com")
LogoBtn("x+" GAP,     LOGO_W, SH, "chatgpt", "ChatGPT", "https://chatgpt.com")
LogoBtn("x+" GAP,     LOGO_W, SH, "discord", "Discord", DISCORD_RUN)
setBtn := MakeBtn("xm y+" VG " w" TW " h" SH, "Настройки", (*) => ShowSettings())   ; во всю ширину, как две кнопки

; в самом низу - спрятать / закрыть
g.SetFont(FS(10) " norm c" TXT_COLOR)
hideBtn := MakeBtn("xm y+" VG " w" BW " h" BH, "", HidePanel)
lastBtn := MakeBtn("x+" GAP " w" BW " h" BH, "", (*) => ExitApp())

; высота окна - по нижней кнопке; картинку - по центру по высоте
lastBtn.GetPos(, &sy, , &sh)
WIN_H := sy + sh + P(12)
; фон: на всё окно, пропорции картинки сохраняем, лишнее за краем поровну
bg.Move(0, 0, BG_W, WIN_H)
bg.Value := "*w" BG_W " *h" WIN_H " HBITMAP:" RenderPic(BG_W, WIN_H, BgFile(), "FFFFFF")

g.OnEvent("Close", HidePanel)
g.OnEvent("Size", WinSized)
AddFrame(g, P(3), bg, () => [BgFile(), 0, 0, BG_W, WIN_H])

; обводка 3 px по краю окна изнутри: 4 полоски цвета акцента поверх фона, ездят за размером окна
; (растягивание, анимация редактора). Снаружи по заголовку - тонкая рамка Windows (SetBorder) того же цвета.
; Углы скруглены изнутри: в каждом углу картинка c x c - тот же кусок фона и сглаженная дуга рамки
; (регион окна дуги не сглаживает - была "лесенка" из лишних пикселей).
; bgCtl - картинка фона окна (уголки встают сразу над ней, под подписями); imgFn() -> [файл, x, y, w, h] -
; где в окне лежит фон (картинка вписана "обложкой" в этот прямоугольник).
AddFrame(gui, t, bgCtl, imgFn, ri := 0) {
    ri := ri ? ri : t + Round(t * 5 / 3)          ; радиус дуги изнутри (3 px рамки -> 8)
    c := t + ri
    f := []
    Loop 4
        f.Push(gui.AddText("x0 y0 w1 h1 Background" TXT_ACCENT))
    ; Порядок важен: фон создан первым и стоит первым в списке окон - Windows рисует его раньше всех,
    ; остальное ложится сверху. Уголки ставим сразу за фоном: рисуются после фона, но до подписей.
    ; (Если фон переставить в конец списка - он закрашивает подписи и рамку.)
    Loop 4 {
        p := gui.AddPicture("x0 y0 w" c " h" c, "HBITMAP:" RenderPic(1, 1, "", "FFFFFF"))
        DllCall("user32\SetWindowPos", "Ptr", p.Hwnd, "Ptr", bgCtl.Hwnd, "Int", 0, "Int", 0, "Int", 0, "Int", 0, "UInt", 0x13)
        f.Push(p)
    }
    st := {w: 0, h: 0}
    gui.OnEvent("Size", (gg, mm, *) => (mm = -1) ? 0 : PlaceFrame(gg, f, st, t, ri, c, imgFn))
    return f
}
PlaceFrame(gui, f, st, t, ri, c, imgFn) {
    ; размер берём сами: GetClientPos отдаёт его в тех же единицах, что и Move (с учётом масштаба Windows) -
    ; так рамка не уезжает за край окна при 125-150%
    gui.GetClientPos(, , &w, &h)
    f[1].Move(0, 0, w, t), f[2].Move(0, h - t, w, t)
    f[3].Move(0, 0, t, h), f[4].Move(w - t, 0, t, h)
    if (st.w = w && st.h = h)
        return
    st.w := w, st.h := h
    img := imgFn()
    for i, xy in [[0, 0], [w - c, 0], [0, h - c], [w - c, h - c]] {
        f[4 + i].Move(xy[1], xy[2], c, c)
        f[4 + i].Value := "*w" c " *h" c " HBITMAP:" RenderCorner(c, xy[1], xy[2], w, h, t, ri, img)
    }
}

; угол (ox, oy) окна w x h: кусок фона img = [файл, x, y, w, h] и сверху рамка толщиной t
; со сглаженным скруглением радиуса ri изнутри
RenderCorner(c, ox, oy, w, h, t, ri, img) {
    static cache := Map()                         ; картинки фона не грузим с диска на каждый кадр анимации
    GdipStart()
    bmp := 0, gr := 0, attr := 0, hbm := 0, path := 0, br := 0
    DllCall("gdiplus\GdipCreateBitmapFromScan0", "Int", c, "Int", c, "Int", 0, "Int", 0x26200A, "Ptr", 0, "Ptr*", &bmp)
    DllCall("gdiplus\GdipGetImageGraphicsContext", "Ptr", bmp, "Ptr*", &gr)
    DllCall("gdiplus\GdipSetInterpolationMode", "Ptr", gr, "Int", 7)
    DllCall("gdiplus\GdipSetPixelOffsetMode", "Ptr", gr, "Int", 4)
    DllCall("gdiplus\GdipGraphicsClear", "Ptr", gr, "UInt", 0xFFFFFFFF)
    file := img[1]
    if (file != "" && !cache.Has(file)) {
        im := 0
        cache[file] := (!DllCall("gdiplus\GdipCreateBitmapFromFile", "WStr", file, "Ptr*", &im) && im) ? im : 0
    }
    if (file != "" && cache[file]) {
        im := cache[file], iw := 0, ih := 0
        DllCall("gdiplus\GdipGetImageWidth", "Ptr", im, "UInt*", &iw)
        DllCall("gdiplus\GdipGetImageHeight", "Ptr", im, "UInt*", &ih)
        k := Max(img[4] / iw, img[5] / ih), dw := iw * k, dh := ih * k     ; как в RenderPic: "обложка"
        DllCall("gdiplus\GdipCreateImageAttributes", "Ptr*", &attr)
        DllCall("gdiplus\GdipSetImageAttributesWrapMode", "Ptr", attr, "Int", 3, "UInt", 0, "Int", 0)
        DllCall("gdiplus\GdipDrawImageRectRect", "Ptr", gr, "Ptr", im
            , "Float", img[2] + (img[4] - dw) / 2 - ox, "Float", img[3] + (img[5] - dh) / 2 - oy, "Float", dw, "Float", dh
            , "Float", 0, "Float", 0, "Float", iw, "Float", ih, "Int", 2, "Ptr", attr, "Ptr", 0, "Ptr", 0)
        DllCall("gdiplus\GdipDisposeImageAttributes", "Ptr", attr)
    }
    ; рамка = прямоугольник окна минус скруглённый прямоугольник внутри (заливка "чётно-нечётно")
    DllCall("gdiplus\GdipSetSmoothingMode", "Ptr", gr, "Int", 4)       ; AntiAlias
    DllCall("gdiplus\GdipCreatePath", "Int", 0, "Ptr*", &path)
    DllCall("gdiplus\GdipAddPathRectangle", "Ptr", path, "Float", -ox, "Float", -oy, "Float", w, "Float", h)
    x := t - ox, y := t - oy, iw2 := w - 2 * t, ih2 := h - 2 * t, d := 2 * ri
    DllCall("gdiplus\GdipStartPathFigure", "Ptr", path)
    DllCall("gdiplus\GdipAddPathArc", "Ptr", path, "Float", x, "Float", y, "Float", d, "Float", d, "Float", 180, "Float", 90)
    DllCall("gdiplus\GdipAddPathArc", "Ptr", path, "Float", x + iw2 - d, "Float", y, "Float", d, "Float", d, "Float", 270, "Float", 90)
    DllCall("gdiplus\GdipAddPathArc", "Ptr", path, "Float", x + iw2 - d, "Float", y + ih2 - d, "Float", d, "Float", d, "Float", 0, "Float", 90)
    DllCall("gdiplus\GdipAddPathArc", "Ptr", path, "Float", x, "Float", y + ih2 - d, "Float", d, "Float", d, "Float", 90, "Float", 90)
    DllCall("gdiplus\GdipClosePathFigure", "Ptr", path)
    DllCall("gdiplus\GdipCreateSolidFill", "UInt", 0xFF000000 | Integer("0x" TXT_ACCENT), "Ptr*", &br)
    DllCall("gdiplus\GdipFillPath", "Ptr", gr, "Ptr", br, "Ptr", path)
    DllCall("gdiplus\GdipDeleteBrush", "Ptr", br)
    DllCall("gdiplus\GdipDeletePath", "Ptr", path)
    DllCall("gdiplus\GdipCreateHBITMAPFromBitmap", "Ptr", bmp, "Ptr*", &hbm, "UInt", 0xFFFFFFFF)
    DllCall("gdiplus\GdipDeleteGraphics", "Ptr", gr)
    DllCall("gdiplus\GdipDisposeImage", "Ptr", bmp)
    return hbm
}

; спам/автоклик идёт - горит "Включить", остановлен - горит "Выключить"
UpdateUI() {
    SetLook(onSpam,  spamming),  SetLook(offSpam,  !spamming)
    SetLook(onClick, clicking),  SetLook(offClick, !clicking)
    Loop COMBOS
        DisLook(comboDis[A_Index], "m" A_Index)
    DisLook(disSpam, "s"), DisLook(disClick, "c")
}

; подписи строк по текущим биндам
UpdateLabels() {
    Loop COMBOS
        comboLbl[A_Index].Text := TrigLabel("m" A_Index "t") "  →  " B["m" A_Index "an"] " + " B["m" A_Index "bn"]
    spamLbl.Text := TrigLabel("st") "  →  спам " B["skn"] " " B["sps"] "/с" (B["sm"] = "hold" ? " (держать)" : "")
    clickLbl.Text := TrigLabel("ct") "  →  " ClickName() " " B["cps"] "/с" (B["cm"] = "hold" ? " (держать)" : "")
    hideBtn.Text := "Спрятать" ShortKey("ht")
    lastBtn.Text := "Закрыть всё" ShortKey("xt")
    A_IconTip := "pomimakro: комбо, спам " B["skn"] ", автоклик (клик - панель" (B["xt"] != "" ? ", " SlotLabel("xt") " - выход" : "") ")"
    ; прозрачный текст поверх картинки: перерисовываем окно, иначе старая подпись остаётся
    DllCall("user32\RedrawWindow", "Ptr", g.Hwnd, "Ptr", 0, "Ptr", 0, "UInt", 0x185)
    RefreshBtns()
}

; полупрозрачные (layered) кнопки Windows иногда не рисует при первом показе окна -
; поэтому после показа заново включаем им прозрачность и перерисовываем, и ещё пару раз с задержкой
RefreshBtns() {
    for b in allBtns {
        DllCall("user32\SetLayeredWindowAttributes", "Ptr", b.Hwnd, "UInt", 0, "UChar", BTN_ALPHA, "UInt", 2)
        ; RDW_INVALIDATE | RDW_ERASE | RDW_UPDATENOW | RDW_FRAME
        DllCall("user32\RedrawWindow", "Ptr", b.Hwnd, "Ptr", 0, "Ptr", 0, "UInt", 0x505)
    }
}

; кнопка "спрятать": спрятать панель, если уже спрятана - показать.
; Зажатая клавиша повторяет нажатия - без hideHeld панель мигала (пряталась/показывалась), пока держишь F7.
global hideHeld := false
ToggleHide(*) {
    global hideHeld
    if hideHeld
        return
    hideHeld := true
    if PanelShown()
        HidePanel()
    else
        ShowPanel()          ; спрятана или свёрнута - Show() заодно разворачивает
}

; панель на экране: видна и не свёрнута. Свёрнутое окно Windows тоже считает "видимым", но оно стоит
; в -32000,-32000 с высотой 0 - настройки, открытые из трея, ставились рядом с ним, то есть за экран.
PanelShown() => DllCall("user32\IsWindowVisible", "Ptr", g.Hwnd) && !DllCall("user32\IsIconic", "Ptr", g.Hwnd)

; спрятать панель - и настройки вместе с ней (раньше они оставались висеть одни)
HidePanel(*) {
    if (sg && DllCall("user32\IsWindowVisible", "Ptr", sg.Hwnd))
        CloseSettings()
    g.Hide()
}
HideUp(*) {
    global hideHeld := false
}

; " (F7)" для подписи на кнопке панели; мышь - коротким названием, не назначено - пусто
ShortKey(slot) => (B[slot] = "") ? "" : " (" (MOUSE_SHORT.Has(B[slot]) ? MOUSE_SHORT[B[slot]] : B[slot "n"]) ")"

ShowPanel(*) {
    g.Show()
    RefreshBtns()
    SetTimer () => RefreshBtns(), -100
    SetTimer () => RefreshBtns(), -500
}

; ---------- примагничивание окон друг к другу (настройки к панели и панель к настройкам) ----------
; Пока тащишь одно окно (WM_MOVING), если его край ближе SNAP_PX к краю другого - прилипает вплотную:
; сбоку (и тогда выравнивается по верху/низу) или сверху/снизу (и выравнивается по левому/правому краю).
; Ниже "s..." - то окно, которое тащим, "p..." - то, к которому липнем.
SNAP_PX := 20
OnMessage(0x216, SnapMoving)   ; WM_MOVING
OnMessage(0x231, DragBegin)    ; WM_ENTERSIZEMOVE - начали тащить
OnMessage(0x232, DragEnd)      ; WM_EXITSIZEMOVE - отпустили
DragEnd(*) {
    global dragFree := 0, dragOut := 0, sizingHwnd, resizePending
    hw := sizingHwnd, sizingHwnd := 0
    if hw {                                     ; это было растягивание - перерисовать в новом масштабе
        resizePending := true
        SetTimer(() => ApplyResize(hw), -10)    ; уже после выхода из цикла перетаскивания
    }
}

; ---------- чужое растягивание - обратно ----------
; Windows сама меняет размер окна при Win+стрелках и когда окно подтаскивают к краю экрана
; (встаёт на пол-экрана). Панель и настройки нарисованы под свой размер - такой размер возвращаем.
; Своё растягивание за край/угол (KeepAspect/ApplyResize) и анимацию редактора не трогаем.
global resizePending := false
WinSized(gui, minMax, *) {
    if (minMax != 0 || sizingHwnd || resizePending)
        return
    SetTimer FixWinSizes, -50
}

FixWinSizes() {
    if (sizingHwnd || resizePending)
        return
    FixClient(g, BG_W, WIN_H)
    if (sg && edP = EDITOR)                     ; редактор не в середине анимации
        FixClient(sg, SET_W(), SET_H)
}

; внутренний размер окна cw x ch (как в Show, без учёта DPI); окно остаётся на месте
FixClient(gui, cw, ch) {
    h := gui.Hwnd
    if (!DllCall("user32\IsWindowVisible", "Ptr", h) || DllCall("user32\IsIconic", "Ptr", h))
        return
    rc := Buffer(16), cr := Buffer(16)
    DllCall("user32\GetWindowRect", "Ptr", h, "Ptr", rc)
    DllCall("user32\GetClientRect", "Ptr", h, "Ptr", cr)
    cw := Round(cw * A_ScreenDPI / 96), ch := Round(ch * A_ScreenDPI / 96)
    curW := NumGet(cr, 8, "Int"), curH := NumGet(cr, 12, "Int")
    if (Abs(curW - cw) <= 2 && Abs(curH - ch) <= 2)
        return
    DllCall("user32\SetWindowPos", "Ptr", h, "Ptr", 0, "Int", 0, "Int", 0
        , "Int", NumGet(rc, 8, "Int") - NumGet(rc, 0, "Int") - curW + cw
        , "Int", NumGet(rc, 12, "Int") - NumGet(rc, 4, "Int") - curH + ch, "UInt", 0x16)   ; NOMOVE | NOZORDER | NOACTIVATE
}

; ---------- растягивание окон ----------
; Тянешь край или угол - окно меняет размер, сохраняя пропорции (WM_SIZING); отпустил - всё внутри
; перерисовывается в новом масштабе: панель перезапускается (как от кнопок размера), настройки - на месте.
OnMessage(0x214, KeepAspect)   ; WM_SIZING
global sizingHwnd := 0

KeepAspect(wParam, lParam, msg, hwnd) {
    global sizingHwnd
    if (hwnd = g.Hwnd)
        aspect := BG_W / WIN_H
    else if (sg && hwnd = sg.Hwnd)
        aspect := SET_W() / SET_H
    else
        return
    sizingHwnd := hwnd
    wr := Buffer(16), cr := Buffer(16)
    DllCall("user32\GetWindowRect", "Ptr", hwnd, "Ptr", wr)
    DllCall("user32\GetClientRect", "Ptr", hwnd, "Ptr", cr)
    fw := NumGet(wr, 8, "Int") - NumGet(wr, 0, "Int") - NumGet(cr, 8, "Int")     ; рамка по ширине
    fh := NumGet(wr, 12, "Int") - NumGet(wr, 4, "Int") - NumGet(cr, 12, "Int")   ; заголовок + рамка по высоте
    nL := NumGet(lParam, 0, "Int"), nT := NumGet(lParam, 4, "Int"), nR := NumGet(lParam, 8, "Int"), nB := NumGet(lParam, 12, "Int")
    cw := nR - nL - fw, ch := nB - nT - fh
    if (wParam = 3 || wParam = 6)               ; тянем верх/низ - ширина идёт за высотой
        cw := ch * aspect
    baseW := 316 * A_ScreenDPI / 96             ; ширина при 100%
    cw := Round(Min(Max(cw, baseW * 0.5), baseW * 3))
    ch := Round(cw / aspect)
    if (wParam = 1 || wParam = 4 || wParam = 7) ; левый край / левые углы
        nL := nR - cw - fw
    else
        nR := nL + cw + fw
    if (wParam = 3 || wParam = 4 || wParam = 5) ; верхний край / верхние углы
        nT := nB - ch - fh
    else
        nB := nT + ch + fh
    NumPut("Int", nL, "Int", nT, "Int", nR, "Int", nB, lParam)
    return true
}

ApplyResize(hw) {
    global resizePending
    try ApplyResizeNow(hw)
    resizePending := false
}

ApplyResizeNow(hw) {
    global SSCALE
    cr := Buffer(16)
    DllCall("user32\GetClientRect", "Ptr", hw, "Ptr", cr)
    newScale := Min(Max(Round(NumGet(cr, 8, "Int") * 96 / A_ScreenDPI / 316 * 100), 50), 300)
    if (hw = g.Hwnd) {
        if (Abs(newScale - SCALE) <= 2)         ; почти не изменилось (случайно задели край) - вернуть точный размер
            return g.Show("w" BG_W " h" WIN_H)
        IniWrite newScale, INI, "Main", "Scale"
        IniWrite newScale, INI, "Main", "SetScale"   ; настройки - тот же процент
        if (sg && DllCall("user32\IsWindowVisible", "Ptr", sg.Hwnd))
            IniWrite 1, INI, "Main", "OpenSettings"
        SavePanelPos()
        Reload
    } else if (sg && hw = sg.Hwnd) {
        if (Abs(newScale - SSCALE) <= 2)
            return sg.Show("w" SET_W() " h" SET_H)
        SSCALE := newScale
        IniWrite newScale, INI, "Main", "SetScale"
        RebuildSettings()
    }
}

; верх окна в x, y (экранные пиксели, как у Gui.GetPos/Show) виден на каком-нибудь мониторе.
; Раньше x, y ещё умножались на масштаб Windows - а X/Y у Gui в пикселях и так (масштабируются только W/H):
; при 125-150% панель после смены размера/цвета прыгала в центр экрана
OnSomeMonitor(x, y) {
    k := A_ScreenDPI / 96
    px := x + 40 * k, py := y + 10 * k           ; точка в заголовке окна - за неё окно можно утащить
    Loop MonitorGetCount() {
        MonitorGet(A_Index, &mL, &mT, &mR, &mB)
        if (px >= mL && px < mR && py >= mT && py < mB)
            return true
    }
    return false
}

; перед перезапуском запоминаем, где панель, чтобы она не прыгала в центр экрана
SavePanelPos() {
    if DllCall("user32\IsIconic", "Ptr", g.Hwnd)   ; свёрнута - там -32000: после перезапуска панель была бы за экраном
        return
    g.GetPos(&x, &y)
    IniWrite x, INI, "Main", "PanelX"
    IniWrite y, INI, "Main", "PanelY"
}

; Windows предлагает каждое новое место окна от предыдущего (того, куда мы его притянули) -
; и прилипшее окно было не оторвать. Поэтому сами ведём "свободное" место (куда окно уехало бы без магнита):
; прибавляем к нему каждый сдвиг, который предлагает Windows. Потянул дальше SNAP_PX - отлипло.
global dragFree := 0, dragOut := 0   ; свободное место [x, y] и куда мы поставили окно в прошлый раз
DragBegin(*) {
    global dragFree := 0, dragOut := 0
}

; видимая рамка окна без невидимых краёв Windows 11 (DWMWA_EXTENDED_FRAME_BOUNDS)
VisRect(hwnd) {
    rc := Buffer(16)
    if DllCall("dwmapi\DwmGetWindowAttribute", "Ptr", hwnd, "UInt", 9, "Ptr", rc, "UInt", 16)
        DllCall("user32\GetWindowRect", "Ptr", hwnd, "Ptr", rc)
    return [NumGet(rc, 0, "Int"), NumGet(rc, 4, "Int"), NumGet(rc, 8, "Int"), NumGet(rc, 12, "Int")]
}

SnapMoving(wParam, lParam, msg, hwnd) {
    global dragFree, dragOut
    if !sg                                   ; настройки ещё ни разу не открывали - липнуть не к чему
        return
    other := (hwnd = sg.Hwnd) ? g.Hwnd : (hwnd = g.Hwnd) ? sg.Hwnd : 0
    if (!other || !DllCall("user32\IsWindowVisible", "Ptr", other))
        return
    ; "свободное" место: первый раз - что предложила Windows, дальше - прибавляем её сдвиг от нашего прошлого места
    px := NumGet(lParam, 0, "Int"), py := NumGet(lParam, 4, "Int")
    dragFree := !dragFree ? [px, py] : [dragFree[1] + px - dragOut[1], dragFree[2] + py - dragOut[2]]
    ww := NumGet(lParam, 8, "Int") - px, wh := NumGet(lParam, 12, "Int") - py
    NumPut("Int", dragFree[1], "Int", dragFree[2], "Int", dragFree[1] + ww, "Int", dragFree[2] + wh, lParam)
    dragOut := [dragFree[1], dragFree[2]]
    ; невидимые края окна настроек: насколько полный прямоугольник больше видимого
    wr := Buffer(16)
    DllCall("user32\GetWindowRect", "Ptr", hwnd, "Ptr", wr)
    vr := VisRect(hwnd)
    mL := vr[1] - NumGet(wr, 0, "Int"), mT := vr[2] - NumGet(wr, 4, "Int")
    mR := NumGet(wr, 8, "Int") - vr[3], mB := NumGet(wr, 12, "Int") - vr[4]
    ; куда Windows хочет поставить окно (видимыми краями)
    sL := NumGet(lParam, 0, "Int") + mL, sT := NumGet(lParam, 4, "Int") + mT
    sR := NumGet(lParam, 8, "Int") - mR, sBt := NumGet(lParam, 12, "Int") - mB
    panRect := VisRect(other)    ; (не "pr": в AHK имена без учёта регистра, pr и pR - одна переменная)
    pL := panRect[1], pT := panRect[2], pR := panRect[3], pBt := panRect[4]
    near := Round(SNAP_PX * A_ScreenDPI / 96)

    dx := "", dy := ""
    if (sT < pBt + near && sBt > pT - near)            ; по высоте рядом - можно прилипнуть сбоку
        dx := Nearest([pR - sL, pL - sR], near)        ; справа от панели / слева от панели
    if (sL + (dx = "" ? 0 : dx) < pR + near && sR + (dx = "" ? 0 : dx) > pL - near)   ; по ширине рядом - сверху/снизу
        dy := Nearest([pBt - sT, pT - sBt], near)      ; под панелью / над панелью
    if (dx != "" && dy = "")                           ; прилипли сбоку - выровнять по верху или низу
        dy := Nearest([pT - sT, pBt - sBt], near)
    if (dy != "" && dx = "")                           ; прилипли сверху/снизу - выровнять по левому или правому краю
        dx := Nearest([pL - sL, pR - sR], near)
    if (dx = "" && dy = "")
        return true                                    ; не прилипли - окно на "свободном" месте
    dx := (dx = "") ? 0 : dx, dy := (dy = "") ? 0 : dy
    Loop 4
        NumPut("Int", NumGet(lParam, (A_Index - 1) * 4, "Int") + (Mod(A_Index, 2) ? dx : dy), lParam, (A_Index - 1) * 4)
    dragOut := [NumGet(lParam, 0, "Int"), NumGet(lParam, 4, "Int")]
    return true
}

; из сдвигов - самый маленький по модулю, если он меньше near; иначе ""
Nearest(shifts, near) {
    best := ""
    for d in shifts
        if (Abs(d) < near && (best = "" || Abs(d) < Abs(best)))
            best := d
    return best
}

; ---------- окно настроек ----------
global SET_H := 0, sg := 0, capBtns := Map(), setBtns := [], cpsBtns := Map(), cbBtn := 0, cmBtn := 0
global spsBtns := Map(), sxBtns := Map(), smBtn := 0, xhBtns := []
global edBtn := 0, edBtns := [], botBtns := [], ED_ROW := 0, BOT_Y0 := 0, SET_BASE := 0
global edP := 0, edShown := 0, edLast := 0   ; анимация редактора: куда дошли (0 - закрыт, 1 - открыт), что уже на экране

; размер окна настроек. Кнопки "Размер панели" ставят тот же процент и настройкам ("оба размера вместе"),
; "Размер настроек" меняет только их.
global SSCALE := IniInt("Main", "SetScale", SCALE)
if (SSCALE < 50 || SSCALE > 300)
    SSCALE := SCALE
Q(n) => Round(n * SSCALE / 100)             ; размер в настройках с учётом их масштаба
QF(n) => "s" Floor(n * SSCALE / 100)        ; шрифт в настройках с учётом их масштаба (вниз - иначе на 117% и т.п. подписи обрезаются)
; по высоте: при том же проценте, что у панели, строки настроек чуть сжимаются (VK), чтобы окно было
; ровно с панель и по ширине, и по высоте. При другом проценте - без сжатия.
global VK := 1.0
QV(n) => Round(n * SSCALE / 100 * (SSCALE = SCALE ? VK : 1))

ShowSettings(*) {
    opening := !sg || !DllCall("user32\IsWindowVisible", "Ptr", sg.Hwnd)
    if !sg
        BuildSettings()
    if (opening && PanelShown())
        return FitSettingsToPanel()
    RefreshSettings()
    sg.Show("w" SET_W() " h" SET_H)
    for b in setBtns          ; скругляем после показа окна - до показа Windows скругление не держит
        RoundSBtn(b)
}

; при открытии настроек: вплотную к панели справа, верх по верху (если справа не влезает - слева);
; при том же проценте, что у панели, - ещё и ровно той же высоты (FitVK)
FitSettingsToPanel() {
    FitVK()
    RefreshSettings()
    sg.Show("Hide w" SET_W() " h" SET_H)
    PlaceSettingsByPanel()
}

; окно настроек заново (после смены размера и т.п.); показывает потом вызвавший
NewSettings() {
    global sg, capBtns, setBtns, cpsBtns, spsBtns, sxBtns, xhBtns
    if sg
        sg.Destroy()
    sg := 0, capBtns := Map(), setBtns := [], cpsBtns := Map(), spsBtns := Map(), sxBtns := Map()
    xhBtns := []
    BuildSettings()
}

; тот же процент, что у панели, и панель видна - сжимаем/растягиваем строки настроек по высоте (VK),
; пока окно не станет ровно с панель.
; Высота от VK зависит не пропорционально (подписи по высоте шрифта, а шрифт от VK не зависит), поэтому
; простое "VK * panH / SET_H" сходилось медленно: за 3 прохода не успевало, а окно потом обрезалось
; по высоте панели - "Сбросить всё / Готово" уезжали за нижний край. Теперь метод секущих, до 8 проходов,
; и обрезаем только если разница - пара пикселей округления; иначе окно своей высоты, но ничего не вылезает.
FitVK() {
    global VK, SET_H, SET_BASE
    if (SSCALE != SCALE || !PanelShown())
        return
    g.GetClientPos(, , , &panH)
    v0 := 0, h0 := 0
    Loop 8 {
        if (Abs(SET_H - panH) <= 1)
            break
        if (h0 && SET_H != h0)
            want := VK + (panH - SET_H) * (VK - v0) / (SET_H - h0)   ; секущая по двум последним проходам
        else
            want := VK * panH / SET_H
        want := Min(Max(want, 0.6), 1.6)
        if (Abs(want - VK) < 0.0005)
            break
        v0 := VK, h0 := SET_H
        VK := want
        NewSettings()
    }
    if (SET_H <= panH + 3) {                  ; сошлось (остаток - округления): ровно в высоту панели
        SET_BASE := panH - (EDITOR ? ED_ROW : 0)
        SET_H := panH
    }
}

; поставить окно настроек вплотную к панели: справа, верх по верху (не влезает - слева)
PlaceSettingsByPanel() {
    ; невидимые края Windows 11 у обоих окон одинаковые (стиль тот же) - считаем по панели
    pv := VisRect(g.Hwnd), wr := Buffer(16), sr := Buffer(16)
    DllCall("user32\GetWindowRect", "Ptr", g.Hwnd, "Ptr", wr)
    DllCall("user32\GetWindowRect", "Ptr", sg.Hwnd, "Ptr", sr)
    mL := pv[1] - NumGet(wr, 0, "Int")
    visW := NumGet(sr, 8, "Int") - NumGet(sr, 0, "Int") - 2 * mL
    x := pv[3] - mL, y := NumGet(wr, 4, "Int")
    ; монитор, на котором панель: справа не влезает - ставим слева
    cx := (pv[1] + pv[3]) // 2
    Loop MonitorGetCount() {
        MonitorGetWorkArea(A_Index, &monL, &monT, &monR, &monB)   ; (не ml/mr: ml и mL - одна переменная)
        if (cx >= monL && cx < monR) {
            if (pv[3] + visW > monR)
                x := pv[1] - visW - mL
            break
        }
    }
    sg.Show("x" x " y" y " w" SET_W() " h" SET_H)   ; размер явно: иначе при первом показе AHK подгоняет окно под кнопки
    for b in setBtns
        RoundSBtn(b)
}

; кнопки настроек - отдельный слой (как на панели), иначе окно закрашивает скруглённые углы
SBtnLayer(b) => DllCall("user32\SetLayeredWindowAttributes", "Ptr", b.Hwnd, "UInt", 0, "UChar", 255, "UInt", 2)

RoundSBtn(b) {
    SBtnLayer(b)
    RoundCtl(b, Q(14))
    ; RDW_INVALIDATE | RDW_ERASE | RDW_UPDATENOW | RDW_FRAME
    DllCall("user32\RedrawWindow", "Ptr", b.Hwnd, "Ptr", 0, "Ptr", 0, "UInt", 0x505)
}

; ширина окна настроек - как у панели (316 при одинаковом масштабе); колонки:
; поля по краям SM, подпись строки LW, кнопка запуска KW, скиллы SW, зазор CG
SM() => Q(8)
LW() => Q(58)
KW() => Q(126)
SW() => Q(52)
CG() => Q(4)
SET_W() => Q(316)

BuildSettings() {
    global sg, cbBtn, cmBtn, smBtn, SET_H, SET_BASE, edBtn, edBtns, botBtns, ED_ROW, BOT_Y0, edP, edShown
    sg := Gui("+Resize -MaximizeBox -MinimizeBox +Owner" g.Hwnd, "Настройки")
    sg.BackColor := "FFFFFF"
    SetBorder(sg.Hwnd)
    sg.MarginX := SM(), sg.MarginY := QV(8)

    ; фон-картинка: сначала в натуральном размере (узнать пропорции), в самый низ; растянем в конце
    ; нет файла (запустили прямо из zip, не распаковав) - белый фон вместо картинки, иначе "Can't create control"
    sbgFile := A_ScriptDir "\settings-bg.png", hasSbg := FileExist(sbgFile)
    sbg := sg.AddPicture("x0 y0", hasSbg ? sbgFile : "HBITMAP:" RenderPic(1, 1, "", "FFFFFF"))
    sbg.GetPos(, , &natW, &natH)
    DllCall("user32\SetWindowPos", "Ptr", sbg.Hwnd, "Ptr", 1, "Int", 0, "Int", 0, "Int", 0, "Int", 0, "UInt", 0x13)

    ; размер панели и размер настроек - подпись и кнопки 100%...200% в одну строку, выбранный темнее
    ScaleRow("Размер панели",   SCALE,  ScaleClick, true)
    ScaleRow("Размер настроек", SSCALE, SetScaleClick, false)

    ; заголовки столбцов, "Бинды" - над названиями строк
    sg.SetFont(QF(10) " bold c" TXT_ACCENT, "Segoe UI")
    sg.AddText("xm y+" QV(8) " w" LW() " BackgroundTrans", "Бинды")
    sg.SetFont(QF(9) " norm c" TXT_ACCENT)
    sg.AddText("x+" CG() " yp+2 w" KW() " Center BackgroundTrans", "Кнопка")
    sg.AddText("x+" CG() " w" SW() " Center BackgroundTrans", "1 скилл")
    sg.AddText("x+" CG() " w" SW() " Center BackgroundTrans", "2 скилл")
    ; под каждым биндом - сколько держать его 1-й скилл (10...70 мс)
    Loop COMBOS {
        SettingsRow(A_Index " бинд", "m" A_Index "t", "m" A_Index "a", "m" A_Index "b")
        xhBtns.Push(Map())
        ChoiceRow("мс", XH_LIST, xhBtns[A_Index], (v) => v, XhClick.Bind(A_Index), QV(2), Q(25))
    }
    ; спам: кнопка запуска, какую клавишу спамить, режим; ниже скорость и автовыключение
    SettingsRow("Спам", "st", "sk", "")
    smBtn := SBtn("x+" CG() " w" SW() " h" QV(28), "", ToggleSpamMode)
    ChoiceRow("Спам в секунду", SPS_LIST, spsBtns, (v) => v, SpsClick, QV(4))
    ChoiceRow("Выкл. через, с", SX_LIST, sxBtns, (v) => v ? v : "∞", SxClick, QV(2))

    ; автокликер: кнопка запуска, чем кликать, режим
    SettingsRow("Клик", "ct", "", "", QV(8))
    cbBtn := SBtn("x+" CG() " w" SW() " h" QV(28), "", ToggleClickBtn)
    cmBtn := SBtn("x+" CG() " w" SW() " h" QV(28), "", ToggleClickMode)
    ChoiceRow("Кликов в секунду", CPS_LIST, cpsBtns, (v) => v, CpsClick, QV(4))

    ; кнопки спрятать / закрыть - под скоростью клика
    SettingsRow("Спрятать", "ht", "", "", QV(8))
    SettingsRow("Закрыть", "xt", "", "")

    ; редактор: галочка, а под ней - сменить фон / цвет кнопок / вернуть как было.
    ; Строка с тремя кнопками есть всегда, при снятой галочке она спрятана, а окно короче на её высоту.
    full := SET_W() - 2 * SM()
    sg.SetFont(QF(10) " norm c" TXT_ACCENT)
    edBtn := SBtn("xm y+" QV(8) " w" full " h" QV(28), "", ToggleEditor)
    third := (full - 2 * CG()) // 3
    sg.SetFont(QF(9))
    edBtns := [SBtn("xm y+" QV(4) " w" third " h" QV(28), "Сменить фон", PickBg)
        , SBtn("x+" CG() " w" third " h" QV(28), "Смена цвета", PickBtnColor)
        , SBtn("x+" CG() " w" (full - 2 * third - 2 * CG()) " h" QV(28), "Как было", ResetLook)]
    ED_ROW := QV(4) + QV(28)   ; на столько растёт окно, когда строка редактора открыта

    ; внизу две кнопки на всю ширину
    sg.SetFont(QF(10) " norm c" TXT_ACCENT)
    half := (SET_W() - 2 * SM() - CG()) // 2
    botBtns := [SBtn("xm y+" QV(10) " w" half " h" QV(28), "Сбросить всё", ResetBinds)
        , SBtn("x+" CG() " w" half " h" QV(28), "Готово", CloseSettings)]

    ; высота окна - по нижней кнопке; фон закрывает окно с открытым редактором
    ; (пропорции сохраняем, лишнее за краем поровну; при закрытом редакторе низ просто не виден)
    botBtns[2].GetPos(, &dy, , &dh)
    hOpen := dy + dh + QV(8)
    bgH := hOpen + Q(60)             ; с запасом: окно, подогнанное под высоту панели, может быть чуть выше
    k := Max(SET_W() / natW, bgH / natH)
    pw := Round(natW * k), ph := Round(natH * k)
    sbg.Value := "*w" pw " *h" ph " " (hasSbg ? sbgFile : "HBITMAP:" RenderPic(pw, ph, "", "FFFFFF"))
    sbg.Move((SET_W() - pw) // 2, (bgH - ph) // 2, pw, ph)
    sbgBox := [hasSbg ? sbgFile : "", (SET_W() - pw) // 2, (bgH - ph) // 2, pw, ph]   ; для уголков рамки

    SetEditorLook()
    BOT_Y0 := dy - ED_ROW            ; где "Сбросить всё / Готово" при закрытом редакторе
    SetTimer EdStep, 0               ; окно новое - старая анимация больше не нужна
    edP := edShown := EDITOR
    if !EDITOR {
        for eb in edBtns
            eb.Visible := false
        for bb in botBtns
            bb.Move(, BOT_Y0)
    }
    SET_BASE := hOpen - ED_ROW       ; высота при закрытом редакторе (FitSettings может подогнать под панель)
    SET_H := SET_BASE + (EDITOR ? ED_ROW : 0)
    sg.OnEvent("Close", CloseSettings)
    sg.OnEvent("Size", WinSized)
    AddFrame(sg, Q(3), sbg, () => sbgBox)
}

; галочка редактора: ☑ и темнее, когда включён
SetEditorLook() {
    edBtn.Text := (EDITOR ? "☑" : "☐") "  Редактор"
    edBtn.Opt("Background" (EDITOR ? SET_ACTIVE : SET_COLOR))
    edBtn.Redraw()
}

; строка выбора из списка (скорость спама/клика, автовыключение): подпись и 5 кнопок, выбранная темнее
; btns - Map значение → кнопка (для RefreshSettings), show - как подписать кнопку, fn(v) - клик
ChoiceRow(title, list, btns, show, fn, gap, bw := 0) {   ; bw - ширина кнопки (0 = обычная, под 5 штук)
    sg.SetFont(QF(9) " bold c" TXT_ACCENT, "Segoe UI")
    sg.AddText("xm y+" gap " w" Q(106) " h" QV(24) " 0x200 BackgroundTrans", title)
    sg.SetFont(QF(9) " norm c" TXT_ACCENT)
    for i, v in list
        btns[v] := SBtn((i = 1 ? "x+" CG() " yp-1" : "x+" Q(2)) " w" (bw ? bw : Q(36)) " h" QV(26), show(v), fn.Bind(v))
}

; строка "Размер ...": подпись и кнопки 100%...200%, выбранная темнее
ScaleRow(title, cur, fn, first) {
    sg.SetFont(QF(9) " bold c" TXT_ACCENT, "Segoe UI")
    sg.AddText("xm " (first ? "ym" : "y+" QV(4)) " w" Q(100) " h" QV(24) " 0x200 BackgroundTrans", title)
    sg.SetFont(QF(9) " norm c" TXT_ACCENT)
    for i, v in SCALES {
        b := SBtn((i = 1 ? "x+" CG() " yp-1" : "x+" Q(2)) " w" Q(37) " h" QV(26), v "%", fn.Bind(v))
        if (v = cur)
            b.Opt("Background" SET_ACTIVE)
    }
}

; кнопки настроек - в тон кнопкам панели (SET_COLOR / SET_ACTIVE считаются из цвета кнопок, см. "вид");
; обычные кнопки Windows подсвечиваются синим, поэтому свои
SBtn(opts, text, fn) {
    b := sg.AddText(opts " Center 0x200 +E0x80000 Background" SET_COLOR, text)
    SBtnLayer(b)
    b.OnEvent("Click", fn)
    b.OnEvent("DoubleClick", fn)   ; чтобы быстрые клики не терялись
    setBtns.Push(b)
    return b
}

SettingsRow(title, kt, ka, kb, gap := 0) {   ; gap - отступ сверху (0 = обычный)
    sg.SetFont(QF(10) " norm c" TXT_ACCENT)
    sg.AddText("xm y+" (gap ? gap : QV(2)) " w" LW() " h" QV(28) " 0x200 BackgroundTrans", title)
    sg.SetFont(QF(9))
    MakeCap(kt, "x+" CG() " w" KW() " h" QV(28))
    if (ka != "")
        MakeCap(ka, "x+" CG() " w" SW() " h" QV(28))
    if (kb != "")
        MakeCap(kb, "x+" CG() " w" SW() " h" QV(28))
}

MakeCap(slot, opts) {
    b := SBtn(opts, "", (*) => StartCapture(slot))
    if IsTrigger(slot)    ; правый клик по кнопке запуска - убрать бинд
        b.OnEvent("ContextMenu", (*) => ClearBind(slot))
    capBtns[slot] := b
}

RefreshSettings() {
    ; (не "b": в AHK имена без учёта регистра, b - это глобальная B с биндами)
    for slot, sb in capBtns {
        sb.Text := (slot = capturing) ? "жми…" : SlotLabel(slot)
        sb.Opt("Background" ((slot = capturing) ? SET_ACTIVE : SET_COLOR))
        sb.Redraw()
        RoundSBtn(sb)   ; смена цвета сбивает слой и скругление - включаем заново
    }
    cbBtn.Text := ClickName()
    cmBtn.Text := (B["cm"] = "hold") ? "держать" : "вкл/выкл"
    smBtn.Text := (B["sm"] = "hold") ? "держать" : "вкл/выкл"
    RoundSBtn(cbBtn), RoundSBtn(cmBtn), RoundSBtn(smBtn)
    rows := Map("cps", cpsBtns, "sps", spsBtns, "sx", sxBtns)
    for i, hb in xhBtns
        rows["m" i "h"] := hb
    for slot, btns in rows
        for v, sb in btns {
            sb.Opt("Background" ((v = B[slot]) ? SET_ACTIVE : SET_COLOR))
            sb.Redraw()
            RoundSBtn(sb)
        }
}

CloseSettings(*) {
    CancelCapture()
    sg.Hide()
}

ScaleClick(v, *) {
    if (v = SCALE) {          ; панель уже такая, а настройки другого размера - "оба вместе": подгоняем настройки
        if (v != SSCALE)
            SetScaleClick(v)
        return
    }
    IniWrite v, INI, "Main", "Scale"
    IniWrite v, INI, "Main", "SetScale"       ; настройки - тот же процент
    IniWrite 1, INI, "Main", "OpenSettings"   ; после перезапуска снова открыть настройки
    SavePanelPos()
    Reload
}

; размер настроек: пересоздаём только окно настроек на том же месте
SetScaleClick(v, *) {
    global SSCALE
    if (v = SSCALE)
        return
    SSCALE := v
    IniWrite v, INI, "Main", "SetScale"
    RebuildSettings()
}

; ---------- редактор: фон и цвет кнопок ----------
global EDITOR := IniRead(INI, "Main", "Editor", 0) ? 1 : 0

; галочка редактора: окно плавно растёт/уменьшается, кнопки "Сбросить всё / Готово" съезжают,
; три кнопки редактора плавно проявляются/гаснут. Окно не пересоздаётся.
; Анимация идёт таймером (EdStep), поэтому клик в любой момент просто разворачивает её с текущего места -
; ничего не теряется и не залипает, сколько ни кликай.
ToggleEditor(*) {
    global EDITOR, SET_H, edLast
    CancelCapture()
    EDITOR := !EDITOR
    IniWrite EDITOR ? 1 : 0, INI, "Main", "Editor"
    SetEditorLook()
    RoundSBtn(edBtn)
    SET_H := SET_BASE + (EDITOR ? ED_ROW : 0)   ; высота, к которой придём
    if EDITOR
        for eb in edBtns
            if !eb.Visible {
                Fade(eb, 0)
                eb.Visible := true
            }
    edLast := A_TickCount
    SetTimer EdStep, 10
}

EdStep() {
    global edP, edShown, edLast
    DUR := 200                                  ; мс на полный ход
    try {
        now := A_TickCount
        edP := Max(0, Min(1, edP + (EDITOR ? 1 : -1) * (now - edLast) / DUR))
        edLast := now
        e := edP * edP * (3 - 2 * edP)          ; плавно разгоняется и плавно тормозит

        ; высота окна в настоящих пикселях через SetWindowPos без сдвига
        ; (sg.Move(, , , h) с пропущенными X/Y уносил окно далеко за экран).
        ; Считаем её каждый раз заново от раскладки кнопок, а не от текущей высоты - так ничего не "уползает".
        rc := Buffer(16), cr := Buffer(16)
        DllCall("user32\GetWindowRect", "Ptr", sg.Hwnd, "Ptr", rc)
        DllCall("user32\GetClientRect", "Ptr", sg.Hwnd, "Ptr", cr)
        ow := NumGet(rc, 8, "Int") - NumGet(rc, 0, "Int")
        frame := NumGet(rc, 12, "Int") - NumGet(rc, 4, "Int") - NumGet(cr, 12, "Int")   ; заголовок + рамка
        closedH := Round(SET_BASE * A_ScreenDPI / 96)                                     ; внутренняя высота при закрытом
        DllCall("user32\SetWindowPos", "Ptr", sg.Hwnd, "Ptr", 0, "Int", 0, "Int", 0
            , "Int", ow, "Int", frame + closedH + Round(ED_ROW * A_ScreenDPI / 96 * e), "UInt", 0x16)   ; NOMOVE | NOZORDER | NOACTIVATE
        edShown := e
        for bb in botBtns
            bb.Move(, BOT_Y0 + Round(ED_ROW * e))
        for eb in edBtns
            Fade(eb, Round(255 * e))

        if (edP = (EDITOR ? 1 : 0)) {           ; доехали
            SetTimer EdStep, 0
            if !EDITOR
                for eb in edBtns
                    eb.Visible := false
            ; прозрачные подписи поверх картинки после анимации пропадают - перерисовываем окно целиком
            ; (RDW_INVALIDATE | RDW_ERASE | RDW_ALLCHILDREN | RDW_UPDATENOW), потом заново скругляем кнопки
            DllCall("user32\RedrawWindow", "Ptr", sg.Hwnd, "Ptr", 0, "Ptr", 0, "UInt", 0x185)
            for sb in setBtns
                if sb.Visible
                    RoundSBtn(sb)
        }
    } catch {
        SetTimer EdStep, 0                      ; окно настроек закрыли/пересоздали посреди анимации
    }
}

; непрозрачность кнопки настроек 0-255 (кнопки настроек в своём слое, см. SBtnLayer)
Fade(ctl, alpha) {
    DllCall("user32\SetLayeredWindowAttributes", "Ptr", ctl.Hwnd, "UInt", 0, "UChar", alpha, "UInt", 2)
    DllCall("user32\RedrawWindow", "Ptr", ctl.Hwnd, "Ptr", 0, "Ptr", 0, "UInt", 0x105)
}

; панель собрана с этими цветами/фоном - проще перезапуститься (как при смене размера), настройки откроются снова
ReloadToSettings() {
    IniWrite 1, INI, "Main", "OpenSettings"
    SavePanelPos()
    Reload
}

PickBg(*) {
    CancelCapture()          ; иначе в окне выбора файла не печатается (назначение клавиши глотает все нажатия)
    sg.Opt("+OwnDialogs")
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
            MsgBox "Не получилось скопировать картинку рядом со скриптом.", "pomimakro", "Icon! Owner" sg.Hwnd
            return
        }
    }
    IniWrite "custom-bg." ext, INI, "Main", "Bg"
    ReloadToSettings()
}

; RRGGBB <-> COLORREF (в Windows порядок BBGGRR)
RGB2CR(c) => (Integer("0x" SubStr(c, 5, 2)) << 16) | (Integer("0x" SubStr(c, 3, 2)) << 8) | Integer("0x" SubStr(c, 1, 2))
CR2RGB(cr) => Format("{:02X}{:02X}{:02X}", cr & 0xFF, (cr >> 8) & 0xFF, (cr >> 16) & 0xFF)

; стандартное окно выбора цвета Windows; внизу слева готовые пастельные варианты
PickBtnColor(*) {
    static cust := 0
    CancelCapture()
    if !cust {
        cust := Buffer(64, 0)
        for i, c in ["CDB8F0", "F4B6D2", "B8D4F4", "B8EED6", "F6E3B4", "F4BCBC", "D6D6DE", "8E6FD0"]
            NumPut("UInt", RGB2CR(c), cust, (i - 1) * 4)
    }
    cc := Buffer(9 * A_PtrSize, 0)               ; CHOOSECOLORW
    NumPut("UInt", cc.Size, cc, 0)
    NumPut("Ptr", sg.Hwnd, cc, A_PtrSize)        ; окно-хозяин
    NumPut("UInt", RGB2CR(BTN_COLOR), cc, 3 * A_PtrSize)
    NumPut("Ptr", cust.Ptr, cc, 4 * A_PtrSize)
    NumPut("UInt", 0x3, cc, 5 * A_PtrSize)       ; CC_RGBINIT | CC_FULLOPEN
    if !DllCall("comdlg32\ChooseColorW", "Ptr", cc)
        return                                   ; нажали "Отмена"
    IniWrite CR2RGB(NumGet(cc, 3 * A_PtrSize, "UInt")), INI, "Main", "BtnColor"
    ReloadToSettings()
}

; вернуть родной фон и фиолетовые кнопки
ResetLook(*) {
    CancelCapture()
    IniDelete INI, "Main", "BtnColor"
    IniDelete INI, "Main", "Bg"
    Loop Files A_ScriptDir "\custom-bg.*"
        try FileDelete A_LoopFileFullPath
    ReloadToSettings()
}

; пересоздать окно настроек на том же месте (после смены размера настроек или галочки редактора)
RebuildSettings() {
    CancelCapture()
    sg.GetPos(&x, &y)
    NewSettings()
    FitVK()                  ; вернулись на процент панели - снова ровно с панель по высоте
    RefreshSettings()
    sg.Show("x" x " y" y " w" SET_W() " h" SET_H)
    for b in setBtns
        RoundSBtn(b)
}

; изменили что-то в автоклике/биндах - сохранить и обновить всё
BindsChanged() {
    SaveBinds()
    ApplyBinds()
    UpdateLabels()
    if sg
        RefreshSettings()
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

CpsClick(v, *) {
    B["cps"] := String(v)
    BindsChanged()
}

ToggleSpamMode(*) {
    StopSpam()
    B["sm"] := (B["sm"] = "hold") ? "toggle" : "hold"
    BindsChanged()
}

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
    ReleaseHolds()        ; на паузе отпускание кнопок не ловится - иначе "держать" залипнет
    capturing := slot
    Suspend true          ; пока назначаем - макросы не срабатывают
    RefreshSettings()
    ih := InputHook("T10")                 ; 10 с не нажал - отмена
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
    Suspend false
    if (code != "" && slot != "") {
        if (slot = "ct" || B["ct"] = code)
            StopClick()
        if IsTrigger(slot)   ; эта кнопка уже запускает другую строку - меняем их местами
            for other in TRIGGERS
                if (other != slot && B[other] = code)
                    B[other] := B[slot], B[other "n"] := B[slot "n"]
        B[slot] := code, B[slot "n"] := name
        BindsChanged()
    }
    if sg
        RefreshSettings()
}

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
global UPD_PURPLE := "8B5CF6"   ; кнопка "Применить"
global updInfo := 0, updReq := 0, updStart := 0, updManual := false, updBusy := false
global updGui := 0, updText := 0, updBtn := 0

CheckUpdate(manual := false) {
    global updReq, updStart, updManual
    if (UPDATE_URL = "") {
        if manual
            UpdBanner("Обновления", "Проверка обновлений пока не подключена", "Ок")
        return
    }
    if (updReq || updBusy)
        return
    updManual := manual
    try {
        updReq := ComObject("WinHttp.WinHttpRequest.5.1")
        updReq.Open("GET", NoCache(UPDATE_URL), true)   ; true - в фоне, макрос в это время работает как обычно
        updReq.Send()
    } catch {
        updReq := 0
        if manual
            UpdBanner("Обновления", "Нет связи с сервером обновлений", "Ок")
        return
    }
    updStart := A_TickCount
    SetTimer UpdPoll, 250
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
    info := (st = 200) ? ParseManifest(txt) : 0
    if !info {
        if updManual
            UpdBanner("Обновления", "Нет связи с сервером обновлений", "Ок")
        return
    }
    if (info.ver > APP_VER) {
        updInfo := info
        UpdBanner("Доступно новое обновление"
            , "Версия " APP_VER " → " info.ver (info.notes != "" ? "`n" info.notes : ""), "Применить", ApplyUpdate, true)
    } else if updManual
        UpdBanner("Обновления", "У тебя последняя версия (" APP_VER ")", "Ок")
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
    info := {ver: 0, notes: "", files: []}
    Loop Parse txt, "`n", "`r" {
        line := Trim(A_LoopField)
        if !(p := InStr(line, "="))
            continue
        k := Trim(SubStr(line, 1, p - 1)), v := Trim(SubStr(line, p + 1))
        if (k = "version" && IsInteger(v))
            info.ver := Integer(v)
        else if (k = "notes")
            info.notes := StrReplace(v, "\n", "`n")
        else if (k = "file" && RegExMatch(v, "^(\S+)\s+([0-9A-Fa-f]{64})(?:\s+(\S+))?$", &m)) {
            rel := StrReplace(m[1], "/", "\")
            ; только внутрь папки макроса, и macros.ini не трогаем никогда (там ключ и настройки)
            if (InStr(rel, "..") || InStr(rel, ":") || SubStr(rel, 1, 1) = "\" || rel ~= "i)\.ini$")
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
        UpdSet("Не получилось: " err, "Повторить")
        return
    }
    IniWrite updInfo.ver, INI, "Update", "Done"
    old := ""
    for d in olds
        old .= (old = "" ? "" : "|") d ".old"
    IniWrite old, INI, "Update", "Old"
    Reload                                      ; запуск уже новой версии
}

; плашка поверх панели (если панель спрятана - по центру экрана)
UpdBanner(title, text, btnText, btnFn := 0, later := false) {
    global updGui, updText, updBtn
    CloseUpdBanner()
    W := P(280), M := P(16), IW := W - 2 * M
    ug := Gui("-Caption +AlwaysOnTop +ToolWindow +Owner" g.Hwnd, "pomimakro — обновление")
    ug.BackColor := "F4EEFC"
    ug.MarginX := M, ug.MarginY := P(14)
    ug.SetFont(FS(11) " bold c" TXT_ACCENT, "Segoe UI")
    ug.AddText("w" IW " Center", title)
    ug.SetFont(FS(9) " norm c4A4060")
    updText := ug.AddText("w" IW " Center y+" P(4) " r" Max(2, StrSplit(text, "`n").Length), text)
    ug.SetFont(FS(10) " bold cFFFFFF")
    updBtn := ug.AddText("w" IW " h" P(32) " y+" P(10) " Center 0x200 +E0x80000 Background" UPD_PURPLE, btnText)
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
        WinGetPos(, , &uw, &uh, "ahk_id " ug.Hwnd)
        ug.Show("NoActivate x" (px + (pw - uw) // 2) " y" (py + (ph - uh) // 2))
    } else
        ug.Show("NoActivate xCenter yCenter")
    DllCall("user32\SetLayeredWindowAttributes", "Ptr", updBtn.Hwnd, "UInt", 0, "UChar", 255, "UInt", 2)
    RoundCtl(updBtn, P(14))
    RoundCtl(ug, P(20))
    updGui := ug
}

UpdSet(msg, btn) {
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
    IniDelete INI, "Update"
    UpdBanner("Обновление установлено", "Версия " APP_VER ". Ключ и настройки на месте", "Ок")
    ; закрыть через 6 с только эту плашку: если за это время всплыла другая ("Доступно новое обновление"
    ; или ответ на "Проверить обновления") - её не трогаем, раньше она пропадала сама
    mine := updGui ? updGui.Hwnd : 0
    SetTimer () => ((updGui && updGui.Hwnd = mine) ? CloseUpdBanner() : 0), -6000
}

; ---------- запуск ----------
A_TrayMenu.Insert("1&", "Открыть панель", ShowPanel)
A_TrayMenu.Insert("2&", "Настройки", ShowSettings)
A_TrayMenu.Insert("3&", "Проверить обновления", (*) => CheckUpdate(true))
A_TrayMenu.Insert("4&")
A_TrayMenu.Default := "Открыть панель"
A_TrayMenu.ClickCount := 1

ApplyBinds()
; после перезапуска (смена размера/цвета/фона) - на прежнее место, иначе по центру
panX := IniRead(INI, "Main", "PanelX", ""), panY := IniRead(INI, "Main", "PanelY", "")
IniDelete INI, "Main", "PanelX"
IniDelete INI, "Main", "PanelY"
if !(IsInteger(panX) && IsInteger(panY) && OnSomeMonitor(panX, panY))   ; монитор отключили и т.п. - по центру
    panX := panY := ""
g.Show((panX != "" && panY != "" ? "x" panX " y" panY " " : "") "w" BG_W " h" WIN_H)
Loop COMBOS                               ; цвета кнопок - уже после показа окна
    SetLook(comboOn[A_Index], false), SetLook(comboOff[A_Index], true)
UpdateUI()
RoundAll()
UpdateLabels()
ShowPanel()

if IniRead(INI, "Main", "OpenSettings", 0) {
    IniDelete INI, "Main", "OpenSettings"
    ShowSettings()
}

UpdAfterStart()
SetTimer () => CheckUpdate(), -2000

; ---------- выход на всякий случай (не меняется в настройках) ----------
^!x::ExitApp
