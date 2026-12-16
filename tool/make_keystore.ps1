# Creates the Play Store upload key and android\key.properties (both stay out of git).
# Run once: powershell -ExecutionPolicy Bypass -File tool\make_keystore.ps1
param(
    [string]$Keystore = (Join-Path $env:USERPROFILE 'keys\viki-upload.jks'),
    [securestring]$Password
)
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
$config = Join-Path $root 'android\key.properties'

foreach ($f in $Keystore, $config) {
    if (Test-Path $f) { throw "$f already exists. Nothing was changed." }
}

$keytool = @(
    (Get-Command keytool -ErrorAction SilentlyContinue | ForEach-Object { $_.Source })
    if ($env:JAVA_HOME) { Join-Path $env:JAVA_HOME 'bin\keytool.exe' }
    "$env:ProgramFiles\Android\Android Studio\jbr\bin\keytool.exe"
) | Where-Object { $_ -and (Test-Path $_) } | Select-Object -First 1
if (-not $keytool) {
    # Ask Flutter which JDK it builds with.
    $java = (flutter doctor -v | Select-String 'Java binary at: (.+)$').Matches | Select-Object -First 1
    if ($java) { $keytool = Join-Path (Split-Path $java.Groups[1].Value.Trim()) 'keytool.exe' }
}
if (-not $keytool -or -not (Test-Path $keytool)) { throw 'keytool not found. Install a JDK or set JAVA_HOME.' }

function ConvertTo-Text([securestring]$s) { (New-Object System.Net.NetworkCredential '', $s).Password }
if ($Password) {
    $text = ConvertTo-Text $Password
} else {
    $text = ConvertTo-Text (Read-Host 'New key password' -AsSecureString)
    if ($text -cne (ConvertTo-Text (Read-Host 'Repeat password' -AsSecureString))) { throw 'The passwords differ. Nothing was changed.' }
}
if ($text -notmatch '^[\x21-\x7E]{8,}$') { throw 'Use at least 8 characters: English letters, digits and symbols, no spaces.' }

New-Item -ItemType Directory -Force (Split-Path $Keystore) | Out-Null
$env:VIKI_KEY_PASSWORD = $text
try {
    & $keytool -genkeypair -keystore $Keystore -storetype PKCS12 -alias upload -keyalg RSA -keysize 4096 `
        -validity 10000 -dname 'CN=Emre Mumcu' '-storepass:env' VIKI_KEY_PASSWORD
    if ($LASTEXITCODE -ne 0) { throw 'keytool failed.' }
} finally {
    Remove-Item Env:VIKI_KEY_PASSWORD
}

$secret = $text.Replace('\', '\\')
[System.IO.File]::WriteAllLines($config, [string[]]@(
        "storeFile=$($Keystore.Replace('\', '/'))"
        "storePassword=$secret"
        'keyAlias=upload'
        "keyPassword=$secret"
    ))
Write-Host "Key:    $Keystore"
Write-Host "Config: $config"
Write-Host 'Back up the key file and its password somewhere safe.'
