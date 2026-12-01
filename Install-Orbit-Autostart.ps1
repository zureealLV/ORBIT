param([switch]$Remove)
$ErrorActionPreference = 'Stop'

$lnkPath = Join-Path ([Environment]::GetFolderPath('Startup')) 'ORBIT Silent.lnk'

if ($Remove) {
    if (Test-Path -LiteralPath $lnkPath) { Remove-Item -LiteralPath $lnkPath -Force }
    Write-Host "Removed autostart: $lnkPath"
    exit 0
}

$launcher = Join-Path $PSScriptRoot 'Start-Orbit-Silent.vbs'
if (-not (Test-Path -LiteralPath $launcher)) { throw "Launcher not found: $launcher" }

$shell = New-Object -ComObject WScript.Shell
$link = $shell.CreateShortcut($lnkPath)
# //B = batch mode: wscript never shows an error dialog, even if the script fails.
$link.TargetPath = Join-Path $env:SystemRoot 'System32\wscript.exe'
$link.Arguments = '//B "' + $launcher + '"'
$link.WorkingDirectory = $PSScriptRoot
$link.WindowStyle = 7
$link.Description = 'ORBIT osu! map reader - silent start (no window, no browser, no dialogs)'
$link.Save()

Write-Host "Autostart installed: $lnkPath"
Write-Host "It starts ORBIT silently at login and opens no browser window."
Write-Host "Status log: .cache\orbit-autostart.log"
