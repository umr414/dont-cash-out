[CmdletBinding()]
param(
    [string] $Godot = $(if ($env:GODOT) { $env:GODOT } else { 'godot' }),
    [string] $Sdk = $env:ANDROID_HOME,
    [string] $JavaHome = $env:JAVA_HOME
)
$ErrorActionPreference = 'Stop'
if (!$Sdk -or !$JavaHome) { throw 'Set ANDROID_HOME and JAVA_HOME or supply -Sdk and -JavaHome.' }
$root = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).Path
$output = Join-Path $root 'builds/android'
$tools = Join-Path $Sdk 'build-tools/36.1.0'
$java = Join-Path $JavaHome 'bin/java.exe'
$signer = Join-Path $tools 'lib/apksigner.jar'
$zipalign = Join-Path $tools 'zipalign.exe'
$aapt = Join-Path $tools 'aapt.exe'
foreach ($tool in @($java, $signer, $zipalign, $aapt)) {
    if (!(Test-Path -LiteralPath $tool -PathType Leaf)) { throw "Missing $tool" }
}
foreach ($key in 'PATH', 'USER', 'PASSWORD') {
    if (![Environment]::GetEnvironmentVariable("GODOT_ANDROID_KEYSTORE_RELEASE_$key")) {
        throw "Set GODOT_ANDROID_KEYSTORE_RELEASE_$key for your release keystore."
    }
}
$store = (Resolve-Path -LiteralPath $env:GODOT_ANDROID_KEYSTORE_RELEASE_PATH).Path
# Android 13+ can read the new certificate in the v3.1 block. Phones on
# older releases keep the original signer in the same APK. Fresh app IDs
# and developer builds can use just one signing key.
$rotation = @('DCO_PREVIOUS_STORE', 'DCO_PREVIOUS_PASSWORD', 'DCO_SIGNING_LINEAGE')
$given = @($rotation | Where-Object { [Environment]::GetEnvironmentVariable($_) })
$signArgs = @('--v4-signing-enabled', 'false')
if ($given.Count) {
    if ($given.Count -ne $rotation.Count) { throw 'The prior signer and lineage must be supplied together.' }
    $lineage = (Resolve-Path -LiteralPath $env:DCO_SIGNING_LINEAGE).Path
    $previous = (Resolve-Path -LiteralPath $env:DCO_PREVIOUS_STORE).Path
    $signArgs += @('--lineage', $lineage, '--rotation-min-sdk-version', '33',
                   '--ks', $previous, '--ks-pass', 'env:DCO_PREVIOUS_PASSWORD', '--next-signer')
}
$signArgs += @('--ks', $store, '--ks-key-alias', $env:GODOT_ANDROID_KEYSTORE_RELEASE_USER,
               '--ks-pass', 'env:GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD')
[void](New-Item -ItemType Directory -Force -Path $output)
$unsigned = Join-Path $output 'DontCashOut.unsigned.apk'
$aligned = Join-Path $output 'DontCashOut.aligned.apk'
$release = Join-Path $output 'DontCashOut.apk'
$staged = Join-Path $output 'DontCashOut.signed.apk'

function Invoke-CashOutAndroidExport {
    param([string[]] $Parameters)
    $log = & $Godot --headless --path $root @Parameters 2>&1
    $exit = $LASTEXITCODE
    if ($exit -or ($log | Select-String -Pattern 'SCRIPT ERROR|ERROR:|SHADER ERROR|Parse Error')) {
        $log | Write-Output
        throw "Android export failed with code $exit"
    }
}

# Sign after export so the password stays off the command line. Replace the
# previous release only after the new APK passes signature and alignment checks.
try {
    if (!(Test-Path -LiteralPath (Join-Path $root 'guest_web/index.pck.bytes'))) { throw 'Run tools/web.ps1 to build the LAN guest page first.' }
    Invoke-CashOutAndroidExport -Parameters @('--import')
    Invoke-CashOutAndroidExport -Parameters @('--export-release', 'Android', $unsigned)
    $entries = & $aapt list $unsigned
    if ($LASTEXITCODE) { throw 'Cannot inspect game package' }
    foreach ($asset in Get-ChildItem -LiteralPath (Join-Path $root 'guest_web') -Filter '*.bytes') {
        if ("assets/guest_web/$($asset.Name)" -notin $entries) { throw "Missing guest asset $($asset.Name)" }
    }
    foreach ($source in @('licenses', 'art/fonts')) {
        foreach ($notice in (Get-ChildItem -LiteralPath (Join-Path $root $source) -Filter '*.txt')) {
            if ("assets/$source/$($notice.Name)" -notin $entries) { throw "Missing $($notice.Name)" }
        }
    }
    & $zipalign -f -P 16 4 $unsigned $aligned
    if ($LASTEXITCODE) { throw 'Could not align APK' }
    & $java -jar $signer sign @signArgs --out $staged $aligned
    if ($LASTEXITCODE) { throw 'Signing failed' }
    & $java -jar $signer verify --verbose --print-certs $staged
    if ($LASTEXITCODE) { throw 'Signature check failed' }
    if ($given.Count) {
        & $java -jar $signer verify --min-sdk-version 24 --max-sdk-version 32 $staged
        if ($LASTEXITCODE) { throw 'Legacy signature check failed' }
        & $java -jar $signer verify --min-sdk-version 33 $staged
        if ($LASTEXITCODE) { throw 'Rotated signature check failed' }
    }
    & $zipalign -c -P 16 4 $staged
    if ($LASTEXITCODE) { throw 'Alignment check failed' }
    Move-Item -LiteralPath $staged -Destination $release -Force
    $digest = Get-FileHash -LiteralPath $release -Algorithm SHA256
    $checksum = $digest.Hash.ToLowerInvariant() + '  ' + (Split-Path -Leaf $release)
    Set-Content -LiteralPath "$release.sha256" -Value ($checksum + [char]10) -Encoding Ascii -NoNewline
    $digest
} finally {
    foreach ($file in @($unsigned, $aligned, $staged)) {
        if (Test-Path -LiteralPath $file -PathType Leaf) { Remove-Item -LiteralPath $file -Force }
    }
}
