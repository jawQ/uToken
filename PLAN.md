# uToken v1 实施计划

## Summary

构建原生 macOS 14+ 菜单栏应用 `uToken`，使用 Swift 6、SwiftUI + AppKit，Bundle ID 为 `app.utoken.menubar`。v1 仅支持 Codex 订阅账户，核心能力是可靠展示额度剩余比例和重置时间，并建立可扩展的 Provider 适配器架构。

本地目录初始化为 `master` Git 仓库并绑定 `https://github.com/jawQ/uToken.git`，但不自动提交或推送。

> **UI 执行备注：**本计划中的产品范围、界面信息结构、交互行为、状态、字段和验收要求均不得删除或改写。具体视觉呈现方式，包括配色细节、尺寸、间距、字体层级、组件造型、图标样式和动效，可由执行端大模型在原定设计方向与 macOS 平台规范内自行决定，无需再次询问用户。

## Implementation Changes

### 应用与界面

- 使用 `NSStatusItem + NSPopover`，设置 `LSUIElement=true`，不显示 Dock 图标。
- 菜单栏固定显示“当前 Provider 图标 + 周期标签 + 剩余整数百分比”，例如 `5h: 82%`。
- Codex 优先显示 5h；缺失时回退 Weekly。其他 Provider 由描述符指定 `Week`、`Month`、`Credits` 等真实短标签。
- Popover 依次展示：
  - Provider、账户和套餐信息。
  - 5h、Weekly 进度条、剩余百分比及重置倒计时。
  - 服务端返回的模型专属额外窗口。
  - 可用时显示 Codex Credits 当前余额。
  - 最后更新时间、手动刷新、设置、退出。
- 多 Provider 时顶部显示图标标签栏；选择立即持久化并驱动菜单栏。只有一个 Provider 时隐藏标签栏。
- 未登录时显示内联引导、可复制的 `codex login` 命令和“重新检测”，不自动启动终端或接管 OAuth。
- 视觉采用系统材质、中性色、靛蓝强调色和圆环/token 品牌意象；支持深浅模式、减少动态效果、VoiceOver、简体中文和英文。

### Provider 与数据层

- 建立独立 Core target，公开以下稳定接口：
  - `ProviderID`：字符串型稳定标识。
  - `ProviderDescriptor`：名称、图标、颜色、菜单栏主周期、能力和认证提示。
  - `UsageProvider`：Provider 入口协议。
  - `ProviderFetchStrategy`：OAuth、CLI、Local Probe 等可排序获取策略。
  - `UsageSnapshot`：Provider、账户、套餐、窗口、Credits、来源、更新时间。
  - `QuotaWindow`：稳定 ID、长短标签、剩余比例、重置时间。
  - `ProviderRegistry`：编译期注册表。
- 新增 Provider 时只需实现描述符、策略、解析器、资源并注册；UI 不包含 Codex 专属额度分支。架构参考 [CodexBar Provider 指南](https://github.com/steipete/CodexBar/blob/main/docs/provider.md)，但不复制其视觉或实现。
- Codex 获取顺序：
  1. 从 `$CODEX_HOME/auth.json` 或 `~/.codex/auth.json` 只读加载现有 OAuth 凭据。
  2. 请求 `GET https://chatgpt.com/backend-api/wham/usage`，附带 Bearer token 与可用的 account ID。
  3. OAuth 缺失、401、解析或网络失败时，调用 `codex -s read-only -a untrusted app-server`，执行 `initialize`、`account/read`、`account/rateLimits/read`。
- GUI 环境下从 PATH、登录 Shell及 `~/.local/bin`、`/opt/homebrew/bin`、`/usr/local/bin` 查找 Codex，找到后始终直接启动解析出的可执行文件。
- 将 `used_percent` 转换为 `clamp(100 - used, 0...100)`；primary、secondary 分别映射 5h、Weekly，额外限制保留服务端名称。
- 不主动刷新或写回 OAuth token；OAuth 失效时由 CLI 回退链恢复。令牌不进入日志、缓存或 UserDefaults。
- 相关接口和回退依据见 [CodexBar Codex 数据源说明](https://github.com/steipete/CodexBar/blob/main/docs/codex.md)。

### 状态、刷新与隐私

- 启动、系统唤醒、手动操作时立即刷新，后台固定每 5 分钟刷新。
- 使用 actor 串行刷新；并发触发复用同一任务，所有网络与子进程均有超时和取消处理。
- 将最后成功快照原子写入 Application Support，仅保存额度、身份摘要和时间，不保存凭据。
- 刷新失败时继续显示旧快照，状态栏变暗，Popover 明确显示“数据已过期”、失败类别和重试入口。
- 使用 Unified Logging 并统一脱敏；不包含遥测、分析上报、通知、浏览器 Cookie、WebView 抓取或 Full Disk Access。
- 应用不启用 App Sandbox，以允许读取 Codex 配置并启动本地 CLI。
- 设置中提供“登录时启动”，默认关闭，使用 `SMAppService.mainApp`。

### 构建与发布

- 根目录采用 Swift Package：App、Core、Tests 三个 target；仅依赖固定版本 Sparkle 2.9.4。
- 提供本地脚本：
  - 构建 Universal 2 release `.app`。
  - 在构建目录 `.build` 中生成 `.metadata_never_index` 阻止 Spotlight/Launchpad 索引，防止出现重复的 App 图标。
  - 生成 Info.plist、资源和 Sparkle framework。
  - ad-hoc codesign 并验证 arm64/x86_64、Bundle ID 和版本。
  - 可选安装到 `/Applications/uToken.app`。
- 参考现有 [ZoneLaunch 构建脚本](/Users/wujiaqiang/Desktop/codes/app-timezone-launchers/macos/AppTimezoneLauncher/scripts/build-app.sh)和 [Release Workflow](/Users/wujiaqiang/Desktop/codes/app-timezone-launchers/.github/workflows/release-macos-app.yml)建立 tag 发布：
  - `vX.Y.Z` 触发测试、格式检查、Universal 构建、签名验证和打包。
  - 发布 `uToken-<version>-macos.zip`、`appcast-macos.xml`、`SHA256SUMS`、中文 Release Notes。
  - Sparkle 每日检查更新，允许用户确认安装，不静默下载或更新。
  - 私钥使用 `SPARKLE_ED25519_PRIVATE_KEY` GitHub Secret；公钥写入统一身份配置。
- README 提供中英文说明、本地构建、Release 安装和未公证应用的 Gatekeeper 操作说明。
- 添加 MIT LICENSE，并在第三方声明中列出 Sparkle。

## Test Plan

- Core 单元测试：
  - OAuth 凭据路径、snake/camel case 解析、缺失/损坏文件及脱敏。
  - 完整、部分、未知字段和损坏字段的 usage fixtures。
  - 剩余百分比换算、5h/Weekly 映射、额外窗口、Credits 与周期标签。
  - OAuth → CLI 回退顺序、超时、取消、刷新合并和错误分类。
  - 快照持久化、重启恢复与 stale 状态。
- 使用 mock HTTP transport 和临时 fake Codex executable 测试网络与 JSON-RPC，不依赖真实账户。
- ViewModel 测试加载、成功、过期、未登录、CLI 缺失和多 Provider 选择持久化。
- 构建验证运行 `swift test`、`swift-format lint`、release build、codesign、`lipo`、zip 解压及 SHA-256 校验。
- 手工验收覆盖：
  - 真实 Codex 订阅账户的菜单栏数值与 Popover 一致。
  - OAuth 失败时 CLI 回退成功。
  - 断网后保留旧值并标记过期。
  - 中英文、深浅模式、登录启动和 Sparkle 检查更新。
  - Release zip 在 arm64 与 x86_64 Mac 上可启动。

## Assumptions

- v1 不包含 Claude、Antigravity、Grok、OpenAI API Key 账单、成本图表、Widget、CLI 或系统通知。
- 单 Codex 账户读取当前 `CODEX_HOME`；数据模型保留 account ID，为以后多账户扩展。
- Codex usage 属于可能变化的上游接口，因此解析必须宽容未知字段，并始终保留 CLI RPC 回退。
- Release 使用 ad-hoc 签名且不公证，与参考项目保持一致。
- 初始化 Git 和绑定 origin 已获授权；commit、tag、push、GitHub Secret 写入和正式发布不在本次自动执行范围。
