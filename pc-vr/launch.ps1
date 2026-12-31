# Starts Déraciné in the emulator for a VR headset connected to this PC (OpenXR)
# Desktop, or anything else with an OpenXR runtime), and tells what is going on while it runs.
# Started by "Play Deracine VR.bat"; settings are in settings.txt
# main ones can be chosen in a small window before the game starts.
param([string]$SettingsFile = "", [switch]$NoMenu)

# The 64-bit PowerShell of this PC, for a 32-bit one to hand over to; "" where this is it.
# Started from a 32-bit program (a file manager, a game launcher), "powershell" is the 32-bit
# one, and Windows shows that other system folders and another registry than the emulator
# gets, which is a 64-bit program: the Visual C++ runtime looked missing however often it was
# installed (one of its files only exists in 64 bits), and so would the OpenXR runtime.
function Get-NativePowerShell {
    if (-not [Environment]::Is64BitOperatingSystem -or [Environment]::Is64BitProcess) { return "" }
    $native = Join-Path $env:windir "Sysnative\WindowsPowerShell\v1.0\powershell.exe"
    if ([System.IO.File]::Exists($native)) { return $native }
    return ""
}
$nativePowerShell = Get-NativePowerShell
if ($nativePowerShell -ne "") {
    $again = @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", $MyInvocation.MyCommand.Path)
    if ($SettingsFile -ne "") { $again += @("-SettingsFile", $SettingsFile) }
    if ($NoMenu) { $again += "-NoMenu" }
    & $nativePowerShell @again
    exit $LASTEXITCODE
}

$ErrorActionPreference = "Continue"
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$root = Split-Path -Parent $here
Set-Location $here
if ($SettingsFile -eq "") { $SettingsFile = Join-Path $here "settings.txt" }

function Say([string]$text, [string]$color = "Gray") { Write-Host $text -ForegroundColor $color }

# --- settings -------------------------------------------------------------------------------
function Read-Settings {
    $script:settings = [ordered]@{}
    $script:extraEnv = @()
    if (Test-Path $SettingsFile) {
        foreach ($line in Get-Content $SettingsFile) {
            $line = $line.Trim()
            if ($line -eq "" -or $line.StartsWith("#")) { continue }
            $at = $line.IndexOf("=")
            if ($at -lt 1) { continue }
            $key = $line.Substring(0, $at).Trim().ToLower()
            $value = $line.Substring($at + 1).Trim()
            if ($key -eq "env") { $script:extraEnv += $value } else { $script:settings[$key] = $value }
        }
    }
}
function Setting([string]$key, [string]$default = "") {
    if ($settings.Contains($key)) { return $settings[$key] }
    return $default
}
function Test-DeracineTitle([string]$titleId) {
    return $titleId -in @("CUSA11919", "CUSA11747")
}
function Test-VerifiedDeracineBuild([string]$titleId, [string]$version) {
    return $titleId -eq "CUSA11919" -and $version -in @("01.00", "01.01")
}
function Get-RenderProfile([string]$titleId, [string]$version) {
    $profile = Setting "graphics" "default"
    if ((Test-VerifiedDeracineBuild $titleId $version) -and $profile -in @("balanced", "quality", "performance")) {
        return $profile
    }
    return "default"
}
function Get-FrameCap {
    $value = Setting 'fps' '60'
    if ($value -match '^\d{2,3}$' -and [int]$value -in $caps) { return [string][int]$value }
    return '60'
}
function Get-PresetMsaa([string]$profile) {
    if ($profile -eq "performance") { return "2" }
    if ($profile -eq "quality") { return "8" }
    return "4"
}

function Get-MsaaLimit([string]$profile) {
    if ($profile -eq "performance") { return "2" }
    $limit = Setting "msaa" "preset"
    if ($limit -eq "preset") { return Get-PresetMsaa $profile }
    return $limit
}

function Get-PresetOutputScale([string]$profile) {
    if ($profile -eq "quality") { return "1.0" }
    if ($profile -in @("balanced", "performance")) { return "0.75" }
    return ""
}
function Get-PresetSharpening([string]$profile) {
    if ($profile -eq "quality") { return "0.2" }
    return "0.35"
}
function Get-Sharpening([string]$profile) {
    $value = Setting "sharpen" "preset"
    if ($value -eq "preset") { return Get-PresetSharpening $profile }
    if ($value -eq "") { return "0.4" }
    return $value
}
function Set-RenderProfile([string]$profile) {
    if ($profile -eq "default") { return }
    $env:SHADPS4_DERACINE_RENDER_SCALE = if ($profile -in @("balanced", "performance")) { "200" } else { "300" }
    $env:SHADPS4_VR_SCALE = Get-PresetOutputScale $profile
    if (-not $env:SHADPS4_MAPPED_RANGE_CACHE) {
        $env:SHADPS4_MAPPED_RANGE_CACHE = "1"
    }
    if ($profile -eq "quality" -and -not $env:SHADPS4_DEPTH_ALIAS_REUSE) {
        $env:SHADPS4_DEPTH_ALIAS_REUSE = "1"
    }
    if ($profile -eq "quality" -and -not $env:SHADPS4_DERACINE_QUALITY_POOL_RESERVE) {
        $env:SHADPS4_DERACINE_QUALITY_POOL_RESERVE = "1024"
    }
}

function Test-LoadingOverlay([string]$userFolder, [string]$gameFolder) {
    $directory = Join-Path $userFolder "loading-overlay"
    if (-not (Test-Path -LiteralPath $directory -PathType Container)) { return $false }
    foreach ($suffix in @("-mods", "-UPDATE", "-patch")) {
        if (Test-Path -LiteralPath ($gameFolder + $suffix)) { return $false }
    }
    # Match the exact US builds and all five outputs of make-loading-overlay.py.
    $expected = @(
        "09da57be7a851084a124ea786a0aa26b8c1deee4a348ce87a5baf3738ecace48",
        "0b4bf9911765be7b025bea5cc165c2f68db5967121970e03f2ed23ad00edebf8",
        "f65b686fdc82c9fac6877f3d5223a45909db3c2cd32edeefa1baa095fac3d1cc",
        "8f6c29205b21e757e6e422e45a8d2cfc5edadeb138c27353f887248702131adf",
        "204d80da03809f6d3da169089e7b3a3a24593f0ed60ed2802995f12a4704c2ca"
    )
    try {
        $sfo = Join-Path $gameFolder "sce_sys\param.sfo"
        if ((Get-FileHash -LiteralPath $sfo -Algorithm SHA256 -ErrorAction Stop).Hash -notin @(
            "16bec4304a10b892ce16afb6645441b875445ee77e230d3734180bd05dfbd83a",
            "6bba04381eb272a2b1cb8796654fa2226e504527bf1eeef6cd1829e64b233299"
        )) { return $false }
        for ($i = 0; $i -lt $expected.Count; $i++) {
            $name = "gameproject-ps4_{0}_P.pak" -f (994 + $i)
            if (Test-Path -LiteralPath (Join-Path $gameFolder "gameproject\content\paks\$name")) { return $false }
            $pak = Join-Path $directory $name
            if ((Get-FileHash -LiteralPath $pak -Algorithm SHA256 -ErrorAction Stop).Hash -ne $expected[$i]) {
                return $false
            }
        }
        return $true
    } catch { return $false }
}

function Add-LoadingGuide($parent, [int]$x, [int]$y) {
    $link = New-Object System.Windows.Forms.LinkLabel
    $link.Name = "loadingGuide"
    $link.Text = "Setup guide"
    $link.AccessibleDescription = "Open the loading screen setup and restoration guide on GitHub."
    $link.SetBounds($x, $y, 100, 24)
    $link.Add_LinkClicked({
        try {
            Start-Process "https://github.com/mkrupo/DeracinePCVR/blob/main/docs/playing.md#enhanced-loading-screens" -ErrorAction Stop
        } catch {
            [void](Show-Box "The setup guide is also included in docs\playing.md.")
        }
    })
    $parent.Controls.Add($link)
}

function New-LoadingSetupDialog {
    $dialog = New-LauncherDialog "Enhanced loading screens" 502 240
    $dialog.Name = "loadingSetup"
    $dialog.StartPosition = "CenterParent"
    $title = New-Object System.Windows.Forms.Label
    $title.Font = New-Object System.Drawing.Font("Segoe UI Semibold", 13)
    $title.Text = "Set up enhanced loading screens"
    $title.SetBounds(18, 14, 464, 32)
    $dialog.Controls.Add($title)
    Add-OptionText $dialog "Render dates at higher resolution, enlarge the particles and shorten the wait between scenes." 54 464 42
    Add-OptionText $dialog "Setup creates five local files from the selected game. No downloads or additional software are required." 102 464 42
    Add-OptionText $dialog "You can switch back at any time. Your saves stay unchanged." 150 464 26
    Add-LoadingGuide $dialog 18 195
    $choose = New-Object System.Windows.Forms.Button
    $choose.Text = "Set up"
    $choose.SetBounds(258, 188, 128, 34)
    $choose.DialogResult = [System.Windows.Forms.DialogResult]::OK
    $dialog.Controls.Add($choose)
    $cancel = New-Object System.Windows.Forms.Button
    $cancel.Text = "Cancel"
    $cancel.SetBounds(396, 188, 88, 34)
    $cancel.DialogResult = [System.Windows.Forms.DialogResult]::Cancel
    $dialog.Controls.Add($cancel)
    $dialog.CancelButton = $cancel
    $dialog.AcceptButton = $choose
    $dialog.ActiveControl = $cancel
    return $dialog
}

function Confirm-LoadingSetup($owner) {
    $dialog = New-LoadingSetupDialog
    try {
        return $dialog.ShowDialog($owner) -eq [System.Windows.Forms.DialogResult]::OK
    } finally { $dialog.Dispose() }
}

function Install-LoadingOverlay($owner, [string]$folder) {
    if (-not (Confirm-LoadingSetup $owner)) { return $false }
    $tool = Join-Path $root "tools\vr\pcvr-setup.exe"
    if (-not (Test-Path -LiteralPath $tool -PathType Leaf)) {
        [void](Show-Box "The setup tool is missing. Extract the complete Windows release." "OK" "Warning")
        return $false
    }
    $owner.UseWaitCursor = $true
    try {
        $output = & $tool loading $folder (Join-Path $here "user") 2>&1
        if ($LASTEXITCODE -eq 0 -and (Test-LoadingOverlay (Join-Path $here "user") $folder)) {
            return $true
        }
        $detail = ($output | Select-Object -Last 2 | Out-String).Trim()
    } catch {
        $detail = $_.Exception.Message
    } finally { $owner.UseWaitCursor = $false }
    [void](Show-Box ("Loading screen setup failed. The original screens remain available.`n`n" +
                     $detail + "`n`nSee docs\playing.md for setup requirements.") "OK" "Warning")
    return $false
}

function Set-LoadingOverlay([bool]$available) {
    $env:SHADPS4_DERACINE_LOADING = if ($available -and (Setting "enhanced_loading" "1") -eq "1") {
        "1"
    } else { $null }
}

function Test-RecitalOverlay([string]$folder) {
    $user = Join-Path $here "user"
    if (-not (Test-Path -LiteralPath (Join-Path $user "recital-overlay\gameproject-ps4_1000_P.pak") -PathType Leaf)) {
        return $false
    }
    try {
        $tool = Join-Path $root "tools\vr\pcvr-setup.exe"
        if (-not (Test-Path -LiteralPath $tool -PathType Leaf)) { return $false }
        & $tool check-recital $folder $user *> $null
        return $LASTEXITCODE -eq 0
    } catch { return $false }
}

function Install-RecitalOverlay($owner, [string]$folder) {
    $message = "Hide a duplicate character in the final scene?`n`nSetup creates a 61 MB file from your game in pc-vr\user\recital-overlay. Your game and saves stay unchanged. Clear this option to restore the original scene."
    if ((Show-Box $message "YesNo" "Question" "Button2") -ne "Yes") { return $false }
    $owner.UseWaitCursor = $true
    try {
        $tool = Join-Path $root "tools\vr\pcvr-setup.exe"
        if (-not (Test-Path -LiteralPath $tool -PathType Leaf)) { throw "Extract the complete Windows release." }
        $output = & $tool recital $folder (Join-Path $here "user") 2>&1
        if ($LASTEXITCODE -eq 0 -and (Test-RecitalOverlay $folder)) { return $true }
        $detail = ($output | Select-Object -Last 2 | Out-String).Trim()
    } catch {
        $detail = $_.Exception.Message
    } finally { $owner.UseWaitCursor = $false }
    [void](Show-Box "The recital fix could not be prepared. The original scene remains available.`n`n$detail" "OK" "Warning")
    return $false
}

function Set-RecitalOverlay([bool]$supported, [string]$folder) {
    $env:SHADPS4_DERACINE_RECITAL = $null
    if ($supported -and (Setting "recital_fix" "0") -eq "1") {
        if (Test-RecitalOverlay $folder) {
            $env:SHADPS4_DERACINE_RECITAL = "1"
        } else {
            Say "Recital fix unavailable. Using the original scene. Check Options > Game." "Yellow"
        }
    }
}

function Test-LogoOverlay([string]$userFolder) {
    $pak = Join-Path $userFolder "logo-overlay\gameproject-ps4_999_P.pak"
    if (-not (Test-Path -LiteralPath $pak -PathType Leaf)) { return $false }
    try {
        $hash = (Get-FileHash -LiteralPath $pak -Algorithm SHA256 -ErrorAction Stop).Hash
        return $hash -eq "576ee578774c1c27dba2591b443d87761596e58b968b690b607d7927fe542b02"
    } catch { return $false }
}

function Set-GraphicsOverrides {
    $scale = Setting "vr_scale"
    if ($scale -in @("0.75", "1.0")) { $env:SHADPS4_VR_SCALE = $scale }
    $distance = Setting "loading_panel_distance"
    if ($distance -in @("0", "3", "6", "9")) {
        $env:SHADPS4_XR_2D_PANEL_DISTANCE_M = $distance
    } elseif (-not $env:SHADPS4_XR_2D_PANEL_DISTANCE_M) {
        $env:SHADPS4_XR_2D_PANEL_DISTANCE_M = "9"
    }
}
function Set-GameOptimizations([bool]$supported) {
    $env:SHADPS4_XR_MATCH_MIRROR_COLOR = if ($supported -and (Setting "mirror_color" "0") -eq "1") { "1" } else { "0" }
    # Keep explicit developer verification available when the option is absent.
    if (!$supported) {
        $env:SHADPS4_SPARSE_COPY_CACHE = $null
    } elseif ($settings.Contains("sparse_cache")) {
        $env:SHADPS4_SPARSE_COPY_CACHE = if ((Setting "sparse_cache") -eq "1") { "1" } else { "0" }
    }
    if (!$supported) {
        $env:SHADPS4_FLUSH_DRAWS = $null
    } elseif ($settings.Contains("early_gpu_submit")) {
        $env:SHADPS4_FLUSH_DRAWS = if ((Setting "early_gpu_submit") -eq "1") { "512" } else { $null }
    }
    if ($supported -and -not $env:SHADPS4_SHADER_DEPTH_ALIAS) {
        $env:SHADPS4_SHADER_DEPTH_ALIAS = "1"
    }
    $env:SHADPS4_VK_DRIVER_CACHE = if ($supported -and (Setting "vk_driver_cache" "1") -eq "1") {
        "1"
    } else { $null }
}
function Write-AtomicText([string]$path, [string]$text, [bool]$bom = $true) {
    $path = [IO.Path]::GetFullPath($path)
    $tmp = "$path.$([Guid]::NewGuid().ToString('N')).tmp"
    try {
        [IO.File]::WriteAllText($tmp, $text, [Text.UTF8Encoding]::new($bom))
        if ([IO.File]::ReadAllText($tmp) -cne $text) { throw "Write verification failed for $path" }
        if ([IO.File]::Exists($path)) { [IO.File]::Replace($tmp, $path, "$path.previous") }
        else { [IO.File]::Move($tmp, $path) }
    } finally { if ([IO.File]::Exists($tmp)) { [IO.File]::Delete($tmp) } }
}

function Save-Settings([hashtable]$changes) {
    if (!$changes.Count) { return }
    $lines = @()
    if ([IO.File]::Exists($SettingsFile)) { $lines = @([IO.File]::ReadAllLines($SettingsFile)) }
    foreach ($key in $changes.Keys) {
        $value = [string]$changes[$key]
        if ($key -notmatch '^[a-z0-9_]+$' -or $value -match '[\r\n\x00]') { throw 'Invalid setting.' }
        $done = $false
        for ($i = 0; $i -lt $lines.Count; $i++) {
            if ($lines[$i] -match "^\s*$key\s*=") {
                $lines[$i] = "$key=$value"
                $done = $true
            }
        }
        if (!$done) { $lines += "$key=$value" }
    }
    Write-AtomicText $SettingsFile (($lines -join "`r`n") + "`r`n")
}
function Save-Setting([string]$key, [string]$value) { Save-Settings @{$key = $value} }

function Enter-Launcher([string]$folder) {
    $path = [IO.Path]::GetFullPath($folder).TrimEnd('\').ToUpperInvariant()
    $hash = [Security.Cryptography.SHA256]::Create()
    try { $id = [BitConverter]::ToString($hash.ComputeHash([Text.Encoding]::UTF8.GetBytes($path))) }
    finally { $hash.Dispose() }
    $created = $false
    $gate = [Threading.Mutex]::new($false, "Local\Deracine-$id", [ref]$created)
    if (!$created) { $gate.Dispose(); throw 'The launcher is already open for this installation.' }
    return $gate
}
function Assert-GameClosed([string]$exe) {
    foreach ($running in Get-Process -Name shadps4 -ErrorAction SilentlyContinue) {
        if (!$running.Path -or $running.Path -eq $exe) { throw 'Close the running game first.' }
    }
}

function Get-BackupFolder {
    $folder = Setting 'backup_folder' ''
    if (!$folder) { return Join-Path $here 'Save backups' }
    if ($folder -notmatch '^[A-Za-z]:[\\/]') { throw 'Use an absolute drive path for backup_folder.' }
    return [IO.Path]::GetFullPath($folder)
}
function Get-AutomaticBackups([string]$folder) {
    if ([IO.Directory]::Exists($folder)) {
        Get-ChildItem -LiteralPath $folder -File -ErrorAction Stop |
            Where-Object { $_.Name -cmatch '^pcvr-\d{8}-\d{9}-[a-f0-9]{12}\.zip$' } |
            Sort-Object Name -Descending
    }
}
function Test-Checkpoint([string]$zip, [hashtable]$expected) {
    $archive = [IO.Compression.ZipFile]::OpenRead($zip)
    try {
        $seen = @{}
        foreach ($entry in $archive.Entries) {
            if (!$expected.ContainsKey($entry.FullName) -or $seen.ContainsKey($entry.FullName)) { return $false }
            $stream = $entry.Open()
            try { $seen[$entry.FullName] = (Get-FileHash -InputStream $stream -Algorithm SHA256).Hash }
            finally { $stream.Dispose() }
            if ($seen[$entry.FullName] -ne $expected[$entry.FullName]) { return $false }
        }
        return $seen.Count -eq $expected.Count
    } finally { $archive.Dispose() }
}
function New-Checkpoint([string]$source, [string]$folder, [switch]$Manual, [int]$Keep = 20) {
    $ErrorActionPreference = 'Stop'
    if ($Keep -lt 1) { throw 'Invalid backup retention.' }
    if (![IO.Directory]::Exists($source)) { return 'No save' }
    $source = [IO.Path]::GetFullPath($source).TrimEnd('\')
    if (([IO.Path]::GetFullPath($folder) + '\').StartsWith("$source\", [StringComparison]::OrdinalIgnoreCase)) {
        throw 'Choose a backup directory outside home.'
    }
    $items = @(Get-ChildItem -LiteralPath $source -Force -Recurse)
    if ($items | Where-Object { $_.Attributes -band [IO.FileAttributes]::ReparsePoint }) {
        throw 'Cannot back up linked save paths.'
    }
    $files = @($items | Where-Object { !$_.PSIsContainer })
    $games = @($files | Where-Object { $_.FullName -match '\\savedata\\CUSA(11919|11747)\\SaveData\\MGS_GameData_\d+$' })
    if (!$games.Count) { return 'No save' }
    foreach ($file in $games) {
        if (!$file.Length -or !([IO.FileInfo]::new((Join-Path $file.DirectoryName 'MGS_SystemData'))).Length) {
            throw 'Incomplete save. Previous checkpoints kept.'
        }
    }
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    Add-Type -AssemblyName System.IO.Compression
    $expected = @{}
    foreach ($file in $files) {
        $key = 'home/' + $file.FullName.Substring($source.Length + 1).Replace('\','/')
        $expected[$key] = (Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash
    }
    $kind = if ($Manual) { 'Manual' } else { 'Automatic' }
    $dest = Join-Path $folder $kind
    [void][IO.Directory]::CreateDirectory($dest)
    if (!$Manual) {
        $last = Get-AutomaticBackups $dest | Select-Object -First 1
        if ($last) {
            try { if (Test-Checkpoint $last.FullName $expected) { return 'Unchanged' } }
            catch { Write-Warning 'Previous ZIP unreadable. Creating a fresh checkpoint.' }
        }
    }
    $name = 'pcvr-' + [DateTime]::UtcNow.ToString('yyyyMMdd-HHmmssfff') + '-' + [Guid]::NewGuid().ToString('N').Substring(0,12)
    $tmp = Join-Path $dest "$name.tmp"
    try {
        $archive = [IO.Compression.ZipFile]::Open($tmp, 'Create')
        try {
            foreach ($key in $expected.Keys) {
                $file = Join-Path $source $key.Substring(5)
                [void][IO.Compression.ZipFileExtensions]::CreateEntryFromFile($archive, $file, $key)
            }
        } finally { $archive.Dispose() }
        if (!(Test-Checkpoint $tmp $expected)) { throw 'Save changed or archive verification failed.' }
        [IO.File]::Move($tmp, (Join-Path $dest "$name.zip"))
    } finally { if ([IO.File]::Exists($tmp)) { [IO.File]::Delete($tmp) } }
    if (!$Manual) {
        Get-AutomaticBackups $dest | Select-Object -Skip $Keep | ForEach-Object { [IO.File]::Delete($_.FullName) }
    }
    return 'Verified'
}

function Invoke-AutoCheckpoint {
    if ((Setting 'auto_backup' '1') -ne '1') { return 'Disabled' }
    try { return New-Checkpoint (Join-Path $here 'user\home') (Get-BackupFolder) }
    catch { Say "Backup failed. $($_.Exception.Message)" 'Yellow'; return 'Failed' }
}
function Get-CadenceSummary([string]$path, [datetime]$start) {
    if (![IO.File]::Exists($path) -or [IO.File]::GetLastWriteTime($path) -lt $start) { return }
    $totals = [ordered]@{ xrReports=0; xrFresh=0; xrReused=0; xrEmpty=0; xrFailed=0; xrGaps=0 }
    $elapsed = 0.0
    $minHz = 401.0
    $maxHz = 0.0
    $pattern = 'XR cadence: period_ns=(?<period>\d+) fresh=(\d+) reused=(\d+) empty=(\d+) failed=(\d+) prediction_gaps=(\d+) .* seconds=(\d+\.\d+)$'
    foreach ($line in [IO.File]::ReadLines($path)) {
        if ($line -notmatch $pattern) { continue }
        $duration = [double]::Parse($Matches[6], [cultureinfo]::InvariantCulture)
        if ($duration -le 0) { continue }
        # OpenXR reports a predicted display period, independent of the requested cap.
        $period = [double]$Matches['period']
        if ($period -gt 0) {
            $hz = 1e9 / $period
            if ($hz -ge 30 -and $hz -le 400) {
                $minHz = [math]::Min($minHz, $hz)
                $maxHz = [math]::Max($maxHz, $hz)
            }
        }
        $elapsed += $duration
        $totals.xrReports++
        $totals.xrFresh += [long]$Matches[1]
        $totals.xrReused += [long]$Matches[2]
        $totals.xrEmpty += [long]$Matches[3]
        $totals.xrFailed += [long]$Matches[4]
        $totals.xrGaps += [long]$Matches[5]
    }
    if ($elapsed -gt 0) {
        if ($maxHz -gt 0) {
            $totals.xrMinHz = [math]::Round($minHz, 2)
            $totals.xrMaxHz = [math]::Round($maxHz, 2)
        }
        $totals.xrSeconds = [math]::Round($elapsed, 3)
        $totals.xrFreshPerSecond = [math]::Round($totals.xrFresh / $elapsed, 2)
        return $totals
    }
}
function Write-SessionRecord([string]$state, $code, [string]$after) {
    $ErrorActionPreference = 'Stop'
    $revision = 'unknown'
    foreach ($manifest in @("$here\build-info.json", "$root\build-info.json")) {
        if ([IO.File]::Exists($manifest)) {
            $sha = ([IO.File]::ReadAllText($manifest) | ConvertFrom-Json).source_sha
            if ($sha -match '^[0-9a-f]{40}$') { $revision = $sha }
            break
        }
    }
    $record = [ordered]@{
        source = $revision; title = $info['TITLE_ID']; version = $info['APP_VER']
        startedUtc = $startedAt.ToUniversalTime().ToString('o')
        seconds = [int]((Get-Date) - $startedAt).TotalSeconds
        status = $state; exitCode = $code
        graphics = $renderProfile; scale = $env:SHADPS4_VR_SCALE
        sharpen = $env:SHADPS4_VR_SHARPEN; msaa = $env:SHADPS4_MAX_MSAA; cap = $env:SHADPS4_VR_FPS_CAP
        runtime = [IO.Path]::GetFileName($runtime)
        before = $beforeBackup; after = $after
        recitalFix = ($env:SHADPS4_DERACINE_RECITAL -eq "1")
        mirrorColor = $env:SHADPS4_XR_MATCH_MIRROR_COLOR
        sparseCache = $env:SHADPS4_SPARSE_COPY_CACHE
        flushDraws = $env:SHADPS4_FLUSH_DRAWS
        messageCount = $shown.Count
    }
    if ($state -ne 'Starting' -and $env:SHADPS4_XR_PACING_DIAGNOSTICS -eq "1") {
        try {
            $stats = Get-CadenceSummary (Join-Path $logDir 'shad_log.txt') $startedAt
            if ($stats) { foreach ($key in $stats.Keys) { $record[$key] = $stats[$key] } }
        } catch { Say "Could not read the optional OpenXR summary." 'Yellow' }
    }
    $dir = Join-Path $here 'diagnostics'
    [void][IO.Directory]::CreateDirectory($dir)
    $text = $record | ConvertTo-Json
    Write-AtomicText "$dir\latest.json" $text $false
    if ($state -eq 'Crash') {
        $crash = Join-Path $dir $startedAt.ToString('yyyyMMdd-HHmmssfff')
        [void][IO.Directory]::CreateDirectory($crash)
        [IO.File]::WriteAllText("$crash\session.json", $text)
        foreach ($name in 'console.txt','console-errors.txt','shad_log.txt') {
            $item = Join-Path $logDir $name
            if ([IO.File]::Exists($item)) { [IO.File]::Copy($item, (Join-Path $crash $name)) }
        }
    }
}
function Export-Session([string]$folder) {
    $record = [IO.File]::ReadAllText("$folder\latest.json") | ConvertFrom-Json
    $safe = [ordered]@{}
    foreach ($key in 'source','title','version','status','graphics','before','after') {
        $v = [string]$record.$key
        if ($v -match '^[a-zA-Z0-9. ]{1,40}$') { $safe[$key] = $v }
    }
    foreach ($key in 'exitCode','seconds','scale','sharpen','msaa','cap','mirrorColor','sparseCache','flushDraws','messageCount',
                      'xrReports','xrFresh','xrReused','xrEmpty','xrFailed','xrGaps','xrSeconds','xrFreshPerSecond','xrMinHz','xrMaxHz') {
        $v = [Convert]::ToString($record.$key, [cultureinfo]::InvariantCulture)
        if ($v -match '^-?\d+(\.\d+)?$') { $safe[$key] = $v }
    }
    Write-AtomicText "$folder\share.json" ($safe | ConvertTo-Json) $false
}
function Add-BackupPage($page, $controls, $pending) {
    $controls.auto_backup = Add-OptionToggle $page $pending 'auto_backup' 'Back up before play and after a normal exit' '1' 10
    Add-OptionText $page 'Keeps 20 automatic checkpoints. Manual copies stay until you remove them.' 42 506 40
    $label = New-Object System.Windows.Forms.Label
    $label.SetBounds(18, 82, 506, 42)
    $label.Text = 'No automatic checkpoint yet.'
    try {
        $latest = Get-AutomaticBackups (Join-Path (Get-BackupFolder) 'Automatic') | Select-Object -First 1
        if ($latest) { $label.Text = "Latest automatic checkpoint   $($latest.LastWriteTime)" }
    } catch { $label.Text = 'Backup folder unavailable.' }
    $page.Controls.Add($label)
    foreach ($item in @('Back up now','Open backup folder','Export session summary')) {
        $button = New-Object System.Windows.Forms.Button
        $button.Text = $item
        $button.SetBounds(18, (126 + 40 * ($page.Controls.Count - 3)), 216, 34)
        $button.Add_Click({
            try {
                switch ($this.Text) {
                    'Back up now' {
                        Assert-GameClosed (Join-Path $here 'shadps4.exe')
                        $result = New-Checkpoint (Join-Path $here 'user\home') (Get-BackupFolder) -Manual
                        [void](Show-Box "Manual backup   $result")
                    }
                    'Open backup folder' {
                        $dir = [IO.Directory]::CreateDirectory((Get-BackupFolder))
                        Start-Process explorer.exe -ArgumentList ('"' + $dir.FullName + '"')
                    }
                    'Export session summary' {
                        Export-Session "$here\diagnostics"
                        [void](Show-Box "Share only $here\diagnostics\share.json. Other logs are private.")
                    }
                }
            } catch { [void](Show-Box $_.Exception.Message 'OK' 'Warning') }
        })
        $page.Controls.Add($button)
    }
}

Read-Settings

# The sizes an eye can be drawn at: the console's smaller ones (for a headset with fewer pixels,
# a Rift S or a Rift), its largest (1440x1536, what a PlayStation 4 Pro draws) and larger ones
# of that shape.
$widths = @(816, 960, 1200, 1440, 1800, 2160, 2520, 2880, 3240, 3600)
$consoleHeights = @{ 816 = 870; 960 = 1080; 1200 = 1280 }
function EyeHeight([int]$width) {
    if ($consoleHeights.ContainsKey($width)) { return $consoleHeights[$width] }
    return [int]([math]::Round(1536.0 * $width / 1440 / 8) * 8)
}
$caps = @(120, 90, 80, 72, 60, 45, 40, 36, 30)
# The languages the game has, as Windows names them.
$gameLanguages = @("en-US", "en-GB", "fr-FR", "fr-CA", "es-ES", "es-419", "de-DE", "it-IT", "nl-NL",
                   "pt-PT", "pt-BR", "ru-RU", "pl-PL", "tr-TR", "sv-SE", "nb-NO", "da-DK", "fi-FI",
                   "cs-CZ", "hu-HU", "el-GR", "ro-RO", "ar-SA", "ja-JP", "ko-KR", "zh-Hant", "zh-Hans",
                   "th-TH")
# language: the language the game is played in. windows (the default): the one Windows is shown
# in; otherwise one of the above. The emulator sets its console to it, and the game takes the
# console's language as it does on a PlayStation (English where it does not have it).
function Get-GameLanguage {
    $wanted = Setting "language" "windows"
    if ($wanted -eq "" -or $wanted -eq "windows") {
        return [System.Globalization.CultureInfo]::CurrentUICulture.Name
    }
    return $wanted
}
# A language's name in that language, and in English where that differs.
function Get-LanguageName([string]$tag) {
    try {
        $culture = [System.Globalization.CultureInfo]::GetCultureInfo($tag)
        if ($culture.NativeName -eq $culture.EnglishName) { return $culture.EnglishName }
        return ($culture.NativeName + " - " + $culture.EnglishName)
    } catch { return $tag }
}

function Get-VrInstructions([string]$runtime) {
    return @(
        "Déraciné requires TWO PlayStation Move motion controllers, emulated via OpenXR."
        "Your VR controllers (Meta Quest Touch, Valve Index Knuckles) act directly as the Move controllers:"
        "  - Left Controller: Left hand (Move 0)"
        "  - Right Controller: Right hand (Move 1)"
        "  - Triggers and Grips: Interact, Inspect memories, Hold pocket watch"
        "  - Face buttons (A/B, X/Y): Triangle, Circle, Square, Cross"
        "  - Valve Index Options - press the left trackpad firmly, then release."
        "  - Quest Touch Options - press the left Menu button."
        "6DoF positional and rotational tracking is handled automatically via OpenXR."
    )
}

function Get-DesktopView([string]$graphicsProfile = "") {
    if ($graphicsProfile -eq "performance") { return "off" }
    $view = (Setting "desktop_view" "stereo").ToLowerInvariant()
    if ($view -in @("spectator", "combined", "off")) { return $view }
    return "stereo"
}

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
[System.Windows.Forms.Application]::EnableVisualStyles()

# A message box, on top of whatever else is on the desktop (which is what the headset shows).
# Returns the name of the button chosen: OK, Yes, No, Cancel.
function Show-Box([string]$text, [string]$buttons = "OK", [string]$icon = "Information",
                  [string]$default = "Button1") {
    $owner = New-Object System.Windows.Forms.Form
    $owner.TopMost = $true
    try {
        return [System.Windows.Forms.MessageBox]::Show($owner, $text, "Deracine PC VR", $buttons,
                                                       $icon, $default).ToString()
    } finally { $owner.Dispose() }
}

# Shows one of the launcher's windows and waits for it. In its normal size and in front, also
# when the launcher itself was started minimized (Windows would open its first window the same).
function Show-Form($form) {
    $form.Add_Shown({ $this.WindowState = "Normal"; $this.Activate() })
    return $form.ShowDialog()
}

# --- the game ---------------------------------------------------------------------------------
# The game is looked for in the games folder next to this one, as deep as three folders down.
# An unpacked game is a folder with eboot.bin in it; a package (.pkg) is unpacked first, once.
# game= in the settings names one that is elsewhere (its eboot.bin, its folder or its package),
# and when none is found a window asks where it is.
$gamesFolder = Join-Path $root "games"
# The longest path of a file inside that game: the emulator cannot open a file whose whole path
# is longer than 259 characters.
$longestInside = 126
$zeroPasscode = "0" * 32
# Where a package is unpacked before its game is moved into place: a folder in the games folder
# with a name so short that no file has a longer path there than in the game's own folder
# (games\.u\uroot\... against games\CUSA11919\...). Inside the game's folder, as before, paths
# were 24 characters longer, and PkgTool stopped partway through a game whose folder passed the
# check. Neither name is looked into for a game.
$unpackFolders = @(".u", ".unpacking")

function Gigabytes([double]$bytes) { return ("{0:N1} GB" -f ($bytes / 1073741824.0)) }

# The folders under one, itself first and the nearest first, down to so many levels. What is
# inside an unpacked game, or one being unpacked, is left out.
function Get-Folders([string]$top, [int]$depth = 3) {
    $all = New-Object System.Collections.Generic.List[string]
    if (-not [System.IO.Directory]::Exists($top)) { return $all }
    $level = @($top)
    for ($i = 0; $i -le $depth -and $level.Count -gt 0; $i++) {
        $next = @()
        foreach ($folder in $level) {
            $all.Add($folder)
            if ([System.IO.File]::Exists([System.IO.Path]::Combine($folder, "eboot.bin"))) { continue }
            try {
                foreach ($sub in [System.IO.Directory]::GetDirectories($folder)) {
                    if ($unpackFolders -notcontains [System.IO.Path]::GetFileName($sub)) { $next += $sub }
                }
            } catch {}
        }
        $level = $next
    }
    return $all
}

# What a param.sfo says, by name (TITLE_ID, APP_VER, TITLE...): the texts only.
function Read-Sfo([string]$path) {
    $values = @{}
    try {
        $bytes = [System.IO.File]::ReadAllBytes($path)
        if ($bytes.Length -lt 20 -or [System.BitConverter]::ToUInt32($bytes, 0) -ne 0x46535000) {
            return $values
        }
        $keys = [System.BitConverter]::ToInt32($bytes, 8)
        $data = [System.BitConverter]::ToInt32($bytes, 12)
        $count = [System.BitConverter]::ToInt32($bytes, 16)
        for ($i = 0; $i -lt $count; $i++) {
            $at = 20 + 16 * $i
            $keyAt = $keys + [System.BitConverter]::ToUInt16($bytes, $at)
            $format = [System.BitConverter]::ToUInt16($bytes, $at + 2)
            $length = [System.BitConverter]::ToInt32($bytes, $at + 4)
            $valueAt = $data + [System.BitConverter]::ToInt32($bytes, $at + 12)
            $end = [Array]::IndexOf($bytes, [byte]0, $keyAt)
            $key = [System.Text.Encoding]::ASCII.GetString($bytes, $keyAt, $end - $keyAt)
            if ($format -eq 0x0204 -and $length -gt 0) {
                $values[$key] = [System.Text.Encoding]::UTF8.GetString($bytes, $valueAt, $length - 1)
            }
        }
    } catch {}
    return $values
}
function Get-GameInfo([string]$eboot) {
    $folder = [System.IO.Path]::GetDirectoryName($eboot)
    return Read-Sfo ([System.IO.Path]::Combine($folder, "sce_sys", "param.sfo"))
}

function Get-GameBuildWarning([hashtable]$info) {
    $titleId = $info["TITLE_ID"]
    $version = $info["APP_VER"]
    if (-not $titleId) {
        return "The launcher could not identify this game from sce_sys\param.sfo. Use US Déraciné (CUSA11919, APP_VER 01.00 or 01.01)."
    }
    if (-not (Test-DeracineTitle $titleId)) {
        return "The selected title ID is $titleId. This launcher supports US Déraciné (CUSA11919, APP_VER 01.00 or 01.01)."
    }
    if (-not (Test-VerifiedDeracineBuild $titleId $version)) {
        if (-not $version) { $version = "unknown" }
        return "Déraciné $titleId (APP_VER $version) is unverified. The graphics presets, opening-logo skip, and driver cache are available for CUSA11919 01.00 and 01.01."
    }
}

# The unpacked Déraciné game under a folder, with the verified build preferred. (A folder
# named after a game with -UPDATE, -patch or -mods at the end is not a game: the emulator lays
# what is in it over the game's own files.)
function Find-Game([string]$top) {
    $first = $null
    $updated = $null
    foreach ($folder in (Get-Folders $top)) {
        if ($folder -match '-(UPDATE|patch|mods)$') { continue }
        $eboot = [System.IO.Path]::Combine($folder, "eboot.bin")
        if (-not [System.IO.File]::Exists($eboot)) { continue }
        $info = Get-GameInfo $eboot
        if (Test-VerifiedDeracineBuild $info["TITLE_ID"] $info["APP_VER"]) {
            if ($info["APP_VER"] -eq "01.00") { return $eboot }
            if ($null -eq $updated) { $updated = $eboot }
        }
        if ($null -eq $first -and (Test-DeracineTitle $info["TITLE_ID"])) { $first = $eboot }
    }
    if ($updated) { return $updated }
    return $first
}

# Whether a package is an update of a game (a patch), which holds the files the update changed
# and no more, rather than the game: its header says so.
function Test-UpdatePackage([string]$path) {
    try {
        $head = New-Object byte[] 128
        $stream = [System.IO.File]::OpenRead($path)
        try { $read = $stream.Read($head, 0, $head.Length) } finally { $stream.Dispose() }
        if ($read -lt $head.Length) { return $false }
        if ($head[0] -ne 0x7F -or $head[1] -ne 0x43 -or $head[2] -ne 0x4E -or $head[3] -ne 0x54) {
            return $false
        }
        # (First patch, later patch, cumulative patch: 0x00100000, 0x40000000, 0x20000000.)
        return (($head[0x78] -band 0x60) -ne 0) -or (($head[0x79] -band 0x30) -ne 0)
    } catch { return $false }
}

# The Déraciné package under a folder: a base game before any update, and the largest if there
# are several.
function Find-Package([string]$top) {
    $largest = $null
    $largestIsUpdate = $true
    foreach ($folder in (Get-Folders $top)) {
        try { $files = [System.IO.Directory]::GetFiles($folder, "*.pkg") } catch { continue }
        foreach ($file in $files) {
            if (-not (Get-DeracinePackageTitle (Read-PackageId $file))) { continue }
            $info = New-Object System.IO.FileInfo($file)
            $isUpdate = Test-UpdatePackage $file
            if ($null -eq $largest -or ($largestIsUpdate -and -not $isUpdate) -or
                ($largestIsUpdate -eq $isUpdate -and $info.Length -gt $largest.Length)) {
                $largest = $info
                $largestIsUpdate = $isUpdate
            }
        }
    }
    return $largest
}

# What a package calls its content ("EP9000-CUSA11919_00-..."), or nothing if the file is not
# a PlayStation 4 package.
function Read-PackageId([string]$path) {
    try {
        $head = New-Object byte[] 128
        $stream = [System.IO.File]::OpenRead($path)
        try { $read = $stream.Read($head, 0, $head.Length) } finally { $stream.Dispose() }
        if ($read -lt $head.Length) { return $null }
        if ($head[0] -ne 0x7F -or $head[1] -ne 0x43 -or $head[2] -ne 0x4E -or $head[3] -ne 0x54) {
            return $null
        }
        return [System.Text.Encoding]::ASCII.GetString($head, 0x40, 36).Trim([char]0)
    } catch { return $null }
}

function Get-DeracinePackageTitle([string]$contentId) {
    if ($contentId -match '^[A-Z]{2}\d{4}-(CUSA\d{5})_') {
        $titleId = $Matches[1]
        if (Test-DeracineTitle $titleId) { return $titleId }
    }
}

# The window shown while a package is unpacked. True when the unpacking ran to its end, false
# when it was cancelled (and stopped).
function Show-Unpacking($process, [string]$drive, [double]$freeBefore) {
    $form = New-Object System.Windows.Forms.Form
    $form.Text = "Deracine PC VR"
    $form.ClientSize = New-Object System.Drawing.Size(460, 132)
    $form.StartPosition = "CenterScreen"
    $form.FormBorderStyle = "FixedDialog"
    $form.MaximizeBox = $false
    $form.MinimizeBox = $false
    $form.ControlBox = $false
    $form.TopMost = $true
    $form.Font = New-Object System.Drawing.Font("Segoe UI", 9.5)

    $label = New-Object System.Windows.Forms.Label
    $label.Text = "Unpacking the game. This is done once and takes a minute or a few."
    $label.SetBounds(16, 14, 428, 22)
    $form.Controls.Add($label)
    $bar = New-Object System.Windows.Forms.ProgressBar
    $bar.Style = "Marquee"
    $bar.MarqueeAnimationSpeed = 30
    $bar.SetBounds(16, 44, 428, 18)
    $form.Controls.Add($bar)
    $state = New-Object System.Windows.Forms.Label
    $state.Name = "state"
    $state.SetBounds(16, 72, 300, 22)
    $form.Controls.Add($state)
    $cancel = New-Object System.Windows.Forms.Button
    $cancel.Name = "cancel"
    $cancel.Text = "Cancel"
    $cancel.SetBounds(356, 92, 88, 30)
    $form.Controls.Add($cancel)

    $timer = New-Object System.Windows.Forms.Timer
    $timer.Interval = 500
    $timer.Add_Tick({
        if ($process.HasExited) {
            $timer.Stop()
            $form.DialogResult = [System.Windows.Forms.DialogResult]::OK
            $form.Close()
            return
        }
        if ($freeBefore -ge 0) {
            try {
                $free = (New-Object System.IO.DriveInfo($drive)).AvailableFreeSpace
                $state.Text = (Gigabytes ([math]::Max(0, $freeBefore - $free))) + " unpacked"
            } catch {}
        }
    })
    $cancel.Add_Click({
        $timer.Stop()
        try { $process.Kill() } catch {}
        try { $process.WaitForExit(10000) | Out-Null } catch {}
        $form.DialogResult = [System.Windows.Forms.DialogResult]::Cancel
        $form.Close()
    })
    $form.Add_Shown({ $timer.Start() })
    $result = Show-Form $form
    $timer.Dispose()
    $form.Dispose()
    return ($result -eq [System.Windows.Forms.DialogResult]::OK)
}

# Unpacks a package into the games folder, under the game's serial, and returns the eboot.bin
# there; nothing if it was not done. PkgTool (of LibOrbisPkg) does the work. It reads packages
# that are not encrypted, which is what a dump of a game is; what the PlayStation Store hands
# out is encrypted and cannot be unpacked by anything here.
function Expand-Package($package) {
    $contentId = Read-PackageId $package.FullName
    if ($null -eq $contentId) {
        [void](Show-Box ($package.FullName + "`n`nis not a PlayStation 4 package.") "OK" "Warning")
        return $null
    }
    $serial = Get-DeracinePackageTitle $contentId
    if (-not $serial) {
        [void](Show-Box ("Choose a Déraciné base-game package (CUSA11919 or CUSA11747). The selected package declares content ID " + $contentId + ".") "OK" "Warning")
        return $null
    }
    if (Test-UpdatePackage $package.FullName) {
        [void](Show-Box ("The selected package contains an update:`n`n" + $package.Name + "`n`nSelect a base-game package or the eboot.bin from a complete, extracted game. To play US 01.01, apply the update to a copy of the full game before selecting its eboot.bin.") "OK" "Warning")
        return $null
    }
    $tool = $null
    foreach ($candidate in @((Join-Path $here "pkgtool\PkgTool.exe"),
                             (Join-Path $root "tools\pkgtool\PkgTool.exe"))) {
        if ([System.IO.File]::Exists($candidate)) { $tool = $candidate; break }
    }
    if ($null -eq $tool) {
        [void](Show-Box ("The game is here as a package:`n" + $package.FullName + "`n`nbut PkgTool, which unpacks packages, is missing from`n" + (Join-Path $here "pkgtool") + "`n`nUnzip the whole DeracinePCVR package again.") "OK" "Warning")
        return $null
    }
    $target = Join-Path $gamesFolder $serial
    $work = Join-Path $gamesFolder $unpackFolders[0]
    if ([math]::Max($target.Length, (Join-Path $work "uroot").Length) + 1 + $longestInside -gt 259) {
        [void](Show-Box ("The game cannot be unpacked into`n" + $target + "`n`nThat path is too long: some of the game's files would have a path of more than 259 characters, which the emulator cannot open. Move the DeracinePCVR folder somewhere with a shorter path, for example C:\Games\DeracinePCVR, and start again.") "OK" "Warning")
        return $null
    }
    # What unpacking takes, by this game's own measure (12.5 GB out of a package of 6.9).
    $needed = $package.Length * 1.85
    $drive = [System.IO.Path]::GetPathRoot($target)
    $free = -1
    try { $free = (New-Object System.IO.DriveInfo($drive)).AvailableFreeSpace } catch {}
    if ($free -ge 0 -and $free -lt $needed) {
        [void](Show-Box ("Unpacking the game takes about " + (Gigabytes $needed) + ", and drive " + $drive + " has " + (Gigabytes $free) + " free.`n`nMake room, or move the DeracinePCVR folder to a drive that has it.") "OK" "Warning")
        return $null
    }
    $answer = Show-Box ("The game is here as a package:`n`n" + $package.Name + "   (" + (Gigabytes $package.Length) + ")`n`nIt has to be unpacked before it can be played. That is done once, takes a minute or a few, and about " + (Gigabytes $needed) + " in`n" + $target + "`n`nUnpack it now?") "YesNo" "Question"
    if ($answer -ne "Yes") { return $null }

    # Unpacked into a folder of its own first: what is left of an unpacking that did not finish
    # is never taken for the game. (What PkgTool says goes to the temporary folder, so that
    # nothing but the game is in there.)
    try {
        if ([System.IO.Directory]::Exists($work)) { [System.IO.Directory]::Delete($work, $true) }
        [void][System.IO.Directory]::CreateDirectory($work)
    } catch {
        [void](Show-Box ("Could not write to`n" + $gamesFolder + "`n`n" + $_.Exception.Message) "OK" "Warning")
        return $null
    }
    $errors = Join-Path ([System.IO.Path]::GetTempPath()) "DeracinePCVR-pkgtool-errors.txt"
    $arguments = "pkg_extract --passcode " + $zeroPasscode + " `"" + $package.FullName + "`" `"" + $work + "`""
    Say ("Unpacking " + $package.FullName)
    $process = Start-Process -FilePath $tool -ArgumentList $arguments -PassThru -WindowStyle Hidden `
        -RedirectStandardOutput (Join-Path ([System.IO.Path]::GetTempPath()) "DeracinePCVR-pkgtool-output.txt") `
        -RedirectStandardError $errors
    # (Without this the exit code is not to be had later.)
    $null = $process.Handle
    $finished = Show-Unpacking $process $drive $free

    $unpacked = Join-Path $work "uroot"
    if (-not [System.IO.Directory]::Exists($unpacked)) { $unpacked = $work }
    $failure = $null
    if (-not $finished) {
        $failure = "cancelled"
    } elseif ($process.ExitCode -ne 0 -or -not [System.IO.File]::Exists((Join-Path $unpacked "eboot.bin"))) {
        $why = ""
        try { $why = (@(Get-Content -LiteralPath $errors -ErrorAction Stop | Where-Object { $_.Trim() -ne "" })[0]) } catch {}
        if ($why -match "PathTooLong") {
            $failure = "The package could not be unpacked into`n" + $target + "`n`nThat path is too long: some of the game's files would have a path of more than 259 characters. Move the DeracinePCVR folder somewhere with a shorter path, for example C:\Games\DeracinePCVR, and start again."
        } elseif ($why -match "IOException|UnauthorizedAccess") {
            $failure = "The package could not be unpacked: writing to`n" + $gamesFolder + "`nfailed. Is the drive full, or does a security program keep the folder from being written to?`n`n" + $package.FullName
        } else {
            $failure = "The package could not be unpacked.`n`nOnly a package made from a dump of the game can be: it is not encrypted. A package from the PlayStation Store is, and cannot be used.`n`n" + $package.FullName
        }
        if ($why) { $failure += "`n`n(PkgTool: " + $why.Trim() + ")" }
    } else {
        try {
            # Into place: over anything of the same name that an earlier attempt left there
            # (with what an unpacking of an earlier version left inside the game's folder).
            [void][System.IO.Directory]::CreateDirectory($target)
            $leftBefore = Join-Path $target $unpackFolders[1]
            if ([System.IO.Directory]::Exists($leftBefore)) { [System.IO.Directory]::Delete($leftBefore, $true) }
            foreach ($item in [System.IO.Directory]::GetFileSystemEntries($unpacked)) {
                $to = Join-Path $target ([System.IO.Path]::GetFileName($item))
                if ([System.IO.Directory]::Exists($to)) { [System.IO.Directory]::Delete($to, $true) }
                elseif ([System.IO.File]::Exists($to)) { [System.IO.File]::Delete($to) }
                [System.IO.Directory]::Move($item, $to)
            }
            # What the package keeps outside its file system: the game's own description
            # (param.sfo, which tells the emulator what game this is), pictures, trophies.
            # Named ICON0_PNG, PLAYGO_CHUNK_DAT, TROPHY__TROPHY00_TRP... there; icon0.png,
            # playgo-chunk.dat, trophy/trophy00.trp in the game's sce_sys folder.
            $leftOut = @("DIGESTS", "ENTRY_KEYS", "IMAGE_KEY", "GENERAL_DIGESTS", "METAS",
                         "ENTRY_NAMES", "LICENSE_DAT", "LICENSE_INFO")
            foreach ($line in (& $tool pkg_listentries $package.FullName 2>$null)) {
                if ($line -notmatch '^0x[0-9A-Fa-f]+\s+0x[0-9A-Fa-f]+\s+[0-9A-Fa-f]+\s+(\d+)\s+(?:\d+\s+)?([A-Z0-9_]+)\s*$') { continue }
                $index = $Matches[1]
                $name = $Matches[2]
                if ($leftOut -contains $name -or $name.EndsWith("_DDS")) { continue }
                $file = $name.ToLower().Replace("__", "\")
                $at = $file.LastIndexOf("_")
                if ($at -gt 0) { $file = $file.Substring(0, $at) + "." + $file.Substring($at + 1) }
                if ($file.StartsWith("playgo_")) { $file = "playgo-" + $file.Substring(7) }
                $file = Join-Path (Join-Path $target "sce_sys") $file
                [void][System.IO.Directory]::CreateDirectory([System.IO.Path]::GetDirectoryName($file))
                & $tool pkg_extractentry --passcode $zeroPasscode $package.FullName $index $file 2>$null | Out-Null
            }
            if (-not [System.IO.File]::Exists((Join-Path $target "sce_sys\param.sfo"))) {
                $failure = "The package was unpacked, but its description of the game (param.sfo) could not be read from it.`n`n" + $package.FullName
            }
        } catch {
            $failure = "The package was unpacked, but the game could not be put in`n" + $target + "`n`n" + $_.Exception.Message
        }
    }
    try { [System.IO.Directory]::Delete($work, $true) } catch {}
    if ($failure) {
        if ($failure -ne "cancelled") { [void](Show-Box $failure "OK" "Warning") }
        return $null
    }
    Say ("Unpacked into " + $target)
    $answer = Show-Box ("The game is unpacked and ready.`n`nThe package is not needed any more:`n" + $package.FullName + "`n`nDelete it, to get " + (Gigabytes $package.Length) + " back? (Keep it if it is your only copy of the game.)") "YesNo" "Question" "Button2"
    if ($answer -eq "Yes") {
        try { [System.IO.File]::Delete($package.FullName) } catch {
            [void](Show-Box ("Could not delete the package:`n" + $_.Exception.Message) "OK" "Warning")
        }
    }
    return (Join-Path $target "eboot.bin")
}

# What a path named in the settings, or picked in the window, gives: the eboot.bin to run, or
# nothing.
function Use-Path([string]$path) {
    if ([System.IO.Directory]::Exists($path)) {
        $eboot = Find-Game $path
        if ($eboot) { return $eboot }
        $package = Find-Package $path
        if ($package) { return Expand-Package $package }
        return $null
    }
    if (-not [System.IO.File]::Exists($path)) { return $null }
    if ([System.IO.Path]::GetExtension($path) -ieq ".pkg") {
        return Expand-Package (New-Object System.IO.FileInfo($path))
    }
    return $path
}

# The window for when the game is nowhere to be found. Returns pick (show where it is), again
# (look again) or quit.
function Show-NotFound {
    $form = New-Object System.Windows.Forms.Form
    $form.Text = "Deracine PC VR"
    $form.ClientSize = New-Object System.Drawing.Size(600, 250)
    $form.StartPosition = "CenterScreen"
    $form.FormBorderStyle = "FixedDialog"
    $form.MaximizeBox = $false
    $form.MinimizeBox = $false
    $form.TopMost = $true
    $form.Font = New-Object System.Drawing.Font("Segoe UI", 9.5)

    $title = New-Object System.Windows.Forms.Label
    $title.Text = "Where is the game?"
    $title.Font = New-Object System.Drawing.Font("Segoe UI", 12, [System.Drawing.FontStyle]::Bold)
    $title.SetBounds(16, 14, 568, 26)
    $form.Controls.Add($title)
    $text = New-Object System.Windows.Forms.Label
    $text.Text = "Déraciné was not found. DeracinePCVR does not contain the game: it plays your own copy of it.`n`nPut that copy in the games folder - either the game's folder (the one with eboot.bin in it) or its .pkg file - and choose Look again. Or leave it where it is and show where that is."
    $text.SetBounds(16, 50, 568, 96)
    $form.Controls.Add($text)
    $where = New-Object System.Windows.Forms.Label
    $where.Text = "The games folder: " + $gamesFolder
    $where.ForeColor = [System.Drawing.SystemColors]::GrayText
    $where.SetBounds(16, 150, 568, 40)
    $form.Controls.Add($where)

    $pick = New-Object System.Windows.Forms.Button
    $pick.Name = "pick"
    $pick.Text = "Show where it is..."
    $pick.SetBounds(16, 204, 150, 30)
    $pick.DialogResult = [System.Windows.Forms.DialogResult]::Yes
    $form.Controls.Add($pick)
    $open = New-Object System.Windows.Forms.Button
    $open.Name = "open"
    $open.Text = "Open the games folder"
    $open.SetBounds(174, 204, 170, 30)
    $open.Add_Click({
        try {
            [void][System.IO.Directory]::CreateDirectory($gamesFolder)
            Start-Process explorer.exe -ArgumentList ("`"" + $gamesFolder + "`"")
        } catch {}
    })
    $form.Controls.Add($open)
    $again = New-Object System.Windows.Forms.Button
    $again.Name = "again"
    $again.Text = "Look again"
    $again.SetBounds(392, 204, 96, 30)
    $again.DialogResult = [System.Windows.Forms.DialogResult]::Retry
    $form.Controls.Add($again)
    $quit = New-Object System.Windows.Forms.Button
    $quit.Name = "quit"
    $quit.Text = "Quit"
    $quit.SetBounds(496, 204, 88, 30)
    $quit.DialogResult = [System.Windows.Forms.DialogResult]::Cancel
    $form.Controls.Add($quit)
    $form.AcceptButton = $again
    $form.CancelButton = $quit

    $result = Show-Form $form
    $form.Dispose()
    if ($result -eq [System.Windows.Forms.DialogResult]::Yes) { return "pick" }
    if ($result -eq [System.Windows.Forms.DialogResult]::Retry) { return "again" }
    return "quit"
}

# The file picker: the game's eboot.bin or its package, wherever they are.
function Select-GameFile {
    $dialog = New-Object System.Windows.Forms.OpenFileDialog
    $dialog.Title = "Where is Déraciné? Choose its eboot.bin, or its .pkg file"
    $dialog.Filter = "The game (eboot.bin, *.pkg)|eboot.bin;*.pkg|All files (*.*)|*.*"
    $dialog.CheckFileExists = $true
    if ([System.IO.Directory]::Exists($gamesFolder)) { $dialog.InitialDirectory = $gamesFolder }
    $owner = New-Object System.Windows.Forms.Form
    $owner.TopMost = $true
    try {
        if ($dialog.ShowDialog($owner) -eq [System.Windows.Forms.DialogResult]::OK) {
            return $dialog.FileName
        }
        return $null
    } finally {
        $owner.Dispose()
        $dialog.Dispose()
    }
}

# The eboot.bin to run, or nothing when the player gives up.
function Resolve-Game {
    $named = Setting "game"
    if ($named -ne "") {
        $eboot = Use-Path $named
        if ($eboot) { return $eboot }
        Say ("The settings name the game at " + $named + ", where it is not: looking in " + $gamesFolder) "Yellow"
    }
    while ($true) {
        $eboot = Find-Game $gamesFolder
        if ($eboot) { return $eboot }
        $package = Find-Package $gamesFolder
        if ($package) {
            $eboot = Expand-Package $package
            if ($eboot) { return $eboot }
        }
        $choice = Show-NotFound
        if ($choice -eq "pick") {
            $file = Select-GameFile
            if ($file) {
                $eboot = Use-Path $file
                if ($eboot) {
                    # In the games folder it is found again by itself; elsewhere it is noted.
                    $inGames = $eboot.StartsWith($gamesFolder + "\", [System.StringComparison]::OrdinalIgnoreCase)
                    if (-not $inGames) { Save-Setting "game" $eboot }
                    return $eboot
                }
            }
        } elseif ($choice -ne "again") {
            return $null
        }
    }
}

# The Microsoft Visual C++ runtime, which the emulator is built against: the files of it that
# are neither in Windows' (64-bit) system folder nor next to the emulator.
function Get-MissingRuntime([string]$system = "", [string]$beside = "") {
    if ($system -eq "") {
        $system = [System.Environment]::SystemDirectory
        # (To a 32-bit PowerShell that name shows the 32-bit files.)
        if ([Environment]::Is64BitOperatingSystem -and -not [Environment]::Is64BitProcess) {
            $system = Join-Path $env:windir "Sysnative"
        }
    }
    $missing = @()
    foreach ($name in @("vcruntime140.dll", "vcruntime140_1.dll", "msvcp140.dll",
                        "msvcp140_2.dll", "msvcp140_atomic_wait.dll")) {
        if ([System.IO.File]::Exists((Join-Path $system $name))) { continue }
        if ($beside -ne "" -and [System.IO.File]::Exists((Join-Path $beside $name))) { continue }
        $missing += $name
    }
    return ,$missing
}

# --- the window -------------------------------------------------------------------------------
function New-LauncherDialog([string]$title, [int]$width, [int]$height) {
    $form = New-Object System.Windows.Forms.Form
    $form.Text = $title
    $form.ClientSize = New-Object System.Drawing.Size($width, $height)
    $form.StartPosition = "CenterScreen"
    $form.FormBorderStyle = "FixedDialog"
    $form.MaximizeBox = $false
    $form.MinimizeBox = $false
    $form.TopMost = $true
    $form.Font = New-Object System.Drawing.Font("Segoe UI", 9.5)
    return $form
}

function Add-OptionText($page, [string]$text, [int]$y, [int]$width, [int]$height) {
    $label = New-Object System.Windows.Forms.Label
    $label.Text = $text
    $label.SetBounds(18, $y, $width, $height)
    $page.Controls.Add($label)
}

function Get-PendingValue([hashtable]$pending, [string]$key, [string]$fallback = "") {
    if ($pending.ContainsKey($key)) { return $pending[$key] }
    return Setting $key $fallback
}

function Add-OptionChoice($page, [hashtable]$pending, [hashtable]$option, [int]$y) {
    $value = Get-PendingValue $pending $option.Key $option.Default
    Add-OptionText $page $option.Label ($y + 3) 216 22
    Add-OptionText $page $option.Help ($y + 28) 516 32
    $choice = New-Object System.Windows.Forms.ComboBox
    $choice.Name = $option.Key
    $choice.AccessibleName = $option.Label
    $choice.AccessibleDescription = $option.Help
    $choice.DropDownStyle = "DropDownList"
    $choice.Items.AddRange($option.Names)
    $values = $option["Values"]
    $index = [array]::IndexOf($values, $value)
    if ($index -lt 0) {
        $values += $value
        $index = $choice.Items.Add("Custom ($value)")
    }
    $choice.Tag = $values
    $choice.SelectedIndex = $index
    $choice.SetBounds(242, $y, 288, 26)
    $page.Controls.Add($choice)
    return $choice
}

function Add-OptionToggle($page, [hashtable]$pending, [string]$key, [string]$text,
                          [string]$fallback, [int]$y) {
    $box = New-Object System.Windows.Forms.CheckBox
    $box.Name = $key
    $box.Text = $text
    $box.Checked = (Get-PendingValue $pending $key $fallback) -eq "1"
    $box.SetBounds(18, $y, 512, 26)
    $page.Controls.Add($box)
    return $box
}

function Get-OptionValue($control) {
    if ($control -is [System.Windows.Forms.ComboBox]) {
        return $control.Tag[$control.SelectedIndex]
    }
    return [string][int]$control.Checked
}

function Show-Options([hashtable]$pending, [bool]$supportsLogoSkip = $false,
                      [string]$profile = "default", [bool]$supportsUSOptions = $false,
                      [bool]$supportsLoading = $false, [bool]$supportsRecital = $false) {
    $form = New-LauncherDialog "Déraciné Options" 594 424
    $form.Name = "options"
    $tabs = New-Object System.Windows.Forms.TabControl
    $tabs.SetBounds(18, 16, 558, 346)
    $pages = @{}
    foreach ($section in @("Graphics", "Headset", "Game", "Desktop mirror", "Backups")) {
        $page = New-Object System.Windows.Forms.TabPage
        $page.Text = $section
        $page.UseVisualStyleBackColor = $true
        $tabs.TabPages.Add($page)
        $pages[$section] = $page
    }
    $form.Controls.Add($tabs)

    $controls = @{}
    Add-BackupPage $pages['Backups'] $controls $pending
    $presetMsaa = Get-PresetMsaa $profile
    $presetScale = Get-PresetOutputScale $profile
    $scaleChoice = "Automatic (game or configured size)"
    if ($presetScale) { $scaleChoice = "Preset ($([double]$presetScale * 100)%)" }
    $options = @(
        @{ Key = "vr_scale"; Label = "Headset output scale"; Values = @("", "0.75", "1.0");
           Names = @($scaleChoice, "75% of game render size", "100% of game render size");
           Help = "Scales each dimension of the current game eye image before sending it to the headset." },
        @{ Key = "sharpen"; Label = "Headset sharpening"; Default = "preset"; Values = @("preset", "", "0", "0.2", "0.35", "0.4", "0.6");
           Names = @("Preset ($(Get-PresetSharpening $profile))", "Emulator default (0.4)", "Off", "Low (0.2)", "Standard (0.35)", "Medium (0.4)", "High (0.6)");
           Help = "Increase for crisper details. Lower it if edges develop halos." },
        @{ Key = "msaa"; Label = "Game MSAA limit"; Default = "preset";
           Values = @("preset", "", "1", "2", "4", "8");
           Names = @("Preset ($presetMsaa samples)", "Game chooses", "Off", "2 samples", "4 samples", "8 samples");
           Help = "Limits the samples the game can request. Higher limits can increase GPU load." },
        @{ Key = "antialias"; Label = "Headset edge smoothing"; Values = @("", "0", "1");
           Names = @("Emulator default (on)", "Off", "On"); Help = "Smooths jagged edges in the image sent to the headset." }
    )
    $y = 12
    foreach ($option in $options) {
        $controls[$option.Key] = Add-OptionChoice $pages.Graphics $pending $option $y
        $y += 61
    }

    if ($supportsUSOptions) {
        $controls.sparse_cache = Add-OptionToggle $pages.Graphics $pending "sparse_cache" `
            "Reuse memory range checks (experimental)" "0" 256
        $controls.mirror_color = Add-OptionToggle $pages.Graphics $pending "mirror_color" `
            "Use mirror color processing in headset (experimental)" "0" 286
        $controls.mirror_color.AccessibleDescription = "May brighten shadows. Disable to restore the original headset colors."
        $controls.sparse_cache.AccessibleDescription = "Reduces CPU work on all presets. Turn off if graphics appear incorrect."
    }

    if ($profile -eq "performance") {
        $controls.msaa.SelectedIndex = 0
        $controls.vr_scale.SelectedIndex = 0
        $controls.msaa.Enabled = $false
        $controls.vr_scale.Enabled = $false
    }
    $capValues = @($caps | ForEach-Object { [string]$_ })
    $capNames = @($caps | ForEach-Object { if ($_ -eq 60) { "60 FPS (recommended)" } else { "$_ FPS" } })
    $controls.fps = Add-OptionChoice $pages.Headset $pending @{
        Key = "fps"; Label = "Frame-rate cap"; Default = "60"; Values = $capValues; Names = $capNames
        Help = "Start at 60 FPS. For an Index, pair it with 120 Hz in SteamVR."
    } 12

    $fovValues = @(70, 75, 80, 85, 90, 95, 100 | ForEach-Object { [string]$_ })
    $fovReference = if ((Setting "fov_of" "headset") -eq "psvr") { "the original PSVR view" } else { "your headset's view" }
    $controls.fov = Add-OptionChoice $pages.Headset $pending @{
        Key = "fov"; Label = "Field of view"; Default = "100"; Values = $fovValues
        Names = @($fovValues | ForEach-Object { "$_%" })
        Help = "100% uses $fovReference. Lower settings add a dark border."
    } 84

    $controls.loading_panel_distance = Add-OptionChoice $pages.Headset $pending @{
        Key = "loading_panel_distance"; Label = "Loading screen distance"; Values = @("", "0", "3", "6", "9")
        Names = @("Default (9 meters)", "Original (game depth)", "3 meters", "6 meters", "9 meters")
        Help = "Original uses the game's stereo depth. The other options set a fixed distance."
    } 156

    $controls.pacing_diagnostics = Add-OptionToggle $pages.Headset $pending "pacing_diagnostics" "Log OpenXR frame cadence every 10 seconds" "0" 234
    if ($supportsUSOptions) {
        $controls.early_gpu_submit = Add-OptionToggle $pages.Headset $pending "early_gpu_submit" `
            "Send work to the GPU earlier (experimental)" "0" 268
        $controls.early_gpu_submit.AccessibleDescription = "May improve frame pacing. Disable if stutters increase."
    }
    $windowsLanguage = Get-LanguageName ([System.Globalization.CultureInfo]::CurrentUICulture.Name)
    $controls.language = Add-OptionChoice $pages.Game $pending @{
        Key = "language"; Label = "Game language"; Default = "windows"; Values = @("windows") + $gameLanguages
        Names = @("Windows ($windowsLanguage)") + @($gameLanguages | ForEach-Object { Get-LanguageName $_ })
        Help = "Uses your Windows language by default."
    } 12
    if ($supportsLogoSkip) {
        $controls.skip_intro = Add-OptionToggle $pages.Game $pending "skip_intro" "Skip opening logos" "0" 84
    }
    $menuY = if ($supportsLogoSkip) { 118 } else { 84 }
    if ($supportsUSOptions) {
        $loading = Add-OptionToggle $pages.Game $pending "enhanced_loading" "Enhanced loading screens" "1" $menuY
        $loading.Width = 404
        $controls.enhanced_loading = $loading
        Add-LoadingGuide $pages.Game 432 ($menuY + 4)
        Add-OptionText $pages.Game "Clear this option to restore the original loading screens and timing." ($menuY + 27) 516 24
        if (-not $supportsLoading) {
            $loading.Checked = $false
            $loading.Text = "Enhanced loading screens (setup required)"
            $loading.Add_CheckedChanged({
                if ($this.Checked -and -not $this.Tag) {
                    if (Install-LoadingOverlay $form $gameFolder) {
                        $this.Tag = $true
                        $this.Text = "Enhanced loading screens"
                    } else {
                        $this.Checked = $false
                    }
                }
            })
        }
        $menuY += 56
        if ($supportsRecital) {
            $fix = Add-OptionToggle $pages.Game $pending "recital_fix" "Fix duplicate character in recital" "0" $menuY
            $controls.recital_fix = $fix
            if (-not (Test-RecitalOverlay $gameFolder)) {
                $fix.Checked = $false
                $fix.Text = "Fix duplicate character in recital (setup required)"
                $fix.Add_CheckedChanged({
                    if ($this.Checked -and -not $this.Tag) {
                        if (Install-RecitalOverlay $form $gameFolder) {
                            $this.Tag = $true
                            $this.Text = "Fix duplicate character in recital"
                        } else {
                            $this.Checked = $false
                        }
                    }
                })
            }
            $menuY += 34
        }
    }
    $controls.menu = Add-OptionToggle $pages.Game $pending "menu" "Show the launcher at startup" "1" $menuY
    if ($supportsUSOptions) {
        $cacheY = $menuY + 34
        $controls.vk_driver_cache = Add-OptionToggle $pages.Game $pending "vk_driver_cache" `
            "Reuse graphics cache" "1" $cacheY
        $cacheHelp = "Can reduce graphics hitches when you revisit a scene after relaunching."
        $controls.vk_driver_cache.AccessibleDescription = $cacheHelp
        Add-OptionText $pages.Game $cacheHelp ($cacheY + 28) 516 32
    }

    $view = Add-OptionChoice $pages["Desktop mirror"] $pending @{
        Key = "desktop_view"; Label = "View mode"; Default = (Get-DesktopView)
        Values = @("stereo", "spectator", "combined", "off")
        Names = @("Both eyes", "Single eye (spectator)", "Combined eyes (spectator)", "Off while in VR")
        Help = "Off skips the mirror on headset frames. The desktop window stays open."
    } 12
    $crop = Add-OptionToggle $pages["Desktop mirror"] $pending "desktop_crop" "Crop top and bottom to fill the window" "0" 84
    $updateCrop = { $crop.Enabled = (Get-OptionValue $view) -in @("spectator", "combined") }
    $view.Add_SelectedIndexChanged($updateCrop)
    & $updateCrop
    if ($profile -eq "performance") {
        $view.SelectedIndex = [array]::IndexOf($view.Tag, "off")
        $view.Enabled = $false
        $crop.Enabled = $false
    }
    $controls.desktop_view = $view
    $controls.desktop_crop = $crop

    Add-OptionText $form "Play saves your choices." 384 300 24
    $done = New-Object System.Windows.Forms.Button
    $done.Text = "Done"
    $done.DialogResult = [System.Windows.Forms.DialogResult]::OK
    $done.SetBounds(394, 378, 86, 32)
    $form.Controls.Add($done)
    $form.AcceptButton = $done
    $cancel = New-Object System.Windows.Forms.Button
    $cancel.Text = "Cancel"
    $cancel.DialogResult = [System.Windows.Forms.DialogResult]::Cancel
    $cancel.SetBounds(490, 378, 86, 32)
    $form.Controls.Add($cancel)
    $form.CancelButton = $cancel

    $before = @{}
    foreach ($key in $controls.Keys) { $before[$key] = Get-OptionValue $controls[$key] }
    try {
        if ((Show-Form $form) -ne [System.Windows.Forms.DialogResult]::OK) { return }
        foreach ($key in $controls.Keys) {
            $value = Get-OptionValue $controls[$key]
            if ($value -ne $before[$key] -or ($key -in @("enhanced_loading", "recital_fix") -and $controls[$key].Tag)) {
                $pending[$key] = $value
            }
        }
    } finally { $form.Dispose() }
}

function Show-Menu([hashtable]$info, [bool]$supportsLogoSkip = $false, [bool]$supportsLoading = $false) {
    $supportsRenderProfiles = Test-VerifiedDeracineBuild $info["TITLE_ID"] $info["APP_VER"]
    $artPath = Join-Path $root "docs\screenshots\deracine_vr_gameplay.jpg"
    $image = $null
    if ([System.IO.File]::Exists($artPath)) {
        try { $image = [System.Drawing.Image]::FromFile($artPath) } catch {}
    }
    $width = if ($null -ne $image) { 596 } else { 324 }
    $height = if ($supportsRenderProfiles -or $null -ne $image) { 238 } else { 140 }
    $form = New-LauncherDialog "Déraciné PC VR" $width $height
    $form.Name = "playMenu"
    $form.KeyPreview = $true
    $form.Add_KeyDown({
        if ($_.KeyCode -eq [System.Windows.Forms.Keys]::Escape) {
            $form.DialogResult = [System.Windows.Forms.DialogResult]::Cancel
        }
    })

    $title = New-Object System.Windows.Forms.Label
    $title.Text = "Déraciné"
    $title.Font = New-Object System.Drawing.Font("Segoe UI Semibold", 23)
    $title.SetBounds(24, 20, 286, 46)
    $form.Controls.Add($title)
    if ($null -ne $image) {
        $art = New-Object System.Windows.Forms.PictureBox
        $art.Image = $image
        $art.SizeMode = "Zoom"
        $art.SetBounds(324, 24, 248, 140)
        $form.Controls.Add($art)
    }

    if ($supportsRenderProfiles) {
        $label = New-Object System.Windows.Forms.Label
        $label.Text = "Graphics preset"
        $label.SetBounds(24, 77, 286, 22)
        $form.Controls.Add($label)
        $graphics = New-Object System.Windows.Forms.ComboBox
        $graphics.Name = "graphics"
        $graphics.AccessibleName = "Graphics preset"
        $graphics.DropDownStyle = "DropDownList"
        $profiles = @("default", "balanced", "quality", "performance")
        $graphics.Items.AddRange(@("Default", "Balanced (recommended)", "Quality", "Performance (experimental)"))
        $graphics.SelectedIndex = [array]::IndexOf($profiles, (Get-RenderProfile $info["TITLE_ID"] $info["APP_VER"]))
        $graphics.SetBounds(24, 102, 274, 27)
        $form.Controls.Add($graphics)
        $detail = New-Object System.Windows.Forms.Label
        $detail.Name = "presetDetail"
        $detail.SetBounds(24, 137, 274, 40)
        $form.Controls.Add($detail)
        $descriptions = @("Uses the game's own render settings.", "200% render scale. A good starting point.", "300% render, 100% output. Try 75% output if GPU limited.", "200% render, 75% output, 2x MSAA limit. Mirror off in VR.")
        $updateDetail = { $detail.Text = $descriptions[$graphics.SelectedIndex] }
        $graphics.Add_SelectedIndexChanged($updateDetail)
        & $updateDetail
    }

    $pending = @{}
    $options = New-Object System.Windows.Forms.Button
    $options.Name = "openOptions"
    $options.Text = "Options"
    $options.SetBounds(24, $height - 51, 104, 32)
    $options.Add_Click({
        $profile = if ($supportsRenderProfiles) { $profiles[$graphics.SelectedIndex] } else { "default" }
        $ready = $supportsLoading -or ($supportsRenderProfiles -and
            (Test-LoadingOverlay (Join-Path $here "user") $gameFolder))
        Show-Options $pending $supportsLogoSkip $profile $supportsRenderProfiles $ready ($info["APP_VER"] -eq "01.00")
    })
    $form.Controls.Add($options)

    $play = New-Object System.Windows.Forms.Button
    $play.Name = "play"
    $play.Text = "Play"
    $play.SetBounds($width - 136, $height - 54, 112, 38)
    if (-not [System.Windows.Forms.SystemInformation]::HighContrast) {
        $form.BackColor = [System.Drawing.Color]::FromArgb(248, 246, 241)
        $options.UseVisualStyleBackColor = $true
        $play.UseVisualStyleBackColor = $false
        $play.FlatStyle = "Flat"
        $play.BackColor = [System.Drawing.Color]::FromArgb(44, 75, 62)
        $play.ForeColor = [System.Drawing.Color]::White
    }
    $play.DialogResult = [System.Windows.Forms.DialogResult]::OK
    $form.Controls.Add($play)
    $form.AcceptButton = $play
    $form.ActiveControl = $play

    try {
        if ((Show-Form $form) -ne [System.Windows.Forms.DialogResult]::OK) { return $false }
        if ($supportsRenderProfiles) { $pending.graphics = $profiles[$graphics.SelectedIndex] }
        Save-Settings $pending
        Read-Settings
        return $true
    } finally {
        $form.Dispose()
        if ($null -ne $image) { $image.Dispose() }
    }
}

$emulator = Join-Path $here "shadps4.exe"
try {
    $launchGate = Enter-Launcher $here
    Assert-GameClosed $emulator
    Read-Settings
} catch {
    if (!$NoMenu) { [void](Show-Box $_.Exception.Message 'OK' 'Warning') }
    Write-Error $_.Exception.Message
    exit 1
}
try {
if (-not [System.IO.File]::Exists($emulator)) {
    [void](Show-Box ("The emulator, shadps4.exe, is missing from`n" + $here + "`n`nExtract a Déraciné PCVR Windows build into its own folder. See the project README for build instructions.") "OK" "Error")
    exit 1
}
# (Never a dead end: whoever has installed it and is still told it is missing can go on, and
# Windows itself says so if a file really is not there.)
$missingRuntime = Get-MissingRuntime "" $here
if ($missingRuntime.Count -gt 0) {
    Say ("Of the Microsoft Visual C++ runtime, not found on this PC: " + ($missingRuntime -join ", ")) "Yellow"
    $answer = Show-Box ("The emulator needs the Microsoft Visual C++ runtime (64-bit), and this PC seems to lack it: " + ($missingRuntime -join ", ") + " not found.`n`nYes: download its installer from Microsoft. Run it, then start Play Deracine VR again.`nNo: it is installed, start the game all the same.`nCancel: quit.") "YesNoCancel" "Warning"
    if ($answer -eq "Yes") { Start-Process "https://aka.ms/vs/17/release/vc_redist.x64.exe" }
    if ($answer -ne "No") { exit 1 }
}

$game = Resolve-Game
if (-not $game) { exit 0 }
Say ("The game: " + $game)
$info = Get-GameInfo $game
$buildWarning = Get-GameBuildWarning $info
if ($buildWarning) { Say $buildWarning "Yellow" }
$gameFolder = [System.IO.Path]::GetDirectoryName($game)
if ((Test-DeracineTitle $info["TITLE_ID"]) -and -not [System.IO.File]::Exists([System.IO.Path]::Combine($gameFolder, "sce_module", "libc.prx"))) {
    [void](Show-Box ("This is not a complete copy of the game:`n" + $gameFolder + "`n`nParts that every copy has are missing (sce_module\libc.prx for one). A folder with only an update of the game in it looks like this: an update holds the files it changed and no more. Put the update's files over a copy of the whole game, or use the game without its update.") "OK" "Warning")
    exit 1
}
if ($gameFolder.Length + 1 + $longestInside -gt 259) {
    [void](Show-Box ("The game is in`n" + $gameFolder + "`n`nThat path is too long: some of the game's files have a path of more than 259 characters there, which the emulator cannot open, and the game would stop when it needs them. Move the folder somewhere with a shorter path, for example C:\Games\DeracinePCVR, and start again.") "OK" "Warning")
    exit 1
}

$supportsRenderProfiles = Test-VerifiedDeracineBuild $info["TITLE_ID"] $info["APP_VER"]
$supportsLoading = $supportsRenderProfiles -and (Test-LoadingOverlay (Join-Path $here "user") $gameFolder)
$supportsLogoSkip = $supportsRenderProfiles -and (Test-LogoOverlay (Join-Path $here "user"))
if (-not $NoMenu -and (Setting "menu" "1") -ne "0") {
    if (-not (Show-Menu $info $supportsLogoSkip $supportsLoading)) { exit 0 }
    # The player may have completed setup in Options during this launch.
    $supportsLoading = $supportsRenderProfiles -and (Test-LoadingOverlay (Join-Path $here "user") $gameFolder)
}
$renderProfile = Get-RenderProfile $info["TITLE_ID"] $info["APP_VER"]

# What the settings mean to the emulator.
# resolution: the width of an eye (1440 the console's; larger ones are the game's sizes grown,
# with the memory that takes). game: the console's sizes, chosen by the game itself.
$resolution = Setting "resolution" "2880"
$dynamic = (Setting "dynamic" "1") -ne "0"
if ($resolution -eq "game") {
    $env:SHADPS4_TITLE_RESOLUTION = "title"
} else {
    $width = 0
    if (-not [int]::TryParse($resolution, [ref]$width)) { $width = 2880 }
    # (The console's other sizes, 816 to 1200, as they were offered before.)
    $smaller = @{ 816 = "3"; 960 = "4"; 1200 = "5" }
    if ($smaller.ContainsKey($width)) {
        $env:SHADPS4_TITLE_RESOLUTION = $smaller[$width]
    } else {
        $width = [math]::Max(1440, [math]::Min(4320, [int]([math]::Round($width / 8) * 8)))
        if ($width -gt 1440) { $env:SHADPS4_TITLE_EYE_WIDTH = "$width" }
        # Left to choose, the emulator draws smaller where the graphics card falls behind.
        if (-not $dynamic) { $env:SHADPS4_TITLE_RESOLUTION = "6" }
    }
}
$sharpen = Get-Sharpening $renderProfile
$env:SHADPS4_VR_SHARPEN = $sharpen
if ((Setting "aniso") -ne "") { $env:SHADPS4_FORCE_ANISO = Setting "aniso" }
$env:SHADPS4_VR_DESKTOP_VIEW = Get-DesktopView $renderProfile
$env:SHADPS4_VR_DESKTOP_CROP = $(if ((Setting "desktop_crop" "0") -eq "1") { "1" } else { "0" })
$msaa = Get-MsaaLimit $renderProfile
if ($msaa -ne "") { $env:SHADPS4_MAX_MSAA = $msaa }
$antialias = Setting "antialias"
if ($antialias -in @("0", "1")) { $env:SHADPS4_RESOLVE_AA = $antialias }
if ((Setting "hands" "1") -eq "0") { $env:SHADPS4_XR_HANDS = "0" }
if ((Setting "predict_ms") -ne "") { $env:SHADPS4_XR_PREDICT_MS = Setting "predict_ms" }
if ((Setting "stick_touchpad" "1") -eq "0") { $env:SHADPS4_STICK_TOUCHPAD = "0" }
if ((Setting "mic_gain") -ne "") { $env:SHADPS4_MIC_GAIN = Setting "mic_gain" }
if ((Setting "surround" "1") -eq "0") { $env:SHADPS4_VIRTUAL_SURROUND = "0" }
if ((Setting "real_time" "1") -eq "0") { $env:SHADPS4_TITLE_TIMESTEP = "0" }
$fovSetting = Setting "fov" "100"
if ($fovSetting -ne "100") { $env:SHADPS4_VR_FOV = $fovSetting }
# fov_of: what fov is a percent of. headset: what the headset being worn shows, all of it at 100
# (the emulator asks the headset as it starts). psvr: a PlayStation VR's, as the game was made.
if ((Setting "fov_of" "headset") -ne "psvr") { $env:SHADPS4_VR_FOV_OF = "headset" }
# fps: the most frames a second. (pace, the older way to say it: refreshes of the headset a
# frame is given, 1 or more.)
$env:SHADPS4_VR_FPS_CAP = Get-FrameCap
$env:SHADPS4_VR_REFRESH_RATE = "120"
if ((Setting "pacing_diagnostics" "0") -eq "1") { $env:SHADPS4_XR_PACING_DIAGNOSTICS = "1" }
$pace = Setting "pace" ""
if ($pace -eq "1") { $env:SHADPS4_VR_FASTEST_PACE = "1"; $env:SHADPS4_VR_FPS_CAP = "" } elseif ($pace -ne "" -and $pace -ne "2") { $env:SHADPS4_VR_PACE = $pace }
if ((Setting "headset" "1") -eq "0") { $env:SHADPS4_OPENXR = "0" }
if ((Setting "pause" "1") -eq "0") { $env:SHADPS4_XR_PAUSE = "0" }
if ((Setting "controllers" "1") -eq "0") { $env:SHADPS4_XR_CONTROLLERS = "0" }
if ((Setting "controller_hand" "right") -eq "left") { $env:SHADPS4_XR_PAD_HAND = "left" }
$env:SHADPS4_XR_WAIT = Setting "wait" "60"
$env:SHADPS4_CONSOLE_LANGUAGE = Get-GameLanguage
if ((Setting "turn") -ne "") { $env:SHADPS4_VR_TURN = Setting "turn" }
if ((Setting "move_pitch") -ne "") { $env:SHADPS4_MOVE_PITCH = Setting "move_pitch" }
if ((Setting "move_y") -ne "") { $env:SHADPS4_MOVE_Y = Setting "move_y" }
if ((Setting "move_z") -ne "") { $env:SHADPS4_MOVE_Z = Setting "move_z" }
if ((Setting "move_x") -ne "") { $env:SHADPS4_MOVE_X = Setting "move_x" }
if ((Setting "swap_hands") -ne "") { $env:SHADPS4_SWAP_HANDS = Setting "swap_hands" }
foreach ($pair in $extraEnv) {
    $at = $pair.IndexOf("=")
    if ($at -ge 1) { Set-Item -Path ("Env:" + $pair.Substring(0, $at)) -Value $pair.Substring($at + 1) }
}
Set-RenderProfile $renderProfile
Set-GraphicsOverrides
if ($renderProfile -eq "performance") {
    $env:SHADPS4_VR_SCALE = "0.75"
}
Set-GameOptimizations $supportsRenderProfiles
Set-LoadingOverlay $supportsLoading
Set-RecitalOverlay ($supportsRenderProfiles -and $info["APP_VER"] -eq "01.00") $gameFolder
$env:SHADPS4_DERACINE_SKIP_OPENING_LOGOS = if ($supportsLogoSkip -and (Setting "skip_intro" "0") -eq "1") {
    "1"
} else { $null }

# Synchronize graphics settings into user/config.json
$cfgPath = Join-Path $here "user\config.json"
if (Test-Path $cfgPath) {
    try {
        $cfgJson = Get-Content $cfgPath -Raw | ConvertFrom-Json
        $rbSetting = Setting "readbacks" "relaxed"
        $rbMode = if ($rbSetting -eq "precise" -or $rbSetting -eq "2") { 2 } elseif ($rbSetting -eq "disabled" -or $rbSetting -eq "0") { 0 } else { 1 }
        $changed = $false
        if ($null -ne $cfgJson.GPU.readbacks_mode -and $cfgJson.GPU.readbacks_mode -ne $rbMode) {
            $cfgJson.GPU.readbacks_mode = $rbMode
            $changed = $true
        }
        $copyGpuSetting = Setting "copy_gpu_buffers" "1"
        if ($copyGpuSetting -ne "") {
            $copyVal = ($copyGpuSetting -eq "1" -or $copyGpuSetting -eq "true")
            if ($cfgJson.GPU.copy_gpu_buffers -ne $copyVal) {
                $cfgJson.GPU.copy_gpu_buffers = $copyVal
                $changed = $true
            }
        }
        $rbLinear = (Setting "readback_linear_images" "0") -ne "0"
        if ($null -ne $cfgJson.GPU.readback_linear_images_enabled -and $cfgJson.GPU.readback_linear_images_enabled -ne $rbLinear) {
            $cfgJson.GPU.readback_linear_images_enabled = $rbLinear
            $changed = $true
        }
        if ($null -ne $cfgJson.GPU.vblank_frequency) {
            if ($cfgJson.GPU.vblank_frequency -ne 60) {
                $cfgJson.GPU.vblank_frequency = 60
                $changed = $true
            }
        }
        if ($null -ne $cfgJson.Vulkan.pipeline_cache_enabled -and $cfgJson.Vulkan.pipeline_cache_enabled) {
            $cfgJson.Vulkan.pipeline_cache_enabled = $false
            $changed = $true
        }
        if ($null -ne $cfgJson.Log.sync -and $cfgJson.Log.sync) {
            $cfgJson.Log.sync = $false
            $changed = $true
        }
        $logFilter = Setting "log_filter" "*:Warning Core.Vr:Info"
        if ($null -ne $cfgJson.Log.filter -and $cfgJson.Log.filter -ne $logFilter) {
            $cfgJson.Log.filter = $logFilter
            $changed = $true
        }
        if ($changed) {
            Write-AtomicText $cfgPath ($cfgJson | ConvertTo-Json -Depth 50) $false
        }
    } catch { Say "Config update failed. $($_.Exception.Message)" "Yellow" }
}

# --- what is there ----------------------------------------------------------------------------
Say "Déraciné - PC VR" "Cyan"
if ($renderProfile -ne "default") {
    Say ("Selected " + $renderProfile + " at " + $env:SHADPS4_DERACINE_RENDER_SCALE + "% game render scale.")
} elseif ($env:SHADPS4_TITLE_EYE_WIDTH) {
    Say ("Each eye up to " + $env:SHADPS4_TITLE_EYE_WIDTH + " x " + (EyeHeight ([int]$env:SHADPS4_TITLE_EYE_WIDTH)) + ", at most " + $env:SHADPS4_VR_FPS_CAP + " frames a second.")
}
$runtime = ""
if ($env:XR_RUNTIME_JSON) {
    $runtime = $env:XR_RUNTIME_JSON
} else {
    try { $runtime = (Get-ItemProperty 'HKLM:\SOFTWARE\Khronos\OpenXR\1' -ErrorAction Stop).ActiveRuntime } catch {}
}
if ($runtime -eq "") {
    Say "No OpenXR runtime is set up on this PC: the game will only show on the monitor." "Yellow"
    Say "For an Index, use SteamVR Settings > OpenXR > Set SteamVR as OpenXR Runtime."
    Say "For Virtual Desktop, use Streamer Options > OpenXR Runtime: VDXR."
} else {
    Say "OpenXR runtime: $runtime"
    if ($runtime -match "virtualdesktop") {
        $streamer = Get-Process "VirtualDesktop.Streamer" -ErrorAction SilentlyContinue
        if (-not $streamer) {
            $exe = Join-Path (Split-Path -Parent (Split-Path -Parent $runtime)) "VirtualDesktop.Streamer.exe"
            if (Test-Path $exe) {
                Say "Starting Virtual Desktop Streamer..."
                Start-Process $exe
            } else {
                Say "Virtual Desktop Streamer is not running: start it, then connect from the headset." "Yellow"
            }
        }
    }
}
Say ""
Get-VrInstructions $runtime | ForEach-Object { Say $_ }
if ($env:SHADPS4_OPENXR -ne "0" -and [int]$env:SHADPS4_XR_WAIT -gt 0) {
    Say ("The game waits up to " + $env:SHADPS4_XR_WAIT + " seconds for the headset before it starts on the monitor.")
}
Say "Hold OPTIONS for a second (or press the PS button) to reset the view."
Say "Where the game wants you to blow: into the headset's microphone, or hold the PS button and square"
Say "(X and Y together on VR controllers)."
Say "With VR controllers, or a gamepad that has no touchpad, the touchpad is on buttons:"
Say "  right trigger (R2): press it and hold (water, guns)"
Say "  right grip (R1): swipe forward (hook, throwing stars, chests)"
Say "  left trigger (L2): pull back, let go to shoot (the catapult at the end of a level)"
Say "  right stick: a finger on it, for anything else"
Say "Both sticks of VR controllers pressed in reset the view."
Say "Close the game's window to quit."
Say ""
# The emulator asks Windows for about 14 GB at once (the console's memory, and what the larger
# pictures take). Where Windows cannot promise that much, the emulator stops as it starts.
$memoryShort = $false
try {
    $spare = (Get-CimInstance Win32_OperatingSystem -ErrorAction Stop).FreeVirtualMemory * 1024.0
    if ($spare -lt 16GB) {
        $memoryShort = $true
        Say ("Windows has " + (Gigabytes $spare) + " of memory left to hand out, and the emulator asks for about 14 GB: if the game does not start, close other programs and start again.") "Yellow"
        Say ""
    }
} catch {}

# --- run --------------------------------------------------------------------------------------
$logDir = Join-Path $here "user\log"
$log = Join-Path $logDir "shad_log.txt"
New-Item -ItemType Directory -Force -Path $logDir | Out-Null
if (Test-Path $log) { Copy-Item $log (Join-Path $logDir "shad_log.prev.txt") -Force }

# (In this console, with what it prints kept out of the way: a window style given here would
# also be the game window's.)
Assert-GameClosed $emulator
$beforeBackup = Invoke-AutoCheckpoint
if ($beforeBackup -eq 'Failed' -and !$NoMenu) {
    if ((Show-Box 'Backup failed. Play without a new checkpoint?' 'YesNo' 'Warning' 'Button2') -ne 'Yes') { exit 1 }
}
$startedAt = Get-Date
$gameArgs = @("-g", "`"$game`"")
$titleId = if ($info.ContainsKey("TITLE_ID")) { $info["TITLE_ID"] } else { "CUSA11919" }
$patchFile = Join-Path $here "user\patches\$titleId.xml"
if (Test-Path $patchFile) {
    $gameArgs += @("-p", "`"$patchFile`"")
}
$shown = @{}
try { Write-SessionRecord 'Starting' $null 'Pending' } catch { Say $_.Exception.Message 'Yellow' }
$process = Start-Process -ErrorAction Stop -FilePath $emulator -ArgumentList $gameArgs -WorkingDirectory $here `
    -PassThru -NoNewWindow -RedirectStandardOutput (Join-Path $logDir "console.txt") `
    -RedirectStandardError (Join-Path $logDir "console-errors.txt")
# (Without this the exit code is not to be had later.)
$null = $process.Handle
$position = 0
$shown = @{}
# An assert says what failed on the line after its own ("Assertion Failed!" and then why).
$criticalGoesOn = $false
function Show-Log {
    if (-not (Test-Path $log)) { return }
    try {
        $stream = [System.IO.File]::Open($log, 'Open', 'Read', 'ReadWrite')
    } catch { return }
    try {
        if ($stream.Length -lt $script:position) { $script:position = 0 }
        [void]$stream.Seek($script:position, 'Begin')
        $reader = New-Object System.IO.StreamReader($stream)
        while ($true) {
            $line = $reader.ReadLine()
            if ($null -eq $line) { break }
            if ($script:criticalGoesOn) {
                $script:criticalGoesOn = $false
                if ($line.Length -gt 0 -and -not $line.StartsWith("[")) {
                    if (-not $shown.ContainsKey($line)) { $shown[$line] = 1; Say ("    " + $line) "Red" }
                    continue
                }
            }
            if ($line -match '^\[Core\.Vr\] <(Info|Warning)> \([^)]*\) \S+ (?:\w+: )?(.*)$') {
                $warning = $Matches[1] -eq "Warning"
                $text = $Matches[2]
                # The lines that repeat every few seconds only once in a while.
                if ($text -match '^(The title (has|now takes) the player|Hands:|Virtual headset connected)') { continue }
                if ($text -match '^Headset: the title delivered') {
                    $script:reports++
                    if (($script:reports % 6) -ne 1) { continue }
                }
                if ($text -match '^Controllers: standing in') {
                    if (($script:reports % 6) -ne 1) { continue }
                }
                if ($warning) { Say ("  " + $text) "Yellow" } else { Say ("  " + $text) }
            } elseif ($line -match '^\[Input\] <Info> \([^)]*\) \S+ (?:\w+: )?(Controller .*|The controller.s touchpad .*)$') {
                Say ("  " + $Matches[1])
            } elseif ($line -match '^\[Input\] <Warning> \([^)]*\) \S+ (?:\w+: )?(Controller .*)$') {
                Say ("  " + $Matches[1]) "Yellow"
            } elseif ($line -match '^\[Core\] <Info> \([^)]*\) \S+ (?:\w+: )?(CUSA\d+ in a build .*|The title draws at up to .*|The scene is drawn at .*|No larger picture .*|Frames are given .*|The console.s language: .*)$') {
                Say ("  " + $Matches[1])
            } elseif ($line -match '^\[Core\] <Warning> \([^)]*\) \S+ (?:\w+: )?(This build of CUSA\d+ .*)$') {
                Say ("  " + $Matches[1]) "Yellow"
            } elseif ($line -match '^\[Lib\.AudioIn\] <(Info|Warning)> \([^)]*\) \S+ (?:\w+: )?(Microphone: .*)$') {
                if ($Matches[1] -eq "Warning") { Say ("  " + $Matches[2]) "Yellow" } else { Say ("  " + $Matches[2]) }
            } elseif ($line -match '<Critical>.*?: (.*)$') {
                $text = $Matches[1]
                if (-not $shown.ContainsKey($text)) { $shown[$text] = 1; Say ("  ! " + $text) "Red" }
                $script:criticalGoesOn = $text.EndsWith("!")
            }
        }
        $script:position = $stream.Position
    } finally { $stream.Dispose() }
}
$reports = 0
while (-not $process.HasExited) {
    Start-Sleep -Milliseconds 700
    Show-Log
}
Show-Log
$afterBackup = 'Skipped'
$state = 'Crash'
if ($null -ne $process.ExitCode -and $process.ExitCode -eq 0) {
    $state = 'Normal'
    $afterBackup = Invoke-AutoCheckpoint
}
try { Write-SessionRecord $state $process.ExitCode $afterBackup } catch { Say $_.Exception.Message 'Yellow' }
Say ""
if ($null -ne $process.ExitCode -and $process.ExitCode -ne 0) {
    Say ("The emulator ended with code " + $process.ExitCode + ". Its log is $log") "Yellow"
    if (@($shown.Keys | Where-Object { $_ -match 'Device lost|DeviceLost' }).Count -gt 0) {
        Say "The graphics card stopped answering, and Windows started its driver again. That happens when the card has too much to do for too long, or runs out of its own memory: choose a smaller resolution in pc-vr/settings.txt, close other programs that use the graphics card, and keep its driver up to date."
    }
    if ($process.ExitCode -eq -1073741515) {
        Say "Windows could not find a file the emulator needs: most likely the Microsoft Visual C++ runtime (64-bit) is not installed. Its installer: https://aka.ms/vs/17/release/vc_redist.x64.exe"
    }
    if ($memoryShort -and ((Get-Date) - $startedAt).TotalSeconds -lt 30) {
        Say "It stopped as it started, and Windows was short of memory then (see above): close other programs and start again."
    }
    if ($NoMenu) { exit $process.ExitCode }
    Read-Host "Press Enter to close"
} else {
    Say "The game was closed."
    Start-Sleep -Seconds 2
}
} finally { $launchGate.Dispose() }
