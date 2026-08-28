$ErrorActionPreference = "Stop"

function Invoke-Logged {
    param(
        [Parameter(Mandatory = $true)][string]$File,
        [string[]]$Arguments = @(),
        [string]$WorkDir = ""
    )
    $prev = $ErrorActionPreference
    $ErrorActionPreference = "SilentlyContinue"
    try {
        if ($WorkDir) {
            Push-Location $WorkDir
        }
        try {
            & $File @Arguments 2>&1 | ForEach-Object { Write-Host "$_" }
            return $LASTEXITCODE
        } finally {
            if ($WorkDir) {
                Pop-Location
            }
        }
    } finally {
        $ErrorActionPreference = $prev
    }
}

function Resolve-BlaziumExe {
    if ($env:BLAZIUM_EXE -and (Test-Path $env:BLAZIUM_EXE)) {
        return $env:BLAZIUM_EXE
    }
    $cmd = Get-Command blazium -ErrorAction SilentlyContinue
    if ($cmd) {
        return $cmd.Source
    }
    return $null
}

function Resolve-Template {
    if ($env:BLAZIUM_TEMPLATE -and (Test-Path $env:BLAZIUM_TEMPLATE)) {
        return $env:BLAZIUM_TEMPLATE
    }
    return $null
}

function Set-ExportTemplate {
    param(
        [Parameter(Mandatory = $true)][string]$PresetsPath,
        [Parameter(Mandatory = $true)][string]$TemplatePath
    )
    $unix = $TemplatePath.Replace("\", "/")
    $text = [IO.File]::ReadAllText($PresetsPath)
    $text = $text -replace 'custom_template/debug=""', ("custom_template/debug=`"{0}`"" -f $unix)
    $text = $text -replace 'custom_template/release=""', ("custom_template/release=`"{0}`"" -f $unix)
    [IO.File]::WriteAllText($PresetsPath, $text)
}

$TestProject = if ($env:TEST_PROJECT) { $env:TEST_PROJECT } else { Split-Path $PSScriptRoot -Parent }
$BlaziumExe = Resolve-BlaziumExe
if (-not $BlaziumExe) {
    Write-Error "Blazium editor binary not found. Set BLAZIUM_EXE to the editor tests console executable."
}

Write-Host "=== Device Autorun Module Validation Gate ===" -ForegroundColor Cyan
Write-Host "Editor:  $BlaziumExe" -ForegroundColor DarkGray
Write-Host "Project: $TestProject" -ForegroundColor DarkGray

Write-Host "[1/5] C++ unit tests..." -ForegroundColor Yellow
$doctestCwd = Join-Path $env:TEMP "blazium_module_doctest"
New-Item -ItemType Directory -Force -Path $doctestCwd | Out-Null
$cppExit = Invoke-Logged $BlaziumExe @("--headless", "--test", "--test-case=*[DeviceAutorun]*") $doctestCwd
if ($cppExit -ne 0) {
    Write-Error "DeviceAutorun C++ tests failed with exit code $cppExit"
}

Write-Host "[2/5] Autowork GDScript suite..." -ForegroundColor Yellow
$awExit = Invoke-Logged $BlaziumExe @("--headless", "--path", $TestProject, "--script", "res://run_tests.gd")
if ($awExit -ne 0) {
    Write-Error "Autowork GDScript suite failed with exit code $awExit"
}

$template = Resolve-Template
if (-not $template) {
    Write-Error "Windows Desktop template not found. Set BLAZIUM_TEMPLATE to the standard template_release executable."
}

Write-Host "[3/5] CLI export Windows Desktop exe..." -ForegroundColor Yellow
$exportDir = Join-Path $TestProject "export"
New-Item -ItemType Directory -Force -Path $exportDir | Out-Null
$exe = Join-Path $exportDir "device_autorun_module_tests.exe"
$zip = Join-Path $exportDir "device_autorun_module_tests.zip"
if (Test-Path $exe) { Remove-Item -Force $exe }
if (Test-Path $zip) { Remove-Item -Force $zip }
$inf = Join-Path $exportDir "autorun.inf"
$note = Join-Path $exportDir "START.txt"
if (Test-Path $inf) { Remove-Item -Force $inf }
if (Test-Path $note) { Remove-Item -Force $note }

$presets = Join-Path $TestProject "export_presets.cfg"
$backup = Join-Path $TestProject "export_presets.cfg.gatebak"
Copy-Item -Force $presets $backup
try {
    Set-ExportTemplate -PresetsPath $presets -TemplatePath $template
    $expExit = Invoke-Logged $BlaziumExe @("--headless", "--path", $TestProject, "--export-release", "Windows Desktop", $exe)
    if ($expExit -ne 0) {
        Write-Error "Desktop export failed with exit code $expExit"
    }
    if (-not (Test-Path $inf)) {
        Write-Error "autorun.inf was not written beside the exported exe"
    }
    $infText = Get-Content -Raw $inf
    foreach ($needle in @(
        "[autorun]",
        "open=device_autorun_module_tests.exe",
        "label=Autorun Module Tests",
        "icon=device_autorun_module_tests.exe,0",
        "action=Start Autorun Tests",
        "shell=play",
        "shell\play\command=device_autorun_module_tests.exe"
    )) {
        if ($infText -notlike "*$needle*") {
            Write-Error "autorun.inf is missing '$needle':`n$infText"
        }
    }
    if (-not (Test-Path $note)) {
        Write-Error "START.txt was not written"
    }
    if ((Get-Content -Raw $note) -notmatch "Windows 7") {
        Write-Error "START.txt does not contain the USB note"
    }

    Write-Host "[4/5] CLI export ZIP and assert autorun.inf at root..." -ForegroundColor Yellow
    $zipExit = Invoke-Logged $BlaziumExe @("--headless", "--path", $TestProject, "--export-release", "Windows Desktop Zip", $zip)
    if ($zipExit -ne 0) {
        Write-Error "ZIP export failed with exit code $zipExit"
    }
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $archive = [System.IO.Compression.ZipFile]::OpenRead($zip)
    try {
        $names = $archive.Entries | ForEach-Object { $_.FullName }
        if ($names -notcontains "autorun.inf") {
            Write-Error ("ZIP is missing autorun.inf at archive root. Entries: " + ($names -join ", "))
        }
        if ($names -notcontains "START.txt") {
            Write-Error ("ZIP is missing START.txt at archive root. Entries: " + ($names -join ", "))
        }
    } finally {
        $archive.Dispose()
    }

    Write-Host "[5/5] CLI export with autorun/enable=false writes no autorun.inf..." -ForegroundColor Yellow
    $disabledDir = Join-Path $exportDir "no_autorun"
    if (Test-Path $disabledDir) {
        Remove-Item -Recurse -Force $disabledDir
    }
    New-Item -ItemType Directory -Force -Path $disabledDir | Out-Null
    $disabledExe = Join-Path $disabledDir "device_autorun_module_tests.exe"
    $disabledExit = Invoke-Logged $BlaziumExe @("--headless", "--path", $TestProject, "--export-release", "Windows Desktop No Autorun", $disabledExe)
    if ($disabledExit -ne 0) {
        Write-Error "No-autorun Desktop export failed with exit code $disabledExit"
    }
    if (-not (Test-Path $disabledExe)) {
        Write-Error "No-autorun export did not create $disabledExe"
    }
    if (Test-Path (Join-Path $disabledDir "autorun.inf")) {
        Write-Error "autorun/enable=false must not write autorun.inf"
    }
    if (Test-Path (Join-Path $disabledDir "START.txt")) {
        Write-Error "autorun/write_usb_note=false must not write START.txt"
    }
} finally {
    Move-Item -Force $backup $presets
}

Write-Host "Validation gate passed." -ForegroundColor Green
