# 钓蟹 · iOS 原生版

独立的 iOS 原生客户端工程，不使用 WKWebView。上游游戏仓库固定在 [`f0b230de1929520aff5f9ed4a2a231f0dcc32eea`](https://github.com/xiaohuangbo/Rattle-vs-Rust-adventure/commit/f0b230de1929520aff5f9ed4a2a231f0dcc32eea)，完整原版 455 MB 资源不在此重复镜像，以提交号为唯一上游基线。

## 当前状态：原生战役、场景和卡牌运行时原型 v0.5

v0.2 单机战役、v0.3 完整原版目录、v0.4 SceneKit 程序化桌面仍在。v0.5 新增 JavaScriptCore 原版效果执行隔离层：当前白名单覆盖 hit/hitAll、格挡、治疗、能量、抽牌、status、power、emit 等基础 API，含原版 271 个 play 字符串中的受限子集。未知方法与多人专属 `team/as/fallen/raise` 会被拒绝，不会静默当成功。执行层目前仅作为可测试模块，尚未接入 335 张原版牌的战役；现有可玩战役仍是缩小版 Rattle 8 场流程。原版 3D 模型、场景规则、完整战斗顺序、音视频和联网未完成。

本工程只含运行所需的少量贴图和许可文件；完整 455 MB 资源仍由上游仓库的固定提交维护，不在这里重复镜像。

## 目录

- `App/` — 原生 Xcode 工程、界面、C 游戏逻辑和内置资源
- `Tests/` — Battle 逻辑边界/通关测试
- `GameData/rattle-content.json` 与 `GameData/original-reference/` — 固定上游提交导出的 Rattle 小战役及完整原版检索数据
- `Builds/0.1/`、`Builds/0.2/`、`Builds/0.3/`、`Builds/0.4/`、`Builds/0.5/` — 未签名 IPA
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
- v0.4：[`Builds/0.4/CrabNative-0.4-unsigned.ipa`](Builds/0.4/CrabNative-0.4-unsigned.ipa)，SceneKit 原生程序化场景。GitHub Actions [run 52019685726](https://github.com/Zerolost/Crab-For-iOS/actions/runs/52019685726) Xcode/SceneKit ARM64 构建、战役与目录测试、IPA 打包全部通过。SHA-256 `8dec23a4de99e0c39d6d2c3356be9b2fd5afd309e35c31d3dcf5a0e80f6f20a7`。
- v0.5：`Builds/0.5/CrabNative-0.5-unsigned.ipa`，约 537 KB。新增 JavaScriptCore bridge；支持一组基础单人、单敌效果方法，遇到未支持方法或多人专属 API 会拒绝运行。此 runtime 独立于 UI，尚未作为原版 335 张卡的主战役执行器。SHA-256 `92d886c5615e22e75a9a6601087ab4c45c6e490ec8e2542ca63f340af4eeab0d`。GitHub Actions [run 52047930881](https://github.com/Zerolost/Crab-For-iOS/actions/runs/52047930881) 已通过 JSC 原版效果子集测试、目录/资源校验、Xcode ARM64 编译和未签名 IPA 打包。真机尚未测试。

## 游戏完整移植路线

1. 为上游 `game/src/` 建立等价、可测的完整原生模型：进程图、节点、敌人、牌组/升级、遗物、事件、商店、存档和确定性 RNG。
2. 将完整原版关卡/卡牌/图鉴/剧情内容转换为带版本校验的表，不保留不必要的网页运行时。
3. 选定兼容许可证的 Metal 模型加载与动画管线，移植 3D 场景、镜头、粒子、光照和后处理，并测帧率/内存。
4. 完成音频、设置/可访问性、账号/联机、存档迁移后做系统与真机回归。

每项实现及其验证通过后，才可将项目状态改称完整移植。