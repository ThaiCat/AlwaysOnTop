#Requires AutoHotkey v2.0

; Иконка в трей
;TraySetIcon("shell32.dll", "50")

; Меню в трее
A_TrayMenu.Add("Закрепить/открепить выбранное окно", TogglePinSelectedWindow)
A_TrayMenu.Add() ; Разделитель
A_TrayMenu.Add("Горячие клавиши:", (*) => ShowHotkeysInfo())
A_TrayMenu.Add() ; Разделитель
A_TrayMenu.Add("Выход", (*) => ExitApp())

; Горячие клавиши
^!Space::TogglePinActiveWindow() ; Ctrl+Alt+Space - для активного окна
^!M::TogglePinSelectedWindow() ; Ctrl+Alt+M - для выбора окна мышью

; Переменные для режима выбора
isSelectingWindow := false
originalCursor := 0

TogglePinActiveWindow(*) {
    try {
        ; Получаем активное окно
        activeHwnd := WinExist("A")
        if !activeHwnd {
            TrayTip("Ошибка", "Нет активного окна!")
            return
        }
        
        ; Получаем текущий заголовок окна
        currentTitle := WinGetTitle(activeHwnd)
        
        ; Проверяем, закреплено ли окно по наличию 📌 в заголовке
        if InStr(currentTitle, "📌 ") {
            ; Открепляем окно
            UnpinWindow(activeHwnd, currentTitle)
        } else {
            ; Закрепляем окно
            PinWindow(activeHwnd, currentTitle)
        }
    } catch as e {
        TrayTip("Ошибка", "Не удалось обработать окно: " e.Message)
    }
}

TogglePinSelectedWindow(*) {
    global isSelectingWindow
    if isSelectingWindow {
        ; Если уже в режиме выбора, отключаем его
        isSelectingWindow := false
        TrayTip("", "Режим выбора окна отключен")
        RestoreCursor()
    } else {
        ; Включаем режим выбора
        isSelectingWindow := true
        TrayTip("Выбор окна", "Кликните по окну, которое хотите закрепить/открепить")
        ChangeCursorToCross()
    }
}

; Обработка клика мыши в режиме выбора
~LButton::
{
    global isSelectingWindow
    if !isSelectingWindow
        return
    
    ; Получаем окно под курсором
    MouseGetPos(, , &hoverHwnd)
    
    ; Проверяем, что окно существует и не является системным
    if !hoverHwnd || !WinExist(hoverHwnd)
        return
    
    winTitle := WinGetTitle(hoverHwnd)
    winClass := WinGetClass(hoverHwnd)
    
    ; Пропускаем системные окна и окно самого скрипта
    if !winTitle || winClass = "Shell_TrayWnd" || winClass = "Button" || winClass = "AutoHotkey"
        return
    
    ; Обрабатываем окно
    if InStr(winTitle, "📌 ") {
        UnpinWindow(hoverHwnd, winTitle)
    } else {
        PinWindow(hoverHwnd, winTitle)
    }
    
    ; Выходим из режима выбора
    isSelectingWindow := false
    RestoreCursor()
}

PinWindow(hwnd, title) {
    try {
        ; Закрепляем окно
        WinSetAlwaysOnTop(true, hwnd)
        
        ; Добавляем метку в заголовок
        try {
            WinSetTitle("📌 " title, hwnd)
            TrayTip("Окно закреплено", title " теперь поверх всех окон")
        } catch {
            TrayTip("Окно закреплено", "Окно теперь поверх всех окон (заголовок не изменен)")
        }
    } catch as e {
        TrayTip("Ошибка", "Не удалось закрепить окно: " e.Message)
    }
}

UnpinWindow(hwnd, title) {
    try {
        ; Открепляем окно
        WinSetAlwaysOnTop(false, hwnd)
        
        ; Убираем метку из заголовка
        try {
            newTitle := StrReplace(title, "📌 ", "")
            WinSetTitle(newTitle, hwnd)
            TrayTip("Окно откреплено", newTitle " больше не поверх всех окон")
        } catch {
            TrayTip("Окно откреплено", "Окно больше не поверх всех окон")
        }
    } catch as e {
        TrayTip("Ошибка", "Не удалось открепить окно: " e.Message)
    }
}

; Функции для изменения курсора
ChangeCursorToCross() {
    try {
        ; Сохраняем текущий курсор
        global originalCursor
        originalCursor := DllCall("GetCursor", "ptr")
        
        ; Загружаем курсор-крестик
        hCross := DllCall("LoadCursor", "ptr", 0, "ptr", 32515, "ptr")
        DllCall("SetCursor", "ptr", hCross)
        
        ; Устанавливаем курсор для всех потоков
        DllCall("SetSystemCursor", "ptr", hCross, "uint", 32512) ; 32512 = OCR_NORMAL
    } catch as e {
        ; Игнорируем ошибки, но пытаемся восстановить
        RestoreCursor()
    }
}

RestoreCursor() {
    try {
        ; Восстанавливаем системный курсор
        DllCall("SystemParametersInfo", "uint", 0x57, "uint", 0, "ptr", 0, "uint", 0)
        
        ; Восстанавливаем сохраненный курсор
        global originalCursor
        if originalCursor {
            DllCall("SetCursor", "ptr", originalCursor)
            originalCursor := 0
        }
    } catch {
        ; Игнорируем ошибки
    }
}

; Отмена режима выбора по Esc
Esc::
{
    global isSelectingWindow
    if isSelectingWindow {
        isSelectingWindow := false
        TrayTip("", "Режим выбора окна отменен")
        RestoreCursor()
    }
}

; Функция для показа информации о горячих клавишах
ShowHotkeysInfo(*) {
    hotkeysInfo := 
    (
        "Горячие клавиши:`n`n"
        "Ctrl + Alt + Space`n- Закрепить/открепить активное окно`n`n"
        "Ctrl + Alt + M`n- Выбрать окно для закрепления/открепления`n`n"
        "Esc`n- Отменить режим выбора окна"
    )
    MsgBox(hotkeysInfo, "Горячие клавиши", "Iconi")
}

; Восстанавливаем курсор при выходе
OnExit((*) => RestoreCursor())