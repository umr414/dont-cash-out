# Produce an HTML game archive with index.html at the root and forward slashes
# on Windows. Only the exported runtime and notices belong in this file.
[CmdletBinding()]
param()
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression.FileSystem
$builds = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '../builds')).Path
$source = Join-Path $builds 'web'
$destination = Join-Path $builds 'DontCashOut-Web.zip'
$staging = Join-Path $builds 'DontCashOut-Web.zip.tmp'
$files = @('index.html','index.js','index.wasm','index.pck','index.png','index.icon.png','peerjs.min.js',
    'index.apple-touch-icon.png','index.audio.position.worklet.js','index.audio.worklet.js','wordmark.png',
    'manifest.webmanifest','sw.js','app-192.png','app-512.png','LilitaOne-Regular.ttf','Barlow-SemiBold.ttf')
$licenses = Get-ChildItem -LiteralPath (Join-Path $source 'licenses') -File -Filter '*.txt'
if (!$licenses -or !(Test-Path -LiteralPath (Join-Path $source 'licenses/qr-generator.txt'))) {
    throw 'Export the Web game with tools/web.ps1 first.'
}
$files += @($licenses | ForEach-Object { 'licenses/' + $_.Name })
$stream = [IO.File]::Create($staging)
try {
    $archive = [IO.Compression.ZipArchive]::new($stream, [IO.Compression.ZipArchiveMode]::Create, $true)
    try {
        foreach ($name in $files) {
            $path = Join-Path $source $name
            if (!(Get-Item -LiteralPath $path).Length) { throw "Missing or empty file $name" }
            [void][IO.Compression.ZipFileExtensions]::CreateEntryFromFile($archive, $path, $name,
                [IO.Compression.CompressionLevel]::Optimal)
        }
    } finally { $archive.Dispose() }
} finally { $stream.Dispose() }
Move-Item -LiteralPath $staging -Destination $destination -Force
Get-FileHash -LiteralPath $destination -Algorithm SHA256
