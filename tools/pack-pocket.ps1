# Build a versioned offline copy for the direct game. The files are
# relative to the deployment folder, never to the user's entire domain.
[CmdletBinding()]
param()
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).Path
$source = Join-Path $root 'platform/web'
$output = Join-Path $root 'builds/web'
$art = @('manifest.webmanifest', 'app-192.png', 'app-512.png')
$fonts = @('LilitaOne-Regular.ttf','Barlow-SemiBold.ttf')
foreach ($name in $art) { Copy-Item -LiteralPath (Join-Path $source $name) -Destination $output }
foreach ($name in $fonts) { Copy-Item -LiteralPath (Join-Path $root "art/fonts/$name") -Destination $output }
Copy-Item -LiteralPath (Join-Path $source 'app-192.png') -Destination (Join-Path $output 'index.apple-touch-icon.png')
# PeerJS is needed only for Internet play. Keep it lazy.
$solo = @('index.html','index.js','index.wasm','index.pck','index.png','index.icon.png',
          'index.apple-touch-icon.png','index.audio.position.worklet.js','index.audio.worklet.js','wordmark.png')
$assets = [ordered]@{}
$sha = [Security.Cryptography.SHA256]::Create()
$encoding = [Text.UTF8Encoding]::new($false)
try {
    foreach ($name in ($solo + $art + $fonts)) {
        $file = [IO.File]::OpenRead((Join-Path $output $name))
        try { $assets[$name] = 'sha256-' + [Convert]::ToBase64String($sha.ComputeHash($file)) }
        finally { $file.Dispose() }
    }
    $template = [IO.File]::ReadAllText((Join-Path $source 'worker.js'))
    $values = ConvertTo-Json -Compress -InputObject $assets
    $worker = $template.Replace('/* DCO_ASSETS */ {}', $values)
    if ($worker -eq $template -or !$worker.Contains('DCO_REVISION')) { throw 'Missing offline manifest slot' }
    $id = [BitConverter]::ToString($sha.ComputeHash($encoding.GetBytes($worker))).Replace('-','').Substring(0,24)
    [IO.File]::WriteAllText((Join-Path $output 'sw.js'), $worker.Replace('DCO_REVISION',$id), $encoding)
} finally { $sha.Dispose() }
