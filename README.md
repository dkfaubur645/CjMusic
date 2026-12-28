# 纯净音乐（Pure Music）

> 一款基于 HarmonyOS NEXT 的纯净本地音乐播放器：无广告、无弹窗、不强制登录、不上传任何数据。
> **在线音乐能力来源于 [洛雪音乐（LX Music）](https://github.com/lyswhut/lx-music-desktop) 自定义音源生态，应用本身不内置任何音源。**

- 应用名称：纯净音乐
- 包名：`com.puremusic.player`
- 技术栈：ArkTS / ArkUI（声明式 UI，V2 状态管理）
- 目标平台：HarmonyOS NEXT（API 26.0.0，Stage 模型）

---

## 项目简介

纯净音乐是一个完全本地化的鸿蒙音乐播放器。它通过系统文件选择器导入你设备上的音乐文件夹，自动扫描音频文件、解析歌曲标签与内嵌封面，并按歌曲、专辑、歌手、文件夹等维度组织曲库。

应用默认完全离线运行：不请求网络、不做账号体系、不上传任何个人数据。在线音乐是**可选能力**，默认关闭，需要用户自行配置**洛雪音乐自定义音源**服务地址后才可开启。

---

## 功能特性

### 本地曲库管理

- 通过系统文件选择器导入文件夹（持久化 URI 权限，重启后依然可用）
- 递归扫描音频文件，自动去重与增量刷新，支持手动「重新扫描音乐库」
- 轻量级音频标签解析（纯本地、无网络）：
  - MP3：ID3v2.2 / 2.3 / 2.4，含内嵌封面
  - FLAC / WAV / OGG / Opus / MP4 / M4A 元数据读取
- 内嵌封面自动提取并缓存；无封面时使用优雅的占位图
- 优先读取同名 `.lrc` 文件，其次读取内嵌歌词。支持多时间戳、逐行高亮、自动滚动、点击跳转与纯文本显示
- 在本地歌曲右侧点「··· → 编辑歌名」可修正乱码。自定义歌名按曲库记录保存，重扫同一文件后保留，可恢复原名，不会改写原文件或音频标签
- 歌曲和专辑、歌手、文件夹分组页可按歌名、歌手、专辑、导入时间、修改时间、时长、文件名排序。支持中文自然排序、升降序和记住上次选择

### 播放与后台

- 基于 `media.AVPlayer` 的播放内核，逐曲重建实例，规避状态机竞态
- 播放模式：顺序播放、列表循环、单曲循环、随机播放
- 后台播放（`audioPlayback` 长时任务）与系统播控中心 / 锁屏 / 通知栏控制（`AVSession`）
- 首页、分组和在线搜索页提供迷你播放条，点按进入「正在播放」
- 播放页支持拖动进度、调节应用音量、切换封面与歌词。右下角可查看当前队列、跳播、移除单曲和清空队列
- 播放时定期记录当前进度，暂停和进入后台时也会保存。重启后恢复队列、顺序、歌曲和断点，保持暂停，点击播放后再加载歌曲

### 曲库浏览

- **歌曲**：完整列表，支持本地搜索、排序、改名和加入歌单
- **专辑**：按专辑聚合，展示封面与曲目数
- **歌手**：按艺术家聚合
- **文件夹**：按授权导入的目录浏览
- **我的**：曲库统计、导入文件夹、重新扫描、我的歌单、设置和可选的在线搜索入口
- **自定义歌单**：支持新建、改名、删除和播放全部。点歌曲旁的「···」可添加本地或在线歌曲，同一首歌在歌单中只保留一份。删除歌单或从歌单移除歌曲会保留原始文件

### 设置

- 播放模式切换，外观可跟随系统或指定浅色、深色
- 歌词显示开关与歌词时间偏移（±5000ms 微调）
- 在线音源（可选）：启用开关、音质（128k / 320k）、自有 API 地址与访问密钥
- 关于信息与隐私承诺

### 在线音乐（可选，默认关闭）

- 关键词搜索在线歌曲，展示歌名、歌手、专辑、封面与时长
- 点选曲目后将当前搜索结果放入播放队列，支持连续播放，逐首按需解析播放地址，使用 LRU + TTL 缓存减少重复请求
- 保存在线歌曲时仅记录歌曲标识和展示信息，临时播放链接只在内存中缓存。关闭在线音源会从当前队列中移除在线歌曲，自定义歌单中的在线记录会保留
- 当前音源协议只用于播放链接解析，歌词页支持本地文件的外置及内嵌歌词
- 对限流、封禁、服务不可用等异常提供友好的中文提示
- **不内置、不分发任何音源或内容服务**，一切播放地址均由用户自有的音源服务返回

---

## 在线音乐与洛雪音乐（LX Music）的关系

这一点必须说明清楚：

1. **在线音乐功能来源于洛雪音乐（LX Music）的自定义音源生态。**
   本应用的在线能力并非自建内容服务，而是复用开源的洛雪音乐自定义源协议与生态：
   - 洛雪音乐开源项目：<https://github.com/lyswhut/lx-music-desktop>
2. **搜索**：调用 QQ 音乐的公开搜索接口，仅获取歌曲元数据（歌名、歌手、专辑、封面、时长），该接口不返回播放地址。
3. **播放地址解析**：交由用户自有的、兼容洛雪音乐自定义源协议的音源服务完成，协议形式为：
   ```
   GET {API}/url/tx/{songMid}/{quality}
   Header: X-Request-Key: {访问密钥}
   ```
   服务可返回播放直链，或返回 `{ "code": 0, "data": "<直链>" }` 形式的 JSON。
4. **本应用不内置、不分发、不售卖任何音源或内容服务**。使用在线功能需要：
   - 在「设置 → 在线音源」中自行填写你拥有或有权使用的 API 地址与访问密钥；
   - 自行承担部署与使用该音源服务的合规责任。
5. 在中国大陆地区上架含联网功能的应用，需要完成 APP 备案；本应用默认关闭在线功能，作为纯单机播放器使用。

---

## 技术架构

| 模块 | 实现 |
| --- | --- |
| 语言 / UI | ArkTS（严格模式）+ ArkUI 声明式 UI |
| 状态管理 | V2：`@ComponentV2` / `@Local` / `@Param` / `@ObservedV2` + `@Trace` |
| 页面路由 | `router_map.json` 声明式路由 + `Navigation` / `NavDestination` |
| 音频播放 | `@kit.MediaKit`（`AVPlayer`） |
| 后台与播控 | `@kit.AVSessionKit`（`AVSession`）+ `@kit.BackgroundTasksKit`（`audioPlayback` 长时任务） |
| 曲库存储 | `@kit.ArkData`（`relationalStore` RDB）索引文件夹 / 歌曲 / 歌单 |
| 设置存储 | `@kit.ArkData`（`preferences`） |
| 文件与标签 | `@kit.CoreFileKit`（`fileIo`），自研标签解析器 `TagReader` |
| 网络 | `@kit.NetworkKit`（`http`） |

---

## 目录结构

```
HarmonyMusic/
├── AppScope/                        # 应用级配置（包名、版本、图标）
├── entry/                           # 主模块（entry）
│   └── src/main/
│       ├── ets/
│       │   ├── common/              # 主题、日志、格式化、全局设置状态
│       │   ├── components/          # 歌曲/专辑/歌手/文件夹/我的 Tab、迷你播放条、列表项
│       │   ├── data/                # RDB 曲库仓库、设置存储
│       │   ├── entryability/        # 主 Ability
│       │   ├── media/               # 曲库扫描器、音频标签解析器
│       │   ├── model/               # Song / Album / Artist / Folder / 播放模式
│       │   ├── online/              # 在线音源客户端（洛雪自定义源协议）
│       │   ├── pages/               # 首页、正在播放、在线搜索、设置、分组页
│       │   ├── player/              # 播放内核、播放控制器、媒体会话
│       │   └── viewmodel/           # 曲库视图模型、路由参数
│       ├── resources/               # 资源文件（含 profile/router_map.json）
│       └── module.json5             # 模块配置与权限声明
├── docs/screenshots/                # 界面截图
├── build-profile.json5              # 工程构建配置
├── oh-package.json5                 # 依赖声明
└── hvigorfile.ts                    # hvigor 构建脚本
```

---

## 界面预览

应用图标采用品牌绿与白色叶片音符，冷启动显示可点击跳过的涟漪和律动条动画。

| 开屏 | 播放页（浅色） | 歌词同步 |
| --- | --- | --- |
| ![开屏](docs/screenshots/06_开屏.png) | ![播放页](docs/screenshots/07_浅色播放.png) | ![歌词](docs/screenshots/08_歌词同步.png) |

以下为早期版本界面。

| 歌曲列表 | 正在播放 | 专辑 |
| --- | --- | --- |
| ![歌曲列表](docs/screenshots/01_歌曲列表.png) | ![正在播放](docs/screenshots/02_正在播放.png) | ![专辑](docs/screenshots/03_专辑.png) |

| 我的 | 设置 |
| --- | --- |
| ![我的](docs/screenshots/04_我的.png) | ![设置](docs/screenshots/05_设置.png) |

---

## 环境要求

- DevEco Studio 6.x（或与之匹配的命令行工具链）
- HarmonyOS SDK：API 26.0.0（`compileSdkVersion` / `compatibleSdkVersion` 均为 `26.0.0`）
- Node.js 与 ohpm（DevEco Studio 自带）

## 构建与运行

1. 使用 DevEco Studio 打开工程根目录；
2. 首次构建会自动通过 ohpm 拉取依赖（`@ohos/hypium` 等）；
3. 连接真机或启动模拟器后直接运行。

命令行方式：

```bash
# 调试构建
devecocli build

# release 构建（整包 .app）
devecocli build --product default --build-mode release

# 安装并启动
devecocli run
```

构建产物位于：

- HAP：`entry/build/default/outputs/default/entry-default-signed.hap`
- APP：`build/outputs/default/HarmonyMusic-default-signed.app`

### 本地逻辑测试

使用 Node.js 22.13 或更高版本，在工程根目录执行 `node --test tests/music.test.cjs`。测试从 ArkTS 源码载入逻辑，使用模拟的系统播放服务和在线音源，无需联网。

## 签名说明

仓库中**不包含任何签名证书、Profile 与密钥**。本地开发请使用 DevEco Studio 的
「File → Project Structure → Signing Configs → Automatically generate signature」自动生成调试签名；
上架 AppGallery Connect 时需使用你自己的发布证书与 Profile 配置签名。

## 权限说明

| 权限 | 用途 |
| --- | --- |
| `ohos.permission.FILE_ACCESS_PERSIST` | 持久化用户选择的音乐文件夹访问权限 |
| `ohos.permission.INTERNET` | 在线音乐功能（可选，仅在用户开启后使用） |
| `ohos.permission.KEEP_BACKGROUND_RUNNING` | 后台音频播放 |

---

## 隐私与合规

- 应用默认完全离线：不采集、不上传任何用户数据，曲库索引与设置仅保存在本机（RDB + Preferences）。
- 不提供账号体系，无广告 SDK，无统计埋点。
- 在线音乐为可选项，需用户自行配置并使用其自有音源服务；使用在线功能需遵守当地法律法规及版权要求。
- 开发者不提供、不内置、不分发任何音源或内容服务。

## 免责声明

本项目仅用于学习与个人使用。在线音乐相关能力依赖第三方开源生态与用户自建服务，
项目作者不对任何第三方音源服务的内容合法性、可用性负责。
请勿将本项目用于任何侵犯版权或违反法律法规的用途。

---

## 开源协议

本项目基于 [MIT License](LICENSE) 开源。

## 致谢

- [洛雪音乐（LX Music）](https://github.com/lyswhut/lx-music-desktop)：在线音乐功能所依赖的自定义音源生态与协议来源
- HarmonyOS / ArkTS / ArkUI 官方文档与工具链
