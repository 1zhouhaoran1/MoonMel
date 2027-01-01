# Development and testing

[中文](../zh/DEVELOPMENT.md)

## Toolchain

The library supports `moonc >= 1.0.0-rc1`. Run `node tools/quality/check-toolchain.mjs` to check this minimum. For reproducible builds use [the project pin](../../tools/dev/moonbit-version), currently `moonc v1.0.0-rc3+59b6157b9` with `moon 0.1.20261218`, Node.js 22.12+ or 24+, and pnpm 11.14.0.

On the Windows development machine, run `. ./tools/dev/activate.ps1` to select `A:/DevEnv/SDKs/MoonBit/moonmel-1.0.0-rc3` for the current shell. To test another SDK, set `MOONMEL_MOON_HOME` before activation. When testing RC1, use `moon check --no-mbti` to avoid rewriting the RC3 interface headers.

```sh
moon info
moon fmt
moon check --deny-warn
node tools/quality/check-architecture.mjs
moon test --target wasm --deny-warn
moon test --target wasm-gc --deny-warn
moon test --target js --deny-warn
moon test --target native --deny-warn
moon run examples/basic --target js
moon run examples/streaming --target js
moon run examples/waveform --target js
```

On Windows, the verified Native configuration uses complete Visual Studio C++ tools and Windows SDK headers/libraries. Use the Native commands above, or `pwsh -File tools/quality/test-native.ps1` for tests and add `-Build` for a release build. The helper now lets Moon select its supported compiler rather than forcing MinGW, and preserves explicit caller compiler settings. The [acceptance record](ACCEPTANCE.md) records local and remote results separately.

Place `#derive(...)` before type declarations. Browser exports use `#export_name` on adapters with fixed-size foreign inputs. Run `moon info` and `moon fmt --check` when updating interfaces.

The [0.1.6 development series](DEVELOPMENT_SERIES.md) documents the new WAV, streaming, CMVN and frame-batch APIs. CI also runs `node --test tools/quality/check-architecture.test.mjs`; architecture checks read the current module namespace and count actual internal imports.

## Browser

Run pnpm inside `playground` so Corepack reads the version in `package.json`.

```sh
cd playground
pnpm install --frozen-lockfile
pnpm run dev
pnpm run build
pnpm test
cd ..
```

`predev` and `prebuild` run `tools/build/sync-web.mjs`. Generated JS lives under ignored `playground/src/generated`; do not edit it. Production output is `playground/dist`. The Node binding tests exercise failed inputs, malicious WAV lengths, decoded audio recomputation, arbitrary FFTs and short-window alignment.

## Independent numerical reference

Use `uv`; do not install into a shared base interpreter. On Windows all new environments belong under `A:/DevEnv/Envs`:

```powershell
uv venv A:\DevEnv\Envs\moonmel_py --python 3.13
uv pip install --link-mode copy --python A:\DevEnv\Envs\moonmel_py\Scripts\python.exe -r tools/reference/requirements.txt
& A:\DevEnv\Envs\moonmel_py\Scripts\python.exe tools/reference/check_parity.py
```

Skip creation if the environment exists. Copy mode keeps the installed packages usable after cache cleanup. To repair broken cache links, add `--reinstall` to the install command. On Linux/macOS, pass the path to an isolated interpreter to `uv pip install --python`.

The script builds current JS, compares complete Mel/Log-Mel/MFCC matrices plus selected STFT bins and records actual package versions and tolerances. `validate_reference.py` only generates older spot-check vectors.

## Local performance benchmark

From the repository root, use the same MoonBit toolchain and Node version for both measurements.

```sh
node tools/build/sync-web.mjs
node tools/benchmark/core.mjs
```

The benchmark uses deterministic 16 kHz audio, eight warmups and 21 timed runs per case. It reports median and P95 latency for three configurations across 400- and 1024-point FFTs. Timing includes binding validation, feature extraction, JSON serialization and parsing. Compare results on the same host with the same settings. Browser transport, rendering and competitor comparisons require separate measurements.

## CI and publishing

`.github/workflows/ci.yml` checks, builds, tests and runs all three examples on four targets. It also builds the demo and tests its bindings. CI, Pages and Copilot use the [same setup action](../../.github/actions/setup-moonbit/action.yml) to install and verify the pinned build. See GitHub Actions for remote results. Install the package with `moon add 1zhouhaoran1/moonmel@0.1.9`. Use `moon publish` to release a new version to Mooncakes.

Build Windows Native release artifacts with `moon build --target native --release` in an MSVC developer environment.

## GitHub Pages

The live demo is https://1zhouhaoran1.github.io/MoonMel/. `.github/workflows/pages.yml` rebuilds MoonBit bindings, verifies browser bindings and deploys the Vite output after relevant main-branch changes. The base URL comes from the Pages metadata. Local development uses `/`. To inspect a matching build, run `pnpm run build --base /MoonMel/` in `playground`.
