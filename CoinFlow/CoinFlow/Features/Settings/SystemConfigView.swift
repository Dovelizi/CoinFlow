//  SystemConfigView.swift
//  CoinFlow
//
//  系统配置页面（用户在 App 内编辑运行时参数）。
//  - DeepSeek：全 App 统一模型；API Key + 从 /models 实时拉取的模型列表
//  - 飞书：App ID + App Secret（决定云同步可用性）
//
//  保存策略：用户编辑时仅更新本地 @State；点击右上角「保存」时统一写入
//  SystemConfigStore（Keychain + UserDefaults）并发出变更通知。

import SwiftUI

struct SystemConfigView: View {

    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var themeStore = LGAThemeStore.shared
    @ObservedObject private var modelRegistry = DeepSeekModelRegistry.shared

    private let store = SystemConfigStore.shared

    // MARK: - 飞书

    @State private var feishuAppID: String = ""
    @State private var feishuAppSecret: String = ""
    @State private var showFeishuSecret: Bool = false

    // 飞书 - 高级
    @State private var feishuOwnerOpenID: String = ""
    @State private var showFeishuAdvanced: Bool = false

    // 飞书 - 自动生成（首次 bootstrap 后写入；用户也可手动改写以接管已有的多维表格）
    @State private var generatedAppToken: String = ""
    @State private var generatedTableId: String = ""
    @State private var generatedBitableURL: String = ""
    @State private var copyToast: String? = nil

    // MARK: - DeepSeek 统一模型

    @State private var textModel: String = DeepSeekModelRegistry.currentModelID()
    @State private var textAPIKey: String = ""
    @State private var showTextKey: Bool = false

    // MARK: - 保存反馈

    @State private var savedToast: Bool = false

    // MARK: - 焦点管理

    private enum Field: Hashable {
        case feishuAppID, feishuAppSecret
        case feishuOwnerOpenID
        case feishuAppToken, feishuTableId, feishuBitableURL
        case textAPIKey
    }

    @FocusState private var focusedField: Field?

    // MARK: - Body

    var body: some View {
        ZStack {
            ThemedBackgroundLayer(kind: .settings)
            VStack(spacing: 0) {
                navBar
                ScrollView {
                    VStack(spacing: NotionTheme.space6) {
                        deepseekSection
                        feishuSection
                        descriptionFooter
                    }
                    .padding(NotionTheme.space5)
                }
                .scrollDismissesKeyboard(.interactively)
                .contentShape(Rectangle())
                .onTapGesture { focusedField = nil }
            }
            if savedToast { savedToastOverlay }
        }
        .onAppear {
            loadFromStore()
        }
        .onReceive(NotificationCenter.default.publisher(for: FeishuConfig.bitableMetadataDidChange)) { _ in
            generatedAppToken = FeishuConfig.bitableAppToken ?? ""
            generatedTableId  = FeishuConfig.billsTableId ?? ""
            generatedBitableURL = FeishuConfig.bitableURL ?? ""
        }
        .hideTabBar()
        .navigationBarHidden(true)
        .enableInteractivePop()
    }

    // MARK: - Nav Bar

    private var navBar: some View {
        ZStack {
            Text("系统配置")
                .font(.custom("PingFangSC-Semibold", size: 17))
                .foregroundStyle(themeStore.isEnabled ? Color.white : Color.inkPrimary)
            HStack {
                Button { dismiss() } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(themeStore.isEnabled ? Color.white : Color.inkPrimary)
                        .frame(width: 36, height: 36)
                }
                .buttonStyle(.pressableSoft)
                .accessibilityLabel("返回")
                Spacer()
                Button { save() } label: {
                    Text("保存")
                        .font(.custom("PingFangSC-Semibold", size: 15))
                        .foregroundStyle(themeStore.isEnabled
                                         ? Color.white
                                         : Color.accentBlue)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                }
                .buttonStyle(.pressableSoft)
                .accessibilityLabel("保存配置")
            }
            .padding(.horizontal, NotionTheme.space5)
        }
        .frame(height: NotionTheme.topbarHeight)
        .background(Color.appCanvas)
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(themeStore.isEnabled ? Color.white.opacity(0.06) : Color.divider)
                .frame(height: NotionTheme.borderWidth)
        }
    }

    // MARK: - DeepSeek 统一模型

    private var deepseekSection: some View {
        SettingsSection(title: "DeepSeek 模型（全 App 统一）", icon: "text.bubble") {
            VStack(spacing: 0) {
                secureFieldRow(label: "API Key",
                               placeholder: "sk-xxxxxxxx",
                               text: $textAPIKey,
                               isVisible: $showTextKey,
                               field: .textAPIKey)
                rowDivider
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 10) {
                        VStack(alignment: .leading, spacing: 3) {
                            Text("最新 Flash")
                                .font(NotionFont.small())
                                .foregroundStyle(themeStore.isEnabled ? LGATheme.textSecondary : Color.inkSecondary)
                            Text(currentModelTitle)
                                .font(NotionFont.body())
                                .foregroundStyle(themeStore.isEnabled ? Color.white : Color.inkPrimary)
                        }
                        Spacer()
                        Button {
                            focusedField = nil
                            Task { await refreshModelsFromKey() }
                        } label: {
                            if modelRegistry.isLoading {
                                ProgressView().controlSize(.small)
                            } else {
                                Text("实时刷新")
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(themeStore.isEnabled ? Color.white : Color.accentBlue)
                            }
                        }
                        .buttonStyle(.plain)
                        .disabled(modelRegistry.isLoading)
                        .accessibilityLabel("实时刷新模型列表")
                    }
                    if let err = modelRegistry.errorMessage {
                        Text(err)
                            .font(NotionFont.small())
                            .foregroundStyle(Color.red.opacity(0.85))
                    } else if let ts = modelRegistry.lastUpdated {
                        Text("已从 DeepSeek /models 实时获取 · \(Self.timeFormatter.string(from: ts))")
                            .font(.system(size: 11))
                            .foregroundStyle(themeStore.isEnabled ? LGATheme.textSecondary : Color.inkTertiary)
                    } else {
                        Text("保存或刷新后，将从 DeepSeek /models 实时拉取模型列表")
                            .font(.system(size: 11))
                            .foregroundStyle(themeStore.isEnabled ? LGATheme.textSecondary : Color.inkTertiary)
                    }
                }
                .padding(.horizontal, NotionTheme.space5)
                .padding(.vertical, 12)
                if !modelRegistry.models.isEmpty {
                    rowDivider
                    VStack(spacing: 0) {
                        ForEach(modelRegistry.models) { model in
                            Button {
                                modelRegistry.select(model)
                                textModel = model.id
                            } label: {
                                HStack(spacing: 8) {
                                    LieflatIcon(name: model.isFlash ? .stats : .records,
                                                size: 16,
                                                color: themeStore.isEnabled ? Color.white : Color.inkPrimary)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(model.displayName)
                                            .font(NotionFont.body())
                                            .foregroundStyle(themeStore.isEnabled ? Color.white : Color.inkPrimary)
                                            .lineLimit(1)
                                        Text(model.id)
                                            .font(.system(size: 11, design: .monospaced))
                                            .foregroundStyle(themeStore.isEnabled ? LGATheme.textSecondary : Color.inkTertiary)
                                    }
                                    Spacer()
                                    if !model.badge.isEmpty {
                                        Text(model.badge)
                                            .font(.system(size: 10, weight: .semibold, design: .monospaced))
                                            .foregroundStyle(themeStore.isEnabled ? LGATheme.textSecondary : Color.inkSecondary)
                                            .padding(.horizontal, 6)
                                            .padding(.vertical, 2)
                                            .overlay(Capsule().stroke(themeStore.isEnabled ? Color.white.opacity(0.18) : Color.divider, lineWidth: 1))
                                    }
                                    if model.id == modelRegistry.selectedModelID {
                                        Image(systemName: "checkmark")
                                            .font(.system(size: 12, weight: .semibold))
                                            .foregroundStyle(themeStore.isEnabled ? Color.white : Color.accentBlue)
                                    }
                                }
                                .padding(.horizontal, NotionTheme.space5)
                                .padding(.vertical, 11)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
        }
    }

    private var currentModelTitle: String {
        let id = modelRegistry.selectedModelID.isEmpty ? textModel : modelRegistry.selectedModelID
        if let m = modelRegistry.models.first(where: { $0.id == id }) {
            return m.displayTitle
        }
        let badge = DeepSeekModelRegistry.latestFlashBadge()
        let fallbackName = id.isEmpty ? "deepseek-flash" : id
        return badge.isEmpty ? fallbackName : "\(fallbackName)（\(badge)）"
    }

    private static let timeFormatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "zh_CN")
        f.dateFormat = "HH:mm"
        return f
    }()

    // MARK: - 飞书

    private var feishuSection: some View {
        SettingsSection(title: "飞书云同步", icon: "cloud") {
            VStack(spacing: 0) {
                fieldRow(label: "App ID",
                         placeholder: "cli_xxxxxxxxxxxx",
                         text: $feishuAppID,
                         field: .feishuAppID)
                rowDivider
                secureFieldRow(label: "App Secret",
                               placeholder: "应用密钥",
                               text: $feishuAppSecret,
                               isVisible: $showFeishuSecret,
                               field: .feishuAppSecret)
                rowDivider
                advancedToggleRow
                if showFeishuAdvanced {
                    rowDivider
                    fieldRow(label: "Owner Open ID",
                             placeholder: "ou_xxxxxxxxxxxx",
                             text: $feishuOwnerOpenID,
                             field: .feishuOwnerOpenID)
                    rowDivider
                    editableValueRow(label: "App Token",
                                     placeholder: "首次同步后自动生成，可手动接管",
                                     text: $generatedAppToken,
                                     field: .feishuAppToken)
                    rowDivider
                    editableValueRow(label: "Table ID",
                                     placeholder: "tblxxxxxxxxxxxx",
                                     text: $generatedTableId,
                                     field: .feishuTableId)
                    rowDivider
                    editableValueRow(label: "多维表格 URL",
                                     placeholder: "https://my.feishu.cn/base/...",
                                     text: $generatedBitableURL,
                                     field: .feishuBitableURL)
                }
            }
        }
    }

    private var advancedToggleRow: some View {
        Button {
            withAnimation(.easeInOut(duration: 0.2)) { showFeishuAdvanced.toggle() }
        } label: {
            HStack {
                Text("高级配置")
                    .font(NotionFont.body())
                    .foregroundStyle(themeStore.isEnabled ? Color.white : Color.inkPrimary)
                Spacer()
                Image(systemName: showFeishuAdvanced ? "chevron.up" : "chevron.down")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(themeStore.isEnabled ? LGATheme.textSecondary : Color.inkTertiary)
            }
            .padding(.horizontal, NotionTheme.space5)
            .padding(.vertical, 14)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func editableValueRow(label: String,
                                  placeholder: String,
                                  text: Binding<String>,
                                  field: Field) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(label)
                    .font(NotionFont.small())
                    .foregroundStyle(themeStore.isEnabled ? LGATheme.textSecondary : Color.inkSecondary)
                Spacer()
                Button {
                    UIPasteboard.general.string = text.wrappedValue
                    showCopyToast("已复制")
                } label: {
                    Image(systemName: "doc.on.doc")
                        .font(.system(size: 13, weight: .regular))
                        .foregroundStyle(themeStore.isEnabled ? LGATheme.textSecondary : Color.accentBlue)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("复制 \(label)")
                .disabled(text.wrappedValue.isEmpty)
                .opacity(text.wrappedValue.isEmpty ? 0.3 : 1)
            }
            TextField(placeholder, text: text)
                .focused($focusedField, equals: field)
                .submitLabel(.done)
                .onSubmit { focusedField = nil }
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled(true)
                .font(NotionFont.body())
                .foregroundStyle(themeStore.isEnabled ? Color.white : Color.inkPrimary)
        }
        .padding(.horizontal, NotionTheme.space5)
        .padding(.vertical, 12)
    }

    private func showCopyToast(_ text: String) {
        copyToast = text
        withAnimation { savedToast = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            withAnimation { savedToast = false }
            copyToast = nil
        }
    }

    // MARK: - 底部说明

    private var descriptionFooter: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("说明")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(themeStore.isEnabled ? LGATheme.textSecondary : Color.inkSecondary)
            Text("• 全 App 统一使用 DeepSeek，始终优先最新 Flash；模型列表由 /models 实时拉取。")
            Text("• 未配置 API Key 时，AI 记账、语音多笔与截图识别功能不可用。")
            Text("• 未配置飞书时，所有数据仅本地存储，不会同步到云端。")
            Text("• API Key 仅保存在本设备的 Keychain，加密存储。")
        }
        .font(NotionFont.small())
        .foregroundStyle(themeStore.isEnabled ? LGATheme.textSecondary : Color.inkTertiary)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, NotionTheme.space3)
    }

    // MARK: - 通用行控件

    private func fieldRow(label: String,
                          placeholder: String,
                          text: Binding<String>,
                          keyboard: UIKeyboardType = .default,
                          field: Field) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(NotionFont.small())
                .foregroundStyle(themeStore.isEnabled ? LGATheme.textSecondary : Color.inkSecondary)
            TextField(placeholder, text: text)
                .focused($focusedField, equals: field)
                .submitLabel(.done)
                .onSubmit { focusedField = nil }
                .keyboardType(keyboard)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled(true)
                .font(NotionFont.body())
                .foregroundStyle(themeStore.isEnabled ? Color.white : Color.inkPrimary)
        }
        .padding(.horizontal, NotionTheme.space5)
        .padding(.vertical, 12)
    }

    private func secureFieldRow(label: String,
                                placeholder: String,
                                text: Binding<String>,
                                isVisible: Binding<Bool>,
                                field: Field) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(label)
                    .font(NotionFont.small())
                    .foregroundStyle(themeStore.isEnabled ? LGATheme.textSecondary : Color.inkSecondary)
                Spacer()
                Button {
                    isVisible.wrappedValue.toggle()
                } label: {
                    Image(systemName: isVisible.wrappedValue ? "eye.slash" : "eye")
                        .font(.system(size: 13, weight: .regular))
                        .foregroundStyle(themeStore.isEnabled ? LGATheme.textSecondary : Color.inkTertiary)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(isVisible.wrappedValue ? "隐藏密钥" : "显示密钥")
            }
            Group {
                if isVisible.wrappedValue {
                    TextField(placeholder, text: text)
                } else {
                    SecureField(placeholder, text: text)
                }
            }
            .focused($focusedField, equals: field)
            .submitLabel(.done)
            .onSubmit { focusedField = nil }
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled(true)
            .font(NotionFont.body())
            .foregroundStyle(themeStore.isEnabled ? Color.white : Color.inkPrimary)
        }
        .padding(.horizontal, NotionTheme.space5)
        .padding(.vertical, 12)
    }

    @ViewBuilder
    private var rowDivider: some View {
        Rectangle()
            .fill(themeStore.isEnabled ? Color.white.opacity(0.06) : Color.divider)
            .frame(height: NotionTheme.borderWidth)
            .padding(.leading, NotionTheme.space5)
    }

    private var savedToastOverlay: some View {
        VStack {
            Spacer()
            Text(copyToast ?? "已保存")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(.white)
                .padding(.horizontal, 18)
                .padding(.vertical, 10)
                .background(.black.opacity(0.7), in: Capsule())
                .padding(.bottom, 60)
        }
        .transition(.opacity)
    }

    // MARK: - Persistence

    private func loadFromStore() {
        feishuAppID = store.feishuAppID
        feishuAppSecret = store.feishuAppSecret
        feishuOwnerOpenID = store.feishuOwnerOpenID

        generatedAppToken = FeishuConfig.bitableAppToken ?? ""
        generatedTableId  = FeishuConfig.billsTableId ?? ""
        generatedBitableURL = FeishuConfig.bitableURL ?? ""

        textModel = modelRegistry.selectedModelID.isEmpty
            ? DeepSeekModelRegistry.currentModelID()
            : modelRegistry.selectedModelID
        textAPIKey = store.textAPIKey
        Task { await refreshModelsFromKey() }
    }

    private func save() {
        focusedField = nil

        let trimmed: (String) -> String = { $0.trimmingCharacters(in: .whitespacesAndNewlines) }

        store.feishuAppID = trimmed(feishuAppID)
        store.feishuAppSecret = trimmed(feishuAppSecret)
        store.feishuOwnerOpenID = trimmed(feishuOwnerOpenID)

        let appTokenTrim = trimmed(generatedAppToken)
        let tableIdTrim = trimmed(generatedTableId)
        let bitableURLTrim = trimmed(generatedBitableURL)
        FeishuConfig.bitableAppToken = appTokenTrim.isEmpty ? nil : appTokenTrim
        FeishuConfig.billsTableId = tableIdTrim.isEmpty ? nil : tableIdTrim
        FeishuConfig.bitableURL = bitableURLTrim.isEmpty ? nil : bitableURLTrim

        store.textProvider = .deepseek
        store.textBaseURL = SystemConfigStore.defaultBaseURL
        store.textModel = trimmed(textModel).isEmpty
            ? DeepSeekModelRegistry.latestFlashModelID()
            : trimmed(textModel)
        store.textAPIKey = trimmed(textAPIKey)

        store.visionProvider = .deepseek
        store.visionBaseURL = SystemConfigStore.defaultBaseURL
        store.visionModel = store.textModel
        store.visionAPIKey = trimmed(textAPIKey)

        store.notifyDidChange()

        withAnimation { savedToast = true }
        Task {
            await refreshModelsFromKey()
            await MainActor.run {
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
                    withAnimation { savedToast = false }
                }
            }
        }
    }

    /// 保存当前输入并实时从 DeepSeek /models 刷新模型列表，自动采用最新 Flash。
    private func refreshModelsFromKey() async {
        let trimmed = textAPIKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        let store = SystemConfigStore.shared
        store.textProvider = .deepseek
        store.textBaseURL = SystemConfigStore.defaultBaseURL
        store.textModel = storedModelOrDefault()
        store.textAPIKey = trimmed
        store.visionProvider = .deepseek
        store.visionBaseURL = SystemConfigStore.defaultBaseURL
        store.visionModel = storedModelOrDefault()
        store.visionAPIKey = trimmed
        let ok = await modelRegistry.refresh()
        if ok {
            textModel = modelRegistry.selectedModelID
            store.textModel = modelRegistry.selectedModelID
            store.visionModel = modelRegistry.selectedModelID
        }
    }

    private func storedModelOrDefault() -> String {
        let t = textModel.trimmingCharacters(in: .whitespacesAndNewlines)
        if !t.isEmpty { return t }
        return DeepSeekModelRegistry.latestFlashModelID()
    }
}
