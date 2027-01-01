# 11 月黑客松验收复现

[English](../en/ACCEPTANCE.md) · [10 月验收记录](https://github.com/1zhouhaoran1/MoonMel/blob/v0.1.6/docs/zh/ACCEPTANCE.md)

适用版本为 0.1.8，仓库与 Mooncakes 模块所有者均为 `1zhouhaoran1`。本页记录 2026-11-29 的工程验证。验收以北京时间 11 月 30 日 23:59 的 GitHub 快照及组委会结果为准。

| 要求 | 复现证据 |
| --- | --- |
| 1. MoonBit 主实现，moonc ≥ 1.0.0-rc1 | 算法、门面、CLI 和示例均使用 MoonBit。11 月验收及当时的 CI 使用 `v1.0.0-rc1+3c0520448` 和 `moon 0.1.20261126`。当前工具链见[开发指南](DEVELOPMENT.md)。 |
| 2. 仓库公开，提交清晰 | [GitHub 仓库](https://github.com/1zhouhaoran1/MoonMel)公开，默认分支为 `main`，发布提交由 `1zhouhaoran1` 推送。 |
| 3. 结构清晰，核心功能可用 | 架构检查覆盖 35 个包和 89 条内部依赖。DSP、特征、分析流水线、门面和浏览器绑定分层。 |
| 4. README 可复现 | [README](../../README_zh.md)包含源码运行、安装命令和示例预期输出，[开发指南](DEVELOPMENT.md)包含工具链与本机基准。 |
| 5. CI 覆盖检查、构建、测试 | [Project CI](../../.github/workflows/ci.yml)覆盖 JS、WASM、WASM-GC 和 Native 四目标及网页绑定。[运行记录](https://github.com/1zhouhaoran1/MoonMel/actions/workflows/ci.yml)按提交查看。 |
| 6. 可运行示例 | `basic` 输出 STFT、Mel、Log-Mel、MFCC。 `streaming` 验证同一 WAV 的声道差异与流式 MFCC。 `waveform` 验证降采样及重建。 |
| 7. 核心路径测试 | 本地 RC1 四目标严格检查、发行构建与三个示例通过。JS、WASM、WASM-GC 各 160 项测试，Windows Native 158 项。Node 12 项及八组 librosa 核心对照通过。 |
| 8. Mooncakes 发布 | [0.1.8 包](https://mooncakes.io/docs/1zhouhaoran1/moonmel@0.1.8)，安装命令 `moon add 1zhouhaoran1/moonmel@0.1.8`。 |
| 9. OSI 认可许可与来源说明 | [MIT](../../LICENSE)及[第三方声明](../../THIRD_PARTY_NOTICES_zh.md)随库分发。网页自托管字体的 [OFL](../licenses/Manrope-OFL.txt)也随网站分发。 |

## 最小复现

使用 [MoonBit 官方安装说明](https://www.moonbitlang.com/download/)安装 RC1 或更高版本。在有项目隔离 SDK 的 Windows 环境可运行 `. ./tools/dev/activate.ps1`。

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

将 `js` 替换为 `wasm`、`wasm-gc`、`native` 可复现其余目标。Windows Native 使用 Visual Studio C++ Build Tools 和 Windows SDK。

基础示例输出 STFT 513×63、Mel 80×63、Log-Mel 80×63、MFCC 13×63。流式示例验证约 +6.02 dB 的 ILD 和 −π/2 的 IPD，并断言流式与离线 MFCC 的 13×17 矩阵一致。波形示例中，48→16 kHz 降采样时多相路径的 11 kHz 混叠比线性路径低约 66 dB，400 点 STFT／ISTFT 最大样本误差约 4.7e-14。

[网页演示](https://1zhouhaoran1.github.io/MoonMel/)在 Worker 中执行生成的 JavaScript。八组参考只覆盖核心数值路径，最大绝对误差约 2.3e-12。算法边界和项目差异见[申报书](PROPOSAL.md)。
