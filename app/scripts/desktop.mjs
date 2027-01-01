import { execFileSync } from 'node:child_process'
import { createHash } from 'node:crypto'
import { lstatSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs'
import { homedir } from 'node:os'
import { dirname, join } from 'node:path'

export const launch = '--yes "github:yysun/peekpal#semver:*"'

function exists(path) {
  return lstatSync(path, { throwIfNoEntry: false })
}

function conflict(path) {
  throw Error('A different desktop item already exists at ' + path)
}

// Keep the GUI executable and its embedded icon outside npm's cache.
function windowsLauncher(folder) {
  const source = join(import.meta.dirname, 'desktop.cs')
  const icon = join(import.meta.dirname, 'peekpal.ico')
  const hash = createHash('sha256').update(readFileSync(source)).update(readFileSync(icon)).digest('hex')
  const launcher = join(folder, 'PeekPal-' + hash + '.exe')
  const info = exists(launcher)
  if (info && !info.isFile()) conflict(launcher)
  if (!info) {
    const compiler = join(process.env.SystemRoot, 'Microsoft.NET/Framework64/v4.0.30319/csc.exe')
    execFileSync(compiler, ['/nologo', '/target:winexe', '/win32icon:' + icon, '/out:' + launcher, source],
      { windowsHide: true, stdio: 'pipe', timeout: 30000 })
  }
  return launcher
}

// Use the Windows known folder so redirected desktops (including OneDrive) work.
// Pass paths as data, never as PowerShell source.
function windowsShortcut(desktop, folder) {
  const nodeDir = dirname(process.execPath)
  const npx = join(nodeDir, 'node_modules', 'npm', 'bin', 'npx-cli.js')
  if (!exists(npx)) throw Error('Cannot find npx alongside Node.js at ' + npx)
  const launcher = windowsLauncher(folder)

  const script = `
    $ErrorActionPreference = 'Stop'
    [Console]::OutputEncoding = [Text.UTF8Encoding]::new($false)
    $desktop = $env:PEEKPAL_DESKTOP
    if (!$desktop) { $desktop = [Environment]::GetFolderPath('DesktopDirectory') }
    $file = Join-Path $desktop 'PeekPal.lnk'
    $shell = New-Object -ComObject WScript.Shell
    $link = $shell.CreateShortcut($file)
    $result = 'Created'
    if (Test-Path -LiteralPath $file) {
      $sameFolder = $link.WorkingDirectory -eq $env:PEEKPAL_FOLDER
      if ($sameFolder -and $link.TargetPath -eq $env:PEEKPAL_LAUNCHER -and $link.Arguments -ceq $env:PEEKPAL_ARGS) {
        "Already installed at $file"
        exit 0
      }
      # Upgrade only the old PeekPal shortcut that ran node.exe minimized.
      if (!$sameFolder -or $link.TargetPath -ne $env:PEEKPAL_NODE -or $link.Arguments -cne $env:PEEKPAL_OLD_ARGS -or
          $link.Description -cne 'Open PeekPal' -or $link.WindowStyle -ne 7) {
        throw "A different desktop item already exists at $file"
      }
      $result = 'Updated'
    }
    $link.TargetPath = $env:PEEKPAL_LAUNCHER
    $link.Arguments = $env:PEEKPAL_ARGS
    $link.WorkingDirectory = $env:PEEKPAL_FOLDER
    $link.Description = 'Open PeekPal'
    $link.IconLocation = $env:PEEKPAL_LAUNCHER + ',0'
    $link.WindowStyle = 1
    $link.Save()
    "$result $file"
  `
  const powershell = join(process.env.SystemRoot, 'System32', 'WindowsPowerShell', 'v1.0', 'powershell.exe')
  try {
    return execFileSync(powershell, ['-NoProfile', '-NonInteractive', '-Command', script], {
      windowsHide: true, encoding: 'utf8', stdio: 'pipe', timeout: 30000,
      env: { ...process.env, PEEKPAL_DESKTOP: desktop ?? '', PEEKPAL_NODE: process.execPath,
        PEEKPAL_OLD_ARGS: '"' + npx + '" ' + launch, PEEKPAL_FOLDER: folder,
        PEEKPAL_LAUNCHER: launcher, PEEKPAL_ARGS: '"' + nodeDir + '" ' + launch }
    }).trim()
  } catch (error) {
    // Keep the embedded PowerShell script out of the viewer's error dialog.
    throw Error(error.stderr?.trim().split(/\r?\n/)[0] || 'Could not create the Windows desktop shortcut.')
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

export function macShortcut(desktop, folder, nodeDir) {
  const app = join(desktop, 'PeekPal.app')
  const contents = join(app, 'Contents')
  const executable = join(contents, 'MacOS', 'PeekPal')
  // Finder doesn't inherit the user's interactive shell PATH.
  const script = `#!/bin/sh
export PATH=${quote(nodeDir + ':/usr/bin:/bin')}:"$PATH"
cd ${quote(folder)} || exit 1
exec npx ${launch}
`
  if (exists(app)) {
    if (exists(app).isDirectory() && exists(executable)?.isFile() && readFileSync(executable, 'utf8') === script) {
      return 'Already installed at ' + app
    }
    conflict(app)
  }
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

export function addToDesktop({ desktop, base } = {}) {
  const folder = desktopFolder(base)
  mkdirSync(folder, { recursive: true })
  if (windows) return windowsShortcut(desktop, folder)
  const nodeDir = dirname(process.execPath)
  if (!exists(join(nodeDir, 'npx'))) throw Error('Cannot find npx alongside Node.js in ' + nodeDir)
  return macShortcut(desktop ?? join(homedir(), 'Desktop'), folder, nodeDir)
}
