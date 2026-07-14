# 账单导入 · 技术设计

## 方案概述

用户在支付宝/微信 App 内导出 CSV 账单 → 下载到 iPhone → CoinFlow 选择文件 → 解析 → 预览页确认 → 批量写入 Record 表 → 触发飞书同步。

**MVP 策略**：首批仅支持 CSV 格式（支付宝和微信均支持导出 CSV），XLSX 列为 P1。

---

## 涉及文件

### 新建文件

```
Features/Settings/BillImport/
├── BillImportViewModel.swift       # 解析 + 映射 + 去重 + 批量写入
├── BillImportPreviewView.swift     # 预览页 UI（卡片列表 + 确认导入）
├── BillImportCategoryMapper.swift  # 分类映射规则（支付宝映射表 + 微信关键词引擎）
└── BillImportParser.swift          # CSV 解析器（GBK 解码 + 列映射）
```

### 修改文件

| 文件 | 改动 |
|------|------|
| `Features/Settings/DataImportExportView.swift` | "从 CSV 导入" 占位行 → 替换为激活 `.fileImporter` + 导航到 `BillImportPreviewView` |
| `Features/Settings/SettingsView.swift` | 无需改动（`DataImportExportView` 已是 `.navigationDestination`） |
| `Data/Models/Record.swift` | 无需改动（复用 `RecordSource.manual` + `merchantChannel` 现有字段） |

---

## 数据流

```
用户点「导入账单」
    │
    ▼
.fileImporter(isPresented:allowedContentTypes:[.commaSeparatedText])
    │ 用户选择 CSV 文件
    ▼
BillImportViewModel.parseCSV(url)
    │
    ├─ 读取文件 Data
    ├─ encoding 检测：先试 UTF-8，失败 → GBK（CFStringEncoding 0x0634）
    ├─ 平台识别：扫描首行 header
    │   ├─ 含 "记录时间,分类,收支类型" → 支付宝
    │   └─ 含 "交易时间,交易类型,交易对方" → 微信
    ├─ 跳过头部（支付宝 9 行 / 微信 17 行）
    ├─ 逐行解析 + 列映射 → [ImportedBill]
    ├─ 分类映射（支付宝直映射 / 微信关键词匹配）
    ├─ 去重检查：日期+金额+渠道 vs 本地 Record 表
    └─ 返回 [ImportedBill] + dupCount
    │
    ▼
BillImportPreviewView
    │
    ├─ 卡片列表（可滑动切换分类、全选/取消）
    ├─ 用户确认 → vm.confirmImport(selectedBills)
    │
    ▼
BillImportViewModel.confirmImport()
    │
    ├─ for each ImportedBill → build Record(categoryId, amount, note, merchantChannel, ...)
    ├─ SQLiteRecordRepository.insert(record)
    ├─ RecordChangeNotifier.broadcast()
    └─ SyncTrigger.fire(reason:"newRecord")
```

---

## 数据模型

### ImportedBill（中间模型，视图层使用）

```swift
struct ImportedBill: Identifiable {
    let id = UUID()
    let occurredAt: Date
    let amount: Decimal
    let direction: CategoryKind         // .expense or .income
    var categoryId: String             // 预填分类（可被用户修改）
    let note: String
    let merchantChannel: String        // "支付宝" or "微信"
    let originalCategory: String?      // 平台原始分类文本（调试用）
    let isDuplicate: Bool              // 去重标记
    let rawRow: [String: String]       // 原始行数据（调试用）
}
```

### BillImportResult（解析结果）

```swift
struct BillImportResult {
    let platform: ImportPlatform       // .alipay / .wechat
    let bills: [ImportedBill]
    let duplicateCount: Int
    let parseErrors: [ParseError]
}
```

---

## CSV 解析规则

### 支付宝（GBK 编码）

| CSV 列 | → ImportedBill 字段 | 处理 |
|--------|-------------------|------|
| `记录时间` | `occurredAt` | `yyyy-MM-dd HH:mm:ss` → Date |
| `分类` | `originalCategory` + `categoryId`（映射） | 查找映射表 |
| `收支类型` | `direction` | "支出"→expense；"不计收支"+备注含"退款"→income |
| `金额` | `amount` | normalize 中文逗号 `，`→`""` → Decimal |
| `备注` | `note` | 直接映射 |
| `账户` | 用于 `paymentChannel`（暂存 note 末尾可选） | — |
| `来源` | 忽略 | — |
| `标签` | 忽略 | — |

### 微信（UTF-8 CSV）

| CSV 列 | → ImportedBill 字段 | 处理 |
|--------|-------------------|------|
| `交易时间` | `occurredAt` | `yyyy-MM-dd HH:mm:ss` → Date |
| `交易类型` | 辅助分类判断 | 商户消费→expense；群收款→查收/支列 |
| `交易对方` | 用于 note + 关键词匹配 | — |
| `商品` | append to note（如有） | — |
| `收/支` | `direction` | "支出"→expense，"收入"→income |
| `金额(元)` | `amount` | 直接 Decimal |
| `支付方式` | 提取银行名（忽略卡号） | — |
| `当前状态` | 忽略 | — |
| `交易单号` | 忽略 | — |
| `商户单号` | 忽略 | — |
| `备注` | append to note（如非 `/`） | — |

---

## 分类映射器设计

### BillImportCategoryMapper

```swift
enum BillImportCategoryMapper {
    /// 支付宝：查固定映射表
    static func mapAlipay(categoryName: String, categories: [Category]) -> String?
    
    /// 微信：关键词优先级匹配
    static func mapWeChat(merchant: String, product: String, categories: [Category]) -> String?
}
```

**实现要点**：
- 接收可用分类列表（从 `CategoryRepository.list()` 获取）
- 支付宝：查 `[String: String]` 固定映射字典，匹配 `category.name == 目标名称`
- 微信：遍历关键词规则表（按优先级），对 `交易对方` + `商品` 拼接文本做 `.contains()` 匹配
- 匹配失败 → 返回 `preset-expense-other` 或 `preset-income-other` 的 `id`
- 关键词配置硬编码在 mapper 中（不开辟用户配置，KISS 原则）

---

## GBK 解码方案

Swift 原生 `String.Encoding` 不支持 GBK。两种方案：

| 方案 | 实现 | 优缺点 |
|------|------|------|
| A: CFString | `CFStringConvertEncodingToNSStringEncoding(CFStringEncoding(0x0634))` → `String.Encoding` | 零依赖，iOS 原生支持 GB18030（向后兼容 GBK） |
| B: iconv | 通过 Darwin 的 `iconv_open("UTF-8", "GBK")` + `iconv()` 转码 | 更底层，需手动管理 buffer |

**选择方案 A**：`CFStringEncoding(0x0634)` 对应 GB18030（GBK 超集），iOS/macOS 系统级支持，无需额外依赖。

```swift
func decodeGBK(_ data: Data) -> String? {
    let gb18030 = CFStringEncoding(0x0634)
    let enc = CFStringConvertEncodingToNSStringEncoding(gb18030)
    let stringEncoding = String.Encoding(rawValue: enc)
    return String(data: data, encoding: stringEncoding)
}
```

---

## Schema 变更

**无。** 现有 `record` 表已有所有需要的列：
- `merchant_channel` TEXT — M9-Fix5 已添加，值为 "支付宝"/"微信"
- `source` TEXT — 复用 `RecordSource.manual`（用户已在预览页确认过）
- `amount` TEXT — Decimal
- `occurred_at` INTEGER — UTC 秒
- `note` TEXT — 商户/备注信息
- `category_id` TEXT — FK → category.id

---

## 预览页 UI 设计

### BillImportPreviewView

```
┌──────────────────────────────────────┐
│  ← 返回    导入预览（支付宝）   全选 ○  │  ← 自定义 NavBar
├──────────────────────────────────────┤
│                                      │
│  ┌────────────────────────────────┐  │
│  │ 06/30  34.00                    │  │  ← 单笔卡片
│  │ 扫经营码付款-给彭记卤味铺         │  │
│  │ [支付宝]            [餐饮 ▼]    │  │  ← 平台标签 + 分类选择器
│  └────────────────────────────────┘  │
│  ┌────────────────────────────────┐  │
│  │ 06/28  5.00                     │  │
│  │ 地铁-会展中心→茶光               │  │
│  │ [支付宝]            [交通 ▼]    │  │
│  └────────────────────────────────┘  │
│  ┌ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ┐  │
│  │ 06/25  45.42       ⚠️ 已存在   │  │  ← 去重记录灰色 + 标记
│  │ 新款科技织物磁吸壳...             │  │
│  │ [支付宝]            [购物 ▼]    │  │
│  └ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ┘  │
│                                      │
├──────────────────────────────────────┤
│   已选 76 / 78 笔   总计 ¥4,231.82   │  ← 底部固定栏
│          [ 确认导入 ]                 │
└──────────────────────────────────────┘
```

**交互细节**：
- 点击分类标签 → 弹出 `CategoryPickerSheet`（复用现有组件）
- 全选/取消 → 切换所有非去重记录的选中状态
- 去重卡片：灰色背景 + 右侧 "已存在" 标签 + 默认不勾选
- 底部栏 `.safeAreaInset(edge: .bottom)` 固定
- 导入完成后 → dismiss 返回设置页

---

## 与现有代码的关系

| 现有模块 | 复用方式 |
|---------|---------|
| `CategoryPickerSheet` | 直接复用（从 NewRecord 目录引用），用于预览页切换分类 |
| `SQLiteRecordRepository.insert(_:)` | 循环调用（当前无批量接口） |
| `RecordChangeNotifier.broadcast()` | insert 后自动触发，无需额外处理 |
| `SyncTrigger.fire(reason:)` | 循环结束后调用一次 |
| `DataImportExportView` | 替换占位的 "从 CSV 导入" 行为 |
| `NotionColor / NotionTheme` | 预览页卡片样式遵循现有颜色 token |
| `amountTint` | 预览页金额染色遵循现有设置 |

---

## 风险评估

| 风险 | 概率 | 影响 | 缓解措施 |
|------|------|------|---------|
| GBK 解码真机不可用 | 低 | 高（阻塞支付宝导入） | 方案 B iconv 作为 fallback |
| 微信 CSV 列结构变化 | 低 | 中 | 按 header 列名（非列序号）匹配；未识别列忽略 |
| 支付宝金额中文逗号变体 | 中 | 中 | normalize 覆盖全角逗号/空格/￥符号 |
| 大量记录导入性能 | 中 | 低 | 逐笔 insert 在 78 条规模下无问题；超过 500 条可考虑事务批处理 |
| 时间解析时区偏差 | 低 | 中 | CSV 中的时间均为 UTC+8（账单明文），解析后转为 UTC 存储 |
| 微信 CSV 中文乱码 | 低 | 高 | 微信导出 CSV 大概率 UTF-8 BOM；做 multi-encoding fallback 链 |

---

## 测试策略

### 单元测试（目标 80%+ 覆盖）

| 测试文件 | 覆盖内容 |
|---------|---------|
| `BillImportParserTests.swift` | GBK 解码、中文逗号 normalize、平台识别、行跳过、列映射、时间解析 |
| `BillImportCategoryMapperTests.swift` | 支付宝映射表完整性、微信关键词命中/未命中、优先级覆盖 |
| `BillImportViewModelTests.swift` | 去重逻辑、ImportedBill → Record 转换、方向判定 |
