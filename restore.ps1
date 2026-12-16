<#
.SYNOPSIS
  Undo debloat.ps1: re-enable every package it disabled (and optionally remove Fossify Home).

.PARAMETER AdbPath
  Path to adb.exe. Default: auto-detect.

.PARAMETER Serial
  Only touch this device. Default: all connected devices.

.PARAMETER RemoveFossifyHome
  Also uninstall the replacement launcher. LDPlayer's own launcher is re-enabled either way.

.EXAMPLE
  .\restore.ps1 -RemoveFossifyHome
#>
[CmdletBinding()]
param(
    [string]$AdbPath,
    [string]$Serial,
    [switch]$RemoveFossifyHome
)

$ErrorActionPreference = 'Stop'
. "$PSScriptRoot\common.ps1"

$adb = Find-Adb -AdbPath $AdbPath
$devices = Get-Devices -Adb $adb -Serial $Serial

$packages = @(
    'com.google.ar.core', 'com.google.android.play.games', 'com.google.android.feedback',
    'com.android.soundrecorder', 'com.android.dreams.phototable', 'com.android.traceur',
    'com.android.bookmarkprovider', 'com.android.gallery3d', 'com.android.messaging',
    'com.android.basicsmsreceiver', 'com.android.mms.service', 'com.android.smspush',
    'com.android.carrierdefaultapp', 'com.android.companiondevicemanager', 'com.android.simappdialog',
    'com.ldmnq.launcher3', 'com.android.ld.appstore'
)

foreach ($d in $devices) {
    Write-Host "`n=== $d ==="
    $installed = (& $adb -s $d shell pm list packages) -replace 'package:', '' | ForEach-Object { $_.Trim() }
    foreach ($p in $packages) {
        if ($installed -contains $p) {
            Write-Host "  enable $p"
            [void](& $adb -s $d shell "pm enable $p")
        }
    }
    if ($RemoveFossifyHome -and ($installed -contains 'org.fossify.home')) {
        Write-Host "  uninstall org.fossify.home"
        [void](& $adb -s $d shell "pm uninstall org.fossify.home")
    }
    [void](& $adb -s $d shell "input keyevent KEYCODE_HOME")
}
Write-Host "`nRestored."
