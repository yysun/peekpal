// Find or download the official Godot 4.8 and return its executable. Nothing unverified ever runs.
// curl and tar come with macOS and Windows 10. curl follows the proxy and certificates of the system.
import { spawnSync } from 'node:child_process'
import { createHash, randomUUID } from 'node:crypto'
import { copyFileSync, existsSync, mkdirSync, readFileSync, renameSync, rmSync } from 'node:fs'
import { homedir } from 'node:os'
import { join } from 'node:path'

const release = 'https://github.com/godotengine/godot-builds/releases/download/4.8-stable/'
const win = process.platform === 'win32'
const official = {
  name: 'Godot_v4.8-stable_win64.exe',
  zip: '77434f7784af1cdec189904028a8ba1fe491c101d95eed480f9fe09d960eb33c06bd1115b03f5ad70a644315973b869296eb1cc9b8be45940b0acce4a0dd9b7a',
  exe: '8c7728414c31641c0ce9411dc0e00f2f06915890d7fbf94e63b6592379ee491c',
}
const mac = {
  arm64: '3df1db4f3b3ecfaf9d759166e3129881a3cf88e3c2ad9190cbd6d7831c42826aa13aa468e71d83c27368c6fabd0f5689b6902ce3ce350e60a04ac081ae8991b5',
  x64: '17bfb243272f764d2b29e3748f102ea9a4115b8f2dd40d88b951415b996d158b70dd79f9df3236bab06084ae06123e5374b098a4f84e6b070904f17c9e9eb5f8',
}

const run = (program, ...args) => spawnSync(program, args, { encoding: 'utf8', windowsHide: true })
const passes = (...command) => run(...command).status === 0
const system = name => win ? join(process.env.SystemRoot, 'System32', name + '.exe') : '/usr/bin/' + name
export const matches = (file, algorithm, hash) => createHash(algorithm).update(readFileSync(file)).digest('hex') === hash

export function download(url, hash, file) {
  // Not --retry: with it, the curl of macOS 26 reports success after a failure.
  for (let left = 2; ; left--) {
    const { status, stderr, error } = run(system('curl'), '--fail', '--silent', '--show-error', '--location', '--proto', '=https',
      '--max-time', '300', '--output', file, url)
    if (status === 0 && existsSync(file)) break
    if (!left) throw new Error('Could not download Godot 4.8. Check connectivity and retry. ' + (stderr || error?.message || '').trim())
  }
  if (!matches(file, 'sha512', hash)) throw new Error('The Godot download failed verification. Retry.')
}

export function unpack(zip, folder) {
  // ditto keeps what the signature of a Mac app covers.
  const done = process.platform === 'darwin' ? passes('/usr/bin/ditto', '-x', '-k', zip, folder) : passes(system('tar'), '-xf', zip, '-C', folder)
  if (!done) throw new Error('Could not unpack Godot 4.8.')
}

function staged(cache, work) {
  const stage = join(cache, 'setup.' + randomUUID())
  mkdirSync(stage, { recursive: true })
  try { return work(stage) } finally { rmSync(stage, { recursive: true, force: true, maxRetries: 5, retryDelay: 200 }) }
}

function onWindows(cache) {
  const exe = join(cache, official.name)
  if (!existsSync(exe)) staged(cache, stage => {
    const zip = join(stage, 'godot.zip')
    download(release + official.name + '.zip', official.zip, zip)
    unpack(zip, stage)
    // Another project can have finished first. The check below covers either copy.
    try { renameSync(join(stage, official.name), exe) } catch (error) { if (!existsSync(exe)) throw error }
  })
  if (!matches(exe, 'sha256', official.exe)) throw new Error(`Godot verification failed. Remove ${exe} and retry.`)
  return exe
}

const signed = app => existsSync(app) &&
  passes('/usr/bin/codesign', '--verify', '--deep', '--strict',
    '-R=anchor apple generic and identifier "org.godotengine.godot" and certificate leaf[subject.OU] = "6K46PWY5DM"', app) &&
  run('/usr/libexec/PlistBuddy', '-c', 'Print CFBundleShortVersionString', join(app, 'Contents/Info.plist')).stdout?.trim() === '4.8' &&
  passes('/usr/sbin/spctl', '--assess', '--type', 'execute', app)

function onMac(root) {
  const cache = join(root, '4.8-' + (process.arch === 'x64' ? 'x86_64' : process.arch)), own = join(cache, 'Godot.app')
  const program = app => join(app, 'Contents/MacOS/Godot')
  const found = ['/Applications/Godot.app', join(homedir(), 'Applications/Godot.app'), own].find(signed)
  if (found) return program(found)
  staged(cache, stage => {
    const zip = join(stage, 'godot.zip'), app = join(stage, 'Godot.app')
    download(`${release}Godot_v4.8-stable_macos.${process.arch === 'x64' ? 'x86_64' : process.arch}.zip`, mac[process.arch], zip)
    unpack(zip, stage)
    if (!signed(app)) throw new Error('Godot signature verification failed. Retry.')
    if (signed(own)) return // Another project finished first.
    if (existsSync(own)) renameSync(own, join(cache, `rejected-${randomUUID()}.app`))
    renameSync(app, own)
  })
  return program(own)
}

// Where everything goes that PeekPal downloads or builds.
export function cache() {
  if (!win) return join(homedir(), 'Library/Caches/PeekPal')
  if (!process.env.LOCALAPPDATA) throw new Error('LOCALAPPDATA is not set.')
  return join(process.env.LOCALAPPDATA, 'PeekPal')
}

export const godot = () => win ? onWindows(cache()) : onMac(cache())

// The viewer compares paths with forward slashes.
export const slashes = path => win ? path.replace(/\\/g, '/') : path

// Build only in the staged copy. Missing developer tools leave ordinary flight intact.
function cityHelper(folder) {
  const source = join(folder, 'location')
  if (win) {
    const exe = join(source, 'city.exe')
    if (!existsSync(exe)) run(join(process.env.SystemRoot, 'Microsoft.NET/Framework64/v4.0.30319/csc.exe'),
      '/nologo', '/reference:System.Device.dll', '/out:' + exe, join(source, 'city.cs'))
    return
  }
  if (!passes('/usr/bin/xcode-select', '-p')) return
  const app = join(source, 'PeekPal.app'), contents = join(app, 'Contents')
  const exe = join(contents, 'MacOS/PeekPal')
  mkdirSync(join(contents, 'MacOS'), { recursive: true })
  copyFileSync(join(source, 'Info.plist'), join(contents, 'Info.plist'))
  if (passes('/usr/bin/clang', '-framework', 'CoreLocation', '-framework', 'Foundation',
      join(source, 'city.m'), '-o', exe)) passes('/usr/bin/codesign', '--force', '--sign', '-', app)
}

// On Windows the viewer reads file owners and links through a small helper.
export function equip(folder) {
  cityHelper(folder)
  if (!win) return {}
  const { SystemRoot, ProgramFiles, LOCALAPPDATA } = process.env
  const helper = join(folder, 'inventory.exe')
  if (!existsSync(helper)) {
    const { status, stdout, error } = run(join(SystemRoot, 'Microsoft.NET/Framework64/v4.0.30319/csc.exe'),
      '/nologo', '/target:exe', '/out:' + helper, join(folder, 'inventory.cs'))
    if (status !== 0) throw new Error('Could not build the Windows session reader. ' + (stdout || error?.message || '').trim())
  }
  // Only an installed Git. The PATH can hold a program from the project.
  const git = [[ProgramFiles, 'Git'], [LOCALAPPDATA, 'Programs/Git']].filter(([root]) => root)
    .map(([root, name]) => join(root, name, 'cmd/git.exe')).find(existsSync)
  return { LC_ALL: 'C', GIT_NO_LAZY_FETCH: '1', GIT_TERMINAL_PROMPT: '0', PEEKPAL_INVENTORY: helper, PEEKPAL_GIT: git ?? '' }
}
