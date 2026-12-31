<#
.SYNOPSIS
    Wszystkie testy gry headless, każdy w osobnym procesie Godota, z podsumowaniem na końcu.

.DESCRIPTION
    Test to plik tests/test_*.gd. Jeśli obok leży test_*.tscn, uruchamiana jest scena (wtedy działają
    autoloady: GameState, Sfx, ...), a skrypt "extends SceneTree" bez sceny idzie przez --script.

    Test przechodzi, gdy:
      - Godot kończy się kodem 0 przed limitem czasu,
      - w logu jest "TESTY OK" i nie ma żadnej linii "  FAIL ",
      - przed końcem testu w logu nie ma błędów skryptów ani silnika ("SCRIPT ERROR:", "ERROR:").
        Pomijane są tylko błędy atrapy renderera w trybie headless (servers/rendering/dummy)
        i wycieki zgłaszane przy zamykaniu, po "TESTY OK".

    Testy z linią "## @slow" w pliku (duże biomy, wiele ziaren) pomija przełącznik -Quick.
    Linia "## @args look=new" podaje testowi argumenty po "--" (np. nowy wygląd krainy).
    Logi: %TEMP%\AstroFarmer-tests\<test>.log (nadpisywane przy każdym przebiegu).

.EXAMPLE
    ./tests/run_tests.ps1
    Wszystkie testy (ok. 5 min).

.EXAMPLE
    ./tests/run_tests.ps1 -Quick
    Bez długich testów biomów (ok. 2 min).

.EXAMPLE
    ./tests/run_tests.ps1 -Only farm_loop,marsh
    Tylko wybrane (nazwa pliku bez "test_").
#>
[CmdletBinding()]
param(
    # Nazwy testów bez "test_", np. -Only marsh,forest. Puste = wszystkie.
    [string[]]$Only = @(),
    # Bez testów oznaczonych "## @slow".
    [switch]$Quick,
    # Limit czasu na jeden test (s).
    [int]$Timeout = 600,
    # Najpierw import zasobów (po dodaniu modeli, tekstur albo dźwięków poza edytorem).
    [switch]$Import,
    # Ścieżka do Godot *_console.exe (domyślnie zmienna środowiskowa GODOT albo D:\Programy\Godot).
    [string]$Godot = ""
)

$ErrorActionPreference = "Stop"
[Console]::OutputEncoding = [Text.Encoding]::UTF8

$root = Split-Path -Parent $PSScriptRoot
$logDir = Join-Path $env:TEMP "AstroFarmer-tests"
New-Item -ItemType Directory -Force -Path $logDir | Out-Null

# --- Godot -------------------------------------------------------------------

if (-not $Godot) { $Godot = $env:GODOT }
if (-not $Godot) {
    $found = Get-ChildItem "D:\Programy\Godot" -Filter "Godot_v4*_console.exe" -ErrorAction SilentlyContinue |
        Sort-Object Name -Descending | Select-Object -First 1
    if ($found) { $Godot = $found.FullName }
}
if (-not $Godot -or -not (Test-Path $Godot)) {
    Write-Host "Nie znaleziono Godota. Podaj -Godot <ścieżka do *_console.exe> albo ustaw zmienną GODOT." -ForegroundColor Red
    exit 2
}

function Quote([string]$s) { return '"' + $s + '"' }

# --- Lista testów ------------------------------------------------------------

$wanted = @($Only | ForEach-Object { $_ -split "," } | ForEach-Object { $_.Trim() -replace "^test_", "" } | Where-Object { $_ })
$tests = @()
foreach ($file in Get-ChildItem (Join-Path $root "tests") -Filter "test_*.gd" | Sort-Object Name) {
    $name = $file.BaseName
    $short = $name -replace "^test_", ""
    if ($wanted.Count -gt 0 -and $wanted -notcontains $short) { continue }
    $text = Get-Content $file.FullName -Raw -Encoding UTF8
    $slow = $text -match "(?m)^## @slow"
    $extra = if ($text -match "(?m)^## @args (.+?)\s*$") { $Matches[1] } else { "" }
    if ($Quick -and $slow) { continue }
    $scene = Test-Path (Join-Path $root "tests\$name.tscn")
    if (-not $scene -and $text -notmatch "(?m)^extends SceneTree") { continue }
    $tests += [pscustomobject]@{ Name = $name; Short = $short; Scene = $scene; Slow = $slow; Args = $extra }
}
# Szybkie najpierw, żeby pierwsze wyniki były od razu.
$tests = @($tests | Sort-Object Slow, Name)
if ($wanted.Count -gt 0) {
    $missing = @($wanted | Where-Object { $w = $_; -not ($tests | Where-Object { $_.Short -eq $w }) })
    if ($missing.Count -gt 0) {
        Write-Host ("Nie ma takich testów: " + ($missing -join ", ")) -ForegroundColor Red
        exit 2
    }
}
if ($tests.Count -eq 0) {
    Write-Host "Brak testów do uruchomienia." -ForegroundColor Yellow
    exit 2
}

# --- Uruchamianie ------------------------------------------------------------

function Invoke-Godot([string[]]$GodotArgs, [string]$Log, [int]$Limit) {
    $outFile = "$Log.stdout"
    $errFile = "$Log.stderr"
    $p = Start-Process -FilePath $Godot -ArgumentList ($GodotArgs | ForEach-Object { Quote $_ }) `
        -NoNewWindow -PassThru -RedirectStandardOutput $outFile -RedirectStandardError $errFile
    $null = $p.Handle  # bez tego ExitCode bywa pusty
    $sw = [Diagnostics.Stopwatch]::StartNew()
    $status = "done"
    while (-not $p.WaitForExit(1000)) {
        if ($sw.Elapsed.TotalSeconds -gt $Limit) {
            $status = "timeout"
            break
        }
        # Skrypt testu się nie skompilował: test i tak wisiałby do limitu czasu.
        if ((Test-Path $Log) -and (Select-String -Path $Log -Pattern "Parse Error|Failed to load script" -Quiet)) {
            Start-Sleep -Milliseconds 500
            $status = "parse"
            break
        }
    }
    if ($status -ne "done") {
        Stop-Process -Id $p.Id -Force -ErrorAction SilentlyContinue
        $p.WaitForExit(5000) | Out-Null
    }
    $sw.Stop()
    Remove-Item $outFile, $errFile -ErrorAction SilentlyContinue
    $code = if ($status -eq "done") { $p.ExitCode } else { -1 }
    return [pscustomobject]@{ Status = $status; Code = $code; Seconds = $sw.Elapsed.TotalSeconds }
}

function Read-Result([string]$Log) {
    $lines = @()
    if (Test-Path $Log) { $lines = @(Get-Content $Log -Encoding UTF8) }
    $ok = @($lines | Where-Object { $_ -like "  ok *" }).Count
    $fails = @($lines | Where-Object { $_ -like "  FAIL *" })
    $end = -1
    for ($i = $lines.Count - 1; $i -ge 0; $i--) {
        if ($lines[$i] -match "^TESTY") { $end = $i; break }
    }
    $passed = ($end -ge 0) -and ($lines[$end] -eq "TESTY OK")
    $limit = if ($end -ge 0) { $end } else { $lines.Count }
    $errors = @()
    for ($i = 0; $i -lt $limit; $i++) {
        $line = $lines[$i]
        if ($line -notmatch "^(SCRIPT ERROR|ERROR): ") { continue }
        if ($line -match "leaked at exit|still in use at exit") { continue }
        $context = @()
        for ($j = $i + 1; $j -lt [Math]::Min($i + 6, $lines.Count); $j++) {
            if ($lines[$j] -notmatch "^\s") { break }
            $context += $lines[$j].Trim()
        }
        if (($context -join " ") -match "servers/rendering/dummy") { continue }
        $where = @($context | Where-Object { $_ -match "^\[0\]" -or $_ -match "^at: " }) | Select-Object -First 2
        $errors += ($line + "  " + ($where -join "  "))
    }
    return [pscustomobject]@{ Ok = $ok; Fails = $fails; Passed = $passed; Errors = $errors; Lines = $lines.Count }
}

if ($Import) {
    Write-Host "Import zasobów..." -ForegroundColor DarkGray
    $imp = Invoke-Godot @("--headless", "--log-file", (Join-Path $logDir "_import.log"), "--path", $root, "--import") (Join-Path $logDir "_import.log") 900
    if ($imp.Status -ne "done" -or $imp.Code -ne 0) {
        Write-Host "Import się nie udał (log: $logDir\_import.log)." -ForegroundColor Red
        exit 1
    }
}

$mode = if ($Quick) { " (bez @slow)" } else { "" }
Write-Host ""
Write-Host ("AstroFarmer: {0} testów{1}" -f $tests.Count, $mode) -ForegroundColor Cyan
$started = [Diagnostics.Stopwatch]::StartNew()
# W prawdziwej konsoli linia "..  test" zamienia się w wynik; przy przekierowanym wyjściu tylko wynik.
$interactive = -not [Console]::IsOutputRedirected
$results = @()
foreach ($t in $tests) {
    $log = Join-Path $logDir "$($t.Name).log"
    Remove-Item $log -ErrorAction SilentlyContinue
    $label = $t.Short.PadRight(16)
    if ($interactive) { Write-Host ("  ..    {0}" -f $label) -NoNewline -ForegroundColor DarkGray }
    $godotArgs = @("--headless", "--log-file", $log, "--path", $root)
    if ($t.Scene) { $godotArgs += "res://tests/$($t.Name).tscn" } else { $godotArgs += @("--script", "res://tests/$($t.Name).gd") }
    if ($t.Args) { $godotArgs += @("--") + ($t.Args -split " ") }
    $run = Invoke-Godot $godotArgs $log $Timeout
    $r = Read-Result $log

    $why = @()
    if ($run.Status -eq "timeout") { $why += "przekroczony limit $Timeout s" }
    elseif ($run.Status -eq "parse") { $why += "błąd kompilacji skryptu" }
    elseif ($run.Code -ne 0) { $why += "kod wyjścia $($run.Code)" }
    if ($r.Fails.Count -gt 0) { $why += "$($r.Fails.Count) nieudanych sprawdzeń" }
    if (-not $r.Passed -and $r.Fails.Count -eq 0) { $why += "brak 'TESTY OK' (test się nie skończył?)" }
    if ($r.Errors.Count -gt 0) { $why += "$($r.Errors.Count) błędów w logu" }
    $passed = $why.Count -eq 0

    $checks = if ($r.Fails.Count -gt 0) { "{0}/{1}" -f $r.Ok, ($r.Ok + $r.Fails.Count) } else { "$($r.Ok)" }
    Write-Host ("{0}  {1}  {2} {3,8} spr. {4,6:N1} s" -f $(if ($interactive) { "`r" } else { "" }), ($(if ($passed) { "OK  " } else { "FAIL" })), $label, $checks, $run.Seconds) `
        -ForegroundColor $(if ($passed) { "Green" } else { "Red" })
    if (-not $passed) {
        Write-Host ("        " + ($why -join "; ")) -ForegroundColor Yellow
        foreach ($f in $r.Fails | Select-Object -First 8) { Write-Host ("      " + $f.Trim()) -ForegroundColor Red }
        foreach ($e in $r.Errors | Select-Object -First 5) { Write-Host ("      " + $e) -ForegroundColor DarkYellow }
        Write-Host ("        log: " + $log) -ForegroundColor DarkGray
    }
    $results += [pscustomobject]@{ Name = $t.Short; Passed = $passed; Ok = $r.Ok; Fails = $r.Fails.Count; Seconds = $run.Seconds }
}
$started.Stop()

$good = @($results | Where-Object { $_.Passed }).Count
$total = ($results | Measure-Object -Property Ok -Sum).Sum
$time = $started.Elapsed
Write-Host ""
$color = if ($good -eq $results.Count) { "Green" } else { "Red" }
Write-Host ("Wynik: {0}/{1} testów OK, {2} sprawdzeń, {3}:{4:00} min. Logi: {5}" -f `
    $good, $results.Count, $total, [int][Math]::Floor($time.TotalMinutes), $time.Seconds, $logDir) -ForegroundColor $color
$bad = @($results | Where-Object { -not $_.Passed } | ForEach-Object { $_.Name })
if ($bad.Count -gt 0) {
    Write-Host ("Nieudane: " + ($bad -join ", ")) -ForegroundColor Red
    exit 1
}
exit 0
