# uToken 🪙

[English](#english) | [简体中文](#简体中文)

---

<a name="简体中文"></a>
## 简体中文

`uToken` 是一款原生 macOS 菜单栏应用（macOS 14+），专门用于实时监控 AI 订阅服务（如 OpenAI Codex 等）的剩余额度比例与重置倒计时。

### 核心功能

- **菜单栏精简显示**：显示当前 Provider 图标、主周期 short label（如 `5h`）和剩余整数百分比（如 `5h: 82%`）。
- **详细 Popover 展开**：
  - 支持查看 5 小时额度窗口与 Weekly 额度窗口的实时百分比进度条及重置倒计时。
  - 模型专属额外限制窗口及 Codex Credits 当前余额展示。
  - 最后更新时间显示、手动一键刷新。
- **双重获取与自动回退策略**：
  1. 优先只读读取本地 `$CODEX_HOME/auth.json` 或 `~/.codex/auth.json` 获取 OAuth Token 访问 ChatGPT WHAM API。
  2. 当 OAuth 缺失或失效时，自动静默回退调用本地 `codex -s read-only -a untrusted app-server` 的 JSON-RPC 接口获取额度。
- **隐私与安全**：OAuth 令牌仅在内存中使用，绝不写入日志、持久化存储或UserDefaults。应用不上报遥测数据。
- **更新与自启**：支持开机登录时自动启动，并集成 Sparkle 自动更新检查。

### 本地构建与安装

1. **依赖环境**：macOS 14.0+，Xcode 15+ / Swift 6.0+
2. **克隆项目**：
   ```bash
   git clone https://github.com/jawQ/uToken.git
   cd uToken
   ```
3. **运行测试**：
   ```bash
   swift test
   ```
4. **打包 Release App**：
   ```bash
   ./scripts/build-app.sh
   ```
   若需直接安装到 `/Applications` 目录：
   ```bash
   ./scripts/build-app.sh --install
   ```

### 未公证应用的 Gatekeeper 处理

由于开源 Release 采用 Ad-Hoc 自签名且未经 Apple Notarization 公证，首次打开时系统可能提示“无法打开，因为无法验证开发者”。请按以下步骤操作：

1. 打开 macOS **系统设置 -> 隐私与安全性**。
2. 滚动到底部“安全性”区域，点击 **仍要打开** `uToken`。
3. 或在终端中手动移除隔离标志：
   ```bash
   xattr -d com.apple.quarantine /Applications/uToken.app
   ```

---

<a name="english"></a>
## English

`uToken` is a native macOS menu bar application (macOS 14+) built with Swift 6 and SwiftUI + AppKit. It offers real-time monitoring of AI subscription usage, percentage progress, and reset countdowns.

### Key Features

- **Compact Menu Bar Display**: Icon + primary window label + percentage (e.g. `5h: 82%`).
- **Comprehensive Popover Panel**:
  - Detailed 5h and Weekly limit progress bars with reset countdowns.
  - Model-specific extra rate-limit windows and Codex Credits balance.
  - Last updated timestamp, manual refresh, and settings.
- **Resilient Fallback Fetch Strategy**:
  1. Primary: Read-only access to `$CODEX_HOME/auth.json` or `~/.codex/auth.json` for ChatGPT API.
  2. Fallback: Local `codex -s read-only -a untrusted app-server` JSON-RPC rate-limits probe.
- **Privacy First**: Credentials never saved to disk or logs. No telemetry.

### Building from Source

```bash
swift test
./scripts/build-app.sh --install
```

### License

Distributed under the [MIT License](LICENSE).
