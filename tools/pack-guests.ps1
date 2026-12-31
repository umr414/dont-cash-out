# Only the Android export includes these precompressed, allowlisted assets.
# Keep the host independent of the public Pages deployment and the Internet.
[CmdletBinding()]
param()
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).Path
$source = Join-Path $root 'builds/web'
$output = Join-Path $root 'guest_web'
[void](New-Item -ItemType Directory -Force -Path $output)
foreach ($name in @('index.html','index.pck','index.js','index.wasm','index.png','index.icon.png',
        'index.apple-touch-icon.png','index.audio.worklet.js','index.audio.position.worklet.js','wordmark.png')) {
    $inputFile = [IO.File]::OpenRead((Join-Path $source $name))
    try {
        $outputFile = [IO.File]::Create((Join-Path $output "$name.bytes"))
        try {
            $gzip = [IO.Compression.GZipStream]::new($outputFile, [IO.Compression.CompressionLevel]::Optimal)
            try { $inputFile.CopyTo($gzip) } finally { $gzip.Dispose() }
        } finally { $outputFile.Dispose() }
    } finally { $inputFile.Dispose() }
}
