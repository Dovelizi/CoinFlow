# 添加账单重复检测 · 实现笔记

## 改动文件清单

| 文件 | 改动类型 | 说明 |
|------|---------|------|
| `Data/Repositories/RecordRepository.swift` | 修改 | 新增 `DuplicateSeverity`、`DuplicateInfo` 类型；协议 + 实现 `findDuplicates` |
| `Features/NewRecord/NewRecordViewModel.swift` | 修改 | 新增 `pendingDuplicates`、`forceSave()`、`clearDuplicates()`；`save()` 加重复检测 |
| `Features/NewRecord/NewRecordModal.swift` | 修改 | 新增 `confirmationDialog` + `duplicateAlertTitle`/`duplicateAlertMessage` 辅助方法 |
| `Features/Voice/VoiceWizardViewModel.swift` | 修改 | 新增 `BillDuplicateResult`、`confirmedDuplicateResults`、`checkedDuplicateIds`、`checkDuplicatesForConfirmed()`、`finalizeCheckedToDatabase(forceAddBillIds:)`、`clearDuplicateResults()` |
| `Features/Voice/VoiceWizardContainerView.swift` | 修改 | 修改 summary `onDone` 先检测重复；新增 `duplicateBillListSheet`、`duplicateRow`、`duplicateBadge`、`duplicateBottomBar` |

## 关键设计决策

1. **检测在 ViewModel 层**：Repository 提供纯查询，ViewModel 编排检测 + 确认流程
2. **单笔/多笔分流**：单笔用 confirmationDialog（系统弹窗），多笔用 sheet（需要列表 + Toggle）
3. **重复不阻止写入**：始终由用户决定是否强制添加
4. **AA 占位跳过**：AASplitService 直接调 `insert()`，不经过 ViewModel 检测

## 测试要点

- 手动新建：同金额 + 同秒 → "大概率重复" dialog → 确认 → 保存成功
- 手动新建：同金额 + 同分不同秒 → "可能重复" dialog → 取消 → 留在编辑页
- 手动新建：无重复 → 直接保存，无弹窗
- 语音记账：全部无重复 → 直接入库
- 语音记账：部分重复 → 展示列表 sheet → 默认全不勾选 → 勾选后仅保存勾选项
- 语音记账：全部重复 → 展示列表 → 一项都不勾 → 仅保存无重复项 → dismiss
- OCR 截图：与手动新建行为一致
- AA 占位流水：不做检测，直接写入
- 编辑已有账单：不做检测
