# mon-key: your monitor follows your keyboard

Switch your Bluetooth keyboard to another computer and your monitor switches with it. The keyboard's brightness keys control the monitor too.

One small AutoHotkey script for Windows. No USB switch, no KVM box, and nothing to install on the second computer.

![Brightness bar shown on screen](docs/brightness-bar.png)

I made it for my own desk: a **Keychron K8 Pro** and an **Acer XV272U V3** (Acer Nitro 27" 1440p). It should work with other Bluetooth keyboards and monitors that support DDC/CI, but this is the only pair I have tested.

## What it does

| You press | What happens |
| --- | --- |
| Fn+1 on the Keychron (connects to this PC) | Monitor switches to this PC |
| Fn+2 or Fn+3 (keyboard leaves this PC) | Monitor switches to the other computer |
| Fn+F1 / Fn+F2 (brightness keys) | Monitor brightness goes down / up by 5, with a bar on screen |
| Ctrl+Alt+1 / Ctrl+Alt+2 | Switches the monitor by hand |

If the keyboard goes to sleep on its own, the monitor stays where it is.

## Requirements

- Windows 11. Windows 10 should work, but I haven't tested it, and the sun icon on the bar may be missing.
- [AutoHotkey v2](https://www.autohotkey.com/)
- A monitor that supports DDC/CI, connected to this PC over DisplayPort or HDMI
- For the automatic switching, a keyboard paired over Bluetooth. A 2.4 GHz dongle or a cable won't work for this part.

## Tested on

| Part | Mine |
| --- | --- |
| Keyboard | Keychron K8 Pro, over Bluetooth |
| Monitor | Acer XV272U V3, this PC on DisplayPort, second computer on HDMI 2 |
| Windows | Windows 11 Pro 25H2 (build 26200) |
| AutoHotkey | 2.0.28 |
| Graphics card | AMD Radeon RX 7800 XT |
| Processor | AMD Ryzen 5 7600 |
| Motherboard | MSI PRO B650M-A WIFI, with its built-in Bluetooth (RZ616) |

## Setup

1. Install AutoHotkey v2 and download `monkey.ahk`.

2. Find your keyboard's Bluetooth address. Run this in PowerShell:

   ```powershell
   Get-PnpDevice -Class Bluetooth | Where-Object InstanceId -like 'BTHENUM\DEV_*' | ForEach-Object { '{0}  {1}' -f (($_.InstanceId -split '_')[1].Substring(0,12) -replace '(..)(?!$)','$1:'), $_.FriendlyName }
   ```

3. Open the script in a text editor and fill in the settings at the top:

   | Setting | What to put there |
   | --- | --- |
   | `KEYBOARD_ADDRESS` | The address from step 2. Leave it empty if you only want the brightness keys and hotkeys. |
   | `INPUT_THIS_PC` | The monitor input this PC is plugged into |
   | `INPUT_OTHER_PC` | The monitor input the other computer is plugged into |
   | `BRIGHTNESS_STEP` | Change per tap, out of 100 |
   | `IDLE_LIMIT_MS` | How long without a key press before a disconnect counts as the keyboard going to sleep |

4. Double-click the script to run it. To start it with Windows, press Win+R, open `shell:startup` and put a shortcut to the script there.

### Input codes

| Input | Acer XV272U V3 |
| --- | --- |
| DisplayPort | `0x0F` |
| HDMI 1 | `0x11` |
| HDMI 2 | `0x12` |

Many monitors use the same codes, but some don't. [ControlMyMonitor](https://www.nirsoft.net/utils/control_my_monitor.html) shows yours: switch to each input and look at the value of VCP code 60.

## How it works

- **Monitor:** DDC/CI is a control channel inside the DisplayPort or HDMI cable. The script uses it to change the input (VCP code 60) and the brightness (VCP code 10).
- **Keyboard switching:** once a second it asks Windows whether the keyboard is connected. When the keyboard leaves, this PC tells the monitor to change input, so the other computer needs nothing installed.
- **Brightness keys:** Windows ignores these keys on an external monitor, and AutoHotkey has no name for them. The script reads them as raw input instead.

## Troubleshooting

**Nothing happens at all.** Check that DDC/CI is on in the monitor's own menu. Some docks and adapters block it, so try a direct cable.

**The monitor leaves but doesn't come back.** Some monitors only listen to the input they are showing. The Acer listens on both. If yours doesn't, you need something on the other computer as well.

**The brightness keys do nothing.** On a Keychron, check that the side switch is on Windows, then use Fn+F1 and Fn+F2. Some monitors also lock brightness in HDR or in certain picture modes.

**The wrong monitor changes.** Only the primary monitor is controlled.

## Similar tools

- [display-switch](https://github.com/haimgel/display-switch): switches inputs when a USB device connects. Use this if you have a USB switch.
- [bluekvm](https://github.com/mikecarlton/bluekvm): the same Bluetooth keyboard idea, for Macs.
- [Twinkle Tray](https://github.com/xanderfrangos/twinkle-tray) and [Monitorian](https://github.com/emoacht/Monitorian): full brightness apps for Windows.

## Contributing

If it works with your keyboard or monitor, open an issue with the model names and input codes and I'll add them here. Pull requests are welcome, multi-monitor support especially.

## Licence

[MIT](LICENSE)

---

AI coding tools were used to build this script.
