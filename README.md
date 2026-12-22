# Android Fleet ADB Keep-Alive

Free, open-source scripts for running Android phones 24/7 over USB/ADB:

- **disable-battery-opt.sh / .ps1** – adds listed apps to the Doze/battery-optimization whitelist and keeps the screen awake while plugged in, on every connected device. Reversible with `--undo`.
- **keep-alive.sh** – a small multi-device watchdog. Every 60 s (configurable) it checks each device and relaunches any listed app that is not running.

Uses only standard `adb` commands. No root, no app modifications.

## Quick start

Requirements: [Android platform-tools](https://developer.android.com/tools/releases/platform-tools) (`adb`) and USB debugging enabled on each phone.

### Mac / Linux
```bash
git clone <this repo> && cd <this repo>
cp packages.example.txt packages.txt   # edit: one package name per line
chmod +x *.sh
./disable-battery-opt.sh --dry-run     # preview
./disable-battery-opt.sh               # apply to all devices
./keep-alive.sh                        # start watchdog (Ctrl+C to stop)
```

### Windows (PowerShell)
```powershell
Copy-Item packages.example.txt packages.txt
powershell -ExecutionPolicy Bypass -File .\disable-battery-opt.ps1 -DryRun
powershell -ExecutionPolicy Bypass -File .\disable-battery-opt.ps1
```
(Run `keep-alive.sh` with Git Bash or WSL on Windows.)

## Copy-paste ADB commands

```bash
# Exempt an app from battery optimization (Doze whitelist)
adb shell dumpsys deviceidle whitelist +com.example.app
# Allow it to run in background
adb shell cmd appops set com.example.app RUN_ANY_IN_BACKGROUND allow
# Keep screen on while plugged in (USB + AC + wireless = 7)
adb shell settings put global stay_on_while_plugged_in 7
# Check whitelist
adb shell dumpsys deviceidle whitelist
# Undo
adb shell dumpsys deviceidle whitelist -com.example.app
adb shell settings put global stay_on_while_plugged_in 0
```

More detail: [Disable Android battery optimization via ADB](https://uprun.app/guides/disable-android-battery-optimization-adb/).

## Configuration

| Setting | Where | Default |
|---|---|---|
| Package list | `packages.txt` (one per line, `#` comments) or `PACKAGES_FILE` env | `./packages.txt` |
| Check interval | `INTERVAL` env (seconds) | `60` |
| Only some devices | `DEVICES` env (space-separated serials) | all `adb devices` |
| adb binary | `ADB` env | `adb` |

Example: `INTERVAL=120 ./keep-alive.sh`

## Troubleshooting

- **Motorola:** apps may still close in split screen. Also turn off "Adaptive battery" and set the app to "Unrestricted" in Settings › Apps › Battery.
- **Samsung:** add the app to "Never sleeping apps" (Settings › Battery › Background usage limits) and turn off "Put unused apps to sleep".
- **Xiaomi / Redmi / POCO:** enable "Autostart", set Battery saver to "No restrictions", and lock the app in the recents screen. Some MIUI/HyperOS builds also require "USB debugging (Security settings)" for `am`/`appops` commands.
- **`unauthorized` in adb devices:** unlock the phone and accept the RSA prompt.
- **Whitelist resets after reboot/update:** re-run `disable-battery-opt.sh`.

Phone-specific tips: [Why apps stop on Motorola, Samsung & Xiaomi](https://uprun.app/guides/acurast-stops-motorola-samsung-xiaomi/) and [Auto-restart crashed Android apps](https://uprun.app/guides/auto-restart-crashed-android-apps/).

## When you outgrow USB scripts

These scripts need a computer with every phone plugged in. If you want monitoring without USB, a remote dashboard and alerts, see [UpRun](https://uprun.app/) — optional; this toolkit works fully on its own.

## License

MIT – see [LICENSE](LICENSE).
