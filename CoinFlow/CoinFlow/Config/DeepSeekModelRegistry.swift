//  DeepSeekModelRegistry.swift
//  CoinFlow
//
//  全 App 统一的 DeepSeek 模型注册表：
//  - 使用用户 API Key 实时请求 `GET /models` 解析模型列表
//  - 自动识别 DeepSeek Flash 及其版本徽标（如 1214 / 1231），始终优先最新 Flash
//  - 选中模型持久化到 UserDefaults，供后台/同步调用路径无痛读取

import Foundation
import Combine

struct DeepSeekModel: Identifiable, Equatable, Hashable {
    let id: String            // API 模型 id，如 deepseek-flash
    let displayName: String   // 展示名，如 DeepSeek-V4.1-Flash
    let badge: String         // 版本徽标，如 1214
    let isFlash: Bool

    var badgeNumber: Int { Int(badge.filter { $0.isNumber }) ?? 0 }

    var displayTitle: String {
        if badge.isEmpty { return displayName.isEmpty ? id : displayName }
        let name = displayName.isEmpty ? id : displayName
        return "\(name)（\(badge)）"
    }
}

@MainActor
final class DeepSeekModelRegistry: ObservableObject {

    static let shared = DeepSeekModelRegistry()

    private enum UDKey {
        static let latestFlash = "syscfg.deepseek.latestFlashModel"
        static let latestFlashBadge = "syscfg.deepseek.latestFlashBadge"
        static let selectedModel = "syscfg.deepseek.selectedModel"
        static let lastUpdated = "syscfg.deepseek.lastUpdated"
    }

    @Published private(set) var models: [DeepSeekModel] = []
    @Published private(set) var latestFlash: DeepSeekModel?
    @Published private(set) var selectedModelID: String = DeepSeekModelRegistry.currentModelID()
    @Published private(set) var isLoading = false
    @Published private(set) var errorMessage: String?
    @Published private(set) var lastUpdated: Date?

    private init() {
        if let ts = UserDefaults.standard.object(forKey: UDKey.lastUpdated) as? Date {
            lastUpdated = ts
        }
        if let id = UserDefaults.standard.string(forKey: UDKey.latestFlash),
           !id.isEmpty {
            let badge = UserDefaults.standard.string(forKey: UDKey.latestFlashBadge) ?? ""
            latestFlash = DeepSeekModel(id: id, displayName: id, badge: badge,
                                        isFlash: id.lowercased().contains("flash"))
        }
    }

    // MARK: - 同步读取（可在任意线程调用的纯 UserDefaults 读取）

    /// 当前应使用的模型：用户选定 > 最新 Flash > 配置中的模型 > 默认 deepseek-flash
    nonisolated static func currentModelID() -> String {
        let ud = UserDefaults.standard
        if let selected = ud.string(forKey: UDKey.selectedModel),
           !selected.isEmpty {
            return selected
        }
        if let latest = ud.string(forKey: UDKey.latestFlash), !latest.isEmpty {
            return latest
        }
        let configured = SystemConfigStore.shared.textModel
        return configured.isEmpty ? "deepseek-flash" : configured
    }

    /// 最新 Flash 模型 id（未刷新过时回落当前配置值）
    nonisolated static func latestFlashModelID() -> String {
        let ud = UserDefaults.standard
        if let latest = ud.string(forKey: UDKey.latestFlash), !latest.isEmpty {
            return latest
        }
        let configured = SystemConfigStore.shared.textModel
        return configured.isEmpty ? "deepseek-flash" : configured
    }

    nonisolated static func latestFlashBadge() -> String {
        UserDefaults.standard.string(forKey: UDKey.latestFlashBadge) ?? ""
    }

    // MARK: - 实时拉取

    /// 使用当前配置的 DeepSeek API Key 实时拉取模型列表，并自动选中最新 Flash。
    @discardableResult
    func refresh() async -> Bool {
        let cfg = AppConfig.shared
        let key = cfg.deepseekAPIKey.trimmingCharacters(in: .whitespacesAndNewlines)
        let base = cfg.deepseekBaseURL.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        guard !key.isEmpty else {
            errorMessage = "请先填写 DeepSeek API Key"
            return false
        }
        guard let url = URL(string: base + "/models") else {
            errorMessage = "BaseURL 无效"
            return false
        }

        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        var req = URLRequest(url: url)
        req.httpMethod = "GET"
        req.timeoutInterval = 15
        req.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization")
        req.setValue("application/json", forHTTPHeaderField: "Accept")

        do {
            let (data, resp) = try await URLSession.shared.data(for: req)
            guard let http = resp as? HTTPURLResponse else {
                errorMessage = "模型列表响应异常"
                return false
            }
            guard http.statusCode == 200 else {
                let body = String(data: data, encoding: .utf8) ?? ""
                errorMessage = "模型列表请求失败 HTTP \(http.statusCode)：\(body.prefix(120))"
                return false
            }
            let parsed = Self.parseModels(data: data)
            guard !parsed.isEmpty else {
                errorMessage = "模型列表为空"
                return false
            }

            let sorted = parsed.sorted { a, b in
                if a.isFlash != b.isFlash { return a.isFlash }
                if a.badgeNumber != b.badgeNumber { return a.badgeNumber > b.badgeNumber }
                return a.id < b.id
            }
            models = sorted
            let newestFlash = sorted.first(where: { $0.isFlash })

            let ud = UserDefaults.standard
            if let flash = newestFlash {
                latestFlash = flash
                ud.set(flash.id, forKey: UDKey.latestFlash)
                ud.set(flash.badge, forKey: UDKey.latestFlashBadge)
            }

            // 始终跟随最新 Flash：未手动选择、原先选择的就是旧版 Flash、或选择已不在列表里
            let previousSelected = ud.string(forKey: UDKey.selectedModel) ?? ""
            let shouldAdoptLatestFlash: Bool = {
                guard let flash = newestFlash else { return false }
                if previousSelected.isEmpty { return true }
                if previousSelected == flash.id { return true }
                if previousSelected.lowercased().contains("flash") { return true }
                if !sorted.contains(where: { $0.id == previousSelected }) { return true }
                return false
            }()
            if shouldAdoptLatestFlash, let flash = newestFlash {
                applySelection(flash.id, persistToStore: true)
            } else if previousSelected.isEmpty, let first = sorted.first {
                applySelection(first.id, persistToStore: true)
            } else {
                selectedModelID = currentModelIDFallback(previousSelected, sorted: sorted)
            }

            let now = Date()
            lastUpdated = now
            ud.set(now, forKey: UDKey.lastUpdated)
            return true
        } catch {
            errorMessage = "模型列表请求失败：\(error.localizedDescription)"
            return false
        }
    }

    /// 用户手动选择模型（持久化并同步 SystemConfigStore）
    func select(_ model: DeepSeekModel) {
        applySelection(model.id, persistToStore: true)
    }

    private func applySelection(_ id: String, persistToStore: Bool) {
        selectedModelID = id
        UserDefaults.standard.set(id, forKey: UDKey.selectedModel)
        if persistToStore {
            let store = SystemConfigStore.shared
            store.textProvider = .deepseek
            store.textBaseURL = SystemConfigStore.defaultBaseURL
            store.textModel = id
            store.visionProvider = .deepseek
            store.visionBaseURL = SystemConfigStore.defaultBaseURL
            store.visionModel = id
            store.notifyDidChange()
        }
    }

    private func currentModelIDFallback(_ previous: String, sorted: [DeepSeekModel]) -> String {
        if sorted.contains(where: { $0.id == previous }) { return previous }
        return Self.currentModelID()
    }

    // MARK: - 解析

    nonisolated static func parseModels(data: Data) -> [DeepSeekModel] {
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let rows = json["data"] as? [[String: Any]] else {
            return []
        }
        var result: [DeepSeekModel] = []
        var seen = Set<String>()
        for row in rows {
            guard let id = row["id"] as? String, !id.isEmpty else { continue }
            if seen.contains(id) { continue }
            seen.insert(id)
            let name = (row["name"] as? String) ?? id
            let badge = extractBadge(from: row)
            let isFlash = id.lowercased().contains("flash") || name.lowercased().contains("flash")
            result.append(DeepSeekModel(id: id, displayName: name, badge: badge, isFlash: isFlash))
        }
        return result
    }

    private nonisolated static func extractBadge(from row: [String: Any]) -> String {
        if let meta = row["client_metadata"] as? [String: Any] {
            if let harness = meta["deepseek-harness"] as? [String: Any],
               let badge = harness["badge"] as? [String: Any],
               let text = badge["text"] as? String, !text.isEmpty {
                return text
            }
            if let text = meta["badge"] as? String, !text.isEmpty {
                return text
            }
        }
        if let badge = row["badge"] as? String, !badge.isEmpty { return badge }
        if let version = row["version"] as? String, !version.isEmpty { return version }
        return ""
    }
}
