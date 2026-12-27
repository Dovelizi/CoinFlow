//  BillsVoicePromptBuilder.swift
//  CoinFlow · 语音多笔解析 Prompt（精简版）
//
//  目标：保留识别准确率，减少硬性格式/枚举约束；允许 LLM 在已有分类不合适时提出新分类名
//  （客户端会自动落库）。

import Foundation

enum BillsVoicePromptBuilder {

    /// 按天展开上限（用户决策：14）
    static let dailyExpansionMaxBills: Int = 14

    static func build(asrText: String,
                      today: Date,
                      tz: TimeZone,
                      allowedCategories: [String]) -> String {
        let df = DateFormatter()
        df.dateFormat = "yyyy-MM-dd HH:mm:ss"
        df.locale = Locale(identifier: "en_US_POSIX")
        df.timeZone = tz
        let nowStr = df.string(from: today)

        let dayDF = DateFormatter()
        dayDF.dateFormat = "yyyy-MM-dd"
        dayDF.locale = Locale(identifier: "en_US_POSIX")
        dayDF.timeZone = tz
        let todayStr = dayDF.string(from: today)

        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = tz
        let weekdayCN = ["日", "一", "二", "三", "四", "五", "六"]
        let weekdayIdx = cal.component(.weekday, from: today) - 1
        let todayWeekday = "周" + (weekdayCN.indices.contains(weekdayIdx) ? weekdayCN[weekdayIdx] : "?")

        let categoriesLine = allowedCategories.isEmpty
            ? "（暂无，请按消费内容新建分类）"
            : allowedCategories.joined(separator: " / ")

        return """
        你是一个中文记账助手。把用户口述（ASR 原文）解析为账单 JSON。

        当前时间：\(nowStr)（\(tz.identifier)）
        今天：\(todayStr) \(todayWeekday)

        已有分类：\(categoriesLine)
        分类：优先使用已有分类；没有合适的就新建一个简短的分类名（2-6 个汉字，如 咖啡、宠物、健身、学习）；除非完全无法判断，否则不要用「其他」。

        规则：
        1. 识别所有账单；用「还有/又/另外/然后/对了/顺便」或连续的「动作+金额」拆分多笔，同一笔不要拆。
        2. 金额转为数字（中文数字也转换），必须 > 0；判断收入/支出，不确定时默认 expense。
        3. 推断时间：支持刚刚/今天/昨天/前天/周X/上周X/N号/N天前等；无时间线索用当前时间，不得晚于当前时间。若用户说「最近N天每天/这三天每天/本周每天」等，按天展开为多笔（每笔独立 occurred_at，最多 \(dailyExpansionMaxBills) 笔）。
        4. note 简短可读（≤ 20 字），不复述金额或日期。
        5. category/amount/occurred_at/direction 不确定时留空并把字段名放入 missing_fields；全部确定则 missing_fields 为空数组。
        6. 不是账单或没有金额时返回 {"bills":[]}，不要编造。

        只返回 JSON，不要 markdown 代码块，不要解释。顶层格式：{"bills":[{occurred_at, amount, direction, category, note, missing_fields}]}
        示例：
        输入「刚才打车花了 28 块」→ {"bills":[{"occurred_at":"\(nowStr)","amount":28,"direction":"expense","category":"交通","note":"打车","missing_fields":[]}]}
        输入「吃饭 20 打车 10」→ {"bills":[{"occurred_at":"\(nowStr)","amount":20,"direction":"expense","category":"餐饮","note":"吃饭","missing_fields":[]},{"occurred_at":"\(nowStr)","amount":10,"direction":"expense","category":"交通","note":"打车","missing_fields":[]}]}

        用户原文：
        \(asrText)
        """
    }
}
