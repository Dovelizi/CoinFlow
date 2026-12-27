import Foundation
import SwiftUI

@MainActor
final class BillImportViewModel: ObservableObject {

    @Published var result: BillImportResult?
    @Published var selectedIds: Set<UUID> = []
    @Published var isLoading = false
    @Published var parseProgress: ParseProgress?
    @Published var classifyProgress: ParseProgress?
    @Published var errorMessage: String?
    @Published var importComplete = false
    @Published var importedCount = 0

    var bills: [ImportedBill] { result?.bills ?? [] }
    private let repository: RecordRepository
    private let platform: ImportPlatform

    init(repository: RecordRepository = SQLiteRecordRepository.shared,
         platform: ImportPlatform) {
        self.repository = repository
        self.platform = platform
    }

    func parseFile(url: URL) {
        isLoading = true
        parseProgress = nil
        errorMessage = nil
        result = nil

        Task.detached { [weak self] in
            guard let self else { return }
            do {
                let existing = (try? self.repository.list(RecordQuery(
                    ledgerId: DefaultSeeder.defaultLedgerId, includesDeleted: false, limit: nil
                ))) ?? []
                var importResult = try BillImportParser.parse(
                    url: url, platform: self.platform, existingRecords: existing,
                    onProgress: { [weak self] parsed, total in
                        Task { @MainActor in
                            self?.parseProgress = ParseProgress(parsed: parsed, total: total)
                        }
                    }
                )

                let cats = (try? SQLiteCategoryRepository.shared.list(kind: nil, includeDeleted: false)) ?? []
                for i in importResult.bills.indices {
                    let catId: String
                    switch importResult.platform {
                    case .alipay: catId = BillImportCategoryMapper.mapAlipay(bill: importResult.bills[i], categories: cats)
                    case .wechat: catId = BillImportCategoryMapper.mapWeChat(bill: importResult.bills[i], categories: cats)
                    }
                    importResult.bills[i].categoryId = catId
                }

                let billCount = importResult.bills.count
                await MainActor.run {
                    self.classifyProgress = ParseProgress(parsed: 0, total: max(billCount, 1))
                }
                let suggestions = await BillImportLLMClassifier.classify(
                    bills: importResult.bills,
                    categories: cats,
                    onProgress: { [weak self] done, total in
                        await MainActor.run {
                            self?.classifyProgress = ParseProgress(parsed: done, total: total)
                        }
                    }
                )
                if !suggestions.isEmpty {
                    for (idx, rawName) in suggestions where importResult.bills.indices.contains(idx) {
                        let bill = importResult.bills[idx]
                        if let ensured = SQLiteCategoryRepository.shared.ensureCategory(name: rawName, kind: bill.direction) {
                            importResult.bills[idx].categoryId = ensured.id
                        }
                    }
                }

                await MainActor.run {
                    self.result = importResult
                    self.parseProgress = nil
                    self.classifyProgress = nil
                    self.selectedIds = Set(importResult.bills.filter { !$0.isDuplicate }.map(\.id))
                    self.isLoading = false
                }
            } catch {
                await MainActor.run {
                    self.parseProgress = nil
                    self.classifyProgress = nil
                    self.errorMessage = error.localizedDescription
                    self.isLoading = false
                }
            }
        }
    }

    var allNonDupIds: [UUID] { bills.filter { !$0.isDuplicate }.map(\.id) }
    var selectedTotal: Decimal { bills.filter { selectedIds.contains($0.id) }.reduce(0) { $0 + $1.amount } }
    var selectedCount: Int { selectedIds.count }
    var totalCount: Int { bills.count }
    var platformName: String { result?.platform.rawValue ?? platform.rawValue }

    func toggleSelectAll() {
        let nonDup = Set(allNonDupIds)
        if selectedIds.isSuperset(of: nonDup) { selectedIds = [] }
        else { selectedIds = nonDup }
    }

    func toggleSelection(_ id: UUID) {
        if selectedIds.contains(id) { selectedIds.remove(id) }
        else { selectedIds.insert(id) }
    }

    func updateCategory(for billId: UUID, category: Category) {
        guard var r = result,
              let idx = r.bills.firstIndex(where: { $0.id == billId }) else { return }
        r.bills[idx].categoryId = category.id
        result = r
    }

    func updateBillGroup(for billId: UUID, billGroup: BillGroup) {
        guard var r = result,
              let idx = r.bills.firstIndex(where: { $0.id == billId }) else { return }
        r.bills[idx].billGroupId = billGroup.id
        result = r
    }

    func bill(for id: UUID) -> ImportedBill? { bills.first(where: { $0.id == id }) }

    func confirmImport() {
        guard let platform = result?.platform else { return }
        let toImport = bills.filter { selectedIds.contains($0.id) && !$0.isDuplicate }
        var count = 0
        for bill in toImport {
            let record = Record(
                id: UUID().uuidString, ledgerId: DefaultSeeder.defaultLedgerId,
                categoryId: bill.categoryId, amount: bill.amount, currency: "CNY",
                occurredAt: bill.occurredAt, timezone: "Asia/Shanghai", note: bill.note,
                payerUserId: nil, participants: nil, source: .manual,
                ocrConfidence: nil, voiceSessionId: nil, missingFields: nil,
                merchantChannel: bill.merchantChannel, syncStatus: .pending,
                remoteId: nil, lastSyncError: nil, syncAttempts: 0,
                attachmentLocalPath: nil, attachmentRemoteToken: nil,
                aaSettlementId: nil, sourceKind: .normal, settlementStatus: nil,
                billGroupId: bill.billGroupId, createdAt: Date(), updatedAt: Date(), deletedAt: nil
            )
            do { try repository.insert(record); count += 1 }
            catch { errorMessage = "导入失败：\(error.localizedDescription)"; return }
        }
        importedCount = count
        importComplete = true
    }
}
