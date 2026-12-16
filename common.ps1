# Shared helpers for debloat.ps1 / restore.ps1

function Find-Adb {
    param([string]$AdbPath)
    if ($AdbPath) {
        if (-not (Test-Path $AdbPath)) { throw "adb not found at $AdbPath" }
        return (Resolve-Path $AdbPath).Path
    }
    $candidates = @(
        'C:\LDPlayer\LDPlayer9\adb.exe',
        'D:\LDPlayer\LDPlayer9\adb.exe',
        "$env:ProgramFiles\LDPlayer\LDPlayer9\adb.exe",
        "${env:ProgramFiles(x86)}\LDPlayer\LDPlayer9\adb.exe"
    )
    foreach ($c in $candidates) { if (Test-Path $c) { return $c } }
    $cmd = Get-Command adb -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }
    throw "adb.exe not found. Pass -AdbPath, e.g. -AdbPath 'C:\LDPlayer\LDPlayer9\adb.exe'"
}

function Get-Devices {
    param([string]$Adb, [string]$Serial)
    $lines = & $Adb devices | Select-Object -Skip 1 | Where-Object { $_ -match '\sdevice$' }
    $all = $lines | ForEach-Object { ($_ -split '\s+')[0] }
    if ($Serial) {
        if ($all -notcontains $Serial) { throw "Device $Serial is not connected. Connected: $($all -join ', ')" }
        return @($Serial)
    }
    if (-not $all) {
        throw "No devices found. Start your LDPlayer instances and enable ADB debugging (LDPlayer Settings > Others > ADB debugging)."
    }
    return @($all)
}

function Get-VerifiedApk {
    param([string]$Url, [string]$Sha256)
    $dir = Join-Path ([IO.Path]::GetTempPath()) ('ldplayer-debloat-' + [guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Path $dir | Out-Null
    $file = Join-Path $dir ([IO.Path]::GetFileName($Url))
    Write-Host "Downloading $Url"
    Invoke-WebRequest -Uri $Url -OutFile $file -UseBasicParsing
    $actual = (Get-FileHash $file -Algorithm SHA256).Hash.ToLower()
    if ($actual -ne $Sha256.ToLower()) {
        Remove-Item $dir -Recurse -Force
        throw "SHA-256 mismatch for $Url (expected $Sha256, got $actual). Refusing to install."
    }
    Write-Host "SHA-256 verified."
    return $file
}
