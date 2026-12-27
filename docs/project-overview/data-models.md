# CoinFlow 数据模型设计

> 最后更新：2026-07-07

---

## 一、核心模型

### 1.1 Record（流水，核心表）

| 列 | 类型 | 说明 |
|----|------|------|
| `id` | TEXT PK | UUID，同时作为飞书记录的"单据ID"列 |
| `ledger_id` | TEXT NOT NULL | FK → ledger.id |
| `category_id` | TEXT NOT NULL | FK → category.id |
| `bill_group_id` | TEXT | M13：FK → bill_group.id |
| `amount` | TEXT NOT NULL | `Decimal` 字符串，禁用 Double |
| `currency` | TEXT DEFAULT 'CNY' | ISO 4217 |
| `occurred_at` | INTEGER NOT NULL | UTC 秒 |
| `timezone` | TEXT NOT NULL | IANA 时区 |
| `note` | TEXT | 账单描述（写入飞书主键列） |
| `source` | TEXT NOT NULL | `manual` / `ocrVision` / `ocrLLM` / `voiceLLM` / `ruleEngine` |
| `merchant_channel` | TEXT | 微信/支付宝/抖音/银行/其他 |
| `sync_status` | TEXT DEFAULT 'pending' | `pending` / `syncing` / `synced` / `failed` |
| `remote_id` | TEXT | 飞书 record_id |
| `sync_attempts` | INTEGER DEFAULT 0 | 上限 5 |
| `attachment_local_path` | TEXT | OCR 截图本地缓存路径 |
| `attachment_remote_token` | TEXT | 飞书素材 file_token |
| `created_at` / `updated_at` | INTEGER NOT NULL | UTC 秒 |
| `deleted_at` | INTEGER | 软删除 |

### 1.2 Category（分类）

| 列 | 类型 | 说明 |
|----|------|------|
| `id` | TEXT PK | UUID |
| `name` | TEXT NOT NULL | 分类名称 |
| `kind` | TEXT NOT NULL | `expense` / `income` |
| `icon` | TEXT NOT NULL | SF Symbol name |
| `color_hex` | TEXT NOT NULL | Notion 调色板 hex |
| `sort_order` | INTEGER DEFAULT 0 | 排序 |
| `is_preset` | INTEGER DEFAULT 0 | 1 = 14 预设分类，不可删 |
| `deleted_at` | INTEGER | |

### 1.3 Ledger（账本）

| 列 | 类型 | 说明 |
|----|------|------|
| `id` | TEXT PK | UUID |
| `name` | TEXT NOT NULL | 账本名称 |
| `type` | TEXT NOT NULL | `personal` / `shared`（V2） |
| `timezone` | TEXT NOT NULL | IANA |
| `archived_at` | INTEGER | |
| `deleted_at` | INTEGER | |

### 1.4 BillGroup（账单分组，M13）

| 列 | 类型 | 说明 |
|----|------|------|
| `id` | TEXT PK | UUID |
| `name` | TEXT NOT NULL | 分组名称 |
| `emoji` | TEXT NOT NULL | 封面 emoji |
| `ledger_id` | TEXT NOT NULL | FK → ledger.id |
| `created_at` / `updated_at` | INTEGER | |
| `deleted_at` | INTEGER | |

### 1.5 VoiceSession（语音会话日志）

| 列 | 类型 | 说明 |
|----|------|------|
| `id` | TEXT PK | |
| `started_at` | INTEGER | |
| `duration_sec` | REAL | |
| `asr_engine` | TEXT | `local` / `cloud` |
| `asr_text` | TEXT | 转写文本 |
| `parser_engine` | TEXT | `llm` / `rule` |
| `parser_raw_json` | TEXT | LLM 原始 JSON |
| `parsed_count` | INTEGER | |
| `confirmed_count` | INTEGER | |
| `status` | TEXT | `recording` / `asrDone` / `parsing` / `done` / `cancelled` |

> 特殊：不带 `deleted_at`，用 `status='cancelled'` 表达终止。

### 1.6 BillsSummary（LLM 账单总结，M10）

| 列 | 类型 | 说明 |
|----|------|------|
| `id` | TEXT PK | UUID |
| `period_kind` | TEXT | `week` / `month` / `year` |
| `period_start` / `period_end` | INTEGER | 周期边界（毫秒 epoch） |
| `total_expense` / `total_income` | TEXT | Decimal 字符串 |
| `record_count` | INTEGER | 周期内未删账单笔数 |
| `snapshot_json` | TEXT | 喂给 LLM 的统计快照 |
| `summary_text` | TEXT | LLM 完整 markdown |
| `summary_digest` | TEXT | ≤30 字核心洞察 |
| `llm_provider` | TEXT | |
| `feishu_doc_token` / `feishu_doc_url` | TEXT | 飞书 record_id + URL |
| `feishu_sync_status` | TEXT | `pending` / `synced` / `failed` / `skipped` |
| `created_at` / `updated_at` / `deleted_at` | INTEGER | |

唯一索引：`(period_kind, period_start)` — 完整 index（非 partial，SQLite ON CONFLICT 不识别 partial）

---

## 二、飞书侧字段映射

### 2.1 账单主表（13 字段）

| 飞书字段（中文） | 类型 | 对应 Record 字段 |
|----------------|------|-----------------|
| 账单描述（主键） | 文本 | `note` |
| 渠道 | 单选 | `merchantChannel` |
| 单据ID | 文本 | `id` |
| 日期 | 日期时间 | `occurredAt` |
| 金额 | 数字 | `amount` |
| 货币 | 单选 | `currency` |
| 收支 | 单选 | 由 `category.kind` 派生 |
| 分类 | 文本 | `category.name` |
| 来源 | 单选 | `source` 中文映射 |
| 附件 | 附件 | `attachmentRemoteToken` |
| 创建时间 | 日期时间 | `createdAt` |
| 更新时间 | 日期时间 | `updatedAt` |
| 已删除 | 复选框 | `deletedAt != nil` |

### 2.2 账单总结独立表（12 字段）

| 飞书字段 | 类型 | 对应 |
|---------|------|------|
| 周期标签（主键） | 文本 | "2026-W19" / "2026-05" / "2026" |
| 总结ID | 文本 | `bills_summary.id` |
| 周期类型 | 单选 | 周报/月报/年报 |
| 起始/结束日期 | 日期时间 | |
| 总收入/总支出 | 数字 | |
| 笔数 | 数字 | |
| 一句话洞察 | 文本 | LLM digest |
| 完整总结 | 文本 | LLM markdown |
| LLM模型 | 文本 | provider 名 |
| 生成时间 | 日期时间 | |

---

## 三、缓存策略

| 缓存类型 | 介质 | 失效策略 |
|---------|------|---------|
| 飞书 tenant_access_token | 内存（actor） | 过期前 5min 刷新；401/403 强制 invalidate |
| 飞书 app_token / table_id | UserDefaults | resetBitableCache() 或 1002/91402 失效降级 |
| 启动早期状态镜像 | UserDefaults | bootstrap 后从 DB reconcile |
| OCR 截图 jpeg | Caches/Screenshots/ | 同步成功后上传飞书素材库即删除 |
| 飞书附件下载 | 内存 + 文件 | 临时 URL 5min 有效，按需拉 |
| LLM/OCR 月度配额 | SQLite quota_usage | 每月归零 |

---

## 四、迁移历史

| 版本 | 里程碑 | 内容 |
|------|--------|------|
| v1 | M1 | 初始建表：ledger / category / record / quota_usage / user_settings / voice_session |
| v2 | M9-Fix4 | record 增 attachment 列（OCR 截图归档） |
| v3 | M9-Fix5 | record 增 merchant_channel 列 |
| v4 | M10 | 新增 bills_summary 表 |
| v5 | M10-Fix1 | 修复 v4 的 partial unique index → 完整 index |
