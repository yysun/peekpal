// Run from an approved, already pushed release commit. Only this command publishes.
import assert from 'node:assert/strict'
import { execFileSync, spawnSync } from 'node:child_process'
import { existsSync, mkdtempSync, readFileSync, rmSync } from 'node:fs'
import { tmpdir } from 'node:os'
import { dirname, join } from 'node:path'

const repo = 'yysun/peekpal'
const command = (file, args, options) => execFileSync(file, args, { encoding: 'utf8', ...options })?.trim()
const git = (...args) => command('git', args)
const gh = (...args) => command('gh', [...args, '--repo', repo])
const read = file => readFileSync(file, 'utf8')

export function verifyChecks(run, sha) {
  assert.equal(run.headSha, sha, 'Checks ran on a different commit')
  assert.equal(run.conclusion, 'success', 'Release checks did not pass')
  for (const platform of ['macOS', 'Windows']) {
    const job = run.jobs.find(j => j.name === 'npm test (' + platform + ')')
    assert.equal(job?.conclusion, 'success', platform + ' check missing or unsuccessful')
    const suite = job.steps.find(s => s.name === 'Test full release')
    assert.equal(suite?.conclusion, 'success', platform + ' did not pass the full suite')
  }
}

function checkMain(sha, version) {
  assert.equal(git('branch', '--show-current'), 'main')
  assert.equal(git('status', '--porcelain'), '', 'Commit or set aside pending work')
  assert.equal(git('rev-parse', 'HEAD'), sha, 'Local main moved')
  assert.match(git('remote', 'get-url', '--push', 'origin'), /^(https:\/\/github\.com\/|git@github\.com:)yysun\/peekpal(\.git)?$/)
  assert.equal(git('tag', '--list', version), '', 'Local tag already exists')
  assert.equal(git('ls-remote', 'origin', 'refs/heads/main', 'refs/tags/' + version),
    sha + '\trefs/heads/main', 'GitHub main differs or the release tag already exists')
}

function release(version) {
  assert.match(version ?? '', /^\d+\.\d+\.\d+$/, 'Usage: npm run release -- X.Y.Z')
  const npm = process.env.npm_execpath
  assert.ok(npm && existsSync(npm), 'Use npm run release to supply the npm CLI')
  const npx = join(dirname(npm), 'npx-cli.js')
  assert.ok(existsSync(npx), 'Cannot find npx alongside npm')
  const sha = git('rev-parse', 'HEAD')
  checkMain(sha, version)
  assert.equal(git('log', '-1', '--format=%s'), 'chore: release ' + version)
  assert.equal(JSON.parse(read('package.json')).version, version)
  assert.ok(read('docs/guide.md').includes('github:' + repo + '#' + version + '"'), 'Update the pinned example')
  const [, section] = read('CHANGELOG.md').split(/^## /m)
  const [title, ...body] = section.split('\n')
  assert.ok(title.startsWith(version + ' - ') && body.join('\n').trim(), 'Missing release notes')

  const id = gh('run', 'list', '--workflow', 'release-checks.yml', '--event', 'push', '--branch', 'main',
    '--commit', sha, '--limit', '1', '--json', 'databaseId', '--jq', '.[0].databaseId // empty')
  assert.ok(id, 'No release checks found for this push')
  command('gh', ['run', 'watch', id, '--repo', repo, '--exit-status', '--interval', '30', '--compact'], { stdio: 'inherit' })
  verifyChecks(JSON.parse(gh('run', 'view', id, '--json', 'headSha,conclusion,jobs')), sha)
  checkMain(sha, version)
  const name = 'PeekPal ' + version
  git('tag', '-a', version, '-m', name, sha)
  git('push', 'origin', 'refs/tags/' + version)
  console.log(command('gh', ['release', 'create', version, '--repo', repo, '--verify-tag', '--title', name,
    '--notes-file', '-'], { input: body.join('\n') }))

  const cwd = mkdtempSync(join(tmpdir(), 'peekpal-release-'))
  try {
    const spec = 'github:' + repo + '#semver:*'
    const smoke = spawnSync(process.execPath, [npx, '--yes', spec, 'nonsense'], { cwd, encoding: 'utf8' })
    assert.equal(smoke.status, 2, smoke.stderr)
    assert.match(smoke.stderr + smoke.stdout, /Choose plane, voyage, kart or live-type/)
    assert.equal(command(process.execPath, [npm, 'view', spec, 'version'], { cwd }), version)
    assert.equal(gh('release', 'list', '--json', 'tagName,isLatest', '--jq', '.[] | select(.isLatest) | .tagName'), version)
  } finally {
    rmSync(cwd, { recursive: true, force: true })
  }
}

if (process.argv[1] === import.meta.filename) release(process.argv[2])
