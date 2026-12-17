# LDPlayer 9 debloat

Remove the ads, popups and background chatter from your **LDPlayer 9** (Android 9) instances with one PowerShell script. Nothing is uninstalled: everything is disabled with `pm disable-user` and can be restored with a second script.

> Tested on LDPlayer 9.5.x with two instances. Unofficial, not affiliated with LDPlayer. Use at your own risk.

## Why

LDPlayer ships its own launcher (`com.ldmnq.launcher3`) and app store (`com.android.ld.appstore`). On the machine this was made on, both kept many open HTTPS connections, and a security suite repeatedly blocked traffic from LDPlayer's network process (`vboxnetnat.exe`) to a flagged domain. After this script ran, the ads and popups were gone, and the emulator's built-in update check still worked.

## What it does

| Step | Details |
|---|---|
| Disable unused apps | ARCore, Play Games app, Google feedback, sound recorder, gallery, screensaver, tracing, SMS/MMS stack, carrier/SIM helpers. |
| `-ReplaceLauncher` | Installs [Fossify Home](https://f-droid.org/packages/org.fossify.home/) (open source, no ads), sets it as home, then disables LDPlayer's launcher and app store. |
| Safety | LDPlayer's launcher is only disabled if the replacement is confirmed installed. The launcher APK is pinned to one version and its SHA-256 is checked before install. |

Left alone on purpose: Play Store, Google Play services, Chrome, WebView, Settings, SystemUI, keyboard, and anything you installed.

## Requirements

- Windows with PowerShell 5.1 or newer
- LDPlayer 9 with the instances **running**
- ADB debugging enabled in LDPlayer: *Settings → Others → ADB debugging → Open local connection*
- Internet access (only for `-ReplaceLauncher`, to fetch Fossify Home from f-droid.org)

`adb.exe` is found automatically in the usual LDPlayer folders (`C:\LDPlayer\LDPlayer9`) or on your `PATH`.

## Usage

1. Download or clone this repo.
2. Start the LDPlayer instances you want to clean.
3. Open PowerShell in the repo folder.

   If scripts are blocked, allow them for this session only:

   ```powershell
   Set-ExecutionPolicy -Scope Process Bypass
   ```

4. Preview first (changes nothing):

   ```powershell
   .\debloat.ps1 -ReplaceLauncher -DryRun
   ```

5. Run it:

   ```powershell
   .\debloat.ps1 -ReplaceLauncher
   ```

Changes persist across instance restarts and reboots.

### Options

| Parameter | Meaning |
|---|---|
| `-ReplaceLauncher` | Swap LDPlayer's launcher and app store for Fossify Home. Recommended. |
| `-Serial emulator-5554` | Only touch one instance. Default: all running instances. |
| `-AdbPath "C:\path\to\adb.exe"` | Use a specific adb. |
| `-DryRun` | Print the plan, change nothing. |

Find your instance serials with `adb devices`.

## Undo

```powershell
.\restore.ps1                      # re-enable everything
.\restore.ps1 -RemoveFossifyHome   # ...and uninstall the replacement launcher
```

You can also re-enable a single package by hand:

```powershell
adb -s emulator-5554 shell pm enable com.ldmnq.launcher3
```

## Tips

- **Your game icons disappeared?** They were shortcuts on LDPlayer's old launcher. Swipe up from the bottom of the screen in Fossify Home to open the app drawer, then press and hold an icon to pin it to the home screen.
- **Stuck on a spinning "Android is starting" screen?** That means no launcher is enabled. Run `.\restore.ps1`, or `adb shell pm enable com.ldmnq.launcher3`.
- **Resetting an instance or reinstalling LDPlayer** undoes the changes. Just run the script again.
- **New instances** need the script run once as well.

## What this does not cover

LDPlayer also runs helper programs on the **Windows** side (for example the `ldplayerpartner` executables). This script only cleans the Android side. If your firewall or antivirus still flags LDPlayer traffic, you can block the flagged domain in your firewall or hosts file; do that at your own discretion.

### Popup ads drawn by LDPlayer itself

You may still see an occasional image popup (a game promo) over an instance's screen. It is **not** an Android app, so `debloat.ps1` can't remove it: `ldplayerpartner.exe` fetches a popup config and image from LDPlayer's servers, and `dnplayer.exe` draws it as a Windows overlay on top of the emulator. You can tell it apart because an `adb exec-out screencap` of the instance does not contain it. See `LDPlayer9\log\ldpartner.log` (`background_popup_view`, `imageUrl`).

A DNS-level block (AdGuard Home, Pi-hole, router) is the least invasive fix. Add:

```
||ad.ldplayer.net^
```

Notes:

- Popup images are served from `res.ldrescdn.com`. That host also serves LDPlayer installer downloads, so it is **not** blocked here, to keep the update feature working. Block it only if you accept that tradeoff.
- Left alone on purpose: `apien.ldmnq.com` (LDPlayer's API, used by the update check).
- `sg-datahub.changzhi.top` is telemetry rather than ads; block it if you want, it does not affect popups.
- Which host triggers the popup is based on log and DNS timing, not proven. If popups persist, check your DNS query log around the time one appears.
- A popup image already cached in `%APPDATA%\XuanZhi9\cache` can still be shown once.

## License

[MIT](LICENSE)

## Disclaimer

Disabling system apps can break features that depend on them. Everything here is reversible, but you run it on your own system at your own risk.
