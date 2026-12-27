# 钓蟹 · iOS 原生版

独立的 iOS 原生客户端工程，不使用 WKWebView。上游游戏仓库固定在 [`f0b230de1929520aff5f9ed4a2a231f0dcc32eea`](https://github.com/xiaohuangbo/Rattle-vs-Rust-adventure/commit/f0b230de1929520aff5f9ed4a2a231f0dcc32eea)，完整原版 455 MB 资源不在此重复镜像，以提交号为唯一上游基线。

## 当前工作：线上 2.6 首页 + 图鉴原生垂直切片 v0.7

从用户给定的线上版本重新建立基线：当前 bundle SHA-256、29 个首页控件的坐标/字体/颜色、七只动态螃蟹样本、52 只图鉴的名称/两句文案/图像哈希、466 个唯一 pack 名和 1,713 个资源路径均逐项留档。v0.7 以真实线上首页和图鉴为目标，不再把缩小版 Rattle 标作原版。**这不是“完全移植”**：完整 2.6 的玩法与状态转换、所有模式、51只未见图鉴的真实解锁/存档、61项成就、设置、账号、预载下载、全部3D关卡和完整对话动作尚未完成。未完成页会显式保留“未移植”状态，不用其他游戏内容替代。

原版首页与图鉴的 16:9 设计坐标会按 iOS 横屏尺寸等比缩放；遇到未移植的菜单动作，不进入另一套游戏。参考证据、差分清单和门禁见 `Parity/live-2.6-*`。

本工程只含运行所需的少量贴图和许可文件；完整 455 MB 资源仍由上游仓库的固定提交维护，不在这里重复镜像。

## 目录

- `App/` — 原生 Xcode 工程、界面、C 游戏逻辑和内置资源
- `Tests/` — Battle 逻辑边界/通关测试
- `GameData/rattle-content.json` 与 `GameData/original-reference/` — 固定上游提交导出的 Rattle 小战役及完整原版检索数据
- `Builds/0.1/`、`Builds/0.2/`、`Builds/0.3/`、`Builds/0.4/`、`Builds/0.5/`、`Builds/0.6/`、`Builds/0.7/` — 历史技术验证和原版首页切片 IPA
- `scripts/package.py` — 将未签名 `.app` 打为 IPA，并校验 Mach-O、Info.plist、签名状态和 ZIP 完整性
- `.github/workflows/ios.yml` — macOS CI 编译、测试并提供 IPA 构建产物

每项实现及其验证通过后，才可将项目状态改称完整移植。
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
- v0.7：[`Builds/0.7/CrabNative-0.7-unsigned.ipa`](Builds/0.7/CrabNative-0.7-unsigned.ipa)，本地 ARM64 交叉链接包约 4.8 MB，包含原版 29 个首页控件的原生坐标实现、原版图标/字体、52 张图鉴图片和逐项 2.6 基线门禁；本地低内存逐文件编译、ld64 链接、IPA 校验和全部数据门禁通过。SHA-256 `7f137b7908bedfcf9061edfe9727ed009b3c11267c0d2c73d4186a828d2a6fa2`。macOS/Xcode Actions 和真机视觉验收待完成。

## 游戏完整移植路线

1. 为上游 `game/src/` 建立等价、可测的完整原生模型：进程图、节点、敌人、牌组/升级、遗物、事件、商店、存档和确定性 RNG。
2. 将完整原版关卡/卡牌/图鉴/剧情内容转换为带版本校验的表，不保留不必要的网页运行时。
3. 选定兼容许可证的 Metal 模型加载与动画管线，移植 3D 场景、镜头、粒子、光照和后处理，并测帧率/内存。
4. 完成音频、设置/可访问性、账号/联机、存档迁移后做系统与真机回归。



> v0.2、v0.5、v0.6 仅为历史技术验证构建，不代表原版等效。当前原版首页 29 个控件和线上 52 项图鉴已进入逐项实现，但仍未完成像素/动作验收。