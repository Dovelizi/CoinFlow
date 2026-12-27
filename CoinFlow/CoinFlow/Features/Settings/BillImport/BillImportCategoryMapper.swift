import Foundation

enum BillImportCategoryMapper {

    private static let alipayMap: [String: String] = [
        "餐饮": "餐饮", "交通": "交通", "购物": "购物",
        "酒店旅行": "其他", "运动": "其他", "生活服务": "生活服务",
        "生活日用": "日用品", "休闲玩乐": "娱乐", "娱乐": "娱乐",
        "其他": "其他", "转账": "转账",
        // 新版支付宝导出「交易分类」取值
        "餐饮美食": "餐饮", "交通出行": "交通",
        "日用百货": "购物", "数码电器": "购物", "服饰装扮": "购物", "家居家装": "购物",
        "运动户外": "娱乐", "文化休闲": "娱乐", "酒店旅游": "其他",
        "充值缴费": "居住", "爱车养车": "交通", "医疗健康": "医疗",
        "商业服务": "其他", "公共服务": "其他", "信用借还": "其他", "保险": "其他",
        "教育培训": "教育", "教育": "教育", "转账红包": "转账", "收入": "其他",
    ]

    private static let wechatRules: [(keywords: [String], categoryName: String)] = [
        // Transport checked first — keywords are more specific (e.g. "加油站", "滴滴")
        (["地铁", "公交", "滴滴", "打车", "出行", "火车", "机票", "加油站", "客车", "客运"], "交通"),
        (["餐饮", "饭", "面", "粉", "鸡", "鸭", "牛", "肉", "茶", "咖啡", "奶茶",
          "零食", "蜜雪", "肯德基", "老乡鸡", "美味", "食品", "凉皮", "卤味",
          "烧烤", "火锅", "麻辣", "串串", "包子", "汉堡", "披萨", "寿司"], "餐饮"),
        (["超市", "便利店", "商店", "市场", "士多", "美宜佳"], "日用品"),
        (["酒店", "民宿", "客栈", "旅馆", "住宿", "青旅"], "其他"),
        (["电影", "游戏", "娱乐", "网吧", "KTV", "App Store", "Apple Music"], "娱乐"),
        (["电费", "水费", "燃气", "话费", "宽带", "缴费"], "生活服务"),
    ]

    private static let refundKeywords = ["退款", "退-"]

    static func mapAlipay(bill: ImportedBill, categories: [Category]) -> String {
        let originalCat = bill.originalCategory ?? ""
        if bill.direction == .income {
            let isRefund = originalCat.contains("退款")
                || refundKeywords.contains(where: { bill.note.contains($0) })
            if isRefund {
                return categoryId(named: "退款", kind: .income, categories: categories)
                    ?? fallbackId(kind: .income, categories: categories)
            }
            if bill.note.contains("工资") {
                return categoryId(named: "工资", kind: .income, categories: categories)
                    ?? fallbackId(kind: .income, categories: categories)
            }
            if bill.note.contains("奖金") || bill.note.contains("有奖") {
                return categoryId(named: "奖金", kind: .income, categories: categories)
                    ?? fallbackId(kind: .income, categories: categories)
            }
            if originalCat.contains("转账") || bill.note.contains("转账") {
                return categoryId(named: "转账", kind: .income, categories: categories)
                    ?? fallbackId(kind: .income, categories: categories)
            }
            return fallbackId(kind: .income, categories: categories)
        }
        guard !originalCat.isEmpty else {
            return fallbackId(kind: .expense, categories: categories)
        }
        for kw in refundKeywords {
            if originalCat.contains(kw) {
                return categoryId(named: "退款", kind: .income, categories: categories)
                    ?? fallbackId(kind: .income, categories: categories)
            }
        }
        if let mapped = alipayMap[originalCat],
           let id = categoryId(named: mapped, kind: .expense, categories: categories) {
            return id
        }
        return fallbackId(kind: .expense, categories: categories)
    }

    static func mapWeChat(bill: ImportedBill, categories: [Category]) -> String {
        if bill.direction == .income {
            let targetCat = bill.originalCategory?.contains("群收款") == true ? "转账" : "退款"
            return categoryId(named: targetCat, kind: .income, categories: categories)
                ?? fallbackId(kind: .income, categories: categories)
        }
        let searchText = bill.note
        for (keywords, catName) in wechatRules {
            for kw in keywords where searchText.contains(kw) {
                if let id = categoryId(named: catName, kind: .expense, categories: categories) { return id }
                break
            }
        }
        for kw in refundKeywords where searchText.contains(kw) {
            return categoryId(named: "退款", kind: .income, categories: categories)
                ?? fallbackId(kind: .expense, categories: categories)
        }
        return fallbackId(kind: .expense, categories: categories)
    }

    private static func categoryId(named name: String, kind: CategoryKind, categories: [Category]) -> String? {
        categories.first(where: { $0.name == name && $0.kind == kind && $0.deletedAt == nil })?.id
    }

    private static func fallbackId(kind: CategoryKind, categories: [Category]) -> String {
        if let id = categoryId(named: "其他", kind: kind, categories: categories) { return id }
        return categories.first(where: { $0.kind == kind && $0.deletedAt == nil })?.id ?? ""
    }
}


// MARK: - LLM 智能分类

/// 调用文本 LLM 为导入账单选择分类：优先复用已有分类，无明显合适的分类时提出 2-6 字新分类名，
/// 由 ViewModel 落库（SQLiteCategoryRepository.ensureCategory）后再回填 categoryId。
/// 失败/超时返回空字典，调用方回退到本地规则映射 BillImportCategoryMapper。
enum BillImportLLMClassifier {

    private static let batchSize = 30

    static func classify(
        bills: [ImportedBill],
        categories: [Category],
        onProgress: (@Sendable (Int, Int) async -> Void)? = nil
    ) async -> [Int: String] {
        guard !bills.isEmpty else { return [:] }
        let total = bills.count
        var chunks: [ArraySlice<ImportedBill>] = []
        var start = 0
        while start < total {
            let end = min(start + batchSize, total)
            chunks.append(bills[start..<end])
            start = end
        }
        var merged: [Int: String] = [:]
        await withTaskGroup(of: [Int: String].self) { group in
            for (chunkIndex, chunk) in chunks.enumerated() {
                let offset = chunkIndex * batchSize
                let chunkBills = Array(chunk)
                let cats = categories
                group.addTask {
                    await classifyBatch(bills: chunkBills, offset: offset, categories: cats)
                }
            }
            var done = 0
            for await result in group {
                done += 1
                merged.merge(result) { _, new in new }
                await onProgress?(done, chunks.count)
            }
        }
        return merged
    }

    private static func classifyBatch(
        bills: [ImportedBill],
        offset: Int,
        categories: [Category]
    ) async -> [Int: String] {
        guard !bills.isEmpty else { return [:] }
        let prompt = buildPrompt(bills: bills, offset: offset, categories: categories)
        do {
            let client = LLMTextClientFactory.make(timeout: 45)
            let raw = try await client.completeJSON(prompt: prompt)
            return parseResponse(raw, offset: offset, count: bills.count)
        } catch {
            NSLog("[BillImportLLM] 分类失败，回退本地规则：\(error.localizedDescription)")
            return [:]
        }
    }

    private static func buildPrompt(
        bills: [ImportedBill],
        offset: Int,
        categories: [Category]
    ) -> String {
        let expense = categories.filter { $0.kind == .expense && $0.deletedAt == nil }.map(\.name)
        let income = categories.filter { $0.kind == .income && $0.deletedAt == nil }.map(\.name)
        var lines: [String] = []
        for (i, bill) in bills.enumerated() {
            let dir = bill.direction == .expense ? "支出" : "收入"
            let note = String(bill.note.prefix(80)).replacingOccurrences(of: "\n", with: " ")
            let original = bill.originalCategory.map { " 原分类：\($0)" } ?? ""
            let amount = NSDecimalNumber(decimal: bill.amount).stringValue
            lines.append("\(offset + i). [\(dir)] ¥\(amount) 备注：\(note.isEmpty ? "无" : note)\(original)")
        }
        return """
        你是记账分类助手。请给下列每笔账单选择最贴切的分类。
        可选支出分类：\(expense.joined(separator: "、"))
        可选收入分类：\(income.joined(separator: "、"))
        要求：
        1. 优先使用所属方向已有分类（名称完全一致）；只有已有分类明显不贴切时，才创建一个 2-6 字的新分类名（如 咖啡、宠物、健身、学习）。
        2. 根据备注中的商户/商品语义细分；除非完全无法判断，否则不要用“其他”。
        3. 每笔账单都必须给出一条结果。
        仅输出 JSON，格式：{"items":[{"index":0,"category":"分类名"}]}
        账单：
        \(lines.joined(separator: "\n"))
        """
    }

    private static func parseResponse(_ raw: String, offset: Int, count: Int) -> [Int: String] {
        let text = stripCodeFence(raw)
        let candidates = jsonCandidates(in: text)
        for candidate in candidates {
            guard let data = candidate.data(using: .utf8) else { continue }
            if let obj = try? JSONSerialization.jsonObject(with: data) {
                let items: [[String: Any]]
                if let dict = obj as? [String: Any] {
                    items = (dict["items"] as? [[String: Any]])
                        ?? (dict["bills"] as? [[String: Any]])
                        ?? (dict["results"] as? [[String: Any]])
                        ?? []
                } else if let arr = obj as? [[String: Any]] {
                    items = arr
                } else {
                    items = []
                }
                guard !items.isEmpty else { continue }
                var out: [Int: String] = [:]
                for item in items {
                    let idxValue = item["index"] ?? item["i"] ?? item["id"]
                    let idx: Int?
                    if let n = idxValue as? Int { idx = n }
                    else if let s = idxValue as? String { idx = Int(s) }
                    else { idx = nil }
                    guard let idx, idx >= 0, idx < count else { continue }
                    let name = ((item["category"] as? String) ?? (item["category_name"] as? String) ?? "")
                        .trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !name.isEmpty else { continue }
                    out[offset + idx] = name
                }
                if !out.isEmpty { return out }
            }
        }
        return [:]
    }

    private static func stripCodeFence(_ s: String) -> String {
        var t = s.trimmingCharacters(in: .whitespacesAndNewlines)
        if t.hasPrefix("```") {
            if let firstNewline = t.firstIndex(of: "\n") {
                t = String(t[t.index(after: firstNewline)...])
            }
            if t.hasSuffix("```") { t = String(t.dropLast(3)) }
        }
        return t.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func jsonCandidates(in text: String) -> [String] {
        var out: [String] = [text]
        if let start = text.firstIndex(of: "{"), let end = text.lastIndex(of: "}"), start <= end {
            out.append(String(text[start...end]))
        }
        if let start = text.firstIndex(of: "["), let end = text.lastIndex(of: "]"), start <= end {
            out.append(String(text[start...end]))
        }
        return out
    }
}
