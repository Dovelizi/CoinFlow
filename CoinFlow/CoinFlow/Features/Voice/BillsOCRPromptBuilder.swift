//  BillsOCRPromptBuilder.swift
//  CoinFlow · OCR / 视觉账单识别 Prompt（精简版）
//
//  两个入口共用主体规则：
//   1. 视觉 LLM 直识图 → buildForImage
//   2. 本地 OCR 文本 → buildForText
//  允许 LLM 在已有分类不合适时提出新分类名（客户端自动落库）。

import Foundation

enum BillsOCRPromptBuilder {

    static func buildForImage(today: Date,
                              tz: TimeZone,
                              allowedCategories: [String]) -> String {
        buildBody(inputType: .image, payload: nil, today: today, tz: tz,
                  allowedCategories: allowedCategories)
    }

    static func buildForText(rawText: String,
                             today: Date,
                             tz: TimeZone,
                             allowedCategories: [String]) -> String {
        buildBody(inputType: .text, payload: rawText, today: today, tz: tz,
                  allowedCategories: allowedCategories)
    }

    private enum InputKind {
        case image
        case text
        var label: String {
            switch self {
            case .image: return "账单截图图片"
            case .text:  return "账单截图的 OCR 文本"
            }
        }
    }

    private static func buildBody(inputType: InputKind,
                                  payload: String?,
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

        let curMonth: String = {
            let f = DateFormatter()
            f.dateFormat = "yyyy-MM"
            f.locale = Locale(identifier: "en_US_POSIX")
            f.timeZone = tz
            return f.string(from: today)
        }()

        let categoriesLine = allowedCategories.isEmpty
            ? "（暂无，请按消费内容新建分类）"
            : allowedCategories.joined(separator: " / ")

        let inputBlock: String = {
            switch inputType {
            case .image:
                return "（图片已附在本次请求中，请直接观察图片内容）"
            case .text:
                return """
                以下是截图 OCR 文本（可能有换行错误/错别字/多列拼成一行）：
                ----
                \(payload ?? "")
                ----
                """
            }
        }()

        return """
        你是一个账单识别助手。从\(inputType.label)中提取所有真实交易，输出 JSON。

        当前时间：\(nowStr)（\(tz.identifier)）
        今天：\(todayStr)；当前月份：\(curMonth)

        已有分类：\(categoriesLine)
        分类：优先使用已有分类；没有合适的就新建一个简短的分类名（2-6 个汉字，如 咖啡、宠物、健身、学习）；除非完全无法判断，否则不要用「其他」。

        规则：
        1. 只提取已发生的真实交易：列表页每行一笔；订单/团购/优惠明细只取「实付/已付/付款金额」那 1 笔，忽略原价、优惠、券面额、订单号、积分、分期总额；分期账单只取当前月份（\(curMonth)）或首期那笔。有实付金额就必须提取，不要漏掉。
        2. amount 必须 > 0；收支判断：+ / 收款 / 退款 / 到账 → income；- / 付款 / 消费 / 扣款 → expense；不确定默认 expense。
        3. 时间优先用页面显示时间（如 2026-05-08 12:34 / 昨天 18:30 / 5月8日）；仅有日期补 12:00:00；无时间用当前时间；不得晚于当前时间。
        4. note 用商户名或简短消费描述（≤ 20 字），不复述金额日期。
        5. merchant_type 必填：微信 / 支付宝 / 抖音 / 银行 / 其他（按页面品牌/文案判断）。
        6. category/amount/occurred_at/direction 不确定时留空并把字段名放入 missing_fields；全部确定则 missing_fields 为空数组。
        7. 非账单图或金额看不清时返回 {"bills":[]}，不要猜。

        只返回 JSON，不要 markdown 代码块，不要解释。顶层格式：{"bills":[{occurred_at, amount, direction, category, note, merchant_type, missing_fields}]}
        示例：
        {"bills":[{"occurred_at":"\(todayStr) 12:32:00","amount":38.5,"direction":"expense","category":"餐饮","note":"瑞幸咖啡","merchant_type":"微信","missing_fields":[]}]}
        非账单示例：{"bills":[]}

        输入：
        \(inputBlock)
        """
    }
}
