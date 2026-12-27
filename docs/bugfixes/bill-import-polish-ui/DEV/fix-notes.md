# Polish 说明：账单导入 UI 优化 + 账单分组支持 + 时间格式修正

**日期**: 2026-07-14
**分支**: `order-group`

## 修改文件

### 1. `BillImportPlatformPickerView.swift` — 平台选择卡片样式优化

| 改动 | 说明 |
|------|------|
| 卡片背景 | 改为 `Color.surfaceOverlay` + `Color.border` 描边，匹配 `NotionTheme.radiusCard` |
| 图标区域 | 改为 `RoundedRectangle` 背景（`iconColor.opacity(0.12)`）的 badge 风格，与 `RecordRow.iconBadge` 一致 |
| 描述文案 | 卡片底部提示改为更精简的描述，替代原有的混合 tip 文案 |
| 获取账单指引 | 更新微信路径：我 → 支付 → 改为 → 我 → 服务 |
| 主题统一 | 使用 `NotionTheme` 间距/色彩/圆角常量取代硬编码值 |

### 2. `BillImportPreviewView.swift` — 预览卡片样式 + 账单分组 + 时间格式

| 改动 | 说明 |
|------|------|
| 卡片布局 | `HStack(selection + VStack(info))` 结构化布局，信息更清晰 |
| 标签按钮 | 统一为 `tagButton()` 组件：分类和分组标签均用胶囊按钮风格，点击弹出 picker |
| 账单分组 | 新增 `showBillGroupPickerFor` 状态 + `BillGroupPickerSheet` sheet；卡片上显示分组标签 |
| 时间格式 | `MM/dd HH:mm` → `yyyy-MM-dd HH:mm:ss`，匹配用户要求 |
| 数据加载 | `onAppear` 时加载 `availableGroups`，用于分组标签显示 |

### 3. `BillImportParser.swift` — `ImportedBill` 模型扩展

| 改动 | 说明 |
|------|------|
| `billGroupId: String` | ImportedBill 新增字段，默认值为 `DefaultSeeder.defaultBillGroupId` |
| 支付宝/微信解析 | 创建 `ImportedBill` 时传入 `billGroupId` |

### 4. `BillImportViewModel.swift` — 账单分组编辑支持

| 改动 | 说明 |
|------|------|
| `updateBillGroup(for:billGroup:)` | 新增方法，更新 `result.bills[idx].billGroupId` |
| `confirmImport()` | `billGroupId: "other"` → `bill.billGroupId`，写入用户选择的分组 |

### 5. `RecordDetailViewModel.swift` — 时间格式修正

| 改动 | 说明 |
|------|------|
| `occurredAtDisplay` | `yyyy-MM-dd HH:mm` → `yyyy-MM-dd HH:mm:ss` |

## 行为变化

| 场景 | 优化前 | 优化后 |
|------|--------|--------|
| 平台选择卡片 | 纯色背景 + 基本边框 | surfaceOverlay 背景 + border 描边 + icon badge |
| 预览卡片布局 | 紧凑 HStack，信息密集 | 结构化排列（时间/金额/备注/标签按钮） |
| 分类选择 | 蓝色胶囊按钮 | 与账单分组统一的 `tagButton` 胶囊 |
| 账单分组 | 不支持，固定写死 "other" | 可在预览页通过「分组」标签修改 |
| 预览时间格式 | `06/30 14:30` | `2026-06-30 14:30:00` |
| 记录详情时间 | `2026-06-30 14:30` | `2026-06-30 14:30:00` |
