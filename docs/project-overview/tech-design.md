# CoinFlow 技术方案设计

> 最后更新：2026-07-07

---

## 一、技术选型

### 1.1 平台与语言

| 项 | 选择 | 理由 |
|---|------|------|
| 平台 | iOS 26.0+ | 使用 SwiftUI 新 API（PhotosPicker / presentationDetents / safeAreaInset） |
| 语言 | Swift 5.9+ | Strict Concurrency / actor / `@MainActor` |
| UI 框架 | SwiftUI 100% | 无 UIKit View 主路径；仅在键盘体验细节处包 UIKit |
| 架构 | MVVM + Repository | `@Observable` + `@Bindable` |
| 包管理 | SPM | 仅 2 个依赖 |
| 工程生成 | 脚本化 `gen_xcodeproj.py` | 避免多人合并 pbxproj 冲突 |

### 1.2 外部依赖（SPM）

| 库 | 用途 |
|---|------|
| SQLCipher.swift 4.10.0 | 本地 256-bit AES 加密 SQLite |
| swift-markdown-ui | M10 账单总结浮窗 markdown 渲染 |

> 刻意保持极轻依赖。HTTP 走 `URLSession`，状态管理走 SwiftUI 原生 Combine。

### 1.3 平台 SDK 能力

| SDK | 用途 |
|-----|------|
| SQLCipher / SQLite3 | 本地加密存储 |
| Security / Keychain | 数据库密钥（`AfterFirstUnlockThisDeviceOnly`） |
| LocalAuthentication | Face ID / Touch ID 启动锁 |
| Vision | 本地 OCR 文字识别（档 1） |
| Speech (SFSpeechRecognizer) | 强制 onDevice 本地 ASR |
| AVFoundation | AAC-LC 录音 |
| PhotosUI | 截图选择 |
| AppIntents | Back Tap → Shortcuts → 唤醒 App |
| Charts（iOS 16+） | 统计页图表 |

### 1.4 LLM Provider 矩阵

所有 Provider 统一走 OpenAI 兼容协议，用户在设置中切换：

| Provider | 文本（语音多笔） | 视觉（OCR） | 总结（M10） | 默认模型 |
|----------|:---:|:---:|:---:|------|
| modelscope（魔搭） | ✅ | ✅ | ✅ | Kimi-K2.5 / Qwen3-VL |
| deepseek | ✅ | - | ✅ | deepseek-v4-flash |
| stub | - | - | - | 不发起请求；走规则引擎兜底 |

---

## 二、为什么这样做

### 2.1 架构选择：分层 + MVVM + Repository

| 候选 | 结论 |
|------|------|
| VIPER / Clean Architecture | ❌ 单人小团队，样板代码增加 4-5 倍 |
| MVVM + Repository | ✅ SwiftUI 原生支持，`@Observable` 自动驱动 View 重渲染 |
| CoreData | ❌ 迁移成本高、不支持透明加密、与 MVVM 测试隔离差 |
| Realm | ❌ ~10MB 二进制依赖 |
| SQLCipher 4 + 直接 sqlite3 | ✅ 透明加密、极轻、可控性最高 |

### 2.2 同步方案：飞书多维表格

| 候选 | 结论 |
|------|------|
| iCloud / CloudKit | ❌ 无表结构化查询，用户无法直接做报表 |
| Firebase | ❌ Blaze 计费门槛 + 国内网络不稳 |
| 自建后端 | ❌ 运维成本过高 |
| 飞书多维表格 | ✅ 用户自带账号、免运维、原生表格视图、免费额度够用 |

### 2.3 云端不加密

飞书侧明文存储。理由：飞书多维表格的主要价值是让用户自己在飞书侧做统计/查看/汇总，加密会让这个价值归零。账单数据敏感度由用户自己的 iOS 设备锁 + 飞书账号安全共同负责。

---

## 三、核心设计决策

| 决策 | 内容 |
|------|------|
| 金额精度 | `Decimal` 全栈，SQLite TEXT 列存储，禁用 `Double` |
| 时间统一 UTC | `occurred_at: INTEGER` UTC 秒 + `timezone: TEXT` IANA |
| 软删除 | 所有业务表 `deleted_at`；`voice_session` 例外用 `status='cancelled'` |
| SQL 100% 参数化 | `SQLBinder` 统一类型互转；动态列名走 `precondition` 白名单 |
| 路由可降级 | OCR/ASR/LLM 三档路由，失败自动降级不阻塞主流程 |
| 同步不阻塞 UI | `SyncQueue` 后台 actor + 指数退避 |
| 同步元操作不污染 `updated_at` | 保证 pendingSync FIFO 真实序 |
| 密钥不进代码 | `Config.plist` `.gitignore` |
| 极轻依赖 | 仅 2 个 SPM 包 |
