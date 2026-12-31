param(
    [Parameter(Mandatory = $true)][string]$Installation,
    [Parameter(Mandatory = $true)][string]$Build,
    [Parameter(Mandatory = $true)][string]$Game,
    [Parameter(Mandatory = $true)][string]$Run,
    [Parameter(Mandatory = $true)][string]$StartingHome,
    [Parameter(Mandatory = $true)][string]$Settings,
    [ValidateSet('default', 'balanced', 'quality')][string]$GraphicsProfile = 'default',
    [string]$ReplayRoute,
    [string]$RecordedFov,
    [int]$ReplayFrames,
    [int]$RecenterFrame,
    [ValidateRange(0, 12)][double]$LoadingPanelDistance,
    [ValidateRange(0, 1)][int]$DepthAliasReuse = 0,
    [switch]$DiagnosticLog,
    [switch]$FrameTrace,
    [switch]$FixedNight,
    [switch]$SchoolLighting,
    [switch]$Release031,
    [switch]$NoShaderDepth,
    [ValidateSet('2','4','8')][string]$TrialMsaa = '8',
    [ValidateSet("control","early")][string]$FullOutputTrial,
    [switch]$TraceSignals,
    [ValidatePattern('^\d+(,\d+)*$')][string]$CaptureFrames
)

$ErrorActionPreference = 'Stop'
if (Get-Process -Name shadps4 -ErrorAction SilentlyContinue) {
    throw 'Close the running game before starting the replay harness.'
}
if ($ReplayRoute -and $ReplayFrames -le 0) { throw 'The replay needs its expected frame count.' }
if ($RecenterFrame -lt 0 -or $RecenterFrame -gt $ReplayFrames) {
    throw 'The recenter frame must be inside a replay route.'
}
if ($CaptureFrames -and -not $ReplayRoute) { throw 'Image capture requires a desktop replay.' }
if ($DiagnosticLog -and -not $ReplayRoute) {
    throw 'Startup diagnostic logging requires a desktop replay.'
}
if ($LoadingPanelDistance -and ($ReplayRoute -or $LoadingPanelDistance -lt 1)) {
    throw 'The headset preview requires a panel distance of 1 to 12 meters.'
}
$originalUser = Join-Path $Installation 'pc-vr\user'
$buildOutput = Join-Path $Build 'build\win-x64'
$emulator = Join-Path $buildOutput 'shadPS4.exe'
$manifestFile = Join-Path $buildOutput 'build-info.json'
$manifest = Get-Content -LiteralPath $manifestFile -Raw | ConvertFrom-Json
$revision = & git -C $Build rev-parse HEAD
if ($LASTEXITCODE -ne 0 -or $manifest.source_sha -ne $revision -or
    (Get-FileHash -LiteralPath $emulator -Algorithm SHA256).Hash -ne $manifest.exe_sha256) {
    throw 'The executable must match the Windows build checkout and its manifest.'
}
if ($Release031) {
    if (!$SchoolLighting -or !$ReplayRoute) { throw 'Release comparison requires a school replay.' }
    $control = Join-Path (Split-Path $Build) 'school-release-031'
    $emulator = Join-Path $control 'shadps4.exe'
    $manifestFile = Join-Path $control 'build-info.json'
    $manifest = Get-Content -LiteralPath $manifestFile -Raw | ConvertFrom-Json
    if ($manifest.source_sha -ne 'ce41eb3e8b9aa0a962d429e2cfb2f18d8da87685' -or
        $manifest.exe_sha256 -ne 'd42dc6dc3ed97b2e14bb0462e389673a871d4fa611330e7704df75eeb9dc776c' -or
        (Get-FileHash -LiteralPath $emulator -Algorithm SHA256).Hash -ne $manifest.exe_sha256) {
        throw 'Expected the original v0.3.1 release binary and manifest.'
    }
}
if (-not (Test-Path -LiteralPath $StartingHome -PathType Container)) {
    throw 'The starting save directory is missing.'
}
$runVr = Join-Path $Run 'pc-vr'
$userDir = Join-Path $runVr 'user'
New-Item -ItemType Directory -Path $Run | Out-Null
New-Item -ItemType Directory -Path $userDir | Out-Null
Copy-Item -LiteralPath $emulator, $manifestFile, (Join-Path $PSScriptRoot '..\..\pc-vr\launch.ps1') -Destination $runVr
foreach ($entry in 'config.json', 'keys.json', 'users.json', 'sys_modules', 'fonts',
                   'input_config', 'patches', 'custom_modules', 'custom_configs', 'vr_headset_fov.json') {
    $item = Join-Path $originalUser $entry
    if (Test-Path -LiteralPath $item) {
        Copy-Item -LiteralPath $item -Recurse -Destination $userDir
    }
}
Copy-Item -LiteralPath $StartingHome -Recurse -Destination (Join-Path $userDir 'home')
if (-not $ReplayRoute -and -not $LoadingPanelDistance) {
    Copy-Item -LiteralPath (Join-Path $userDir 'home') -Recurse -Destination (Join-Path $Run 'initial-home')
}
if ($RecordedFov -and (Test-Path -LiteralPath $RecordedFov -PathType Leaf)) {
    Copy-Item -LiteralPath $RecordedFov -Destination (Join-Path $userDir 'vr_headset_fov.json') -Force
}
$config = Join-Path $userDir 'config.json'
$json = Get-Content -LiteralPath $config -Raw | ConvertFrom-Json
$json.General.neo_mode = $GraphicsProfile -eq 'default'
if ($DiagnosticLog) { $json.Log.sync = $true }
[IO.File]::WriteAllText($config, ($json | ConvertTo-Json -Depth 20), [Text.UTF8Encoding]::new($false))

$profile = Join-Path $Run 'settings.txt'
$lines = @(Get-Content -LiteralPath $Settings | Where-Object {
    $_ -notmatch '^\s*(game|graphics|headset|menu|resolution|wait|log_filter|vr_scale|loading_panel_distance|skip_intro)\s*=' -and $_ -notmatch '^\s*env\s*='
})
$logFilter = '*:Warning Core.Vr:Info Config:Info Render.Vulkan:Info Input:Info'
if ($CaptureFrames -or $DiagnosticLog) { $logFilter += ' Lib.Hmd:Info' }
if ($SchoolLighting -or $GraphicsProfile -ne 'default') { $logFilter += ' Core:Info' }
$lines += @("game=$Game", "graphics=$GraphicsProfile", 'menu=0', 'resolution=2160',
            "log_filter=$logFilter",
            'env=SHADPS4_FRAME_STATS=1', 'env=SHADPS4_VR_SCALE=0.75',
            'env=SHADPS4_DERACINE_QUALITY_POOL_RESERVE=0',
            'env=SHADPS4_SHADER_DEPTH_ALIAS=1', "env=SHADPS4_DEPTH_ALIAS_REUSE=$DepthAliasReuse")
$controlledEnv = @('SHADPS4_INPUT_SCRIPT', 'SHADPS4_LIVE_INPUT', 'SHADPS4_REPLAY_VR_ROUTE',
                   'SHADPS4_REPLAY_VR_RECENTER_FRAME',
                   'SHADPS4_RECORD_VR_ROUTE', 'SHADPS4_DBG_EYE_SCAN', 'SHADPS4_DBG_EYE_SCAN_FRAMES',
                   'SHADPS4_FRAME_WAIT_TRACE', 'SHADPS4_OPENXR', 'SHADPS4_FLUSH_DRAWS',
                   'SHADPS4_DBG_CALL_TIMES',
                   'SHADPS4_XR_2D_PANEL_DISTANCE_M', 'SHADPS4_DERACINE_RENDER_SCALE',
                   'SHADPS4_DERACINE_SKIP_OPENING_LOGOS', 'SHADPS4_DERACINE_QUALITY_POOL_RESERVE')
foreach ($variable in $controlledEnv) {
    Remove-Item -LiteralPath "Env:$variable" -ErrorAction SilentlyContinue
}
if ($FullOutputTrial -and !$FixedNight) { throw 'Full output comparison requires the Quality night route.' }
if ($FixedNight) {
    if (!$ReplayRoute -or (!$SchoolLighting -and $GraphicsProfile -ne 'quality')) { throw 'Expected Quality night replay.' }
    $logo = Join-Path (Split-Path $StartingHome) 'pc-vr\user\logo-overlay'
    Copy-Item -LiteralPath $logo -Destination $userDir -Recurse
    $lines = @($lines | Where-Object { $_ -notmatch 'QUALITY_POOL_RESERVE=|^\s*sparse_cache\s*=' })
    if ($FullOutputTrial) {
        $lines += @("vr_scale=1.0", "msaa=8", "early_gpu_submit=$([int]($FullOutputTrial -eq 'early'))")
    }
    # Exercise the actual launcher option in comparisons. Verification is developer-only.
    if ($env:SHADPS4_SPARSE_COPY_CACHE -in @('0', '1')) {
        $lines += "sparse_cache=$env:SHADPS4_SPARSE_COPY_CACHE"
        Remove-Item Env:SHADPS4_SPARSE_COPY_CACHE
    }
    $lines += @('skip_intro=1', 'auto_backup=0', 'enhanced_loading=0', 'desktop_view=stereo',
                'env=SHADPS4_DERACINE_QUALITY_POOL_RESERVE=1024')
}
if ($SchoolLighting) {
    if (!$FixedNight -or !$FullOutputTrial) { throw 'Expected full Quality replay.' }
    $loading = Join-Path (Split-Path $StartingHome) 'pc-vr\user\loading-overlay'
    Copy-Item -LiteralPath $loading -Destination $userDir -Recurse
    $lines = @($lines | Where-Object { $_ -notmatch '^(sharpen|enhanced_loading|msaa|env=SHADPS4_SHADER_DEPTH_ALIAS)=' })
    $lines += @('sharpen=0.2', 'enhanced_loading=1', "msaa=$TrialMsaa",
                "env=SHADPS4_SHADER_DEPTH_ALIAS=$([int](!$NoShaderDepth))")
}
if ($ReplayRoute) {
    $lines += @('headset=0', 'wait=0', "env=SHADPS4_REPLAY_VR_ROUTE=$ReplayRoute")
    if ($RecenterFrame) { $lines += "env=SHADPS4_REPLAY_VR_RECENTER_FRAME=$RecenterFrame" }
    if ($CaptureFrames) {
        $lines += "env=SHADPS4_DBG_EYE_SCAN_FRAMES=$CaptureFrames"
    }
    if ($TraceSignals) {
        $lines += 'env=SHADPS4_FRAME_WAIT_TRACE=2'
    } elseif (-not $CaptureFrames -or $FrameTrace) {
        $lines += 'env=SHADPS4_FRAME_WAIT_TRACE=frames'
    }
} elseif ($LoadingPanelDistance) {
    $meters = $LoadingPanelDistance.ToString([cultureinfo]::InvariantCulture)
    $lines += @('headset=1', "env=SHADPS4_XR_2D_PANEL_DISTANCE_M=$meters")
} else {
    $lines += @('headset=1', "env=SHADPS4_RECORD_VR_ROUTE=$(Join-Path $Run 'vr-route.txt')")
}
$lines | Set-Content -LiteralPath $profile -Encoding UTF8

$launcher = Join-Path $runVr 'launch.ps1'
$powershell = Join-Path $PSHOME 'powershell.exe'
$log = Join-Path $userDir 'log\shad_log.txt'
if (-not $ReplayRoute) {
    if ($LoadingPanelDistance) {
        Write-Host "Previewing the loading panel at $LoadingPanelDistance meters from a copied save."
    } else {
        Write-Host 'Recording from a copy of the starting save.'
    }
    Write-Host 'Close the game window when finished.'
    & $powershell -NoProfile -NonInteractive -ExecutionPolicy Bypass -File $launcher -SettingsFile $profile -NoMenu
    exit $LASTEXITCODE
}

$launchArgs = @{
    FilePath = $powershell
    WorkingDirectory = $runVr
    NoNewWindow = $true
    PassThru = $true
    ArgumentList = '-NoProfile -NonInteractive -ExecutionPolicy Bypass -File "{0}" -SettingsFile "{1}" -NoMenu' -f $launcher, $profile
}
$session = Start-Process @launchArgs
$null = $session.Handle
$deadline = (Get-Date).AddSeconds([math]::Max(180, $ReplayFrames / 15 + 60))
$completePattern = "VR route replay finished before frame $($ReplayFrames + 1)$"
if ($DiagnosticLog) {
    $deadline = (Get-Date).AddSeconds(75)
    if ($ReplayFrames -gt 240) { $completePattern = 'VR frame trace: frame=240 stage=flip ' }
}
$finished = $false
while (-not $session.HasExited -and (Get-Date) -lt $deadline) {
    if (Test-Path -LiteralPath $log) {
        $finished = Select-String -LiteralPath $log -Pattern $completePattern -Quiet
        if (Select-String -LiteralPath $log -Pattern 'Invalid VR route|Could not read VR route|Unhandled Exception' -Quiet) {
            break
        }
        if ($finished) {
            $missingCaptures = @($CaptureFrames -split ',' | Where-Object {
                $_ -and -not (Select-String -LiteralPath $log -Pattern "Replay eye capture finished at frame $($_)$" -Quiet)
            })
            if ($missingCaptures.Count -eq 0) { break }
        }
    }
    Start-Sleep -Seconds 1
}
$trialExe = Join-Path $runVr 'shadPS4.exe'
$gameProcess = Get-Process -Name shadps4 -ErrorAction SilentlyContinue |
    Where-Object Path -eq $trialExe | Select-Object -First 1
if ($gameProcess -and -not $gameProcess.HasExited) {
    $null = $gameProcess.Handle
    if ($gameProcess.CloseMainWindow()) { [void]$gameProcess.WaitForExit(15000) }
    if (-not $gameProcess.HasExited) { throw 'Close the desktop replay window to finish.' }
    if ($gameProcess.ExitCode -ne 0) { throw "The replay emulator exited with $($gameProcess.ExitCode). See $log." }
}
if (-not $finished) {
    if ($session.HasExited -and $session.ExitCode -ne 0) {
        Write-Host "The replay launcher exited with $($session.ExitCode)."
    }
    throw "The replay did not reach its expected end. See $log."
}
Write-Host "Desktop replay completed. Log $log"
