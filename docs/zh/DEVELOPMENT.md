# 开发与测试

[English](../en/DEVELOPMENT.md)

## 工具链

库支持 `moonc >= 1.0.0-rc1`，可用 `node tools/quality/check-toolchain.mjs` 检查最低版本。复现当前构建请使用[项目固定版本](../../tools/dev/moonbit-version) `moonc v1.0.0-rc3+59b6157b9`、`moon 0.1.20261218`、Node.js 22.12+ 或 24+、pnpm 11.14.0。

本机用 `. ./tools/dev/activate.ps1` 在当前 PowerShell 会话启用隔离 SDK `A:/DevEnv/SDKs/MoonBit/moonmel-1.0.0-rc3`。测试其他版本时，先设置 `MOONMEL_MOON_HOME` 再激活。回测 RC1 时使用 `moon check --no-mbti`，避免改写 RC3 生成的接口文件头。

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

Windows Native 已验证的配置使用 Visual Studio C++ Build Tools 和 Windows SDK。使用上述 Native 命令，或运行 `pwsh -File tools/quality/test-native.ps1` 测试，添加 `-Build` 进行发行构建。工具链和复现结果见[验收记录](ACCEPTANCE.md)。

将 `#derive(...)` 放在类型声明之前。浏览器通过带 `#export_name` 的适配函数接收固定长度数组。更新接口时运行 `moon info` 与 `moon fmt --check`。

[0.1.6 开发记录](DEVELOPMENT_SERIES.md)说明新增 WAV、流式、CMVN 与帧拼接 API。CI 另执行 `node --test tools/quality/check-architecture.test.mjs`，架构检查读取当前模块命名空间并统计真实内部依赖。

## 演示页

在 `playground` 目录运行 pnpm，确保 Corepack 读取该目录 `package.json` 指定的版本。

```sh
cd playground
pnpm install --frozen-lockfile
pnpm run dev
pnpm run build
pnpm test
cd ..
```

启动与构建前自动执行 `tools/build/sync-web.mjs`。生成 JS 位于忽略目录 `playground/src/generated`，不要手工修改。生产输出 `playground/dist`。绑定测试覆盖错误输入、恶意 WAV 长度、解码音频重算、任意 FFT、短窗偏移。

## 独立数值参考

使用 uv 与隔离环境，不向共享基础解释器安装。Windows 新环境统一放在 `A:/DevEnv/Envs`：

```powershell
uv venv A:\DevEnv\Envs\moonmel_py --python 3.13
uv pip install --link-mode copy --python A:\DevEnv\Envs\moonmel_py\Scripts\python.exe -r tools/reference/requirements.txt
& A:\DevEnv\Envs\moonmel_py\Scripts\python.exe tools/reference/check_parity.py
```

已有环境时跳过创建。复制模式可避免清理 uv 缓存后已安装的包失效。修复已断开的缓存链接时，在安装命令中加上 `--reinstall`。其他平台将隔离环境的解释器路径传给 `uv pip install --python`。

脚本重新构建当前 JS，比较完整 Mel/Log-Mel/MFCC 与选定 STFT 频点，并记录实际版本和容差。旧 `validate_reference.py` 只生成抽查向量。

## 本机性能基准

在仓库根目录使用同一 MoonBit 工具链和 Node 版本运行：

```sh
node tools/build/sync-web.mjs
node tools/benchmark/core.mjs
```

基准对 16 kHz 固定合成信号执行 8 次预热和 21 次采样，输出 400／1024 点 FFT 三种配置的中位数及 P95 耗时。计时包含绑定校验、特征提取、JSON 序列化及解析。比较两次结果时使用相同设备、工具链和配置。结果用于本机改动对照，浏览器传输、渲染及竞品对比需要各自的测量口径。

## CI 与发布

`.github/workflows/ci.yml` 在四个目标执行检查、构建、测试与三个示例，另构建演示页并测试绑定。CI、Pages 和 Copilot 通过[同一安装步骤](../../.github/actions/setup-moonbit/action.yml)安装并核对固定的编译器构建。远端状态以 GitHub Actions 为准。使用 `moon add 1zhouhaoran1/moonmel@0.1.9` 安装包，新版本通过 `moon publish` 发布到 Mooncakes。

Windows Native 的发行构建在完整 MSVC 开发者环境运行 `moon build --target native --release`。

## GitHub Pages

[在线演示](https://1zhouhaoran1.github.io/MoonMel/)由 `.github/workflows/pages.yml` 在 main 的相关源码变化后重新生成 MoonBit 绑定、验证绑定并部署 Vite 输出。资源前缀来自 Pages 元数据，本地开发仍使用 `/`。在 `playground` 目录运行 `pnpm run build --base /MoonMel/` 可检查同样的构建。
