# CoinFlow

CoinFlow 是一个原生 iOS 记账 App：拍一张、说一句、打一行字，就能完成记账；账单一眼看清去向，数据则留在本地加密数据库或你自己的飞书多维表格里。

- **平台**：iOS 26+ · SwiftUI · Xcode 26+
- **设计语言**：Lieflat Mono（纸灰炭黑 · 发丝分隔 · 无阴影无渐变 · 自绘 24×24 图标与数据图形）+ 五套色彩体系
- **AI**：DeepSeek 全量接入，模型列表按 API Key 实时拉取，自动跟随最新 Flash 版本
- **数据**：本地 SQLCipher 256-bit AES 加密（密钥存 Keychain）；云端同步到用户自己的飞书多维表格
- **版本**：v2.0

---

## 界面预览

<table>
  <tr>
    <td align="center"><img src="docs/screenshots/01-home.png" width="240" alt="首页"><br><sub>首页 · Lieflat Mono</sub></td>
    <td align="center"><img src="docs/screenshots/02-records.png" width="240" alt="账单"><br><sub>账单流水 · 按月分组</sub></td>
    <td align="center"><img src="docs/screenshots/03-record-detail.png" width="240" alt="流水详情"><br><sub>流水详情 · 发丝分隔卡片</sub></td>
  </tr>
  <tr>
    <td align="center"><img src="docs/screenshots/04-ai-accounting.png" width="240" alt="AI 记账"><br><sub>AI 记账 · 快捷分析入口</sub></td>
    <td align="center"><img src="docs/screenshots/05-ai-structured-report.png" width="240" alt="AI 结构化账单报告"><br><sub>AI 结构化分析报告 · 指标 / 进度 / 要点</sub></td>
    <td align="center"><img src="docs/screenshots/06-ai-confirm.png" width="240" alt="AI 记账确认"><br><sub>AI 记账 · 勾选确认后入账</sub></td>
  </tr>
  <tr>
    <td align="center"><img src="docs/screenshots/07-ai-voice.png" width="240" alt="AI 语音输入"><br><sub>AI 记账 · 长按输入框语音输入</sub></td>
    <td align="center"><img src="docs/screenshots/08-stats-overview.png" width="240" alt="统计"><br><sub>统计 · 刻度环与发丝图表</sub></td>
    <td align="center"><img src="docs/screenshots/09-stats-more-reports.png" width="240" alt="更多分析"><br><sub>更多分析 · 总览 / 分析 / 管理</sub></td>
  </tr>
  <tr>
    <td align="center"><img src="docs/screenshots/10-analysis-trend.png" width="240" alt="收支趋势"><br><sub>收支趋势 · 发丝折线</sub></td>
    <td align="center"><img src="docs/screenshots/11-analysis-budget.png" width="240" alt="预算管理"><br><sub>预算管理 · 预算环</sub></td>
    <td align="center"><img src="docs/screenshots/12-analysis-category.png" width="240" alt="分类明细"><br><sub>分类明细 · 单分类下钻</sub></td>
  </tr>
  <tr>
    <td align="center"><img src="docs/screenshots/13-month-picker.png" width="240" alt="选择月份"><br><sub>选择月份</sub></td>
    <td align="center"><img src="docs/screenshots/14-aa-split.png" width="240" alt="AA 分账"><br><sub>AA 分账</sub></td>
    <td align="center"><img src="docs/screenshots/15-settings.png" width="240" alt="设置"><br><sub>我的 / 设置</sub></td>
  </tr>
  <tr>
    <td align="center"><img src="docs/screenshots/16-appearance.png" width="240" alt="主题与颜色"><br><sub>主题与颜色 · 五套色彩体系</sub></td>
    <td align="center"><img src="docs/screenshots/17-categories.png" width="240" alt="分类管理"><br><sub>分类管理</sub></td>
    <td align="center"><img src="docs/screenshots/18-category-editor.png" width="240" alt="新建分类"><br><sub>新建分类 · 图标选择器</sub></td>
  </tr>
</table>

<details>
<summary>设计研究稿：图标系统与多色模式</summary>

<table>
  <tr>
    <td align="center"><img src="docs/screenshots/19-design-icons.png" width="480" alt="CoinFlow 图标系统设计稿"><br><sub>24×24 网格、墨块实心 + 发丝刻度双方向</sub></td>
    <td align="center"><img src="docs/screenshots/20-design-color-systems.png" width="480" alt="CoinFlow 多色模式设计稿"><br><sub>青瓷蓝 / 椰林绿 / 编辑部红</sub></td>
  </tr>
</table>

</details>

---

## 功能概览

### AI 记账（DeepSeek）

底部 Tab 中的 **AI 记账** 把记账、查账、分析收在同一个对话入口里：

- **一句话记账**：输入「今天打车 18 块，中午吃饭 35」或「收到红包 200」，模型解析成结构化流水；识别后先展示**可勾选的待确认清单**，确认后才写入账单，取消则不入库
- **长按语音输入**：长按输入框唤起语音浮层，本地语音识别转写后自动发送；识别出文字后不会自动入账，仍走确认流程
- **快捷分析入口**：本周账单整理、本月账单分析、预算查看、支出最多分类、完整账单洞察、更多账单数据，六个入口一键发起
- **结构化报告**：分析结果不是裸文本，而是渲染为指标卡（支出 / 收入 / 结余 / 预算）、分类进度条、周月对比、预算使用与要点列表，数据变化一眼可见
- **模型自动跟随**：模型列表实时从 DeepSeek `/models` 接口获取（带版本徽标，如 `1214`），自动选择最新 Flash 版本；可在 设置 → 系统配置 中刷新或手动切换

### 记账入口

- **截图记账**：相册选图 / 拍照 / Back Tap 触发，走本地 OCR → 视觉模型解析 → 规则引擎兜底的多级路由；支持一张截图解析多笔、逐笔确认
- **语音记账（经典向导）**：本地 SFSpeechRecognizer（onDevice）转写 + LLM 拆多笔 + 逐笔向导确认，仍可通过旧入口使用
- **手动新建**：金额、分类、账单分组、备注、日期，一个 Sheet 完成
- **账单导入**：支付宝 CSV、微信支付 XLSX；自动跳过关闭 / 失败 / 不计收支交易并显示跳过原因，支持重复检测与导入前预览

### 账单与分类

- **流水列表**：List / 堆叠 / 网格布局切换，按月分组筛选、搜索、滑动删除
- **账单分组**：自定义账单分组，按分组汇总与筛选
- **分类管理**：预设 + 自定义分类创建/编辑/删除；自绘图标选择器（餐饮、交通、购物、居家、医疗、运动、娱乐等按组浏览，支持多关键词搜索）
- **流水详情**：金额、分类、分组、备注、OCR 截图、发生时间、来源、同步状态；分类与分组行、备注输入区、元信息卡片均按 Lieflat Mono 发丝样式重做

### AA 分账

- 创建 AA 分账单，添加成员与共享消费，自动计算每人应付
- 分账状态筛选：全部 / 记录中 / 结算中 / 已完成；结算后一键回写个人账单
- 设置中可关闭 AA 分账，关闭后底栏与统计入口自动隐藏（默认开启）

### 统计分析

- **统计首页**：月度净增、收入 / 支出 / 笔数摘要、分类占比刻度环、日支出折线、分类排行、月度预算环、日历热力
- **更多分析**（方案 E 分组目录）：
  - 总览：本月总览
  - 分析：收支趋势（近 30/90/180 天）、分类明细（单分类下钻）、时段分布（24 小时刻度 + 四时段占比）、年度对比（12 个月并排）
  - 管理：预算管理（预算环、剩余可用、分类预算）、分账分析（分组排行、分组详情）
- **自绘数据图形**：刻度环、发丝折线、刻度柱、预算环、日历热力、排行刻度条、成对柱、Sparkline，全部基于 Lieflat 语言
- **入场动效**：图表进入视口后逐点/逐条绘制，支持点击重播；开启「减少动态效果」时直接展示终态

### 账单总结

- 每周一 / 每月 1 日 / 每年 1 月 1 日按优先级（年 > 月 > 周）自动生成上一周期总结，也可在设置中手动触发
- 总结内容结构化生成，完成后首页 Banner 推送并归档到飞书独立「账单总结」多维表格（含周期、收支、洞察、模型等字段）

### 飞书云同步

- 自建飞书应用 + 多维表格：增量推送队列、手动拉取、失败指数退避重试
- 首次同步自动创建账单表与总结表；支持高级配置（Owner Open ID / App Token / Table ID / 多维表格 URL）
- OCR 截图附件同步至飞书素材库
- 纯本地模式同样可用，不配置飞书也能完成全部记账与分析

### 主题与设计系统

- **Lieflat Mono（默认）**：纸灰背景、炭黑文字、1px 发丝分隔、无阴影无渐变；首页与主要页面使用自绘 24×24 网格图标（方向 A 墨块实心 / 方向 B 发丝刻度），底部选中态为炭黑胶囊
- **五套色彩体系**：综合（AUTO，按模板自动取色，默认）/ 灰黑（MONO）/ 青瓷蓝（PORCELAIN）/ 椰林绿（PALM）/ 编辑部红（WIRE）；AUTO 下分类用椰林绿阶、序数用青瓷蓝阶、强调用编辑部红
- **其他主题保留**：Dark Notion、Liquid Glass，可在 主题与颜色 中切换
- **主题基础件**：`LieflatTheme`（令牌与修饰）、`LieflatIcon`（图标库与 24×24 绘制）、`LieflatCharts`（图表）、`LieflatStatsReports`（分析报表）
- **动效**：quarticOut 快进快停，图标/卡片按压缩放 0.89，图表按视口进入；全局尊重系统减少动态效果

### 安全与隐私

- Face ID / Touch ID 启动锁；应用切换器模糊隐私遮罩
- SQLCipher 256-bit AES 全量本地加密，密钥存 Keychain（AfterFirstUnlockThisDeviceOnly）
- API Key、飞书 App Secret 存 Keychain；密钥不进代码仓库
- 本地语音识别强制 onDevice，账单转写文本仅保存在本地加密数据库

---

## 快速上手

### 环境要求

- macOS + Xcode 26+
- iOS 26+ 模拟器或真机
- Python 3（用于生成 Xcode 工程）

### 1. 克隆仓库

```bash
git clone https://github.com/Dovelizi/CoinFlow.git
cd CoinFlow
```

### 2. 生成 Xcode 工程

工程文件由脚本生成，不要手动修改 `project.pbxproj`：

```bash
cd CoinFlow
python3 scripts/gen_xcodeproj.py
open CoinFlow.xcodeproj
```

### 3. 配置 DeepSeek 与（可选的）飞书

所有配置都在 App 内完成，不需要 `Config.plist`：

1. 运行 App，进入 **我的 → 系统配置**
2. **DeepSeek**：填入你的 API Key；页面会实时拉取可用模型列表，默认自动采用最新的 Flash 版本，也可手动选择
3. **飞书云同步（可选）**：填写飞书自建应用的 App ID / App Secret；首次同步会自动建表，高级配置可填 Owner Open ID / App Token / Table ID / URL
   - 飞书开放平台需为自建应用开启 `bitable:app`（Wiki 模式另需 `wiki:wiki:readonly`）

> 密钥只写入本机 Keychain；截图和日志中不要包含真实 Key。

### 4. 运行

在 Xcode 中选择模拟器或真机运行（⌘R）。首次启动会进入 `OnboardingView`，完成后进入主界面。

---

## 仓库结构

```
.
├── CoinFlow/                                  # iOS 工程目录
│   ├── CoinFlow.xcodeproj/                    # 由 scripts/gen_xcodeproj.py 生成
│   ├── CoinFlow/
│   │   ├── App/                               # 应用入口、AppState、根视图
│   │   ├── Config/                            # AppConfig、SystemConfigStore、DeepSeekModelRegistry
│   │   ├── Data/
│   │   │   ├── Database/                      # DatabaseManager、Migrations（schema v9）
│   │   │   ├── Feishu/                        # 飞书 BitTable / Wiki / 附件客户端
│   │   │   ├── Models/                        # Record、Category、BillGroup、AASplit 等
│   │   │   ├── Repositories/                  # 记录 / 分类 / 分组 / AA 数据访问
│   │   │   ├── Seed/                          # 预设分类、演示数据
│   │   │   ├── Storage/                       # 附件、素材库
│   │   │   └── Sync/                          # 同步队列、账单总结归档
│   │   ├── Features/
│   │   │   ├── AI/                            # AI 记账：对话、结构化报告、语音输入、账本上下文
│   │   │   ├── AASplit/                       # AA 分账列表、详情、结算
│   │   │   ├── Capture/                       # 截图 OCR、拍照/相册、OCR 路由、收据解析
│   │   │   ├── Categories/                    # 分类管理、图标选择器
│   │   │   ├── Common/                        # 共享组件
│   │   │   ├── Main/                          # 首页、6 Tab 底栏、MainCoordinator
│   │   │   ├── NewRecord/                     # 手动新建账单
│   │   │   ├── Onboarding/                    # 首启引导
│   │   │   ├── RecordDetail/                  # 流水详情编辑
│   │   │   ├── Records/                       # 账单列表、筛选、搜索、导入
│   │   │   ├── Settings/                      # 设置、外观、系统配置、分类管理入口
│   │   │   ├── Stats/                         # 统计首页、7 份分析报告、账单总结
│   │   │   ├── Sync/                          # 同步状态
│   │   │   └── Voice/                         # 经典语音向导、ASR、LLM 解析、提示词
│   │   ├── Resources/                         # Assets、LLM Prompt 资源
│   │   ├── Security/                          # 生物认证、隐私遮罩
│   │   └── Theme/                             # 主题桥接、LieflatTheme/Icon/Charts/Reports
│   ├── CoinFlowTests/                         # XCTest 单元测试
│   └── scripts/
│       ├── gen_xcodeproj.py                   # 工程脚本化生成
│       ├── feishu_e2e.swift                   # 飞书全链路集成测试
│       ├── feishu_dump.py
│       └── feishu_e2e_wiki.py
├── design/lieflat/                            # Lieflat Mono 设计稿、图标/图表脚本与预览页
├── docs/
│   ├── screenshots/                           # README 页面截图
│   ├── project-overview/                      # 架构文档
│   ├── requirements/ · features/ · bugfixes/  # 需求与实现记录
│   └── data-models/ · test-report.md
├── codemagic.yaml                             # CI：Simulator 构建 + 无签名 IPA
├── .github/workflows/build-ios.yml
└── README.md
```

---

## 技术架构

### 分层

```
App（CoinFlowApp / AppState / MainTabView / MainCoordinator）
        │
        ├── Features/*        SwiftUI 页面与 ViewModel
        │     ├── AI          AIAccountViewModel + AIFinanceContext + AIVoiceInputController
        │     ├── Stats       StatsHubView / LieflatStatsHubView / LieflatStatsReports
        │     ├── Voice       VoiceWizardContainerView / ASRRouter / BillsLLMParser
        │     └── Capture     OCRRouter / OCREngine / ReceiptParser
        │
        ├── Config            AppConfig（对外统一配置）
        │                     ├── SystemConfigStore（Keychain + UserDefaults，飞书 / LLM 凭证）
        │                     └── DeepSeekModelRegistry（实时 /models 列表，自动最新 Flash）
        │
        ├── Data              Repository 协议 + SQLite/SQLCipher 实现
        │                     ├── DatabaseManager / Migrations（schema v9）
        │                     ├── FeishuClient / SyncEngine / BillsSummaryScheduler
        │                     └── AttachmentStore / MaterialLibrary
        │
        └── Theme             LGAThemeStore（theme.app.kind）
                              └── LieflatTheme / LieflatIcon / LieflatCharts / LieflatStatsReports
```

### AI 调用链

| 能力 | 实现 | 说明 |
|---|---|---|
| 模型发现 | `DeepSeekModelRegistry` | `GET {baseURL}/models`，携带当前 API Key；解析 `id`、`name`、`client_metadata.deepseek-harness.badge.text`；优先最新 Flash 徽标 |
| 文本 / 对话 | `OpenAICompatibleLLMClient`（`LLMTextClient`） | DeepSeek `/chat/completions`；AI 记账返回结构化 JSON（记账流水 / 分析报告） |
| 视觉解析 | `BillsVisionLLMClient` | 截图 JPEG 压缩后走视觉消息，返回结构化流水 |
| 语音转写 | `ASRRouter` / `ASREngine` | 本地 SFSpeechRecognizer（onDevice），强制本地 |
| 发票兜底 | `ReceiptParser` | 本地规则解析，无网络也可用 |

所有对外入口（`AppConfig`、`BillsVisionLLMClient.Config.active`、`BillsSummaryLLMClient.active`、`SystemConfigStore`）均已统一到 DeepSeek；`SystemConfigStore` 中旧的多 Provider 枚举仅用于回退兼容，不再作为 UI 选项暴露。

### 数据模型

- 当前 schema 版本 **v9**（`Database/Migrations.swift`）
- 主要表：`ledger`、`category`、`record`、`bill_group`、`aa_split` 相关表、`voice_session`、`bills_summary`、`user_settings`、`quota_usage`
- 金额统一 `Decimal`，SQLite 以 `TEXT` 存储；所有 SQL 参数化
- 业务软删除使用 `deleted_at`；同步元操作不修改 `updated_at`
- 本地库：`Documents/CoinFlow/coinflow.sqlite`，SQLCipher 256-bit AES

### 主题系统

- `LGAThemeStore`：持久化 `theme.app.kind`（`notion` / `liquidGlass` / `lieflat`）与 `theme.lieflat.color_system`（`auto` / `mono` / `porcelain` / `palm` / `wire`）
- `LieflatPalette`：所有颜色从 7 级灰阶 ladder 与 4 套色彩预设中派生；`LieflatColorSystem.auto` 依据 `LieflatTemplate`（neutral / ordinal / categorical / accent）逐图表取色
- `LieflatIcon`：24×24 网格的自绘图标（Tab、操作、分类、分析、语音、AI 等），不再依赖 SF Symbols 作为主视觉
- `LieflatCharts` / `LieflatStatsReports`：全自绘图表，具名数据结构 + 视口触发动画 + 可重播

---

## 开发

### 新增文件

1. 在对应模块新增 Swift 文件
2. 在 `CoinFlow/scripts/gen_xcodeproj.py` 的源文件列表中注册（脚本会扫描并写回 pbxproj）
3. 重新执行：

```bash
cd CoinFlow
python3 scripts/gen_xcodeproj.py
```

### 构建

```bash
cd CoinFlow
xcodebuild -project CoinFlow.xcodeproj -scheme CoinFlow \
  -destination 'generic/platform=iOS Simulator' build
```

### 测试

```bash
cd CoinFlow
# 先确认本机可用模拟器：xcrun simctl list devices available
xcodebuild -project CoinFlow.xcodeproj -scheme CoinFlow \
  -destination 'platform=iOS Simulator,name=iPhone 17' test
```

- 单元测试覆盖解析（支付宝 / 微信导入）、数据层迁移、DeepSeek 模型注册表、主题与报告解析等
- 飞书端到端测试（需要真实飞书凭证与网络）：

```bash
cd CoinFlow
swift scripts/feishu_e2e.swift
```

### 调试钩子（Debug）

仅在 `DEBUG` 构建生效的环境变量，用于截图与回归：

| 变量 | 作用 |
|---|---|
| `COINFLOW_SKIP_ONBOARDING=1` | 跳过首次引导 |
| `COINFLOW_INITIAL_TAB=home\|records\|ai\|aaSplit\|stats\|me` | 启动即进入指定 Tab |
| `COINFLOW_SEED_DEMO=1` | 空库时播种演示流水 |
| `COINFLOW_OPEN_APPEARANCE=1` / `COINFLOW_OPEN_CATEGORIES=1` | 直接打开外观 / 分类页 |
| `COINFLOW_AI_PROMPT=...` | AI 记账自动发送一句 Prompt 并截图 |
| `COINFLOW_AI_VOICE_DEMO=1` | 打开语音输入浮层（演示态） |
| `COINFLOW_OPEN_MONTH_PICKER=1` | 直接打开月份选择器 |

---

## 安全与密钥

- DeepSeek API Key、飞书 App Secret 保存在 Keychain（服务 `com.lemolli.coinflow.syscfg`）；飞书 App ID 等非敏感配置在 UserDefaults
- API Key 支持在 App 内替换；请勿将真实密钥提交到仓库、Issue 或截图中
- 如曾在日志、截图或聊天中暴露过 Key，请立即到对应控制台轮换
- 本地数据库使用 SQLCipher 加密；首次启动生成设备级密钥并存入 Keychain

---

## FAQ

**Q：没有配置飞书能用吗？**
A：可以。纯本地模式下记账、AI 分析、统计全部正常，只是同步状态显示「未配置」。

**Q：DeepSeek 模型列表为什么和之前不一样？**
A：模型列表实时从 DeepSeek `/models` 获取，版本徽标（如 `1214`）来自接口返回的 `client_metadata`。默认始终使用最新的 Flash 模型；有新版本时刷新即可自动切换。

**Q：AI 记账说的话会直接写入账单吗？**
A：不会。识别出的流水会先进入待确认清单，可逐项勾选或取消，确认后才写入本地数据库。

**Q：AI 记账的分析结果为什么不是一段文字？**
A：分析结果会同时以结构化报告渲染：摘要、指标卡、分类进度条、周/月对比、预算与要点。JSON 解析失败时回退为纯文本摘要。

**Q：为什么云端不加密？**
A：飞书多维表格的价值在于让用户直接在飞书做统计与查看；加密会使表格失去可读性。账单数据由用户自己的设备锁、iCloud 备份策略与飞书账号安全共同保护。

**Q：为什么用飞书而不是 iCloud / Firebase / 自建后端？**
A：iCloud 没有结构化表格查询能力；Firebase 有计费门槛与国内网络问题；自建后端个人维护成本高。飞书多维表格由用户自带账号、免运维、原生表格视图且免费额度足够。

**Q：多设备同步为什么是手动拉取？**
A：飞书没有客户端级实时推送。A 设备修改后，在 B 设备进入 `设置 → 同步状态 → 从飞书拉取` 即可。

**Q：账单总结什么时候生成？**
A：App 进入前台时检查周期（周一 / 月 1 日 / 年 1 月 1 日），按年 > 月 > 周优先级生成；也有每日节流与分类数量阈值。可到 `设置 → 账单总结` 手动触发。

**Q：AA 分账可以关掉吗？**
A：可以。`设置 → AA 分账` 关闭后底部 AA Tab 与统计页 AA 入口会隐藏；数据仍保留，重新打开即可恢复。

---

## License

See `LICENSE` if present, otherwise treat as private / all rights reserved.
