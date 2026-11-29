import assert from 'node:assert/strict';
import test from 'node:test';
import { assertCompilerVersion } from './check-toolchain.mjs';

test('compiler gate requires the first MoonBit release candidate or later', () => {
  for (const supported of ['v1.0.0-rc1+3c0520448 (2026-11-26)', 'v1.0.0-rc2', '1.0.0', '1.1.0', '2.0.0']) {
    assert.doesNotThrow(() => assertCompilerVersion(supported));
  }
  for (const older of ['v0.10.20+65efd5b93', '1.0.0-alpha', '1.0.0-rc0']) {
    assert.throws(() => assertCompilerVersion(older), /Requires moonc >= 1\.0\.0-rc1/);
  }
  assert.throws(() => assertCompilerVersion('unknown'), /Cannot parse compiler version/);
});
