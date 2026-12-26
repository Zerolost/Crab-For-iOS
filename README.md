# 钓蟹 · iOS 原生版

独立的 iOS 原生客户端工程，不使用 WKWebView。上游游戏仓库固定在 [`f0b230de1929520aff5f9ed4a2a231f0dcc32eea`](https://github.com/xiaohuangbo/Rattle-vs-Rust-adventure/commit/f0b230de1929520aff5f9ed4a2a231f0dcc32eea)，完整原版 455 MB 资源不在此重复镜像，以提交号为唯一上游基线。

## 当前状态：原生场景切片 v0.4

在 v0.3 的原生单机战役和完整原版目录浏览之上，新增 SceneKit 原生室内桌面舞台：实时 3D 相机、桌面/打印机/灯、Ferris 贴图立绘和打印/举起/冲入动作。舞台使用本机生成的 SceneKit 几何，不通过 WKWebView，也未直接加载原版 Three.js 场景。仍非 1:1 原作：原版 GLB/Meshopt 模型、HDR 材质光照、129 个可视场景、335 张牌的效果执行、音视频、多人与账号均未完成。

本工程只含运行所需的少量贴图和许可文件；完整 455 MB 资源仍由上游仓库的固定提交维护，不在这里重复镜像。

## 目录

- `App/` — 原生 Xcode 工程、界面、C 游戏逻辑和内置资源
- `Tests/` — Battle 逻辑边界/通关测试
- `GameData/rattle-content.json` 与 `GameData/original-reference/` — 固定上游提交导出的 Rattle 小战役及完整原版检索数据
- `Builds/0.1/`、`Builds/0.2/`、`Builds/0.3/`、`Builds/0.4/` — 未签名 IPA
- `scripts/package.py` — 将未签名 `.app` 打为 IPA，并校验 Mach-O、Info.plist、签名状态和 ZIP 完整性
- `.github/workflows/ios.yml` — macOS CI 编译、测试并提供 IPA 构建产物

## 本地构建

Xcode 版本与可用 SDK 由 Xcode 工程管理：

```sh
xcodebuild -project App/CrabNative.xcodeproj -scheme CrabNative -configuration Release -sdk iphoneos -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO build
```

GitHub Actions 的 `iOS unsigned IPA` 在推送 App/、GameData/、Tests/、脚本或 workflow 变更时运行；也可手动触发。IPA 是 unsigned，仅需此游戏仓库的适当签名证书即可安装。

## 未签名 IPA

- v0.1：[GitHub Actions/Xcode 构建记录](https://github.com/Zerolost/Crab-For-iOS/actions/runs/52004363663)，SHA-256 `30c00dadfc0aafd01d67aaeb9360dbd1c548b65c5102899a3d2ffcb3783f4d60`。
- v0.3：`Builds/0.3/CrabNative-0.3-unsigned.ipa`，约 520 KB，内置分页原版目录浏览器。SHA-256 `bab781584422320b340f27d8cca7c80746de885b603ead9479f36670519b11f1`。
- v0.4：[`Builds/0.4/CrabNative-0.4-unsigned.ipa`](Builds/0.4/CrabNative-0.4-unsigned.ipa)，约 525 KB，ARM64，iOS 16+，无签名。GitHub Actions [run 52019685726](https://github.com/Zerolost/Crab-For-iOS/actions/runs/52019685726) 中 C/Objective-C 测试、完整原版目录/资源检查、Xcode/SceneKit ARM64 构建、IPA 打包门禁全部通过。SHA-256 `8dec23a4de99e0c39d6d2c3356be9b2fd5afd309e35c31d3dcf5a0e80f6f20a7`。尚未做真实 iPhone/iPad 启动、镜头构图和帧率测试。

## 游戏完整移植路线

1. 为上游 `game/src/` 建立等价、可测的完整原生模型：进程图、节点、敌人、牌组/升级、遗物、事件、商店、存档和确定性 RNG。
2. 将完整原版关卡/卡牌/图鉴/剧情内容转换为带版本校验的表，不保留不必要的网页运行时。
3. 选定兼容许可证的 Metal 模型加载与动画管线，移植 3D 场景、镜头、粒子、光照和后处理，并测帧率/内存。
4. 完成音频、设置/可访问性、账号/联机、存档迁移后做系统与真机回归。

每项实现及其验证通过后，才可将项目状态改称完整移植。