# 账单导入 · 实现记录

## 新建文件

| 文件 | 职责 |
|------|------|
| `Features/Settings/BillImport/BillImportParser.swift` | CSV 解析：GBK 解码、平台识别、列映射、去重检查 |
| `Features/Settings/BillImport/BillImportCategoryMapper.swift` | 支付宝固定映射表 + 微信关键词优先级匹配 |
| `Features/Settings/BillImport/BillImportViewModel.swift` | 解析调度、选择状态管理、批量写入 |
| `Features/Settings/BillImport/BillImportPreviewView.swift` | 预览页 UI |

## 修改文件

`Features/Settings/DataImportExportView.swift` — 替换 "从 CSV 导入" 占位为 `.fileImporter` + `.navigationDestination` 到 `BillImportPreviewView`

## 关键决策

1. MVP 仅支持 CSV（微信也支持导出 CSV），规避 XLSX 解析库依赖
2. GBK 用 `CFStringEncoding(0x0634)`（GB18030 超集），零依赖
3. 无 Schema 变更 — 复用 `merchant_channel`（M9-Fix5）+ `RecordSource.manual`
4. 去重在解析时完成（内存比对），避免逐笔 SQL 查询
5. 复用 `CategoryPickerSheet`，不重复造轮子

## 未实现（P1/P2）

- XLSX / 加密 ZIP 解压（P1）
- LLM 智能分类（P2）
- 分类映射用户自定义配置（P2）
