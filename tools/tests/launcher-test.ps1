# Loads the functions of the PC launcher (pc-vr/launch.ps1), not its main flow, and tries the
# ones that look for the game on folder layouts made up for the purpose in build/launcher-test.
#   powershell -ExecutionPolicy Bypass -File tools/tests/launcher-test.ps1
$ErrorActionPreference = "Stop"
$top = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$launcher = Join-Path $top "pc-vr\launch.ps1"
Add-Type -AssemblyName System.Windows.Forms
$parseErrors = $null
$ast = [System.Management.Automation.Language.Parser]::ParseFile($launcher, [ref]$null, [ref]$parseErrors)
if ($parseErrors) { throw ($parseErrors -join "`n") }
foreach ($function in $ast.FindAll({ $args[0] -is [System.Management.Automation.Language.FunctionDefinitionAst] }, $false)) {
    . ([scriptblock]::Create($function.Extent.Text))
}
$unpackFolders = @(".u", ".unpacking")
$base = Join-Path $top "build\launcher-test"
if ([System.IO.Directory]::Exists($base)) { [System.IO.Directory]::Delete($base, $true) }
$failed = 0
function Check([string]$what, $got, $want) {
    if ("$got" -eq "$want") { Write-Host "ok    $what" } else { $script:failed++; Write-Host "FAIL  $what`n      got:  $got`n      want: $want" }
}
# Write only the fields the launcher reads, using a synthetic SFO with no game data.
function Make-Game([string]$folder, [bool]$withSfo, [string]$titleId = "CUSA11919", [string]$appVer = "01.00") {
    [void][System.IO.Directory]::CreateDirectory($folder)
    [System.IO.File]::WriteAllText((Join-Path $folder "eboot.bin"), "x")
    if (-not $withSfo) { return }

    $keys = @("TITLE_ID", "APP_VER", "TITLE")
    $values = @($titleId, $appVer, "Déraciné test fixture")
    $keyBytes = [System.Text.Encoding]::ASCII.GetBytes(($keys -join "`0") + "`0")
    $keyOffset = 20 + 16 * $keys.Count
    $dataOffset = $keyOffset + $keyBytes.Length
    $metadata = Join-Path $folder "sce_sys"
    [void][System.IO.Directory]::CreateDirectory($metadata)
    $writer = [System.IO.BinaryWriter]::new([System.IO.File]::Create((Join-Path $metadata "param.sfo")))
    try {
        $writer.Write([uint32]0x46535000)
        $writer.Write([uint32]0x101)
        $writer.Write([uint32]$keyOffset)
        $writer.Write([uint32]$dataOffset)
        $writer.Write([uint32]$keys.Count)
        $data = [System.Collections.Generic.List[byte]]::new()
        $keyIndex = 0
        for ($i = 0; $i -lt $keys.Count; $i++) {
            $bytes = [System.Text.Encoding]::UTF8.GetBytes($values[$i] + "`0")
            $writer.Write([uint16]$keyIndex)
            $writer.Write([uint16]0x0204)
            $writer.Write([uint32]$bytes.Length)
            $writer.Write([uint32]$bytes.Length)
            $writer.Write([uint32]$data.Count)
            $keyIndex += $keys[$i].Length + 1
            $data.AddRange($bytes)
        }
        $writer.Write($keyBytes)
        $writer.Write($data.ToArray())
    } finally { $writer.Dispose() }
}
# (`$flags`: what a package's header says it is, as its four bytes at 0x78: a game's own has
# 0x0A000000 there, an update of it 0x62300000.)
function Make-Package([string]$path, [string]$contentId, [int]$size, [uint32]$flags = 0x0A000000) {
    [void][System.IO.Directory]::CreateDirectory([System.IO.Path]::GetDirectoryName($path))
    $bytes = New-Object byte[] $size
    $bytes[0] = 0x7F; $bytes[1] = 0x43; $bytes[2] = 0x4E; $bytes[3] = 0x54
    [System.Text.Encoding]::ASCII.GetBytes($contentId).CopyTo($bytes, 0x40)
    $bytes[0x78] = [byte](($flags -shr 24) -band 0xFF); $bytes[0x79] = [byte](($flags -shr 16) -band 0xFF)
    [System.IO.File]::WriteAllBytes($path, $bytes)
}

# a: the plain layout
$g = "$base\a\games"; Make-Game "$g\CUSA11919" $true
Check "a  games\CUSA11919\eboot.bin" (Find-Game $g) "$g\CUSA11919\eboot.bin"
$info = Get-GameInfo "$g\CUSA11919\eboot.bin"
Check "a  param.sfo: serial" $info["TITLE_ID"] "CUSA11919"
Check "a  param.sfo: version" $info["APP_VER"] "01.00"
Check "a  param.sfo: name" $info["TITLE"] "Déraciné test fixture"

# b: a dump's folder inside a folder with brackets and spaces in its name
$g = "$base\b\games"; Make-Game "$g\[ABC] my dump (1)\CUSA11919-app0" $true
Check "b  two folders down, brackets in the name" (Find-Game $g) "$g\[ABC] my dump (1)\CUSA11919-app0\eboot.bin"

# c: prefer a recognized title ID over an unrelated game.
$g = "$base\c\games"; Make-Game "$g\Another" $true "CUSA00000"; Make-Game "$g\Zzz" $true
Check "c  prefers CUSA11919 among two" (Find-Game $g) "$g\Zzz\eboot.bin"

$g = "$base\c1\games"
foreach ($serial in @("CUSA10860", "CUSA09051", "CUSA11833")) {
    Make-Game "$g\$serial" $true $serial
    Check "c1 unrelated title $serial is unrecognized" (Test-DeracineTitle $serial) $false
}
Check "c1 automatic discovery skips unrelated games" (Find-Game $g) ""
Make-Game "$g\EU" $true "CUSA11747"
Check "c1 EU Déraciné can be discovered" (Find-Game $g) "$g\EU\eboot.bin"

$g = "$base\c4\games"
Make-Game "$g" $true "CUSA11919" "01.01"
Check "c4 a complete 01.01 build can be discovered" (Find-Game $g) "$g\eboot.bin"
$g = "$base\c5\games"
Make-Game "$g\EU" $true "CUSA11747"
Make-Game "$g\Update" $true "CUSA11919" "01.01"
Make-Game "$g\Nested\Base" $true
Check "c5 prefers the verified build over unverified copies" (Find-Game $g) "$g\Nested\Base\eboot.bin"
Check "The verified build has no compatibility warning" (Get-GameBuildWarning @{ TITLE_ID = "CUSA11919"; APP_VER = "01.00" }) ""
Check "The supported update has no compatibility warning" (Get-GameBuildWarning @{ TITLE_ID = "CUSA11919"; APP_VER = "01.01" }) ""
Check "An unknown US build reports its APP_VER" ((Get-GameBuildWarning @{ TITLE_ID = "CUSA11919"; APP_VER = "01.02" }) -like '*APP_VER 01.02*unverified*') $true
Check "The EU warning includes its title ID" ((Get-GameBuildWarning @{ TITLE_ID = "CUSA11747"; APP_VER = "01.00" }) -like '*CUSA11747*unverified*') $true
Check "An unrelated selection gets a warning" ((Get-GameBuildWarning @{ TITLE_ID = "CUSA10860"; APP_VER = "01.00" }) -like '*selected title ID is CUSA10860*') $true
Check "Missing metadata gets a warning" ((Get-GameBuildWarning @{}) -like '*could not identify*param.sfo*') $true

$g = "$base\c2\games"; Make-Game "$g\CUSA11919-UPDATE" $true; Make-Game "$g\Game\CUSA11919" $true
Check "c2 an update's folder is not the game" (Find-Game $g) "$g\Game\CUSA11919\eboot.bin"
$g = "$base\c3\games"; Make-Game "$g\CUSA11919-UPDATE" $true
Check "c3 an update's folder alone is no game" (Find-Game $g) ""

# d: only the leftovers of an unpacking (where it is done now, and inside the game's folder,
# where it was done before)
$g = "$base\d\games"; Make-Game "$g\CUSA11919\.unpacking\files\uroot" $true
Check "d  half-unpacked game is not taken" (Find-Game $g) ""
$g = "$base\d2\games"; Make-Game "$g\.u\uroot" $true
Check "d2 half-unpacked game beside the others is not taken" (Find-Game $g) ""

# e: packages
$g = "$base\e\games"
$package = "$g\CUSA11919\[ABC]-Some.Game-CUSA11919-TEST-(1.00+)-PS4.pkg"
Make-Package $package "UP9000-CUSA11919_00-DERACINETEST0000" 4096
Make-Package "$g\update.pkg" "UP9000-CUSA11919_00-DERACINETEST0000" 1024
Make-Package "$g\unrelated.pkg" "UP0000-CUSA10860_00-OTHER00000000000" 8192
[System.IO.File]::WriteAllText("$g\notapackage.pkg", ("x" * 300))
Check "e  no unpacked game" (Find-Game $g) ""
Check "e  the largest package, brackets in its name" (Find-Package $g).FullName $package
Check "e  content id" (Read-PackageId $package) "UP9000-CUSA11919_00-DERACINETEST0000"
Check "e  a file that is no package" (Read-PackageId "$g\notapackage.pkg") ""
Check "e  a game's package is not an update" (Test-UpdatePackage $package) $false
Check "e  a file that is no package is not an update" (Test-UpdatePackage "$g\notapackage.pkg") $false
Check "e  an EU Déraciné package is recognized" (Get-DeracinePackageTitle "EP9000-CUSA11747_00-DERACINETEST0000") "CUSA11747"

# e2: an update next to the game's package, and larger than it: the game's is taken
$g = "$base\e2\games"
Make-Package "$g\game.pkg" "UP9000-CUSA11919_00-DERACINETEST0000" 2048
Make-Package "$g\A-Update-v1.01.pkg" "UP9000-CUSA11919_00-DERACINETEST0000" 8192 0x62300000
Make-Package "$g\first-patch.pkg" "UP9000-CUSA11919_00-DERACINETEST0000" 4096 0x00100000
Make-Package "$g\patchgo.pkg" "UP9000-CUSA11919_00-DERACINETEST0000" 16384 0x00200000
Check "e2 an update says so" (Test-UpdatePackage "$g\A-Update-v1.01.pkg") $true
Check "e2 a first patch says so" (Test-UpdatePackage "$g\first-patch.pkg") $true
Check "e2 a PATCHGO package is an update" (Test-UpdatePackage "$g\patchgo.pkg") $true
Check "e2 the game's package before a larger update" (Find-Package $g).FullName "$g\game.pkg"
# e3: nothing but updates: the largest of them, which is then turned down for what it is
$g = "$base\e3\games"
Make-Package "$g\small.pkg" "UP9000-CUSA11919_00-DERACINETEST0000" 1024 0x62300000
Make-Package "$g\large.pkg" "UP9000-CUSA11919_00-DERACINETEST0000" 4096 0x62300000
Check "e3 only updates: the largest" (Find-Package $g).FullName "$g\large.pkg"

# f: too deep, and an empty or missing games folder
$g = "$base\f\games"; Make-Game "$g\1\2\3\4" $true
Check "f  four folders down is not looked at" (Find-Game $g) ""
Check "f  missing folder" (Find-Game "$base\nowhere") ""
Check "f  missing folder, package" (Find-Package "$base\nowhere") ""

# g: what a path given by the player turns into
$g = "$base\a\games"
Check "g  a folder" (Use-Path "$base\a") "$g\CUSA11919\eboot.bin"
Check "g  an eboot.bin" (Use-Path "$g\CUSA11919\eboot.bin") "$g\CUSA11919\eboot.bin"
Check "g  nothing there" (Use-Path "$base\a\nothing.bin") ""

$helpText = (Get-VrInstructions 'F:\steam\steamapps\common\SteamVR\steamxr_win64.json') -join "`n"
Check "Index Options uses a firm left trackpad press and release" ($helpText -match 'Index Options.*left trackpad firmly, then release') $true
Check "Quest Options uses the left Menu button" ($helpText -match 'Quest Touch Options.*left Menu button') $true
$script:settings = [ordered]@{}
Check "Desktop defaults to stereo" (Get-DesktopView) "stereo"
$script:settings = [ordered]@{ desktop_view = "spectator" }
Check "Spectator setting selects one eye" (Get-DesktopView) "spectator"
$script:settings = [ordered]@{ desktop_view = "off" }
Check "Mirror off is a valid saved mode" (Get-DesktopView) "off"
$script:settings = [ordered]@{ desktop_view = "unknown" }
Check "Unknown desktop view falls back to stereo" (Get-DesktopView) "stereo"
$script:settings = [ordered]@{ desktop_view = "combined"; desktop_crop = "1" }
Check "Combined setting selects both eyes" (Get-DesktopView) "combined"
foreach ($assignment in $ast.FindAll({ $args[0] -is [System.Management.Automation.Language.AssignmentStatementAst] }, $false)) {
    if ($assignment -is [System.Management.Automation.Language.AssignmentStatementAst] -and
        $assignment.Left.Extent.Text -in @('$env:SHADPS4_VR_DESKTOP_VIEW', '$env:SHADPS4_VR_DESKTOP_CROP')) {
        . ([scriptblock]::Create($assignment.Extent.Text))
    }
}
Check "Launcher exports combined view" $env:SHADPS4_VR_DESKTOP_VIEW "combined"
Check "Launcher exports crop enabled" $env:SHADPS4_VR_DESKTOP_CROP "1"
$script:settings = [ordered]@{}
foreach ($assignment in $ast.FindAll({ $args[0] -is [System.Management.Automation.Language.AssignmentStatementAst] }, $false)) {
    if ($assignment -is [System.Management.Automation.Language.AssignmentStatementAst] -and
        $assignment.Left.Extent.Text -eq '$env:SHADPS4_VR_DESKTOP_CROP') {
        . ([scriptblock]::Create($assignment.Extent.Text))
    }
}
Check "Launcher clears inherited crop by default" $env:SHADPS4_VR_DESKTOP_CROP "0"

foreach ($assignment in $ast.FindAll({ $args[0] -is [System.Management.Automation.Language.AssignmentStatementAst] }, $false)) {
    if ($assignment -is [System.Management.Automation.Language.AssignmentStatementAst] -and
        $assignment.Left.Extent.Text -in @('$widths', '$consoleHeights', '$caps', '$gameLanguages')) {
        . ([scriptblock]::Create($assignment.Extent.Text))
    }
}

# Sizes and frame rates offered.
Check "The console's smaller sizes keep their own shape" ((@(816, 960, 1200) | ForEach-Object { EyeHeight $_ }) -join ",") "870,1080,1280"
Check "Larger sizes keep the shape of 1440x1536" ((@(1440, 2880, 3600) | ForEach-Object { EyeHeight $_ }) -join ",") "1536,3072,3840"
Check "80 frames a second is offered (a Rift S refreshes at 80 Hz)" ($caps -contains 80) $true

# The Visual C++ runtime: looked for where a 64-bit program finds it, whatever PowerShell this is.
$runtimeFolder = Join-Path $base "system"
$besideFolder = Join-Path $base "beside"
[void][System.IO.Directory]::CreateDirectory($runtimeFolder)
[void][System.IO.Directory]::CreateDirectory($besideFolder)
$runtimeFiles = @("vcruntime140.dll", "vcruntime140_1.dll", "msvcp140.dll", "msvcp140_2.dll", "msvcp140_atomic_wait.dll")
Check "An empty system folder lacks all of the runtime" ((Get-MissingRuntime $runtimeFolder "") -join ",") ($runtimeFiles -join ",")
foreach ($name in $runtimeFiles) { if ($name -ne "vcruntime140_1.dll") { [System.IO.File]::WriteAllText((Join-Path $runtimeFolder $name), "x") } }
Check "The 32-bit runtime alone lacks the file that only exists in 64 bits" ((Get-MissingRuntime $runtimeFolder "") -join ",") "vcruntime140_1.dll"
[System.IO.File]::WriteAllText((Join-Path $besideFolder "vcruntime140_1.dll"), "x")
Check "A file next to the emulator counts" (Get-MissingRuntime $runtimeFolder $besideFolder).Count 0
$is64 = [Environment]::Is64BitProcess
Check "This PC's own runtime is found from this PowerShell (64-bit: $is64)" ((Get-MissingRuntime "" "") -join ",") ""
if ($is64) {
    Check "A 64-bit PowerShell hands over to no other" (Get-NativePowerShell) ""
} else {
    Check "A 32-bit PowerShell knows the 64-bit one to hand over to" ([System.IO.File]::Exists((Get-NativePowerShell))) $true
}

# The game's language.
$script:settings = [ordered]@{}
Check "The language is Windows' own unless one is set" (Get-GameLanguage) ([System.Globalization.CultureInfo]::CurrentUICulture.Name)
$script:settings = [ordered]@{ language = "windows" }
Check "language=windows is Windows' own" (Get-GameLanguage) ([System.Globalization.CultureInfo]::CurrentUICulture.Name)
$script:settings = [ordered]@{ language = "ja-JP" }
Check "A language that is set is the one asked for" (Get-GameLanguage) "ja-JP"
foreach ($assignment in $ast.FindAll({ $args[0] -is [System.Management.Automation.Language.AssignmentStatementAst] }, $false)) {
    if ($assignment -is [System.Management.Automation.Language.AssignmentStatementAst] -and
        $assignment.Left.Extent.Text -eq '$env:SHADPS4_CONSOLE_LANGUAGE') {
        . ([scriptblock]::Create($assignment.Extent.Text))
    }
}
Check "Launcher tells the emulator the language" $env:SHADPS4_CONSOLE_LANGUAGE "ja-JP"
Check "The game's 28 languages are offered" $gameLanguages.Count 28
Check "Each has a name" (@($gameLanguages | Where-Object { (Get-LanguageName $_) -eq "" -or (Get-LanguageName $_) -eq $_ }).Count) 0
$script:settings = [ordered]@{}
$SettingsFile = Join-Path $base 'menu-settings.txt'
Check "Default MSAA cap" (Get-MsaaLimit "default") "4"
Check "Balanced MSAA cap" (Get-MsaaLimit "balanced") "4"
Check "Quality MSAA cap" (Get-MsaaLimit "quality") "8"
$settings["msaa"] = "4"
Check "Quality preserves explicit four samples" (Get-MsaaLimit "quality") "4"
$settings["msaa"] = ""
Check "Quality preserves game choice" (Get-MsaaLimit "quality") ""
$settings["msaa"] = "preset"
Check "Quality restores eight samples" (Get-MsaaLimit "quality") "8"
Check "Render profile defaults to existing settings" (Get-RenderProfile "CUSA11919" "01.00") "default"
$settings["graphics"] = "balanced"
Check "Balanced profile is available on the supported base game" (Get-RenderProfile "CUSA11919" "01.00") "balanced"
Check "Balanced profile is available on the supported update" (Get-RenderProfile "CUSA11919" "01.01") "balanced"
Check "Render profile does not apply to an unknown US update" (Get-RenderProfile "CUSA11919" "01.02") "default"
Check "Render profile does not apply to the unverified EU edition" (Get-RenderProfile "CUSA11747" "01.00") "default"
$settings["graphics"] = "unknown"
Check "Unknown profile falls back to existing settings" (Get-RenderProfile "CUSA11919" "01.00") "default"
$env:SHADPS4_MAPPED_RANGE_CACHE = $null
$env:SHADPS4_DERACINE_QUALITY_POOL_RESERVE = $null
$env:SHADPS4_DEPTH_ALIAS_REUSE = $null
Set-RenderProfile "balanced"
Check "Balanced enables mapped range reuse" $env:SHADPS4_MAPPED_RANGE_CACHE "1"
$env:SHADPS4_MAPPED_RANGE_CACHE = $null
Check "Balanced uses 200 percent inside the game" $env:SHADPS4_DERACINE_RENDER_SCALE "200"
Check "Balanced uses 75 percent headset output" $env:SHADPS4_VR_SCALE "0.75"
Check "Balanced leaves the pool reserve disabled" ([bool]$env:SHADPS4_DERACINE_QUALITY_POOL_RESERVE) $false
Check "Balanced leaves depth image reuse disabled" $env:SHADPS4_DEPTH_ALIAS_REUSE $null
Set-RenderProfile "quality"
Check "Quality enables mapped range reuse" $env:SHADPS4_MAPPED_RANGE_CACHE "1"
$env:SHADPS4_MAPPED_RANGE_CACHE = "0"
Check "Quality uses 300 percent inside the game" $env:SHADPS4_DERACINE_RENDER_SCALE "300"
Check "Quality uses full headset output" $env:SHADPS4_VR_SCALE "1.0"
Check "Quality low sharpening" (Get-Sharpening "quality") "0.2"
Check "Balanced standard sharpening" (Get-Sharpening "balanced") "0.35"
$settings["sharpen"] = "0.35"
Check "Quality keeps an existing numeric value" (Get-Sharpening "quality") "0.35"
$settings["sharpen"] = ""
Check "Blank still means emulator sharpening" (Get-Sharpening "quality") "0.4"
$settings["sharpen"] = "preset"
Check "Restore preset sharpening" (Get-Sharpening "quality") "0.2"
$settings["vr_scale"] = "0.75"
Set-GraphicsOverrides
Check "Quality allows lower headset output" $env:SHADPS4_VR_SCALE "0.75"
$settings.Remove("vr_scale")
$settings.Remove("sharpen")
Check "Quality uses the tested 1 GiB pool reserve" $env:SHADPS4_DERACINE_QUALITY_POOL_RESERVE "1024"
Check "Quality enables depth image reuse" $env:SHADPS4_DEPTH_ALIAS_REUSE "1"
$env:SHADPS4_DERACINE_QUALITY_POOL_RESERVE = "256"
$env:SHADPS4_DEPTH_ALIAS_REUSE = "0"
Set-RenderProfile "quality"
Check "Quality respects mapped range opt-out" $env:SHADPS4_MAPPED_RANGE_CACHE "0"
$env:SHADPS4_MAPPED_RANGE_CACHE = $null
Check "Quality respects an existing reserve override" $env:SHADPS4_DERACINE_QUALITY_POOL_RESERVE "256"
Check "Quality respects a depth image reuse override" $env:SHADPS4_DEPTH_ALIAS_REUSE "0"
$env:SHADPS4_DEPTH_ALIAS_REUSE = $null
$root = $top
$here = $base
$env:SHADPS4_XR_2D_PANEL_DISTANCE_M = $null
$env:SHADPS4_VR_SCALE = $null
Set-RenderProfile "default"
Set-GraphicsOverrides
Check "Default leaves mapped range reuse off" $env:SHADPS4_MAPPED_RANGE_CACHE $null
Check "Default loading depth is 9 m" $env:SHADPS4_XR_2D_PANEL_DISTANCE_M "9"
Check "Default leaves headset output automatic" ([bool]$env:SHADPS4_VR_SCALE) $false
Check "Default leaves depth image reuse disabled" $env:SHADPS4_DEPTH_ALIAS_REUSE $null
$env:SHADPS4_XR_2D_PANEL_DISTANCE_M = "3"
Set-RenderProfile "balanced"
Set-GraphicsOverrides
Check "Balanced respects an explicit loading-depth environment override" $env:SHADPS4_XR_2D_PANEL_DISTANCE_M "3"
$env:SHADPS4_XR_2D_PANEL_DISTANCE_M = $null
Set-RenderProfile "quality"
Set-GraphicsOverrides
Check "Quality loading depth defaults to 9 m" $env:SHADPS4_XR_2D_PANEL_DISTANCE_M "9"
$env:SHADPS4_SHADER_DEPTH_ALIAS = $null
Set-RenderProfile "default"
Set-GameOptimizations $true
Check "Vulkan driver cache defaults to on" $env:SHADPS4_VK_DRIVER_CACHE "1"
Check "Shader depth copies apply to Default" $env:SHADPS4_SHADER_DEPTH_ALIAS "1"
$settings["vk_driver_cache"] = "0"
$env:SHADPS4_SHADER_DEPTH_ALIAS = "0"
Set-GameOptimizations $true
Check "An explicit cache opt-out is respected" ([bool]$env:SHADPS4_VK_DRIVER_CACHE) $false
Check "A shader copy diagnostic override is respected" $env:SHADPS4_SHADER_DEPTH_ALIAS "0"
$env:SHADPS4_SHADER_DEPTH_ALIAS = $null
Set-GameOptimizations $false
Check "An unverified build keeps its original depth-copy path" ([bool]$env:SHADPS4_SHADER_DEPTH_ALIAS) $false

Check "Missing loading assets leave original screens active" (Test-LoadingOverlay $base $base) $false
Set-LoadingOverlay $true
Check "Prepared loading screens default to enabled" $env:SHADPS4_DERACINE_LOADING "1"
Set-LoadingOverlay $false
Check "Missing assets clear inherited override" ([bool]$env:SHADPS4_DERACINE_LOADING) $false
Check "No overlay is available in an empty user folder" (Test-LogoOverlay $base) $false
$overlayFolder = Join-Path $base "logo-overlay"
[void][System.IO.Directory]::CreateDirectory($overlayFolder)
Set-Content (Join-Path $overlayFolder "gameproject-ps4_999_P.pak") "invalid test overlay"
Check "An incorrect overlay does not enable the logo option" (Test-LogoOverlay $base) $false

$script:settings = [ordered]@{}
Save-Setting "sharpen" "0.37"
Read-Settings
$script:action = "configure"
$script:visitOptions = $false
$script:cancelPlay = $false

$setup = New-LoadingSetupDialog
Check "Setup offers a guide before generating files" ($setup.Controls["loadingGuide"].Text) "Setup guide"
Check "Setup needs no external DLL selection" $setup.AcceptButton.Text "Set up"
Check "Escape cancels loading setup" $setup.CancelButton.DialogResult "Cancel"
Check "Setup initially focuses Cancel" $setup.ActiveControl.Text "Cancel"
foreach ($item in $setup.Controls) {
    Check "Setup fits $($item.Text)" $setup.ClientRectangle.Contains($item.Bounds) $true
}
$setup.Dispose()
$script:recitalReady = $false
$script:recitalCalls = 0
function Test-RecitalOverlay([string]$folder) { return $script:recitalReady }
function Install-RecitalOverlay($owner, [string]$folder) {
    $script:recitalCalls++
    $script:recitalReady = $script:recitalCalls -gt 1
    return $script:recitalReady
}
$env:SHADPS4_DERACINE_RECITAL = "1"
Set-RecitalOverlay $true $base
Check "Recital fix defaults off and clears inherited overrides" ([bool]$env:SHADPS4_DERACINE_RECITAL) $false
$settings["recital_fix"] = "1"
Set-RecitalOverlay $true $base
Check "Missing fix falls back to original scene" ([bool]$env:SHADPS4_DERACINE_RECITAL) $false
$script:recitalReady = $true
Set-RecitalOverlay $true $base
Check "Prepared and selected fix enables the overlay" $env:SHADPS4_DERACINE_RECITAL "1"
Set-RecitalOverlay $false $base
Check "Switching versions disables the overlay" ([bool]$env:SHADPS4_DERACINE_RECITAL) $false
$settings["recital_fix"] = "0"
Set-RecitalOverlay $true $base
Check "Unchecking the fix restores the original scene" ([bool]$env:SHADPS4_DERACINE_RECITAL) $false
$settings.Remove("recital_fix")
$script:recitalReady = $false
$script:setupCalls = 0
function Install-LoadingOverlay($owner, [string]$folder) {
    $script:setupCalls++
    return $script:setupCalls -gt 1
}

function Show-Form($form) {
    foreach ($control in $form.Controls) {
        Check "$($form.Name) fits $($control.Name) $($control.Text)" $form.ClientRectangle.Contains($control.Bounds) $true
    }
    if ($form.Name -eq "playMenu") {
        $graphics = $form.Controls["graphics"]
        Check "Play offers four graphics profiles" $graphics.Items.Count 4
        Check "Play uses Default for a fresh settings file" $graphics.SelectedIndex 0
        Check "Play exposes settings through Options" $form.Controls["openOptions"].Text "Options"
        Check "Play is the keyboard default" $form.AcceptButton.Name "play"
        Check "The startup screen keeps the frame-rate cap in Options" ($null -eq $form.Controls["fps"]) $true
        Check "The startup screen keeps the logo checkbox in Options" ($null -eq $form.Controls["skip_intro"]) $true
        if ($script:visitOptions) {
            $graphics.SelectedIndex = 2
            Check "Preset help updates when switching to Quality" $form.Controls["presetDetail"].Text "300% render, 100% output. Try 75% output if GPU limited."
            Show-Options $pending $supportsLogoSkip "quality" $supportsRenderProfiles $supportsLoading ($info.APP_VER -eq "01.00")
        }
        if ($script:cancelPlay) { return [System.Windows.Forms.DialogResult]::Cancel }
        return [System.Windows.Forms.DialogResult]::OK
    }

    Check "Options opens its own dialog" $form.Name "options"
    $tabs = $form.Controls | Where-Object { $_ -is [System.Windows.Forms.TabControl] }
    Check "Options groups controls by task" (($tabs.TabPages | ForEach-Object Text) -join ", ") "Graphics, Headset, Game, Desktop mirror, Backups"
    foreach ($page in $tabs.TabPages) {
        foreach ($control in $page.Controls) {
            Check "$($page.Text) fits $($control.Name) $($control.Text)" ($control.Right -lt $tabs.Width -and $control.Bottom -lt ($tabs.Height - 24)) $true
        }
    }

    $view = $form.Controls.Find("desktop_view", $true)[0]
    $crop = $form.Controls.Find("desktop_crop", $true)[0]
    $language = $form.Controls.Find("language", $true)[0]
    $fps = $form.Controls.Find("fps", $true)[0]
    $scale = $form.Controls.Find("vr_scale", $true)[0]
    $depth = $form.Controls.Find("loading_panel_distance", $true)[0]
    $fov = $form.Controls.Find("fov", $true)[0]
    $skip = @($form.Controls.Find("skip_intro", $true))
    $fix = @($form.Controls.Find("recital_fix", $true))
    Check "Only US 01.00 offers the recital fix" ($fix.Length -eq 1) ($supportsUSOptions -and $supportsRecital)
    if ($fix.Length) {
        Check "Recital fix starts unchecked" $fix[0].Checked $false
        $fix[0].Checked = $true
        Check "Declining recital setup restores checkbox" $fix[0].Checked $false
        $fix[0].Checked = $true
        Check "Successful recital setup enables checkbox" $fix[0].Checked $true
        $fix[0].Checked = $false
        $fix[0].Checked = $true
        Check "Rechecking reuses the prepared file" $script:recitalCalls 2
    }
    $loading = @($form.Controls.Find("enhanced_loading", $true))
    Check "Supported US games link the guide" ($form.Controls.Find("loadingGuide", $true).Length -eq 1) $supportsUSOptions
    Check "Supported US games offer enhanced loading" ($loading.Length -eq 1) $supportsUSOptions
    if ($supportsLoading) {
        Check "Enhanced screens start checked" $loading[0].Checked $true
        $loading[0].Checked = $false
    } elseif ($loading.Length -eq 1) {
        Check "Setup starts unchecked" $loading[0].Checked $false
        if ($script:setupCalls -eq 0) {
            $loading[0].Checked = $true
            Check "Declining setup restores the unchecked state" $loading[0].Checked $false
            $loading[0].Checked = $true
            Check "Successful setup checks the option" $loading[0].Checked $true
            $loading[0].Checked = $false
            $loading[0].Checked = $true
            Check "Setup runs only until successful" $script:setupCalls 2
        }
    }
    $early = @($form.Controls.Find("early_gpu_submit", $true))
    Check "Only supported games offer early submission" ($early.Length -eq 1) $supportsUSOptions
    if ($early.Length -eq 1) {
        Check "Early submission starts off" $early[0].Checked $false
        # WinForms assigns a TabPage its real bounds only after selection.
        $null = $tabs.Handle
        $tabs.SelectedTab = $early[0].Parent
        $tabs.PerformLayout()
        $page = $tabs.SelectedTab
        $cadence = $page.Controls.Find('pacing_diagnostics', $true)[0]
        Check "Headset tab selected" $page.Text "Headset"
        Check "Early submission fits the page" $page.ClientRectangle.Contains($early[0].Bounds) $true
        Check "Cadence and submission controls are separate" ($cadence.Bottom -lt $early[0].Top) $true
    }
    $sparse = @($form.Controls.Find("sparse_cache", $true))
    $color = @($form.Controls.Find("mirror_color", $true))
    Check "Color experiment only on supported games" ($color.Length -eq 1) $supportsUSOptions
    if ($supportsUSOptions) {
        Check "Color experiment starts off" $color[0].Checked $false
        Check "Color and memory options are separate" ($sparse[0].Bottom -lt $color[0].Top) $true
    }
    Check "Only supported games offer memory range reuse" ($sparse.Length -eq 1) $supportsUSOptions
    $driverCache = @($form.Controls.Find("vk_driver_cache", $true))
    Check "The supported game exposes the driver cache option" ($driverCache.Length -eq 1) $supportsUSOptions
    Check "Options offers four desktop modes" $view.Items.Count 4
    Check "Options names the off mode" $view.Items[3] "Off while in VR"
    $autoScale = if ($profile -eq "default") { "Automatic (game or configured size)" } elseif ($profile -eq "quality") { "Preset (100%)" } else { "Preset (75%)" }
    Check "Options describes the selected preset's automatic output" $scale.Items[0] $autoScale
    Check "Options explains the full scale reference" $scale.Items[2] "100% of game render size"
    Check "FOV uses the same control as the other headset options" ($fov -is [System.Windows.Forms.ComboBox]) $true
    Check "Options offers Windows language and the game's 28" $language.Items.Count 29
    $expectedMsaa = if ($profile -eq "quality") { "Preset (8 samples)" } else { "Preset (4 samples)" }
    Check "Options explains the active MSAA cap" $form.Controls.Find("msaa", $true)[0].SelectedItem $expectedMsaa
    Check "Original uses game depth" $depth.Items[1] "Original (game depth)"
    Check "Options names the 9 m default" $depth.Items[0] "Default (9 meters)"
    Check "Loading screen distance is grouped with headset options" $depth.Parent.Text "Headset"
    Check "Options retains custom sharpening" $form.Controls.Find("sharpen", $true)[0].SelectedItem "Custom (0.37)"
    if ($script:action -eq "configure") {
        Check "Options starts at 60 FPS" $fps.SelectedItem "60 FPS (recommended)"
        Check "Options starts with Windows language" $language.SelectedIndex 0
        Check "Options starts from the preset output scale" $scale.SelectedItem $autoScale
        Check "Both eyes disables desktop crop" $crop.Enabled $false
        $view.SelectedIndex = 1
        Check "Single eye enables desktop crop" $crop.Enabled $true
        $view.SelectedIndex = 3
        Check "Off disables desktop crop" $crop.Enabled $false
        Check "The off mode is staged as off" (Get-OptionValue $view) "off"
        $view.SelectedIndex = 2
        Check "Combined eyes enables desktop crop" $crop.Enabled $true
        $crop.Checked = $true
        $language.SelectedIndex = 1 + [array]::IndexOf($gameLanguages, "fr-FR")
        $fps.SelectedIndex = [array]::IndexOf($caps, 80)
        $scale.SelectedIndex = 2
        $depth.SelectedIndex = 1
        $fov.SelectedIndex = [array]::IndexOf($fov.Tag, "90")
        if ($skip.Length -gt 0) {
            Check "Logo skip starts unchecked" $skip[0].Checked $false
            $skip[0].Checked = $true
        }
        if ($driverCache.Length -gt 0) {
            Check "Vulkan driver cache starts checked" $driverCache[0].Checked $true
        }
        return [System.Windows.Forms.DialogResult]::OK
    }

    Check "Options restores existing output scale" $scale.SelectedItem "100% of game render size"
    Check "Options restores 80 FPS" $fps.SelectedItem "80 FPS"
    Check "Options restores French" $language.SelectedIndex (1 + [array]::IndexOf($gameLanguages, "fr-FR"))
    Check "Options restores combined eyes" $view.SelectedIndex 2
    Check "Options restores desktop crop" $crop.Checked $true
    Check "Options restores 90 percent field of view" $fov.SelectedItem "90%"
    $scale.SelectedIndex = 1
    $language.SelectedIndex = 0
    $view.SelectedIndex = 0
    Check "Switching back to both eyes disables crop" $crop.Enabled $false
    $crop.Checked = $false
    if ($skip.Length -gt 0) {
        Check "Options restores enabled logo skip" $skip[0].Checked $true
        $skip[0].Checked = $false
    }
    if ($driverCache.Length -gt 0) {
        Check "Options restores the enabled driver cache" $driverCache[0].Checked $true
        $driverCache[0].Checked = $false
    }
    if ($script:action -eq "cancel") { return [System.Windows.Forms.DialogResult]::Cancel }
    return [System.Windows.Forms.DialogResult]::OK
}

$beforeOptions = Get-Content $SettingsFile -Raw
$pending = @{}
Show-Options $pending
Check "Done stages the output scale" $pending["vr_scale"] "1.0"
Check "Done stages playback cap" $pending["fps"] "80"
Check "Done retains unrelated manual sharpening" $pending.ContainsKey("sharpen") $false
Check "Logo skip is absent without local support" $pending.ContainsKey("skip_intro") $false
Check "Done keeps the settings file untouched before Play" (Get-Content $SettingsFile -Raw) $beforeOptions

$script:action = "cancel"
Show-Options $pending
Check "Options Cancel preserves staged output scale" $pending["vr_scale"] "1.0"
Check "Options Cancel preserves staged mirror mode" $pending["desktop_view"] "combined"

$script:action = "configure"
$script:visitOptions = $true
$script:cancelPlay = $true
Check "Closing Play starts no game" (Show-Menu @{ TITLE_ID = "CUSA11919"; APP_VER = "01.00" } $true) $false
Check "Closing Play discards all staged changes" (Get-Content $SettingsFile -Raw) $beforeOptions

$script:cancelPlay = $false
Check "The updated game starts with the staged options" (Show-Menu @{ TITLE_ID = "CUSA11919"; APP_VER = "01.01" } $true $true) $true
Check "Play saves original loading preference" (Setting "enhanced_loading") "0"
Set-LoadingOverlay $true
Check "Disabling enhanced screens restores original presentation" ([bool]$env:SHADPS4_DERACINE_LOADING) $false
Check "Play saves Quality" (Setting "graphics") "quality"
Check "Play saves the logo setting" (Setting "skip_intro") "1"
Check "Play retains the default graphics cache" (Setting "vk_driver_cache" "1") "1"
Check "Play saves French" (Setting "language") "fr-FR"
Check "Play saves 80 FPS" (Setting "fps") "80"
Check "Forward the selected cap" (Get-FrameCap) "80"
$settings.fps = '2000'
Check "Reject unsupported cap" (Get-FrameCap) "60"
$settings.fps = '80'
Check "Play saves 90 percent field of view" (Setting "fov") "90"
Check "Play saves combined eyes" (Get-DesktopView) "combined"
Check "Play saves desktop crop" (Setting "desktop_crop") "1"

Set-RenderProfile "quality"
Set-GraphicsOverrides
Check "Options overrides the Quality output scale" $env:SHADPS4_VR_SCALE "1.0"
Check "Original loading depth overrides the 9 m default" $env:SHADPS4_XR_2D_PANEL_DISTANCE_M "0"
Check "Presentation options retain Quality's game render scale" $env:SHADPS4_DERACINE_RENDER_SCALE "300"
Set-GameOptimizations $true
Check "The launcher enables the Vulkan driver cache when requested" $env:SHADPS4_VK_DRIVER_CACHE "1"
Set-GameOptimizations $false
Check "The launcher disables the cache for other game builds" ([bool]$env:SHADPS4_VK_DRIVER_CACHE) $false

$script:action = "restore"
$pending = @{}
Show-Options $pending $true "default" $true
Check "Options can restore Windows language" $pending["language"] "windows"
Check "Options can disable crop again" $pending["desktop_crop"] "0"
Check "Options can disable logo skip again" $pending["skip_intro"] "0"
Check "Options can disable the driver cache again" $pending["vk_driver_cache"] "0"

$script:settings = [ordered]@{ graphics = 'performance'; msaa = '8' }
Check 'Performance suppresses the mirror' (Get-DesktopView 'performance') 'off'
Check 'Performance supported' (Get-RenderProfile 'CUSA11919' '01.00') 'performance'
Check 'Performance gated on unknown game' (Get-RenderProfile 'CUSA11747' '01.00') 'default'
Check 'Performance caps MSAA' (Get-MsaaLimit 'performance') '2'
Check 'Quality keeps manual MSAA' (Get-MsaaLimit 'quality') '8'
Set-RenderProfile 'performance'
Check 'Performance uses Balanced render size' $env:SHADPS4_DERACINE_RENDER_SCALE '200'
Check 'Performance headset output' $env:SHADPS4_VR_SCALE '0.75'
$source = Join-Path $base 'user\home'
$folder = Join-Path $base 'backups'
$save = Join-Path $source '1000\savedata\CUSA11919\SaveData'
[void][IO.Directory]::CreateDirectory($save)
Check 'Empty home skipped' (New-Checkpoint $source $folder) 'No save'
[IO.File]::WriteAllText("$save\MGS_GameData_0", 'chapter one')
$rejected = $false
try { New-Checkpoint $source $folder } catch { $rejected = $true }
Check 'Partial save rejected' $rejected $true
[IO.File]::WriteAllText("$save\MGS_SystemData", 'profile')
Check 'Archive verified' (New-Checkpoint $source $folder) 'Verified'
Check 'Duplicate skipped' (New-Checkpoint $source $folder) 'Unchanged'
Check 'Manual always saved' (New-Checkpoint $source $folder -Manual) 'Verified'
[IO.File]::WriteAllText("$folder\Automatic\private.zip", 'unmanaged')
foreach ($n in 2,3) {
    [IO.File]::WriteAllText("$save\MGS_GameData_0", "chapter $n")
    Check "Changed chapter $n" (New-Checkpoint $source $folder -Keep 1) 'Verified'
}
Check 'One managed ZIP' @(Get-AutomaticBackups "$folder\Automatic").Count 1
Check 'Manual retained' @(Get-ChildItem "$folder\Manual").Count 1
Check 'Unmanaged retained' ([IO.File]::Exists("$folder\Automatic\private.zip")) $true
$rejected = $false
try { New-Checkpoint $source "$folder\Automatic\private.zip" } catch { $rejected = $true }
Check 'Invalid destination refused' $rejected $true
$gate = Enter-Launcher $source
$rejected = $false
try { $other = Enter-Launcher $source } catch { $rejected = $true }
finally { $gate.Dispose() }
Check 'Concurrent launcher refused' $rejected $true
(Enter-Launcher $source).Dispose()
$env:SHADPS4_SPARSE_COPY_CACHE = $null
$settings.Remove('mirror_color')
Set-GameOptimizations $true
Check "Original headset colors by default" $env:SHADPS4_XR_MATCH_MIRROR_COLOR "0"
$settings['mirror_color'] = "1"
Set-GameOptimizations $true
Check "Color experiment opt-in" $env:SHADPS4_XR_MATCH_MIRROR_COLOR "1"
Set-GameOptimizations $false
Check "Unsupported title restores original colors" $env:SHADPS4_XR_MATCH_MIRROR_COLOR "0"
$settings.Remove('mirror_color')
$settings.Remove('early_gpu_submit')
$env:SHADPS4_FLUSH_DRAWS = $null
Set-GameOptimizations $true
Check "Default keeps the scheduler unchanged" ([bool]$env:SHADPS4_FLUSH_DRAWS) $false
$settings['early_gpu_submit'] = '1'
Set-GameOptimizations $true
Check "Early submission uses the tested limit" $env:SHADPS4_FLUSH_DRAWS '512'
Set-GameOptimizations $false
Check "Unknown build clears early submission" ([bool]$env:SHADPS4_FLUSH_DRAWS) $false
foreach ($value in '0','invalid') {
    $settings['early_gpu_submit'] = $value
    $env:SHADPS4_FLUSH_DRAWS = '512'
    Set-GameOptimizations $true
    Check "Clear early submission for $value" ([bool]$env:SHADPS4_FLUSH_DRAWS) $false
}
$settings.Remove('sparse_cache')
Set-GameOptimizations $true
Check "Sparse copy reuse starts off" ([bool]$env:SHADPS4_SPARSE_COPY_CACHE) $false
$env:SHADPS4_SPARSE_COPY_CACHE = 'verify'
Set-GameOptimizations $true
Check "Allow developer verification" $env:SHADPS4_SPARSE_COPY_CACHE 'verify'
foreach ($preset in 'default','balanced','quality') {
    $settings['sparse_cache'] = "1"
    Set-RenderProfile $preset
    Set-GameOptimizations $true
    Check "$preset supports sparse copy reuse" $env:SHADPS4_SPARSE_COPY_CACHE "1"
    Set-GameOptimizations $false
    Check "Clear sparse copy reuse on unsupported games" ([bool]$env:SHADPS4_SPARSE_COPY_CACHE) $false
}
$settings['sparse_cache'] = 'bad'
Set-GameOptimizations $true
Check "Invalid sparse cache flag disables reuse" $env:SHADPS4_SPARSE_COPY_CACHE "0"

$SettingsFile = "$base\atomic.txt"
[IO.File]::WriteAllText($SettingsFile, "# comment`r`nunknown=keep`r`nfps=40")
Save-Settings @{fps='60'; graphics='balanced'}
Check 'Atomic settings keep old file' ([IO.File]::ReadAllText("$SettingsFile.previous").EndsWith('fps=40')) $true
Check 'Preserve comments and keys' ([IO.File]::ReadAllText($SettingsFile).Contains("# comment`r`nunknown=keep")) $true
$rejected = $false
try { Save-Settings @{fps="90`ninvalid=1"} } catch { $rejected = $true }
Check 'Reject multiline settings' $rejected $true
Check 'Failed write preserved new settings' ([IO.File]::ReadAllText($SettingsFile).Contains('fps=60')) $true
[IO.File]::WriteAllText("$base\latest.json", '{"status":"Crash","runtime":"private","exitCode":-1}')
$xrSample = 'XR cadence: period_ns=8333333 fresh=600 reused=599 empty=1 failed=0 prediction_gaps=1 wait_total_ms=5500.12 worst_wait_ms=9.00 seconds=10.0000'
[IO.File]::WriteAllLines("$base\cadence.log", [string[]]@($xrSample, 'unrelated', $xrSample.Replace('10.0000','15.0000')))
$xrSummary = Get-CadenceSummary "$base\cadence.log" ([datetime]::MinValue)
Check 'Cadence counts complete reports' $xrSummary.xrReports 2
Check 'Cadence weights actual elapsed time' $xrSummary.xrFreshPerSecond 48
Check 'Cadence counts reused layers' $xrSummary.xrReused 1198
Check 'XR period is independent of requested game rate' $xrSummary.xrMinHz 120
[IO.File]::AppendAllLines("$base\cadence.log", [string[]]@($xrSample.Replace('8333333','6944400'), $xrSample.Replace('8333333','0')))
$xrMixed = Get-CadenceSummary "$base\cadence.log" ([datetime]::MinValue)
Check 'XR minimum ignores unspecified periods' $xrMixed.xrMinHz 120
Check 'XR maximum follows a refresh rate change' $xrMixed.xrMaxHz 144
Check 'Missing period still contributes its frames' $xrMixed.xrFresh 2400
Check 'Ignore stale cadence logs' ([bool](Get-CadenceSummary "$base\cadence.log" ([datetime]::MaxValue))) $false
Export-Session $base
Check 'Summary excludes private runtime path' ([IO.File]::ReadAllText("$base\share.json").Contains('private')) $false

[System.IO.Directory]::Delete($base, $true)
"failed: $failed"
if ($failed -gt 0) { exit 1 }
