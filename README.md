# 钓蟹 · iOS 原生版

独立的 iOS 原生客户端工程，不使用 WKWebView。上游游戏仓库固定在 [`f0b230de1929520aff5f9ed4a2a231f0dcc32eea`](https://github.com/xiaohuangbo/Rattle-vs-Rust-adventure/commit/f0b230de1929520aff5f9ed4a2a231f0dcc32eea)，完整原版 455 MB 资源不在此重复镜像，以提交号为唯一上游基线。

## 当前状态：原生战斗垂直验证 0.1

已实现原生 UIKit 角色界面、原版战斗核心的 C 移植、能量/攻击/格挡/回合、六场试炼、关卡保存和按关下载角色 WebP。贴图 SHA-256 校验和本地缓存生效。**这还不是完整游戏移植**：原版完整剧情、卡牌和遗物数据、随机地图与事件、原版 3D 场景及动画、音频、多人联机、官方账号和云存档尚未接入。此状态用来先验证原生 app、资源下载和关卡战斗链路。

本工程只含运行所需的少量贴图和许可文件；完整 455 MB 资源仍由上游仓库的固定提交维护，不在这里重复镜像。

## 目录

- `App/` — 原生 Xcode 工程、界面、C 游戏逻辑和内置资源
- `Tests/` — Battle 逻辑边界/通关测试
- `Builds/0.1/` — GitHub Actions/Xcode 生成的 unsigned IPA
- `scripts/package.py` — 将未签名 `.app` 打为 IPA，并校验 Mach-O、Info.plist、签名状态和 ZIP 完整性
- `.github/workflows/ios.yml` — macOS CI 编译、测试并提供 IPA 构建产物

## 本地构建

Xcode 版本与可用 SDK 由 Xcode 工程管理：

```sh
xcodebuild -project App/CrabNative.xcodeproj -scheme CrabNative -configuration Release -sdk iphoneos -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO build
```

GitHub Actions 的 `iOS unsigned IPA` 在推送 App/、Tests/、脚本或 workflow 变更时运行；也可手动触发。IPA 是 unsigned，仅需此游戏仓库的适当签名证书即可安装。

## 首个未签名 IPA

`Builds/0.1/CrabNative-0.1-unsigned.ipa` 是 GitHub Actions run [52004363663](https://github.com/Zerolost/Crab-For-iOS/actions/runs/52004363663) 在 macOS/Xcode 上为 ARM64 构建并打包的原生客户端。C 战斗测试、资源清单与内置贴图 SHA-256 检查、Xcode 编译及无签名 IPA 打包门禁全部通过。IPA SHA-256：`30c00dadfc0aafd01d67aaeb9360dbd1c548b65c5102899a3d2ffcb3783f4d60`。尚未进行真机安装/启动测试。

## 游戏完整移植路线

1. 为上游 `game/src/` 建立等价、可测的完整原生模型：进程图、节点、敌人、牌组/升级、遗物、事件、商店、存档和确定性 RNG。
2. 将完整原版关卡/卡牌/图鉴/剧情内容转换为带版本校验的表，不保留不必要的网页运行时。
3. 选定兼容许可证的 Metal 模型加载与动画管线，移植 3D 场景、镜头、粒子、光照和后处理，并测帧率/内存。
4. 完成音频、设置/可访问性、账号/联机、存档迁移后做系统与真机回归。

每项实现及其验证通过后，才可将项目状态改称完整移植。