//  DataImportExportView.swift
//  CoinFlow · M7 · [09-2]
//
//  设计基线：design/screens/09-settings/edit-*.png（该页命名反向，edit=导入/导出子页）+
//           CoinFlowPreview MiscScreensView.SettingsView `.importExport` 模式
//
//  M7 范围：UI 全对齐 + 占位动作（真实 CSV/JSON 导入导出链路 → V2）
//  M7 只完成：
//    - 导出：CSV / JSON 纯内存打包 → UIActivityViewController
//    - 导入：点击后展示"V2 开放"占位 alert（避免误操作破坏本地 DB）

import SwiftUI
import UniformTypeIdentifiers
import UIKit

struct DataImportExportView: View {

    @Environment(\.dismiss) private var dismiss
    @State private var recordCount: Int = 0
    @State private var isExporting: Bool = false
    @State private var exportError: String?
    @State private var exportShareItem: ShareItem?
    @State private var placeholderAlert: PlaceholderAlert?
    @State private var showPlatformPicker = false
    @State private var selectedPlatform: ImportPlatform?
    /// Saved when user picks a platform; survives the file picker lifecycle (since
    /// `selectedPlatform` is cleared on file picker dismiss *before* the async copy).
    @State private var pendingImportPlatform: ImportPlatform?
    @State private var showDocumentPicker = false
    @State private var importFileURL: URL?
    @State private var navigateToPreview = false
    @State private var isPreparingFile = false
    @State private var preparationError: String?

    private struct ShareItem: Identifiable {
        let id = UUID()
        let url: URL
    }
    private struct PlaceholderAlert: Identifiable {
        let id = UUID()
        let title: String
        let message: String
    }

    var body: some View {
        ZStack {
            ThemedBackgroundLayer(kind: .settings)
            VStack(spacing: 0) {
                navBar
                ScrollView {
                    VStack(spacing: NotionTheme.space6) {
                        exportSection
                        importSection
                        tipBanner
                        if let err = exportError {
                            Text(err)
                                .font(NotionFont.small())
                                .foregroundStyle(Color.dangerRed)
                                .padding(.horizontal, NotionTheme.space5)
                        }
                        Color.clear.frame(height: NotionTheme.space9)
                    }
                    .padding(.horizontal, NotionTheme.space5)
                    .padding(.top, NotionTheme.space6)
                }
            }
        }
        .navigationBarHidden(true)
        .hideTabBar()
        .onAppear { loadCount() }
        .sheet(item: $exportShareItem) { item in
            ShareSheet(items: [item.url])
        }
        .alert(item: $placeholderAlert) { alert in
            Alert(
                title: Text(alert.title),
                message: Text(alert.message),
                dismissButton: .default(Text("知道了"))
            )
        }
        .alert("文件错误", isPresented: Binding(
            get: { preparationError != nil },
            set: { if !$0 { preparationError = nil } }
        )) {
            Button("知道了", role: .cancel) {}
        } message: {
            Text(preparationError ?? "")
        }
        .overlay {
            if isPreparingFile {
                ZStack {
                    Color.black.opacity(0.3).ignoresSafeArea()
                    VStack(spacing: NotionTheme.space4) {
                        ProgressView()
                            .scaleEffect(1.2)
                        Text("正在准备文件...")
                            .font(NotionFont.body())
                            .foregroundStyle(Color.inkPrimary)
                        Text("如果文件在 iCloud 中，可能需要下载")
                            .font(NotionFont.small())
                            .foregroundStyle(Color.inkSecondary)
                    }
                    .padding(24)
                    .background(RoundedRectangle(cornerRadius: NotionTheme.radiusLG).fill(Color.appCanvas))
                }
            }
        }
        .fileImporter(
            isPresented: $showDocumentPicker,
            allowedContentTypes: importContentTypes
        ) { result in
            switch result {
            case .success(let url):
                print("[BillImport] Step1 .fileImporter success: \(url.lastPathComponent)")
                let gotAccess = url.startAccessingSecurityScopedResource()
                print("[BillImport] Step2 startAccessingSecurityScopedResource: \(gotAccess)")
                isPreparingFile = true
                preparationError = nil

                Task {
                    defer {
                        if gotAccess { url.stopAccessingSecurityScopedResource() }
                        isPreparingFile = false
                    }

                    guard gotAccess else {
                        preparationError = "无法访问所选文件，请重试。"
                        return
                    }

                    print("[BillImport] Step3 calling copyToSandbox...")
                    if let sandboxURL = await copyToSandbox(url: url) {
                        print("[BillImport] Step4 copyToSandbox success: \(sandboxURL.lastPathComponent)")
                        importFileURL = sandboxURL
                        navigateToPreview = true
                    } else {
                        print("[BillImport] Step4 copyToSandbox FAILED for: \(url.lastPathComponent)")
                        preparationError = "无法读取所选文件。请确认文件已下载到本地（非 iCloud 云端），且格式正确。"
                    }
                }

            case .failure(let error):
                print("[BillImport] Step1 .fileImporter error: \(error)")
                preparationError = "选择文件失败：\(error.localizedDescription)"
            }
        }
        // Platform picker → file importer trigger
        .navigationDestination(isPresented: $showPlatformPicker) {
            BillImportPlatformPickerView { platform in
                selectedPlatform = platform
                showPlatformPicker = false
            }
        }
        .onChange(of: selectedPlatform) { platform in
            guard let p = platform else { return }
            pendingImportPlatform = p
            showDocumentPicker = true
        }
        .onChange(of: showDocumentPicker) { isShowing in
            if !isShowing { selectedPlatform = nil }
        }
        .sheet(isPresented: $navigateToPreview, content: previewSheet)
        .onChange(of: navigateToPreview) { isShowing in
            if !isShowing {
                pendingImportPlatform = nil
                importFileURL = nil
            }
        }
    }

    // MARK: - Nav

    private var navBar: some View {
        ZStack {
            Text("数据导入 / 导出")
                .font(.custom("PingFangSC-Semibold", size: 17))
                .foregroundStyle(Color.inkPrimary)
            HStack {
                Button { dismiss() } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(Color.inkPrimary)
                        .frame(width: 36, height: 36)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.pressableSoft)
                .accessibilityLabel("返回")
                Spacer()
            }
            .padding(.horizontal, NotionTheme.space4)
        }
        .frame(height: NotionTheme.topbarHeight)
        .background(Color.appCanvas)
        .overlay(alignment: .bottom) {
            Rectangle().fill(Color.divider).frame(height: NotionTheme.borderWidth)
        }
    }

    // MARK: - Export

    private var exportSection: some View {
        SettingsSection(title: "导出") {
            VStack(spacing: 0) {
                exportRow(
                    icon: "doc.text",
                    title: "导出 CSV（全部流水）",
                    rightText: "\(recordCount) 笔"
                ) {
                    exportCSV()
                }
                innerDivider
                exportRow(
                    icon: "doc.richtext",
                    title: "导出 JSON 备份",
                    rightText: nil
                ) {
                    exportJSON()
                }
                innerDivider
                exportRow(
                    icon: "doc.zipper",
                    title: "完整备份（含截图）",
                    rightText: "V2 开放"
                ) {
                    placeholderAlert = .init(
                        title: "即将上线",
                        message: "完整备份（含截图附件）会在后续版本开放。当前版本可用 CSV / JSON 备份流水数据。"
                    )
                }
            }
        }
    }

    private var importSection: some View {
        SettingsSection(title: "导入") {
            VStack(spacing: 0) {
                exportRow(
                    icon: "doc.badge.plus",
                    title: "导入账单文件（CSV / XLSX）",
                    rightText: nil
                ) {
                    showPlatformPicker = true
                }
                innerDivider
                exportRow(
                    icon: "arrow.triangle.2.circlepath",
                    title: "从其他记账 App 迁移",
                    rightText: "V2 开放"
                ) {
                    placeholderAlert = .init(
                        title: "即将上线",
                        message: "支持微信记账 / 随手记 / MoneyWiz 格式迁移，V2 启用。"
                    )
                }
            }
        }
    }

    private var tipBanner: some View {
        HStack(alignment: .top, spacing: NotionTheme.space4) {
            Image(systemName: "info.circle.fill")
                .font(.system(size: 14))
                .foregroundStyle(Color.accentBlue)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text("数据完整保留")
                    .font(.custom("PingFangSC-Semibold", size: 13))
                    .foregroundStyle(Color.inkPrimary)
                Text("导出不会修改本地数据，可放心操作。CSV 兼容 Notion / Excel / 飞书文档。")
                    .font(NotionFont.small())
                    .foregroundStyle(Color.inkSecondary)
            }
            Spacer(minLength: 0)
        }
        .padding(NotionTheme.space5)
        .background(
            RoundedRectangle(cornerRadius: NotionTheme.radiusLG)
                .fill(Color.accentBlueBG)
        )
    }

    @ViewBuilder
    private func exportRow(icon: String, title: String, rightText: String?,
                           action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: NotionTheme.space5) {
                Image(systemName: icon)
                    .font(.system(size: 16, weight: .regular))
                    .foregroundStyle(Color.inkSecondary)
                    .frame(width: 24)
                Text(title)
                    .font(NotionFont.body())
                    .foregroundStyle(Color.inkPrimary)
                Spacer()
                if let r = rightText {
                    Text(r)
                        .font(NotionFont.small())
                        .foregroundStyle(Color.inkSecondary)
                        .lineLimit(1)
                }
                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Color.inkTertiary)
            }
            .padding(.horizontal, NotionTheme.space5)
            .padding(.vertical, 14)
            .contentShape(Rectangle())
        }
        .buttonStyle(.pressableSoft)
        .disabled(isExporting)
        .accessibilityLabel(title)
    }

    private var innerDivider: some View {
        Rectangle().fill(Color.divider).frame(height: 0.5)
            .padding(.leading, NotionTheme.space5 + 24 + NotionTheme.space5)
    }

    // MARK: - Preview Sheet

    @ViewBuilder
    private func previewSheet() -> some View {
        if let url = importFileURL, let platform = pendingImportPlatform {
            NavigationStack {
                BillImportPreviewView(vm: BillImportViewModel(platform: platform), fileURL: url)
                    .onAppear {
                        print("[BillImport] Step5 preview sheet: platform=\(platform.rawValue), file=\(url.lastPathComponent)")
                    }
            }
        } else {
            Color.clear.onAppear {
                print("[BillImport] Step5 FAILED: platform=\(pendingImportPlatform?.rawValue ?? "nil"), url=\(importFileURL?.lastPathComponent ?? "nil")")
            }
        }
    }

    // MARK: - File import helpers

    /// Allowed content types based on selected platform.
    private var importContentTypes: [UTType] {
        switch selectedPlatform {
        case .alipay: return [.commaSeparatedText]
        case .wechat: return [.spreadsheet]
        case .none:   return [.commaSeparatedText, .spreadsheet]
        }
    }

    /// 将安全域文件拷贝到 App 沙盒临时目录。
    /// 先尝试直接拷贝（调用方已通过 startAccessingSecurityScopedResource() 获取访问权限），
    /// 失败时再用 NSFileCoordinator 触发 iCloud 下载后重试。
    /// 调用方必须在主线程先调用 url.startAccessingSecurityScopedResource()，并在操作完成后
    /// 在主线程调用 url.stopAccessingSecurityScopedResource()。
    private func copyToSandbox(url: URL) async -> URL? {
        let sandboxURL = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathExtension(url.pathExtension.isEmpty ? "csv" : url.pathExtension)

        return await Task.detached {
            // 策略 1：直接拷贝（安全域已在主线程获取，进程内跨线程有效）
            do {
                try FileManager.default.copyItem(at: url, to: sandboxURL)
                print("[BillImport] copyToSandbox: direct copy succeeded")
                return sandboxURL as URL?
            } catch {
                print("[BillImport] copyToSandbox: direct copy failed (\(error.localizedDescription)), trying coordinator...")
            }

            // 策略 2：NSFileCoordinator 兜底（触发 iCloud 下载、跨进程协调）
            do {
                let fileCoordinator = NSFileCoordinator(filePresenter: nil)
                var coordinatorError: NSError?
                var copyError: Error?
                fileCoordinator.coordinate(readingItemAt: url, options: .withoutChanges, error: &coordinatorError) { coordinatedURL in
                    do {
                        try FileManager.default.copyItem(at: coordinatedURL, to: sandboxURL)
                    } catch {
                        copyError = error
                    }
                }
                if let coordinatorError { throw coordinatorError }
                if let copyError { throw copyError }
                print("[BillImport] copyToSandbox: coordinator copy succeeded")
                return sandboxURL as URL?
            } catch {
                print("[BillImport] copyToSandbox: coordinator copy also failed: \(error)")
                try? FileManager.default.removeItem(at: sandboxURL)
                return nil
            }
        }.value
    }

    // MARK: - Export actions

    private func loadCount() {
        recordCount = (try? SQLiteRecordRepository.shared.list(.init(
            ledgerId: DefaultSeeder.defaultLedgerId,
            includesDeleted: false,
            limit: nil
        )).count) ?? 0
    }

    private func exportCSV() {
        isExporting = true
        defer { isExporting = false }
        do {
            let records = try SQLiteRecordRepository.shared.list(.init(
                ledgerId: DefaultSeeder.defaultLedgerId,
                includesDeleted: false,
                limit: nil
            ))
            let cats = try SQLiteCategoryRepository.shared.list(kind: nil, includeDeleted: true)
            let catById = Dictionary(uniqueKeysWithValues: cats.map { ($0.id, $0) })
            var csv = "occurred_at,category,direction,amount,note\n"
            let fmt = ISO8601DateFormatter()
            for r in records {
                let cat = catById[r.categoryId]
                let dir = cat?.kind == .income ? "income" : "expense"
                let note = (r.note ?? "").replacingOccurrences(of: "\"", with: "\"\"")
                csv += "\(fmt.string(from: r.occurredAt)),"
                csv += "\"\(cat?.name ?? "")\","
                csv += "\(dir),"
                csv += "\(r.amount),"
                csv += "\"\(note)\"\n"
            }
            let url = try writeTempFile(name: "coinflow-export.csv", text: csv)
            exportShareItem = .init(url: url)
            exportError = nil
        } catch {
            exportError = "导出失败：\(error.localizedDescription)"
        }
    }

    private func exportJSON() {
        isExporting = true
        defer { isExporting = false }
        do {
            let records = try SQLiteRecordRepository.shared.list(.init(
                ledgerId: DefaultSeeder.defaultLedgerId,
                includesDeleted: false,
                limit: nil
            ))
            // 只导出稳定字段（避免 E2EE 密文泄漏）
            struct ExportItem: Encodable {
                let id: String
                let occurredAt: Date
                let amount: Decimal
                let categoryId: String
                let note: String?
                let source: String
            }
            let items = records.map { r in
                ExportItem(
                    id: r.id,
                    occurredAt: r.occurredAt,
                    amount: r.amount,
                    categoryId: r.categoryId,
                    note: r.note,
                    source: r.source.rawValue
                )
            }
            let enc = JSONEncoder()
            enc.dateEncodingStrategy = .iso8601
            enc.outputFormatting = [.prettyPrinted, .sortedKeys]
            let data = try enc.encode(items)
            let url = try writeTempData(name: "coinflow-backup.json", data: data)
            exportShareItem = .init(url: url)
            exportError = nil
        } catch {
            exportError = "导出失败：\(error.localizedDescription)"
        }
    }

    private func writeTempFile(name: String, text: String) throws -> URL {
        let dir = FileManager.default.temporaryDirectory
        let url = dir.appendingPathComponent(name)
        try text.data(using: .utf8)?.write(to: url, options: .atomic)
        return url
    }
    private func writeTempData(name: String, data: Data) throws -> URL {
        let dir = FileManager.default.temporaryDirectory
        let url = dir.appendingPathComponent(name)
        try data.write(to: url, options: .atomic)
        return url
    }
}

// MARK: - ShareSheet（UIKit bridge）

private struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }
    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

#if DEBUG
#Preview {
    NavigationStack { DataImportExportView() }
        .preferredColorScheme(.dark)
}
#endif
