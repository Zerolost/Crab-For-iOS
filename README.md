# 钓蟹 · iOS 原生版

该工程的 GitHub 固定提交 `f0b230de1929520aff5f9ed4a2a231f0dcc32eea` 只是历史候选快照，不是已证明的当前线上内容基线；实时路径和数据表差异见 `Parity/live-2.6-github-content-diff.json`。

## 当前工作：原生标题/图鉴外壳与受门禁内容验证页（完整对齐未完成）

当前目标已接入捕获基线的 UIKit 首页与 52 项图鉴，预载入口只打开带安全门禁的内容验证页；新冒险、账号和联机仍显式阻止进入，绝不回退到旧 Rattle demo。完整原生游戏逻辑、资源闭包与 iOS/真机验收尚未完成。

历史来源候选为 `xiaohuangbo/Rattle-vs-Rust-adventure` 的固定快照 `f0b230de1929520aff5f9ed4a2a231f0dcc32eea`；它不自动等于当前线上内容。需按完整 manifest 校验 GitHub 内容，并实现断点/取消/低空间/损坏包/离线/回滚。旧 v0.8 实验 IPA、对象文件和临时 `.app` 构建目录已按要求清理；v0.1–v0.7 历史记录保留。**所有功能颗粒级对齐和真机验收完成前，不生成或交付新 IPA。**

本仓库保留原生启动器、更新/校验服务和版本化清单；旧 GitHub 内容快照只有 1,446 条路径与 live pack 索引相交，不能直接当作完整线上运行内容。最终 native-compatible content feed 必须在差异对齐和许可确认后发布到 GitHub。

## 目录

- `App/` — 原生启动器、内容存储/校验及后续原生运行时，不把旧小战役作为主线
- `App/Sources/NativeTitleViewController.*`, `NativeHomeChrome.*`, `NativeCodexView.*` — native title/codex shell; `NativeLauncherViewController.*`, `NativeContentStore.*` and `NativeOriginalContent.*` — gated content verifier/Store/reader. `LiveCombatCore.*` is only a narrow source-derived nonlethal damage primitive, not a playable reducer.
- `Tests/` — source/data invariants, title asset/PBX/CI gates, native damage tests and an offline pinned `asm` source-vs-C replay harness; `App/UITests/` checks title/codex and the blocked content/gameplay gate.
- `App/Resources/native-content-manifest.json` — 完整本地原生内容闭包的版本化清单（1,464路径，固定GitHub commit、逐项SHA-256、远端身份报告；传输默认关闭）
- `GameData/rattle-content.json` 与 `GameData/original-reference/` — 历史 Rattle 验证数据（不作为完整版下载内容）
- `Builds/0.1/`–`Builds/0.7/` — 历史验证包（旧 v0.8 IPA 与临时交叉编译产物已按用户要求清理）
- `scripts/package.py` — 将未签名 `.app` 打为 IPA，并校验 Mach-O、Info.plist、签名状态和 ZIP 完整性
- `.github/workflows/ios.yml` — macOS CI 跑数据/模拟器测试并编译 `.app`，当前不打包/上传 IPA

每项实现及其验证通过后，才可将项目状态改称完整移植。
## 本地构建

Xcode 版本与可用 SDK 由 Xcode 工程管理：

```sh
xcodebuild -project App/CrabNative.xcodeproj -scheme CrabNative -configuration Release -sdk iphoneos -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO build
```

GitHub Actions 的 `iOS native launcher validation` 只跑静态/模拟器测试并编译应用，不打包、不上传 IPA。签名、打包与交付须等完整内容下载器、原生运行时和颗粒级对齐通过后再单独授权。

## 未签名 IPA

- v0.1：[GitHub Actions/Xcode 构建记录](https://github.com/Zerolost/Crab-For-iOS/actions/runs/52004363663)，SHA-256 `30c00dadfc0aafd01d67aaeb9360dbd1c548b65c5102899a3d2ffcb3783f4d60`。
- v0.3：`Builds/0.3/CrabNative-0.3-unsigned.ipa`，约 520 KB，内置分页原版目录浏览器。SHA-256 `bab781584422320b340f27d8cca7c80746de885b603ead9479f36670519b11f1`。
- v0.4：[`Builds/0.4/CrabNative-0.4-unsigned.ipa`](Builds/0.4/CrabNative-0.4-unsigned.ipa)，SceneKit 原生程序化场景。GitHub Actions [run 52019685726](https://github.com/Zerolost/Crab-For-iOS/actions/runs/52019685726) Xcode/SceneKit ARM64 构建、战役与目录测试、IPA 打包全部通过。SHA-256 `8dec23a4de99e0c39d6d2c3356be9b2fd5afd309e35c31d3dcf5a0e80f6f20a7`。
- v0.7：[`Builds/0.7/CrabNative-0.7-unsigned.ipa`](Builds/0.7/CrabNative-0.7-unsigned.ipa)，本地 ARM64 交叉链接包约 4.8 MB，包含原版首页控件的原生坐标、原版图标/字体、52 张图鉴图片与 2.6 基线清单；SHA-256 `7f137b7908bedfcf9061edfe9727ed009b3c11267c0d2c73d4186a828d2a6fa2`。当时的 Xcode/真机视觉验收未完成。
## 当前实现状态

- GitHub 候选固定仓库 `xiaohuangbo/Rattle-vs-Rust-adventure` 的 `main` 当前只读解析到固定提交 `f0b230de1929520aff5f9ed4a2a231f0dcc32eea`；用户本地源树中有 440 个加密 `.pak` 路径和 253 个音乐/音效路径。
- **线上闭包差异已证实**：live 2.6 的 packs-index 有 467 行/1,713 unique paths；旧固定 GitHub 提交的 loose assets 有 1,457 paths，仅 1,446 相同。live 缺 267 条路径（194 媒体、73 非媒体），快照另有 11 条旧路径。数据表也不同：cards 271/335、crabs 118/140、scenes 102/129、achievements 61/17、strings 1,970/7,877。完整对账见 `Parity/live-2.6-github-content-diff.json`；该固定提交不能作为当前线上完整版。
- `Parity/live-2.6-item-manifest.json` 有 5,612 条部分清单：29 个首页 UI 项为 `implemented-unverified`，其余 5,583 项仍为 `not-ported`。另有 `Parity/live-runtime-inventory.json` 记录 130 条源码字面量（战斗事件、运行状态字段、存档键、界面组件、模式及 API 模板），全部 `not-ported`；两份清单均明确声明范围不完整。
- `App/Resources/native-content-manifest.json`：固定 GitHub 候选下的1,464文件/231,806,186 B完整本地闭包（含287个本地音视频副本）；SHA-256和blob身份已核对，远端媒体字节未抓取。因与当前live资源差集不为零、媒体远端授权未核实、运行时未验收，仍禁用下载和激活。
- v0.8 实验 IPA 与 `else/` 中的对象文件、临时 `.app` 和 Python 缓存已删除；该阶段仅保留源代码与审计记录。没有现成的完整版候选包，也不会生成不完整 IPA。

## 游戏完整移植路线

1. 为上游 `game/src/` 建立等价、可测的完整原生模型：进程图、节点、敌人、牌组/升级、遗物、事件、商店、存档和确定性 RNG。
2. 将完整原版关卡/卡牌/图鉴/剧情内容转换为带版本校验的表，不保留不必要的网页运行时。
3. 选定兼容许可证的 Metal 模型加载与动画管线，移植 3D 场景、镜头、粒子、光照和后处理，并测帧率/内存。
4. 完成音频、设置/可访问性、账号/联机、存档迁移后做系统与真机回归。



> v0.2、v0.5、v0.6、v0.7 仅为历史技术验证，不代表原版完整等效。v0.8 实验产物已清理；完整 GitHub 内容驱动启动器尚未完成。