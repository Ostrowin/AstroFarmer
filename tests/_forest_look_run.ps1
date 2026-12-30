<#
.SYNOPSIS
    Grzybowy Las: zrzuty, pomiar szkic olbrzymów, jaskiń albo ziemi w oknie 1920 x 1080, z limitem czasu.

.DESCRIPTION
    Nie rusza, gdy działa inny Godot (jedno okno gry naraz). Po limicie czasu, błędzie kompilacji
    albo przerwaniu (Ctrl+C) zamyka okno, które sam otworzył. Innych programów nie zamyka.
    Kod wyjścia: 0 = gotowe, 1 = błąd albo limit czasu, 2 = nie uruchomiono.
    Log: %TEMP%\AstroFarmer-tests\_forest_look_<shots|bench|giants|caves|ground|game|flora|giants2|kin|spiders|folk|queen|village>.log

.EXAMPLE
    ./tests/_forest_look_run.ps1 shots

.EXAMPLE
    ./tests/_forest_look_run.ps1 bench -Options parts

.EXAMPLE
    ./tests/_forest_look_run.ps1 shots -Options only=ref,tag=po
    Kilka kadrów naraz podaj w cudzysłowie: -Options "only=ref,canyon","tag=po"
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true, Position = 0)][ValidateSet("shots", "bench", "giants", "caves", "ground", "game", "flora", "giants2", "kin", "spiders", "folk", "queen", "village")][string]$Mode,
    # Argumenty testu, te po "--".
    [string[]]$Options = @(),
    # Limit czasu (s). 0 = 480 dla zrzutów, 1860 dla pomiaru (gra sama kończy minutę wcześniej).
    [int]$Timeout = 0,
    # Ścieżka do Godot *_console.exe (domyślnie zmienna środowiskowa GODOT albo D:\Programy\Godot).
    [string]$Godot = ""
)

$ErrorActionPreference = "Stop"
[Console]::OutputEncoding = [Text.Encoding]::UTF8
$root = Split-Path -Parent $PSScriptRoot

if (-not $Godot) { $Godot = $env:GODOT }
if (-not $Godot) {
    $found = Get-ChildItem "D:\Programy\Godot" -Filter "Godot_v4*_console.exe" -ErrorAction SilentlyContinue |
        Sort-Object Name -Descending | Select-Object -First 1
    if ($found) { $Godot = $found.FullName }
}
if (-not $Godot -or -not (Test-Path $Godot)) {
    Write-Host "Nie znaleziono Godota. Podaj -Godot <ścieżka do *_console.exe>." -ForegroundColor Red
    exit 2
}
$other = @(Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.ProcessName -like "Godot*" })
if ($other.Count -gt 0) {
    Write-Host ("Działa już Godot (proces " + (($other | ForEach-Object { $_.Id }) -join ", ") + "). Nie uruchamiam drugiego.") -ForegroundColor Red
    exit 2
}

if ($Timeout -le 0) { $Timeout = if ($Mode -eq "bench") { 1860 } else { 480 } }
$logDir = Join-Path $env:TEMP "AstroFarmer-tests"
New-Item -ItemType Directory -Force -Path $logDir | Out-Null
$log = Join-Path $logDir "_forest_look_$Mode.log"
Remove-Item $log -ErrorAction SilentlyContinue

$list = @("--path", $root, "--windowed", "--resolution", "1920x1080", "--log-file", $log)
if ($Mode -ne "bench") { $list += @("--fixed-fps", "60") }
$list += @("res://tests/_forest_look_$Mode.tscn", "--", "limit=$([Math]::Max(30, $Timeout - 60))") + $Options

$status = "przerwano"
$p = Start-Process -FilePath $Godot -ArgumentList ($list | ForEach-Object { '"' + $_ + '"' }) -NoNewWindow -PassThru
try {
    $null = $p.Handle  # bez tego ExitCode bywa pusty
    $clock = [Diagnostics.Stopwatch]::StartNew()
    while (-not $p.WaitForExit(1000)) {
        if ($clock.Elapsed.TotalSeconds -gt $Timeout) { $status = "limit czasu $Timeout s"; break }
        # Skrypt się nie skompilował: scena stałaby pusta do limitu.
        if ((Test-Path $log) -and (Select-String -Path $log -Pattern "Parse Error|Failed to load script" -Quiet)) {
            $status = "błąd kompilacji"
            break
        }
    }
    if ($p.HasExited) { $status = "koniec" }
}
finally {
    # Razem z procesem potomnym: *_console.exe otwiera okno gry jako osobny proces.
    if (-not $p.HasExited) {
        $ErrorActionPreference = "Continue"
        & taskkill.exe /PID $p.Id /T /F 2>$null | Out-Null
        $p.WaitForExit(5000) | Out-Null
    }
}

$good = $status -eq "koniec" -and $p.ExitCode -eq 0 -and (Test-Path $log) -and
    (Select-String -Path $log -Pattern "^GOTOWE" -Quiet)
if ($good) {
    Write-Host "Gotowe. Log: $log" -ForegroundColor Green
    exit 0
}
Write-Host "Nie udało się ($status). Log: $log" -ForegroundColor Red
exit 1
