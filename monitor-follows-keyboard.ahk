#Requires AutoHotkey v2.0
#SingleInstance Force
InstallKeybdHook()   ; without it A_TimeIdleKeyboard counts mouse input too

; ---- Settings ----

; Bluetooth address of your keyboard, e.g. "AA:BB:CC:DD:EE:FF".
; Leave it empty if you only want the brightness keys and the hotkeys.
KEYBOARD_ADDRESS := ""

; Monitor input codes (DDC/CI, VCP 60). These are from an Acer XV272U V3.
; 0x0F DisplayPort, 0x11 HDMI 1, 0x12 HDMI 2
INPUT_THIS_PC := 0x0F
INPUT_OTHER_PC := 0x12

; How much one tap of a brightness key changes, out of 100.
BRIGHTNESS_STEP := 5

; If the keyboard disconnects after this long without a key press, it went to sleep.
; The monitor stays where it is.
IDLE_LIMIT_MS := 240000

^!1::SetInput(INPUT_THIS_PC)     ; Ctrl+Alt+1
^!2::SetInput(INPUT_OTHER_PC)    ; Ctrl+Alt+2

; ---- End of settings ----

if (KEYBOARD_ADDRESS != "") {
    Address := Integer("0x" RegExReplace(KEYBOARD_ADDRESS, "[:-]"))
    Present := KeyboardConnected()
    ArrivedAt := 0
    SetTimer(CheckKeyboard, 1000)
}

; Brightness keys arrive as HID consumer codes. Windows ignores them on an external
; monitor and AutoHotkey has no key name for them, so read them as raw input.
OnMessage(0x00FF, OnRawInput)                    ; WM_INPUT
rid := Buffer(8 + A_PtrSize, 0)                  ; RAWINPUTDEVICE
NumPut("UShort", 0x0C, "UShort", 0x01, "UInt", 0x100, "Ptr", A_ScriptHwnd, rid)   ; consumer control, RIDEV_INPUTSINK
DllCall("RegisterRawInputDevices", "Ptr", rid, "UInt", 1, "UInt", rid.Size)

OnRawInput(wParam, lParam, *) {
    header := 8 + 2 * A_PtrSize
    size := 0
    DllCall("GetRawInputData", "Ptr", lParam, "UInt", 0x10000003, "Ptr", 0, "UInt*", &size, "UInt", header)
    if (size < header + 11)                      ; RAWHID sizes (8), report id (1), usage (2)
        return
    raw := Buffer(size, 0)
    DllCall("GetRawInputData", "Ptr", lParam, "UInt", 0x10000003, "Ptr", raw, "UInt*", &size, "UInt", header)
    if (NumGet(raw, 0, "UInt") != 2)             ; RIM_TYPEHID
        return
    usage := NumGet(raw, header + 9, "UShort")
    if (usage = 0x6F)
        StepBrightness(BRIGHTNESS_STEP)
    else if (usage = 0x70)
        StepBrightness(-BRIGHTNESS_STEP)
}

SetInput(code) {
    WithMonitor(h => DllCall("dxva2\SetVCPFeature", "Ptr", h, "UChar", 0x60, "UInt", code))
}

StepBrightness(delta) {
    WithMonitor(Step)

    Step(h) {
        current := 0
        if !DllCall("dxva2\GetVCPFeatureAndVCPFeatureReply", "Ptr", h, "UChar", 0x10, "Ptr", 0, "UInt*", &current, "Ptr", 0)
            return
        level := Max(0, Min(100, current + delta))
        if DllCall("dxva2\SetVCPFeature", "Ptr", h, "UChar", 0x10, "UInt", level)
            ShowLevel(level)
    }
}

; Calls action with a DDC/CI handle to the primary monitor.
WithMonitor(action) {
    hMon := DllCall("MonitorFromPoint", "Int64", 0, "UInt", 1, "Ptr")
    n := 0
    if !DllCall("dxva2\GetNumberOfPhysicalMonitorsFromHMONITOR", "Ptr", hMon, "UInt*", &n) || !n
        return
    mons := Buffer((A_PtrSize + 256) * n, 0)     ; PHYSICAL_MONITOR: handle + WCHAR[128]
    if DllCall("dxva2\GetPhysicalMonitorsFromHMONITOR", "Ptr", hMon, "UInt", n, "Ptr", mons) {
        action(NumGet(mons, 0, "Ptr"))
        DllCall("dxva2\DestroyPhysicalMonitors", "UInt", n, "Ptr", mons)
    }
}

ShowLevel(level) {
    static bar := 0, fill, number, hide
    if !bar {
        bar := Gui("+AlwaysOnTop -Caption +ToolWindow +E0x08000000")   ; WS_EX_NOACTIVATE
        hide := (*) => bar.Hide()
        bar.BackColor := "202020"
        bar.SetFont("s16 cWhite", "Segoe Fluent Icons")
        bar.AddText("x18 y15 w26 h26 Center", Chr(0xE706))             ; sun
        fill := bar.AddProgress("x58 y25 w200 h6 c4CC2FF Background5A5A5A")
        bar.SetFont("s12 cWhite", "Segoe UI")
        number := bar.AddText("x268 y16 w40 h24 Right")
        DllCall("dwmapi\DwmSetWindowAttribute", "Ptr", bar.Hwnd, "UInt", 33, "Int*", 2, "UInt", 4)   ; round corners
    }
    fill.Value := level
    number.Text := level
    MonitorGetWorkArea(MonitorGetPrimary(), &left, &top, &right, &bottom)
    bar.Show("NoActivate w326 h56 y" (bottom - 160) " x" ((left + right - 326) // 2))
    SetTimer(hide, -1500)
}

CheckKeyboard() {
    global Present, ArrivedAt
    now := KeyboardConnected()
    if (now = Present)
        return
    Present := now
    if (now) {
        ArrivedAt := A_TickCount
        SetInput(INPUT_THIS_PC)
    } else if (A_TimeIdleKeyboard < IDLE_LIMIT_MS || A_TickCount - ArrivedAt < IDLE_LIMIT_MS) {
        SetInput(INPUT_OTHER_PC)
    }
}

; Asks the Bluetooth stack. The keyboard's HID devices stay listed while it is
; disconnected, so they can't be used for this.
KeyboardConnected() {
    params := Buffer(4, 0)
    NumPut("UInt", 4, params)
    hRadio := 0
    hFind := DllCall("bthprops.cpl\BluetoothFindFirstRadio", "Ptr", params, "Ptr*", &hRadio, "Ptr")
    if (!hRadio)
        return false
    info := Buffer(560, 0)                       ; BLUETOOTH_DEVICE_INFO
    NumPut("UInt", 560, info, 0)
    NumPut("UInt64", Address, info, 8)
    rc := DllCall("bthprops.cpl\BluetoothGetDeviceInfo", "Ptr", hRadio, "Ptr", info, "UInt")
    connected := (rc = 0) && NumGet(info, 20, "Int") != 0
    DllCall("CloseHandle", "Ptr", hRadio)
    if (hFind)
        DllCall("bthprops.cpl\BluetoothFindRadioClose", "Ptr", hFind)
    return connected
}
