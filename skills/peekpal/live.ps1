# Windows PowerShell 5.1. Run only verified Godot and the bundled inventory
# from a per-user cache, never from the workspace being observed.
$ErrorActionPreference = 'Stop'
if ($env:OS -ne 'Windows_NT' -or $env:PROCESSOR_ARCHITECTURE -ne 'AMD64') {
    throw 'Use 64-bit Windows PowerShell on Windows x64.'
}
$ollama = if ($args -contains '--ollama') { 'on' } else { 'off' }
$view = switch (($args -ne '--ollama') -join ' ') {
    '' { '' }
    { $_ -in 'plane','plan' } { 'plane' }
    'kart' { 'kart' }
    'voyage' { 'voyage' }
    { $_ -in 'live-type','living-type','live_type','living type','live type' } { 'live-type' }
    default { throw 'Choose plane, voyage, kart or live-type.' }
}

function LocalFolder($name, $optional = $false) {
    if ($optional -and !(Test-Path -LiteralPath $name)) {
        $path = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($name)
        if ($path -notmatch '^[A-Za-z]:\\') { throw 'Choose a local home.' }
        return $path.Replace('\','/')
    }
    $item = Get-Item -LiteralPath $name -Force
    if (!$item.PSIsContainer -or $item.FullName -notmatch '^[A-Za-z]:\\' -or
        [IO.DriveInfo]::new($item.FullName.Substring(0,3)).DriveType -ne 'Fixed') {
        throw 'Choose a local workspace and Codex home.'
    }
    for ($parent = $item; $parent; $parent = $parent.Parent) {
        if ($parent.Attributes -band [IO.FileAttributes]::ReparsePoint) { throw "Use the physical path for $name" }
    }
    return $item.FullName.Replace('\','/')
}

function Runtime($cache) {
    $name = 'Godot_v4.8-stable_win64.exe'
    $hash = '8c7728414c31641c0ce9411dc0e00f2f06915890d7fbf94e63b6592379ee491c'
    $zipHash = '77434f7784af1cdec189904028a8ba1fe491c101d95eed480f9fe09d960eb33c06bd1115b03f5ad70a644315973b869296eb1cc9b8be45940b0acce4a0dd9b7a'
    $exe = "$cache\$name"
    if (![IO.File]::Exists($exe)) {
        $stage = "$cache\$([guid]::NewGuid())"
        [void][IO.Directory]::CreateDirectory($stage)
        try {
            $zip = "$stage\godot.zip"
            $ProgressPreference = 'SilentlyContinue'
            Invoke-WebRequest -UseBasicParsing -TimeoutSec 300 -Uri "https://github.com/godotengine/godot-builds/releases/download/4.8-stable/$name.zip" -OutFile $zip
            if ((Get-FileHash -LiteralPath $zip -Algorithm SHA512).Hash -ne $zipHash) { throw 'Godot download failed verification.' }
            Expand-Archive -LiteralPath $zip -DestinationPath $stage -Force
            try { [IO.File]::Move("$stage\$name",$exe) }
            catch [IO.IOException] { if (![IO.File]::Exists($exe)) { throw } }
        } finally { [IO.Directory]::Delete($stage,$true) }
    }
    if ((Get-FileHash -LiteralPath $exe).Hash -ne $hash) { throw "Godot verification failed. Remove $exe and retry." }
    return $exe
}

function WaitViewer($process) {
    $until = [datetime]::UtcNow.AddSeconds(30)
    do {
        Start-Sleep -Milliseconds 200
        if ($process.HasExited) { throw "Viewer exited. Check $log" }
        if (![IO.File]::Exists($log) -or [IO.File]::Exists($request)) { continue }
        $lines = @(Get-Content -LiteralPath $log -Encoding UTF8)
        $state = $lines -match '^(watching|mixed|unavailable) \d+$' | Select-Object -Last 1
        $current = $lines -match '^view ' | Select-Object -Last 1
        if (!$state -or !$current -or ($view -and $current -ne "view $view")) { continue }
        $mode = $lines -match '^narrator ' | Select-Object -Last 1
        if (!$mode -or $mode -eq 'narrator checking') { continue }
        if ($state -eq 'mixed 0') { throw 'Paused. Two Codex accounts changed chats here in the last day.' }
        if ($state -like 'unavailable *') { throw 'Cannot read Codex or Claude Code sessions. Check access and use local, unlinked homes.' }
        if ($state -like 'mixed *') { Write-Warning 'Codex is paused due to two recent accounts. Claude Code continues.' }
        if ($ollama -eq 'on' -and $mode -eq 'narrator off') { Write-Warning 'Direct progress active. Check local Ollama.' }
        return "PeekPal watching $project - $($state.Split(' ')[1]) eligible sessions - $($current.Substring(5)) - Ollama $($mode.Substring(9))"
    } while ([datetime]::UtcNow -lt $until)
    throw "Viewer did not confirm. Check $log"
}

$project = LocalFolder (Get-Location).Path
if (!$env:CODEX_HOME) { $env:CODEX_HOME = "$env:USERPROFILE\.codex" }
if (!$env:CLAUDE_CONFIG_DIR) { $env:CLAUDE_CONFIG_DIR = "$env:USERPROFILE\.claude" }
if (!$env:PEEKPAL_HOME) { $env:PEEKPAL_HOME = "$env:USERPROFILE\.peekpal" }
$codex = LocalFolder $env:CODEX_HOME $true
$claude = LocalFolder $env:CLAUDE_CONFIG_DIR $true
$history = LocalFolder $env:PEEKPAL_HOME $true
if (![IO.Directory]::Exists($codex) -and ![IO.Directory]::Exists($claude)) { throw 'Found neither Codex nor Claude Code data.' }
$env:LC_ALL = 'C'
$env:GIT_NO_LAZY_FETCH = '1'
$env:GIT_TERMINAL_PROMPT = '0'
$env:PEEKPAL_GIT = $null
foreach ($git in @("$env:ProgramFiles\Git\cmd\git.exe","$env:LOCALAPPDATA\Programs\Git\cmd\git.exe")) {
    if ([IO.File]::Exists($git)) { $env:PEEKPAL_GIT = $git; break }
}
$bytes = [Text.Encoding]::UTF8.GetBytes(($project + [char]0 + $codex + [char]0 + $claude).ToLowerInvariant())
$key = [BitConverter]::ToString([Security.Cryptography.SHA256]::Create().ComputeHash($bytes)).Replace('-','').Substring(0,32)
$cache = "$env:LOCALAPPDATA\PeekPal"
$dir = "$cache\$key"
[void][IO.Directory]::CreateDirectory($dir)
$log = "$dir\viewer.log"
$request = "$dir\view.request"
$built = "$dir\app"
$until = [datetime]::UtcNow.AddSeconds(60)
do {
    try { $lock = [IO.File]::Open("$dir\launch.lock",'OpenOrCreate','Write','None') }
    catch [IO.IOException] { Start-Sleep -Milliseconds 200 }
} until ($lock -or [datetime]::UtcNow -gt $until)
if (!$lock) { throw 'PeekPal is still starting. Retry shortly.' }
try {
    $app = Runtime $cache
    $record = "$dir\process.txt"
    if ([IO.File]::Exists($record)) {
        $id, $started = [IO.File]::ReadAllLines($record)
        $viewer = Get-Process -Id $id -ErrorAction SilentlyContinue
        if ($viewer -and $viewer.Path -eq $app -and $viewer.StartTime.Ticks -eq $started) {
            [IO.File]::WriteAllText("$request.tmp",$(if ($view) { $view } else { 'focus' }))
            [IO.File]::Delete($request)
            [IO.File]::Move("$request.tmp",$request)
            WaitViewer $viewer
            return
        }
    }
    [IO.File]::Delete($request)
    [IO.File]::Delete($log)
    if ([IO.Directory]::Exists($built)) { [IO.Directory]::Delete($built,$true) }
    Copy-Item -LiteralPath $PSScriptRoot -Destination $built -Recurse -Force
    $compiler = "$env:SystemRoot\Microsoft.NET\Framework64\v4.0.30319\csc.exe"
    & $compiler /nologo /target:exe "/out:$dir\inventory.exe" "$built\inventory.cs"
    if ($LASTEXITCODE) { throw 'Could not build the Windows session reader.' }
    $env:PEEKPAL_INVENTORY = "$dir\inventory.exe"
    $import = Start-Process -FilePath $app -WorkingDirectory $dir -ArgumentList ('--headless --path "{0}" --log-file "{1}\import.log" --import' -f $built,$dir) -PassThru -Wait
    if ($import.ExitCode -ne 0 -or (Select-String -LiteralPath "$dir\import.log" -Pattern 'ERROR:')) { throw "Import failed. See $dir\import.log" }
    $messages = if ($env:PEEKPAL_SHOW_MESSAGES -eq '1') { 'on' } else { 'off' }
    $options = '--path "{0}" --log-file "{1}" -- "--project={2}" "--codex-home={3}" --view={4} "--request={5}" --messages={6} "--claude-home={7}" "--history-home={8}" --ollama={9}' -f $built,$log,$project,$codex,$view,$request,$messages,$claude,$history,$ollama
    $viewer = Start-Process -FilePath $app -WorkingDirectory $dir -ArgumentList $options -PassThru
    [IO.File]::WriteAllLines($record,[string[]]@($viewer.Id,$viewer.StartTime.Ticks))
    WaitViewer $viewer
} finally { $lock.Dispose() }
