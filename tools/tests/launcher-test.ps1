# Loads the functions of the PC launcher (pc-vr/launch.ps1), not its main flow, and tries the
# ones that look for the game on folder layouts made up for the purpose in build/launcher-test.
#   powershell -ExecutionPolicy Bypass -File tools/tests/launcher-test.ps1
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
$madeFor = @("CUSA11919", "CUSA10860", "CUSA09051", "CUSA11833")
$base = Join-Path $top "build\launcher-test"
if ([System.IO.Directory]::Exists($base)) { [System.IO.Directory]::Delete($base, $true) }
$failed = 0
function Check([string]$what, $got, $want) {
    if ("$got" -eq "$want") { Write-Host "ok    $what" } else { $script:failed++; Write-Host "FAIL  $what`n      got:  $got`n      want: $want" }
}
# Write only the fields the launcher reads, using a synthetic SFO with no game data.
function Make-Game([string]$folder, [bool]$withSfo, [string]$titleId = "CUSA11919") {
    [void][System.IO.Directory]::CreateDirectory($folder)
    [System.IO.File]::WriteAllText((Join-Path $folder "eboot.bin"), "x")
    if (-not $withSfo) { return }

    $keys = @("TITLE_ID", "APP_VER", "TITLE")
    $values = @($titleId, "01.00", "Déraciné test fixture")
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

$g = "$base\c1\games"; Make-Game "$g\Another" $true "CUSA00000"; Make-Game "$g\Zzz" $true "CUSA10860"
Check "c1 param.sfo: alternate title ID" (Get-GameInfo "$g\Zzz\eboot.bin")["TITLE_ID"] "CUSA10860"
Check "c1 prefers CUSA10860 among two" (Find-Game $g) "$g\Zzz\eboot.bin"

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
[System.IO.File]::WriteAllText("$g\notapackage.pkg", ("x" * 300))
Check "e  no unpacked game" (Find-Game $g) ""
Check "e  the largest package, brackets in its name" (Find-Package $g).FullName $package
Check "e  content id" (Read-PackageId $package) "UP9000-CUSA11919_00-DERACINETEST0000"
Check "e  a file that is no package" (Read-PackageId "$g\notapackage.pkg") ""
Check "e  a game's package is not an update" (Test-UpdatePackage $package) $false
Check "e  a file that is no package is not an update" (Test-UpdatePackage "$g\notapackage.pkg") $false

# e2: an update next to the game's package, and larger than it: the game's is taken
$g = "$base\e2\games"
Make-Package "$g\game.pkg" "UP9000-CUSA11919_00-DERACINETEST0000" 2048
Make-Package "$g\A-Update-v1.04.pkg" "UP9000-CUSA11919_00-DERACINETEST0000" 8192 0x62300000
Make-Package "$g\first-patch.pkg" "UP9000-CUSA11919_00-DERACINETEST0000" 4096 0x00100000
Make-Package "$g\patchgo.pkg" "UP9000-CUSA11919_00-DERACINETEST0000" 16384 0x00200000
Check "e2 an update says so" (Test-UpdatePackage "$g\A-Update-v1.04.pkg") $true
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
$script:settings = [ordered]@{ desktop_view = "unknown" }
Check "Unknown desktop view falls back to stereo" (Get-DesktopView) "stereo"
$script:settings = [ordered]@{ desktop_view = "combined"; desktop_crop = "1" }
Check "Combined setting selects both eyes" (Get-DesktopView) "combined"
foreach ($assignment in $ast.EndBlock.Statements) {
    if ($assignment -is [System.Management.Automation.Language.AssignmentStatementAst] -and
        $assignment.Left.Extent.Text -in @('$env:SHADPS4_VR_DESKTOP_VIEW', '$env:SHADPS4_VR_DESKTOP_CROP')) {
        . ([scriptblock]::Create($assignment.Extent.Text))
    }
}
Check "Launcher exports combined view" $env:SHADPS4_VR_DESKTOP_VIEW "combined"
Check "Launcher exports crop enabled" $env:SHADPS4_VR_DESKTOP_CROP "1"
$script:settings = [ordered]@{}
foreach ($assignment in $ast.EndBlock.Statements) {
    if ($assignment -is [System.Management.Automation.Language.AssignmentStatementAst] -and
        $assignment.Left.Extent.Text -eq '$env:SHADPS4_VR_DESKTOP_CROP') {
        . ([scriptblock]::Create($assignment.Extent.Text))
    }
}
Check "Launcher clears inherited crop by default" $env:SHADPS4_VR_DESKTOP_CROP "0"

foreach ($assignment in $ast.EndBlock.Statements) {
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
foreach ($assignment in $ast.EndBlock.Statements) {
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
Check "Render profile defaults to existing settings" (Get-RenderProfile "CUSA11919" "01.00") "default"
$settings["graphics"] = "balanced"
Check "Balanced profile is available on the supported base game" (Get-RenderProfile "CUSA11919" "01.00") "balanced"
Check "Render profile does not apply to the update" (Get-RenderProfile "CUSA11919" "01.01") "default"
Check "Render profile does not apply to another edition" (Get-RenderProfile "CUSA10860" "01.00") "default"
$settings["graphics"] = "unknown"
Check "Unknown profile falls back to existing settings" (Get-RenderProfile "CUSA11919" "01.00") "default"
$env:SHADPS4_DERACINE_QUALITY_POOL_RESERVE = $null
Set-RenderProfile "balanced"
Check "Balanced uses 200 percent inside the game" $env:SHADPS4_DERACINE_RENDER_SCALE "200"
Check "Balanced leaves the pool reserve disabled" ([bool]$env:SHADPS4_DERACINE_QUALITY_POOL_RESERVE) $false
Set-RenderProfile "quality"
Check "Quality uses 300 percent inside the game" $env:SHADPS4_DERACINE_RENDER_SCALE "300"
Check "Quality uses the tested 1 GiB pool reserve" $env:SHADPS4_DERACINE_QUALITY_POOL_RESERVE "1024"
$env:SHADPS4_DERACINE_QUALITY_POOL_RESERVE = "256"
Set-RenderProfile "quality"
Check "Quality respects an existing reserve override" $env:SHADPS4_DERACINE_QUALITY_POOL_RESERVE "256"
$script:settings = [ordered]@{}
$script:menuAction = "choose"
function Show-Form($form) {
    $script:menuForm = $form
    $view = $form.Controls["desktopView"]
    $crop = $form.Controls["desktopCrop"]
    $language = $form.Controls["language"]
    foreach ($control in $form.Controls) {
        Check "Menu bounds contain $($control.Text) $($control.Name)" $form.ClientRectangle.Contains($control.Bounds) $true
    }
    Check "Menu offers three desktop modes" $view.Items.Count 3
    Check "Menu offers Windows' language and the game's 28" $language.Items.Count 29
    foreach ($control in $form.Controls) {
        if ($control -ne $language -and $control.Bounds.IntersectsWith($language.Bounds)) {
            Check "Language list overlaps $($control.Text) $($control.Name)" $true $false
        }
    }
    Check "Desktop view and crop controls do not overlap" $view.Bounds.IntersectsWith($crop.Bounds) $false
    $fps = $form.Controls["fps"]
    if ($script:menuAction -eq "choose") {
        Check "Menu defaults to 60 frames a second" $caps[$fps.SelectedIndex] 60
        $fps.SelectedIndex = [array]::IndexOf($caps, 80)
        Check "Menu defaults to Windows' language" $language.SelectedIndex 0
        $language.SelectedIndex = 1 + [array]::IndexOf($gameLanguages, "fr-FR")
        Check "Menu defaults to stereo" $view.SelectedIndex 0
        Check "Menu defaults to uncropped image" $crop.Checked $false
        Check "Stereo disables crop control" $crop.Enabled $false
        $view.SelectedIndex = 1
        Check "Single eye enables crop control" $crop.Enabled $true
        $view.SelectedIndex = 2
        Check "Combined eyes enable crop control" $crop.Enabled $true
        $crop.Checked = $true
        return [System.Windows.Forms.DialogResult]::OK
    }
    Check "Menu restores French" $language.SelectedIndex (1 + [array]::IndexOf($gameLanguages, "fr-FR"))
    Check "Menu restores 80 frames a second" $caps[$fps.SelectedIndex] 80
    if ($script:menuAction -eq "restore") { $language.SelectedIndex = 0 }
    Check "Menu restores combined eyes" $view.SelectedIndex 2
    Check "Menu restores crop" $crop.Checked $true
    $view.SelectedIndex = 0
    Check "Switching to stereo disables crop" $crop.Enabled $false
    $crop.Checked = $false
    if ($script:menuAction -eq "cancel") { return [System.Windows.Forms.DialogResult]::Cancel }
    return [System.Windows.Forms.DialogResult]::OK
}
Read-Settings
Check "Menu accepts combined eyes" (Show-Menu) $true
$script:menuForm.Dispose()
Check "Menu saves combined eyes" (Setting "desktop_view") "combined"
Check "Menu saves French" (Setting "language") "fr-FR"
Check "Menu saves crop" (Setting "desktop_crop") "1"
Check "Menu saves 80 frames a second" (Setting "fps") "80"
$script:menuAction = "cancel"
Check "Menu cancellation does not start game" (Show-Menu) $false
$script:menuForm.Dispose()
Read-Settings
Check "Cancel preserves combined eyes" (Get-DesktopView) "combined"
Check "Cancel preserves crop" (Setting "desktop_crop") "1"
$script:menuAction = "restore"
Check "Menu accepts stereo again" (Show-Menu) $true
$script:menuForm.Dispose()
Check "Menu saves stereo again" (Get-DesktopView) "stereo"
Check "Menu saves Windows' language again" (Setting "language") "windows"
Check "Menu saves uncropped image again" (Setting "desktop_crop") "0"

function Show-Form($form) {
    $script:menuForm = $form
    $graphics = $form.Controls["graphics"]
    Check "Menu offers Default, Balanced and Quality" $graphics.Items.Count 3
    Check "Menu initially selects Default graphics" $graphics.SelectedIndex 0
    Check "Preset menu has Graphics Options" $form.Controls["openGraphicsOptions"].Text "Graphics Options..."
    Check "Menu hides logo option without a local overlay" ($null -eq $form.Controls["skipIntro"]) $true
    foreach ($control in $form.Controls) {
        Check "Preset menu bounds contain $($control.Name) $($control.Text)" $form.ClientRectangle.Contains($control.Bounds) $true
    }
    $graphics.SelectedIndex = 2
    return [System.Windows.Forms.DialogResult]::OK
}
Check "Menu accepts Quality graphics" (Show-Menu $true) $true
$script:menuForm.Dispose()
Check "Menu saves the graphics selection" (Setting "graphics") "quality"

$env:SHADPS4_XR_2D_PANEL_DISTANCE_M = $null
Set-RenderProfile "default"
Set-GraphicsOverrides
Check "Default loading depth is 9 m" $env:SHADPS4_XR_2D_PANEL_DISTANCE_M "9"
$env:SHADPS4_XR_2D_PANEL_DISTANCE_M = "3"
Set-RenderProfile "balanced"
Set-GraphicsOverrides
Check "Balanced respects an explicit loading-depth environment override" $env:SHADPS4_XR_2D_PANEL_DISTANCE_M "3"
$env:SHADPS4_XR_2D_PANEL_DISTANCE_M = $null
Set-RenderProfile "quality"
Set-GraphicsOverrides
Check "Quality loading depth defaults to 9 m" $env:SHADPS4_XR_2D_PANEL_DISTANCE_M "9"

$script:settings["sharpen"] = "0.35"
$script:applyGraphics = $true
function Show-Form($form) {
    Check "Graphics Options opens its own dialog" $form.Name "graphicsOptions"
    foreach ($control in $form.Controls) {
        Check "Graphics dialog bounds contain $($control.Name) $($control.Text)" $form.ClientRectangle.Contains($control.Bounds) $true
    }
    Check "The loading-depth menu shows the 9 m default" $form.Controls["loading_panel_distance"].Items[0] "Default (9 meters)"
    $sharpen = $form.Controls["sharpen"]
    Check "Graphics Options preserves existing custom sharpening" $sharpen.SelectedItem "Custom (0.35)"
    $scale = $form.Controls["vr_scale"]
    if ($script:applyGraphics) {
        Check "Graphics Options starts from the preset scale" $scale.SelectedItem "Use preset"
        $scale.SelectedIndex = 2
        $form.Controls["loading_panel_distance"].SelectedIndex = 1
        return [System.Windows.Forms.DialogResult]::OK
    }
    Check "Graphics Options restores pending output scale" $scale.SelectedItem "100%"
    $scale.SelectedIndex = 1
    return [System.Windows.Forms.DialogResult]::Cancel
}
$pending = @{}
$beforeGraphics = Get-Content $SettingsFile -Raw
Show-GraphicsOptions $pending
Check "Apply stages the selected output scale" $pending["vr_scale"] "1.0"
Check "Applying unrelated settings retains manual sharpening" $pending.ContainsKey("sharpen") $false
Check "Apply does not write settings before Play" (Get-Content $SettingsFile -Raw) $beforeGraphics
$script:applyGraphics = $false
Show-GraphicsOptions $pending
Check "Graphics Cancel preserves staged output scale" $pending["vr_scale"] "1.0"
foreach ($key in $pending.Keys) { $script:settings[$key] = $pending[$key] }
Set-RenderProfile "quality"
Set-GraphicsOverrides
Check "Output scale overrides Quality's presentation scale" $env:SHADPS4_VR_SCALE "1.0"
Check "Original loading depth overrides the 9 m default" $env:SHADPS4_XR_2D_PANEL_DISTANCE_M "0"
Check "Presentation options retain Quality's game render scale" $env:SHADPS4_DERACINE_RENDER_SCALE "300"

Check "No overlay is available in an empty user folder" (Test-LogoOverlay $base) $false
$overlayFolder = Join-Path $base "logo-overlay"
[void][System.IO.Directory]::CreateDirectory($overlayFolder)
Set-Content (Join-Path $overlayFolder "gameproject-ps4_999_P.pak") "invalid test overlay"
Check "An incorrect overlay does not enable the logo option" (Test-LogoOverlay $base) $false

$script:logoMenuCancel = $false
function Show-Form($form) {
    $script:menuForm = $form
    $skip = $form.Controls["skipIntro"]
    Check "Logo option is visible with local support" ($null -ne $skip) $true
    Check "Logo option fits the launcher window" $form.ClientRectangle.Contains($skip.Bounds) $true
    if ($script:logoMenuCancel) {
        Check "Logo option restores the saved selection" $skip.Checked $true
        $skip.Checked = $false
        return [System.Windows.Forms.DialogResult]::Cancel
    }
    Check "Logo option is unchecked by default" $skip.Checked $false
    $skip.Checked = $true
    return [System.Windows.Forms.DialogResult]::OK
}
Check "Logo option can be enabled before Play" (Show-Menu $true $true) $true
$script:menuForm.Dispose()
Check "Play saves the logo option" (Setting "skip_intro") "1"
$script:logoMenuCancel = $true
Check "Closing the launcher cancels the logo choice" (Show-Menu $true $true) $false
$script:menuForm.Dispose()
Read-Settings
Check "Cancel preserves the original logo choice" (Setting "skip_intro") "1"

[System.IO.Directory]::Delete($base, $true)
"failed: $failed"
if ($failed -gt 0) { exit 1 }
