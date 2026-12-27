# Current live 2.6 parity inventory

Source: actual page observation and its loaded bundle/pack manifest, not the historical ZIP extraction.

## Observed UI baseline

- Page title: 钓蟹大冒险
- Live version: 2.6
- Displayed download size: 227.8 MB
- Codex: 1/52
- Achievements: 0/61
- Online count at capture: 47
- Download route: 海外

### Per-control rectangles and states

- `window.project-name` · crab-adventure · box `[101.4375, 13.390625, 150.96875, 26.734375]` · status `not-ported`
- `window.brand-icon` · RustRover · box `header` · status `not-ported`
- `window.main-menu` · 主菜单 · box `[52.08, 6.19, 41.14, 41.14]` · status `not-ported`
- `window.new-adventure` · 新的冒险 · box `[1069.86, 6.19, 41.14, 41.14]` · status `not-ported`
- `window.codex` · 螃蟹图鉴 · box `[1146.63, 6.19, 41.14, 41.14]` · status `not-ported`
- `window.settings` · 设置 · box `[1195.98, 6.19, 41.14, 41.14]` · status `not-ported`
- `window.minimize` · 最小化 · box `[1256.31, 0, 54.84, 53.52]` · status `not-ported`
- `window.close` · 关闭 · box `[1311.16, 0, 54.84, 53.52]` · status `not-ported`
- `rail.folder` · 项目 · box `[6.19, 63.06, 41.14, 41.14]` · status `not-ported`
- `rail.todo` · TODO · box `[6.19, 682.98, 41.14, 41.14]` · status `not-ported`
- `home.title` · 钓蟹大冒险 · box `[484.140625, 94.8125, 397.71875, 87.484375]` · status `not-ported`
- `home.new-adventure` · 新的冒险 · box `[484.14, 201.48, 397.72, 65.81]` · status `not-ported`
- `home.multiplayer` · 多人游戏 · box `[484.14, 267.3, 397.72, 65.81]` · status `not-ported`
- `home.account` · 账号 · box `[484.14, 333.11, 397.72, 65.81]` · status `not-ported`
- `home.codex` · 螃蟹图鉴 · box `[484.14, 398.92, 397.72, 65.81]` · status `not-ported`
- `home.preload` · 预载游戏 · box `[484.14, 464.73, 397.72, 65.81]` · status `not-ported`
- `home.settings` · 设置 · box `[484.14, 530.55, 397.72, 65.81]` · status `not-ported`
- `home.crab-carousel` ·  · box `unspecified` · status `not-ported`
- `rail.notifications` · 通知 · box `[1318.67, 63.06, 41.14, 41.14]` · status `not-ported`
- `home.download-route-toast` · 下载线路：海外 · box `[910.6875, 617.953125, 384, 97.9375]` · status `not-ported`
- `home.download-route-toast.close` · 关闭 · box `[1249.5, 632.98, 32.91, 32.91]` · status `not-ported`
- `home.download-route-toast.change` · 更改 · box `[964.11, 671.38, 35.67, 26.73]` · status `not-ported`
- `footer.publisher` · 由沈阳铜硼钾科技有限公司出品 · box `[19.19, 738.5, 230.41, 24.67]` · status `not-ported`
- `footer.privacy` · 隐私政策 · box `[268.78, 738.5, 65.84, 24.67]` · status `not-ported`
- `footer.terms` · 服务条款 · box `[353.81, 738.5, 65.84, 24.67]` · status `not-ported`
- `footer.community` · QQ群交流：858714745 · box `[438.84, 738.5, 176.52, 24.67]` · status `not-ported`
- `footer.online` ·  · box `[1053.28, 737.13, 74.78, 27.42]` · status `not-ported`
- `footer.achievements` · 成就 0/61 · box `[1147.25, 738.5, 70.77, 24.67]` · status `not-ported`
- `footer.commercial-classification` · 非商业用途 · box `[1237.2, 737.84, 109.61, 25.97]` · status `not-ported`

### Captured modal and source

- Codex modal: `{'screenId': 'modal.codex', 'screenshot': 'live-2.6-codex-modal-1of52.jpg', 'frame': [0, 0, 1366, 768], 'scrim': 'rgba(27,31,59,0.85)', 'dialogContent': [83, 22, 1200, 1477.2], 'title': {'text': '螃蟹图鉴', 'frame': [83, 22, 1200, 39.09], 'font': '34px/39.1px Smiley'}, 'progress': {'text': '见过 1 只，一共 52 只。', 'frame': [373, 67.09, 620, 27.17], 'font': '17px/27.2px', 'color': '#dfe4f3'}, 'detailCard': {'frame': [303, 108.27, 760, 258.2], 'background': '#ffffff', 'radius': 22, 'padding': [24, 30], 'columnGap': 26, 'characterAsset': 'source/live-2.6/reference/crabs.json id=ferris; original asset assets/crabs/crab_ferris.webp', 'characterImageFrame': [333, 132.27, 250, 210.2], 'name': {'text': '蟹', 'frame': [619, 181.06, 414, 41.8], 'font': '38px/41.8px Smiley'}, 'quote1': {'text': '我没有主张过任何事，是他们把我举起来的。', 'frame': [619, 230.86, 414, 28.8], 'font': '18px/28.8px', 'color': '#f74c00'}, 'quote2': {'text': '你自己。被一群没发布过 1.0 的人推上了神坛。', 'frame': [619, 269.66, 414, 24], 'font': '15px/24px'}}, 'grid': {'frame': [83, 388.47, 1200, 1038.73], 'columns': 8, 'columnWidth': 132, 'columnGap': 14, 'rowHeight': 136.39, 'rowGap': 14, 'entryCount': 52, 'seenCount': 1, 'unseenCount': 51, 'scrollHeight': 1038.73}, 'seenTile': {'id': 'ferris', 'name': '蟹', 'frame': [106, 388.47, 132, 136.39], 'background': '#ffffff', 'radius': 16}, 'unseenTileStyle': {'count': 51, 'background': 'rgb(201,208,222)', 'textColor': 'rgb(86,96,122)', 'radius': 16, 'label': '?'}, 'closeButton': {'label': '关闭', 'frame': [640.19, 1445.2, 85.61, 54], 'scrollContentPosition': True}, 'nativeParityStatus': 'not-ported'}`
- Exact title screenshot and modal reference: `live-2.6-title-elements.json` and its referenced images.
- Current 52 codex IDs and decoded quotes: `live-2.6-codex.json`.
- Animated crab floor samples: `live-2.6-home-screenshot.jpg` and `live-2.6-home-animated-crabs.jpg`.

## Exact loaded bundle files

| File | Bytes | SHA-256 | Port status |
|---|---:|---|---|
| `game.js` | 2706427 | `2422eaf118ec439acdc531418da7818b08187fa9b0c2876fd47e68d7586b273b` | baseline only |
| `index.css` | 75492 | `c408826ff3e8a86b6806175801084b5cb5e81458ce9ffad8c03872312766b60e` | baseline only |
| `index.js` | 2087 | `4657327ebdfb33c5997fd4f99f92262db29efaa78079e4d967821447b2a38ac1` | baseline only |
| `phone.js` | 6350 | `a77ad7e6674c72d1327a6866227c6b9495f88f0c6472a459f199485c74a119c6` | baseline only |

## Resource packs and scene references

- Pack index SHA-256: `ca23485dcf0f1d67b5d2f4f37caed2ce83fa37c1eb6f4c60040a0d2b2c876475`
- Pack rows: 467; unique pack names: 466; declared bytes: 242227521
- Scene entries: 88
- Unique packed asset paths: 1713
- Duplicate pack IDs: 1
- Asset paths referenced from multiple packs: 103

The exact per-pack membership, byte count and per-scene pack list are in `live-2.6-baseline.json`. All entries are baseline-only/not yet native-parity-verified.

## Source freshness warning

The current user-provided title screenshot shows 52 codex entries and 61 achievements (progress 1/52 and 0/61), not 152 entries. Online count was 47 at screenshot time and is dynamic. The historical GitHub snapshot extracted 335 cards, 140 crab-like records, 129 scenes and 17 achievements; these are not equivalent to the live UI counter categories.
