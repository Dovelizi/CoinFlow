# 修复说明：文件导入和剪切板粘贴不工作

**日期**: 2026-07-14
**分支**: `order-group`

## 修改文件

### 1. `Features/Settings/DataImportExportView.swift`

| 改动 | 说明 |
|------|------|
| `allowedContentTypes` | `[.commaSeparatedText]` → `[.commaSeparatedText, .spreadsheet, .zip]` |
| `copyToSandbox` 错误信息 | 提示确认文件已下载到本地，告知支持 CSV/XLSX/ZIP |
| `importFromClipboard` 日志 | 添加字符数、字节数、失败原因 print 日志 |
| `importFromClipboard` 编码 | 移除不可达 GBK fallback，简化编码逻辑 |
| 导入按钮标题 | "支付宝/微信" → "CSV / XLSX / ZIP" |

### 2. `Features/Settings/BillImport/BillImportParser.swift`

| 改动 | 说明 |
|------|------|
| `detectPlatform` | 搜索范围从 `prefix(5)` → 全文件扫描 |
| `headerInfo` | 签名变更为 `headerInfo(for:lines:) throws`，动态扫描表头行 |
| `parse()` 调用点 | 更新调用为 `try headerInfo(for:platform,lines:)` |

## 行为变化

| 场景 | 修复前 | 修复后 |
|------|--------|--------|
| 选择 XLSX/ZIP 文件 | 文件灰化无法选中 | 可选中并导入 |
| 表头行号偏移 | 报错"文件为空或格式不正确" | 动态定位，正确解析 |
| 剪切板粘贴 | 静默失败，无诊断 | 详细日志输出 |
| iCloud 文件 | 错误信息模糊 | 明确提示检查本地下载 |
