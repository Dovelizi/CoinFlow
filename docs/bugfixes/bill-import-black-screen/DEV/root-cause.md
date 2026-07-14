# 根因分析：账单导入后黑屏无反应

**日期**: 2026-07-14
**影响范围**: `DataImportExportView`（导入入口）、`BillImportPreviewView`（预览页）

## 现象

用户在平台选择页选中「支付宝」或「微信」→ 文件选择器选择 `.csv` / `.xlsx` 文件 → 文件拷贝到沙盒后弹出空白的黑色 sheet，无任何 UI 呈现。日志仅打印到 Step4（copyToSandbox success），无 Step5。

## 根因 1：`selectedPlatform` 在 sheet 呈现前被清空

**位置**: `DataImportExportView.swift:159-161`

```swift
.onChange(of: showDocumentPicker) { isShowing in
    if !isShowing { selectedPlatform = nil }
}
```

**执行时序**：

```
1. 用户选择文件，fileImporter 回调触发
2. 回调中开 Task 异步执行 copyToSandbox（await）
3. 文件选择器立即 dismiss → showDocumentPicker = false
4. .onChange(of: showDocumentPicker) 执行 → selectedPlatform = nil
5. copyToSandbox 完成 → importFileURL 赋值 + navigateToPreview = true
6. sheet 呈现，body 中 `if let platform = selectedPlatform` → **nil，body 为空**
```

sheet 的 `if let` 守卫失败导致 body 返回 `EmptyView`，呈现纯黑/白空 sheet。

## 修复方案

`DataImportExportView` 新增 `pendingImportPlatform: ImportPlatform?` 状态，在用户选择平台的时刻立即保存，sheet 用此字段而非 `selectedPlatform`：

```swift
.onChange(of: selectedPlatform) { platform in
    guard let p = platform else { return }
    pendingImportPlatform = p  // 立即保存，不受后续文件选择器生命周期影响
    showDocumentPicker = true
}

.sheet(isPresented: $navigateToPreview) {
    if let url = importFileURL, let platform = pendingImportPlatform {
        // ✅ 稳定获取 platform
    }
}

.onChange(of: navigateToPreview) { isShowing in
    if !isShowing {
        pendingImportPlatform = nil
        importFileURL = nil
    }
}
```

## 副根因 2：解析过程中无任何进度反馈（用户体验问题）

解析（XLSX 解压 + XML 解析 + 行映射）在 `Task.detached` 中后台执行，耗时几秒到十几秒。期间 UI 只有一个 `ProgressView("解析账单中...")`，用户无法感知进度，进一步加剧"黑屏无反应"的观感。

**修复**：添加实时进度回调机制
- `BillImportParser.parse()` 增加 `onProgress: ParseProgressCallback?` 参数
- 每次处理完一行后调用 `onProgress(parsed, total)`
- `BillImportViewModel` 通过 `@Published parseProgress` 发布进度
- `BillImportPreviewView` 显示实时进度 + 进度条
