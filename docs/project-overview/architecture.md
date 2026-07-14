# CoinFlow 系统架构

> 最后更新：2026-07-07

---

## 一、四层架构

```
UI 层（SwiftUI + 三套主题）
  → 应用状态层（AppState + MainCoordinator）
    → 领域与能力层（Capture / Voice / Stats / Security）
      → 数据层（Database / Repositories / Sync / Feishu）
```

层间**单向依赖**，上层可引用下层，下层不知道上层。

---

## 二、UI 层（`Features/` + `Theme/`）

12 个业务模块，全部 SwiftUI MVVM：

| 模块 | 目录 | 核心 ViewModel |
|------|------|---------------|
| 首页 + 导航 | `Features/Main/` | `AppState`（全局） |
| 流水列表 | `Features/Records/` | `RecordsListViewModel` |
| 新建账单 | `Features/NewRecord/` | `NewRecordViewModel` |
| 账单详情 | `Features/RecordDetail/` | `RecordDetailViewModel` |
| 截图记账 | `Features/Capture/` | `OCERouter` / `CaptureConfirmView` |
| 语音记账 | `Features/Voice/` | `VoiceWizardViewModel`（7-phase 状态机） |
| 统计分析 | `Features/Stats/` | `StatsViewModel` / `BillsSummaryService` |
| AA 分账 | `Features/AASplit/` | `AASplitListViewModel` |
| 分类管理 | `Features/Categories/` | - |
| 设置 | `Features/Settings/` | - |
| 同步状态 | `Features/Sync/` | - |
| 首次引导 | `Features/Onboarding/` | - |
| 公共组件 | `Features/Common/` | `MainCoordinator` / `AmountFormatter` |

### 主题系统（`Theme/`）

| 主题 | 核心文件 | 特征 |
|------|---------|------|
| Notion（默认） | `NotionTheme.swift` / `NotionColor.swift` | 深色优先、低饱和、stroke 卡片 |
| Liquid Glass | `LiquidGlassATheme.swift` | iOS 26+ 毛玻璃效果 |
| Animal Island | `AnimalIslandTheme.swift` | 动森风格：大地色 + 大圆角 pill + 3D 按键动效 |

---

## 三、应用状态层（`App/`）

| 组件 | 职责 |
|------|------|
| `CoinFlowApp` | `@main` 入口；ScenePhase 监听；privacy shield / biometric lock 叠加 |
| `AppState` | 全局 `@ObservableObject`：串行 bootstrap、DB/Seed/Feishu 三态聚合、跨 Tab 保活 |
| `BiometricLockView` | 冷启动 Face ID 锁屏 |
| `PrivacyShieldView` | 切后台时模糊遮罩 |
| `MainCoordinator` | 跨 Tab 跳转（如流水页 "+" → 切首页打开新建 Modal） |

### Bootstrap 序列

```
DatabaseManager.bootstrap()   → 打开 SQLCipher + PRAGMA key + 迁移
  → DefaultSeeder.seedIfNeeded()  → 默认账本 + 14 预设分类
    → M12/M13 一次性迁移
      → FeishuConfig 检查（不发起网络）
        → refreshDataSnapshot()
          → M9-Fix4 首次升级重置同步元数据
            → biometric / onboarding / syncAuto reconcile
```

---

## 四、领域能力层

### Capture：截图 OCR 三档路由

```
档 1：Vision 本地 OCR（confidence ≥ 0.6 且 amount 已识别）
  ↓ 失败
档 2：LLM 视觉（需配置 Vision Provider + QuotaService 月度配额）
  ↓ 失败
档 3：ReceiptParser 规则引擎兜底
```

### Voice：语音多笔记账 7-phase

```
idle → recording → asr → parsing → wizard → summary → [*]
```

- ASR：`SFSpeechRecognizer` 强制 `requiresOnDeviceRecognition=true`
- LLM：OpenAI 兼容协议，严格 JSON mode
- Wizard：逐笔确认/跳过/回跳，所有账单推迟到 `finalizeAllToDatabase` 统一入库

### Stats：LLM 账单总结

- 触发器：周一/月1/年1/1 自动 + 用户手动
- UserDefaults 节流（每天最多一次）
- `BillsSummaryService`（actor）生成 → NotificationCenter 广播 → 首页 banner

---

## 五、数据层（`Data/`）

### Database（SQLCipher 4）

| 组件 | 职责 |
|------|------|
| `DatabaseManager` 单例 | 打开/加密/迁移 |
| `Schema` v5 | DDL（6 张业务表 + 索引） |
| `Migrations` | v0→v5 迁移链，事务内执行 |
| `SQLBinder` | `Decimal↔TEXT` / `Date↔INTEGER` / `[String]↔JSON TEXT` |

### Repositories（6 个）

| Repository | 操作的表 |
|-----------|---------|
| `SQLiteRecordRepository` | record（核心 CRUD + 同步状态机） |
| `SQLiteCategoryRepository` | category |
| `SQLiteLedgerRepository` | ledger |
| `SQLiteVoiceSessionRepository` | voice_session |
| `SQLiteUserSettingsRepository` | user_settings（KV 配置） |
| `SQLiteBillsSummaryRepository` | bills_summary（LLM 总结） |

### Sync（同步引擎）

| 组件 | 职责 |
|------|------|
| `SyncQueue` (actor) | 批次 100 条、指数退避 1-32s、transient/permanent 分类、启动 reconcile |
| `SyncTrigger` | 写后触发 `Task.detached { tick() }` |
| `RecordBitableMapper` | Record ↔ 飞书 13 字段双向编解码 |
| `RemoteRecordPuller` | 手动拉取：分页 200/页 search → 本地缺失 INSERT |
| `SyncLogger` | 结构化日志 |

### Feishu（飞书客户端）

| 组件 | 职责 |
|------|------|
| `FeishuBitableClient` (actor) | HTTP 矩阵 12 个 API（CRUD/批量删除/附件上传下载/建表） |
| `FeishuTokenManager` (actor) | tenant_access_token 内存缓存 + 过期前 5min 刷新 + 401/403 强制 invalidate |

---

## 六、数据流（单向）

```
用户操作 → View → ViewModel → Repository → SQLite (sync_status='pending')
                                                    ↓
                                          RecordChangeNotifier.broadcast()
                                                    ↓
                                          UI 自动刷新（@Observable）
                                                    ↓
                                          SyncTrigger.fire → SyncQueue.tick
                                                    ↓
                                          FeishuBitableClient.create/update
                                                    ↓
                                          markSynced + remoteId 回写
```

---

## 七、跨组件通信

| 场景 | 机制 |
|------|------|
| 流水页 "+" → 切首页打开新建 Modal | `MainCoordinator.pendingAction` |
| 截图剪贴板 → 任意 Tab 接收 | `ScreenshotInbox.imageSubject`（Combine PassthroughSubject） |
| LLM 总结生成 → 首页 banner | `NotificationCenter` + `AppState.pendingSummaryPush` |
| 数据变更 → 各 ViewModel 刷新 | `RecordChangeNotifier`（Combine Subject 单例） |
| 配置变更 | `SystemConfigStore.didChangeNotification` |
| 飞书 bitable 元数据变更 | `FeishuConfig.bitableMetadataDidChange` |

---

## 八、状态机

### Record 同步状态

```
pending → syncing → synced（成功）
pending → syncing → failed → dead（重试 5 次上限）
dead → pending（用户点击"全部重试"→ resetDeadRetries）
synced → pending（编辑后 updated_at 变化）
```

### 飞书 Bitable Bootstrap

```
notConfigured → configuredWaitingTable → ready
ready → configuredWaitingTable（resetBitableCache）
configuredWaitingTable → ready（1002/91402 失效降级清缓存重建）
```

---

## 九、数据库 Schema（v5）

| 表 | 用途 | 核心字段 |
|----|------|---------|
| `ledger` | 账本 | id, name, type, timezone |
| `category` | 分类 | id, name, kind, icon, color_hex, is_preset |
| `record` | 流水（核心） | id, ledger_id, category_id, amount, occurred_at, note, source, merchant_channel, sync_status, remote_id, bill_group_id |
| `voice_session` | 语音会话日志 | id, asr_engine, asr_text, parser_raw_json, status |
| `user_settings` | KV 配置 | key, value |
| `bills_summary` | LLM 总结（M10） | period_kind, period_start, total_expense, summary_text, summary_digest |
| `quota_usage` | LLM/OCR 月度配额 | month, engine, count |

### 索引

- `idx_record_ledger_time(ledger_id, occurred_at DESC) WHERE deleted_at IS NULL` — 流水列表主路径
- `idx_record_sync_status(sync_status) WHERE sync_status IN ('pending','failed')` — 同步队列扫描
- `idx_bills_summary_period(period_kind, period_start)` UNIQUE — upsert 去重
