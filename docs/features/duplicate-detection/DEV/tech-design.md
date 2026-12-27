# 添加账单重复检测 · 技术设计

## 方案概述

在保存账单前查询同账本内是否有相同金额+时间的记录。单笔场景弹 confirmationDialog 确认，多笔场景（语音记账）展示列表 sheet 逐项勾选。检测逻辑统一在 Repository 层，各 ViewModel 调用同一入口。

## 新增类型

### DuplicateSeverity

```swift
enum DuplicateSeverity {
    case possible   // 分钟匹配 → "可能重复"
    case likely     // 秒级匹配 → "大概率重复"
}
```

### DuplicateInfo（Repository 返回）

```swift
struct DuplicateInfo {
    let existingRecord: Record
    let severity: DuplicateSeverity
}
```

## 涉及文件

### 修改

| 文件 | 改动点 |
|------|--------|
| `Data/Repositories/RecordRepository.swift` | 协议新增 `findDuplicates` 方法；`SQLiteRecordRepository` 实现 |
| `Features/NewRecord/NewRecordViewModel.swift` | 新增 `checkDuplicates()`、`forceSave()`；`save()` 返回前先检测 |
| `Features/NewRecord/NewRecordModal.swift` | 新增 `.confirmationDialog` 重复提示弹窗 |
| `Features/Voice/VoiceWizardViewModel.swift` | 新增 `checkDuplicatesForConfirmed()`、`finalizeCheckedToDatabase()` |
| `Features/Voice/VoiceSummaryView.swift` | onDone 前先检测重复；新增 duplicate list sheet |

## 数据流

### 单笔（NewRecordModal）

```
用户点"保存"
  → vm.save()
    → repo.findDuplicates(occurredAt, amount, ledgerId)
    → 无重复 → insert → 返回 Record → dismiss
    → 有重复 → 设置 vm.pendingDuplicates → 返回 nil
  → View 检测到 pendingDuplicates ≠ nil
    → 弹出 confirmationDialog（含重复等级 icon + 已有记录摘要）
    → 用户点"仍然添加" → vm.forceSave() → insert → dismiss
    → 用户点"取消" → 清空 pendingDuplicates，留在编辑页
```

### 多笔（VoiceSummaryView）

```
用户点"查看流水"
  → vm.checkDuplicatesForConfirmed()
    → 逐笔调用 repo.findDuplicates()
    → 全部无重复 → 直接 finalizeAllToDatabase() → dismiss
    → 部分/全部重复 → 存储 duplicateResults → 返回 true
  → View 弹出 duplicate list sheet
    → 每行：账单摘要 + 重复等级 badge + Toggle（默认关）
    → 用户勾选需要强制添加的项 → 点"确认添加"
    → vm.finalizeCheckedToDatabase(checkedBillIds)
    → 只 insert 勾选项
    → dismiss
```

## SQL 查询

```sql
SELECT * FROM record
WHERE ledger_id = ?
  AND amount = ?
  AND deleted_at IS NULL
  AND strftime('%Y-%m-%d %H:%M', occurred_at) = strftime('%Y-%m-%d %H:%M', ?)
```

分钟匹配拉到内存，Swift 侧按秒级区分 severity。

## Schema 变更

无。纯查询逻辑，不涉及表结构改动。

## 风险评估

- **性能**：单次查询，同账本内记录量 < 10000，索引 `idx_record_ledger` 已覆盖，毫秒级
- **OCR 路径**：`CaptureConfirmView` 复用 `NewRecordViewModel`，自动获得检测
- **AA 占位流水**：直接 `insert()` 不经过 ViewModel，不受影响
- **编辑已有账单**：不经过 `save()`，不受影响
- **向后兼容**：纯新增逻辑，不改变现有 API 契约
