# 钓蟹 · iOS 原生版

独立的 iOS 原生客户端工程，不使用 WKWebView。上游游戏仓库固定在 [`f0b230de1929520aff5f9ed4a2a231f0dcc32eea`](https://github.com/xiaohuangbo/Rattle-vs-Rust-adventure/commit/f0b230de1929520aff5f9ed4a2a231f0dcc32eea)，完整原版 455 MB 资源不在此重复镜像，以提交号为唯一上游基线。

## 当前状态：原生战役 v0.2

已移植上游 `host/src/content.rt` 与 `host/src/state.rt` 的单机主流程：8 场剧情、16 张牌、3 个 Boss、抽牌/弃牌/洗牌/能量/格挡/治疗、三场奖励推进、三语文案、24 只螃蟹图鉴、12 项成就和带校验的版本化本地存档。界面使用 UIKit，游戏逻辑为可单测 C，贴图使用 ImageIO 降采样并按需下载/校验。**这仍不是浏览器原版的完整移植**：`original/` 中独立的 335 张牌、129 个场景、3D Three.js/GLB 演出、音频/视频和对应的游戏规则尚未移植；官方账号、多人房间与云存档也未接入。原生在线页面会明确显示未接入，而不会假装登录成功。

本工程只含运行所需的少量贴图和许可文件；完整 455 MB 资源仍由上游仓库的固定提交维护，不在这里重复镜像。

## 目录

- `App/` — 原生 Xcode 工程、界面、C 游戏逻辑和内置资源
- `Tests/` — Battle 逻辑边界/通关测试
- `GameData/` — 固定上游提交导出的 8 场剧情、卡牌、敌人、成就和三语数据
- `Builds/0.1/` 与 `Builds/0.2/` — 未签名 IPA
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
- v0.2：GitHub Actions [run 52012805316](https://github.com/Zerolost/Crab-For-iOS/actions/runs/52012805316) 中原生 C/Objective-C 严格编译、三场剧情全通与存档测试、上游内容导入、远程贴图 SHA-256 和未签名 IPA 校验全部通过。`Builds/0.2/CrabNative-0.2-unsigned.ipa` SHA-256 `da4171cd69ad06c7dda2e568bd6c3b96ca6860fee5f39c6405c73e82cf9b4d61`，大小约 302 KB。尚未进行真机启动、渲染与交互测试。

## 游戏完整移植路线

1. 为上游 `game/src/` 建立等价、可测的完整原生模型：进程图、节点、敌人、牌组/升级、遗物、事件、商店、存档和确定性 RNG。
2. 将完整原版关卡/卡牌/图鉴/剧情内容转换为带版本校验的表，不保留不必要的网页运行时。
3. 选定兼容许可证的 Metal 模型加载与动画管线，移植 3D 场景、镜头、粒子、光照和后处理，并测帧率/内存。
4. 完成音频、设置/可访问性、账号/联机、存档迁移后做系统与真机回归。

每项实现及其验证通过后，才可将项目状态改称完整移植。