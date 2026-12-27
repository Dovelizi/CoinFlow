import SwiftUI

struct BillImportPreviewView: View {

    @StateObject var vm: BillImportViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var showCategoryPickerFor: UUID?
    @State private var showBillGroupPickerFor: UUID?
    @State private var availableCategories: [Category] = []
    @State private var availableGroups: [BillGroup] = []

    let fileURL: URL

    var body: some View {
        ZStack {
            ThemedBackgroundLayer(kind: .settings)
            VStack(spacing: 0) {
                navBar
                if vm.isLoading {
                    Spacer()
                    VStack(spacing: NotionTheme.space6) {
                        if let progress = vm.classifyProgress {
                            ProgressView()
                                .scaleEffect(1.5)
                            Text("AI 正在智能分类 \(progress.parsed) / \(progress.total) 批")
                                .font(NotionFont.body())
                                .foregroundStyle(Color.inkPrimary)
                            ProgressView(
                                value: Double(progress.parsed),
                                total: Double(max(progress.total, 1))
                            )
                            .tint(Color.accentBlue)
                            .frame(width: 200)
                        } else if let progress = vm.parseProgress {
                            ProgressView()
                                .scaleEffect(1.5)
                            Text("正在解析第 \(progress.parsed) / \(progress.total) 条")
                                .font(NotionFont.body())
                                .foregroundStyle(Color.inkPrimary)
                            ProgressView(
                                value: Double(progress.parsed),
                                total: Double(max(progress.total, 1))
                            )
                            .tint(Color.accentBlue)
                            .frame(width: 200)
                        } else {
                            ProgressView()
                                .scaleEffect(1.5)
                            Text("正在读取文件...")
                                .font(NotionFont.body())
                                .foregroundStyle(Color.inkPrimary)
                        }
                    }
                    .padding(24)
                    Spacer()
                } else if vm.errorMessage != nil {
                    Spacer()
                    VStack(spacing: NotionTheme.space5) {
                        Image(systemName: "xmark.circle").font(.system(size: 40)).foregroundStyle(Color.dangerRed)
                        Text(vm.errorMessage ?? "解析失败").font(NotionFont.body()).foregroundStyle(Color.inkSecondary)
                        Button("重试") { vm.parseFile(url: fileURL) }.buttonStyle(.pressableSoft)
                    }
                    Spacer()
                } else if vm.result != nil {
                    billList
                }
            }
        }
        .navigationBarHidden(true)
        .onAppear {
            availableCategories = (try? SQLiteCategoryRepository.shared.list(kind: nil, includeDeleted: false)) ?? []
            availableGroups = ((try? SQLiteBillGroupRepository.shared.list(includeDeleted: false)) ?? [])
                .sorted { $0.sortOrder < $1.sortOrder }
            vm.parseFile(url: fileURL)
        }
        .onChange(of: vm.isLoading) { loading in
            if !loading {
                availableCategories = (try? SQLiteCategoryRepository.shared.list(kind: nil, includeDeleted: false)) ?? []
            }
        }
        .sheet(item: $showCategoryPickerFor) { billId in
            CategoryPickerSheet(
                categories: availableCategories.filter { $0.kind == vm.bill(for: billId)?.direction },
                selectedId: vm.bill(for: billId)?.categoryId
            ) { cat in
                vm.updateCategory(for: billId, category: cat)
                showCategoryPickerFor = nil
            }
            .presentationDetents([.medium, .large])
        }
        .sheet(item: $showBillGroupPickerFor) { billId in
            BillGroupPickerSheet(
                selectedId: vm.bill(for: billId)?.billGroupId
            ) { group in
                vm.updateBillGroup(for: billId, billGroup: group)
                showBillGroupPickerFor = nil
            }
            .presentationDetents([.medium, .large])
        }
        .alert("导入完成", isPresented: $vm.importComplete) {
            Button("完成") { dismiss() }
        } message: {
            Text("已成功导入 \(vm.importedCount) 笔账单")
        }
    }

    // MARK: - Nav Bar

    private var navBar: some View {
        ZStack {
            Text("导入预览（\(vm.platformName)）")
                .font(.custom("PingFangSC-Semibold", size: 17))
                .foregroundStyle(Color.inkPrimary)
            HStack {
                Button { dismiss() } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(Color.inkPrimary)
                        .frame(width: 36, height: 36).contentShape(Rectangle())
                }
                .buttonStyle(.pressableSoft)
                Spacer()
                let allSelected = vm.selectedIds.isSuperset(of: Set(vm.allNonDupIds))
                Button(allSelected ? "取消全选" : "全选") { vm.toggleSelectAll() }
                    .font(.custom("PingFangSC-Medium", size: 14))
                    .foregroundStyle(Color.accentBlue)
            }
            .padding(.horizontal, NotionTheme.space4)
        }
        .frame(height: NotionTheme.topbarHeight)
        .background(Color.appCanvas)
        .overlay(alignment: .bottom) {
            Rectangle().fill(Color.divider).frame(height: NotionTheme.borderWidth)
        }
    }

    // MARK: - Bill List

    private var billList: some View {
        ScrollView {
            LazyVStack(spacing: NotionTheme.space4) {
                if let errors = vm.result?.parseErrors, !errors.isEmpty {
                    HStack(spacing: NotionTheme.space4) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundStyle(Color.statusWarning)
                        Text("\(errors.count) 行解析失败（已跳过）")
                            .font(NotionFont.small()).foregroundStyle(Color.inkSecondary)
                        Spacer()
                    }
                    .padding(NotionTheme.space4)
                    .background(RoundedRectangle(cornerRadius: NotionTheme.radiusMD).fill(Color.statusWarning.opacity(0.1)))
                }
                if let skipped = vm.result?.skippedCount, skipped > 0 {
                    HStack(spacing: NotionTheme.space4) {
                        Image(systemName: "minus.circle")
                            .foregroundStyle(Color.inkSecondary)
                        Text("已跳过 \(skipped) 笔交易关闭、不计收支或零金额明细")
                            .font(NotionFont.small()).foregroundStyle(Color.inkSecondary)
                        Spacer()
                    }
                    .padding(NotionTheme.space4)
                    .background(RoundedRectangle(cornerRadius: NotionTheme.radiusMD).fill(Color.inkSecondary.opacity(0.08)))
                }
                ForEach(vm.bills) { bill in billCard(bill) }
                Color.clear.frame(height: 100)
            }
            .padding(.horizontal, NotionTheme.space5)
            .padding(.top, NotionTheme.space4)
        }
        .safeAreaInset(edge: .bottom) { bottomBar }
    }

    // MARK: - Bill Card

    private func billCard(_ bill: ImportedBill) -> some View {
        let cat = availableCategories.first(where: { $0.id == bill.categoryId })
        let group = availableGroups.first(where: { $0.id == bill.billGroupId })
        let isSelected = vm.selectedIds.contains(bill.id)
        return Button {
            if !bill.isDuplicate { vm.toggleSelection(bill.id) }
        } label: {
            HStack(spacing: NotionTheme.space4) {
                // Selection indicator
                if !bill.isDuplicate {
                    Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: 20))
                        .foregroundStyle(isSelected ? Color.accentBlue : Color.inkTertiary)
                }

                VStack(alignment: .leading, spacing: 6) {
                    // Top row: date + amount
                    HStack {
                        Text(formatDate(bill.occurredAt))
                            .font(NotionFont.small())
                            .foregroundStyle(Color.inkSecondary)
                        Spacer()
                        Text(formatAmount(bill.amount, direction: bill.direction))
                            .font(.custom("PingFangSC-Semibold", size: 16))
                            .foregroundStyle(bill.direction == .income ? Color.incomeGreen : Color.expenseRed)
                    }

                    // Merchant / note
                    Text(bill.note.isEmpty ? "无备注" : bill.note)
                        .font(NotionFont.body())
                        .foregroundStyle(Color.inkPrimary)
                        .lineLimit(2)

                    // Tags row: platform, duplicate, category, bill group
                    HStack(spacing: NotionTheme.space3) {
                        platformTag(bill.merchantChannel)
                        if bill.isDuplicate {
                            Text("已存在")
                                .font(.custom("PingFangSC-Medium", size: 11))
                                .foregroundStyle(Color.inkTertiary)
                                .padding(.horizontal, 8).padding(.vertical, 2)
                                .background(Capsule().fill(Color.inkTertiary.opacity(0.15)))
                        }
                        Spacer(minLength: NotionTheme.space3)
                        tagButton(icon: cat?.icon ?? "tag", label: cat?.name ?? "分类", color: Color.accentBlue) {
                            showCategoryPickerFor = bill.id
                        }
                        tagButton(icon: "folder", label: group?.name ?? "分组", color: Color.inkSecondary) {
                            showBillGroupPickerFor = bill.id
                        }
                    }
                }
            }
            .padding(NotionTheme.space4)
            .cardSurface(
                cornerRadius: NotionTheme.radiusMD,
                notionFill: bill.isDuplicate ? Color.inkTertiary.opacity(0.08) : Color.surfaceOverlay,
                notionStroke: isSelected ? Color.accentBlue.opacity(0.4) : nil
            )
        }
        .buttonStyle(.plain)
        .opacity(bill.isDuplicate ? 0.5 : 1.0)
    }

    // MARK: - Tags

    private func platformTag(_ channel: String) -> some View {
        let isAlipay = channel == "支付宝"
        return Text(channel)
            .font(.custom("PingFangSC-Medium", size: 11))
            .foregroundStyle(isAlipay ? Color.accentBlue : Color.incomeGreen)
            .padding(.horizontal, 8).padding(.vertical, 2)
            .background(Capsule().fill((isAlipay ? Color.accentBlue : Color.incomeGreen).opacity(0.12)))
    }

    private func tagButton(icon: String, label: String, color: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 3) {
                Image(systemName: icon)
                    .font(.system(size: 10))
                Text(label)
                    .font(.custom("PingFangSC-Medium", size: 11))
                    .lineLimit(1)
                Image(systemName: "chevron.down")
                    .font(.system(size: 7, weight: .bold))
            }
            .foregroundStyle(color)
            .padding(.horizontal, 8).padding(.vertical, 4)
            .background(Capsule().fill(color.opacity(0.1)))
        }
        .buttonStyle(.pressableSoft)
    }

    // MARK: - Bottom Bar

    private var bottomBar: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("已选 \(vm.selectedCount) / \(vm.totalCount) 笔")
                    .font(NotionFont.body()).foregroundStyle(Color.inkPrimary)
                Text("合计 \(formatAmount(vm.selectedTotal, direction: nil))")
                    .font(NotionFont.small()).foregroundStyle(Color.inkSecondary)
            }
            Spacer()
            Button { vm.confirmImport() } label: {
                Text("确认导入")
                    .font(.custom("PingFangSC-Semibold", size: 15))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 24).padding(.vertical, 12)
                    .background(Capsule().fill(vm.selectedCount > 0 ? Color.accentBlue : Color.inkTertiary))
            }
            .disabled(vm.selectedCount == 0)
        }
        .padding(.horizontal, NotionTheme.space5)
        .padding(.vertical, NotionTheme.space4)
        .background(.regularMaterial)
        .overlay(alignment: .top) { Rectangle().fill(Color.divider).frame(height: NotionTheme.borderWidth) }
    }

    // MARK: - Formatters

    private func formatDate(_ date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd HH:mm:ss"
        f.timeZone = TimeZone(identifier: "Asia/Shanghai")
        return f.string(from: date)
    }

    private func formatAmount(_ amount: Decimal, direction: CategoryKind?) -> String {
        let prefix = direction.map { $0 == .income ? "+" : "-" } ?? ""
        let nf = NumberFormatter()
        nf.minimumFractionDigits = 2; nf.maximumFractionDigits = 2
        return "\(prefix)¥\(nf.string(from: amount as NSDecimalNumber) ?? "\(amount)")"
    }
}

extension UUID: @retroactive Identifiable {
    public var id: UUID { self }
}
