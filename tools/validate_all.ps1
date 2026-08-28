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

function Resolve-Vlc {
    if ($env:VLC_EXE -and (Test-Path $env:VLC_EXE)) {
        return $env:VLC_EXE
    }
    $cmd = Get-Command vlc -ErrorAction SilentlyContinue
    if ($cmd) {
        return $cmd.Source
    }
    return $null
}

function Resolve-IsoTool {
    if ($env:ISO_TOOL -and (Test-Path $env:ISO_TOOL)) {
        return $env:ISO_TOOL
    }
    foreach ($name in @("oscdimg", "mkisofs", "genisoimage")) {
        $cmd = Get-Command $name -ErrorAction SilentlyContinue
        if ($cmd) {
            return $cmd.Source
        }
    }
    return $null
}

function Get-MpegDurationSec {
    param([Parameter(Mandatory = $true)][string]$Path)
    $bytes = [IO.File]::ReadAllBytes($Path)
    $last = [uint32]0
    for ($i = 0; ($i + 65) -le $bytes.Length; $i += 2048) {
        if ($bytes[$i + 38] -eq 0 -and $bytes[$i + 39] -eq 0 -and $bytes[$i + 40] -eq 1 -and $bytes[$i + 41] -eq 0xBF) {
            $last = ([uint32]$bytes[$i + 61] -shl 24) -bor ([uint32]$bytes[$i + 62] -shl 16) -bor ([uint32]$bytes[$i + 63] -shl 8) -bor [uint32]$bytes[$i + 64]
        }
    }
    if ($last -eq 0) {
        return [math]::Max($bytes.Length / 2048.0 / 30.0, 0)
    }
    return $last / 90000.0
}

function Resolve-Ffmpeg {
    if ($env:FFMPEG_EXE -and (Test-Path $env:FFMPEG_EXE)) {
        return $env:FFMPEG_EXE
    }
    $cmd = Get-Command ffmpeg -ErrorAction SilentlyContinue
    if ($cmd) {
        return $cmd.Source
    }
    return $null
}

$TestProject = if ($env:TEST_PROJECT) { $env:TEST_PROJECT } else { Split-Path $PSScriptRoot -Parent }
$BlaziumExe = Resolve-BlaziumExe
if (-not $BlaziumExe) {
    Write-Error "Blazium editor binary not found. Set BLAZIUM_EXE to the editor tests console executable."
}

Write-Host "=== Interactive DVD Module Validation Gate ===" -ForegroundColor Cyan
Write-Host "Editor:  $BlaziumExe" -ForegroundColor DarkGray
Write-Host "Project: $TestProject" -ForegroundColor DarkGray

Write-Host "[1/5] C++ unit tests..." -ForegroundColor Yellow
$doctestCwd = Join-Path $env:TEMP "blazium_module_doctest"
New-Item -ItemType Directory -Force -Path $doctestCwd | Out-Null
$cppExit = Invoke-Logged $BlaziumExe @("--headless", "--test", "--test-case=*[InterDVD]*") $doctestCwd
if ($cppExit -ne 0) {
    Write-Error "InterDVD C++ tests failed with exit code $cppExit"
}

Write-Host "[2/5] Autowork GDScript suite..." -ForegroundColor Yellow
$awExit = Invoke-Logged $BlaziumExe @("--headless", "--path", $TestProject, "--script", "res://run_tests.gd")
if ($awExit -ne 0) {
    Write-Error "Autowork GDScript suite failed with exit code $awExit"
}

$tmpDir = Join-Path $TestProject "tmp"
$exportDir = Join-Path $TestProject "export"
New-Item -ItemType Directory -Force -Path $tmpDir, $exportDir | Out-Null

Write-Host "[3/5] Write starter InterDVDProject..." -ForegroundColor Yellow
$writeExit = Invoke-Logged $BlaziumExe @("--headless", "--path", $TestProject, "--script", "res://tools/write_starter_project.gd")
if ($writeExit -ne 0) {
    Write-Error "write_starter_project.gd failed with exit code $writeExit"
}

Write-Host "[4/5] Author VIDEO_TS folder and Zip..." -ForegroundColor Yellow
$disc = Join-Path $exportDir "disc"
$env:INTER_DVD_EXPORT_DIR = $disc
$folderExit = Invoke-Logged $BlaziumExe @("--headless", "--path", $TestProject, "--script", "res://tools/export_disc.gd")
if ($folderExit -ne 0) {
    Write-Error "Interactive DVD folder export failed with exit code $folderExit"
}

$videoTs = Join-Path $disc "VIDEO_TS"
foreach ($name in @("VIDEO_TS.IFO", "VIDEO_TS.BUP", "VTS_01_0.IFO", "VTS_01_0.BUP")) {
    $path = Join-Path $videoTs $name
    if (-not (Test-Path $path)) {
        Write-Error "Missing $path"
    }
}
if (-not (Test-Path (Join-Path $exportDir "disc\AUDIO_TS"))) {
    Write-Error "Missing AUDIO_TS"
}

$ifoBytes = [IO.File]::ReadAllBytes((Join-Path $videoTs "VIDEO_TS.IFO"))
$id = [Text.Encoding]::ASCII.GetString($ifoBytes[0..11])
if ($id -ne "DVDVIDEO-VMG") {
    Write-Error "VIDEO_TS.IFO identifier is '$id', expected DVDVIDEO-VMG"
}

$menuPgc = 3 * 2048 + 32
$menuCellPb = ([int]$ifoBytes[$menuPgc + 0xE8] -shl 8) -bor [int]$ifoBytes[$menuPgc + 0xE9]
if ($ifoBytes[$menuPgc + 0x9D] -ne 1) {
    Write-Error "VMGM menu NextPGC must loop to PGC 1."
}
if ($menuCellPb -gt 0 -and $ifoBytes[$menuPgc + $menuCellPb + 2] -eq 0xFF) {
    Write-Error "VMGM menu still_time is infinite; VLC freezes after the menu plays a few times."
}
$fpOff = ([int]$ifoBytes[0x84] -shl 24) -bor ([int]$ifoBytes[0x85] -shl 16) -bor ([int]$ifoBytes[0x86] -shl 8) -bor [int]$ifoBytes[0x87]
if ($ifoBytes[$fpOff + 0xF4] -ne 0x30 -or $ifoBytes[$fpOff + 0xF5] -ne 0x06 -or $ifoBytes[$fpOff + 0xF9] -ne 0x42) {
    Write-Error "First Play should JumpSS to the title menu so VLC can show the PLAY button."
}

$menuVob = Join-Path $videoTs "VIDEO_TS.VOB"
if (-not (Test-Path $menuVob)) {
    Write-Error "Missing $menuVob"
}
$nav = [IO.File]::ReadAllBytes($menuVob)
if ($nav.Length -lt 210 -or $nav[142] -ne 1 -or $nav[158] -lt 1) {
    Write-Error "VIDEO_TS.VOB is missing a PCI highlight button (HLI). Interactive DVD buttons were not authored."
}
if ($nav[197] -ne 0x30 -or $nav[198] -ne 0x02 -or $nav[202] -ne 1) {
    Write-Error "PLAY button command is not hardware JumpTT title 1 (30 02 .. 01)."
}
$laterSameHli = $false
for ($off = 2048; ($off + 142) -lt $nav.Length; $off += 2048) {
    if ($nav[$off + 38] -eq 0 -and $nav[$off + 39] -eq 0 -and $nav[$off + 40] -eq 1 -and $nav[$off + 41] -eq 0xBF -and $nav[$off + 142] -eq 2) {
        $laterSameHli = $true
        break
    }
}
if (-not $laterSameHli) {
    Write-Error "A later VIDEO_TS.VOB NAV should reuse HLI (hli_ss=2) so VLC does not reallocate buttons every VOBU."
}
if ($nav.Length -le 2048) {
    Write-Error "VIDEO_TS.VOB is still a 1-sector dummy; the menu scene was not baked."
}
if ($ifoBytes[2049] -lt 2) {
    Write-Error "VIDEO_TS.IFO TT_SRPT title count is $($ifoBytes[2049]); expected two titles (scroll scene + scene 2)."
}
$titleVob = Join-Path $videoTs "VTS_01_1.VOB"
if (-not (Test-Path $titleVob)) {
    Write-Error "Missing $titleVob"
}
$titleNav = [IO.File]::ReadAllBytes($titleVob)
if ($titleNav.Length -lt 210 -or $titleNav[158] -lt 1 -or $titleNav[202] -ne 2) {
    Write-Error "VTS_01_1.VOB is missing the NEXT SCENE highlight button (title 2)."
}
if ($titleNav[197] -ne 0x30 -or $titleNav[198] -ne 0x03) {
    Write-Error "NEXT SCENE JUMP_TITLE from a title must be JumpVTS_TT (30 03)."
}
$foundMenuTitle = $false
for ($off = 2048; ($off + 220) -lt $titleNav.Length; $off += 2048) {
    if ($titleNav[$off + 38] -ne 0 -or $titleNav[$off + 39] -ne 0 -or $titleNav[$off + 40] -ne 1 -or $titleNav[$off + 41] -ne 0xBF) {
        continue
    }
    if ($titleNav[$off + 158] -lt 2) {
        continue
    }
    if ($titleNav[$off + 197] -ne 0x30 -or $titleNav[$off + 198] -ne 0x03 -or $titleNav[$off + 202] -ne 3) {
        Write-Error "Scene Two MENU must JumpVTS_TT to title 3."
    }
    if ($titleNav[$off + 215] -ne 0x30 -or $titleNav[$off + 216] -ne 0x03 -or $titleNav[$off + 220] -ne 1) {
        Write-Error "Scene Two REPLAY must JumpVTS_TT to title 1."
    }
    $foundMenuTitle = $true
    break
}
if (-not $foundMenuTitle) {
    Write-Error "VTS_01_1.VOB is missing the Scene Two MENU/REPLAY highlights."
}
if ($titleNav.Length -le 4096) {
    Write-Error "VTS_01_1.VOB is still a dummy; scene bake did not mux title MPEG."
}

$vtsBytes = [IO.File]::ReadAllBytes((Join-Path $videoTs "VTS_01_0.IFO"))
$pgcit = 4096
$pgcRel = ([int]$vtsBytes[$pgcit + 12] -shl 24) -bor ([int]$vtsBytes[$pgcit + 13] -shl 16) -bor ([int]$vtsBytes[$pgcit + 14] -shl 8) -bor [int]$vtsBytes[$pgcit + 15]
$pgcOff = $pgcit + $pgcRel
$cellPb = ([int]$vtsBytes[$pgcOff + 0xE8] -shl 8) -bor [int]$vtsBytes[$pgcOff + 0xE9]
$cmdTbl = ([int]$vtsBytes[$pgcOff + 0xE4] -shl 8) -bor [int]$vtsBytes[$pgcOff + 0xE5]
if ($vtsBytes[$pgcOff + 0x9D] -ne 1) {
    Write-Error "Title 1 NextPGC must loop to PGC 1; a post LinkPGCN hangs VLC at cell end."
}
if ($cmdTbl -gt 0 -and $vtsBytes[$pgcOff + $cmdTbl + 3] -ne 0) {
    Write-Error "Title 1 must not have a post command; loop with NextPGC only."
}
if ($cellPb -gt 0 -and ($pgcOff + $cellPb + 2) -lt $vtsBytes.Length -and $vtsBytes[$pgcOff + $cellPb + 2] -eq 0xFF) {
    Write-Error "Title 1 still_time is infinite; VLC freezes after a few scene hops."
}
if ($vtsBytes[$pgcOff + 6] -eq 2) {
    Write-Error "VTS PGC playback time is still 00:00:02; expected the 8s scene duration."
}
if ($vtsBytes[$pgcOff + 6] -ne 0x08) {
    Write-Error ("VTS PGC seconds BCD is 0x{0:X2}; expected 0x08 for the 8s scroll scene." -f $vtsBytes[$pgcOff + 6])
}

$cacheDir = Join-Path $TestProject ".inter_dvd_cache"
$cacheMpgs = @(Get-ChildItem -Path $cacheDir -Filter "*.mpg" -ErrorAction SilentlyContinue)
if ($cacheMpgs.Count -lt 3) {
    Write-Error "Expected at least 3 baked MPEG cells under .inter_dvd_cache; found $($cacheMpgs.Count)."
}
$hadPlayableCell = $cacheMpgs.Count -ge 3
$longest = 0.0
foreach ($mpg in $cacheMpgs) {
    if ($mpg.Length -le 2048) {
        Write-Error "Bake cache $($mpg.Name) is a dummy sector, not a complete MPEG."
    }
    $dur = Get-MpegDurationSec $mpg.FullName
    if ($dur -gt $longest) {
        $longest = $dur
    }
}
if ($longest -lt 7.75) {
    Write-Error ("Longest baked MPEG is {0:N2}s; expected the 8s scroll scene to be at least 7.75s." -f $longest)
}

$zip = Join-Path $exportDir "inter_dvd_module_tests.zip"
if (Test-Path $zip) {
    Remove-Item -Force $zip
}
Add-Type -AssemblyName System.IO.Compression.FileSystem
[System.IO.Compression.ZipFile]::CreateFromDirectory($disc, $zip)
$archive = [System.IO.Compression.ZipFile]::OpenRead($zip)
try {
    $names = $archive.Entries | ForEach-Object { $_.FullName -replace '\\','/' }
    if (($names | Where-Object { $_ -match 'VIDEO_TS/VIDEO_TS\.IFO$' }).Count -eq 0) {
        Write-Error ("ZIP is missing VIDEO_TS/VIDEO_TS.IFO. Entries: " + ($names -join ", "))
    }
} finally {
    $archive.Dispose()
}

$isoTool = Resolve-IsoTool
if ($isoTool) {
    Write-Host "Optional ISO export via $isoTool..." -ForegroundColor Yellow
    $iso = Join-Path $exportDir "inter_dvd_module_tests.iso"
    $isoName = [IO.Path]::GetFileName($isoTool).ToLowerInvariant()
    $isoArgs = @()
    if ($isoName -match "mkisofs|genisoimage") {
        $isoArgs = @("-dvd-video", "-V", "INTERDVDTESTS", "-o", $iso, $disc)
    } else {
        $isoArgs = @("-u2", "-lINTERDVDTESTS", $disc, $iso)
    }
    $isoExit = Invoke-Logged $isoTool $isoArgs
    if ($isoExit -ne 0) {
        Write-Error "ISO tool failed with exit code $isoExit"
    }
    if (-not (Test-Path $iso) -or ((Get-Item $iso).Length -lt 1024)) {
        Write-Error "ISO export did not write a disc image."
    }
} else {
    Write-Warning "ISO_TOOL not set and oscdimg/mkisofs not on PATH; skip ISO export."
}

Write-Host "[5/5] VLC menu + PLAY activate..." -ForegroundColor Yellow
$vlc = Resolve-Vlc
if (-not $vlc) {
    Write-Warning "VLC not found; skip playback. Set VLC_EXE to enable."
} elseif (-not $hadPlayableCell) {
    Write-Warning "dummy VOB; install ffmpeg for playable VLC check. Disc structure already asserted."
} else {
    $uri = "dvd:///$($disc.Replace('\','/'))"
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = $vlc
    $psi.Arguments = "--intf rc --rc-fake-tty --quiet --play-and-exit --vout dummy --run-time=50 `"$uri`""
    $psi.UseShellExecute = $false
    $psi.RedirectStandardInput = $true
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $psi.CreateNoWindow = $true
    $proc = New-Object System.Diagnostics.Process
    $proc.StartInfo = $psi
    [void]$proc.Start()
    Start-Sleep -Seconds 2
    if ($proc.HasExited -and $proc.ExitCode -ne 0) {
        Write-Error "VLC failed to open the authored disc (exit $($proc.ExitCode)). This is a module/authoring bug when ffmpeg produced a cell."
    }
    if (-not $proc.HasExited) {
        Start-Sleep -Seconds 10
        for ($hop = 0; $hop -lt 6; $hop++) {
            try {
                if ($hop -eq 2) {
                    $proc.StandardInput.WriteLine("dvdkey right")
                    $proc.StandardInput.WriteLine("key right")
                }
                $proc.StandardInput.WriteLine("dvdkey activate")
                $proc.StandardInput.WriteLine("key activate")
                $proc.StandardInput.Flush()
            } catch {
            }
            Start-Sleep -Seconds 10
            if ($proc.HasExited) {
                break
            }
        }
        if (-not $proc.WaitForExit(8000)) {
            try { $proc.Kill() } catch { }
        }
    }
    $errText = ""
    try { $errText = $proc.StandardError.ReadToEnd() } catch { }
    if ($errText -match "invalid command") {
        Write-Error "VLC reported an invalid DVD command while hopping pages."
    }
    if ($proc.ExitCode -ne 0 -and $proc.ExitCode -ne $null -and -not $proc.HasExited) {
        Write-Error "VLC hop soak ended unexpectedly (exit $($proc.ExitCode))."
    }
}

Write-Host "Validation gate passed." -ForegroundColor Green
