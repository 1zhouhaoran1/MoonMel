# November hackathon acceptance checks

[中文](../zh/ACCEPTANCE.md) · [October acceptance record](https://github.com/1zhouhaoran1/MoonMel/blob/v0.1.6/docs/en/ACCEPTANCE.md)

This record covers 0.1.8 and the engineering checks run on 2026-11-29. The GitHub repository and Mooncakes module are owned by `1zhouhaoran1`. The organizers use the GitHub snapshot on November 30 at 23:59 Beijing time.

| Requirement | Reproducible evidence |
| --- | --- |
| 1. MoonBit implementation and moonc ≥ 1.0.0-rc1 | The DSP, facade, CLI and examples are written in MoonBit. The November checks and CI used `v1.0.0-rc1+3c0520448` with `moon 0.1.20261126`. See the [development guide](DEVELOPMENT.md) for the current toolchain. |
| 2. Public GitHub and clear history | The [repository](https://github.com/1zhouhaoran1/MoonMel) is public. The default branch is `main`, and releases use the `1zhouhaoran1` account. |
| 3. Clear source structure and working core | The architecture check covers 35 packages and 89 internal imports across DSP, features, analysis, facade and web bindings. |
| 4. Reproducible README | The [README](../../README.md) provides source and package installation, examples and expected results. See the [development guide](DEVELOPMENT.md) for setup and benchmarks. |
| 5. CI checks, builds and tests | [Project CI](../../.github/workflows/ci.yml) runs four targets and checks the web bindings. See the [workflow runs](https://github.com/1zhouhaoran1/MoonMel/actions/workflows/ci.yml) for the commit under review. |
| 6. Runnable example | `basic` emits core matrix shapes. `streaming` checks stereo relationships and incremental MFCC on one WAV. `waveform` checks downsampling and reconstruction. |
| 7. Core-path tests | With RC1, all four targets pass strict checks, release builds and the three examples locally. JS/WASM/WASM-GC pass 160 tests each, Windows Native passes 158, and Node passes 12. All eight librosa comparison cases pass. |
| 8. Mooncakes publication | [Package 0.1.8](https://mooncakes.io/docs/1zhouhaoran1/moonmel@0.1.8), installable with `moon add 1zhouhaoran1/moonmel@0.1.8`. |
| 9. OSI license and source notices | [MIT](../../LICENSE) and [third-party notices](../../THIRD_PARTY_NOTICES.md) ship with the module. The self-hosted font [OFL](../licenses/Manrope-OFL.txt) also ships with the site. |

## Minimal reproduction

Install RC1 or later using the [official MoonBit instructions](https://www.moonbitlang.com/download/). On Windows, `. ./tools/dev/activate.ps1` selects the project's isolated SDK when available.

```sh
moonc -v
node tools/quality/check-toolchain.mjs
node tools/quality/check-architecture.mjs
moon check --target js --deny-warn
moon build --target js --release
moon test --target js --deny-warn
moon run examples/basic --target js
moon run examples/streaming --target js
moon run examples/waveform --target js
```

Use `wasm`, `wasm-gc` or `native` in place of `js` to check the other targets. Windows Native uses Visual Studio C++ Build Tools and the Windows SDK.

The basic example reports STFT 513×63, Mel 80×63, Log-Mel 80×63 and MFCC 13×63. The streaming example checks approximately +6.02 dB ILD and −π/2 IPD, then compares the 13×17 streamed and offline MFCC matrices. The waveform example measures about 66 dB less 11 kHz alias amplitude with polyphase than linear resampling in the 48→16 kHz case, and roughly 4.7e-14 maximum sample error for the 400-point STFT/ISTFT round trip.

The [browser demo](https://1zhouhaoran1.github.io/MoonMel/) runs generated JavaScript in a Worker. The eight reference cases cover the core numerical pipeline, with maximum absolute error about 2.3e-12. The [proposal](PROPOSAL.md) describes the project scope and algorithm limits.
