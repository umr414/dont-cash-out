# The itch.io embed is only a link and an optional legacy backup tool.
# Keep the actual game at a single origin for installation and local saves.
[CmdletBinding()]
param([string]$Destination)
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).Path
if (!$Destination) { $Destination = Join-Path $root 'builds/DontCashOut-itch.zip' }
$Destination = [IO.Path]::GetFullPath($Destination)
[void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($Destination))
$files = @('platform/itch/index.html', 'platform/itch/ticket.png',
           'art/icons/wordmark.png', 'art/fonts/LilitaOne-Regular.ttf', 'art/fonts/lilita-OFL.txt')
foreach ($file in $files) {
    if (!(Get-Item -LiteralPath (Join-Path $root $file)).Length) { throw "Missing $file" }
}
Compress-Archive -LiteralPath ($files | ForEach-Object { Join-Path $root $_ }) -DestinationPath $Destination -Force
Get-FileHash -LiteralPath $Destination -Algorithm SHA256
