import { execFileSync } from 'node:child_process'
import { constants, copyFileSync, lstatSync, mkdirSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs'
import { homedir, tmpdir } from 'node:os'
import { dirname, join } from 'node:path'

export const launch = '--yes "github:yysun/peekpal#semver:*"'

function exists(path) {
  return lstatSync(path, { throwIfNoEntry: false })
}

function conflict(path) {
  throw Error('A different item already exists at ' + path)
}

// Use Windows known folders so redirected Start menus and desktops work.
// Pass paths as data, never as PowerShell source.
function windowsShortcut(destination, folder, apps) {
  const npx = join(dirname(process.execPath), 'node_modules', 'npm', 'bin', 'npx-cli.js')
  if (!exists(npx)) throw Error('Cannot find npx alongside Node.js at ' + npx)
  const icon = join(folder, 'peekpal.ico')
  const asset = new URL('./peekpal.ico', import.meta.url)
  if (!exists(icon)) copyFileSync(asset, icon, constants.COPYFILE_EXCL)
  else if (!exists(icon).isFile() || !readFileSync(icon).equals(readFileSync(asset))) conflict(icon)

  const script = `
    $ErrorActionPreference = 'Stop'
    [Console]::OutputEncoding = [Text.UTF8Encoding]::new($false)
    $destination = $env:PEEKPAL_DESTINATION
    if (!$destination) { $destination = [Environment]::GetFolderPath($env:PEEKPAL_KNOWN_FOLDER) }
    if (!$destination) { throw "Cannot find the $env:PEEKPAL_KNOWN_FOLDER folder." }
    $file = Join-Path $destination 'PeekPal.lnk'
    $existing = Test-Path -LiteralPath $file
    $stage = $env:PEEKPAL_STAGE
    if ($existing) {
      $item = Get-Item -Force -LiteralPath $file
      if ($item.PSIsContainer -or ($item.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
        throw "A different item already exists at $file"
      }
      [IO.File]::Copy($file, $stage)
    }
    $shell = New-Object -ComObject WScript.Shell
    $link = $shell.CreateShortcut($stage)
    $result = 'Created'
    $native = ''
    if ($existing) {
      $sameFolder = $link.WorkingDirectory -eq $env:PEEKPAL_FOLDER
      if ($sameFolder -and $link.TargetPath -eq $env:PEEKPAL_NODE -and $link.Arguments -ceq $env:PEEKPAL_ARGS) {
        "Already installed at $file"
        exit 0
      }
      # Replace only the PeekPal shortcut that ran a launcher built in this folder.
      $native = $link.TargetPath
      if ($env:PEEKPAL_KNOWN_FOLDER -ne 'DesktopDirectory' -or !$sameFolder -or (Split-Path $native) -ne $env:PEEKPAL_FOLDER -or $link.Description -cne 'Open PeekPal' -or
          (Split-Path $native -Leaf) -notmatch '^PeekPal-[0-9a-f]{64}\\.exe$') {
        throw "A different item already exists at $file"
      }
      $result = 'Updated'
    }
    $link.TargetPath = $env:PEEKPAL_NODE
    $link.Arguments = $env:PEEKPAL_ARGS
    $link.WorkingDirectory = $env:PEEKPAL_FOLDER
    $link.Description = 'Open PeekPal'
    $link.IconLocation = $env:PEEKPAL_ICON + ',0'
    $link.WindowStyle = 7
    $link.Save()
    [IO.File]::Copy($stage, $file, $existing)
    if ($native) { Remove-Item -LiteralPath $native -ErrorAction SilentlyContinue }
    "$result $file"
  `
  const powershell = join(process.env.SystemRoot, 'System32', 'WindowsPowerShell', 'v1.0', 'powershell.exe')
  // WScript can lose characters outside the Windows code page in a link's
  // filename. Let .NET handle the actual Start menu or desktop path.
  const stage = mkdtempSync(join(tmpdir(), 'peekpal-link-'))
  try {
    return execFileSync(powershell, ['-NoProfile', '-NonInteractive', '-Command', script], {
      windowsHide: true, encoding: 'utf8', stdio: 'pipe', timeout: 30000,
      env: { ...process.env, PEEKPAL_STAGE: join(stage, 'PeekPal.lnk'), PEEKPAL_DESTINATION: destination ?? '',
        PEEKPAL_KNOWN_FOLDER: apps ? 'Programs' : 'DesktopDirectory', PEEKPAL_NODE: process.execPath,
        PEEKPAL_ARGS: '"' + npx + '" ' + launch, PEEKPAL_FOLDER: folder, PEEKPAL_ICON: icon }
    }).trim()
  } catch (error) {
    // Keep the embedded PowerShell script out of the viewer's error dialog.
    throw Error(error.stderr?.trim().split(/\r?\n/)[0] || 'Could not create the Windows shortcut.')
  } finally {
    rmSync(stage, { recursive: true, force: true })
  }
}

const plist = `<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>com.yysun.peekpal.launcher</string>
<key>CFBundleName</key><string>PeekPal</string>
<key>CFBundleExecutable</key><string>PeekPal</string>
<key>CFBundleIconFile</key><string>peekpal.icns</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>LSUIElement</key><true/>
</dict></plist>
`

function quote(value) {
  return "'" + value.replaceAll("'", "'\\''") + "'"
}

export function macShortcut(destination, folder, nodeDir) {
  const app = join(destination, 'PeekPal.app')
  const contents = join(app, 'Contents')
  const executable = join(contents, 'MacOS', 'PeekPal')
  // Finder doesn't inherit the user's interactive shell PATH.
  const script = `#!/bin/sh
export PATH=${quote(nodeDir + ':/usr/bin:/bin')}:"$PATH"
cd ${quote(folder)} || exit 1
exec npx ${launch}
`
  if (exists(app)) {
    if ([app, contents, join(contents, 'MacOS')].every(dir => exists(dir)?.isDirectory()) &&
        exists(executable)?.isFile() && exists(executable).nlink === 1 && readFileSync(executable, 'utf8') === script) {
      return 'Already installed at ' + app
    }
    conflict(app)
  }
  mkdirSync(destination, { recursive: true })
  mkdirSync(app)
  mkdirSync(join(contents, 'MacOS'), { recursive: true })
  mkdirSync(join(contents, 'Resources'))
  // The viewer's 1024px macOS icon is already a PNG in the ICNS ic10 format.
  const png = readFileSync(join(import.meta.dirname, '..', 'icon-macos.png'))
  const header = Buffer.alloc(16)
  header.write('icns')
  header.writeUInt32BE(16 + png.length, 4)
  header.write('ic10', 8)
  header.writeUInt32BE(8 + png.length, 12)
  writeFileSync(join(contents, 'Resources', 'peekpal.icns'), Buffer.concat([header, png]))
  writeFileSync(join(contents, 'Info.plist'), plist)
  writeFileSync(executable, script, { mode: 0o755 })
  return 'Created ' + app
}

const windows = process.platform === 'win32'

export function desktopFolder(base) {
  const data = base ?? (windows ? process.env.LOCALAPPDATA : join(homedir(), 'Library', 'Application Support'))
  if (!data) throw Error('Restore LOCALAPPDATA and retry.')
  return join(data, 'PeekPal', 'Desktop')
}

function installLauncher(destination, base, apps) {
  const folder = desktopFolder(base)
  mkdirSync(folder, { recursive: true })
  if (windows) return windowsShortcut(destination, folder, apps)
  const nodeDir = dirname(process.execPath)
  if (!exists(join(nodeDir, 'npx'))) throw Error('Cannot find npx alongside Node.js in ' + nodeDir)
  return macShortcut(destination ?? join(homedir(), apps ? 'Applications' : 'Desktop'), folder, nodeDir)
}

export function addToDesktop({ desktop, base } = {}) {
  return installLauncher(desktop, base, false)
}

export function addToApps({ apps, base } = {}) {
  const result = installLauncher(apps, base, true)
  if (!result.startsWith('Created')) return result
  return result + (windows ? '\nNext time, open PeekPal from Start.' : '\nNext time, open PeekPal from Spotlight or ~/Applications.')
}
