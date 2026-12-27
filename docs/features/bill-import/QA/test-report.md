# 账单导入 · 测试报告

**当前状态**：单元测试完成 / 真机测试待执行

## 单元测试

| 文件 | 用例数 | 覆盖 |
|------|--------|------|
| `BillImportParserTests` | 9 | GBK 解码、金额 normalize、日期解析、平台识别、CSV 拆分 |
| `BillImportCategoryMapperTests` | 13 | 支付宝映射表、微信关键词、优先级、fallback、退款/收入 |

> 需在 Xcode 中运行 `Cmd+U` 验证通过。

## 真机测试

| 类型 | 用例 | 状态 |
|------|------|------|
| 功能 | 13 | ⬜ 待执行 |
| 去重 | 2 | ⬜ 待执行 |
| 边界 | 3 | ⬜ 待执行 |
| 完整性 | 3 | ⬜ 待执行 |

> 真机测试：Xcode 构建到 iPhone → CSV 传至文件 App → 按 test-cases.md 操作。
