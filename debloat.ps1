<#
.SYNOPSIS
  Debloat running LDPlayer 9 instances (Android 9) over adb. Fully reversible.

.DESCRIPTION
  For every running instance (or the one given with -Serial) this script:
    1. Disables unneeded bundled apps with `pm disable-user` (nothing is uninstalled).
    2. Optionally (-ReplaceLauncher) installs Fossify Home from F-Droid (SHA-256 verified),
       makes it the home app, and only then disables LDPlayer's own launcher
       (com.ldmnq.launcher3) and app store (com.android.ld.appstore).

  Use restore.ps1 to undo everything.

.PARAMETER AdbPath
  Path to adb.exe. Default: auto-detect (LDPlayer folders, then PATH).

.PARAMETER Serial
  Only touch this device, e.g. emulator-5554. Default: all connected devices.

.PARAMETER ReplaceLauncher
  Replace LDPlayer's launcher and app store (recommended - this is where the ads/telemetry live).

.PARAMETER DryRun
  Print what would be done without changing anything.

.EXAMPLE
  .\debloat.ps1 -ReplaceLauncher
#>
[CmdletBinding()]
param(
    [string]$AdbPath,
    [string]$Serial,
    [switch]$ReplaceLauncher,
    [switch]$DryRun
)

$ErrorActionPreference = 'Stop'
. "$PSScriptRoot\common.ps1"

$adb = Find-Adb -AdbPath $AdbPath
$devices = Get-Devices -Adb $adb -Serial $Serial
Write-Host "Using adb: $adb"
Write-Host ("Devices: " + ($devices -join ', '))

# Packages disabled in every instance. Safe on LDPlayer 9 / Android 9.
# Deliberately NOT touched: Play Store, Google Play services, Chrome, WebView, Settings, SystemUI, keyboard.
$bloat = @(
    'com.google.ar.core',                 # ARCore (not needed by most games)
    'com.google.android.play.games',      # Play Games app
    'com.google.android.feedback',        # Google feedback
    'com.android.soundrecorder',
    'com.android.dreams.phototable',      # screensaver
    'com.android.traceur',                # system tracing
    'com.android.bookmarkprovider',
    'com.android.gallery3d',
    'com.android.messaging',              # SMS - an emulator has no SIM
    'com.android.basicsmsreceiver',
    'com.android.mms.service',
    'com.android.smspush',
    'com.android.carrierdefaultapp',
    'com.android.companiondevicemanager',
    'com.android.simappdialog'
)

# Fossify Home (open source, no ads). Pinned version + hash, verified before install.
$launcher = @{
    Package = 'org.fossify.home'
    Activity = 'org.fossify.home/.activities.MainActivity'
    Url     = 'https://f-droid.org/repo/org.fossify.home_16.apk'
    Sha256  = 'a603d3d510482feafd73d52a93a1ea9baefd2ca0aae329a14cbf0e21f43638e3'
}
$ldLauncher = @('com.ldmnq.launcher3', 'com.android.ld.appstore')

function Invoke-Adb([string]$Device, [string]$Cmd) {
    if ($DryRun) { Write-Host "  [dry-run] adb -s $Device shell $Cmd"; return '' }
    & $adb -s $Device shell $Cmd 2>&1
}

$apk = $null
if ($ReplaceLauncher) {
    $apk = Get-VerifiedApk -Url $launcher.Url -Sha256 $launcher.Sha256
}

foreach ($d in $devices) {
    Write-Host "`n=== $d ==="
    $installed = (& $adb -s $d shell pm list packages) -replace 'package:', '' | ForEach-Object { $_.Trim() }

    foreach ($p in $bloat) {
        if ($installed -contains $p) {
            Write-Host "  disable $p"
            [void](Invoke-Adb $d "pm disable-user --user 0 $p")
        }
    }

    if ($ReplaceLauncher) {
        if (-not $DryRun) {
            Write-Host "  install Fossify Home"
            & $adb -s $d install -r $apk | Out-Null
            [void](& $adb -s $d shell "cmd package set-home-activity $($launcher.Activity)")
        } else { Write-Host "  [dry-run] install $($launcher.Package) and set as home" }

        # Only disable the stock LDPlayer launcher if a replacement really is installed,
        # otherwise Android sits on a spinning "starting" screen forever.
        $haveReplacement = $DryRun -or ((& $adb -s $d shell pm list packages $($launcher.Package)) -match $launcher.Package)
        if ($haveReplacement) {
            foreach ($p in $ldLauncher) {
                if ($installed -contains $p) {
                    Write-Host "  disable $p"
                    [void](Invoke-Adb $d "pm disable-user --user 0 $p")
                }
            }
            [void](Invoke-Adb $d "am force-stop com.ldmnq.launcher3")
            [void](Invoke-Adb $d "input keyevent KEYCODE_HOME")
        } else {
            Write-Warning "  Replacement launcher not found on $d - LDPlayer launcher left enabled."
        }
    }
}

Write-Host "`nDone. Changes persist across LDPlayer restarts. Undo with .\restore.ps1"
