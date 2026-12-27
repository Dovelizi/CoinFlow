//  AIFinanceContext.swift
//  CoinFlow
//
//  把账单数据整理成一段紧凑的上下文快照，供 AI 记账对话理解账本、回答分析与判断新流水。
//  纯本地计算，不依赖 StatsViewModel 的生命周期，读到的是数据库最新状态。

import Foundation

struct AIFinanceCategoryLine: Identifiable {
    let id: String
    let name: String
    let amount: Decimal
    let count: Int
}

@MainActor
enum AIFinanceContext {

    private static let dayFormatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "zh_CN")
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    private static let dateTimeFormatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "zh_CN")
        f.dateFormat = "yyyy-MM-dd HH:mm"
        return f
    }()

    // MARK: - 公开入口

    /// 生成当前用户账本的文本快照。
    static func snapshot(now: Date = Date()) -> String {
        let cal = Calendar.current
        let categories = (try? SQLiteCategoryRepository.shared.list(kind: nil, includeDeleted: false)) ?? []
        let categoriesById = Dictionary(uniqueKeysWithValues: categories.map { ($0.id, $0) })

        let yearAgo = cal.date(byAdding: .month, value: -13, to: now) ?? now
        var query = RecordQuery()
        query.ledgerId = DefaultSeeder.defaultLedgerId
        query.fromDate = cal.startOfDay(for: yearAgo)
        query.limit = 2000
        let allRecords = ((try? SQLiteRecordRepository.shared.list(query)) ?? [])
            .filter { $0.deletedAt == nil }
            .sorted { $0.occurredAt > $1.occurredAt }

        let todayStart = cal.startOfDay(for: now)
        let weekInterval = cal.dateInterval(of: .weekOfYear, for: now)
        let lastWeekInterval = weekInterval.flatMap {
            cal.dateInterval(of: .weekOfYear, for: $0.start.addingTimeInterval(-1))
        }
        let monthInterval = cal.dateInterval(of: .month, for: now)
        let prevMonthInterval = monthInterval.flatMap {
            cal.dateInterval(of: .month, for: $0.start.addingTimeInterval(-1))
        }

        func kind(of record: Record) -> CategoryKind {
            categoriesById[record.categoryId]?.kind ?? .expense
        }
        func categoryName(_ record: Record) -> String {
            categoriesById[record.categoryId]?.name ?? "其他"
        }
        func inRange(_ record: Record, _ interval: DateInterval?) -> Bool {
            guard let interval else { return false }
            return interval.contains(record.occurredAt)
        }
        func totals(_ records: [Record]) -> (income: Decimal, expense: Decimal, count: Int) {
            var income: Decimal = 0
            var expense: Decimal = 0
            for r in records {
                if kind(of: r) == .income { income += r.amount } else { expense += r.amount }
            }
            return (income, expense, records.count)
        }
        func categoryLines(_ records: [Record], income: Bool) -> [AIFinanceCategoryLine] {
            let filtered = records.filter { (kind(of: $0) == .income) == income }
            let grouped = Dictionary(grouping: filtered, by: { $0.categoryId })
            return grouped.map { key, rows in
                AIFinanceCategoryLine(
                    id: key,
                    name: categoriesById[key]?.name ?? "其他",
                    amount: rows.map(\.amount).reduce(0, +),
                    count: rows.count
                )
            }
            .sorted { $0.amount > $1.amount }
        }

        let todayRecords = allRecords.filter { $0.occurredAt >= todayStart }
        let weekRecords = allRecords.filter { inRange($0, weekInterval) }
        let lastWeekRecords = allRecords.filter { inRange($0, lastWeekInterval) }
        let monthRecords = allRecords.filter { inRange($0, monthInterval) }
        let prevMonthRecords = allRecords.filter { inRange($0, prevMonthInterval) }

        let today = totals(todayRecords)
        let week = totals(weekRecords)
        let lastWeek = totals(lastWeekRecords)
        let month = totals(monthRecords)
        let prevMonth = totals(prevMonthRecords)

        let monthExpenseByCat = Dictionary(grouping: monthRecords.filter { kind(of: $0) == .expense },
                                           by: { $0.categoryId })
            .mapValues { $0.map(\.amount).reduce(0, +) }
        let prevExpenseByCat = Dictionary(grouping: prevMonthRecords.filter { kind(of: $0) == .expense },
                                          by: { $0.categoryId })
            .mapValues { $0.map(\.amount).reduce(0, +) }

        // 预算口径与预算管理页保持一致：上月同分类 × 1.1，兜底本月 × 1.2，向上取整到 100。
        var categoryBudgets: [(name: String, used: Decimal, budget: Decimal)] = []
        for (catId, used) in monthExpenseByCat {
            let prev = prevExpenseByCat[catId] ?? 0
            let raw: Decimal = prev > 0 ? prev * Decimal(string: "1.1")! : used * Decimal(string: "1.2")!
            let cents = (raw as NSDecimalNumber).doubleValue
            let aligned = max(100, ceil(cents / 100) * 100)
            categoryBudgets.append((categoriesById[catId]?.name ?? "其他", used, Decimal(aligned)))
        }
        categoryBudgets.sort { $0.used > $1.used }
        let estimatedTotal = categoryBudgets.map(\.budget).reduce(0, +)

        let monthId = String(format: "%04d-%02d",
                             cal.component(.year, from: now),
                             cal.component(.month, from: now))
        let customAmount = UserDefaults.standard.string(forKey: "stats.budget.custom.totalAmount") ?? ""
        let customMonth = UserDefaults.standard.string(forKey: "stats.budget.custom.month") ?? ""
        let customTotal: Decimal? = {
            guard customMonth == monthId, !customAmount.isEmpty,
                  let v = Decimal(string: customAmount), v > 0 else { return nil }
            return v
        }()
        let totalBudget = customTotal ?? estimatedTotal
        let daysInMonth = cal.range(of: .day, in: .month, for: now)?.count ?? 30
        let daysLeft = max(0, daysInMonth - cal.component(.day, from: now))
        let remaining = totalBudget - month.expense
        let dailyAvail: Decimal = (daysLeft > 0 && remaining > 0) ? remaining / Decimal(daysLeft) : 0

        var lines: [String] = []
        let weekdayNames = ["日", "一", "二", "三", "四", "五", "六"]
        let weekday = weekdayNames[max(0, cal.component(.weekday, from: now) - 1)]
        lines.append("当前时间：\(dateTimeFormatter.string(from: now))（周\(weekday)，\(TimeZone.current.identifier)）")
        lines.append("账本：默认账本（CNY）")

        let weekRange = weekInterval.map {
            "\(shortDate($0.start))–\(shortDate($0.end.addingTimeInterval(-1)))"
        } ?? "-"
        lines.append("【今日】收入 \(yuan(today.income))｜支出 \(yuan(today.expense))｜净额 \(signed(today.income - today.expense))｜\(today.count) 笔")
        lines.append("【本周 \(weekRange)】收入 \(yuan(week.income))｜支出 \(yuan(week.expense))｜净额 \(signed(week.income - week.expense))｜\(week.count) 笔")
        lines.append("【上周】收入 \(yuan(lastWeek.income))｜支出 \(yuan(lastWeek.expense))｜净额 \(signed(lastWeek.income - lastWeek.expense))｜\(lastWeek.count) 笔")
        lines.append("【本月 \(monthId)】收入 \(yuan(month.income))｜支出 \(yuan(month.expense))｜净额 \(signed(month.income - month.expense))｜\(month.count) 笔")
        lines.append("【上月】收入 \(yuan(prevMonth.income))｜支出 \(yuan(prevMonth.expense))｜净额 \(signed(prevMonth.income - prevMonth.expense))｜\(prevMonth.count) 笔")

        let monthExpenseLines = categoryLines(monthRecords, income: false)
        let monthIncomeLines = categoryLines(monthRecords, income: true)
        let weekExpenseLines = categoryLines(weekRecords, income: false)
        let lastWeekExpenseLines = categoryLines(lastWeekRecords, income: false)
        let prevMonthExpenseLines = categoryLines(prevMonthRecords, income: false)
        let prevMonthIncomeLines = categoryLines(prevMonthRecords, income: true)
        lines.append("【本月支出分类】" + listLine(monthExpenseLines, limit: 10))
        if !monthIncomeLines.isEmpty {
            lines.append("【本月收入分类】" + listLine(monthIncomeLines, limit: 6))
        }
        lines.append("【本周支出分类】" + listLine(weekExpenseLines, limit: 8))
        lines.append("【上周支出分类】" + listLine(lastWeekExpenseLines, limit: 8))
        lines.append("【上月支出分类】" + listLine(prevMonthExpenseLines, limit: 10))
        if !prevMonthIncomeLines.isEmpty {
            lines.append("【上月收入分类】" + listLine(prevMonthIncomeLines, limit: 6))
        }

        if totalBudget > 0 {
            let budgetSource = customTotal != nil ? "自定义总预算" : "启发式估算"
            lines.append("【本月预算（\(budgetSource)）】总预算 \(yuan(totalBudget))｜已用 \(yuan(month.expense))｜剩余 \(signed(remaining))｜剩余天数 \(daysLeft)｜日均可用 \(yuan(dailyAvail))")
            let budgetLines = categoryBudgets.prefix(8).map {
                "\($0.name) \(yuan($0.used))/\(yuan($0.budget))"
            }.joined(separator: "；")
            if !budgetLines.isEmpty {
                lines.append("【分类预算（已用/预算）】\(budgetLines)")
            }
        } else {
            lines.append("【本月预算】暂无数据")
        }

        let expenseCategories = categories.filter { $0.kind == .expense }.map(\.name)
        let incomeCategories = categories.filter { $0.kind == .income }.map(\.name)
        lines.append("【已有支出分类】" + expenseCategories.joined(separator: "、"))
        lines.append("【已有收入分类】" + incomeCategories.joined(separator: "、"))

        let detailRows = Array(allRecords.prefix(36))
        lines.append("【最近流水明细（最多 36 条，按时间倒序）】")
        if detailRows.isEmpty {
            lines.append("（暂无流水）")
        } else {
            for r in detailRows {
                let direction = kind(of: r) == .income ? "收入" : "支出"
                let sign = kind(of: r) == .income ? "+" : "-"
                let note = (r.note ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
                let notePart = note.isEmpty ? "" : "｜备注：\(note.prefix(24))"
                let source = sourceLabel(r.source)
                lines.append("\(dateTimeFormatter.string(from: r.occurredAt))｜\(direction)｜\(categoryName(r))｜\(sign)\(yuan(r.amount))｜\(source)\(notePart)")
            }
        }
        return lines.joined(separator: "\n")
    }

    // MARK: - 格式化

    private static func listLine(_ lines: [AIFinanceCategoryLine], limit: Int) -> String {
        guard !lines.isEmpty else { return "暂无" }
        return lines.prefix(limit).map { "\($0.name) \(yuan($0.amount))（\($0.count)笔）" }.joined(separator: "；")
    }

    private static func shortDate(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "zh_CN")
        f.dateFormat = "M/d"
        return f.string(from: date)
    }

    private static func yuan(_ value: Decimal) -> String {
        let number = NSDecimalNumber(decimal: value)
        let f = NumberFormatter()
        f.numberStyle = .decimal
        f.minimumFractionDigits = 2
        f.maximumFractionDigits = 2
        f.locale = Locale(identifier: "en_US_POSIX")
        return "¥" + (f.string(from: number) ?? number.stringValue)
    }

    private static func signed(_ value: Decimal) -> String {
        let number = NSDecimalNumber(decimal: value)
        let f = NumberFormatter()
        f.numberStyle = .decimal
        f.minimumFractionDigits = 2
        f.maximumFractionDigits = 2
        f.locale = Locale(identifier: "en_US_POSIX")
        let body = f.string(from: number) ?? number.stringValue
        return (value >= 0 ? "+¥" : "-¥") + body.replacingOccurrences(of: "-", with: "")
    }

    private static func sourceLabel(_ source: RecordSource) -> String {
        switch source {
        case .manual: return "手动"
        case .ocrVision, .ocrAPI, .ocrLLM: return "截图"
        case .voiceLocal, .voiceCloud: return "语音"
        case .ai: return "AI"
        }
    }
}
