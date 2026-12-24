# Verify the official Godot 4.8 x64 build before returning its executable path.
param([Parameter(Mandatory=$true)][string]$cache)
$ErrorActionPreference = 'Stop'
$name = 'Godot_v4.8-stable_win64.exe'
$hash = '8c7728414c31641c0ce9411dc0e00f2f06915890d7fbf94e63b6592379ee491c'
$zipHash = '77434f7784af1cdec189904028a8ba1fe491c101d95eed480f9fe09d960eb33c06bd1115b03f5ad70a644315973b869296eb1cc9b8be45940b0acce4a0dd9b7a'
$exe = (Join-Path $cache $name)
if (![IO.File]::Exists($exe)) {
    $stage = Join-Path $cache ([guid]::NewGuid().ToString())
    [void][IO.Directory]::CreateDirectory($stage)
    try {
        $zip = Join-Path $stage 'godot.zip'
        $ProgressPreference = 'SilentlyContinue'
        Invoke-WebRequest -UseBasicParsing -TimeoutSec 300 -Uri "https://github.com/godotengine/godot-builds/releases/download/4.8-stable/$name.zip" -OutFile $zip
        if ((Get-FileHash -LiteralPath $zip -Algorithm SHA512).Hash -ne $zipHash) { throw 'Godot download failed verification.' }
        Expand-Archive -LiteralPath $zip -DestinationPath $stage -Force
        try { [IO.File]::Move((Join-Path $stage $name),$exe) }
        catch [IO.IOException] { if (![IO.File]::Exists($exe)) { throw } }
    } finally { [IO.Directory]::Delete($stage,$true) }
}
if ((Get-FileHash -LiteralPath $exe).Hash -ne $hash) { throw "Godot verification failed. Remove $exe and retry." }
return $exe
