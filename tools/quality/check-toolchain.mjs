import { execFileSync } from 'node:child_process';
import { resolve } from 'node:path';
import { pathToFileURL } from 'node:url';

export function assertCompilerVersion(version) {
  const parts = /^v?(\d+)\.(\d+)\.(\d+)(?:-([0-9a-z.-]+))?(?:\+[0-9a-z.-]+)?(?:\s|$)/i.exec(version);
  if (!parts) throw new Error(`Cannot parse compiler version: ${version}`);
  const [major, minor, patch] = parts.slice(1, 4).map(Number);
  const prerelease = parts[4];
  const candidate = /^rc\.?(\d+)$/.exec(prerelease ?? '');
  const supported = major > 1 || (major === 1 && (
    minor > 0 || patch > 0 || !prerelease || (candidate && Number(candidate[1]) >= 1)
  ));
  if (!supported) {
    throw new Error(`Requires moonc >= 1.0.0-rc1 (got ${version}). On this Windows workspace: . ./tools/dev/activate.ps1`);
  }
}

export function verifyCompiler() {
  const version = execFileSync('moonc', ['-v'], { encoding: 'utf8' }).trim();
  assertCompilerVersion(version);
  console.log(`Compiler requirement passed: ${version}`);
}

if (process.argv[1] && import.meta.url === pathToFileURL(resolve(process.argv[1])).href) {
  verifyCompiler();
}
