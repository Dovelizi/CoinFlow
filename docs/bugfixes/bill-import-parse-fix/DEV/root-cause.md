# 根因分析：文件导入和剪切板粘贴不工作

**日期**: 2026-07-14
**影响范围**: `DataImportExportView`（导入入口）、`BillImportParser`（解析器）

## 现象

用户在设置页「数据导入 / 导出」中点击：
- 「导入账单文件（支付宝/微信）」→ 无法导入 / 文件选择器中文件被灰化
- 「从剪贴板导入」→ 粘贴后无反应 / 无法进入预览页

## 根因 1：文件选择器允许类型过窄

**位置**: `DataImportExportView.swift:105`

```swift
allowedContentTypes: [.commaSeparatedText]
```

只允许 `public.comma-separated-values-text`（CSV）。用户如果持有：
- 微信导出的 `.xlsx` 文件（`org.openxmlformats.spreadsheetml.sheet`）
- 微信加密 `.zip` 文件（`com.pkware.zip-archive`）

这些文件在系统文件选择器中会被**灰化不可选中**。

需求文档 F1 明确要求支持 `.csv` / `.xlsx` / `.zip`。

## 根因 2：解析器硬编码表头位置

**位置**: `BillImportParser.swift:106-109`

```swift
private static func headerInfo(for platform: ImportPlatform) -> (lineIndex: Int, skipCount: Int) {
    switch platform {
    case .alipay: return (9, 9)
    case .wechat: return (17, 17)
    }
}
```

表头行号固定，若支付宝/微信更新导出格式导致行号偏移，解析全量失败。
同时 `detectPlatform` 只搜前 5 行，表头在第 9/17 行时无法匹配列名。

## 根因 3：剪切板编码存在死代码

`UIPasteboard.general.string` 返回解码后的 String，`.data(using: .utf8)` 永远成功，
GBK fallback 分支不可达。不造成功能问题但增加冗余。

## 影响评估

| 严重程度 | 描述 |
|---------|------|
| HIGH | 文件选择器只能选 CSV，XLSX/ZIP 用户完全无法使用 |
| MEDIUM | 硬编码表头在格式变化时会全面失败 |
| LOW | 剪切板死代码不造成功能问题 |
