# 修复说明：账单导入黑屏 + 解析进度动画

**日期**: 2026-07-14
**分支**: `order-group`

## 修改文件

### 1. `Features/Settings/DataImportExportView.swift`

| 改动 | 说明 |
|------|------|
| `pendingImportPlatform` 状态 | 新增 `@State`，在用户选择平台时立即保存，不被文件选择器 dismiss 清空 |
| `.sheet(isPresented:content:)` | 使用 `previewSheet()` 提取方法，引用 `pendingImportPlatform` 替代 `selectedPlatform` |
| `.onChange(of: navigateToPreview)` | 新增，sheet 关闭时清理 `pendingImportPlatform` 和 `importFileURL` |
| `previewSheet()` | 提取为 `@ViewBuilder` 方法，解决 SwiftUI 编译器类型推断超时 |
| Step5 日志 | sheet 呈现时打印 `[BillImport] Step5`（含 platform 和文件名），失败时打印 FAILED |

### 2. `Features/Settings/BillImport/BillImportParser.swift`

| 改动 | 说明 |
|------|------|
| `BillImportResult.totalRowCount` | 新增字段，记录 CSV/XLSX 总行数 |
| `ParseProgress` 类型 | 新增 `(parsed: Int, total: Int)` 进度模型 |
| `ParseProgressCallback` 类型别名 | `@Sendable (Int, Int) -> Void`，后台线程调用 |
| `parse()` 签名 | 新增 `onProgress: ParseProgressCallback? = nil` 可选参数 |
| `parseCSVRows()` | 每处理一行后调用 `onProgress(processedRowCount, totalRows)` |
| WeChat 解析 | XLSX 逐行映射后调用 `onProgress(i + 1, total)` |

### 3. `Features/Settings/BillImport/BillImportViewModel.swift`

| 改动 | 说明 |
|------|------|
| `@Published parseProgress` | 新增，观察解析进度 |
| `parseFile()` | 初始化时清空 `parseProgress`；传入 `onProgress` 回调更新 UI；完成后清空 |

### 4. `Features/Settings/BillImport/BillImportPreviewView.swift`

| 改动 | 说明 |
|------|------|
| 加载状态 UI | 替换简单 spinner 为两阶段 UI（准备 → 逐条进度） |

## 行为变化

| 场景 | 修复前 | 修复后 |
|------|--------|--------|
| 选择文件后 | 空 sheet（黑屏） | 立即显示「正在读取文件...」 spinner |
| CSV 解析中 | `ProgressView("解析账单中...")` | 进度条 +「正在解析第 32 / 78 条」实时计数 |
| XLSX 解析中 | 同上 | 同上 |
| 解析完成 | 黑屏 → 突然出现列表 | 进度条填满 → 平滑过渡到列表 |
| sheet 关闭后清理 | 无（状态残留） | 清理 `pendingImportPlatform` + `importFileURL` |
