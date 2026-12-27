//  AIAccountViewModel.swift
//  CoinFlow
//
//  AI 记账对话：把 DeepSeek 的回复解析成「文字回答 + 可写入的新流水」。
//  查询类问题只读账本快照；用户明确陈述的新消费/收入才会写入数据库。

import Foundation
import Combine
import SwiftUI

struct AICreatedBill: Identifiable, Equatable {
    let id: String
    let amount: Decimal
    let isIncome: Bool
    let categoryName: String
    let note: String?
}

enum AIBillDecision: Equatable {
    case none
    case pending
    case confirmed
    case cancelled
}

struct AIReportMetric: Equatable {
    let label: String
    let value: String
    let delta: String?
    let direction: String?
}

struct AIReportItem: Equatable {
    let label: String
    let value: String
    let detail: String?
    /// 0...1，存在时在界面上画成占比/进度条
    let ratio: Double?
}

struct AIReportSection: Equatable {
    let heading: String
    let items: [AIReportItem]
}

/// AI 分析类回答的结构化报告：指标、分区数据与要点，由界面渲染成数据卡片。
struct AIAnalysisReport: Equatable {
    let title: String?
    let period: String?
    let metrics: [AIReportMetric]
    let sections: [AIReportSection]
    let highlights: [String]

    var isEmpty: Bool {
        metrics.isEmpty && sections.isEmpty && highlights.isEmpty
    }
}

struct AIChatMessage: Identifiable, Equatable {
    enum Role { case user, assistant }
    let id: String
    let role: Role
    let text: String
    let createdAt: Date
    /// 已入账的流水（用户确认后才有值）
    var createdBills: [AICreatedBill] = []
    /// 模型识别出的候选流水，等待用户勾选确认
    var pendingBills: [AIParsedBill] = []
    var selectedBillIndices: Set<Int> = []
    var billDecision: AIBillDecision = .none
    var report: AIAnalysisReport? = nil
    var isError: Bool = false

    init(role: Role,
         text: String,
         createdBills: [AICreatedBill] = [],
         isError: Bool = false,
         pendingBills: [AIParsedBill] = [],
         selectedBillIndices: Set<Int> = [],
         billDecision: AIBillDecision = .none,
         report: AIAnalysisReport? = nil) {
        self.id = UUID().uuidString
        self.role = role
        self.text = text
        self.createdAt = Date()
        self.createdBills = createdBills
        self.isError = isError
        self.pendingBills = pendingBills
        self.selectedBillIndices = selectedBillIndices
        self.billDecision = billDecision
        self.report = report
    }
}

struct AIParsedBill: Equatable {
    let amount: Decimal
    let isIncome: Bool
    let categoryName: String
    let note: String?
    let occurredAt: Date
}

struct AIAccountResponse: Equatable {
    let reply: String
    let bills: [AIParsedBill]
    let report: AIAnalysisReport?
}

@MainActor
final class AIAccountViewModel: ObservableObject {

    @Published var messages: [AIChatMessage] = []
    @Published var input: String = ""
    @Published var isSending: Bool = false
    @Published var errorMessage: String?
    @Published var modelTitle: String = DeepSeekModelRegistry.currentModelID()

    /// 单测可注入假客户端；为 nil 时每次发送按最新配置创建客户端。
    private let injectedClient: LLMTextClient?

    init(client: LLMTextClient? = nil) {
        self.injectedClient = client
    }

    // MARK: - 快捷指令

    struct PromptCard: Identifiable {
        let id: String
        let icon: LieflatIconName
        let title: String
        let subtitle: String
        let tag: String
        let prompt: String
    }

    static let promptCards: [PromptCard] = [
        PromptCard(
            id: "week",
            icon: .records,
            title: "本周账单整理",
            subtitle: "收入、支出与重点分类",
            tag: "WEEK",
            prompt: "帮我整理本周的账单：收入、支出、主要分类和最近几笔记录。"
        ),
        PromptCard(
            id: "month",
            icon: .stats,
            title: "本月账单分析",
            subtitle: "本月收支与结构变化",
            tag: "MONTH",
            prompt: "分析我本月的收支情况、主要支出分类，并和上月对比。"
        ),
        PromptCard(
            id: "budget",
            icon: .wallet,
            title: "预算查看",
            subtitle: "进度、剩余与日均可用",
            tag: "BUDGET",
            prompt: "查看我本月的预算进度、剩余可用金额和各分类预算情况。"
        ),
        PromptCard(
            id: "top",
            icon: .pulse,
            title: "支出最多分类",
            subtitle: "最大开销与占比",
            tag: "TOP",
            prompt: "本月支出最多的分类是什么？分析它的占比和明细。"
        ),
        PromptCard(
            id: "insight",
            icon: .doc,
            title: "完整账单洞察",
            subtitle: "周月对比、习惯与建议",
            tag: "INSIGHT",
            prompt: "给我一份完整的账单分析：本周与本月对比、消费习惯、预算和值得注意的地方。"
        ),
        PromptCard(
            id: "week-compare",
            icon: .grid,
            title: "更多账单数据",
            subtitle: "分类、时段与最近流水",
            tag: "MORE",
            prompt: "分析我最近的消费：支出最多的分类、最近一周的消费节奏，以及本月预算是否健康。"
        )
    ]

    // MARK: - 发送

    func send(_ overrideText: String? = nil) {
        let raw = (overrideText ?? input).trimmingCharacters(in: .whitespacesAndNewlines)
        guard !raw.isEmpty, !isSending else { return }
        input = ""
        messages.append(AIChatMessage(role: .user, text: raw))
        isSending = true
        errorMessage = nil
        Task { await performSend(raw) }
    }

    private func performSend(_ raw: String) async {
        defer { isSending = false }
        let client = injectedClient ?? LLMTextClientFactory.make(timeout: 60)
        guard client.providerName != "stub" else {
            let text = "还没有配置 DeepSeek API Key，请先到「我的 → 系统配置」填写后再和我对话。"
            errorMessage = text
            messages.append(AIChatMessage(role: .assistant, text: text, isError: true))
            return
        }
        let snapshot = AIFinanceContext.snapshot()
        let prompt = Self.buildPrompt(snapshot: snapshot, history: messages.dropLast(), message: raw)

        do {
            let rawResponse = try await client.completeJSON(prompt: prompt)
            guard let parsed = Self.parseResponse(rawResponse) else {
                throw NSError(domain: "CoinFlow.AI", code: 1,
                              userInfo: [NSLocalizedDescriptionKey: "DeepSeek 返回的 JSON 无法解析"])
            }
            let candidates = parsed.bills.filter { $0.amount > 0 }
            let reply = parsed.reply.trimmingCharacters(in: .whitespacesAndNewlines)
            let fallback: String
            if !candidates.isEmpty {
                fallback = "识别到 \(candidates.count) 笔流水，请确认是否记入账单。"
            } else {
                fallback = "收到。"
            }
            withAnimation(LieflatMotion.quarticOut(duration: 0.35)) {
                messages.append(AIChatMessage(role: .assistant,
                                              text: reply.isEmpty ? fallback : reply,
                                              pendingBills: candidates,
                                              selectedBillIndices: Set(candidates.indices),
                                              billDecision: candidates.isEmpty ? .none : .pending,
                                              report: candidates.isEmpty ? parsed.report : nil))
            }
        } catch {
            let desc = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
            errorMessage = desc
            withAnimation(LieflatMotion.quarticOut(duration: 0.35)) {
                messages.append(AIChatMessage(role: .assistant,
                                              text: "调用 DeepSeek 失败：\(desc)",
                                              isError: true))
            }
        }
    }

    // MARK: - 入账确认

    func toggleBillSelection(messageID: String, index: Int) {
        guard let i = messages.firstIndex(where: { $0.id == messageID }),
              messages[i].billDecision == .pending,
              messages[i].pendingBills.indices.contains(index) else { return }
        if messages[i].selectedBillIndices.contains(index) {
            messages[i].selectedBillIndices.remove(index)
        } else {
            messages[i].selectedBillIndices.insert(index)
        }
    }

    func confirmBills(messageID: String) {
        guard let i = messages.firstIndex(where: { $0.id == messageID }),
              messages[i].billDecision == .pending else { return }
        let selected = messages[i].pendingBills.enumerated()
            .filter { messages[i].selectedBillIndices.contains($0.offset) }
            .map(\.element)
        guard !selected.isEmpty else { return }
        do {
            let inserted = try persist(selected)
            withAnimation(LieflatMotion.quarticOut(duration: 0.35)) {
                messages[i].createdBills = inserted
                messages[i].pendingBills = []
                messages[i].selectedBillIndices = []
                messages[i].billDecision = .confirmed
            }
            if inserted.isEmpty {
                errorMessage = "没有写入任何流水，请检查分类后重试。"
            }
        } catch {
            errorMessage = "写入账单失败：\(error.localizedDescription)"
        }
    }

    func cancelBills(messageID: String) {
        guard let i = messages.firstIndex(where: { $0.id == messageID }),
              messages[i].billDecision == .pending else { return }
        withAnimation(LieflatMotion.quarticOut(duration: 0.25)) {
            messages[i].createdBills = []
            messages[i].pendingBills = []
            messages[i].selectedBillIndices = []
            messages[i].billDecision = .cancelled
        }
    }

    private func persist(_ bills: [AIParsedBill]) throws -> [AICreatedBill] {
        guard !bills.isEmpty else { return [] }
        let recordRepo = SQLiteRecordRepository.shared
        var inserted: [AICreatedBill] = []
        let now = Date()
        for bill in bills {
            guard bill.amount > 0 else { continue }
            let kind: CategoryKind = bill.isIncome ? .income : .expense
            guard let category = SQLiteCategoryRepository.shared.ensureCategory(
                name: bill.categoryName, kind: kind
            ) else { continue }
            let trimmedNote = bill.note?.trimmingCharacters(in: .whitespacesAndNewlines)
            let record = Record(
                id: UUID().uuidString,
                ledgerId: DefaultSeeder.defaultLedgerId,
                categoryId: category.id,
                amount: bill.amount,
                currency: "CNY",
                occurredAt: bill.occurredAt,
                timezone: TimeZone.current.identifier,
                note: (trimmedNote?.isEmpty ?? true) ? nil : trimmedNote,
                payerUserId: nil,
                participants: nil,
                source: .ai,
                ocrConfidence: nil,
                voiceSessionId: nil,
                missingFields: nil,
                syncStatus: .pending,
                remoteId: nil,
                lastSyncError: nil,
                syncAttempts: 0,
                billGroupId: DefaultSeeder.defaultBillGroupId,
                createdAt: now,
                updatedAt: now,
                deletedAt: nil
            )
            try recordRepo.insert(record)
            inserted.append(AICreatedBill(
                id: record.id,
                amount: record.amount,
                isIncome: bill.isIncome,
                categoryName: category.name,
                note: record.note
            ))
        }
        if !inserted.isEmpty {
            RecordChangeNotifier.broadcast(recordIds: inserted.map(\.id))
        }
        return inserted
    }

    // MARK: - Prompt

    static func buildPrompt(snapshot: String,
                            history: ArraySlice<AIChatMessage>,
                            message: String) -> String {
        let historyText = history.suffix(8).map { msg in
            (msg.role == .user ? "用户：" : "助手：") + msg.text
        }.joined(separator: "\n")

        return """
        你是 CoinFlow 的 AI 记账助手。你要同时做两件事：
        A. 基于内置账单数据做分析/查询回答；
        B. 当用户明确说出新的消费或收入时，把对应流水结构化写入 bills。

        当前账单数据摘要：
        \(snapshot)

        历史对话（可能为空）：
        \(historyText.isEmpty ? "（无）" : historyText)

        用户最新消息：
        \(message)

        请只输出一个 JSON 对象（不要额外文字、不要 markdown 代码块），格式必须是：
        {"reply":"给用户看的中文回复","bills":[{"amount":"35.00","direction":"expense","category":"餐饮","note":"午饭","occurred_at":"2026-12-27 12:30"}],"report":null}

        当用户在查询/分析账单时，report 不能是 null，必须是下面结构的对象（金额/数字都写成字符串，ratio 是 0~1 小数）：
        "report":{
          "title":"本月账单分析",
          "period":"2026年12月",
          "metrics":[
            {"label":"本月支出","value":"¥5,406.00","delta":"较上月 +1.8%","direction":"up"},
            {"label":"本月收入","value":"¥8,780.00","delta":"较上月 0.0%","direction":"flat"},
            {"label":"本月结余","value":"+¥3,374.00","delta":"储蓄率 38.4%"}
          ],
          "sections":[
            {"heading":"支出结构","items":[
              {"label":"居住","value":"¥3,500.00","detail":"1 笔 · 占比 64.7%","ratio":0.647},
              {"label":"餐饮","value":"¥748.00","detail":"16 笔 · 占比 13.8%","ratio":0.138}
            ]},
            {"heading":"预算进度","items":[
              {"label":"本月总预算","value":"¥7,900.00","detail":"已用 68% · 剩余 ¥2,494.00","ratio":0.68}
            ]}
          ],
          "highlights":["本月支出较上月增加 ¥120.00，主要来自餐饮。","剩余 4 天，日均可用约 ¥623.50。"]
        }

        硬性规则：
        1. 查询/分析类问题（例如“我今天吃饭花了多少，看电影花了多少，收到多少红包”）只根据上面的账单数据摘要回答，bills 必须是空数组 []，且必须提供非空的 report（不能省略或为 null）。绝对不要因为用户在问“花了多少”就把询问金额当作新流水记入。
        2. 只有用户明确陈述新的消费或收入（例如“午饭花了35”“打车26”“收到红包200”“记一笔咖啡28”）时，才在 bills 中新增候选流水；同一句话有多笔就拆成多条。金额必须为正数，direction 只能是 "expense" 或 "income"。bills 只是待确认的候选流水，系统会先展示给用户勾选确认，用户确认后才会真正写入账单；因此此时 reply 必须说明“识别到 N 笔流水，请确认是否记入”，不要声称“已记下/已写入/已入账”。此时 report 必须为 null。
        3. reply 用简洁中文回答，涉及金额带 ¥；分析类问题的 reply 只写 1 句不超过 60 字的结论，不要把明细堆在 reply 里，明细交给 report；预算问题引用预算数据；若数据中没有对应记录要明确说“没有找到相关记录”，不要编造。
        4. category 优先复用“已有支出/收入分类”中的名称；确实没有合适的才用简短的新分类名。occurred_at 格式为 "yyyy-MM-dd HH:mm"，结合当前时间解析“今天/昨天/上周五”等相对日期；没说时间就用当前时间。
        5. 如果用户只是问候或闲聊，reply 简短回应，bills 为 []。
        6. report 写作要求：metrics 2~4 个、展示核心指标与变化（delta 写清对比对象，如“较上月 +12.4%”“较上周 -¥86.00”“预算已用 68%”，没有对比依据就不写 delta）；direction 用 "up"/"down"/"flat"；sections 1~4 组、heading 简短，每组 items 不超过 8 条，每条有 label/value，有占比或预算进度时再给 detail 和 ratio（0~1）；highlights 1~3 条，每条约 30 字以内，指出关键变化或建议。所有数字必须来自上面的账单数据摘要，不要编造。
        7. 分析类问题必须把“数据变化”写清楚（与上周/上月对比、占比、预算进度等），“账单数据”用 metrics + sections 结构化展示，禁止只输出一段纯文字或简单罗列。
        """
    }

    // MARK: - 响应解析（内部可见便于单测）

    static func parseResponse(_ raw: String) -> AIAccountResponse? {
        let cleaned = stripCodeFence(raw)
        guard let data = cleaned.data(using: .utf8),
              let obj = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] else {
            return nil
        }
        let reply = (obj["reply"] as? String) ?? ""
        let rows = (obj["bills"] as? [[String: Any]]) ?? []
        let now = Date()
        var bills: [AIParsedBill] = []
        for row in rows {
            let amountString: String
            if let s = row["amount"] as? String {
                amountString = s
            } else if let n = row["amount"] as? NSNumber {
                amountString = n.stringValue
            } else {
                continue
            }
            let cleanedAmount = amountString
                .replacingOccurrences(of: "¥", with: "")
                .replacingOccurrences(of: "￥", with: "")
                .replacingOccurrences(of: ",", with: "")
                .trimmingCharacters(in: .whitespacesAndNewlines)
            guard let amount = Decimal(string: cleanedAmount), amount > 0 else { continue }

            let directionRaw = ((row["direction"] as? String) ?? "expense").lowercased()
            let isIncome = directionRaw.contains("income") || directionRaw.contains("收入") || directionRaw.contains("in")
            let categoryRaw = (row["category"] as? String ?? "其他").trimmingCharacters(in: .whitespacesAndNewlines)
            let category = categoryRaw.isEmpty ? "其他" : String(categoryRaw.prefix(12))
            let note: String? = {
                guard let n = row["note"] as? String else { return nil }
                let t = n.trimmingCharacters(in: .whitespacesAndNewlines)
                return t.isEmpty ? nil : t
            }()
            let dateString = (row["occurred_at"] as? String) ?? ""
            let occurredAt = parseDate(dateString) ?? now
            bills.append(AIParsedBill(amount: amount,
                                      isIncome: isIncome,
                                      categoryName: category,
                                      note: note,
                                      occurredAt: occurredAt))
        }
        let report = parseReport(obj["report"])
        return AIAccountResponse(reply: reply, bills: bills, report: report)
    }

    // MARK: - report 解析

    private static func parseReport(_ raw: Any?) -> AIAnalysisReport? {
        guard let dict = raw as? [String: Any] else { return nil }
        let title = textValue(dict["title"])
        let period = textValue(dict["period"])

        var metrics: [AIReportMetric] = []
        for row in (dict["metrics"] as? [[String: Any]]) ?? [] {
            let label = textValue(row["label"] ?? row["name"]) ?? ""
            let value = textValue(row["value"] ?? row["amount"]) ?? ""
            guard !label.isEmpty || !value.isEmpty else { continue }
            let delta = textValue(row["delta"] ?? row["change"] ?? row["detail"])
            var direction = (textValue(row["direction"] ?? row["tone"] ?? row["trend"]) ?? "").lowercased()
            if direction.isEmpty, let delta {
                if delta.contains("+") || delta.contains("↑") || delta.contains("增加") || delta.contains("上涨") {
                    direction = "up"
                } else if delta.contains("-") || delta.contains("↓") || delta.contains("减少") || delta.contains("下降") {
                    direction = "down"
                } else {
                    direction = "flat"
                }
            }
            metrics.append(AIReportMetric(label: label,
                                          value: value,
                                          delta: delta,
                                          direction: direction.isEmpty ? nil : direction))
            if metrics.count >= 4 { break }
        }

        var sections: [AIReportSection] = []
        for section in (dict["sections"] as? [[String: Any]]) ?? [] {
            let heading = textValue(section["heading"] ?? section["title"]) ?? ""
            let rawItems = (section["items"] as? [[String: Any]])
                ?? (section["rows"] as? [[String: Any]])
                ?? []
            var items: [AIReportItem] = []
            for row in rawItems {
                let label = textValue(row["label"] ?? row["name"]) ?? ""
                let value = textValue(row["value"] ?? row["amount"]) ?? ""
                guard !label.isEmpty || !value.isEmpty else { continue }
                let detail = textValue(row["detail"] ?? row["subtitle"] ?? row["note"])
                let ratio = ratioValue(row["ratio"] ?? row["percent"] ?? row["progress"])
                items.append(AIReportItem(label: label, value: value, detail: detail, ratio: ratio))
                if items.count >= 8 { break }
            }
            guard !items.isEmpty else { continue }
            sections.append(AIReportSection(heading: heading.isEmpty ? "数据明细" : heading, items: items))
            if sections.count >= 4 { break }
        }

        let highlights = ((dict["highlights"] as? [Any]) ?? [])
            .compactMap { textValue($0) }
            .filter { !$0.isEmpty }
            .prefix(4)

        let report = AIAnalysisReport(title: title,
                                      period: period,
                                      metrics: metrics,
                                      sections: sections,
                                      highlights: Array(highlights))
        return report.isEmpty ? nil : report
    }

    private static func textValue(_ raw: Any?) -> String? {
        if let s = raw as? String {
            let t = s.trimmingCharacters(in: .whitespacesAndNewlines)
            return t.isEmpty ? nil : t
        }
        if let n = raw as? NSNumber {
            return n.stringValue
        }
        return nil
    }

    private static func ratioValue(_ raw: Any?) -> Double? {
        var value: Double?
        var hadPercent = false
        if let n = raw as? NSNumber {
            value = n.doubleValue
        } else if let s = raw as? String {
            var t = s.trimmingCharacters(in: .whitespacesAndNewlines)
            if t.contains("%") {
                hadPercent = true
                t = t.replacingOccurrences(of: "%", with: "")
            }
            value = Double(t)
        }
        guard var v = value, v.isFinite else { return nil }
        if hadPercent || v > 1 { v /= 100 }
        return min(max(v, 0), 1)
    }

    private static func stripCodeFence(_ raw: String) -> String {
        var s = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if s.hasPrefix("```") {
            if let firstNewline = s.firstIndex(of: "\n") {
                s = String(s[s.index(after: firstNewline)...])
            }
            if let range = s.range(of: "```", options: .backwards) {
                s = String(s[..<range.lowerBound])
            }
        }
        if let start = s.firstIndex(of: "{"), let end = s.lastIndex(of: "}") {
            s = String(s[start...end])
        }
        return s.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func parseDate(_ raw: String) -> Date? {
        let text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return nil }
        let formats = [
            "yyyy-MM-dd HH:mm:ss",
            "yyyy-MM-dd HH:mm",
            "yyyy-MM-dd'T'HH:mm:ss",
            "yyyy-MM-dd'T'HH:mm",
            "yyyy/MM/dd HH:mm",
            "yyyy-MM-dd"
        ]
        for format in formats {
            let f = DateFormatter()
            f.locale = Locale(identifier: "en_US_POSIX")
            f.timeZone = TimeZone.current
            f.dateFormat = format
            if let d = f.date(from: text) { return d }
        }
        let iso = ISO8601DateFormatter()
        iso.formatOptions = [.withInternetDateTime]
        if let d = iso.date(from: text) { return d }
        return nil
    }

    func refreshModelTitle() {
        let id = DeepSeekModelRegistry.currentModelID()
        let registry = DeepSeekModelRegistry.shared
        if let match = registry.models.first(where: { $0.id == id }) {
            if match.isFlash {
                modelTitle = match.badge.isEmpty ? "Flash" : "Flash \(match.badge)"
            } else {
                modelTitle = match.displayName
            }
        } else if let flash = registry.latestFlash, flash.id == id {
            modelTitle = flash.badge.isEmpty ? "Flash" : "Flash \(flash.badge)"
        } else {
            modelTitle = id
        }
    }
}
