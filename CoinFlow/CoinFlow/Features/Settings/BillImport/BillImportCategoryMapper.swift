import Foundation

enum BillImportCategoryMapper {

    private static let alipayMap: [String: String] = [
        "餐饮": "餐饮", "交通": "交通", "购物": "购物",
        "酒店旅行": "其他", "运动": "其他", "生活服务": "生活服务",
        "生活日用": "日用品", "休闲玩乐": "娱乐", "娱乐": "娱乐",
        "其他": "其他", "转账": "转账",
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
        if bill.direction == .income {
            return categoryId(named: "退款", kind: .income, categories: categories)
                ?? fallbackId(kind: .income, categories: categories)
        }
        guard let originalCat = bill.originalCategory else {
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
