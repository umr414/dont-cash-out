[CmdletBinding()]
param(
    [Parameter()] [string] $Godot = $(if ($env:GODOT) { $env:GODOT } else { 'godot' }),
    [switch] $DebugBuild,
    [switch] $DevicePreview
)
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).Path
$output = Join-Path $root 'builds/web'
[void](New-Item -ItemType Directory -Force -Path $output)
Set-Content -LiteralPath (Join-Path $root 'builds/.gdignore') -NoNewline -Value ''
$target = Join-Path $output 'index.html'
$mode = if ($DebugBuild) { '--export-debug' } else { '--export-release' }

function Invoke-CashOutGodot {
    param([string[]] $Parameters)
    $log = & $Godot --headless --path $root @Parameters 2>&1
    $exit = $LASTEXITCODE
    $issues = $log | Select-String -Pattern 'SCRIPT ERROR|ERROR:|SHADER ERROR|Parse Error'
    if ($exit -or $issues) {
        $log | Write-Output
        throw "Godot operation failed with code $exit"
    }
}
Invoke-CashOutGodot -Parameters @('--import')
Invoke-CashOutGodot -Parameters @('--script', 'tests/rules.gd')
Invoke-CashOutGodot -Parameters @('--fixed-fps', '60', '--script', 'tests/dice.gd')
Invoke-CashOutGodot -Parameters @('--fixed-fps', '60', '--script', 'tests/roll_input.gd')
Invoke-CashOutGodot -Parameters @('--fixed-fps', '60', '--script', 'tests/practice.gd')
Invoke-CashOutGodot -Parameters @('--script', 'tests/layout.gd')
Invoke-CashOutGodot -Parameters @('--script', 'tests/nearby.gd')
Invoke-CashOutGodot -Parameters @('--script', 'tests/nearby_layout.gd')
Invoke-CashOutGodot -Parameters @('--script', 'tests/pass_play.gd')
Invoke-CashOutGodot -Parameters @('--script', 'tests/pass_layout.gd')
Invoke-CashOutGodot -Parameters @($mode, 'Web', $target)
$html = [IO.File]::ReadAllText($target)
foreach ($script in @('rooms','pocket')) {
    $marker = '/* DCO_' + $script.ToUpperInvariant() + ' */'
    if (!$html.Contains($marker)) { throw "Missing $script bridge in Web shell" }
    $html = $html.Replace($marker, [IO.File]::ReadAllText((Join-Path $root "platform/web/$script.js")))
}
if ($DevicePreview) {
    # Web storage is shared across paths, even on a separate Pages branch.
    $html = $html.Replace('dont-cash-out.wallet.v1','dont-cash-out.devices.wallet.v1')
    $html = $html.Replace('dont-cash-out.preview.wallet.v1','dont-cash-out.devices.wallet.v1')
    $html = $html.Replace('https://umr414.github.io/dont-cash-out/','https://umr414.github.io/dont-cash-out/devices/')
}
[IO.File]::WriteAllText($target,$html,[Text.UTF8Encoding]::new($false))
# This optional resource is only requested after an online room is chosen.
# The APK's local guest export intentionally excludes it.
Copy-Item -LiteralPath (Join-Path $root 'third_party/peerjs/peerjs.min.js') -Destination $output
Copy-Item -LiteralPath (Join-Path $root 'art/icons/wordmark.png') -Destination $output
[void](New-Item -ItemType Directory -Force -Path (Join-Path $output 'licenses'))
Get-ChildItem -LiteralPath (Join-Path $root 'licenses'), (Join-Path $root 'art/fonts') -Filter '*.txt' | Copy-Item -Destination (Join-Path $output 'licenses')
Set-Content -LiteralPath (Join-Path $output '.nojekyll') -NoNewline -Value ''
& (Join-Path $PSScriptRoot 'pack-pocket.ps1')
& (Join-Path $PSScriptRoot 'pack-guests.ps1')
Get-ChildItem -LiteralPath $output -Force -File | Select-Object Name,Length
